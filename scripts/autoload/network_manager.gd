extends Node
## Gunarok Unified Multiplayer & GGPO Rollback Manager (Autoload: NetworkManager)
## Supports all 3 connectivity modes behind one deterministic packet + rollback API:
##   1. LAN Play (ENetMultiplayerPeer + UDP LAN Discovery auto-broadcast)
##   2. Direct IP (ENetMultiplayerPeer over LAN / Port Forward / ZeroTier / Tailscale)
##   3. Online Room-Code Relay (PacketPeerUDP to Gunarok Relay Server, zero port-forwarding!)

signal status_changed(status: String)
signal room_code_received(code: String)
signal peer_ready_changed(connected: bool, is_host: bool)
signal peer_disconnected_notice(reason: String)
signal lan_hosts_updated(hosts: Array)
signal lobby_config_updated(config: Dictionary)
signal remote_name_updated(remote_name: String)
signal char_select_event(evt: Dictionary)
signal tournament_event(evt: Dictionary)
signal tournament_pause_event(evt: Dictionary)
signal match_launch_received(payload: Dictionary)
signal rematch_status_updated(local_ready: bool, remote_ready: bool)
signal char_select_status_updated(local_ready: bool, remote_ready: bool)
signal telemetry_updated(ping_ms: int, rollback_depth: int, is_stalled: bool)
signal queue_matched(is_host: bool, mode: int)
signal queue_match_found(mode: int, is_host_role: bool, timeout_sec: float, opponent_name: String)
signal queue_accept_state_changed(local_accepted: bool, remote_accepted: bool)
signal queue_requeued(reason: String)
signal queue_counts_updated(counts: Dictionary)
signal relay_health_updated(state: String, counts: Dictionary)

enum Transport { NONE, ENET_LAN, ENET_DIRECT, RELAY, WS_RELAY }

const DEFAULT_GAME_PORT := 7777
const LAN_DISCOVERY_PORT := 47294
const DEFAULT_RELAY_URL := "wss://gamdes1-gunarok-relay.onrender.com"
const DEFAULT_RELAY_HOST := "127.0.0.1"
const DEFAULT_RELAY_PORT := 7778
const ROLLBACK_SCRIPT := preload("res://scripts/net/rollback_session.gd")
const RELAY_CORE_SCRIPT := preload("res://server/relay_core.gd")
const RELAY_MAGIC := [0x47, 0x4E, 0x52, 0x4B] # "GNRK"
const LAN_MAGIC := "GUNAROK_LAN_V1|"
const ROOM_MAGIC := "GUNAROK_ROOM_V1|"

# Relay protocol opcodes
const ROP_CREATE_ROOM := 1
const ROP_ROOM_CREATED := 2
const ROP_JOIN_ROOM := 3
const ROP_ROOM_JOINED := 4
const ROP_PEER_JOINED := 5
const ROP_ROOM_ERROR := 6
const ROP_RELAY_DATA := 7
const ROP_LEAVE_ROOM := 8
const ROP_PEER_LEFT := 9
const ROP_KEEPALIVE := 10
const ROP_QUEUE_JOIN := 11
const ROP_QUEUE_LEAVE := 12
const ROP_QUEUE_STATUS := 13
const ROP_QUEUE_MATCH_FOUND := 14
const ROP_QUEUE_ACCEPT := 15
const ROP_QUEUE_ACCEPT_STATE := 16
const ROP_QUEUE_REQUEUED := 17
const ROP_QUEUE_COUNTS := 18

# Game packet opcodes (shared across ENet & Relay)
const PKT_INPUT := 1
const PKT_PING := 2
const PKT_PONG := 3
const PKT_CTRL := 4
const PKT_CTRL_ACK := 5
const PKT_SYNC_HASH := 6
const PKT_STATE_SYNC := 7

const NET_SETTINGS_PATH := "user://gunarok_net.cfg"

var transport: Transport = Transport.NONE
var online_active := false
var is_host := false
var peer_connected := false
var host_is_p1 := true
var tournament_paused := false
var is_queuing := false
var is_random_queue_match := false
var queue_elapsed := 0.0
var queue_waiting_count := 0
var queue_counts: Dictionary = {1: 0, 5: 0, 6: 0}
var queue_ready_check_active := false
var queue_ready_check_remaining := 0.0
var queue_ready_check_total := 12.0
var queue_ready_is_host := false
var queue_local_accepted := false
var queue_remote_accepted := false
var queue_ready_opp_name := "OPPONENT"
var relay_health_state := "UNKNOWN" # "UNKNOWN", "WAKING", "ONLINE", "OFFLINE"
var last_disconnect_reason := ""
var last_disconnect_was_rq := false
var last_rq_mode := 1
var auto_requeue_on_lobby := false
var auto_delay_enabled := true
var persist_settings := true
var local_player_index := 1   # 1 = P1, 2 = P2 (randomized in Online Tournament!)
var room_code := ""
var status_text := "OFFLINE"

# Synced match & lobby configuration
var match_mode := 1           # GameState.VERSUS (1) or GameState.TAG_TEAM (5)
var match_seed := 20260401
var input_delay := 2          # 0..4 frames (default 2f)
var host_name := "WARRIOR"
var player_name := "WARRIOR"
var remote_player_name := "OPPONENT"
var relay_host := DEFAULT_RELAY_URL if not DEFAULT_RELAY_URL.is_empty() else DEFAULT_RELAY_HOST
var relay_port := DEFAULT_RELAY_PORT
var last_direct_ip := "127.0.0.1"
var last_direct_port := DEFAULT_GAME_PORT

# Rematch, Character Select & match-start barrier coordination
var local_rematch_ready := false
var remote_rematch_ready := false
var local_char_select_ready := false
var remote_char_select_ready := false
var local_match_ready := false
var remote_match_ready := false
var _match_ready_resend_accum := 0.0
var _match_ready_wait_elapsed := 0.0
var _last_peer_rx_msec := 0
var _screen_transition_locked := false
var _resync_barrier_until_msec := 0
var _rapid_ping_left := 0
var _rapid_ping_accum := 0.0

# Relay request retry & embedded local relay (so Create Room works out-of-the-box!)
var _embedded_relay = null
var _relay_pending_op := 0
var _relay_retry_accum := 0.0
var _relay_retry_count := 0
var _ws_opened := false
var _ws_connect_elapsed := 0.0
var _ws_retry_done := false
var _ws_retry_cooldown := 0.0
var _ws_target_url := ""
var _health_http: HTTPRequest = null
var _health_in_flight := false
var _health_in_flight_url := ""
var _local_ws_relay_pid := -1
var local_ws_relay_running := false
var local_ws_relay_port := DEFAULT_RELAY_PORT

# Deferred sync-hash verification & screen-transition event buffers (prevents drops during slash/load!)
var _pending_sync_hashes: Array = [] # Array of [chk_frame, host_hash]
var _pending_cs_events: Array = []
var _pending_t_events: Array = []
var _pending_match_launch: Dictionary = {}

# Live telemetry
var ping_ms := 0
var _ping_accum := 0.0
var _keepalive_accum := 0.0
var _lan_bcast_accum := 0.0

# Transport peers
var _enet: ENetMultiplayerPeer
var _enet_remote_id := 0
var _relay_udp: PacketPeerUDP
var _relay_ws: WebSocketPeer
var _lan_broadcaster: PacketPeerUDP
var _lan_listener: PacketPeerUDP
var _lan_hosts: Dictionary = {} # "ip:port" -> {ip, port, name, mode, last_seen}
var _lan_room_codes: Dictionary = {} # "K7XM" -> {ip, port, last_seen}

# Reliable control channel over unreliable/relay UDP
var _next_ctrl_seq := 1
var _pending_ctrl: Dictionary = {} # seq -> {bytes: PackedByteArray, last_sent: int, retries: int}
var _seen_ctrl_seqs: Dictionary = {}

# Rollback session & live desync-recovery state
var rollback = ROLLBACK_SCRIPT.new()
var _active_match: Match = null
var _last_sync_hash_frame := -1
var _resync_cooldown_msec := 0


const DEFAULT_TAG_WORDS := [
	"RONIN", "TITAN", "VANGUARD", "STRIKER", "BLADE", "PALADIN",
	"APEX", "SHOGUN", "FALCON", "DRAGOON", "SPARTAN", "KENSEI",
	"VIKING", "SENTINEL", "WARDEN", "TEMPEST", "VALKYRIE", "SHADOW",
]
const STALE_TEST_NAMES := ["HOTSPOT_P2", "WIFI_HOST", "PRINCE_99", "RIVAL7", "WARRIOR", "HOST_ACE", "GUEST_PRO"]


static func _generate_default_nickname() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var word: String = DEFAULT_TAG_WORDS[rng.randi_range(0, DEFAULT_TAG_WORDS.size() - 1)]
	var num := rng.randi_range(10, 99)
	return "%s_%d" % [word, num]


func _ready() -> void:
	player_name = _generate_default_nickname()
	host_name = player_name
	_load_net_settings()
	host_name = player_name


func set_player_name(new_name: String) -> void:
	var clean := new_name.strip_edges().to_upper().left(14)
	if clean.is_empty():
		clean = _generate_default_nickname()
	player_name = clean
	host_name = clean
	_save_net_settings()
	if peer_connected:
		send_ctrl({"t": "hello", "name": player_name})


func set_online_side_assignment(p_host_is_p1: bool) -> void:
	host_is_p1 = p_host_is_p1
	if is_host:
		local_player_index = 1 if host_is_p1 else 2
	else:
		local_player_index = 2 if host_is_p1 else 1


func get_p1_username() -> String:
	return player_name if local_player_index == 1 else remote_player_name


func get_p2_username() -> String:
	return player_name if local_player_index == 2 else remote_player_name


func _exit_tree() -> void:
	disconnect_session(false)
	stop_lan_discovery()
	stop_local_ws_relay()


func _find_node_binary() -> String:
	if OS.get_name() == "Windows":
		return "node"
	for p: String in ["/opt/homebrew/bin/node", "/usr/local/bin/node", "/usr/bin/node"]:
		if FileAccess.file_exists(p):
			return p
	return "node"


func _find_ws_relay_script() -> String:
	var res_p := ProjectSettings.globalize_path("res://server/ws_relay/server.js")
	if FileAccess.file_exists(res_p):
		return res_p
	var exe_dir := OS.get_executable_path().get_base_dir()
	var adj_p := exe_dir.path_join("server/ws_relay/server.js")
	if FileAccess.file_exists(adj_p):
		return adj_p
	return ""


func start_local_ws_relay(port: int = DEFAULT_RELAY_PORT) -> Dictionary:
	if OS.has_feature("web"):
		_set_status("LOCAL RELAY IS DESKTOP ONLY — USE CLOUD RELAY ON WEB")
		return {"ok": false, "err": "Local relay unsupported on Web"}
	if local_ws_relay_running and _local_ws_relay_pid > 0 and OS.is_process_running(_local_ws_relay_pid):
		var url_existing := "ws://127.0.0.1:%d" % local_ws_relay_port
		return {"ok": true, "url": url_existing, "lan_url": "ws://%s:%d" % [get_local_lan_ip(), local_ws_relay_port]}
	stop_local_ws_relay()
	var script_path := _find_ws_relay_script()
	if script_path.is_empty():
		_set_status("LOCAL RELAY SCRIPT NOT FOUND (server/ws_relay/server.js)")
		return {"ok": false, "err": "server/ws_relay/server.js not found"}
	var node_bin := _find_node_binary()
	var use_port := clampi(port, 1024, 65535)
	var pid := OS.create_process(node_bin, PackedStringArray([script_path, "--port", str(use_port)]))
	if pid <= 0:
		_set_status("FAILED TO START NODE.JS RELAY — INSTALL NODE.JS 18+")
		return {"ok": false, "err": "Could not launch Node.js"}
	_local_ws_relay_pid = pid
	local_ws_relay_running = true
	local_ws_relay_port = use_port
	relay_host = "ws://127.0.0.1:%d" % use_port
	relay_port = use_port
	_save_net_settings()
	var lan_url := "ws://%s:%d" % [get_local_lan_ip(), use_port]
	_set_status("LOCAL RELAY STARTED ON %s" % lan_url)
	return {"ok": true, "url": relay_host, "lan_url": lan_url}


func stop_local_ws_relay() -> void:
	if _local_ws_relay_pid > 0:
		if OS.is_process_running(_local_ws_relay_pid):
			OS.kill(_local_ws_relay_pid)
		_local_ws_relay_pid = -1
	local_ws_relay_running = false


func _process(delta: float) -> void:
	_poll_lan_listener()
	if not online_active:
		return
	poll_network()

	# Host LAN / Embedded Room Code broadcast beacon while waiting for opponent
	if is_host and not peer_connected:
		if transport == Transport.ENET_LAN:
			_lan_bcast_accum += delta
			if _lan_bcast_accum >= 0.65:
				_lan_bcast_accum = 0.0
				_send_lan_beacon()
		elif transport == Transport.RELAY and _embedded_relay != null and not room_code.is_empty():
			_lan_bcast_accum += delta
			if _lan_bcast_accum >= 0.65:
				_lan_bcast_accum = 0.0
				_send_room_code_beacon()

	# Relay keepalive & pending CREATE/JOIN retry
	if transport == Transport.WS_RELAY and (_relay_ws != null or (_ws_retry_cooldown > 0.0 and not _ws_target_url.is_empty())):
		if not _ws_opened:
			_ws_connect_elapsed += delta
			if _ws_retry_cooldown > 0.0:
				_ws_retry_cooldown = maxf(0.0, _ws_retry_cooldown - delta)
				if _ws_retry_cooldown <= 0.0 and _relay_ws == null and not _ws_target_url.is_empty():
					_relay_ws = WebSocketPeer.new()
					_relay_ws.inbound_buffer_size = 262144
					_relay_ws.outbound_buffer_size = 262144
					_relay_ws.connect_to_url(_ws_target_url)
			if _ws_connect_elapsed >= 3.0 and _ws_connect_elapsed < 50.0:
				if not status_text.begins_with("WAKING CLOUD RELAY"):
					_set_status("WAKING CLOUD RELAY SERVER... (FREE TIER MAY TAKE ~20S)")
			if _ws_connect_elapsed >= 24.0 and not _ws_retry_done and not _ws_target_url.is_empty() and _relay_ws != null:
				_ws_retry_done = true
				_set_status("WAKING CLOUD RELAY... RETRYING CONNECTION...")
				_relay_ws.close(1000, "cold_start_retry")
				_relay_ws = WebSocketPeer.new()
				_relay_ws.inbound_buffer_size = 262144
				_relay_ws.outbound_buffer_size = 262144
				_relay_ws.connect_to_url(_ws_target_url)
			elif _ws_connect_elapsed >= 50.0:
				var failed_url := relay_host
				disconnect_session(false)
				_set_status("RELAY TIMED OUT AT %s — CHECK SERVER URL" % failed_url)
				return
		else:
			if is_queuing and not queue_ready_check_active:
				queue_elapsed += delta
			if queue_ready_check_active:
				queue_ready_check_remaining = maxf(0.0, queue_ready_check_remaining - delta)
			_keepalive_accum += delta
			if _keepalive_accum >= 8.0:
				_keepalive_accum = 0.0
				_send_relay_frame(ROP_KEEPALIVE, PackedByteArray())
	elif transport == Transport.RELAY and _relay_udp != null:
		if _relay_pending_op != 0:
			_relay_retry_accum += delta
			if _relay_retry_accum >= 0.65:
				_relay_retry_accum = 0.0
				_relay_retry_count += 1
				if _relay_retry_count >= 7:
					var failed_host := "%s:%d" % [relay_host, relay_port]
					_relay_pending_op = 0
					disconnect_session(false)
					if failed_host.begins_with("127.0.0.1") or failed_host.begins_with("localhost"):
						_set_status("ROOM NOT FOUND ON LOCAL WI-FI — FOR HOTSPOT/ONLINE ENTER A WSS:// RELAY URL")
					else:
						_set_status("RELAY UNREACHABLE AT %s — CHECK SERVER OR USE LAN / DIRECT IP" % failed_host)
					return
				if _relay_pending_op == ROP_CREATE_ROOM:
					_send_relay_frame(ROP_CREATE_ROOM, PackedByteArray())
				elif _relay_pending_op == ROP_JOIN_ROOM:
					_send_relay_frame(ROP_JOIN_ROOM, room_code.to_ascii_buffer())
		_keepalive_accum += delta
		if _keepalive_accum >= 2.0:
			_keepalive_accum = 0.0
			_send_relay_frame(ROP_KEEPALIVE, PackedByteArray())

	# Periodic RTT ping + rapid warmup ping burst + reliable control resend + match-ready barrier resend + peer heartbeat watchdog
	if peer_connected:
		if local_match_ready and not remote_match_ready:
			_match_ready_resend_accum += delta
			_match_ready_wait_elapsed += delta
			if _match_ready_resend_accum >= 0.12:
				_match_ready_resend_accum = 0.0
				send_ctrl({"t": "m_ready"})
			if _match_ready_wait_elapsed >= 15.0:
				_trigger_peer_lost("Opponent failed to load into the match.")
				return
		else:
			_match_ready_wait_elapsed = 0.0
		if _rapid_ping_left > 0:
			_rapid_ping_accum += delta
			if _rapid_ping_accum >= 0.12:
				_rapid_ping_accum = 0.0
				_rapid_ping_left -= 1
				_send_ping()
		_ping_accum += delta
		if _ping_accum >= 0.45:
			_ping_accum = 0.0
			_send_ping()
		_pump_pending_ctrl()
		if _last_peer_rx_msec > 0 and (Time.get_ticks_msec() - _last_peer_rx_msec) >= 12000:
			_trigger_peer_lost("Opponent connection lost.")
			return


# =========================================================================
# PUBLIC CONNECTION API (LAN / DIRECT IP / ROOM-CODE RELAY)
# =========================================================================

func host_lan(port: int = DEFAULT_GAME_PORT, p_mode: int = 1, p_delay: int = 2) -> Error:
	return _host_enet(Transport.ENET_LAN, port, p_mode, p_delay)


func host_direct(port: int = DEFAULT_GAME_PORT, p_mode: int = 1, p_delay: int = 2) -> Error:
	last_direct_port = port
	_save_net_settings()
	return _host_enet(Transport.ENET_DIRECT, port, p_mode, p_delay)


func _host_enet(mode_transport: Transport, port: int, p_mode: int, p_delay: int) -> Error:
	if OS.has_feature("web"):
		_set_status("LAN PLAY IS DESKTOP ONLY — USE ROOM CODE OR RANDOM QUEUE ON WEB")
		return ERR_UNAVAILABLE
	disconnect_session(peer_connected)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 1)
	if err != OK:
		_set_status("FAILED TO BIND PORT %d (ERR %d)" % [port, err])
		return err
	_enet = peer
	_enet.peer_connected.connect(_on_enet_peer_connected)
	_enet.peer_disconnected.connect(_on_enet_peer_disconnected)
	transport = mode_transport
	online_active = true
	is_host = true
	local_player_index = 1
	peer_connected = false
	_enet_remote_id = 0
	match_mode = p_mode
	input_delay = clampi(p_delay, 0, 4)
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	last_direct_port = port
	if mode_transport == Transport.ENET_LAN:
		_start_lan_broadcaster()
		_send_lan_beacon()
		_set_status("HOSTING LAN ON %s:%d — WAITING FOR CHALLENGER..." % [get_local_lan_ip(), port])
	else:
		_set_status("HOSTING DIRECT IP ON %s:%d — WAITING FOR CHALLENGER..." % [get_local_lan_ip(), port])
	return OK


func join_enet(address: String, port: int = DEFAULT_GAME_PORT, is_lan: bool = false) -> Error:
	if OS.has_feature("web"):
		_set_status("LAN PLAY IS DESKTOP ONLY — USE ROOM CODE OR RANDOM QUEUE ON WEB")
		return ERR_UNAVAILABLE
	disconnect_session(peer_connected)
	var clean_addr := address.strip_edges()
	if clean_addr.is_empty():
		_set_status("ENTER A VALID IP ADDRESS")
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(clean_addr, port)
	if err != OK:
		_set_status("COULD NOT CONNECT TO %s:%d (ERR %d)" % [clean_addr, port, err])
		return err
	_enet = peer
	_enet.peer_connected.connect(_on_enet_peer_connected)
	_enet.peer_disconnected.connect(_on_enet_peer_disconnected)
	transport = Transport.ENET_LAN if is_lan else Transport.ENET_DIRECT
	online_active = true
	is_host = false
	local_player_index = 2
	peer_connected = false
	_enet_remote_id = 1
	last_direct_ip = clean_addr
	last_direct_port = port
	_save_net_settings()
	_set_status("CONNECTING TO %s:%d..." % [clean_addr, port])
	return OK


func _normalize_ws_url(raw_host: String, raw_port: int = 0) -> String:
	var s := raw_host.strip_edges()
	var low := s.to_lower()
	if low.begins_with("wss://") or low.begins_with("ws://"):
		return s
	if low.begins_with("https://"):
		return "wss://" + s.substr(8)
	if low.begins_with("http://"):
		return "ws://" + s.substr(7)
	# Auto-detect common free WebSocket cloud hosts pasted without wss://
	if low.ends_with(".onrender.com") or low.ends_with(".trycloudflare.com") \
			or low.ends_with(".up.railway.app") or low.ends_with(".railway.app") \
			or low.ends_with(".fly.dev") or low.ends_with(".koyeb.app") \
			or low.ends_with(".workers.dev") or low.ends_with(".ngrok-free.app"):
		return "wss://" + s
	if raw_port == 443 and not s.is_empty() and not s.is_valid_ip_address() and low != "localhost":
		return "wss://" + s
	return ""


func host_relay_room(server_host: String = "", server_port: int = 0, p_mode: int = 1, p_delay: int = 2) -> Error:
	disconnect_session(peer_connected)
	if not server_host.strip_edges().is_empty():
		relay_host = server_host.strip_edges()
	if server_port > 0:
		relay_port = server_port
	_save_net_settings()

	var ws_url := _normalize_ws_url(relay_host, relay_port)
	if OS.has_feature("web"):
		if ws_url.is_empty():
			ws_url = DEFAULT_RELAY_URL
			relay_host = DEFAULT_RELAY_URL
		elif ws_url.to_lower().begins_with("ws://"):
			_set_status("WEB BROWSERS REQUIRE WSS:// CLOUD RELAY (NOT WS://)")
			return ERR_INVALID_PARAMETER
	if not ws_url.is_empty():
		var werr := _open_ws_relay(ws_url)
		if werr != OK:
			return werr
		transport = Transport.WS_RELAY
		online_active = true
		is_host = true
		local_player_index = 1
		peer_connected = false
		room_code = ""
		match_mode = p_mode
		input_delay = clampi(p_delay, 0, 4)
		match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
		_relay_pending_op = ROP_CREATE_ROOM
		_keepalive_accum = 0.0
		_set_status("CONNECTING TO CLOUD RELAY...")
		return OK

	# If using default local relay (127.0.0.1 / localhost), automatically spin up an embedded
	# GunarokRelayCore in-process if port isn't already held by an external server — instant code!
	var lh := relay_host.to_lower()
	if lh == "127.0.0.1" or lh == "localhost":
		var emb = RELAY_CORE_SCRIPT.new()
		if emb.start(relay_port, false) == OK:
			_embedded_relay = emb
	var err := _open_relay_socket()
	if err != OK:
		return err
	transport = Transport.RELAY
	online_active = true
	is_host = true
	local_player_index = 1
	peer_connected = false
	room_code = ""
	match_mode = p_mode
	input_delay = clampi(p_delay, 0, 4)
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	_relay_pending_op = ROP_CREATE_ROOM
	_relay_retry_accum = 0.0
	_relay_retry_count = 0
	if _embedded_relay != null:
		_start_lan_broadcaster()
	_send_relay_frame(ROP_CREATE_ROOM, PackedByteArray())
	if _embedded_relay != null:
		_embedded_relay.poll()
		poll_network()
		if not room_code.is_empty():
			_send_room_code_beacon()
	if room_code.is_empty():
		_set_status("CREATING ROOM ON %s:%d..." % [relay_host, relay_port])
	return OK


func join_relay_room(code: String, server_host: String = "", server_port: int = 0) -> Error:
	disconnect_session(peer_connected)
	var clean_code := code.strip_edges().to_upper()
	if clean_code.length() != 4:
		_set_status("ROOM CODE MUST BE 4 CHARACTERS")
		return ERR_INVALID_PARAMETER
	if not server_host.strip_edges().is_empty():
		relay_host = server_host.strip_edges()
	if server_port > 0:
		relay_port = server_port
	_save_net_settings()

	var ws_url := _normalize_ws_url(relay_host, relay_port)
	if OS.has_feature("web"):
		if ws_url.is_empty():
			ws_url = DEFAULT_RELAY_URL
			relay_host = DEFAULT_RELAY_URL
		elif ws_url.to_lower().begins_with("ws://"):
			_set_status("WEB BROWSERS REQUIRE WSS:// CLOUD RELAY (NOT WS://)")
			return ERR_INVALID_PARAMETER
	if not ws_url.is_empty():
		var werr := _open_ws_relay(ws_url)
		if werr != OK:
			return werr
		transport = Transport.WS_RELAY
		online_active = true
		is_host = false
		local_player_index = 2
		peer_connected = false
		room_code = clean_code
		_relay_pending_op = ROP_JOIN_ROOM
		_keepalive_accum = 0.0
		_set_status("CONNECTING TO RELAY TO JOIN %s..." % clean_code)
		return OK

	# If joining via default local relay and we already discovered this 4-letter code on LAN,
	# automatically route straight to the Host's LAN IP without requiring manual IP entry!
	var target_host := relay_host
	var target_port := relay_port
	var lh := relay_host.to_lower()
	if (lh == "127.0.0.1" or lh == "localhost") and _lan_room_codes.has(clean_code):
		var info: Dictionary = _lan_room_codes[clean_code]
		target_host = String(info["ip"])
		target_port = int(info["port"])
	var err := _open_relay_socket(target_host, target_port)
	if err != OK:
		return err
	transport = Transport.RELAY
	online_active = true
	is_host = false
	local_player_index = 2
	peer_connected = false
	room_code = clean_code
	_relay_pending_op = ROP_JOIN_ROOM
	_relay_retry_accum = 0.0
	_relay_retry_count = 0
	_send_relay_frame(ROP_JOIN_ROOM, clean_code.to_ascii_buffer())
	_set_status("JOINING ROOM %s VIA %s:%d..." % [clean_code, target_host, target_port])
	return OK


func start_quick_match(p_mode: int = 1, p_delay: int = 2, server_host: String = "") -> Error:
	disconnect_session(peer_connected)
	clear_disconnect_notice()
	var use_url := server_host.strip_edges()
	if use_url.is_empty():
		use_url = relay_host.strip_edges()
	var ws_url := _normalize_ws_url(use_url, relay_port)
	if ws_url.is_empty():
		ws_url = _normalize_ws_url(DEFAULT_RELAY_URL, 443)
		relay_host = DEFAULT_RELAY_URL
	else:
		relay_host = use_url
	_save_net_settings()
	var werr := _open_ws_relay(ws_url)
	if werr != OK:
		return werr
	transport = Transport.WS_RELAY
	online_active = true
	is_queuing = true
	queue_elapsed = 0.0
	queue_waiting_count = 1
	queue_ready_check_active = false
	queue_local_accepted = false
	queue_remote_accepted = false
	is_host = false
	local_player_index = 2
	peer_connected = false
	room_code = ""
	match_mode = p_mode
	last_rq_mode = p_mode
	input_delay = clampi(p_delay, 0, 4)
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	_relay_pending_op = ROP_QUEUE_JOIN
	_keepalive_accum = 0.0
	_set_status("CONNECTING TO MATCHMAKING QUEUE...")
	return OK


func cancel_quick_match() -> void:
	var sent_frame := false
	if (is_queuing or queue_ready_check_active) and _relay_ws != null and _relay_ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if queue_ready_check_active:
			_send_relay_frame(ROP_QUEUE_ACCEPT, PackedByteArray([0]))
		else:
			_send_relay_frame(ROP_QUEUE_LEAVE, PackedByteArray())
		sent_frame = true
	disconnect_session(false, sent_frame)


func respond_queue_match(accept: bool) -> void:
	if not queue_ready_check_active or _relay_ws == null or _relay_ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if accept:
		if queue_local_accepted:
			return
		queue_local_accepted = true
		_send_relay_frame(ROP_QUEUE_ACCEPT, PackedByteArray([1]))
		queue_accept_state_changed.emit(queue_local_accepted, queue_remote_accepted)
	else:
		if queue_local_accepted:
			return
		queue_ready_check_active = false
		queue_local_accepted = false
		queue_remote_accepted = false
		_send_relay_frame(ROP_QUEUE_ACCEPT, PackedByteArray([0]))
		disconnect_session(false, true)
		_set_status("MATCH DECLINED — RETURNED TO LOBBY")


static func recommended_delay_for_ping(rtt_ms: int) -> int:
	if rtt_ms <= 0:
		return 2
	if rtt_ms <= 45:
		return 1
	if rtt_ms <= 95:
		return 2
	if rtt_ms <= 150:
		return 3
	return 4


func clear_disconnect_notice() -> void:
	last_disconnect_reason = ""
	last_disconnect_was_rq = false


func prewarm_cloud_relay(override_host: String = "") -> void:
	var use_url := override_host.strip_edges() if not override_host.strip_edges().is_empty() else relay_host.strip_edges()
	var ws_url := _normalize_ws_url(use_url, relay_port)
	if ws_url.is_empty():
		ws_url = _normalize_ws_url(DEFAULT_RELAY_URL, 443)
	var http_url := ws_url
	if http_url.to_lower().begins_with("wss://"):
		http_url = "https://" + http_url.substr(6)
	elif http_url.to_lower().begins_with("ws://"):
		http_url = "http://" + http_url.substr(5)
	# Use exact /health path with Accept header so BOTH old & updated Render deployments return 200 OK!
	http_url = http_url.trim_suffix("/") + "/health"
	if _health_in_flight:
		if http_url == _health_in_flight_url:
			return
		if _health_http != null and is_instance_valid(_health_http):
			_health_http.cancel_request()
		_health_in_flight = false
	if _health_http == null or not is_instance_valid(_health_http):
		_health_http = HTTPRequest.new()
		_health_http.timeout = 45.0
		add_child(_health_http)
		_health_http.request_completed.connect(_on_health_request_completed)
	_health_in_flight = true
	_health_in_flight_url = http_url
	if relay_health_state != "ONLINE":
		relay_health_state = "WAKING"
		relay_health_updated.emit(relay_health_state, queue_counts)
	var headers := PackedStringArray(["Accept: application/json"])
	var err := _health_http.request(http_url, headers)
	if err != OK:
		_health_in_flight = false
		_health_in_flight_url = ""
		relay_health_state = "OFFLINE"
		relay_health_updated.emit(relay_health_state, queue_counts)


func _on_health_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_health_in_flight = false
	_health_in_flight_url = ""
	if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300:
		relay_health_state = "ONLINE"
		var txt := body.get_string_from_utf8().strip_edges()
		if txt.begins_with("{"):
			var parsed: Variant = JSON.parse_string(txt)
			if parsed is Dictionary:
				var qd: Variant = (parsed as Dictionary).get("queues", {})
				if qd is Dictionary:
					queue_counts[1] = int((qd as Dictionary).get("1", 0))
					queue_counts[5] = int((qd as Dictionary).get("5", 0))
					queue_counts[6] = int((qd as Dictionary).get("6", 0))
					queue_counts_updated.emit(queue_counts)
	else:
		# If WebSocket is already open, trust the live socket rather than flagging OFFLINE
		if _ws_opened and _relay_ws != null and _relay_ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			relay_health_state = "ONLINE"
		else:
			relay_health_state = "OFFLINE"
	relay_health_updated.emit(relay_health_state, queue_counts)


func _clear_peer_session_buffers() -> void:
	_pending_ctrl.clear()
	_seen_ctrl_seqs.clear()
	_next_ctrl_seq = 1
	_pending_sync_hashes.clear()
	_pending_cs_events.clear()
	_pending_t_events.clear()
	_pending_match_launch.clear()
	_resync_barrier_until_msec = 0
	_match_ready_wait_elapsed = 0.0


func _reset_host_waiting_for_challenger(status_msg: String) -> void:
	peer_connected = false
	remote_player_name = "OPPONENT"
	ping_ms = 0
	tournament_paused = false
	local_match_ready = false
	remote_match_ready = false
	_last_peer_rx_msec = 0
	reset_rematch_flags()
	_clear_peer_session_buffers()
	if rollback != null:
		rollback.stop()
	_set_status(status_msg)
	peer_ready_changed.emit(false, true)


func flush_pending_screen_events() -> void:
	if not _pending_t_events.is_empty() and not tournament_event.get_connections().is_empty():
		var t_copy := _pending_t_events.duplicate()
		_pending_t_events.clear()
		for ev in t_copy:
			tournament_event.emit(ev)
	if not _pending_cs_events.is_empty() and not char_select_event.get_connections().is_empty():
		var c_copy := _pending_cs_events.duplicate()
		_pending_cs_events.clear()
		for ev in c_copy:
			char_select_event.emit(ev)
	if not _pending_match_launch.is_empty() and not match_launch_received.get_connections().is_empty():
		var m_copy := _pending_match_launch.duplicate(true)
		_pending_match_launch.clear()
		match_launch_received.emit(m_copy)


func _trigger_peer_lost(reason: String) -> void:
	var was_rq := is_random_queue_match
	var prev_mode := match_mode
	disconnect_session(false)
	last_disconnect_reason = reason
	last_disconnect_was_rq = was_rq
	last_rq_mode = prev_mode
	_set_status(reason.to_upper())
	peer_ready_changed.emit(false, false)
	peer_disconnected_notice.emit(reason)


func _close_detached_ws(old_ws: WebSocketPeer) -> void:
	if old_ws == null:
		return
	old_ws.poll()
	if is_inside_tree():
		var t := get_tree().create_timer(0.08)
		t.timeout.connect(func():
			if old_ws != null:
				old_ws.poll()
				if old_ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
					old_ws.close(1000, "disconnect")
		)
	else:
		old_ws.close(1000, "disconnect")


func _close_detached_enet(old_enet: ENetMultiplayerPeer) -> void:
	if old_enet == null:
		return
	old_enet.poll()
	if is_inside_tree():
		var t := get_tree().create_timer(0.08)
		t.timeout.connect(func():
			if old_enet != null:
				old_enet.poll()
				old_enet.close()
		)
	else:
		old_enet.close()


func disconnect_session(notify_peer: bool = true, flush_before_close: bool = false) -> void:
	var should_flush := flush_before_close
	if notify_peer and online_active:
		if peer_connected:
			send_ctrl({"t": "bye", "reason": "Opponent left the session."})
			should_flush = true
		if is_queuing and _relay_ws != null:
			_send_relay_frame(ROP_QUEUE_LEAVE, PackedByteArray())
			should_flush = true
		elif (transport == Transport.RELAY and _relay_udp != null) or (transport == Transport.WS_RELAY and _relay_ws != null):
			_send_relay_frame(ROP_LEAVE_ROOM, PackedByteArray())
			should_flush = true
	if rollback != null:
		rollback.stop()
	if _enet != null:
		if _enet.peer_connected.is_connected(_on_enet_peer_connected):
			_enet.peer_connected.disconnect(_on_enet_peer_connected)
		if _enet.peer_disconnected.is_connected(_on_enet_peer_disconnected):
			_enet.peer_disconnected.disconnect(_on_enet_peer_disconnected)
		var old_enet := _enet
		_enet = null
		if should_flush:
			_close_detached_enet(old_enet)
		else:
			old_enet.close()
	if _relay_udp != null:
		_relay_udp.close()
		_relay_udp = null
	if _relay_ws != null:
		var old_ws := _relay_ws
		_relay_ws = null
		if should_flush and old_ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_close_detached_ws(old_ws)
		else:
			old_ws.close(1000, "disconnect")
	_ws_opened = false
	_ws_connect_elapsed = 0.0
	_ws_retry_done = false
	_ws_retry_cooldown = 0.0
	_ws_target_url = ""
	if _embedded_relay != null:
		_embedded_relay.stop()
		_embedded_relay = null
	_stop_lan_broadcaster()
	transport = Transport.NONE
	online_active = false
	is_host = false
	peer_connected = false
	host_is_p1 = true
	tournament_paused = false
	is_queuing = false
	is_random_queue_match = false
	queue_elapsed = 0.0
	queue_waiting_count = 0
	queue_ready_check_active = false
	queue_ready_check_remaining = 0.0
	queue_local_accepted = false
	queue_remote_accepted = false
	queue_ready_opp_name = "OPPONENT"
	local_player_index = 1
	_enet_remote_id = 0
	room_code = ""
	remote_player_name = "OPPONENT"
	ping_ms = 0
	_rapid_ping_left = 0
	_rapid_ping_accum = 0.0
	_match_ready_wait_elapsed = 0.0
	_last_peer_rx_msec = 0
	_resync_barrier_until_msec = 0
	_screen_transition_locked = false
	local_rematch_ready = false
	remote_rematch_ready = false
	local_char_select_ready = false
	remote_char_select_ready = false
	local_match_ready = false
	remote_match_ready = false
	_relay_pending_op = 0
	_relay_retry_accum = 0.0
	_relay_retry_count = 0
	_clear_peer_session_buffers()
	_set_status("OFFLINE")


# =========================================================================
# LAN DISCOVERY (UDP BROADCAST ON PORT 47292)
# =========================================================================

func start_lan_discovery() -> void:
	_lan_hosts.clear()
	if OS.has_feature("web"):
		return
	if _lan_listener != null:
		_lan_listener.close()
	_lan_listener = PacketPeerUDP.new()
	var err := _lan_listener.bind(LAN_DISCOVERY_PORT)
	if err != OK:
		_lan_listener.close()
		_lan_listener = null


func stop_lan_discovery() -> void:
	if _lan_listener != null:
		_lan_listener.close()
		_lan_listener = null
	_lan_hosts.clear()


func get_lan_hosts() -> Array:
	var out: Array = []
	for k in _lan_hosts.keys():
		out.append(_lan_hosts[k])
	return out


func _start_lan_broadcaster() -> void:
	_stop_lan_broadcaster()
	_lan_broadcaster = PacketPeerUDP.new()
	_lan_broadcaster.set_broadcast_enabled(true)
	_lan_broadcaster.set_dest_address("255.255.255.255", LAN_DISCOVERY_PORT)


func _stop_lan_broadcaster() -> void:
	if _lan_broadcaster != null:
		_lan_broadcaster.close()
		_lan_broadcaster = null


func _send_lan_beacon() -> void:
	if _lan_broadcaster == null:
		return
	var payload := "%s%d|%d|%s" % [LAN_MAGIC, last_direct_port, match_mode, host_name]
	_lan_broadcaster.put_packet(payload.to_utf8_buffer())


func _send_room_code_beacon() -> void:
	if _lan_broadcaster == null or room_code.is_empty():
		return
	var payload := "%s%s|%d|%d|%s" % [ROOM_MAGIC, room_code, relay_port, match_mode, host_name]
	_lan_broadcaster.put_packet(payload.to_utf8_buffer())


func _poll_lan_listener() -> void:
	if _lan_listener == null:
		return
	var changed := false
	var now := Time.get_ticks_msec()
	while _lan_listener.get_available_packet_count() > 0:
		var pkt := _lan_listener.get_packet()
		var sender_ip := _lan_listener.get_packet_ip()
		var txt := pkt.get_string_from_utf8()
		if txt.begins_with(ROOM_MAGIC):
			var rparts := txt.substr(ROOM_MAGIC.length()).split("|")
			if rparts.size() >= 2:
				var rcode := rparts[0].strip_edges().to_upper()
				var rport := int(rparts[1])
				_lan_room_codes[rcode] = {"ip": sender_ip, "port": rport, "last_seen": now}
				# If we are currently trying to join THIS exact room code via default localhost relay,
				# automatically redirect our UDP socket to the discovered Host IP immediately!
				if transport == Transport.RELAY and not is_host and _relay_pending_op == ROP_JOIN_ROOM and room_code == rcode and _relay_udp != null:
					var lh := relay_host.to_lower()
					if lh == "127.0.0.1" or lh == "localhost":
						_relay_udp.set_dest_address(sender_ip, rport)
						_send_relay_frame(ROP_JOIN_ROOM, rcode.to_ascii_buffer())
			continue
		if not txt.begins_with(LAN_MAGIC):
			continue
		var parts := txt.substr(LAN_MAGIC.length()).split("|")
		if parts.size() < 3:
			continue
		var p_port := int(parts[0])
		var p_mode := int(parts[1])
		var p_name := parts[2]
		var key := "%s:%d" % [sender_ip, p_port]
		_lan_hosts[key] = {
			"ip": sender_ip,
			"port": p_port,
			"mode": p_mode,
			"name": p_name,
			"last_seen": now,
		}
		changed = true
	# Expire stale LAN hosts & room codes (>3.5s silent)
	var stale: Array = []
	for k in _lan_hosts.keys():
		if now - int((_lan_hosts[k] as Dictionary)["last_seen"]) > 3500:
			stale.append(k)
	for k in stale:
		_lan_hosts.erase(k)
		changed = true
	var stale_r: Array = []
	for rc_k in _lan_room_codes.keys():
		if now - int((_lan_room_codes[rc_k] as Dictionary)["last_seen"]) > 4500:
			stale_r.append(rc_k)
	for rc_k in stale_r:
		_lan_room_codes.erase(rc_k)
	if changed:
		lan_hosts_updated.emit(get_lan_hosts())


func get_local_lan_ip() -> String:
	var addrs := IP.get_local_addresses()
	for a: String in addrs:
		if a.find(":") != -1:
			continue # skip IPv6
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			return a
	for a: String in addrs:
		if a.find(":") == -1 and a != "127.0.0.1":
			return a
	return "127.0.0.1"


# =========================================================================
# LOBBY / CHARACTER SELECT / MATCH / REMATCH SYNC API
# =========================================================================

func sync_lobby_config(p_mode: int, p_delay: int) -> void:
	match_mode = p_mode
	input_delay = clampi(p_delay, 0, 4)
	if is_host and peer_connected:
		send_ctrl({
			"t": "cfg",
			"mode": match_mode,
			"delay": input_delay,
			"seed": match_seed,
			"host_name": host_name,
		})


func send_enter_char_select() -> void:
	if not is_host or not peer_connected:
		return
	if auto_delay_enabled or is_random_queue_match:
		input_delay = recommended_delay_for_ping(ping_ms)
	_screen_transition_locked = false
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	if match_mode == GameState.TOURNAMENT:
		var coin_host_p1 := (randi() % 2) == 0
		set_online_side_assignment(coin_host_p1)
		send_ctrl({
			"t": "goto_t_setup",
			"mode": match_mode,
			"delay": input_delay,
			"seed": match_seed,
			"host_p1": host_is_p1,
			"rq": is_random_queue_match,
			"host_name": player_name,
		})
	else:
		set_online_side_assignment(true)
		send_ctrl({
			"t": "goto_cs",
			"mode": match_mode,
			"delay": input_delay,
			"seed": match_seed,
			"host_p1": true,
			"rq": is_random_queue_match,
			"host_name": player_name,
		})


func send_tournament_event(evt: Dictionary) -> void:
	if not peer_connected:
		return
	var payload := evt.duplicate(true)
	payload["t"] = "t_ev"
	send_ctrl(payload)


func send_tournament_pause(evt: Dictionary) -> void:
	if not peer_connected:
		return
	var payload := evt.duplicate(true)
	payload["t"] = "t_pause"
	send_ctrl(payload)


func send_char_select_event(evt: Dictionary) -> void:
	if not peer_connected:
		return
	var payload := evt.duplicate(true)
	payload["t"] = "cs"
	send_ctrl(payload)


func send_launch_match(stage_id: StringName, p1_id: StringName, p2_id: StringName, t1_ids: Array = [], t2_ids: Array = []) -> void:
	if not peer_connected:
		return
	local_match_ready = false
	remote_match_ready = false
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	send_ctrl({
		"t": "launch",
		"stage": String(stage_id),
		"p1": String(p1_id),
		"p2": String(p2_id),
		"t1": t1_ids,
		"t2": t2_ids,
		"mode": match_mode,
		"delay": input_delay,
		"seed": match_seed,
	})


func request_rematch() -> void:
	if _screen_transition_locked or not peer_connected:
		return
	var cs_changed := local_char_select_ready
	local_char_select_ready = false
	local_rematch_ready = true
	send_ctrl({"t": "vote", "v": "rematch"})
	if cs_changed:
		char_select_status_updated.emit(local_char_select_ready, remote_char_select_ready)
	rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
	if local_rematch_ready and remote_rematch_ready and is_host:
		_trigger_synced_rematch()


func request_return_to_char_select() -> bool:
	if _screen_transition_locked or not peer_connected:
		return false
	var rm_changed := local_rematch_ready
	local_rematch_ready = false
	local_char_select_ready = true
	send_ctrl({"t": "vote", "v": "char_select"})
	if rm_changed:
		rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
	char_select_status_updated.emit(local_char_select_ready, remote_char_select_ready)
	if local_char_select_ready and remote_char_select_ready and is_host:
		_trigger_synced_char_select()
	return true


func reset_rematch_flags() -> void:
	local_rematch_ready = false
	remote_rematch_ready = false
	local_char_select_ready = false
	remote_char_select_ready = false
	_screen_transition_locked = false


func _trigger_synced_char_select() -> void:
	if _screen_transition_locked:
		return
	_screen_transition_locked = true
	local_match_ready = false
	remote_match_ready = false
	local_rematch_ready = false
	remote_rematch_ready = false
	local_char_select_ready = false
	remote_char_select_ready = false
	if match_mode == GameState.TOURNAMENT:
		var coin_host_p1 := (randi() % 2) == 0
		set_online_side_assignment(coin_host_p1)
		send_ctrl({"t": "back_cs_go", "host_p1": host_is_p1, "rq": is_random_queue_match})
		GameState.start_online_tournament_setup()
	else:
		send_ctrl({"t": "back_cs_go"})
		GameState.start_online_character_select()


func _trigger_synced_rematch() -> void:
	if _screen_transition_locked:
		return
	_screen_transition_locked = true
	local_match_ready = false
	remote_match_ready = false
	if auto_delay_enabled or is_random_queue_match:
		input_delay = recommended_delay_for_ping(ping_ms)
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	local_rematch_ready = false
	remote_rematch_ready = false
	local_char_select_ready = false
	remote_char_select_ready = false
	if match_mode == GameState.TOURNAMENT:
		var coin_host_p1 := (randi() % 2) == 0
		set_online_side_assignment(coin_host_p1)
		send_ctrl({
			"t": "rematch_go",
			"seed": match_seed,
			"delay": input_delay,
			"t_new": true,
			"host_p1": host_is_p1,
			"rq": is_random_queue_match,
		})
		GameState.start_online_tournament_setup()
	else:
		send_ctrl({"t": "rematch_go", "seed": match_seed, "delay": input_delay, "t_new": false})
		GameState.restart_match()


# =========================================================================
# ROLLBACK MATCH TICK DRIVER
# =========================================================================

func start_match_rollback() -> void:
	reset_rematch_flags()
	local_match_ready = true
	tournament_paused = false
	_match_ready_resend_accum = 0.0
	_last_sync_hash_frame = -1
	_resync_cooldown_msec = 0
	_resync_barrier_until_msec = 0
	rollback.start(local_player_index, input_delay)
	if peer_connected:
		send_ctrl({"t": "m_ready"})


func stop_match_rollback() -> void:
	local_match_ready = false
	remote_match_ready = false
	_match_ready_wait_elapsed = 0.0
	tournament_paused = false
	_active_match = null
	_last_sync_hash_frame = -1
	_pending_sync_hashes.clear()
	if rollback != null:
		rollback.stop()


## Called once per 60 Hz physics tick from Match._physics_process when online.
func tick_online_match(match_node: Match, local_input: InputSource) -> void:
	if not online_active:
		return
	_active_match = match_node
	poll_network()
	if not peer_connected:
		return
	if not rollback.active:
		start_match_rollback()

	# Freeze simulation cleanly while BOTH players are in Online Tournament Pause!
	if tournament_paused:
		rollback.touch_remote_clock()
		telemetry_updated.emit(ping_ms, 0, false)
		return

	# Match-start barrier: wait until BOTH peers have finished the VS loading screen
	# so neither side runs ahead & stalls before the opponent enters Match!
	if not remote_match_ready:
		rollback.touch_remote_clock()
		telemetry_updated.emit(ping_ms, 0, true)
		return

	# Brief Host resync barrier so Client receives & imports PKT_STATE_SYNC before Host races ahead!
	if is_host and _resync_barrier_until_msec > 0:
		if Time.get_ticks_msec() < _resync_barrier_until_msec:
			rollback.touch_remote_clock()
			telemetry_updated.emit(ping_ms, 0, true)
			return
		_resync_barrier_until_msec = 0

	var local_bits := local_input.sample_bits() if local_input != null else 0
	var bundle: Array = rollback.record_local_input(local_bits)
	_send_input_bundle(bundle)

	rollback.tick(match_node, local_bits, ping_ms)
	telemetry_updated.emit(ping_ms, rollback.last_rollback_depth, rollback.is_stalled)

	# Host broadcasts periodic deterministic state checksum every 30 confirmed frames (0.5s).
	# Client verifies deferred hashes AFTER rollback.tick() so normal rollbacks never cause false resyncs!
	if is_host:
		var check_f: int = mini(int(rollback.last_confirmed_remote), int(rollback.current_frame) - 1)
		if check_f >= 10 and check_f >= _last_sync_hash_frame + 30:
			var h: int = int(rollback.get_snapshot_hash(check_f))
			if h >= 0:
				_last_sync_hash_frame = check_f
				_send_sync_hash(check_f, h)
	else:
		var need_resync := false
		var req_frame := int(rollback.current_frame)
		if not _pending_sync_hashes.is_empty():
			var kept_hashes: Array = []
			for pair in _pending_sync_hashes:
				var chk_f := int(pair[0])
				var host_h := int(pair[1])
				if chk_f <= int(rollback.last_confirmed_remote) + 1:
					var local_h: int = rollback.get_snapshot_hash(chk_f)
					if local_h >= 0 and local_h != host_h:
						need_resync = true
						req_frame = chk_f
				elif chk_f >= int(rollback.current_frame) - RollbackSession.RING_SIZE:
					kept_hashes.append(pair)
			_pending_sync_hashes = kept_hashes
		var lag_behind: int = int(rollback.remote_latest_frame) - int(rollback.current_frame)
		if lag_behind > 32 or rollback.stall_duration_msec() >= 1500:
			need_resync = true
		if need_resync and Time.get_ticks_msec() - _resync_cooldown_msec > 1200:
			_resync_cooldown_msec = Time.get_ticks_msec()
			send_ctrl({"t": "resync_req", "f": req_frame})

	if rollback.timed_out:
		var reason := "Opponent connection timed out."
		var was_rq := is_random_queue_match
		var prev_mode := match_mode
		disconnect_session(false)
		last_disconnect_reason = reason
		last_disconnect_was_rq = was_rq
		last_rq_mode = prev_mode
		peer_disconnected_notice.emit(reason)


# =========================================================================
# PACKET POLLING, ENCODING & RELIABLE CONTROL CHANNEL
# =========================================================================

func poll_network() -> void:
	if _embedded_relay != null:
		_embedded_relay.poll()
	if _enet != null:
		_enet.poll()
		while _enet != null and _enet.get_available_packet_count() > 0:
			var pkt := _enet.get_packet()
			if pkt.size() > 0:
				_on_raw_game_packet(pkt)
	elif _relay_ws != null:
		_relay_ws.poll()
		if _relay_ws == null:
			return
		var st := _relay_ws.get_ready_state()
		if st == WebSocketPeer.STATE_OPEN:
			if not _ws_opened:
				_ws_opened = true
				_ws_connect_elapsed = 0.0
				relay_health_state = "ONLINE"
				relay_health_updated.emit(relay_health_state, queue_counts)
				if _relay_pending_op == ROP_CREATE_ROOM:
					_send_relay_frame(ROP_CREATE_ROOM, PackedByteArray())
					_set_status("CREATING ONLINE ROOM...")
				elif _relay_pending_op == ROP_JOIN_ROOM:
					_send_relay_frame(ROP_JOIN_ROOM, room_code.to_ascii_buffer())
					_set_status("JOINING ONLINE ROOM %s..." % room_code)
				elif _relay_pending_op == ROP_QUEUE_JOIN:
					var qpay := PackedByteArray([match_mode & 0xFF])
					qpay.append_array(player_name.to_utf8_buffer())
					_send_relay_frame(ROP_QUEUE_JOIN, qpay)
					_set_status("SEARCHING FOR OPPONENT...")
			while _relay_ws != null and _relay_ws.get_ready_state() == WebSocketPeer.STATE_OPEN and _relay_ws.get_available_packet_count() > 0:
				var pkt := _relay_ws.get_packet()
				if pkt.size() > 0:
					_on_relay_packet(pkt)
		elif st == WebSocketPeer.STATE_CLOSED:
			# Render free-tier cold starts often return HTTP 502/503 within 2-5s; retry cleanly before failing!
			if not _ws_opened and not _ws_target_url.is_empty() and _ws_connect_elapsed < 42.0:
				_relay_ws = null
				_ws_retry_cooldown = 3.5
				_set_status("WAKING CLOUD RELAY SERVER... RETRYING...")
				return
			var was_conn := peer_connected
			var was_rq := is_random_queue_match
			var prev_mode := match_mode
			var failed_url := relay_host
			disconnect_session(false)
			if was_conn:
				last_disconnect_reason = "Connection to relay server was lost."
				last_disconnect_was_rq = was_rq
				last_rq_mode = prev_mode
				_set_status("DISCONNECTED FROM RELAY SERVER")
				peer_disconnected_notice.emit(last_disconnect_reason)
			else:
				_set_status("RELAY ERROR: COULD NOT REACH %s — CHECK URL OR INTERNET" % failed_url)
	elif _relay_udp != null:
		while _relay_udp != null and _relay_udp.get_available_packet_count() > 0:
			var pkt := _relay_udp.get_packet()
			_on_relay_packet(pkt)


func _on_enet_peer_connected(id: int) -> void:
	_clear_peer_session_buffers()
	_enet_remote_id = id if is_host else 1
	peer_connected = true
	_last_peer_rx_msec = Time.get_ticks_msec()
	ping_ms = 0
	_rapid_ping_left = 4
	_rapid_ping_accum = 0.12
	_stop_lan_broadcaster()
	_set_status("CHALLENGER CONNECTED! READY TO ENTER ARENA.")
	peer_ready_changed.emit(true, is_host)
	send_ctrl({"t": "hello", "name": player_name})
	_send_ping()
	if is_host:
		sync_lobby_config(match_mode, input_delay)


func _on_enet_peer_disconnected(_id: int) -> void:
	var was_conn := peer_connected
	var was_host := is_host
	var was_rq := is_random_queue_match
	var prev_mode := match_mode
	last_disconnect_reason = "Opponent disconnected."
	last_disconnect_was_rq = was_rq
	last_rq_mode = prev_mode
	if not was_host or was_rq:
		disconnect_session(false)
		_set_status("OPPONENT DISCONNECTED")
		peer_ready_changed.emit(false, false)
	else:
		_reset_host_waiting_for_challenger("OPPONENT DISCONNECTED — WAITING FOR NEW CHALLENGER...")
	if was_conn:
		peer_disconnected_notice.emit(last_disconnect_reason)


func _resolve_ipv4(host_str: String) -> String:
	var h := host_str.strip_edges()
	if h.is_empty() or h.to_lower() == "localhost":
		return "127.0.0.1"
	if h.is_valid_ip_address():
		return h
	var resolved := IP.resolve_hostname(h, IP.TYPE_IPV4)
	if not resolved.is_empty() and resolved.is_valid_ip_address():
		return resolved
	return ""


func _open_ws_relay(ws_url: String) -> Error:
	_relay_ws = WebSocketPeer.new()
	_relay_ws.inbound_buffer_size = 262144
	_relay_ws.outbound_buffer_size = 262144
	_ws_opened = false
	_ws_connect_elapsed = 0.0
	_ws_retry_done = false
	_ws_target_url = ws_url
	var err := _relay_ws.connect_to_url(ws_url)
	if err != OK:
		_relay_ws = null
		_set_status("INVALID RELAY URL: %s (ERR %d)" % [ws_url, err])
		return err
	return OK


func _open_relay_socket(target_host: String = "", target_port: int = 0) -> Error:
	var use_host := relay_host if target_host.is_empty() else target_host
	var use_port := relay_port if target_port <= 0 else target_port
	var ip_v4 := _resolve_ipv4(use_host)
	if ip_v4.is_empty():
		_set_status("COULD NOT RESOLVE RELAY HOST: %s" % use_host.to_upper())
		return ERR_CANT_RESOLVE
	_relay_udp = PacketPeerUDP.new()
	var err := _relay_udp.bind(0)
	if err != OK:
		_relay_udp.close()
		_relay_udp = null
		_set_status("FAILED TO OPEN UDP SOCKET (ERR %d)" % err)
		return err
	err = _relay_udp.set_dest_address(ip_v4, use_port)
	if err != OK:
		_relay_udp.close()
		_relay_udp = null
		_set_status("INVALID RELAY ADDRESS %s:%d" % [use_host, use_port])
		return err
	return OK


func _send_relay_frame(op: int, payload: PackedByteArray) -> void:
	var buf := PackedByteArray([RELAY_MAGIC[0], RELAY_MAGIC[1], RELAY_MAGIC[2], RELAY_MAGIC[3], op])
	if payload.size() > 0:
		buf.append_array(payload)
	if _relay_ws != null:
		if _relay_ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_relay_ws.put_packet(buf)
	elif _relay_udp != null:
		_relay_udp.put_packet(buf)


func _on_relay_packet(pkt: PackedByteArray) -> void:
	if pkt.size() < 5:
		return
	if pkt[0] != RELAY_MAGIC[0] or pkt[1] != RELAY_MAGIC[1] or pkt[2] != RELAY_MAGIC[2] or pkt[3] != RELAY_MAGIC[3]:
		return
	var op := pkt[4]
	var body := pkt.slice(5)
	match op:
		ROP_ROOM_CREATED:
			_relay_pending_op = 0
			room_code = body.get_string_from_ascii().strip_edges().to_upper()
			if is_queuing or queue_ready_check_active:
				is_host = true
				local_player_index = 1
				is_random_queue_match = true
			else:
				_set_status("ROOM %s READY — SHARE CODE WITH OPPONENT" % room_code)
				room_code_received.emit(room_code)
		ROP_ROOM_JOINED:
			var was_q := is_queuing or queue_ready_check_active
			_relay_pending_op = 0
			is_queuing = false
			queue_ready_check_active = false
			is_host = false
			local_player_index = 2
			_clear_peer_session_buffers()
			room_code = body.get_string_from_ascii().strip_edges().to_upper()
			peer_connected = true
			_last_peer_rx_msec = Time.get_ticks_msec()
			ping_ms = 0
			_rapid_ping_left = 4
			_rapid_ping_accum = 0.12
			if was_q and not queue_ready_opp_name.is_empty():
				remote_player_name = queue_ready_opp_name
				remote_name_updated.emit(remote_player_name)
			_set_status("MATCH ACCEPTED! MEASURING PING..." if was_q else ("JOINED ROOM %s — CONNECTED TO HOST!" % room_code))
			peer_ready_changed.emit(true, false)
			send_ctrl({"t": "hello", "name": player_name})
			_send_ping()
			if was_q:
				is_random_queue_match = true
				last_rq_mode = match_mode
				queue_matched.emit(false, match_mode)
		ROP_PEER_JOINED:
			var was_q := is_queuing or queue_ready_check_active
			_relay_pending_op = 0
			is_queuing = false
			queue_ready_check_active = false
			_clear_peer_session_buffers()
			is_host = true
			local_player_index = 1
			peer_connected = true
			_last_peer_rx_msec = Time.get_ticks_msec()
			ping_ms = 0
			_rapid_ping_left = 4
			_rapid_ping_accum = 0.12
			if was_q and not queue_ready_opp_name.is_empty():
				remote_player_name = queue_ready_opp_name
				remote_name_updated.emit(remote_player_name)
			_set_status("MATCH ACCEPTED! MEASURING PING..." if was_q else ("CHALLENGER JOINED ROOM %s!" % room_code))
			peer_ready_changed.emit(true, true)
			send_ctrl({"t": "hello", "name": player_name})
			_send_ping()
			sync_lobby_config(match_mode, input_delay)
			if was_q:
				is_random_queue_match = true
				last_rq_mode = match_mode
				queue_matched.emit(true, match_mode)
		ROP_QUEUE_STATUS:
			_relay_pending_op = 0
			queue_waiting_count = int(body[0]) if body.size() >= 1 else 1
			if body.size() >= 4:
				queue_counts[1] = int(body[1])
				queue_counts[5] = int(body[2])
				queue_counts[6] = int(body[3])
				queue_counts_updated.emit(queue_counts)
			_set_status("IN RANDOM QUEUE (%d WAITING) — SEARCHING FOR OPPONENT..." % queue_waiting_count)
		ROP_QUEUE_MATCH_FOUND:
			_relay_pending_op = 0
			var mf_mode := int(body[0]) if body.size() >= 1 else match_mode
			var mf_role := int(body[1]) if body.size() >= 2 else 2
			var mf_sec := float(int(body[2])) if body.size() >= 3 else 12.0
			var mf_opp := "OPPONENT"
			if body.size() > 3:
				var parsed_opp := body.slice(3).get_string_from_utf8().strip_edges().to_upper().left(14)
				if not parsed_opp.is_empty():
					mf_opp = parsed_opp
			match_mode = mf_mode
			queue_ready_check_active = true
			queue_ready_is_host = (mf_role == 1)
			queue_ready_check_total = maxf(5.0, mf_sec)
			queue_ready_check_remaining = queue_ready_check_total
			queue_local_accepted = false
			queue_remote_accepted = false
			queue_ready_opp_name = mf_opp
			_set_status("MATCH FOUND! ACCEPT WITHIN %dS!" % int(mf_sec))
			queue_match_found.emit(mf_mode, queue_ready_is_host, queue_ready_check_total, mf_opp)
		ROP_QUEUE_ACCEPT_STATE:
			if body.size() >= 2 and queue_ready_check_active:
				var h_acc := int(body[0]) == 1
				var g_acc := int(body[1]) == 1
				queue_local_accepted = h_acc if queue_ready_is_host else g_acc
				queue_remote_accepted = g_acc if queue_ready_is_host else h_acc
				queue_accept_state_changed.emit(queue_local_accepted, queue_remote_accepted)
		ROP_QUEUE_REQUEUED:
			var rq_reason := body.get_string_from_utf8().strip_edges()
			if rq_reason.is_empty():
				rq_reason = "OPPONENT DID NOT ACCEPT — RETURNED TO PRIORITY QUEUE!"
			queue_ready_check_active = false
			queue_local_accepted = false
			queue_remote_accepted = false
			queue_ready_opp_name = "OPPONENT"
			is_queuing = true
			_set_status(rq_reason)
			queue_requeued.emit(rq_reason)
		ROP_QUEUE_COUNTS:
			if body.size() >= 3:
				queue_counts[1] = int(body[0])
				queue_counts[5] = int(body[1])
				queue_counts[6] = int(body[2])
				queue_counts_updated.emit(queue_counts)
		ROP_ROOM_ERROR:
			_relay_pending_op = 0
			var msg := body.get_string_from_utf8()
			disconnect_session(false)
			_set_status("RELAY ERROR: %s" % msg.to_upper())
		ROP_RELAY_DATA:
			if body.size() > 0:
				_on_raw_game_packet(body)
		ROP_PEER_LEFT:
			var was_conn := peer_connected
			var was_host := is_host
			var was_rq := is_random_queue_match
			var prev_mode := match_mode
			var prev_code := room_code
			last_disconnect_reason = "Opponent left the match." if was_rq else ("Host closed room %s." % prev_code if not was_host else "Opponent left room %s." % prev_code)
			last_disconnect_was_rq = was_rq
			last_rq_mode = prev_mode
			if was_rq or not was_host:
				disconnect_session(false)
				_set_status(last_disconnect_reason.to_upper())
				peer_ready_changed.emit(false, false)
			else:
				_reset_host_waiting_for_challenger("OPPONENT LEFT ROOM %s — WAITING FOR NEW CHALLENGER..." % prev_code)
			if was_conn:
				peer_disconnected_notice.emit(last_disconnect_reason)


func _send_raw_game_packet(bytes: PackedByteArray, reliable: bool) -> void:
	if not online_active or not peer_connected:
		return
	if _enet != null:
		if _enet.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
			return
		var target := _enet_remote_id if is_host else 1
		if target <= 0:
			return
		_enet.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)
		_enet.set_target_peer(target)
		_enet.put_packet(bytes)
	elif _relay_ws != null or _relay_udp != null:
		_send_relay_frame(ROP_RELAY_DATA, bytes)


func _send_input_bundle(bundle: Array) -> void:
	var spb := StreamPeerBuffer.new()
	spb.put_u8(PKT_INPUT)
	spb.put_u16(int(rollback.resync_epoch) & 0xFFFF)
	spb.put_u32(maxi(0, rollback.current_frame))
	spb.put_32(rollback.last_confirmed_remote)
	var cnt := mini(bundle.size(), 30)
	spb.put_u8(cnt)
	for i in cnt:
		var pair: Array = bundle[i]
		spb.put_u32(int(pair[0]))
		spb.put_u16(int(pair[1]) & 0xFFFF)
	_send_raw_game_packet(spb.data_array, false)


func _send_sync_hash(frame: int, state_hash: int) -> void:
	var spb := StreamPeerBuffer.new()
	spb.put_u8(PKT_SYNC_HASH)
	spb.put_u32(maxi(0, frame))
	spb.put_u32(state_hash & 0x7FFFFFFF)
	_send_raw_game_packet(spb.data_array, false)


func _send_authoritative_state_sync(sync_frame: int, state: Dictionary, epoch: int) -> void:
	var raw_payload := var_to_bytes({"f": sync_frame, "e": epoch, "s": state})
	var compressed := raw_payload.compress(FileAccess.COMPRESSION_ZSTD)
	var use_comp := compressed.size() > 0 and compressed.size() < raw_payload.size()
	var body := compressed if use_comp else raw_payload
	var spb := StreamPeerBuffer.new()
	spb.put_u8(PKT_STATE_SYNC)
	spb.put_u8(1 if use_comp else 0)
	spb.put_u32(raw_payload.size())
	spb.put_u32(body.size())
	spb.put_data(body)
	_send_raw_game_packet(spb.data_array, true)


func _send_ping() -> void:
	var spb := StreamPeerBuffer.new()
	spb.put_u8(PKT_PING)
	spb.put_u32(Time.get_ticks_msec() & 0xFFFFFFFF)
	_send_raw_game_packet(spb.data_array, false)


func send_ctrl(dict: Dictionary) -> void:
	if not peer_connected:
		return
	var seq := _next_ctrl_seq
	_next_ctrl_seq = (_next_ctrl_seq % 65000) + 1
	var json_bytes := JSON.stringify(dict).to_utf8_buffer()
	var spb := StreamPeerBuffer.new()
	spb.put_u8(PKT_CTRL)
	spb.put_u16(seq)
	spb.put_u16(json_bytes.size())
	spb.put_data(json_bytes)
	var pkt := spb.data_array
	_send_raw_game_packet(pkt, true)
	if transport == Transport.RELAY:
		_pending_ctrl[seq] = {"bytes": pkt, "last_sent": Time.get_ticks_msec(), "retries": 0}


func _pump_pending_ctrl() -> void:
	if _pending_ctrl.is_empty():
		return
	var now := Time.get_ticks_msec()
	var expired: Array = []
	for seq in _pending_ctrl.keys():
		var item: Dictionary = _pending_ctrl[seq]
		if now - int(item["last_sent"]) >= 120:
			item["last_sent"] = now
			item["retries"] = int(item["retries"]) + 1
			if int(item["retries"]) > 25:
				expired.append(seq)
			else:
				_send_raw_game_packet(item["bytes"] as PackedByteArray, true)
	for seq in expired:
		_pending_ctrl.erase(seq)


func _on_raw_game_packet(pkt: PackedByteArray) -> void:
	_last_peer_rx_msec = Time.get_ticks_msec()
	var spb := StreamPeerBuffer.new()
	spb.data_array = pkt
	var op := spb.get_u8()
	match op:
		PKT_INPUT:
			if pkt.size() < 12:
				return
			var pkt_epoch := spb.get_u16()
			var peer_latest := spb.get_u32()
			var peer_acked := spb.get_32()
			var cnt := spb.get_u8()
			var entries: Array = []
			for _i in cnt:
				if spb.get_available_bytes() < 6:
					break
				var f := spb.get_u32()
				var b := spb.get_u16()
				entries.append([f, b])
			# Drop stale pre-resync inputs so neither side poisons post-resync simulation!
			if pkt_epoch != (int(rollback.resync_epoch) & 0xFFFF):
				return
			if is_host and _resync_barrier_until_msec > 0:
				return
			# Receiving any current-epoch input packet from opponent also proves opponent is in the match!
			if local_match_ready and not remote_match_ready:
				remote_match_ready = true
			rollback.receive_remote_bundle(peer_latest, entries, peer_acked)
		PKT_PING:
			if pkt.size() < 5:
				return
			var sent_ms := spb.get_u32()
			var reply := StreamPeerBuffer.new()
			reply.put_u8(PKT_PONG)
			reply.put_u32(sent_ms)
			_send_raw_game_packet(reply.data_array, false)
		PKT_PONG:
			if pkt.size() < 5:
				return
			var sent_ms := spb.get_u32()
			var now_ms := Time.get_ticks_msec() & 0xFFFFFFFF
			if now_ms >= sent_ms:
				var rtt := int(now_ms - sent_ms)
				ping_ms = rtt if ping_ms == 0 else int(round(lerpf(float(ping_ms), float(rtt), 0.35)))
		PKT_CTRL:
			if pkt.size() < 5:
				return
			var seq := spb.get_u16()
			var jlen := spb.get_u16()
			if spb.get_available_bytes() < jlen:
				return
			# Always ACK back (even on duplicate so sender stops retrying)
			if transport == Transport.RELAY:
				var ack := StreamPeerBuffer.new()
				ack.put_u8(PKT_CTRL_ACK)
				ack.put_u16(seq)
				_send_raw_game_packet(ack.data_array, false)
			if _seen_ctrl_seqs.has(seq):
				return
			_seen_ctrl_seqs[seq] = Time.get_ticks_msec()
			if _seen_ctrl_seqs.size() > 200:
				var cutoff := Time.get_ticks_msec() - 15000
				var stale_seqs: Array = []
				for sk in _seen_ctrl_seqs.keys():
					if int(_seen_ctrl_seqs[sk]) < cutoff and int(sk) != seq:
						stale_seqs.append(sk)
				for sk in stale_seqs:
					_seen_ctrl_seqs.erase(sk)
				if _seen_ctrl_seqs.size() > 256:
					var keep_recent: Dictionary = {}
					for sk in _seen_ctrl_seqs.keys():
						var dist := (seq - int(sk) + 65000) % 65000
						if dist <= 128:
							keep_recent[sk] = _seen_ctrl_seqs[sk]
					_seen_ctrl_seqs = keep_recent
			var res := spb.get_data(jlen)
			if res[0] != OK:
				return
			var txt := (res[1] as PackedByteArray).get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(txt)
			if parsed is Dictionary:
				_handle_ctrl_message(parsed as Dictionary)
		PKT_CTRL_ACK:
			if pkt.size() < 3:
				return
			var seq := spb.get_u16()
			_pending_ctrl.erase(seq)
		PKT_SYNC_HASH:
			if is_host or pkt.size() < 9:
				return
			var chk_frame := spb.get_u32()
			var host_hash := spb.get_u32()
			if _pending_sync_hashes.size() < 16:
				_pending_sync_hashes.append([chk_frame, host_hash])
		PKT_STATE_SYNC:
			if is_host or pkt.size() < 10:
				return
			var is_comp := spb.get_u8() == 1
			var raw_len := spb.get_u32()
			var plen := spb.get_u32()
			if raw_len <= 0 or raw_len > 524288 or plen <= 0 or spb.get_available_bytes() < plen:
				return
			var raw_res := spb.get_data(plen)
			if raw_res[0] != OK:
				return
			var data_bytes: PackedByteArray = raw_res[1] as PackedByteArray
			if is_comp:
				data_bytes = data_bytes.decompress(raw_len, FileAccess.COMPRESSION_ZSTD)
				if data_bytes.is_empty():
					return
			var decoded: Variant = bytes_to_var(data_bytes)
			if decoded is Dictionary and _active_match != null and is_instance_valid(_active_match):
				var d: Dictionary = decoded
				var sf := int(d.get("f", 0))
				var ep := int(d.get("e", int(rollback.resync_epoch) + 1)) & 0xFFFF
				var st: Variant = d.get("s", {})
				if st is Dictionary:
					rollback.resync_epoch = ep
					_pending_sync_hashes.clear()
					rollback.apply_authoritative_resync(_active_match, sf, st as Dictionary, false)
					_resync_cooldown_msec = Time.get_ticks_msec()
					send_ctrl({"t": "resync_ack", "f": sf, "e": ep})


func _handle_ctrl_message(msg: Dictionary) -> void:
	var t := String(msg.get("t", ""))
	match t:
		"hello":
			var rn := String(msg.get("name", "OPPONENT")).strip_edges().to_upper().left(14)
			if not rn.is_empty():
				remote_player_name = rn
				remote_name_updated.emit(remote_player_name)
		"cfg":
			match_mode = int(msg.get("mode", 1))
			input_delay = clampi(int(msg.get("delay", 2)), 0, 4)
			match_seed = int(msg.get("seed", match_seed))
			lobby_config_updated.emit(msg)
		"goto_cs":
			_screen_transition_locked = false
			match_mode = int(msg.get("mode", 1))
			input_delay = clampi(int(msg.get("delay", 2)), 0, 4)
			match_seed = int(msg.get("seed", match_seed))
			is_random_queue_match = bool(msg.get("rq", is_random_queue_match))
			var hn_cs := String(msg.get("host_name", "")).strip_edges().to_upper().left(14)
			if not hn_cs.is_empty():
				remote_player_name = hn_cs
				remote_name_updated.emit(remote_player_name)
			set_online_side_assignment(bool(msg.get("host_p1", true)))
			GameState.start_online_character_select()
		"goto_t_setup":
			_screen_transition_locked = false
			match_mode = int(msg.get("mode", GameState.TOURNAMENT))
			input_delay = clampi(int(msg.get("delay", 2)), 0, 4)
			match_seed = int(msg.get("seed", match_seed))
			is_random_queue_match = bool(msg.get("rq", is_random_queue_match))
			var hn_ts := String(msg.get("host_name", "")).strip_edges().to_upper().left(14)
			if not hn_ts.is_empty():
				remote_player_name = hn_ts
				remote_name_updated.emit(remote_player_name)
			set_online_side_assignment(bool(msg.get("host_p1", true)))
			GameState.start_online_tournament_setup()
		"cs":
			if char_select_event.get_connections().is_empty():
				if _pending_cs_events.size() < 64:
					_pending_cs_events.append(msg)
			else:
				char_select_event.emit(msg)
		"t_ev":
			if tournament_event.get_connections().is_empty():
				if _pending_t_events.size() < 64:
					_pending_t_events.append(msg)
			else:
				tournament_event.emit(msg)
		"t_pause":
			tournament_pause_event.emit(msg)
		"launch":
			local_match_ready = false
			remote_match_ready = false
			match_mode = int(msg.get("mode", match_mode))
			input_delay = clampi(int(msg.get("delay", input_delay)), 0, 4)
			match_seed = int(msg.get("seed", match_seed))
			if match_launch_received.get_connections().is_empty():
				_pending_match_launch = msg.duplicate(true)
			else:
				match_launch_received.emit(msg)
		"m_ready":
			remote_match_ready = true
			if local_match_ready:
				send_ctrl({"t": "m_ready_ack"})
		"m_ready_ack":
			remote_match_ready = true
		"resync_req":
			if is_host and _active_match != null and is_instance_valid(_active_match):
				var sf: int = rollback.current_frame
				var st: Dictionary = _active_match.export_state()
				rollback.resync_epoch = (int(rollback.resync_epoch) + 1) & 0xFFFF
				rollback.apply_authoritative_resync(_active_match, sf, st, false)
				_last_sync_hash_frame = sf
				_resync_barrier_until_msec = Time.get_ticks_msec() + 400
				_send_authoritative_state_sync(sf, st, rollback.resync_epoch)
		"resync_ack":
			if is_host and int(msg.get("e", rollback.resync_epoch)) == (int(rollback.resync_epoch) & 0xFFFF):
				_resync_barrier_until_msec = 0
		"vote":
			if _screen_transition_locked:
				return
			var v := String(msg.get("v", ""))
			if v == "rematch":
				var cs_changed := remote_char_select_ready
				remote_char_select_ready = false
				remote_rematch_ready = true
				if cs_changed:
					char_select_status_updated.emit(local_char_select_ready, remote_char_select_ready)
				rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
				if local_rematch_ready and remote_rematch_ready and is_host:
					_trigger_synced_rematch()
			elif v == "char_select":
				var rm_changed := remote_rematch_ready
				remote_rematch_ready = false
				remote_char_select_ready = true
				if rm_changed:
					rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
				char_select_status_updated.emit(local_char_select_ready, remote_char_select_ready)
				if local_char_select_ready and remote_char_select_ready and is_host:
					_trigger_synced_char_select()
		"rematch":
			if _screen_transition_locked:
				return
			remote_char_select_ready = false
			remote_rematch_ready = true
			char_select_status_updated.emit(local_char_select_ready, remote_char_select_ready)
			rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
			if local_rematch_ready and remote_rematch_ready and is_host:
				_trigger_synced_rematch()
		"rematch_go":
			if _screen_transition_locked:
				return
			_screen_transition_locked = true
			local_match_ready = false
			remote_match_ready = false
			match_seed = int(msg.get("seed", match_seed))
			if msg.has("delay"):
				input_delay = clampi(int(msg.get("delay", input_delay)), 0, 4)
			local_rematch_ready = false
			remote_rematch_ready = false
			local_char_select_ready = false
			remote_char_select_ready = false
			if bool(msg.get("t_new", false)):
				is_random_queue_match = bool(msg.get("rq", is_random_queue_match))
				set_online_side_assignment(bool(msg.get("host_p1", true)))
				GameState.start_online_tournament_setup()
			else:
				GameState.restart_match()
		"back_cs":
			# Treat legacy back_cs as a mutual-consent vote instead of unilaterally pulling both players!
			if _screen_transition_locked:
				return
			remote_rematch_ready = false
			remote_char_select_ready = true
			rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
			char_select_status_updated.emit(local_char_select_ready, remote_char_select_ready)
			if local_char_select_ready and remote_char_select_ready and is_host:
				_trigger_synced_char_select()
		"back_cs_go":
			if _screen_transition_locked:
				return
			_screen_transition_locked = true
			local_match_ready = false
			remote_match_ready = false
			local_rematch_ready = false
			remote_rematch_ready = false
			local_char_select_ready = false
			remote_char_select_ready = false
			if match_mode == GameState.TOURNAMENT:
				if msg.has("host_p1"):
					set_online_side_assignment(bool(msg.get("host_p1", true)))
				GameState.start_online_tournament_setup()
			else:
				GameState.start_online_character_select()
		"bye":
			var reason := String(msg.get("reason", "Opponent disconnected."))
			if is_host and not is_random_queue_match:
				last_disconnect_reason = reason
				last_disconnect_was_rq = false
				last_rq_mode = match_mode
				var status_msg := "OPPONENT LEFT ROOM %s — WAITING FOR NEW CHALLENGER..." % room_code if not room_code.is_empty() else "OPPONENT LEFT — WAITING FOR NEW CHALLENGER..."
				_reset_host_waiting_for_challenger(status_msg)
				peer_disconnected_notice.emit(reason)
			else:
				_trigger_peer_lost(reason)


# =========================================================================
# PERSISTED NET SETTINGS & HELPERS
# =========================================================================

func _set_status(txt: String) -> void:
	status_text = txt
	status_changed.emit(txt)


func _load_net_settings() -> void:
	var cfg := ConfigFile.new()
	var dirty := false
	if cfg.load(NET_SETTINGS_PATH) != OK:
		relay_host = DEFAULT_RELAY_URL
		_save_net_settings()
		return
	var saved_relay := String(cfg.get_value("net", "relay_host", DEFAULT_RELAY_URL)).strip_edges()
	var low_r := saved_relay.to_lower()
	if saved_relay.is_empty() or low_r == "127.0.0.1" or low_r == "localhost" \
			or low_r.begins_with("ws://127.0.0.1") or low_r.begins_with("ws://localhost") \
			or low_r.find("gamedes1-gunarok-relay") != -1:
		relay_host = DEFAULT_RELAY_URL
		dirty = true
	else:
		relay_host = saved_relay
	relay_port = int(cfg.get_value("net", "relay_port", DEFAULT_RELAY_PORT))
	last_direct_ip = String(cfg.get_value("net", "direct_ip", "127.0.0.1"))
	last_direct_port = int(cfg.get_value("net", "direct_port", DEFAULT_GAME_PORT))
	# Auto-Delay is always active and self-calibrates from live RTT for every player
	input_delay = clampi(int(cfg.get_value("net", "input_delay", 2)), 0, 4)
	auto_delay_enabled = true
	var saved_name := String(cfg.get_value("net", "player_name", "")).strip_edges().to_upper().left(14)
	if saved_name.is_empty() or saved_name in STALE_TEST_NAMES:
		player_name = _generate_default_nickname()
		dirty = true
	else:
		player_name = saved_name
	host_name = player_name
	if dirty:
		_save_net_settings()


func _save_net_settings() -> void:
	if not persist_settings:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("net", "relay_host", relay_host)
	cfg.set_value("net", "relay_port", relay_port)
	cfg.set_value("net", "direct_ip", last_direct_ip)
	cfg.set_value("net", "direct_port", last_direct_port)
	cfg.set_value("net", "input_delay", input_delay)
	cfg.set_value("net", "auto_delay", auto_delay_enabled)
	cfg.set_value("net", "player_name", player_name)
	cfg.save(NET_SETTINGS_PATH)

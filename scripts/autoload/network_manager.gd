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
signal telemetry_updated(ping_ms: int, rollback_depth: int, is_stalled: bool)
signal queue_matched(is_host: bool, mode: int)

enum Transport { NONE, ENET_LAN, ENET_DIRECT, RELAY, WS_RELAY }

const DEFAULT_GAME_PORT := 7777
const LAN_DISCOVERY_PORT := 47292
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

# Rematch & match-start barrier coordination
var local_rematch_ready := false
var remote_rematch_ready := false
var local_match_ready := false
var remote_match_ready := false
var _match_ready_resend_accum := 0.0

# Relay request retry & embedded local relay (so Create Room works out-of-the-box!)
var _embedded_relay = null
var _relay_pending_op := 0
var _relay_retry_accum := 0.0
var _relay_retry_count := 0
var _ws_opened := false
var _ws_connect_elapsed := 0.0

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
	if transport == Transport.WS_RELAY and _relay_ws != null:
		if not _ws_opened:
			_ws_connect_elapsed += delta
			if _ws_connect_elapsed >= 3.5 and _ws_connect_elapsed < 35.0:
				if not status_text.begins_with("WAKING CLOUD RELAY"):
					_set_status("WAKING CLOUD RELAY SERVER... (FREE TIER MAY TAKE ~20S)")
			elif _ws_connect_elapsed >= 35.0:
				var failed_url := relay_host
				disconnect_session(false)
				_set_status("RELAY TIMED OUT AT %s — CHECK SERVER URL" % failed_url)
				return
		else:
			if is_queuing:
				queue_elapsed += delta
			_keepalive_accum += delta
			if _keepalive_accum >= 10.0:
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

	# Periodic RTT ping + reliable control resend + match-ready barrier resend
	if peer_connected:
		if local_match_ready and not remote_match_ready:
			_match_ready_resend_accum += delta
			if _match_ready_resend_accum >= 0.12:
				_match_ready_resend_accum = 0.0
				send_ctrl({"t": "m_ready"})
		_ping_accum += delta
		if _ping_accum >= 0.50:
			_ping_accum = 0.0
			_send_ping()
		_pump_pending_ctrl()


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
	disconnect_session(false)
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
	disconnect_session(false)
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
	disconnect_session(false)
	if not server_host.strip_edges().is_empty():
		relay_host = server_host.strip_edges()
	if server_port > 0:
		relay_port = server_port
	_save_net_settings()

	var ws_url := _normalize_ws_url(relay_host, relay_port)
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
	disconnect_session(false)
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
	disconnect_session(false)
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
	is_host = false
	local_player_index = 2
	peer_connected = false
	room_code = ""
	match_mode = p_mode
	input_delay = clampi(p_delay, 0, 4)
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	_relay_pending_op = ROP_QUEUE_JOIN
	_keepalive_accum = 0.0
	_set_status("CONNECTING TO MATCHMAKING QUEUE...")
	return OK


func cancel_quick_match() -> void:
	if is_queuing and _relay_ws != null and _relay_ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send_relay_frame(ROP_QUEUE_LEAVE, PackedByteArray())
	disconnect_session(false)


func disconnect_session(notify_peer: bool = true) -> void:
	if notify_peer and online_active:
		if peer_connected:
			send_ctrl({"t": "bye", "reason": "Opponent left the session."})
		if is_queuing and _relay_ws != null:
			_send_relay_frame(ROP_QUEUE_LEAVE, PackedByteArray())
		elif (transport == Transport.RELAY and _relay_udp != null) or (transport == Transport.WS_RELAY and _relay_ws != null):
			_send_relay_frame(ROP_LEAVE_ROOM, PackedByteArray())
	if rollback != null:
		rollback.stop()
	if _enet != null:
		if _enet.peer_connected.is_connected(_on_enet_peer_connected):
			_enet.peer_connected.disconnect(_on_enet_peer_connected)
		if _enet.peer_disconnected.is_connected(_on_enet_peer_disconnected):
			_enet.peer_disconnected.disconnect(_on_enet_peer_disconnected)
		_enet.close()
		_enet = null
	if _relay_udp != null:
		_relay_udp.close()
		_relay_udp = null
	if _relay_ws != null:
		_relay_ws.close(1000, "disconnect")
		_relay_ws = null
	_ws_opened = false
	_ws_connect_elapsed = 0.0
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
	local_player_index = 1
	_enet_remote_id = 0
	room_code = ""
	remote_player_name = "OPPONENT"
	ping_ms = 0
	local_rematch_ready = false
	remote_rematch_ready = false
	local_match_ready = false
	remote_match_ready = false
	_relay_pending_op = 0
	_relay_retry_accum = 0.0
	_relay_retry_count = 0
	_pending_ctrl.clear()
	_seen_ctrl_seqs.clear()
	_next_ctrl_seq = 1
	_set_status("OFFLINE")


# =========================================================================
# LAN DISCOVERY (UDP BROADCAST ON PORT 47292)
# =========================================================================

func start_lan_discovery() -> void:
	_lan_hosts.clear()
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
		})
	else:
		set_online_side_assignment(true)
		send_ctrl({
			"t": "goto_cs",
			"mode": match_mode,
			"delay": input_delay,
			"seed": match_seed,
			"host_p1": true,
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
	local_rematch_ready = true
	if peer_connected:
		send_ctrl({"t": "rematch"})
	rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
	if local_rematch_ready and remote_rematch_ready and is_host:
		_trigger_synced_rematch()


func request_return_to_char_select() -> void:
	local_rematch_ready = false
	remote_rematch_ready = false
	if peer_connected:
		send_ctrl({"t": "back_cs"})


func reset_rematch_flags() -> void:
	local_rematch_ready = false
	remote_rematch_ready = false


func _trigger_synced_rematch() -> void:
	local_match_ready = false
	remote_match_ready = false
	match_seed = int(Time.get_ticks_usec() & 0x7FFFFFFF)
	reset_rematch_flags()
	if match_mode == GameState.TOURNAMENT:
		var coin_host_p1 := (randi() % 2) == 0
		set_online_side_assignment(coin_host_p1)
		send_ctrl({
			"t": "rematch_go",
			"seed": match_seed,
			"t_new": true,
			"host_p1": host_is_p1,
			"rq": is_random_queue_match,
		})
		GameState.start_online_tournament_setup()
	else:
		send_ctrl({"t": "rematch_go", "seed": match_seed, "t_new": false})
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
	rollback.start(local_player_index, input_delay)
	if peer_connected:
		send_ctrl({"t": "m_ready"})


func stop_match_rollback() -> void:
	local_match_ready = false
	remote_match_ready = false
	tournament_paused = false
	_active_match = null
	_last_sync_hash_frame = -1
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
		telemetry_updated.emit(ping_ms, 0, true)
		return

	var local_bits := local_input.sample_bits() if local_input != null else 0
	var bundle: Array = rollback.record_local_input(local_bits)
	_send_input_bundle(bundle)

	rollback.tick(match_node, local_bits, ping_ms)
	telemetry_updated.emit(ping_ms, rollback.last_rollback_depth, rollback.is_stalled)

	# Host broadcasts periodic deterministic state checksum every 30 confirmed frames (0.5s).
	# Client auto-requests instant authoritative resync if checksum diverges OR if it lags >32f behind!
	if is_host:
		var check_f: int = mini(int(rollback.last_confirmed_remote), int(rollback.current_frame) - 1)
		if check_f >= 10 and check_f >= _last_sync_hash_frame + 30:
			var h: int = int(rollback.get_snapshot_hash(check_f))
			if h >= 0:
				_last_sync_hash_frame = check_f
				_send_sync_hash(check_f, h)
	else:
		var lag_behind: int = int(rollback.remote_latest_frame) - int(rollback.current_frame)
		if lag_behind > 32 and Time.get_ticks_msec() - _resync_cooldown_msec > 1400:
			_resync_cooldown_msec = Time.get_ticks_msec()
			send_ctrl({"t": "resync_req", "f": int(rollback.current_frame)})

	if rollback.timed_out:
		var reason := "Opponent connection timed out."
		disconnect_session(false)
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
				if _relay_pending_op == ROP_CREATE_ROOM:
					_send_relay_frame(ROP_CREATE_ROOM, PackedByteArray())
					_set_status("CREATING ONLINE ROOM...")
				elif _relay_pending_op == ROP_JOIN_ROOM:
					_send_relay_frame(ROP_JOIN_ROOM, room_code.to_ascii_buffer())
					_set_status("JOINING ONLINE ROOM %s..." % room_code)
				elif _relay_pending_op == ROP_QUEUE_JOIN:
					_send_relay_frame(ROP_QUEUE_JOIN, PackedByteArray([match_mode & 0xFF]))
					_set_status("SEARCHING FOR OPPONENT...")
			while _relay_ws != null and _relay_ws.get_ready_state() == WebSocketPeer.STATE_OPEN and _relay_ws.get_available_packet_count() > 0:
				var pkt := _relay_ws.get_packet()
				if pkt.size() > 0:
					_on_relay_packet(pkt)
		elif st == WebSocketPeer.STATE_CLOSED:
			var was_conn := peer_connected
			var failed_url := relay_host
			disconnect_session(false)
			if was_conn:
				_set_status("DISCONNECTED FROM RELAY SERVER")
				peer_disconnected_notice.emit("Disconnected from relay server.")
			else:
				_set_status("RELAY ERROR: COULD NOT REACH %s — CHECK URL OR INTERNET" % failed_url)
	elif _relay_udp != null:
		while _relay_udp != null and _relay_udp.get_available_packet_count() > 0:
			var pkt := _relay_udp.get_packet()
			_on_relay_packet(pkt)


func _on_enet_peer_connected(id: int) -> void:
	_enet_remote_id = id if is_host else 1
	peer_connected = true
	_stop_lan_broadcaster()
	_set_status("CHALLENGER CONNECTED! READY TO ENTER ARENA.")
	peer_ready_changed.emit(true, is_host)
	send_ctrl({"t": "hello", "name": player_name})
	if is_host:
		sync_lobby_config(match_mode, input_delay)


func _on_enet_peer_disconnected(_id: int) -> void:
	var was_conn := peer_connected
	peer_connected = false
	if rollback != null:
		rollback.stop()
	_set_status("OPPONENT DISCONNECTED")
	peer_ready_changed.emit(false, is_host)
	if was_conn:
		peer_disconnected_notice.emit("Opponent disconnected.")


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
	_relay_ws.inbound_buffer_size = 131072
	_relay_ws.outbound_buffer_size = 131072
	_ws_opened = false
	_ws_connect_elapsed = 0.0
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
			if is_queuing:
				is_host = true
				local_player_index = 1
			else:
				_set_status("ROOM %s READY — SHARE CODE WITH OPPONENT" % room_code)
				room_code_received.emit(room_code)
		ROP_ROOM_JOINED:
			var was_q := is_queuing
			_relay_pending_op = 0
			is_queuing = false
			is_host = false
			local_player_index = 2
			room_code = body.get_string_from_ascii().strip_edges().to_upper()
			peer_connected = true
			_set_status("MATCH FOUND! CONNECTED TO OPPONENT!" if was_q else ("JOINED ROOM %s — CONNECTED TO HOST!" % room_code))
			peer_ready_changed.emit(true, false)
			send_ctrl({"t": "hello", "name": player_name})
			if was_q:
				is_random_queue_match = true
				queue_matched.emit(false, match_mode)
		ROP_PEER_JOINED:
			var was_q := is_queuing
			_relay_pending_op = 0
			is_queuing = false
			is_host = true
			local_player_index = 1
			peer_connected = true
			_set_status("MATCH FOUND! OPPONENT JOINED!" if was_q else ("CHALLENGER JOINED ROOM %s!" % room_code))
			peer_ready_changed.emit(true, true)
			send_ctrl({"t": "hello", "name": player_name})
			sync_lobby_config(match_mode, input_delay)
			if was_q:
				is_random_queue_match = true
				queue_matched.emit(true, match_mode)
		ROP_QUEUE_STATUS:
			_relay_pending_op = 0
			queue_waiting_count = int(body[0]) if body.size() >= 1 else 1
			_set_status("IN RANDOM QUEUE (%d WAITING) — SEARCHING FOR OPPONENT..." % queue_waiting_count)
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
			peer_connected = false
			if rollback != null:
				rollback.stop()
			_set_status("OPPONENT LEFT ROOM %s" % room_code)
			peer_ready_changed.emit(false, is_host)
			if was_conn:
				peer_disconnected_notice.emit("Opponent left the room.")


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


func _send_authoritative_state_sync(sync_frame: int, state: Dictionary) -> void:
	var payload := var_to_bytes({"f": sync_frame, "s": state})
	var spb := StreamPeerBuffer.new()
	spb.put_u8(PKT_STATE_SYNC)
	spb.put_u32(payload.size())
	spb.put_data(payload)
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
	var spb := StreamPeerBuffer.new()
	spb.data_array = pkt
	var op := spb.get_u8()
	match op:
		PKT_INPUT:
			if pkt.size() < 10:
				return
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
			# Receiving any input packet from opponent also proves opponent is in the match!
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
			_seen_ctrl_seqs[seq] = true
			if _seen_ctrl_seqs.size() > 256:
				_seen_ctrl_seqs.clear()
				_seen_ctrl_seqs[seq] = true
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
			var local_h: int = rollback.get_snapshot_hash(chk_frame)
			if local_h >= 0 and local_h != host_hash:
				if Time.get_ticks_msec() - _resync_cooldown_msec > 1000:
					_resync_cooldown_msec = Time.get_ticks_msec()
					send_ctrl({"t": "resync_req", "f": chk_frame})
		PKT_STATE_SYNC:
			if is_host or pkt.size() < 5:
				return
			var plen := spb.get_u32()
			if spb.get_available_bytes() < plen:
				return
			var raw_res := spb.get_data(plen)
			if raw_res[0] != OK:
				return
			var decoded: Variant = bytes_to_var(raw_res[1] as PackedByteArray)
			if decoded is Dictionary and _active_match != null and is_instance_valid(_active_match):
				var d: Dictionary = decoded
				var sf := int(d.get("f", 0))
				var st: Variant = d.get("s", {})
				if st is Dictionary:
					rollback.apply_authoritative_resync(_active_match, sf, st as Dictionary)
					_resync_cooldown_msec = Time.get_ticks_msec()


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
			match_mode = int(msg.get("mode", 1))
			input_delay = clampi(int(msg.get("delay", 2)), 0, 4)
			match_seed = int(msg.get("seed", match_seed))
			set_online_side_assignment(bool(msg.get("host_p1", true)))
			GameState.start_online_character_select()
		"goto_t_setup":
			match_mode = int(msg.get("mode", GameState.TOURNAMENT))
			input_delay = clampi(int(msg.get("delay", 2)), 0, 4)
			match_seed = int(msg.get("seed", match_seed))
			is_random_queue_match = bool(msg.get("rq", is_random_queue_match))
			set_online_side_assignment(bool(msg.get("host_p1", true)))
			GameState.start_online_tournament_setup()
		"cs":
			char_select_event.emit(msg)
		"t_ev":
			tournament_event.emit(msg)
		"t_pause":
			tournament_pause_event.emit(msg)
		"launch":
			local_match_ready = false
			remote_match_ready = false
			match_mode = int(msg.get("mode", match_mode))
			input_delay = clampi(int(msg.get("delay", input_delay)), 0, 4)
			match_seed = int(msg.get("seed", match_seed))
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
				rollback.apply_authoritative_resync(_active_match, sf, st)
				_last_sync_hash_frame = sf
				_send_authoritative_state_sync(sf, st)
		"rematch":
			remote_rematch_ready = true
			rematch_status_updated.emit(local_rematch_ready, remote_rematch_ready)
			if local_rematch_ready and remote_rematch_ready and is_host:
				_trigger_synced_rematch()
		"rematch_go":
			local_match_ready = false
			remote_match_ready = false
			match_seed = int(msg.get("seed", match_seed))
			reset_rematch_flags()
			if bool(msg.get("t_new", false)):
				is_random_queue_match = bool(msg.get("rq", is_random_queue_match))
				set_online_side_assignment(bool(msg.get("host_p1", true)))
				GameState.start_online_tournament_setup()
			else:
				GameState.restart_match()
		"back_cs":
			reset_rematch_flags()
			GameState.start_online_character_select()
		"bye":
			var reason := String(msg.get("reason", "Opponent disconnected."))
			disconnect_session(false)
			peer_disconnected_notice.emit(reason)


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
	input_delay = clampi(int(cfg.get_value("net", "input_delay", 2)), 0, 4)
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
	cfg.set_value("net", "player_name", player_name)
	cfg.save(NET_SETTINGS_PATH)

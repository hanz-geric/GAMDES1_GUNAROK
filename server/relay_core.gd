class_name GunarokRelayCore
extends RefCounted
## Lightweight zero-dependency UDP Room-Code Relay Server for Gunarok.
## Pairs Host + Client via 4-character alphanumeric room codes and relays
## raw rollback/lobby packets at wire speed (no port-forwarding needed!).

const MAGIC := [0x47, 0x4E, 0x52, 0x4B] # "GNRK"
const CODE_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" # Omits 0/O/1/I for readability
const ROOM_IDLE_TIMEOUT_MSEC := 120000

const OP_CREATE_ROOM := 1
const OP_ROOM_CREATED := 2
const OP_JOIN_ROOM := 3
const OP_ROOM_JOINED := 4
const OP_PEER_JOINED := 5
const OP_ROOM_ERROR := 6
const OP_RELAY_DATA := 7
const OP_LEAVE_ROOM := 8
const OP_PEER_LEFT := 9
const OP_KEEPALIVE := 10

var udp := PacketPeerUDP.new()
var port := 7778
var running := false
var verbose := false
var _rng := RandomNumberGenerator.new()

# code -> { "host": "ip:port", "host_ip": String, "host_port": int, "client": "", "client_ip": "", "client_port": 0, "last_active": int }
var rooms: Dictionary = {}
# "ip:port" -> code
var endpoint_to_room: Dictionary = {}


func start(listen_port: int = 7778, p_verbose: bool = false) -> Error:
	port = listen_port
	verbose = p_verbose
	_rng.randomize()
	var err := udp.bind(port)
	if err != OK:
		return err
	running = true
	if verbose:
		print("[GUNAROK RELAY] Listening on UDP port %d" % port)
	return OK


func stop() -> void:
	running = false
	udp.close()
	rooms.clear()
	endpoint_to_room.clear()


func poll() -> int:
	if not running:
		return 0
	var handled := 0
	var now := Time.get_ticks_msec()
	while udp.get_available_packet_count() > 0:
		var pkt := udp.get_packet()
		var ip := udp.get_packet_ip()
		var p := udp.get_packet_port()
		_handle_packet(pkt, ip, p, now)
		handled += 1
	_cleanup_stale_rooms(now)
	return handled


func _handle_packet(pkt: PackedByteArray, ip: String, p: int, now: int) -> void:
	if pkt.size() < 5:
		return
	if pkt[0] != MAGIC[0] or pkt[1] != MAGIC[1] or pkt[2] != MAGIC[2] or pkt[3] != MAGIC[3]:
		return
	var op := pkt[4]
	var body := pkt.slice(5)
	var ep := "%s:%d" % [ip, p]

	match op:
		OP_CREATE_ROOM:
			if endpoint_to_room.has(ep):
				var existing_code: String = endpoint_to_room[ep]
				if rooms.has(existing_code) and String((rooms[existing_code] as Dictionary)["host"]) == ep:
					(rooms[existing_code] as Dictionary)["last_active"] = now
					_send_to(ip, p, OP_ROOM_CREATED, existing_code.to_ascii_buffer())
					return
			_remove_endpoint(ep, true)
			var code := _generate_unique_code()
			if code.is_empty():
				_send_to(ip, p, OP_ROOM_ERROR, "Server at capacity".to_utf8_buffer())
				return
			rooms[code] = {
				"host": ep,
				"host_ip": ip,
				"host_port": p,
				"client": "",
				"client_ip": "",
				"client_port": 0,
				"last_active": now,
			}
			endpoint_to_room[ep] = code
			_send_to(ip, p, OP_ROOM_CREATED, code.to_ascii_buffer())
			if verbose:
				print("[RELAY] Room %s created by %s (active rooms: %d)" % [code, ep, rooms.size()])

		OP_JOIN_ROOM:
			var code := body.get_string_from_ascii().strip_edges().to_upper()
			if not rooms.has(code):
				_send_to(ip, p, OP_ROOM_ERROR, "Room not found".to_utf8_buffer())
				return
			var room: Dictionary = rooms[code]
			if String(room["client"]) == ep:
				room["last_active"] = now
				_send_to(ip, p, OP_ROOM_JOINED, code.to_ascii_buffer())
				return
			if not String(room["client"]).is_empty():
				_send_to(ip, p, OP_ROOM_ERROR, "Room is full".to_utf8_buffer())
				return
			if String(room["host"]) == ep:
				_send_to(ip, p, OP_ROOM_ERROR, "Cannot join your own room".to_utf8_buffer())
				return
			_remove_endpoint(ep, true)
			room["client"] = ep
			room["client_ip"] = ip
			room["client_port"] = p
			room["last_active"] = now
			endpoint_to_room[ep] = code
			_send_to(ip, p, OP_ROOM_JOINED, code.to_ascii_buffer())
			_send_to(String(room["host_ip"]), int(room["host_port"]), OP_PEER_JOINED, code.to_ascii_buffer())
			if verbose:
				print("[RELAY] %s joined room %s (host %s)" % [ep, code, room["host"]])

		OP_RELAY_DATA:
			if not endpoint_to_room.has(ep):
				return
			var code: String = endpoint_to_room[ep]
			if not rooms.has(code):
				return
			var room: Dictionary = rooms[code]
			room["last_active"] = now
			if String(room["host"]) == ep and not String(room["client"]).is_empty():
				_send_to(String(room["client_ip"]), int(room["client_port"]), OP_RELAY_DATA, body)
			elif String(room["client"]) == ep:
				_send_to(String(room["host_ip"]), int(room["host_port"]), OP_RELAY_DATA, body)

		OP_LEAVE_ROOM:
			_remove_endpoint(ep, true)

		OP_KEEPALIVE:
			if endpoint_to_room.has(ep):
				var code: String = endpoint_to_room[ep]
				if rooms.has(code):
					(rooms[code] as Dictionary)["last_active"] = now


func _remove_endpoint(ep: String, notify_other: bool) -> void:
	if not endpoint_to_room.has(ep):
		return
	var code: String = endpoint_to_room[ep]
	endpoint_to_room.erase(ep)
	if not rooms.has(code):
		return
	var room: Dictionary = rooms[code]
	if String(room["host"]) == ep:
		var client_ep := String(room["client"])
		if notify_other and not client_ep.is_empty():
			_send_to(String(room["client_ip"]), int(room["client_port"]), OP_PEER_LEFT, PackedByteArray())
		if not client_ep.is_empty():
			endpoint_to_room.erase(client_ep)
		rooms.erase(code)
		if verbose:
			print("[RELAY] Room %s closed (host left)" % code)
	elif String(room["client"]) == ep:
		room["client"] = ""
		room["client_ip"] = ""
		room["client_port"] = 0
		if notify_other:
			_send_to(String(room["host_ip"]), int(room["host_port"]), OP_PEER_LEFT, PackedByteArray())
		if verbose:
			print("[RELAY] Client left room %s" % code)


func _cleanup_stale_rooms(now: int) -> void:
	var dead: Array = []
	for code in rooms.keys():
		var room: Dictionary = rooms[code]
		if now - int(room["last_active"]) > ROOM_IDLE_TIMEOUT_MSEC:
			dead.append(code)
	for code in dead:
		var room: Dictionary = rooms[code]
		endpoint_to_room.erase(String(room["host"]))
		if not String(room["client"]).is_empty():
			endpoint_to_room.erase(String(room["client"]))
		rooms.erase(code)
		if verbose:
			print("[RELAY] Expired idle room %s" % code)


func _generate_unique_code() -> String:
	for _attempt in 64:
		var s := ""
		for _i in 4:
			s += CODE_ALPHABET[_rng.randi_range(0, CODE_ALPHABET.length() - 1)]
		if not rooms.has(s):
			return s
	return ""


func _send_to(ip: String, p: int, op: int, payload: PackedByteArray) -> void:
	if ip.is_empty() or p <= 0:
		return
	var out := PackedByteArray([MAGIC[0], MAGIC[1], MAGIC[2], MAGIC[3], op])
	if payload.size() > 0:
		out.append_array(payload)
	udp.set_dest_address(ip, p)
	udp.put_packet(out)

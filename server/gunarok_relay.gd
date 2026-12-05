extends SceneTree
## Standalone Headless Gunarok Room-Code Relay Server.
## Run with:
##   godot --headless --script res://server/gunarok_relay.gd
## Environment variables:
##   PORT=7778 (default UDP port)

const RELAY_CORE_SCRIPT := preload("relay_core.gd")

var _relay


func _init() -> void:
	var listen_port := 7778
	var env_port := OS.get_environment("PORT")
	if not env_port.is_empty() and env_port.is_valid_int():
		listen_port = int(env_port)
	_relay = RELAY_CORE_SCRIPT.new()
	var err: int = _relay.start(listen_port, true)
	if err != OK:
		printerr("[GUNAROK RELAY] Failed to bind UDP port %d (err %d)" % [listen_port, err])
		quit(1)
		return
	print("[GUNAROK RELAY] Ready! Players can connect via Online Lobby -> ROOM CODE.")


func _process(_delta: float) -> bool:
	if _relay != null:
		_relay.poll()
	OS.delay_msec(2)
	return false

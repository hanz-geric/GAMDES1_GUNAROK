extends Control
## Clean Editorial Online & LAN Multiplayer Lobby (Matches Gunarok MainMenu / Tournament aesthetic)
## - Full-bleed Mount Olympus backdrop with feather-soft obsidian veil + drifting golden embers
## - Top bar: Username, Match Format pills, Input Delay strip (AUTO + 0F..4F) & Live Cloud Relay indicator
## - Left column: LAN Play / Room Code / Random Queue (with live per-mode waiting counts!)
## - Right stage: Giant 4-letter Room Code OR Octagonal LoL-style Queue Chrono Timer + Disconnect/Re-Queue CTA
## - Full-screen League of Legends-style "MATCH FOUND!" 12s Octagonal Ready Check Overlay!

enum Tab { LAN, ROOM_CODE, RANDOM_QUEUE }

var _tab: Tab = Tab.LAN
var _selected_mode: int = GameState.VERSUS
var _time := 0.0
var _health_poll_accum := 0.0
var _sounds_on := false
var _start_sent := false
var _ready_last_warn_sec := -1

var _tab_btns: Array[Button] = []
var _tab_lines: Array[ColorRect] = []
var _tab_pages: Array[Control] = []
var _mode_btns: Array[Button] = []

# Top/Footer live relay pill
var _relay_pill_btn: Button
var _relay_dot: ColorRect

# LAN tab
var _lan_rooms_box: VBoxContainer
var _lan_empty_lbl: Label

# Room Code tab
var _code_input: LineEdit
var _relay_host_edit: LineEdit
var _relay_port_edit: LineEdit
var _local_relay_btn: Button
var _cloud_relay_btn: Button
var _local_relay_lan_lbl: Label

# Random Queue tab
var _queue_btn: Button

# Custom Online Username
var _name_edit: LineEdit

# Right open stage
var _stage_kicker: Label
var _stage_headline: Label
var _stage_sub: Label
var _stage_meta: Label
var _queue_chrono: QueueChronoRing
var _copy_code_btn: Button
var _start_btn: Button
var _requeue_btn: Button
var _disconnect_btn: Button

# League of Legends-style Match Found Ready Check Overlay
var _ready_overlay: MatchReadyCheckOverlay

@onready var background_tex: TextureRect = $Background


func _nm() -> Node:
	return GameState.get_net()


func _ready() -> void:
	var nm: Node = _nm()
	var mm: int = int(nm.get("match_mode"))
	_selected_mode = mm if mm in [GameState.VERSUS, GameState.TAG_TEAM, GameState.TOURNAMENT] else GameState.VERSUS
	nm.set("auto_delay_enabled", true)

	background_tex.pivot_offset = Vector2(640.0, 360.0)
	background_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var scrim := LobbyScrim.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)
	move_child(scrim, background_tex.get_index() + 1)

	_build_top_bar()
	_build_left_column()
	_build_right_stage()
	_build_footer()
	_build_ready_check_overlay()

	nm.connect(&"status_changed", _on_status_changed)
	nm.connect(&"room_code_received", _on_room_code_received)
	nm.connect(&"peer_ready_changed", _on_peer_ready_changed)
	nm.connect(&"lan_hosts_updated", _on_lan_hosts_updated)
	nm.connect(&"lobby_config_updated", _on_lobby_config_updated)
	nm.connect(&"peer_disconnected_notice", _on_peer_disconnected_notice)
	nm.connect(&"remote_name_updated", _on_remote_name_updated)
	nm.connect(&"queue_matched", _on_queue_matched)
	nm.connect(&"queue_match_found", _on_queue_match_found)
	nm.connect(&"queue_accept_state_changed", _on_queue_accept_state_changed)
	nm.connect(&"queue_requeued", _on_queue_requeued)
	nm.connect(&"queue_counts_updated", _on_queue_counts_updated)
	nm.connect(&"relay_health_updated", _on_relay_health_updated)

	nm.call("start_lan_discovery")
	# Pre-warm Render cloud relay immediately when Lobby opens & fetch live queue counts!
	nm.call("prewarm_cloud_relay")
	_refresh_relay_pill()

	if bool(nm.get("auto_requeue_on_lobby")):
		nm.set("auto_requeue_on_lobby", false)
		var rq_m := int(nm.get("last_rq_mode"))
		if rq_m in [GameState.VERSUS, GameState.TAG_TEAM, GameState.TOURNAMENT]:
			_selected_mode = rq_m
		_switch_tab(Tab.RANDOM_QUEUE)
		_refresh_pills()
		_start_random_queue()
	elif bool(nm.get("last_disconnect_was_rq")):
		var rq_m2 := int(nm.get("last_rq_mode"))
		if rq_m2 in [GameState.VERSUS, GameState.TAG_TEAM, GameState.TOURNAMENT]:
			_selected_mode = rq_m2
		_switch_tab(Tab.RANDOM_QUEUE)
	else:
		_switch_tab(Tab.ROOM_CODE if OS.has_feature("web") else Tab.LAN)

	_refresh_pills()
	_refresh_status()
	_enable_sounds.call_deferred()


func _enable_sounds() -> void:
	_sounds_on = true


func _exit_tree() -> void:
	var nm: Node = _nm()
	if nm == null:
		return
	nm.call("stop_lan_discovery")
	for pair in [
		[&"status_changed", _on_status_changed],
		[&"room_code_received", _on_room_code_received],
		[&"peer_ready_changed", _on_peer_ready_changed],
		[&"lan_hosts_updated", _on_lan_hosts_updated],
		[&"lobby_config_updated", _on_lobby_config_updated],
		[&"peer_disconnected_notice", _on_peer_disconnected_notice],
		[&"remote_name_updated", _on_remote_name_updated],
		[&"queue_matched", _on_queue_matched],
		[&"queue_match_found", _on_queue_match_found],
		[&"queue_accept_state_changed", _on_queue_accept_state_changed],
		[&"queue_requeued", _on_queue_requeued],
		[&"queue_counts_updated", _on_queue_counts_updated],
		[&"relay_health_updated", _on_relay_health_updated],
	]:
		if nm.is_connected(pair[0], pair[1]):
			nm.disconnect(pair[0], pair[1])


func _process(delta: float) -> void:
	_time += delta
	var kb_s := 1.04 + 0.018 * sin(_time * 0.20)
	background_tex.scale = Vector2(kb_s, kb_s)
	background_tex.position = Vector2(sin(_time * 0.14) * 12.0, cos(_time * 0.12) * 4.0)

	var nm: Node = _nm()
	if nm == null:
		return

	# Periodically refresh Render health & live queue counts while browsing Lobby
	_health_poll_accum += delta
	if _health_poll_accum >= 14.0:
		_health_poll_accum = 0.0
		if not bool(nm.get("peer_connected")):
			nm.call("prewarm_cloud_relay")

	# Tick LoL-style Match Found Ready Check overlay
	var rc_active := bool(nm.get("queue_ready_check_active"))
	if _ready_overlay != null:
		_ready_overlay.visible = rc_active
		if rc_active:
			var rem := float(nm.get("queue_ready_check_remaining"))
			var tot := float(nm.get("queue_ready_check_total"))
			_ready_overlay.update_timer(rem, tot, delta)
			var ceil_s := int(ceil(rem))
			if ceil_s >= 1 and ceil_s <= 4 and ceil_s != _ready_last_warn_sec:
				_ready_last_warn_sec = ceil_s
				AudioManager.play_sfx(&"ui_move", -2.0, 1.42)

	var mode_name := _mode_display_name(_selected_mode)
	if bool(nm.get("is_queuing")) and not rc_active:
		var elapsed := float(nm.get("queue_elapsed"))
		var secs := int(elapsed)
		var mm_s := secs / 60
		var ss_s := secs % 60
		_stage_headline.text = "%02d:%02d" % [mm_s, ss_s]
		var w_cnt := int(nm.get("queue_waiting_count"))
		_stage_meta.text = "RANDOM QUEUE   •   %s   •   %d SEARCHING   •   AUTO ROLLBACK" % [mode_name, maxi(1, w_cnt)]
		if _queue_chrono != null:
			_queue_chrono.visible = true
			_queue_chrono.tick_search(elapsed, delta)
	else:
		if _queue_chrono != null:
			_queue_chrono.visible = false
		if bool(nm.get("peer_connected")):
			var p_ms := int(nm.get("ping_ms"))
			var eff_d := int(nm.call("recommended_delay_for_ping", p_ms))
			_stage_meta.text = "%s   •   PING %d MS   •   AUTO %dF DELAY   •   60 HZ ROLLBACK" % [mode_name, p_ms, eff_d]
		else:
			_stage_meta.text = "%s   •   AUTO PING-ADAPTIVE ROLLBACK   •   60 HZ" % mode_name


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_pressed() and not event.is_echo()):
		return
	var nm: Node = _nm()
	if nm != null and bool(nm.get("queue_ready_check_active")):
		if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p1_heavy") \
				or (event is InputEventKey and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
			get_viewport().set_input_as_handled()
			_on_ready_check_accept()
			return
		elif event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if not bool(nm.get("queue_local_accepted")):
				_on_ready_check_decline()
			return
		return
	var focused_ctrl := get_viewport().gui_get_focus_owner()
	if focused_ctrl is LineEdit:
		if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
			focused_ctrl.release_focus()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		get_viewport().set_input_as_handled()
		_on_back_pressed()
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK]:
		get_viewport().set_input_as_handled()
		_on_back_pressed()


# =========================================================================
# TOP BAR (Return + Title + Username + Single Clean Match Format Strip)
# =========================================================================

func _build_top_bar() -> void:
	var ret := _make_pill_btn("‹  MENU", 13)
	ret.offset_left = 56.0; ret.offset_right = 158.0
	ret.offset_top = 34.0; ret.offset_bottom = 72.0
	ret.pressed.connect(_on_back_pressed)
	add_child(ret)

	var title := Label.new()
	title.offset_left = 174.0; title.offset_right = 432.0
	title.offset_top = 24.0; title.offset_bottom = 82.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = "ONLINE / LAN"
	SfxtUi.style_label(title, SfxtUi.font_display(), 44, Color.WHITE, 5, Vector2i(2, 3))
	HudElements.apply_metallic_sheen(title, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.4, 0.52, 0.0, 44.0, 2.0)
	add_child(title)

	# Custom Username input
	var name_lbl := Label.new()
	name_lbl.offset_left = 456.0; name_lbl.offset_right = 680.0
	name_lbl.offset_top = 14.0; name_lbl.offset_bottom = 32.0
	name_lbl.text = "USERNAME"
	SfxtUi.style_label(name_lbl, SfxtUi.font_meta(), 11, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	add_child(name_lbl)

	_name_edit = _make_input(String(_nm().get("player_name")), "WARRIOR")
	_name_edit.max_length = 14
	_name_edit.add_theme_font_size_override("font_size", 15)
	_name_edit.offset_left = 456.0; _name_edit.offset_right = 682.0
	_name_edit.offset_top = 34.0; _name_edit.offset_bottom = 70.0
	_name_edit.text_changed.connect(func(txt: String): _nm().call("set_player_name", txt))
	_name_edit.text_submitted.connect(func(txt: String):
		_nm().call("set_player_name", txt)
		_name_edit.release_focus()
	)
	add_child(_name_edit)

	# Single unified Match Format strip (open editorial underline tabs — zero cheap boxes!)
	var fmt_lbl := Label.new()
	fmt_lbl.offset_left = 708.0; fmt_lbl.offset_right = 1224.0
	fmt_lbl.offset_top = 14.0; fmt_lbl.offset_bottom = 32.0
	fmt_lbl.text = "FORMAT"
	SfxtUi.style_label(fmt_lbl, SfxtUi.font_meta(), 11, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	add_child(fmt_lbl)

	var fmt_row := HBoxContainer.new()
	fmt_row.offset_left = 708.0; fmt_row.offset_right = 1224.0
	fmt_row.offset_top = 34.0; fmt_row.offset_bottom = 70.0
	fmt_row.add_theme_constant_override("separation", 10)
	add_child(fmt_row)

	var mode_specs := [
		["1V1 VERSUS", GameState.VERSUS],
		["3V3 TAG", GameState.TAG_TEAM],
		["TOURNAMENT", GameState.TOURNAMENT],
	]
	for ms in mode_specs:
		var mb := _make_pill_btn(String(ms[0]), 13)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed.connect(_on_mode_picked.bind(int(ms[1])))
		fmt_row.add_child(mb)
		_mode_btns.append(mb)

	# Forged architectural top rule
	var rule := Control.new()
	rule.offset_left = 56.0; rule.offset_right = 1224.0
	rule.offset_top = 88.0; rule.offset_bottom = 94.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func():
		rule.draw_line(Vector2(0, 2), Vector2(1168, 2), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.22), 1.0)
		rule.draw_rect(Rect2(0, 1, 160, 3), SfxtUi.GOLD)
	)
	add_child(rule)


# =========================================================================
# LEFT COLUMN (Clean Tab Strip + Focused Connection Controls)
# =========================================================================

func _build_left_column() -> void:
	var tab_row := HBoxContainer.new()
	tab_row.offset_left = 56.0; tab_row.offset_right = 548.0
	tab_row.offset_top = 110.0; tab_row.offset_bottom = 152.0
	tab_row.add_theme_constant_override("separation", 18)
	add_child(tab_row)

	var tab_names := ["LAN PLAY", "ROOM CODE", "RANDOM QUEUE"]
	for i in tab_names.size():
		var holder := Control.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.custom_minimum_size = Vector2(0, 42)
		var tb := Button.new()
		tb.set_anchors_preset(Control.PRESET_FULL_RECT)
		tb.flat = true
		tb.text = tab_names[i]
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			tb.add_theme_stylebox_override(st, empty)
		tb.add_theme_font_override("font", SfxtUi.font_display())
		tb.add_theme_font_size_override("font_size", 24)
		tb.pressed.connect(_switch_tab.bind(i as Tab))
		holder.add_child(tb)
		var ul := ColorRect.new()
		ul.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		ul.offset_top = -3.0
		ul.color = SfxtUi.GOLD_HI
		ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(ul)
		tab_row.add_child(holder)
		_tab_btns.append(tb)
		_tab_lines.append(ul)

	var tl := ColorRect.new()
	tl.offset_left = 56.0; tl.offset_right = 548.0
	tl.offset_top = 152.0; tl.offset_bottom = 153.0
	tl.color = Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.18)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tl)

	# --- PAGE 0: LAN PLAY ---
	var lan_p := Control.new()
	lan_p.offset_left = 56.0; lan_p.offset_right = 548.0
	lan_p.offset_top = 172.0; lan_p.offset_bottom = 630.0
	add_child(lan_p)
	_tab_pages.append(lan_p)

	var host_lan_btn := _make_primary_btn("HOST LAN ARENA", 22, true)
	host_lan_btn.offset_left = 0.0; host_lan_btn.offset_right = 492.0
	host_lan_btn.offset_top = 10.0; host_lan_btn.offset_bottom = 66.0
	if OS.has_feature("web"):
		host_lan_btn.disabled = true
		host_lan_btn.text = "LAN HOSTING — DESKTOP ONLY"
	host_lan_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_confirm")
		_nm().call("clear_disconnect_notice")
		_nm().call("host_lan", 7777, _selected_mode, 1)
		_refresh_status()
	)
	lan_p.add_child(host_lan_btn)

	var rooms_hdr := Label.new()
	rooms_hdr.offset_left = 0.0; rooms_hdr.offset_right = 340.0
	rooms_hdr.offset_top = 98.0; rooms_hdr.offset_bottom = 124.0
	rooms_hdr.text = "NEARBY LAN ROOMS"
	SfxtUi.style_label(rooms_hdr, SfxtUi.font_header(), 13, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	lan_p.add_child(rooms_hdr)

	var scan_btn := _make_pill_btn("SCAN", 12)
	scan_btn.offset_left = 408.0; scan_btn.offset_right = 492.0
	scan_btn.offset_top = 92.0; scan_btn.offset_bottom = 124.0
	if OS.has_feature("web"):
		scan_btn.disabled = true
	scan_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_move")
		_nm().call("start_lan_discovery")
		_rebuild_lan_rooms(_nm().call("get_lan_hosts"))
	)
	lan_p.add_child(scan_btn)

	_lan_empty_lbl = _make_note("LAN PLAY REQUIRES DESKTOP BUILD — USE ROOM CODE OR RANDOM QUEUE ON WEB" if OS.has_feature("web") else "NO NEARBY ROOMS")
	_lan_empty_lbl.offset_left = 0.0; _lan_empty_lbl.offset_right = 492.0
	_lan_empty_lbl.offset_top = 140.0; _lan_empty_lbl.offset_bottom = 166.0
	lan_p.add_child(_lan_empty_lbl)

	_lan_rooms_box = VBoxContainer.new()
	_lan_rooms_box.offset_left = 0.0; _lan_rooms_box.offset_right = 492.0
	_lan_rooms_box.offset_top = 138.0; _lan_rooms_box.offset_bottom = 440.0
	_lan_rooms_box.add_theme_constant_override("separation", 8)
	lan_p.add_child(_lan_rooms_box)

	# --- PAGE 1: ONLINE ROOM CODE ---
	var room_p := Control.new()
	room_p.offset_left = 56.0; room_p.offset_right = 548.0
	room_p.offset_top = 172.0; room_p.offset_bottom = 630.0
	room_p.visible = false
	add_child(room_p)
	_tab_pages.append(room_p)

	var create_btn := _make_primary_btn("CREATE ROOM CODE", 22, true)
	create_btn.offset_left = 0.0; create_btn.offset_right = 492.0
	create_btn.offset_top = 10.0; create_btn.offset_bottom = 66.0
	create_btn.pressed.connect(_on_create_room_pressed)
	room_p.add_child(create_btn)

	var join_hdr := Label.new()
	join_hdr.offset_left = 0.0; join_hdr.offset_right = 492.0
	join_hdr.offset_top = 102.0; join_hdr.offset_bottom = 126.0
	join_hdr.text = "JOIN ROOM CODE"
	SfxtUi.style_label(join_hdr, SfxtUi.font_header(), 13, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	room_p.add_child(join_hdr)

	_code_input = _make_input("", "CODE")
	_code_input.max_length = 4
	_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_input.add_theme_font_size_override("font_size", 26)
	_code_input.offset_left = 0.0; _code_input.offset_right = 216.0
	_code_input.offset_top = 132.0; _code_input.offset_bottom = 186.0
	_code_input.text_submitted.connect(func(_t): _on_join_room_pressed())
	room_p.add_child(_code_input)

	var join_rm_btn := _make_primary_btn("JOIN ROOM", 20, false)
	join_rm_btn.offset_left = 232.0; join_rm_btn.offset_right = 492.0
	join_rm_btn.offset_top = 132.0; join_rm_btn.offset_bottom = 186.0
	join_rm_btn.pressed.connect(_on_join_room_pressed)
	room_p.add_child(join_rm_btn)

	var srv_hdr := Label.new()
	srv_hdr.offset_left = 0.0; srv_hdr.offset_right = 492.0
	srv_hdr.offset_top = 232.0; srv_hdr.offset_bottom = 254.0
	srv_hdr.text = "RELAY SERVER"
	SfxtUi.style_label(srv_hdr, SfxtUi.font_meta(), 11, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	room_p.add_child(srv_hdr)

	var cur_relay := String(_nm().get("relay_host")).strip_edges()
	if cur_relay.is_empty():
		cur_relay = String(_nm().get("DEFAULT_RELAY_URL"))
	_relay_host_edit = _make_input(cur_relay, "wss://gamdes1-gunarok-relay.onrender.com")
	_relay_host_edit.offset_left = 0.0; _relay_host_edit.offset_right = 398.0
	_relay_host_edit.offset_top = 260.0; _relay_host_edit.offset_bottom = 302.0
	_relay_host_edit.add_theme_font_size_override("font_size", 14)
	room_p.add_child(_relay_host_edit)

	_relay_port_edit = _make_input(str(int(_nm().get("relay_port"))), "7778")
	_relay_port_edit.offset_left = 408.0; _relay_port_edit.offset_right = 492.0
	_relay_port_edit.offset_top = 260.0; _relay_port_edit.offset_bottom = 302.0
	room_p.add_child(_relay_port_edit)

	# In-Game Local WebSocket Relay Launcher + 1-Click Cloud Relay switch!
	_local_relay_btn = _make_primary_btn("START LOCAL RELAY", 15, false)
	_local_relay_btn.offset_left = 0.0; _local_relay_btn.offset_right = 240.0
	_local_relay_btn.offset_top = 314.0; _local_relay_btn.offset_bottom = 354.0
	if OS.has_feature("web"):
		_local_relay_btn.disabled = true
		_local_relay_btn.text = "LOCAL RELAY (DESKTOP)"
	_local_relay_btn.pressed.connect(_on_toggle_local_relay_pressed)
	room_p.add_child(_local_relay_btn)

	_cloud_relay_btn = _make_primary_btn("USE CLOUD RELAY", 15, false)
	_cloud_relay_btn.offset_left = 252.0; _cloud_relay_btn.offset_right = 492.0
	_cloud_relay_btn.offset_top = 314.0; _cloud_relay_btn.offset_bottom = 354.0
	_cloud_relay_btn.pressed.connect(_on_use_cloud_relay_pressed)
	room_p.add_child(_cloud_relay_btn)

	_local_relay_lan_lbl = Label.new()
	_local_relay_lan_lbl.offset_left = 0.0; _local_relay_lan_lbl.offset_right = 492.0
	_local_relay_lan_lbl.offset_top = 362.0; _local_relay_lan_lbl.offset_bottom = 386.0
	_local_relay_lan_lbl.visible = false
	SfxtUi.style_label(_local_relay_lan_lbl, SfxtUi.font_header(), 12, Color(0.56, 0.98, 0.72), 2, Vector2i(1, 1))
	room_p.add_child(_local_relay_lan_lbl)

	# --- PAGE 2: RANDOM QUEUE ---
	var q_p := Control.new()
	q_p.offset_left = 56.0; q_p.offset_right = 548.0
	q_p.offset_top = 172.0; q_p.offset_bottom = 630.0
	q_p.visible = false
	add_child(q_p)
	_tab_pages.append(q_p)

	_queue_btn = _make_primary_btn("FIND MATCH", 24, true)
	_queue_btn.offset_left = 0.0; _queue_btn.offset_right = 492.0
	_queue_btn.offset_top = 10.0; _queue_btn.offset_bottom = 76.0
	_queue_btn.pressed.connect(_on_queue_btn_pressed)
	q_p.add_child(_queue_btn)


# =========================================================================
# RIGHT OPEN STAGE (Octagonal Queue Ring, Giant 4-Letter Code, Start / Re-Queue)
# =========================================================================

func _build_right_stage() -> void:
	var div := ColorRect.new()
	div.offset_left = 582.0; div.offset_right = 583.0
	div.offset_top = 114.0; div.offset_bottom = 626.0
	div.color = Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.20)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(div)

	var rx := 624.0
	var rw := 600.0

	# Clean kicker placed ABOVE the octagon (never overlaps the ring!)
	_stage_kicker = Label.new()
	_stage_kicker.offset_left = rx; _stage_kicker.offset_right = rx + rw
	_stage_kicker.offset_top = 112.0; _stage_kicker.offset_bottom = 138.0
	_stage_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_stage_kicker, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	add_child(_stage_kicker)

	# Animated true-octagonal matchmaking ring framing ONLY the live queue timer (zero text collision!)
	_queue_chrono = QueueChronoRing.new()
	_queue_chrono.offset_left = rx + 190.0; _queue_chrono.offset_right = rx + rw - 190.0
	_queue_chrono.offset_top = 148.0; _queue_chrono.offset_bottom = 368.0
	_queue_chrono.visible = false
	add_child(_queue_chrono)

	_stage_headline = Label.new()
	_stage_headline.offset_left = rx; _stage_headline.offset_right = rx + rw
	_stage_headline.offset_top = 204.0; _stage_headline.offset_bottom = 312.0
	_stage_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_stage_headline, SfxtUi.font_display(), 80, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(_stage_headline, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.7, 0.58, 0.0, 80.0, 2.0)
	add_child(_stage_headline)

	# Clean subtitle & meta placed BELOW the octagon (zero overlap with bottom ring edge!)
	_stage_sub = Label.new()
	_stage_sub.offset_left = rx + 24.0; _stage_sub.offset_right = rx + rw - 24.0
	_stage_sub.offset_top = 384.0; _stage_sub.offset_bottom = 434.0
	_stage_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SfxtUi.style_label(_stage_sub, SfxtUi.font_header(), 14, SfxtUi.BONE, 3, Vector2i(1, 2))
	add_child(_stage_sub)

	_stage_meta = Label.new()
	_stage_meta.offset_left = rx; _stage_meta.offset_right = rx + rw
	_stage_meta.offset_top = 438.0; _stage_meta.offset_bottom = 462.0
	_stage_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_stage_meta, SfxtUi.font_meta(), 12, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	add_child(_stage_meta)

	_copy_code_btn = _make_pill_btn("COPY ROOM CODE", 13)
	_copy_code_btn.offset_left = rx + 204.0; _copy_code_btn.offset_right = rx + rw - 204.0
	_copy_code_btn.offset_top = 468.0; _copy_code_btn.offset_bottom = 502.0
	_copy_code_btn.visible = false
	_copy_code_btn.pressed.connect(func():
		var rc := String(_nm().get("room_code"))
		if not rc.is_empty():
			DisplayServer.clipboard_set(rc)
			AudioManager.play_sfx(&"ui_confirm")
			_copy_code_btn.text = "COPIED  %s" % rc
	)
	add_child(_copy_code_btn)

	_start_btn = _make_primary_btn("ENTER CHARACTER SELECT", 22, true)
	_start_btn.offset_left = rx + 70.0; _start_btn.offset_right = rx + rw - 70.0
	_start_btn.offset_top = 478.0; _start_btn.offset_bottom = 536.0
	_start_btn.visible = false
	_start_btn.pressed.connect(_on_start_pressed)
	add_child(_start_btn)

	_requeue_btn = _make_primary_btn("RE-QUEUE RANDOM MATCH", 20, true)
	_requeue_btn.offset_left = rx + 96.0; _requeue_btn.offset_right = rx + rw - 96.0
	_requeue_btn.offset_top = 478.0; _requeue_btn.offset_bottom = 534.0
	_requeue_btn.visible = false
	_requeue_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_confirm")
		_switch_tab(Tab.RANDOM_QUEUE)
		_start_random_queue()
	)
	add_child(_requeue_btn)

	_disconnect_btn = _make_primary_btn("DISCONNECT", 16, false, true)
	_disconnect_btn.offset_left = rx + 180.0; _disconnect_btn.offset_right = rx + rw - 180.0
	_disconnect_btn.offset_top = 548.0; _disconnect_btn.offset_bottom = 592.0
	_disconnect_btn.visible = false
	_disconnect_btn.pressed.connect(_on_disconnect_pressed)
	add_child(_disconnect_btn)


func _build_footer() -> void:
	# Clickable Live Cloud Relay status pill (bottom-left — click anytime to wake/refresh!)
	_relay_dot = ColorRect.new()
	_relay_dot.offset_left = 56.0; _relay_dot.offset_right = 66.0
	_relay_dot.offset_top = 681.0; _relay_dot.offset_bottom = 691.0
	_relay_dot.color = SfxtUi.GOLD_HI
	add_child(_relay_dot)

	_relay_pill_btn = Button.new()
	_relay_pill_btn.flat = true
	_relay_pill_btn.offset_left = 72.0; _relay_pill_btn.offset_right = 348.0
	_relay_pill_btn.offset_top = 670.0; _relay_pill_btn.offset_bottom = 702.0
	_relay_pill_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_relay_pill_btn.text = "CLOUD RELAY: WAKING..."
	_relay_pill_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_r := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		_relay_pill_btn.add_theme_stylebox_override(st, empty_r)
	_relay_pill_btn.add_theme_font_override("font", SfxtUi.font_header())
	_relay_pill_btn.add_theme_font_size_override("font_size", 12)
	_relay_pill_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_move")
		_nm().call("prewarm_cloud_relay", _relay_host_edit.text.strip_edges() if _relay_host_edit != null else "")
		_refresh_relay_pill()
	)
	add_child(_relay_pill_btn)

	var ip_lbl := Label.new()
	ip_lbl.offset_left = 930.0; ip_lbl.offset_right = 1224.0
	ip_lbl.offset_top = 672.0; ip_lbl.offset_bottom = 702.0
	ip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ip_lbl.text = "WEB PLAY  •  CLOUD RELAY" if OS.has_feature("web") else ("LAN IP  •  %s" % String(_nm().call("get_local_lan_ip")))
	SfxtUi.style_label(ip_lbl, SfxtUi.font_header(), 13, SfxtUi.CHROME_HI, 3, Vector2i(1, 1))
	add_child(ip_lbl)


func _build_ready_check_overlay() -> void:
	_ready_overlay = MatchReadyCheckOverlay.new()
	_ready_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ready_overlay.visible = false
	_ready_overlay.z_index = 40
	_ready_overlay.accepted.connect(_on_ready_check_accept)
	_ready_overlay.declined.connect(_on_ready_check_decline)
	add_child(_ready_overlay)


# =========================================================================
# ACTIONS & NETWORK CALLBACKS
# =========================================================================

func _switch_tab(t: Tab) -> void:
	_tab = t
	if _sounds_on:
		AudioManager.play_sfx(&"ui_move")
	for i in _tab_pages.size():
		var active := (i == int(t))
		_tab_pages[i].visible = active
		_tab_lines[i].visible = active
		_tab_btns[i].add_theme_color_override("font_color", SfxtUi.GOLD_HI if active else Color(0.76, 0.75, 0.72, 0.62))
		_tab_btns[i].add_theme_color_override("font_hover_color", Color.WHITE)
	if t == Tab.LAN:
		_rebuild_lan_rooms(_nm().call("get_lan_hosts"))
	elif t == Tab.RANDOM_QUEUE:
		_nm().call("prewarm_cloud_relay")


func _on_mode_picked(m: int) -> void:
	var nm: Node = _nm()
	if bool(nm.get("online_active")) and not bool(nm.get("is_host")):
		return
	if bool(nm.get("is_queuing")):
		return
	_selected_mode = m
	AudioManager.play_sfx(&"ui_move")
	_refresh_pills()
	_refresh_status()
	if bool(nm.get("online_active")) and bool(nm.get("is_host")):
		var d_now := int(nm.call("recommended_delay_for_ping", int(nm.get("ping_ms"))))
		nm.call("sync_lobby_config", _selected_mode, d_now)


func _on_create_room_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	_nm().call("clear_disconnect_notice")
	var rh := _relay_host_edit.text.strip_edges()
	var rp := int(_relay_port_edit.text.strip_edges())
	if rp <= 0 or rp > 65535: rp = 7778
	_copy_code_btn.text = "COPY ROOM CODE"
	_nm().call("host_relay_room", rh, rp, _selected_mode, 2)
	_refresh_status()


func _on_join_room_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	_nm().call("clear_disconnect_notice")
	var code := _code_input.text.strip_edges().to_upper()
	var rh := _relay_host_edit.text.strip_edges()
	var rp := int(_relay_port_edit.text.strip_edges())
	if rp <= 0 or rp > 65535: rp = 7778
	_nm().call("join_relay_room", code, rh, rp)
	_refresh_status()


func _on_toggle_local_relay_pressed() -> void:
	var nm: Node = _nm()
	if bool(nm.get("local_ws_relay_running")):
		AudioManager.play_sfx(&"ui_back")
		nm.call("stop_local_ws_relay")
		_refresh_local_relay_ui()
		_refresh_status()
		return
	AudioManager.play_sfx(&"ui_confirm")
	var rp := int(_relay_port_edit.text.strip_edges()) if _relay_port_edit != null else 7778
	if rp <= 1023 or rp > 65535:
		rp = 7778
	var res: Dictionary = nm.call("start_local_ws_relay", rp)
	if bool(res.get("ok", false)):
		if _relay_host_edit != null:
			_relay_host_edit.text = String(res.get("url", "ws://127.0.0.1:%d" % rp))
		_refresh_local_relay_ui()
		await get_tree().create_timer(0.35).timeout
		if is_inside_tree():
			nm.call("prewarm_cloud_relay", _relay_host_edit.text)
	_refresh_local_relay_ui()
	_refresh_status()


func _on_use_cloud_relay_pressed() -> void:
	AudioManager.play_sfx(&"ui_move")
	var nm: Node = _nm()
	var cloud_url := String(nm.get("DEFAULT_RELAY_URL"))
	nm.set("relay_host", cloud_url)
	nm.call("_save_net_settings")
	if _relay_host_edit != null:
		_relay_host_edit.text = cloud_url
	nm.call("prewarm_cloud_relay", cloud_url)
	_refresh_local_relay_ui()
	_refresh_relay_pill()


func _refresh_local_relay_ui() -> void:
	var nm: Node = _nm()
	if _local_relay_btn == null or nm == null:
		return
	if OS.has_feature("web"):
		_local_relay_btn.disabled = true
		_local_relay_btn.text = "LOCAL RELAY (DESKTOP)"
		if _local_relay_lan_lbl != null:
			_local_relay_lan_lbl.visible = false
		return
	var running := bool(nm.get("local_ws_relay_running"))
	_local_relay_btn.text = "STOP LOCAL RELAY" if running else "START LOCAL RELAY"
	_local_relay_btn.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if running else Color(0.56, 0.98, 0.72))
	if _local_relay_lan_lbl != null:
		_local_relay_lan_lbl.visible = running
		if running:
			var lp := int(nm.get("local_ws_relay_port"))
			_local_relay_lan_lbl.text = "LOCAL RELAY LIVE  •  LAN: ws://%s:%d" % [String(nm.call("get_local_lan_ip")), lp]


func _on_start_pressed() -> void:
	if _start_sent:
		return
	var nm: Node = _nm()
	if not bool(nm.get("is_host")) or not bool(nm.get("peer_connected")):
		return
	_start_sent = true
	if _start_btn != null:
		_start_btn.disabled = true
	AudioManager.play_sfx(&"ui_confirm")
	var eff_delay := int(nm.call("recommended_delay_for_ping", int(nm.get("ping_ms"))))
	nm.call("sync_lobby_config", _selected_mode, eff_delay)
	nm.call("send_enter_char_select")
	if _selected_mode == GameState.TOURNAMENT:
		GameState.start_online_tournament_setup()
	else:
		GameState.start_online_character_select()


func _on_disconnect_pressed() -> void:
	_start_sent = false
	if _start_btn != null:
		_start_btn.disabled = false
	AudioManager.play_sfx(&"ui_back")
	var nm: Node = _nm()
	if bool(nm.get("is_queuing")) or bool(nm.get("queue_ready_check_active")):
		nm.call("cancel_quick_match")
	else:
		nm.call("disconnect_session", true)
	nm.call("clear_disconnect_notice")
	_refresh_status()


func _on_back_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	_nm().call("clear_disconnect_notice")
	GameState.go_to_main_menu()


func _on_status_changed(_txt: String) -> void:
	_refresh_status()


func _on_room_code_received(_code: String) -> void:
	AudioManager.play_sfx(&"special_ready", -2.0)
	_refresh_status()


func _on_peer_ready_changed(connected: bool, _host_flag: bool) -> void:
	if not connected:
		_start_sent = false
		if _start_btn != null:
			_start_btn.disabled = false
	else:
		AudioManager.play_sfx(&"special_ready", -1.0)
	_refresh_status()


func _on_lobby_config_updated(cfg: Dictionary) -> void:
	_selected_mode = int(cfg.get("mode", _selected_mode))
	_refresh_pills()
	_refresh_status()


func _on_peer_disconnected_notice(_reason: String) -> void:
	_start_sent = false
	if _start_btn != null:
		_start_btn.disabled = false
	_refresh_status()


func _start_random_queue() -> void:
	var nm: Node = _nm()
	var rh := _relay_host_edit.text.strip_edges() if _relay_host_edit != null else ""
	nm.call("start_quick_match", _selected_mode, 2, rh)
	_refresh_status()


func _on_queue_btn_pressed() -> void:
	var nm: Node = _nm()
	if bool(nm.get("is_queuing")) or bool(nm.get("queue_ready_check_active")):
		AudioManager.play_sfx(&"ui_back")
		nm.call("cancel_quick_match")
		_refresh_status()
		return
	AudioManager.play_sfx(&"ui_confirm")
	_start_random_queue()


func _on_queue_match_found(mf_mode: int, _is_host_role: bool, timeout_sec: float, opp_name: String) -> void:
	_selected_mode = mf_mode
	_ready_last_warn_sec = -1
	AudioManager.play_sfx(&"special_ready", 1.5)
	if _ready_overlay != null:
		var mode_desc := "TOURNAMENT  •  RACE TO 3  •  2 BANS EACH" if mf_mode == GameState.TOURNAMENT else ("%s  •  AUTO-DELAY ROLLBACK" % _mode_display_name(mf_mode))
		_ready_overlay.open(mode_desc, opp_name, timeout_sec)
	_refresh_status()


func _on_queue_accept_state_changed(local_acc: bool, remote_acc: bool) -> void:
	if _ready_overlay != null:
		_ready_overlay.set_accept_state(local_acc, remote_acc)


func _on_queue_requeued(reason: String) -> void:
	AudioManager.play_sfx(&"ui_back", 0.0, 0.92)
	if _ready_overlay != null:
		_ready_overlay.visible = false
	_stage_sub.text = reason
	_refresh_status()


func _on_ready_check_accept() -> void:
	AudioManager.play_sfx(&"ui_confirm", 1.0)
	_nm().call("respond_queue_match", true)


func _on_ready_check_decline() -> void:
	AudioManager.play_sfx(&"ui_back")
	_nm().call("respond_queue_match", false)
	_refresh_status()


func _on_queue_counts_updated(_counts: Dictionary) -> void:
	_refresh_pills()


func _on_relay_health_updated(_state: String, _counts: Dictionary) -> void:
	_refresh_relay_pill()
	_refresh_pills()


func _refresh_relay_pill() -> void:
	var nm: Node = _nm()
	if _relay_pill_btn == null or nm == null:
		return
	var st := String(nm.get("relay_health_state"))
	match st:
		"ONLINE":
			_relay_dot.color = Color(0.28, 0.92, 0.56)
			_relay_pill_btn.text = "CLOUD RELAY: ONLINE"
			_relay_pill_btn.add_theme_color_override("font_color", Color(0.56, 0.98, 0.72))
			_relay_pill_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		"WAKING":
			_relay_dot.color = SfxtUi.GOLD_HI
			_relay_pill_btn.text = "CLOUD RELAY: WAKING UP..."
			_relay_pill_btn.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
			_relay_pill_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		"OFFLINE":
			_relay_dot.color = SfxtUi.CRIMSON_HI
			_relay_pill_btn.text = "CLOUD RELAY: OFFLINE  (CLICK TO RETRY)"
			_relay_pill_btn.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			_relay_pill_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		_:
			_relay_dot.color = SfxtUi.CHROME_MID
			_relay_pill_btn.text = "CLOUD RELAY: CHECKING..."
			_relay_pill_btn.add_theme_color_override("font_color", SfxtUi.CHROME_HI)
			_relay_pill_btn.add_theme_color_override("font_hover_color", Color.WHITE)


func _on_queue_matched(host_flag: bool, matched_mode: int) -> void:
	_selected_mode = matched_mode
	if _ready_overlay != null:
		_ready_overlay.visible = false
	AudioManager.play_sfx(&"special_ready", 0.5)
	_refresh_status()
	if host_flag:
		# Brief 0.75s RTT probe window so Auto-Delay locks in accurate ping before entering draft!
		await get_tree().create_timer(0.75).timeout
		if not is_inside_tree():
			return
		var nm: Node = _nm()
		if nm != null and bool(nm.get("peer_connected")) and bool(nm.get("is_host")):
			_on_start_pressed()


func _on_remote_name_updated(_rname: String) -> void:
	_refresh_status()


func _on_lan_hosts_updated(hosts: Array) -> void:
	_rebuild_lan_rooms(hosts)


func _rebuild_lan_rooms(hosts: Array) -> void:
	for c in _lan_rooms_box.get_children():
		c.queue_free()
	_lan_empty_lbl.visible = hosts.is_empty()
	for h_var in hosts:
		var h: Dictionary = h_var
		var m_id := int(h.get("mode", 1))
		var ip_val := String(h.get("ip", ""))
		var port_val := int(h.get("port", 7777))
		var row := _make_primary_btn("JOIN  %s  •  %s  •  %s" % [String(h.get("name", "HOST")), _mode_display_name(m_id), ip_val], 15, false)
		row.custom_minimum_size = Vector2(492, 42)
		row.pressed.connect(func():
			AudioManager.play_sfx(&"ui_confirm")
			_nm().call("clear_disconnect_notice")
			_nm().call("join_enet", ip_val, port_val, true)
			_refresh_status()
		)
		_lan_rooms_box.add_child(row)


func _mode_display_name(m: int) -> String:
	if m == GameState.TAG_TEAM:
		return "3V3 TAG"
	if m == GameState.TOURNAMENT:
		return "TOURNAMENT"
	return "1V1 VERSUS"


func _refresh_pills() -> void:
	var nm: Node = _nm()
	var q_on := bool(nm.get("is_queuing")) or bool(nm.get("queue_ready_check_active"))
	var can_edit: bool = (not bool(nm.get("online_active"))) or (bool(nm.get("is_host")) and not q_on)
	var modes := [GameState.VERSUS, GameState.TAG_TEAM, GameState.TOURNAMENT]
	var q_counts: Dictionary = nm.get("queue_counts") as Dictionary
	var labels_m := ["1V1 VERSUS", "3V3 TAG", "TOURNAMENT"]
	for i in _mode_btns.size():
		var cnt := int(q_counts.get(modes[i], 0)) if q_counts != null else 0
		_mode_btns[i].text = "%s (%d)" % [labels_m[i], cnt] if cnt > 0 else labels_m[i]
		_style_pill(_mode_btns[i], _selected_mode == modes[i], can_edit)
	if _queue_btn != null:
		_queue_btn.text = "CANCEL SEARCH" if q_on else ("FIND RANDOM %s" % _mode_display_name(_selected_mode))


func _refresh_status() -> void:
	var nm: Node = _nm()
	var is_on: bool = bool(nm.get("online_active"))
	var host_flag: bool = bool(nm.get("is_host"))
	var conn_flag: bool = bool(nm.get("peer_connected"))
	var q_flag: bool = bool(nm.get("is_queuing"))
	var rc_flag: bool = bool(nm.get("queue_ready_check_active"))
	var rc: String = String(nm.get("room_code"))
	var st_txt: String = String(nm.get("status_text"))
	var dc_reason: String = String(nm.get("last_disconnect_reason"))
	var dc_was_rq: bool = bool(nm.get("last_disconnect_was_rq"))

	_refresh_pills()
	_refresh_local_relay_ui()
	_disconnect_btn.visible = is_on and not rc_flag
	_disconnect_btn.text = "CANCEL QUEUE" if q_flag else "DISCONNECT"
	_copy_code_btn.visible = is_on and not conn_flag and not q_flag and not rc_flag and not rc.is_empty() and not bool(nm.get("is_random_queue_match"))
	_start_btn.visible = is_on and conn_flag and host_flag and not q_flag and not rc_flag and not bool(nm.get("is_random_queue_match"))
	_start_btn.disabled = _start_sent
	_start_btn.text = "ENTER TOURNAMENT SETUP" if _selected_mode == GameState.TOURNAMENT else "ENTER CHARACTER SELECT"
	_requeue_btn.visible = (not is_on) and dc_was_rq and not dc_reason.is_empty()
	_requeue_btn.text = "RE-QUEUE  %s" % _mode_display_name(int(nm.get("last_rq_mode")))

	if not is_on:
		var is_dc := not dc_reason.is_empty()
		var is_err := is_dc or st_txt.find("ERROR") != -1 or st_txt.find("UNREACHABLE") != -1 or st_txt.find("FAILED") != -1 \
			or st_txt.find("RESOLVE") != -1 or st_txt.find("INVALID") != -1 or st_txt.find("COULD NOT") != -1 \
			or st_txt.find("TIMED OUT") != -1 or st_txt.find("NOT FOUND") != -1 or st_txt.find("FULL") != -1 \
			or st_txt.find("DISCONNECTED") != -1 or st_txt.find("DECLINED") != -1
		_stage_kicker.text = "OPPONENT LEFT" if is_dc else ("NOTICE" if is_err else "LOBBY")
		_stage_headline.text = "DISCONNECTED" if is_dc else ("NOTICE" if is_err else "READY")
		_stage_headline.add_theme_font_size_override("font_size", 58 if is_dc else 76)
		_stage_sub.text = dc_reason if is_dc else (st_txt if is_err else "")
		_stage_sub.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if is_err else SfxtUi.BONE_DIM)
		return

	var my_name: String = String(nm.get("player_name"))
	var opp_name: String = String(nm.get("remote_player_name"))
	var is_rq_match: bool = bool(nm.get("is_random_queue_match"))
	_stage_sub.add_theme_color_override("font_color", SfxtUi.BONE)
	if q_flag:
		_stage_kicker.text = "RANDOM QUEUE  •  %s" % _mode_display_name(_selected_mode)
		_stage_headline.add_theme_font_size_override("font_size", 58)
		_stage_sub.text = st_txt
	elif is_rq_match:
		_stage_kicker.text = "MATCH FOUND  •  %s VS %s" % [my_name, opp_name] if conn_flag else "MATCH FOUND  •  CONNECTING..."
		_stage_headline.text = "LOCKED IN" if conn_flag else "MATCHED"
		_stage_headline.add_theme_font_size_override("font_size", 64)
		_stage_sub.text = "Calibrating live ping for smooth rollback — entering arena..."
	elif not rc.is_empty():
		_stage_headline.add_theme_font_size_override("font_size", 80)
		var spaced := ""
		for i in rc.length():
			if i > 0: spaced += " "
			spaced += rc[i]
		_stage_kicker.text = "ROOM CODE  •  %s VS %s" % [my_name, opp_name] if conn_flag else "ROOM CODE  •  SHARE THIS CODE"
		_stage_headline.text = spaced
		_stage_sub.text = "%s joined — press Start to enter!" % opp_name if (conn_flag and host_flag) else ("Connected to %s — waiting for Host..." % opp_name if conn_flag else "Waiting for opponent to enter code %s..." % rc)
	elif conn_flag:
		_stage_headline.add_theme_font_size_override("font_size", 80)
		_stage_kicker.text = "%s (P1)  VS  %s (P2)" % [String(nm.call("get_p1_username")), String(nm.call("get_p2_username"))]
		_stage_headline.text = "READY"
		_stage_sub.text = "%s connected — press Start to begin!" % opp_name if host_flag else "Connected to %s — waiting for Host..." % opp_name
	else:
		_stage_headline.add_theme_font_size_override("font_size", 80)
		_stage_kicker.text = "%s  •  %s" % [my_name, "HOST (P1)" if host_flag else "CHALLENGER (P2)"]
		_stage_headline.text = "WAITING" if host_flag else "JOINING"
		_stage_sub.text = st_txt


# =========================================================================
# CLEAN EDITORIAL STYLE HELPERS
# =========================================================================

func _make_note(txt: String) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = txt
	SfxtUi.style_label(l, SfxtUi.font_meta(), 12, Color(0.78, 0.77, 0.74, 0.88), 2, Vector2i(1, 1))
	return l


func _make_input(initial: String, placeholder: String) -> LineEdit:
	var le := LineEdit.new()
	le.text = initial
	le.placeholder_text = placeholder
	le.add_theme_font_override("font", SfxtUi.font_header())
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_color_override("font_color", SfxtUi.BONE)
	le.add_theme_color_override("font_placeholder_color", Color(0.56, 0.55, 0.52, 0.65))
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.035, 0.037, 0.048, 0.84)
	sb_n.border_width_bottom = 2
	sb_n.border_color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.45)
	sb_n.content_margin_left = 12; sb_n.content_margin_right = 12
	var sb_f := sb_n.duplicate() as StyleBoxFlat
	sb_f.border_color = SfxtUi.GOLD_HI
	sb_f.bg_color = Color(0.06, 0.056, 0.072, 0.94)
	le.add_theme_stylebox_override("normal", sb_n)
	le.add_theme_stylebox_override("focus", sb_f)
	return le


func _make_pill_btn(txt: String, font_sz: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", SfxtUi.font_header())
	b.add_theme_font_size_override("font_size", font_sz)
	_style_pill(b, false, true)
	return b


func _style_pill(b: Button, active: bool, enabled: bool) -> void:
	b.disabled = not enabled
	# Sleek Gunarok obsidian-and-steel editorial pill (NO muddy brown-gold AI boxes!)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.085, 0.092, 0.120, 0.94) if active else Color(0.032, 0.035, 0.048, 0.72)
	sb.border_width_bottom = 2 if active else 1
	sb.border_width_top = 0; sb.border_width_left = 0; sb.border_width_right = 0
	sb.border_color = Color.WHITE if active else Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.25)
	sb.content_margin_left = 8; sb.content_margin_right = 8
	var h := sb.duplicate() as StyleBoxFlat
	h.border_color = SfxtUi.GOLD_HI
	h.border_width_bottom = 2
	h.bg_color = Color(0.11, 0.12, 0.16, 0.96)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_color", Color.WHITE if active else Color(0.76, 0.78, 0.82, 0.78))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.50, 0.52, 0.56, 0.50))


func _make_primary_btn(txt: String, font_sz: int, primary: bool, danger: bool = false) -> Button:
	var b := Button.new()
	b.text = txt
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary and not danger:
		# Authentic Gunarok Forged Steel & Beveled Arcade Plate (matches ResultScreen & Controls!)
		UiStyle.style_button(b, font_sz)
		return b
	# Sleek smoked-obsidian steel blade for secondary / danger actions
	b.add_theme_font_override("font", SfxtUi.font_display() if font_sz >= 20 else SfxtUi.font_header())
	b.add_theme_font_size_override("font_size", font_sz)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.10, 0.030, 0.036, 0.90) if danger else Color(0.052, 0.058, 0.078, 0.92)
	sb_n.border_width_bottom = 2
	sb_n.border_width_top = 1; sb_n.border_width_left = 1; sb_n.border_width_right = 1
	sb_n.border_color = SfxtUi.CRIMSON if danger else Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.42)
	sb_n.content_margin_left = 16; sb_n.content_margin_right = 16
	sb_n.content_margin_top = 0; sb_n.content_margin_bottom = 2
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.18, 0.045, 0.055, 0.96) if danger else Color(0.095, 0.105, 0.140, 0.98)
	sb_h.border_color = SfxtUi.CRIMSON_HI if danger else Color.WHITE
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("focus", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	b.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if danger else SfxtUi.BONE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


# =========================================================================
# OCTAGONAL RANDOM QUEUE SEARCH RING (Matches Tournament Draft Ring!)
# =========================================================================

class QueueChronoRing extends Control:
	var _t := 0.0
	var _elapsed := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func tick_search(elapsed: float, delta: float) -> void:
		_elapsed = elapsed
		_t += delta
		queue_redraw()

	static func _oct_verts(center: Vector2, rad: float, rot: float = 0.0) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 8:
			var a := -PI * 0.5 + PI / 8.0 + rot + float(k) * (TAU / 8.0)
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		return pts

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		# Expanding gold sonar pulse octagon
		var wave := fmod(_t * 0.65, 1.0)
		var wave_r := lerpf(r * 0.90, r * 1.24, wave)
		var wave_pts := _oct_verts(c, wave_r)
		wave_pts.append(wave_pts[0])
		draw_polyline(wave_pts, Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, (1.0 - wave) * 0.36), 2.0, true)

		# Smoked obsidian octagonal base
		draw_colored_polygon(_oct_verts(c, r), Color(0.035, 0.037, 0.052, 0.72))
		var outer := _oct_verts(c, r)
		outer.append(outer[0])
		draw_polyline(outer, Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.24), 1.5, true)

		# Sweeping 2-segment gold tracer walking the 8-sided octagon perimeter
		var seg_verts := _oct_verts(c, r - 4.0)
		var head := fmod(_t * 0.55, 1.0) * 8.0
		for step in 22:
			var f0 := fmod(head - float(step) * 0.14 + 80.0, 8.0)
			var f1 := fmod(head - float(step + 1) * 0.14 + 80.0, 8.0)
			var i0 := int(floor(f0)) % 8
			var i1 := int(floor(f1)) % 8
			var p0 := seg_verts[i0].lerp(seg_verts[(i0 + 1) % 8], f0 - floor(f0))
			var p1 := seg_verts[i1].lerp(seg_verts[(i1 + 1) % 8], f1 - floor(f1))
			if p0.distance_to(p1) < r * 0.9:
				var alpha := (1.0 - float(step) / 22.0) * 0.92
				draw_line(p0, p1, Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, alpha), 3.6, true)


# =========================================================================
# LEAGUE OF LEGENDS-STYLE "MATCH FOUND!" 12S OCTAGONAL READY CHECK OVERLAY
# =========================================================================

class MatchReadyCheckOverlay extends Control:
	signal accepted
	signal declined

	var _rem := 12.0
	var _tot := 12.0
	var _t := 0.0
	var _local_ok := false
	var _remote_ok := false

	var _mode_lbl: Label
	var _opp_lbl: Label
	var _num_lbl: Label
	var _pips_lbl: Label
	var _accept_btn: Button
	var _decline_btn: Button

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

		var title := Label.new()
		title.offset_left = 240.0; title.offset_right = 1040.0
		title.offset_top = 104.0; title.offset_bottom = 180.0
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.text = "MATCH FOUND!"
		SfxtUi.style_label(title, SfxtUi.font_display(), 68, Color.WHITE, 6, Vector2i(3, 4))
		HudElements.apply_metallic_sheen(title, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.72, 0.0, 68.0, 2.0)
		add_child(title)

		_mode_lbl = Label.new()
		_mode_lbl.offset_left = 240.0; _mode_lbl.offset_right = 1040.0
		_mode_lbl.offset_top = 186.0; _mode_lbl.offset_bottom = 212.0
		_mode_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		SfxtUi.style_label(_mode_lbl, SfxtUi.font_header(), 14, SfxtUi.CHROME_HI, 3, Vector2i(1, 1))
		add_child(_mode_lbl)

		_num_lbl = Label.new()
		_num_lbl.offset_left = 540.0; _num_lbl.offset_right = 740.0
		_num_lbl.offset_top = 294.0; _num_lbl.offset_bottom = 398.0
		_num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(_num_lbl, SfxtUi.font_impact(), 82, Color.WHITE, 6, Vector2i(3, 4))
		add_child(_num_lbl)

		_opp_lbl = Label.new()
		_opp_lbl.offset_left = 240.0; _opp_lbl.offset_right = 1040.0
		_opp_lbl.offset_top = 468.0; _opp_lbl.offset_bottom = 496.0
		_opp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		SfxtUi.style_label(_opp_lbl, SfxtUi.font_header(), 15, SfxtUi.BONE, 3, Vector2i(1, 1))
		add_child(_opp_lbl)

		_pips_lbl = Label.new()
		_pips_lbl.offset_left = 240.0; _pips_lbl.offset_right = 1040.0
		_pips_lbl.offset_top = 496.0; _pips_lbl.offset_bottom = 522.0
		_pips_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		SfxtUi.style_label(_pips_lbl, SfxtUi.font_meta(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
		add_child(_pips_lbl)

		_accept_btn = Button.new()
		_accept_btn.offset_left = 440.0; _accept_btn.offset_right = 840.0
		_accept_btn.offset_top = 538.0; _accept_btn.offset_bottom = 602.0
		_accept_btn.text = "ACCEPT MATCH  [ENTER]"
		_accept_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UiStyle.style_button(_accept_btn, 26)
		_accept_btn.pressed.connect(func(): accepted.emit())
		add_child(_accept_btn)

		_decline_btn = Button.new()
		_decline_btn.offset_left = 550.0; _decline_btn.offset_right = 730.0
		_decline_btn.offset_top = 616.0; _decline_btn.offset_bottom = 652.0
		_decline_btn.text = "DECLINE  [ESC]"
		_decline_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_decline_btn.add_theme_font_override("font", SfxtUi.font_header())
		_decline_btn.add_theme_font_size_override("font_size", 14)
		var sb_d := StyleBoxFlat.new()
		sb_d.bg_color = Color(0.11, 0.035, 0.04, 0.88)
		sb_d.set_border_width_all(1)
		sb_d.border_color = SfxtUi.CRIMSON
		var sb_dh := sb_d.duplicate() as StyleBoxFlat
		sb_dh.bg_color = Color(0.22, 0.05, 0.06, 0.96)
		sb_dh.border_color = SfxtUi.CRIMSON_HI
		_decline_btn.add_theme_stylebox_override("normal", sb_d)
		_decline_btn.add_theme_stylebox_override("hover", sb_dh)
		_decline_btn.add_theme_stylebox_override("pressed", sb_dh)
		_decline_btn.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
		_decline_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		_decline_btn.pressed.connect(func(): declined.emit())
		add_child(_decline_btn)

	func open(mode_desc: String, opp_name: String, timeout_sec: float) -> void:
		_tot = maxf(5.0, timeout_sec)
		_rem = _tot
		_local_ok = false
		_remote_ok = false
		_mode_lbl.text = mode_desc
		_opp_lbl.text = "OPPONENT FOUND  •  %s" % opp_name
		_accept_btn.disabled = false
		_accept_btn.text = "ACCEPT MATCH  [ENTER]"
		_decline_btn.visible = true
		_refresh_pips()
		visible = true
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.16)

	func set_accept_state(local_ok: bool, remote_ok: bool) -> void:
		_local_ok = local_ok
		_remote_ok = remote_ok
		if _local_ok:
			_accept_btn.disabled = true
			_accept_btn.text = "ACCEPTED  •  WAITING FOR OPPONENT..."
			_decline_btn.visible = false
		_refresh_pips()
		queue_redraw()

	func _refresh_pips() -> void:
		var y_txt := "YOU: READY ✓" if _local_ok else "YOU: WAITING..."
		var o_txt := "OPPONENT: READY ✓" if _remote_ok else "OPPONENT: WAITING..."
		_pips_lbl.text = "%s     •     %s" % [y_txt, o_txt]

	func update_timer(rem: float, tot: float, delta: float) -> void:
		_rem = maxf(0.0, rem)
		_tot = maxf(1.0, tot)
		_t += delta
		var secs := int(ceil(_rem))
		_num_lbl.text = str(secs)
		var urgent := _rem <= 4.0 and not _local_ok
		_num_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if urgent else Color.WHITE)
		queue_redraw()

	static func _oct_verts(center: Vector2, rad: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 8:
			var a := -PI * 0.5 + PI / 8.0 + float(k) * (TAU / 8.0)
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		return pts

	static func _oct_progress_path(center: Vector2, rad: float, ratio: float) -> PackedVector2Array:
		var clamped := clampf(ratio, 0.0, 1.0)
		var out := PackedVector2Array()
		if clamped <= 0.001:
			return out
		var verts := _oct_verts(center, rad)
		var top_mid := (verts[7] + verts[0]) * 0.5
		var loop := PackedVector2Array([top_mid, verts[0], verts[1], verts[2], verts[3], verts[4], verts[5], verts[6], verts[7], top_mid])
		var total_len := 0.0
		var seg_lens: Array[float] = []
		for s in range(loop.size() - 1):
			var l := loop[s].distance_to(loop[s + 1])
			seg_lens.append(l)
			total_len += l
		var target := total_len * clamped
		out.append(loop[0])
		var acc := 0.0
		for s in range(seg_lens.size()):
			var sl := seg_lens[s]
			if acc + sl >= target:
				var f := (target - acc) / maxf(sl, 0.001)
				out.append(loop[s].lerp(loop[s + 1], f))
				break
			out.append(loop[s + 1])
			acc += sl
		return out

	func _draw() -> void:
		var w := maxf(size.x, 1280.0)
		var h := maxf(size.y, 720.0)
		# Deep smoky obsidian backdrop veil
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.015, 0.016, 0.025, 0.90))

		var c := Vector2(w * 0.5, 346.0)
		var r := 96.0
		var ratio := clampf(_rem / _tot, 0.0, 1.0)
		var urgent := _rem <= 4.0 and not _local_ok
		var ring_col := Color(0.32, 0.92, 0.56) if _local_ok else (SfxtUi.CRIMSON_HI if urgent else SfxtUi.GOLD_HI)
		var pulse := 0.5 + 0.5 * sin(_t * (9.0 if urgent else 3.2))

		# Outer pulsing octagonal halo
		var halo := _oct_verts(c, r + 14.0 + pulse * 5.0)
		halo.append(halo[0])
		draw_polyline(halo, Color(ring_col.r, ring_col.g, ring_col.b, 0.25 + 0.20 * pulse), 2.0, true)

		# Smoked obsidian octagonal chamber
		draw_colored_polygon(_oct_verts(c, r), Color(0.04, 0.042, 0.06, 0.96))
		var track := _oct_verts(c, r - 4.0)
		track.append(track[0])
		draw_polyline(track, Color(1.0, 1.0, 1.0, 0.14), 5.0, true)

		# True 8-sided octagonal countdown progress perimeter + leading diamond spark!
		var prog := _oct_progress_path(c, r - 4.0, ratio)
		if prog.size() >= 2:
			draw_polyline(prog, ring_col, 6.0, true)
			var tip := prog[prog.size() - 1]
			var d_sz := 6.5
			draw_colored_polygon(PackedVector2Array([
				tip + Vector2(0, -d_sz), tip + Vector2(d_sz, 0),
				tip + Vector2(0, d_sz), tip + Vector2(-d_sz, 0),
			]), Color.WHITE)

		# Two sculpted ready-state diamonds flanking the octagon (YOU left, OPPONENT right)
		for side_i in 2:
			var is_ready := _local_ok if side_i == 0 else _remote_ok
			var dc := Vector2(c.x - 168.0 if side_i == 0 else c.x + 168.0, c.y)
			var dr := 22.0
			var dia := PackedVector2Array([
				dc + Vector2(0, -dr), dc + Vector2(dr, 0),
				dc + Vector2(0, dr), dc + Vector2(-dr, 0),
			])
			draw_colored_polygon(dia, Color(0.10, 0.26, 0.16, 0.95) if is_ready else Color(0.05, 0.055, 0.075, 0.92))
			var dia_ol := dia.duplicate()
			dia_ol.append(dia[0])
			draw_polyline(dia_ol, Color(0.38, 0.98, 0.62) if is_ready else Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.45), 2.5, true)


class LobbyScrim extends Control:
	var _time := 0.0
	var _motes: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 20261206
		for _i in 24:
			_motes.append({
				"pos": Vector2(_rng.randf_range(0.0, 1280.0), _rng.randf_range(0.0, 720.0)),
				"spd": _rng.randf_range(12.0, 32.0),
				"sz": _rng.randf_range(1.6, 2.6),
				"ph": _rng.randf_range(0.0, TAU),
			})

	func _process(delta: float) -> void:
		_time += delta
		for m in _motes:
			var p: Vector2 = m["pos"]
			p.y -= float(m["spd"]) * delta
			p.x += sin(_time * 1.0 + float(m["ph"])) * 8.0 * delta
			if p.y < -12.0: p.y = 732.0
			m["pos"] = p
		queue_redraw()

	func _draw() -> void:
		var w := maxf(size.x, 1280.0)
		var h := maxf(size.y, 720.0)
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([
				Color(0.020, 0.022, 0.032, 0.90), Color(0.018, 0.020, 0.028, 0.72),
				Color(0.014, 0.016, 0.022, 0.84), Color(0.018, 0.020, 0.028, 0.94),
			])
		)
		for m in _motes:
			var a := 0.20 + 0.14 * sin(_time * 2.2 + float(m["ph"]))
			draw_circle(m["pos"] as Vector2, float(m["sz"]), Color(1.0, 0.84, 0.42, a))

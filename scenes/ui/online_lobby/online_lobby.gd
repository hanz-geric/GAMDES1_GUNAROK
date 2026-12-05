extends Control
## Editorial AAA Online & LAN Multiplayer Lobby (Matches Gunarok MainMenu & PauseMenu craft)
## - Full-bleed Mount Olympus backdrop with slow Ken Burns drift & feather-soft left vignette
## - Left-anchored forged metallic display header, expanding gold-to-silver rule & 1px silver rail
## - Clean gliding typographic blades (ZERO cluttered gray dashboards or nested boxes!)
## - 2-Step flow: Home Rail (LAN / Room Code / Direct IP / Return) -> focused open sub-view

enum View { HOME, LAN, ROOM_CODE, DIRECT_IP }

var _view: View = View.HOME
var _selected_mode: int = GameState.VERSUS
var _selected_delay: int = 2
var _time := 0.0
var _home_focus := 0
var _sounds_on := false

var _scrim: LobbyScrim
var _kicker_lbl: Label
var _title_lbl: Label
var _rule_bar: Control
var _desc_lbl: Label
var _footer_lbl: Label
var _ip_kicker: Label
var _ip_value: Label

# Left-rail views
var _home_view: Control
var _home_btns: Array[Button] = []
var _home_blades: Array[LobbyBlade] = []
var _format_val_lbl: Label
var _delay_val_lbl: Label

var _lan_view: Control
var _lan_host_blade: LobbyBlade
var _lan_rooms_box: VBoxContainer
var _lan_empty_lbl: Label

var _room_view: Control
var _code_input: LineEdit
var _relay_host_edit: LineEdit
var _relay_port_edit: LineEdit

var _direct_view: Control
var _direct_ip_edit: LineEdit
var _direct_port_edit: LineEdit

# Right open stage (live connection status / giant room code / start match CTA)
var _stage_panel: Control
var _stage_kicker: Label
var _stage_headline: Label
var _stage_sub: Label
var _stage_ping: Label
var _copy_code_btn: Button
var _enter_cs_btn: Button
var _enter_cs_blade: LobbyBlade
var _disconnect_btn: Button
var _disconnect_blade: LobbyBlade

const HOME_DESCS := [
	"SAME WI-FI OR LOCAL NETWORK   •   AUTO-DISCOVERS NEARBY HOSTS ON PORT 47292",
	"INSTANT 4-LETTER ROOM CODE   •   WORKS LOCALLY OUT OF THE BOX OR OVER A CLOUD RELAY",
	"DIRECT IP CONNECTION   •   FOR LAN, PORT-FORWARDING, ZEROTIER, RADMIN VPN & TAILSCALE",
	"RETURN TO THE MAIN MENU",
]

@onready var background_tex: TextureRect = $Background


func _nm() -> Node:
	return GameState.get_net()


func _ready() -> void:
	var nm: Node = _nm()
	var mm: int = int(nm.get("match_mode"))
	_selected_mode = mm if mm in [GameState.VERSUS, GameState.TAG_TEAM] else GameState.VERSUS
	_selected_delay = clampi(int(nm.get("input_delay")), 0, 4)

	background_tex.pivot_offset = Vector2(640.0, 360.0)
	background_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_scrim = LobbyScrim.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_scrim)
	move_child(_scrim, background_tex.get_index() + 1)

	_build_header_and_footer()
	_build_home_view()
	_build_lan_view()
	_build_room_view()
	_build_direct_view()
	_build_open_stage_status()

	nm.connect(&"status_changed", _on_status_changed)
	nm.connect(&"room_code_received", _on_room_code_received)
	nm.connect(&"peer_ready_changed", _on_peer_ready_changed)
	nm.connect(&"lan_hosts_updated", _on_lan_hosts_updated)
	nm.connect(&"lobby_config_updated", _on_lobby_config_updated)
	nm.connect(&"peer_disconnected_notice", _on_peer_disconnected_notice)

	nm.call("start_lan_discovery")
	_set_view(View.HOME)
	_refresh_status()
	_enable_sounds.call_deferred()


func _enable_sounds() -> void:
	_sounds_on = true


func _exit_tree() -> void:
	var nm: Node = _nm()
	if nm == null:
		return
	nm.call("stop_lan_discovery")
	if nm.is_connected(&"status_changed", _on_status_changed):
		nm.disconnect(&"status_changed", _on_status_changed)
	if nm.is_connected(&"room_code_received", _on_room_code_received):
		nm.disconnect(&"room_code_received", _on_room_code_received)
	if nm.is_connected(&"peer_ready_changed", _on_peer_ready_changed):
		nm.disconnect(&"peer_ready_changed", _on_peer_ready_changed)
	if nm.is_connected(&"lan_hosts_updated", _on_lan_hosts_updated):
		nm.disconnect(&"lan_hosts_updated", _on_lan_hosts_updated)
	if nm.is_connected(&"lobby_config_updated", _on_lobby_config_updated):
		nm.disconnect(&"lobby_config_updated", _on_lobby_config_updated)
	if nm.is_connected(&"peer_disconnected_notice", _on_peer_disconnected_notice):
		nm.disconnect(&"peer_disconnected_notice", _on_peer_disconnected_notice)


func _process(delta: float) -> void:
	_time += delta
	var kb_s := 1.04 + 0.022 * sin(_time * 0.20)
	background_tex.scale = Vector2(kb_s, kb_s)
	background_tex.position = Vector2(sin(_time * 0.14) * 14.0, cos(_time * 0.12) * 4.0)

	var nm: Node = _nm()
	if nm != null and bool(nm.get("peer_connected")):
		_stage_ping.text = "PING %d MS   •   ROLLBACK 8F   •   DELAY %dF" % [int(nm.get("ping_ms")), _selected_delay]
	else:
		_stage_ping.text = "FORMAT: %s   •   DELAY: %dF" % ["3V3 TAG" if _selected_mode == GameState.TAG_TEAM else "1V1 VERSUS", _selected_delay]


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_pressed() and not event.is_echo()):
		return
	# Don't hijack Backspace/WASD while typing inside a LineEdit
	var focused_ctrl := get_viewport().gui_get_focus_owner()
	if focused_ctrl is LineEdit:
		if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
			focused_ctrl.release_focus()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		get_viewport().set_input_as_handled()
		_go_back()
		return
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK]:
		get_viewport().set_input_as_handled()
		_go_back()
		return

	if _view == View.HOME:
		if event.is_action_pressed(&"p1_jump") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_W):
			get_viewport().set_input_as_handled()
			_home_btns[(_home_focus - 1 + _home_btns.size()) % _home_btns.size()].grab_focus()
		elif event.is_action_pressed(&"p1_crouch") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_S):
			get_viewport().set_input_as_handled()
			_home_btns[(_home_focus + 1) % _home_btns.size()].grab_focus()
		elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"p1_left"):
			get_viewport().set_input_as_handled()
			_toggle_mode()
		elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"p1_right"):
			get_viewport().set_input_as_handled()
			_cycle_delay(1)


# =========================================================================
# HEADER, FOOTER & FLOATING IP INDICATOR (Matches MainMenu Exact Coordinates)
# =========================================================================

func _build_header_and_footer() -> void:
	_kicker_lbl = Label.new()
	_kicker_lbl.offset_left = 68.0; _kicker_lbl.offset_right = 640.0
	_kicker_lbl.offset_top = 48.0; _kicker_lbl.offset_bottom = 70.0
	_kicker_lbl.text = "MULTIPLAYER   •   60 HZ GGPO ROLLBACK"
	SfxtUi.style_label(_kicker_lbl, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 3, Vector2i(1, 2))
	add_child(_kicker_lbl)

	_title_lbl = Label.new()
	_title_lbl.offset_left = 64.0; _title_lbl.offset_right = 760.0
	_title_lbl.offset_top = 66.0; _title_lbl.offset_bottom = 136.0
	_title_lbl.text = "ONLINE / LAN"
	SfxtUi.style_label(_title_lbl, SfxtUi.font_display(), 58, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(_title_lbl, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.5, 0.54, 0.0, 58.0, 2.0)
	add_child(_title_lbl)

	_rule_bar = Control.new()
	_rule_bar.offset_left = 68.0; _rule_bar.offset_right = 490.0
	_rule_bar.offset_top = 140.0; _rule_bar.offset_bottom = 148.0
	_rule_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule_bar.draw.connect(func():
		_rule_bar.draw_polygon(
			PackedVector2Array([Vector2(0, 2), Vector2(420, 2), Vector2(420, 4), Vector2(0, 4)]),
			PackedColorArray([SfxtUi.GOLD_HI, Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), SfxtUi.GOLD])
		)
		_rule_bar.draw_rect(Rect2(0, 1, 92, 4), SfxtUi.GOLD_HI)
	)
	add_child(_rule_bar)

	# Quiet 1px architectural brushed-silver rail behind left blades
	var rail := ColorRect.new()
	rail.offset_left = 68.0; rail.offset_right = 69.0
	rail.offset_top = 178.0; rail.offset_bottom = 556.0
	rail.color = Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.22)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)

	# Editorial description caption with vertical gold tick (exact MainMenu rhythm)
	var tick := ColorRect.new()
	tick.offset_left = 68.0; tick.offset_right = 71.0
	tick.offset_top = 626.0; tick.offset_bottom = 646.0
	tick.color = SfxtUi.GOLD
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tick)

	_desc_lbl = Label.new()
	_desc_lbl.offset_left = 82.0; _desc_lbl.offset_right = 840.0
	_desc_lbl.offset_top = 624.0; _desc_lbl.offset_bottom = 650.0
	_desc_lbl.text = HOME_DESCS[0]
	SfxtUi.style_label(_desc_lbl, SfxtUi.font_header(), 13, Color(0.92, 0.90, 0.86), 3, Vector2i(1, 2))
	add_child(_desc_lbl)

	_footer_lbl = Label.new()
	_footer_lbl.offset_left = 68.0; _footer_lbl.offset_right = 860.0
	_footer_lbl.offset_top = 680.0; _footer_lbl.offset_bottom = 706.0
	_footer_lbl.text = "[↑↓] SELECT   •   [ENTER] CONFIRM   •   [ESC / BACKSPACE] BACK"
	SfxtUi.style_label(_footer_lbl, SfxtUi.font_meta(), 12, Color(0.82, 0.80, 0.76, 0.84), 3, Vector2i(1, 1))
	add_child(_footer_lbl)

	# Floating bottom-right Local IP readout (matches MainMenu stage preview spot)
	_ip_kicker = Label.new()
	_ip_kicker.offset_left = 880.0; _ip_kicker.offset_right = 1222.0
	_ip_kicker.offset_top = 622.0; _ip_kicker.offset_bottom = 644.0
	_ip_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ip_kicker.text = "YOUR LOCAL LAN IP"
	SfxtUi.style_label(_ip_kicker, SfxtUi.font_header(), 12, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	add_child(_ip_kicker)

	_ip_value = Label.new()
	_ip_value.offset_left = 840.0; _ip_value.offset_right = 1222.0
	_ip_value.offset_top = 644.0; _ip_value.offset_bottom = 686.0
	_ip_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ip_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ip_value.text = String(_nm().call("get_local_lan_ip"))
	SfxtUi.style_label(_ip_value, SfxtUi.font_display(), 26, SfxtUi.BONE, 4, Vector2i(2, 3))
	add_child(_ip_value)


# =========================================================================
# VIEW 0: HOME RAIL (4 Clean Blades + Inline Format & Delay Strip)
# =========================================================================

func _build_home_view() -> void:
	_home_view = Control.new()
	_home_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_home_view)

	var vbox := VBoxContainer.new()
	vbox.offset_left = 68.0; vbox.offset_right = 478.0
	vbox.offset_top = 186.0; vbox.offset_bottom = 414.0
	vbox.add_theme_constant_override("separation", 6)
	_home_view.add_child(vbox)

	var specs := [
		["LAN PLAY", false, func(): _set_view(View.LAN)],
		["ONLINE ROOM CODE", false, func(): _set_view(View.ROOM_CODE)],
		["DIRECT IP", false, func(): _set_view(View.DIRECT_IP)],
		["BACK TO MENU", true, func(): _return_to_main_menu()],
	]
	for i in specs.size():
		var sp: Array = specs[i]
		var pair := _make_blade_button(i + 1, String(sp[0]), bool(sp[1]))
		var btn: Button = pair[0]
		var blade: LobbyBlade = pair[1]
		btn.focus_entered.connect(_on_home_focused.bind(i))
		btn.mouse_entered.connect(btn.grab_focus)
		btn.pressed.connect(func():
			AudioManager.play_sfx(&"ui_back" if bool(sp[1]) else &"ui_confirm")
			blade.trigger_flash()
			(sp[2] as Callable).call()
		)
		vbox.add_child(btn)
		_home_btns.append(btn)
		_home_blades.append(blade)

	# Open, airy inline Match Settings (NO heavy panel box!)
	var set_kicker := Label.new()
	set_kicker.offset_left = 84.0; set_kicker.offset_right = 460.0
	set_kicker.offset_top = 444.0; set_kicker.offset_bottom = 466.0
	set_kicker.text = "MATCH SETTINGS"
	SfxtUi.style_label(set_kicker, SfxtUi.font_header(), 12, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	_home_view.add_child(set_kicker)

	_format_val_lbl = _make_inline_toggle("FORMAT", "‹  1V1 VERSUS  ›", 472.0, _toggle_mode)
	_delay_val_lbl = _make_inline_toggle("INPUT DELAY", "‹  2 FRAMES  ›", 510.0, func(): _cycle_delay(1))
	_refresh_settings_labels()


func _make_inline_toggle(lbl_text: String, val_text: String, y: float, on_click: Callable) -> Label:
	var k := Label.new()
	k.offset_left = 84.0; k.offset_right = 212.0
	k.offset_top = y; k.offset_bottom = y + 32.0
	k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	k.text = lbl_text
	SfxtUi.style_label(k, SfxtUi.font_header(), 13, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	_home_view.add_child(k)

	var v := Label.new()
	v.offset_left = 216.0; v.offset_right = 460.0
	v.offset_top = y; v.offset_bottom = y + 32.0
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.text = val_text
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	v.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	SfxtUi.style_label(v, SfxtUi.font_display(), 22, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
	v.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			on_click.call()
	)
	_home_view.add_child(v)
	return v


# =========================================================================
# VIEW 1: LAN PLAY
# =========================================================================

func _build_lan_view() -> void:
	_lan_view = Control.new()
	_lan_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lan_view.visible = false
	add_child(_lan_view)

	var vbox := VBoxContainer.new()
	vbox.offset_left = 68.0; vbox.offset_right = 468.0
	vbox.offset_top = 186.0; vbox.offset_bottom = 350.0
	vbox.add_theme_constant_override("separation", 6)
	_lan_view.add_child(vbox)

	var h_pair := _make_blade_button(1, "HOST LAN ARENA", false)
	_lan_host_blade = h_pair[1]
	(h_pair[0] as Button).pressed.connect(func():
		AudioManager.play_sfx(&"ui_confirm")
		_lan_host_blade.trigger_flash()
		_nm().call("host_lan", 7777, _selected_mode, _selected_delay)
		_refresh_status()
	)
	vbox.add_child(h_pair[0])

	var s_pair := _make_blade_button(2, "SCAN LOCAL ROOMS", false)
	(s_pair[0] as Button).pressed.connect(func():
		AudioManager.play_sfx(&"ui_move")
		(s_pair[1] as LobbyBlade).trigger_flash()
		_nm().call("start_lan_discovery")
		_rebuild_lan_rooms(_nm().call("get_lan_hosts"))
	)
	vbox.add_child(s_pair[0])

	var b_pair := _make_blade_button(3, "BACK", true)
	(b_pair[0] as Button).pressed.connect(_go_back)
	vbox.add_child(b_pair[0])

	# Clean open list of discovered LAN hosts below the left rail
	var rh := Label.new()
	rh.offset_left = 84.0; rh.offset_right = 490.0
	rh.offset_top = 366.0; rh.offset_bottom = 388.0
	rh.text = "NEARBY LAN ROOMS"
	SfxtUi.style_label(rh, SfxtUi.font_header(), 12, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	_lan_view.add_child(rh)

	_lan_empty_lbl = Label.new()
	_lan_empty_lbl.offset_left = 84.0; _lan_empty_lbl.offset_right = 510.0
	_lan_empty_lbl.offset_top = 398.0; _lan_empty_lbl.offset_bottom = 468.0
	_lan_empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_empty_lbl.text = "Listening for hosts on your Wi-Fi / LAN...\nClick HOST LAN ARENA on one PC and it appears here."
	SfxtUi.style_label(_lan_empty_lbl, SfxtUi.font_meta(), 13, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	_lan_view.add_child(_lan_empty_lbl)

	_lan_rooms_box = VBoxContainer.new()
	_lan_rooms_box.offset_left = 84.0; _lan_rooms_box.offset_right = 520.0
	_lan_rooms_box.offset_top = 396.0; _lan_rooms_box.offset_bottom = 590.0
	_lan_rooms_box.add_theme_constant_override("separation", 6)
	_lan_view.add_child(_lan_rooms_box)


# =========================================================================
# VIEW 2: ONLINE ROOM CODE
# =========================================================================

func _build_room_view() -> void:
	_room_view = Control.new()
	_room_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_room_view.visible = false
	add_child(_room_view)

	var c_pair := _make_blade_button(1, "CREATE ROOM CODE", false)
	var c_btn: Button = c_pair[0]
	c_btn.offset_left = 68.0; c_btn.offset_right = 468.0
	c_btn.offset_top = 186.0; c_btn.offset_bottom = 234.0
	c_btn.pressed.connect(_on_create_room_pressed)
	_room_view.add_child(c_btn)

	var jl := Label.new()
	jl.offset_left = 84.0; jl.offset_right = 460.0
	jl.offset_top = 262.0; jl.offset_bottom = 284.0
	jl.text = "OR ENTER 4-LETTER CODE TO JOIN"
	SfxtUi.style_label(jl, SfxtUi.font_header(), 12, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	_room_view.add_child(jl)

	_code_input = _make_editorial_input("", "E.G. K7XM")
	_code_input.max_length = 4
	_code_input.add_theme_font_size_override("font_size", 26)
	_code_input.offset_left = 84.0; _code_input.offset_right = 270.0
	_code_input.offset_top = 290.0; _code_input.offset_bottom = 338.0
	_code_input.text_submitted.connect(func(_t): _on_join_room_pressed())
	_room_view.add_child(_code_input)

	var j_pair := _make_blade_button(2, "JOIN ROOM", false)
	var j_btn: Button = j_pair[0]
	j_btn.offset_left = 68.0; j_btn.offset_right = 468.0
	j_btn.offset_top = 350.0; j_btn.offset_bottom = 398.0
	j_btn.pressed.connect(_on_join_room_pressed)
	_room_view.add_child(j_btn)

	var b_pair := _make_blade_button(3, "BACK", true)
	var b_btn: Button = b_pair[0]
	b_btn.offset_left = 68.0; b_btn.offset_right = 468.0
	b_btn.offset_top = 408.0; b_btn.offset_bottom = 456.0
	b_btn.pressed.connect(_go_back)
	_room_view.add_child(b_btn)

	# Quiet, unobtrusive Relay Server strip tucked cleanly below
	var rl := Label.new()
	rl.offset_left = 84.0; rl.offset_right = 468.0
	rl.offset_top = 492.0; rl.offset_bottom = 512.0
	rl.text = "RELAY SERVER  (DEFAULT 127.0.0.1 AUTO-HOSTS LOCALLY)"
	SfxtUi.style_label(rl, SfxtUi.font_meta(), 11, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	_room_view.add_child(rl)

	_relay_host_edit = _make_editorial_input(String(_nm().get("relay_host")), "127.0.0.1")
	_relay_host_edit.offset_left = 84.0; _relay_host_edit.offset_right = 344.0
	_relay_host_edit.offset_top = 518.0; _relay_host_edit.offset_bottom = 556.0
	_room_view.add_child(_relay_host_edit)

	_relay_port_edit = _make_editorial_input(str(int(_nm().get("relay_port"))), "7778")
	_relay_port_edit.offset_left = 356.0; _relay_port_edit.offset_right = 456.0
	_relay_port_edit.offset_top = 518.0; _relay_port_edit.offset_bottom = 556.0
	_room_view.add_child(_relay_port_edit)


# =========================================================================
# VIEW 3: DIRECT IP
# =========================================================================

func _build_direct_view() -> void:
	_direct_view = Control.new()
	_direct_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_direct_view.visible = false
	add_child(_direct_view)

	var h_pair := _make_blade_button(1, "HOST DIRECT SERVER", false)
	var h_btn: Button = h_pair[0]
	h_btn.offset_left = 68.0; h_btn.offset_right = 468.0
	h_btn.offset_top = 186.0; h_btn.offset_bottom = 234.0
	h_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_confirm")
		(h_pair[1] as LobbyBlade).trigger_flash()
		var p := int(_direct_port_edit.text.strip_edges())
		if p <= 0 or p > 65535: p = 7777
		_nm().call("host_direct", p, _selected_mode, _selected_delay)
		_refresh_status()
	)
	_direct_view.add_child(h_btn)

	var ipl := Label.new()
	ipl.offset_left = 84.0; ipl.offset_right = 468.0
	ipl.offset_top = 262.0; ipl.offset_bottom = 284.0
	ipl.text = "HOST IP ADDRESS  &  PORT"
	SfxtUi.style_label(ipl, SfxtUi.font_header(), 12, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	_direct_view.add_child(ipl)

	_direct_ip_edit = _make_editorial_input(String(_nm().get("last_direct_ip")), "192.168.1.50")
	_direct_ip_edit.offset_left = 84.0; _direct_ip_edit.offset_right = 344.0
	_direct_ip_edit.offset_top = 290.0; _direct_ip_edit.offset_bottom = 334.0
	_direct_view.add_child(_direct_ip_edit)

	_direct_port_edit = _make_editorial_input(str(int(_nm().get("last_direct_port"))), "7777")
	_direct_port_edit.offset_left = 356.0; _direct_port_edit.offset_right = 456.0
	_direct_port_edit.offset_top = 290.0; _direct_port_edit.offset_bottom = 334.0
	_direct_view.add_child(_direct_port_edit)

	var j_pair := _make_blade_button(2, "CONNECT TO HOST", false)
	var j_btn: Button = j_pair[0]
	j_btn.offset_left = 68.0; j_btn.offset_right = 468.0
	j_btn.offset_top = 348.0; j_btn.offset_bottom = 396.0
	j_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_confirm")
		(j_pair[1] as LobbyBlade).trigger_flash()
		var p := int(_direct_port_edit.text.strip_edges())
		if p <= 0 or p > 65535: p = 7777
		_nm().call("join_enet", _direct_ip_edit.text.strip_edges(), p, false)
		_refresh_status()
	)
	_direct_view.add_child(j_btn)

	var b_pair := _make_blade_button(3, "BACK", true)
	var b_btn: Button = b_pair[0]
	b_btn.offset_left = 68.0; b_btn.offset_right = 468.0
	b_btn.offset_top = 406.0; b_btn.offset_bottom = 454.0
	b_btn.pressed.connect(_go_back)
	_direct_view.add_child(b_btn)


# =========================================================================
# RIGHT OPEN STAGE (Floating Metallic Status, Giant 4-Letter Code & Start CTA)
# =========================================================================

func _build_open_stage_status() -> void:
	_stage_panel = Control.new()
	_stage_panel.offset_left = 590.0; _stage_panel.offset_right = 1222.0
	_stage_panel.offset_top = 180.0; _stage_panel.offset_bottom = 580.0
	add_child(_stage_panel)

	_stage_kicker = Label.new()
	_stage_kicker.offset_left = 0.0; _stage_kicker.offset_right = 632.0
	_stage_kicker.offset_top = 12.0; _stage_kicker.offset_bottom = 36.0
	_stage_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage_kicker.text = ""
	SfxtUi.style_label(_stage_kicker, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	_stage_panel.add_child(_stage_kicker)

	_stage_headline = Label.new()
	_stage_headline.offset_left = 0.0; _stage_headline.offset_right = 632.0
	_stage_headline.offset_top = 40.0; _stage_headline.offset_bottom = 148.0
	_stage_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage_headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_headline.text = ""
	SfxtUi.style_label(_stage_headline, SfxtUi.font_display(), 78, Color.WHITE, 6, Vector2i(3, 5))
	HudElements.apply_metallic_sheen(_stage_headline, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.62, 0.0, 78.0, 2.0)
	_stage_panel.add_child(_stage_headline)

	_stage_sub = Label.new()
	_stage_sub.offset_left = 40.0; _stage_sub.offset_right = 632.0
	_stage_sub.offset_top = 152.0; _stage_sub.offset_bottom = 204.0
	_stage_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stage_sub.text = ""
	SfxtUi.style_label(_stage_sub, SfxtUi.font_header(), 14, SfxtUi.BONE, 3, Vector2i(1, 2))
	_stage_panel.add_child(_stage_sub)

	_stage_ping = Label.new()
	_stage_ping.offset_left = 40.0; _stage_ping.offset_right = 632.0
	_stage_ping.offset_top = 208.0; _stage_ping.offset_bottom = 234.0
	_stage_ping.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage_ping.text = ""
	SfxtUi.style_label(_stage_ping, SfxtUi.font_meta(), 13, SfxtUi.CHROME_HI, 3, Vector2i(1, 1))
	_stage_panel.add_child(_stage_ping)

	_copy_code_btn = Button.new()
	_copy_code_btn.text = "COPY ROOM CODE"
	_copy_code_btn.visible = false
	_copy_code_btn.offset_left = 442.0; _copy_code_btn.offset_right = 632.0
	_copy_code_btn.offset_top = 246.0; _copy_code_btn.offset_bottom = 282.0
	_copy_code_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UiStyle.style_button(_copy_code_btn, 13)
	_copy_code_btn.pressed.connect(func():
		var rc := String(_nm().get("room_code"))
		if not rc.is_empty():
			DisplayServer.clipboard_set(rc)
			AudioManager.play_sfx(&"ui_confirm")
			_copy_code_btn.text = "COPIED  %s" % rc
	)
	_stage_panel.add_child(_copy_code_btn)

	var e_pair := _make_blade_button(0, "ENTER CHARACTER SELECT", false)
	_enter_cs_btn = e_pair[0]
	_enter_cs_blade = e_pair[1]
	_enter_cs_btn.visible = false
	_enter_cs_btn.offset_left = 232.0; _enter_cs_btn.offset_right = 632.0
	_enter_cs_btn.offset_top = 292.0; _enter_cs_btn.offset_bottom = 342.0
	_enter_cs_btn.pressed.connect(_on_enter_cs_pressed)
	_stage_panel.add_child(_enter_cs_btn)

	var d_pair := _make_blade_button(0, "DISCONNECT", true)
	_disconnect_btn = d_pair[0]
	_disconnect_blade = d_pair[1]
	_disconnect_btn.visible = false
	_disconnect_btn.offset_left = 232.0; _disconnect_btn.offset_right = 632.0
	_disconnect_btn.offset_top = 348.0; _disconnect_btn.offset_bottom = 396.0
	_disconnect_btn.pressed.connect(_on_disconnect_pressed)
	_stage_panel.add_child(_disconnect_btn)


# =========================================================================
# VIEW SWITCHING & ACTIONS
# =========================================================================

func _set_view(v: View) -> void:
	_view = v
	_home_view.visible = (v == View.HOME)
	_lan_view.visible = (v == View.LAN)
	_room_view.visible = (v == View.ROOM_CODE)
	_direct_view.visible = (v == View.DIRECT_IP)

	match v:
		View.HOME:
			_title_lbl.text = "ONLINE / LAN"
			_desc_lbl.text = HOME_DESCS[_home_focus]
			_home_btns[_home_focus].grab_focus.call_deferred()
		View.LAN:
			_title_lbl.text = "LAN PLAY"
			_desc_lbl.text = "HOST ON ONE PC OR CLICK ANY DISCOVERED ROOM ON YOUR LOCAL NETWORK"
			_rebuild_lan_rooms(_nm().call("get_lan_hosts"))
		View.ROOM_CODE:
			_title_lbl.text = "ONLINE ROOM CODE"
			_desc_lbl.text = "CREATE A 4-LETTER ROOM CODE OR ENTER YOUR OPPONENT'S CODE TO JOIN"
		View.DIRECT_IP:
			_title_lbl.text = "DIRECT IP"
			_desc_lbl.text = "HOST ON PORT 7777 OR ENTER HOST'S IP (LAN, ZEROTIER, RADMIN VPN, TAILSCALE)"
	_refresh_status()


func _go_back() -> void:
	AudioManager.play_sfx(&"ui_back")
	if _view != View.HOME:
		_set_view(View.HOME)
	else:
		_return_to_main_menu()


func _return_to_main_menu() -> void:
	GameState.go_to_main_menu()


func _on_home_focused(idx: int) -> void:
	_home_focus = idx
	if _view == View.HOME:
		_desc_lbl.text = HOME_DESCS[idx]
	for i in _home_blades.size():
		_home_blades[i].set_focused(i == idx)
	if _sounds_on:
		AudioManager.play_sfx(&"ui_move")


func _toggle_mode() -> void:
	var nm: Node = _nm()
	if bool(nm.get("online_active")) and not bool(nm.get("is_host")):
		return
	_selected_mode = GameState.TAG_TEAM if _selected_mode == GameState.VERSUS else GameState.VERSUS
	AudioManager.play_sfx(&"ui_move")
	_refresh_settings_labels()
	if bool(nm.get("online_active")) and bool(nm.get("is_host")):
		nm.call("sync_lobby_config", _selected_mode, _selected_delay)


func _cycle_delay(step: int) -> void:
	var nm: Node = _nm()
	if bool(nm.get("online_active")) and not bool(nm.get("is_host")):
		return
	_selected_delay = (_selected_delay + step + 5) % 5
	AudioManager.play_sfx(&"ui_move")
	_refresh_settings_labels()
	if bool(nm.get("online_active")) and bool(nm.get("is_host")):
		nm.call("sync_lobby_config", _selected_mode, _selected_delay)


func _refresh_settings_labels() -> void:
	if _format_val_lbl != null:
		_format_val_lbl.text = "‹  3V3 TAG BATTLE  ›" if _selected_mode == GameState.TAG_TEAM else "‹  1V1 VERSUS  ›"
	if _delay_val_lbl != null:
		_delay_val_lbl.text = "‹  %d FRAME%s  ›" % [_selected_delay, "" if _selected_delay == 1 else "S"]


func _on_create_room_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	var rh := _relay_host_edit.text.strip_edges()
	var rp := int(_relay_port_edit.text.strip_edges())
	if rp <= 0 or rp > 65535: rp = 7778
	_copy_code_btn.text = "COPY ROOM CODE"
	_nm().call("host_relay_room", rh, rp, _selected_mode, _selected_delay)
	_refresh_status()


func _on_join_room_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	var code := _code_input.text.strip_edges().to_upper()
	var rh := _relay_host_edit.text.strip_edges()
	var rp := int(_relay_port_edit.text.strip_edges())
	if rp <= 0 or rp > 65535: rp = 7778
	_nm().call("join_relay_room", code, rh, rp)
	_refresh_status()


func _on_enter_cs_pressed() -> void:
	var nm: Node = _nm()
	if not bool(nm.get("is_host")) or not bool(nm.get("peer_connected")):
		return
	AudioManager.play_sfx(&"ui_confirm")
	_enter_cs_blade.trigger_flash()
	nm.call("sync_lobby_config", _selected_mode, _selected_delay)
	nm.call("send_enter_char_select")
	GameState.start_online_character_select()


func _on_disconnect_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	_nm().call("disconnect_session", true)
	_refresh_status()


# =========================================================================
# NETWORK CALLBACKS & STATUS RENDERING
# =========================================================================

func _on_status_changed(_txt: String) -> void:
	_refresh_status()


func _on_room_code_received(_code: String) -> void:
	AudioManager.play_sfx(&"special_ready", -2.0)
	_refresh_status()


func _on_peer_ready_changed(connected: bool, _host_flag: bool) -> void:
	if connected:
		AudioManager.play_sfx(&"special_ready", -1.0)
	_refresh_status()


func _on_lobby_config_updated(cfg: Dictionary) -> void:
	_selected_mode = int(cfg.get("mode", _selected_mode))
	_selected_delay = clampi(int(cfg.get("delay", _selected_delay)), 0, 4)
	_refresh_settings_labels()


func _on_peer_disconnected_notice(_reason: String) -> void:
	_refresh_status()


func _on_lan_hosts_updated(hosts: Array) -> void:
	_rebuild_lan_rooms(hosts)


func _rebuild_lan_rooms(hosts: Array) -> void:
	for c in _lan_rooms_box.get_children():
		c.queue_free()
	_lan_empty_lbl.visible = hosts.is_empty()
	for idx in hosts.size():
		var h: Dictionary = hosts[idx]
		var mode_txt := "3V3" if int(h.get("mode", 1)) == GameState.TAG_TEAM else "1V1"
		var ip_val := String(h.get("ip", ""))
		var port_val := int(h.get("port", 7777))
		var row := Button.new()
		row.text = "JOIN   %s   •   %s   •   %s" % [String(h.get("name", "HOST")), mode_txt, ip_val]
		row.custom_minimum_size = Vector2(420, 38)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UiStyle.style_button(row, 13)
		row.pressed.connect(func():
			AudioManager.play_sfx(&"ui_confirm")
			_nm().call("join_enet", ip_val, port_val, true)
			_refresh_status()
		)
		_lan_rooms_box.add_child(row)


func _refresh_status() -> void:
	var nm: Node = _nm()
	var is_on: bool = bool(nm.get("online_active"))
	var host_flag: bool = bool(nm.get("is_host"))
	var conn_flag: bool = bool(nm.get("peer_connected"))
	var rc: String = String(nm.get("room_code"))
	var st_txt: String = String(nm.get("status_text"))

	_disconnect_btn.visible = is_on
	_copy_code_btn.visible = is_on and not rc.is_empty()
	_enter_cs_btn.visible = is_on and conn_flag and host_flag

	if not is_on:
		_stage_kicker.text = "READY" if st_txt == "OFFLINE" else "NOTICE"
		_stage_headline.text = ""
		_stage_sub.text = "" if st_txt == "OFFLINE" else st_txt
		_stage_sub.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if st_txt.find("ERROR") != -1 or st_txt.find("UNREACHABLE") != -1 or st_txt.find("FAILED") != -1 else SfxtUi.BONE)
		return

	_stage_sub.add_theme_color_override("font_color", SfxtUi.BONE)
	if not rc.is_empty():
		var spaced := ""
		for i in rc.length():
			if i > 0: spaced += " "
			spaced += rc[i]
		_stage_kicker.text = "ONLINE ROOM CODE  •  %s" % ("CHALLENGER JOINED" if conn_flag else "SHARE WITH OPPONENT")
		_stage_headline.text = spaced
		_stage_sub.text = "HOST READY — ENTER CHARACTER SELECT!" if (conn_flag and host_flag) else ("CONNECTED — WAITING FOR HOST TO START..." if conn_flag else st_txt)
	elif conn_flag:
		_stage_kicker.text = "HOST  •  PLAYER 1" if host_flag else "CHALLENGER  •  PLAYER 2"
		_stage_headline.text = "CONNECTED"
		_stage_sub.text = "BOTH PLAYERS READY — CLICK ENTER CHARACTER SELECT!" if host_flag else "WAITING FOR HOST TO ENTER CHARACTER SELECT..."
	else:
		_stage_kicker.text = "HOST  •  PLAYER 1" if host_flag else "CHALLENGER  •  PLAYER 2"
		_stage_headline.text = "HOSTING" if host_flag else "CONNECTING"
		_stage_sub.text = st_txt


# =========================================================================
# HANDCRAFTED EDITORIAL WIDGETS (Exact MainMenu / PauseMenu Language)
# =========================================================================

func _make_editorial_input(initial: String, placeholder: String) -> LineEdit:
	var le := LineEdit.new()
	le.text = initial
	le.placeholder_text = placeholder
	le.add_theme_font_override("font", SfxtUi.font_header())
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_color_override("font_color", SfxtUi.BONE)
	le.add_theme_color_override("font_placeholder_color", Color(0.56, 0.54, 0.52, 0.65))
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.03, 0.032, 0.042, 0.72)
	sb_n.border_width_bottom = 2
	sb_n.border_color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.45)
	sb_n.content_margin_left = 10; sb_n.content_margin_right = 10
	var sb_f := sb_n.duplicate() as StyleBoxFlat
	sb_f.border_color = SfxtUi.GOLD_HI
	sb_f.bg_color = Color(0.055, 0.052, 0.064, 0.90)
	le.add_theme_stylebox_override("normal", sb_n)
	le.add_theme_stylebox_override("focus", sb_f)
	return le


func _make_blade_button(num: int, title: String, danger: bool) -> Array:
	var btn := Button.new()
	btn.text = ""
	btn.flat = true
	btn.custom_minimum_size = Vector2(390.0, 46.0)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(st, empty_sb)

	var blade := LobbyBlade.new(num, title, danger)
	blade.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(blade)
	btn.focus_entered.connect(func(): blade.set_focused(true))
	btn.focus_exited.connect(func(): blade.set_focused(false))
	btn.mouse_entered.connect(func():
		blade.set_focused(true)
		if _sounds_on:
			AudioManager.play_sfx(&"ui_move")
	)
	btn.mouse_exited.connect(func():
		if not btn.has_focus():
			blade.set_focused(false)
	)
	return [btn, blade]


class LobbyBlade extends Control:
	var item_num := 0
	var title_text := ""
	var is_danger := false
	var focused := false
	var _flash := 0.0
	var _anim_t := 0.0
	var _idx_lbl: Label
	var _lbl: Label
	var _tw: Tween

	func _init(num: int, title: String, danger: bool = false) -> void:
		item_num = num
		title_text = title
		is_danger = danger
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var text_left := 42.0 if item_num > 0 else 18.0
		if item_num > 0:
			_idx_lbl = Label.new()
			_idx_lbl.offset_left = 14.0; _idx_lbl.offset_right = 38.0
			_idx_lbl.offset_top = 0.0; _idx_lbl.offset_bottom = 46.0
			_idx_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_idx_lbl.text = "%02d" % item_num
			SfxtUi.style_label(_idx_lbl, SfxtUi.font_header(), 11, Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.54), 2, Vector2i(1, 1))
			add_child(_idx_lbl)

		_lbl = Label.new()
		_lbl.offset_left = text_left; _lbl.offset_right = 396.0
		_lbl.offset_top = 0.0; _lbl.offset_bottom = 46.0
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.text = title_text
		SfxtUi.style_label(_lbl, SfxtUi.font_display(), 26, Color(0.92, 0.91, 0.88, 0.84), 5, Vector2i(3, 4))
		add_child(_lbl)

	func set_focused(is_on: bool) -> void:
		focused = is_on
		if is_on:
			_anim_t = 0.0
		if _tw != null:
			_tw.kill()
		var base_x := 42.0 if item_num > 0 else 18.0
		_tw = create_tween().set_parallel(true)
		if _idx_lbl != null:
			_tw.tween_property(_idx_lbl, "offset_left", 18.0 if is_on else 14.0, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_tw.tween_property(_lbl, "offset_left", base_x + (10.0 if is_on else 0.0), 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if is_on:
			if _idx_lbl != null:
				_idx_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if is_danger else SfxtUi.GOLD_HI)
			_lbl.add_theme_color_override("font_color", Color.WHITE)
			_lbl.add_theme_font_size_override("font_size", 30)
			if is_danger:
				HudElements.apply_metallic_sheen(_lbl, Color(1.0, 0.94, 0.90), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON, 1.8, 0.55, 0.0, 32.0, 4.0)
			else:
				HudElements.apply_metallic_sheen(_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD, 1.6, 0.52, 0.0, 32.0, 4.0)
		else:
			if _idx_lbl != null:
				_idx_lbl.add_theme_color_override("font_color", Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.54))
			_lbl.material = null
			_lbl.add_theme_color_override("font_color", Color(0.92, 0.91, 0.88, 0.82))
			_lbl.add_theme_font_size_override("font_size", 26)
		queue_redraw()

	func trigger_flash() -> void:
		_flash = 1.0

	func _process(delta: float) -> void:
		if focused or _flash > 0.0:
			_anim_t += delta
			if _flash > 0.0:
				_flash = maxf(0.0, _flash - delta * 5.0)
			queue_redraw()

	func _draw() -> void:
		if not focused:
			return
		var w := size.x
		var h := size.y
		var accent := SfxtUi.CRIMSON if is_danger else SfxtUi.GOLD
		var hi := SfxtUi.CRIMSON_HI if is_danger else SfxtUi.GOLD_HI
		var p := ease(clampf(_anim_t * 7.5, 0.0, 1.0), 0.25)
		var reach := w * (0.30 + 0.70 * p)
		var c_l := Color(0.035, 0.036, 0.048, 0.84).lerp(accent, 0.14 + _flash * 0.35)
		var c_r := Color(0.035, 0.036, 0.048, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(0, 2), Vector2(reach, 2), Vector2(reach - 18, h - 2), Vector2(0, h - 2)]),
			PackedColorArray([c_l, c_r, c_r, c_l])
		)
		draw_rect(Rect2(0, 2, 4, h - 4), accent.lerp(hi, 0.45 + _flash * 0.5))
		draw_polygon(
			PackedVector2Array([Vector2(0, 2), Vector2(reach * 0.82, 2), Vector2(reach * 0.82, 3.2), Vector2(0, 3.2)]),
			PackedColorArray([Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.55), Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.55)])
		)
		draw_polygon(
			PackedVector2Array([Vector2(0, h - 3.2), Vector2(reach * 0.72, h - 3.2), Vector2(reach * 0.72, h - 2.0), Vector2(0, h - 2.0)]),
			PackedColorArray([Color(accent.r, accent.g, accent.b, 0.75), Color(accent.r, accent.g, accent.b, 0), Color(accent.r, accent.g, accent.b, 0), Color(accent.r, accent.g, accent.b, 0.75)])
		)


class LobbyScrim extends Control:
	var _time := 0.0
	var _motes: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 20261206
		for _i in 28:
			_motes.append({
				"pos": Vector2(_rng.randf_range(0.0, 1280.0), _rng.randf_range(0.0, 720.0)),
				"spd": _rng.randf_range(14.0, 36.0),
				"sz": _rng.randf_range(1.6, 2.8),
				"ph": _rng.randf_range(0.0, TAU),
			})

	func _process(delta: float) -> void:
		_time += delta
		for m in _motes:
			var p: Vector2 = m["pos"]
			p.y -= float(m["spd"]) * delta
			p.x += sin(_time * 1.1 + float(m["ph"])) * 10.0 * delta
			if p.y < -12.0:
				p.y = 732.0
			m["pos"] = p
		queue_redraw()

	func _draw() -> void:
		var w := maxf(size.x, 1280.0)
		var h := maxf(size.y, 720.0)
		# Feather-soft left obsidian veil matching MainMenu OpenScrim (keeps right arena bright & atmospheric!)
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w * 0.56, 0), Vector2(w * 0.48, h), Vector2(0, h)]),
			PackedColorArray([
				Color(0.018, 0.020, 0.028, 0.90), Color(0.018, 0.020, 0.028, 0.36),
				Color(0.014, 0.016, 0.022, 0.42), Color(0.014, 0.016, 0.022, 0.94),
			])
		)
		draw_polygon(
			PackedVector2Array([Vector2(w * 0.56, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * 0.48, h)]),
			PackedColorArray([
				Color(0.018, 0.020, 0.028, 0.36), Color(0.018, 0.020, 0.028, 0.52),
				Color(0.014, 0.016, 0.022, 0.64), Color(0.014, 0.016, 0.022, 0.42),
			])
		)
		# Subtle bottom dark gradient for footer readability
		draw_polygon(
			PackedVector2Array([Vector2(0, h - 120), Vector2(w, h - 120), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([Color(0.01, 0.01, 0.015, 0.0), Color(0.01, 0.01, 0.015, 0.0), Color(0.01, 0.01, 0.015, 0.84), Color(0.01, 0.01, 0.015, 0.84)])
		)
		# Floating subtle golden embers
		for m in _motes:
			var a := 0.22 + 0.16 * sin(_time * 2.4 + float(m["ph"]))
			draw_circle(m["pos"] as Vector2, float(m["sz"]), Color(1.0, 0.84, 0.42, a))

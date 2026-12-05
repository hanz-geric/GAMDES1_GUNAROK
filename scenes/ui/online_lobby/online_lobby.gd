extends Control
## AAA Gunarok Online & LAN Rollback Multiplayer Lobby
## Strict Gunarok Palette: Obsidian, Brushed Silver-Steel, Molten Gold, Blood Crimson.
## Supports:
##   1. LAN Play (Host LAN + Auto-Discovered LAN Rooms via UDP Broadcast)
##   2. Direct IP (Host / Join via IP:Port for LAN, Port Forward, ZeroTier, Tailscale)
##   3. Online Room Code (4-letter codes via Gunarok Relay Server, zero port-forwarding)

enum Tab { LAN, DIRECT_IP, ROOM_CODE }

var _active_tab: Tab = Tab.LAN
var _selected_mode: int = GameState.VERSUS
var _selected_delay: int = 2
var _time := 0.0

var _tab_btns: Array[Button] = []
var _tab_panels: Array[Control] = []

# LAN tab
var _lan_list_box: VBoxContainer
var _lan_empty_lbl: Label
var _lan_host_btn: Button

# Direct IP tab
var _direct_host_port_edit: LineEdit
var _direct_ip_edit: LineEdit
var _direct_port_edit: LineEdit
var _direct_host_btn: Button
var _direct_join_btn: Button

# Room Code tab
var _relay_host_edit: LineEdit
var _relay_port_edit: LineEdit
var _room_code_display: Label
var _copy_code_btn: Button
var _room_code_input: LineEdit
var _relay_create_btn: Button
var _relay_join_btn: Button

# Right column — Match Config & Status
var _mode_btns: Array[Button] = []
var _delay_btns: Array[Button] = []
var _status_lbl: Label
var _role_lbl: Label
var _ping_lbl: Label
var _enter_cs_btn: Button
var _disconnect_btn: Button
var _local_ip_lbl: Label

@onready var background_tex: TextureRect = $Background


func _nm() -> Node:
	return GameState.get_net()


func _ready() -> void:
	var nm: Node = _nm()
	var mm: int = int(nm.get("match_mode"))
	_selected_mode = mm if mm in [GameState.VERSUS, GameState.TAG_TEAM] else GameState.VERSUS
	_selected_delay = clampi(int(nm.get("input_delay")), 0, 4)

	background_tex.modulate = Color(0.32, 0.31, 0.35, 1.0)
	background_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_scrim()
	_build_header()
	_build_tabs()
	_build_left_workspace()
	_build_right_panel()
	_build_footer()

	nm.connect(&"status_changed", _on_status_changed)
	nm.connect(&"room_code_received", _on_room_code_received)
	nm.connect(&"peer_ready_changed", _on_peer_ready_changed)
	nm.connect(&"lan_hosts_updated", _on_lan_hosts_updated)
	nm.connect(&"lobby_config_updated", _on_lobby_config_updated)
	nm.connect(&"peer_disconnected_notice", _on_peer_disconnected_notice)

	nm.call("start_lan_discovery")
	_switch_tab(Tab.LAN)
	_refresh_status_ui()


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
	var nm: Node = _nm()
	if nm != null and bool(nm.get("peer_connected")):
		_ping_lbl.text = "PING: %d MS   •   ROLLBACK: MAX 8F" % int(nm.get("ping_ms"))
	else:
		_ping_lbl.text = "PING: ---   •   ROLLBACK: MAX 8F"


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_pressed() and not event.is_echo()):
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_return_pressed()


# =========================================================================
# UI CONSTRUCTION (Strict Gunarok Obsidian / Silver / Gold / Crimson)
# =========================================================================

func _build_scrim() -> void:
	var scrim := Control.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.draw.connect(func():
		scrim.draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)]),
			PackedColorArray([
				Color(0.035, 0.036, 0.048, 0.88), Color(0.025, 0.026, 0.036, 0.82),
				Color(0.020, 0.020, 0.028, 0.94), Color(0.030, 0.030, 0.040, 0.94),
			])
		)
		# Forged silver-gold top architectural rule
		scrim.draw_line(Vector2(56, 98), Vector2(1224, 98), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.30), 1.0)
		scrim.draw_rect(Rect2(56, 97, 180, 3), SfxtUi.GOLD)
	)
	add_child(scrim)


func _build_header() -> void:
	var ret_btn := _make_action_btn("‹  RETURN", 14, false)
	ret_btn.offset_left = 56.0; ret_btn.offset_right = 196.0
	ret_btn.offset_top = 28.0; ret_btn.offset_bottom = 68.0
	ret_btn.pressed.connect(_on_return_pressed)
	add_child(ret_btn)

	var title := Label.new()
	title.offset_left = 220.0; title.offset_right = 860.0
	title.offset_top = 18.0; title.offset_bottom = 68.0
	title.text = "ONLINE  •  LAN ARENA"
	SfxtUi.style_label(title, SfxtUi.font_display(), 44, SfxtUi.BONE, 5, Vector2i(2, 3))
	HudElements.apply_metallic_sheen(title, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.3, 0.48, 0.0, 44.0, 2.0)
	add_child(title)

	var sub := Label.new()
	sub.offset_left = 222.0; sub.offset_right = 860.0
	sub.offset_top = 66.0; sub.offset_bottom = 88.0
	sub.text = "60 HZ DETERMINISTIC GGPO ROLLBACK NETCODE"
	SfxtUi.style_label(sub, SfxtUi.font_header(), 12, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	add_child(sub)

	_local_ip_lbl = Label.new()
	_local_ip_lbl.offset_left = 860.0; _local_ip_lbl.offset_right = 1224.0
	_local_ip_lbl.offset_top = 34.0; _local_ip_lbl.offset_bottom = 68.0
	_local_ip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_local_ip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_local_ip_lbl.text = "LOCAL LAN IP  •  %s" % String(_nm().call("get_local_lan_ip"))
	SfxtUi.style_label(_local_ip_lbl, SfxtUi.font_header(), 13, SfxtUi.CHROME_HI, 3, Vector2i(1, 1))
	add_child(_local_ip_lbl)


func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.offset_left = 56.0; row.offset_right = 776.0
	row.offset_top = 114.0; row.offset_bottom = 160.0
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	var names := ["01  LAN PLAY", "02  DIRECT IP", "03  ROOM CODE (ONLINE)"]
	for i in names.size():
		var b := _make_action_btn(names[i], 14, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(_switch_tab.bind(i as Tab))
		row.add_child(b)
		_tab_btns.append(b)


func _build_left_workspace() -> void:
	var host_box := Panel.new()
	host_box.offset_left = 56.0; host_box.offset_right = 776.0
	host_box.offset_top = 172.0; host_box.offset_bottom = 656.0
	host_box.add_theme_stylebox_override("panel", _make_plate_sb(Color(0.055, 0.058, 0.072, 0.94), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.32)))
	add_child(host_box)

	# --- TAB 1: LAN PLAY ---
	var lan_p := Control.new()
	lan_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	host_box.add_child(lan_p)
	_tab_panels.append(lan_p)

	var lan_h := _make_section_label("SAME WI-FI / LOCAL NETWORK (ZERO CONFIGURATION)")
	lan_h.offset_left = 24.0; lan_h.offset_top = 20.0; lan_h.offset_right = 696.0; lan_h.offset_bottom = 44.0
	lan_p.add_child(lan_h)

	_lan_host_btn = _make_action_btn("HOST LAN ARENA  (PORT 7777)", 16, true)
	_lan_host_btn.offset_left = 24.0; _lan_host_btn.offset_right = 460.0
	_lan_host_btn.offset_top = 56.0; _lan_host_btn.offset_bottom = 108.0
	_lan_host_btn.pressed.connect(_on_host_lan_pressed)
	lan_p.add_child(_lan_host_btn)

	var ref_btn := _make_action_btn("SCAN LAN", 14, false)
	ref_btn.offset_left = 476.0; ref_btn.offset_right = 696.0
	ref_btn.offset_top = 56.0; ref_btn.offset_bottom = 108.0
	ref_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_move")
		_nm().call("start_lan_discovery")
		_rebuild_lan_list(_nm().call("get_lan_hosts"))
	)
	lan_p.add_child(ref_btn)

	var list_hdr := _make_section_label("DISCOVERED LAN ROOMS")
	list_hdr.offset_left = 24.0; list_hdr.offset_top = 132.0; list_hdr.offset_right = 696.0; list_hdr.offset_bottom = 156.0
	lan_p.add_child(list_hdr)

	var list_bg := Panel.new()
	list_bg.offset_left = 24.0; list_bg.offset_right = 696.0
	list_bg.offset_top = 162.0; list_bg.offset_bottom = 456.0
	list_bg.add_theme_stylebox_override("panel", _make_plate_sb(Color(0.032, 0.034, 0.044, 0.96), Color(1.0, 1.0, 1.0, 0.14)))
	lan_p.add_child(list_bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 10.0; scroll.offset_top = 10.0; scroll.offset_right = -10.0; scroll.offset_bottom = -10.0
	list_bg.add_child(scroll)

	_lan_list_box = VBoxContainer.new()
	_lan_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_lan_list_box)

	_lan_empty_lbl = Label.new()
	_lan_empty_lbl.offset_left = 20.0; _lan_empty_lbl.offset_right = 652.0
	_lan_empty_lbl.offset_top = 110.0; _lan_empty_lbl.offset_bottom = 180.0
	_lan_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lan_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lan_empty_lbl.text = "LISTENING FOR LAN HOSTS ON PORT 47292...\nCLICK 'HOST LAN ARENA' ON ONE PC AND IT APPEARS HERE AUTOMATICALLY."
	SfxtUi.style_label(_lan_empty_lbl, SfxtUi.font_meta(), 13, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	list_bg.add_child(_lan_empty_lbl)

	# --- TAB 2: DIRECT IP ---
	var dip_p := Control.new()
	dip_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	dip_p.visible = false
	host_box.add_child(dip_p)
	_tab_panels.append(dip_p)

	var dip_h := _make_section_label("DIRECT IP  •  LAN, PORT-FORWARD, ZEROTIER, RADMIN VPN, TAILSCALE")
	dip_h.offset_left = 24.0; dip_h.offset_top = 20.0; dip_h.offset_right = 696.0; dip_h.offset_bottom = 44.0
	dip_p.add_child(dip_h)

	var host_lbl := _make_field_label("HOST PORT")
	host_lbl.offset_left = 24.0; host_lbl.offset_top = 66.0; host_lbl.offset_right = 200.0; host_lbl.offset_bottom = 88.0
	dip_p.add_child(host_lbl)

	_direct_host_port_edit = _make_line_edit(str(int(_nm().get("last_direct_port"))), "7777")
	_direct_host_port_edit.offset_left = 24.0; _direct_host_port_edit.offset_right = 200.0
	_direct_host_port_edit.offset_top = 92.0; _direct_host_port_edit.offset_bottom = 140.0
	dip_p.add_child(_direct_host_port_edit)

	_direct_host_btn = _make_action_btn("HOST DIRECT SERVER", 16, true)
	_direct_host_btn.offset_left = 216.0; _direct_host_btn.offset_right = 696.0
	_direct_host_btn.offset_top = 92.0; _direct_host_btn.offset_bottom = 140.0
	_direct_host_btn.pressed.connect(_on_host_direct_pressed)
	dip_p.add_child(_direct_host_btn)

	var div_line := ColorRect.new()
	div_line.offset_left = 24.0; div_line.offset_right = 696.0
	div_line.offset_top = 178.0; div_line.offset_bottom = 179.0
	div_line.color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.25)
	dip_p.add_child(div_line)

	var j_ip_lbl := _make_field_label("HOST IP ADDRESS")
	j_ip_lbl.offset_left = 24.0; j_ip_lbl.offset_top = 204.0; j_ip_lbl.offset_right = 460.0; j_ip_lbl.offset_bottom = 226.0
	dip_p.add_child(j_ip_lbl)

	var j_port_lbl := _make_field_label("PORT")
	j_port_lbl.offset_left = 476.0; j_port_lbl.offset_top = 204.0; j_port_lbl.offset_right = 696.0; j_port_lbl.offset_bottom = 226.0
	dip_p.add_child(j_port_lbl)

	_direct_ip_edit = _make_line_edit(String(_nm().get("last_direct_ip")), "192.168.1.50")
	_direct_ip_edit.offset_left = 24.0; _direct_ip_edit.offset_right = 460.0
	_direct_ip_edit.offset_top = 232.0; _direct_ip_edit.offset_bottom = 282.0
	dip_p.add_child(_direct_ip_edit)

	_direct_port_edit = _make_line_edit(str(int(_nm().get("last_direct_port"))), "7777")
	_direct_port_edit.offset_left = 476.0; _direct_port_edit.offset_right = 696.0
	_direct_port_edit.offset_top = 232.0; _direct_port_edit.offset_bottom = 282.0
	dip_p.add_child(_direct_port_edit)

	_direct_join_btn = _make_action_btn("CONNECT TO HOST", 16, true)
	_direct_join_btn.offset_left = 24.0; _direct_join_btn.offset_right = 696.0
	_direct_join_btn.offset_top = 302.0; _direct_join_btn.offset_bottom = 356.0
	_direct_join_btn.pressed.connect(_on_join_direct_pressed)
	dip_p.add_child(_direct_join_btn)

	var tip_lbl := Label.new()
	tip_lbl.offset_left = 24.0; tip_lbl.offset_right = 696.0
	tip_lbl.offset_top = 382.0; tip_lbl.offset_bottom = 456.0
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.text = "TIP: For internet Direct IP without router port-forwarding, connect both PCs via ZeroTier, Radmin VPN, or Tailscale and enter the Host's virtual IP above."
	SfxtUi.style_label(tip_lbl, SfxtUi.font_meta(), 13, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	dip_p.add_child(tip_lbl)

	# --- TAB 3: ROOM CODE (ONLINE RELAY) ---
	var rel_p := Control.new()
	rel_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	rel_p.visible = false
	host_box.add_child(rel_p)
	_tab_panels.append(rel_p)

	var rel_h := _make_section_label("ONLINE ROOM CODE  •  NO PORT FORWARDING REQUIRED")
	rel_h.offset_left = 24.0; rel_h.offset_top = 20.0; rel_h.offset_right = 696.0; rel_h.offset_bottom = 44.0
	rel_p.add_child(rel_h)

	var rh_lbl := _make_field_label("RELAY SERVER HOST")
	rh_lbl.offset_left = 24.0; rh_lbl.offset_top = 56.0; rh_lbl.offset_right = 490.0; rh_lbl.offset_bottom = 78.0
	rel_p.add_child(rh_lbl)

	var rp_lbl := _make_field_label("UDP PORT")
	rp_lbl.offset_left = 506.0; rp_lbl.offset_top = 56.0; rp_lbl.offset_right = 696.0; rp_lbl.offset_bottom = 78.0
	rel_p.add_child(rp_lbl)

	_relay_host_edit = _make_line_edit(String(_nm().get("relay_host")), "127.0.0.1")
	_relay_host_edit.offset_left = 24.0; _relay_host_edit.offset_right = 490.0
	_relay_host_edit.offset_top = 82.0; _relay_host_edit.offset_bottom = 128.0
	rel_p.add_child(_relay_host_edit)

	_relay_port_edit = _make_line_edit(str(int(_nm().get("relay_port"))), "7778")
	_relay_port_edit.offset_left = 506.0; _relay_port_edit.offset_right = 696.0
	_relay_port_edit.offset_top = 82.0; _relay_port_edit.offset_bottom = 128.0
	rel_p.add_child(_relay_port_edit)

	# Host Room Card
	var host_card := Panel.new()
	host_card.offset_left = 24.0; host_card.offset_right = 696.0
	host_card.offset_top = 148.0; host_card.offset_bottom = 292.0
	host_card.add_theme_stylebox_override("panel", _make_plate_sb(Color(0.036, 0.038, 0.048, 0.96), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.40)))
	rel_p.add_child(host_card)

	_relay_create_btn = _make_action_btn("CREATE ONLINE ROOM", 15, true)
	_relay_create_btn.offset_left = 18.0; _relay_create_btn.offset_right = 278.0
	_relay_create_btn.offset_top = 22.0; _relay_create_btn.offset_bottom = 76.0
	_relay_create_btn.pressed.connect(_on_create_relay_room_pressed)
	host_card.add_child(_relay_create_btn)

	_copy_code_btn = _make_action_btn("COPY CODE", 13, false)
	_copy_code_btn.offset_left = 18.0; _copy_code_btn.offset_right = 278.0
	_copy_code_btn.offset_top = 86.0; _copy_code_btn.offset_bottom = 124.0
	_copy_code_btn.disabled = true
	_copy_code_btn.pressed.connect(func():
		var rc: String = String(_nm().get("room_code"))
		if not rc.is_empty():
			DisplayServer.clipboard_set(rc)
			AudioManager.play_sfx(&"ui_confirm")
			_copy_code_btn.text = "COPIED: %s" % rc
	)
	host_card.add_child(_copy_code_btn)

	var code_kicker := _make_field_label("YOUR 4-LETTER ROOM CODE")
	code_kicker.offset_left = 304.0; code_kicker.offset_right = 654.0
	code_kicker.offset_top = 16.0; code_kicker.offset_bottom = 38.0
	code_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host_card.add_child(code_kicker)

	_room_code_display = Label.new()
	_room_code_display.offset_left = 304.0; _room_code_display.offset_right = 654.0
	_room_code_display.offset_top = 40.0; _room_code_display.offset_bottom = 128.0
	_room_code_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_code_display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_room_code_display.text = "- - - -"
	SfxtUi.style_label(_room_code_display, SfxtUi.font_display(), 62, SfxtUi.GOLD_HI, 5, Vector2i(2, 3))
	host_card.add_child(_room_code_display)

	# Join Room Card
	var join_lbl := _make_field_label("JOIN BY 4-LETTER ROOM CODE")
	join_lbl.offset_left = 24.0; join_lbl.offset_top = 312.0; join_lbl.offset_right = 696.0; join_lbl.offset_bottom = 334.0
	rel_p.add_child(join_lbl)

	_room_code_input = _make_line_edit("", "E.G. K7XM")
	_room_code_input.max_length = 4
	_room_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_code_input.add_theme_font_size_override("font_size", 24)
	_room_code_input.offset_left = 24.0; _room_code_input.offset_right = 280.0
	_room_code_input.offset_top = 342.0; _room_code_input.offset_bottom = 402.0
	rel_p.add_child(_room_code_input)

	_relay_join_btn = _make_action_btn("JOIN ROOM CODE", 16, true)
	_relay_join_btn.offset_left = 296.0; _relay_join_btn.offset_right = 696.0
	_relay_join_btn.offset_top = 342.0; _relay_join_btn.offset_bottom = 402.0
	_relay_join_btn.pressed.connect(_on_join_relay_room_pressed)
	rel_p.add_child(_relay_join_btn)

	var rel_tip := Label.new()
	rel_tip.offset_left = 24.0; rel_tip.offset_right = 696.0
	rel_tip.offset_top = 418.0; rel_tip.offset_bottom = 466.0
	rel_tip.text = "Run 'godot --headless --script res://server/gunarok_relay.gd' locally or deploy server/ to Fly.io."
	SfxtUi.style_label(rel_tip, SfxtUi.font_meta(), 12, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	rel_p.add_child(rel_tip)


func _build_right_panel() -> void:
	var rp := Panel.new()
	rp.offset_left = 800.0; rp.offset_right = 1224.0
	rp.offset_top = 114.0; rp.offset_bottom = 656.0
	rp.add_theme_stylebox_override("panel", _make_plate_sb(Color(0.055, 0.058, 0.072, 0.94), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.42)))
	add_child(rp)

	var h1 := _make_section_label("MATCH FORMAT")
	h1.offset_left = 22.0; h1.offset_top = 20.0; h1.offset_right = 402.0; h1.offset_bottom = 44.0
	rp.add_child(h1)

	var m_row := HBoxContainer.new()
	m_row.offset_left = 22.0; m_row.offset_right = 402.0
	m_row.offset_top = 48.0; m_row.offset_bottom = 94.0
	m_row.add_theme_constant_override("separation", 8)
	rp.add_child(m_row)

	var mode_specs := [
		{"label": "1V1 VERSUS", "val": GameState.VERSUS},
		{"label": "3V3 TAG TEAM", "val": GameState.TAG_TEAM},
	]
	for ms in mode_specs:
		var mb := _make_action_btn(String(ms["label"]), 14, false)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed.connect(_on_mode_selected.bind(int(ms["val"])))
		m_row.add_child(mb)
		_mode_btns.append(mb)

	var h2 := _make_section_label("ROLLBACK INPUT DELAY (LOWER = SNAPPIER)")
	h2.offset_left = 22.0; h2.offset_top = 114.0; h2.offset_right = 402.0; h2.offset_bottom = 138.0
	rp.add_child(h2)

	var d_row := HBoxContainer.new()
	d_row.offset_left = 22.0; d_row.offset_right = 402.0
	d_row.offset_top = 142.0; d_row.offset_bottom = 184.0
	d_row.add_theme_constant_override("separation", 6)
	rp.add_child(d_row)

	for d_val in range(5):
		var db := _make_action_btn("%dF" % d_val, 14, false)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.pressed.connect(_on_delay_selected.bind(d_val))
		d_row.add_child(db)
		_delay_btns.append(db)

	var h3 := _make_section_label("SESSION STATUS")
	h3.offset_left = 22.0; h3.offset_top = 208.0; h3.offset_right = 402.0; h3.offset_bottom = 232.0
	rp.add_child(h3)

	var st_box := Panel.new()
	st_box.offset_left = 22.0; st_box.offset_right = 402.0
	st_box.offset_top = 238.0; st_box.offset_bottom = 392.0
	st_box.add_theme_stylebox_override("panel", _make_plate_sb(Color(0.032, 0.034, 0.044, 0.96), Color(1.0, 1.0, 1.0, 0.14)))
	rp.add_child(st_box)

	_role_lbl = Label.new()
	_role_lbl.offset_left = 14.0; _role_lbl.offset_right = 366.0
	_role_lbl.offset_top = 12.0; _role_lbl.offset_bottom = 36.0
	_role_lbl.text = "ROLE: NOT CONNECTED"
	SfxtUi.style_label(_role_lbl, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	st_box.add_child(_role_lbl)

	_status_lbl = Label.new()
	_status_lbl.offset_left = 14.0; _status_lbl.offset_right = 366.0
	_status_lbl.offset_top = 42.0; _status_lbl.offset_bottom = 108.0
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.text = "HOST OR JOIN A SESSION TO BEGIN."
	SfxtUi.style_label(_status_lbl, SfxtUi.font_header(), 13, SfxtUi.BONE, 2, Vector2i(1, 1))
	st_box.add_child(_status_lbl)

	_ping_lbl = Label.new()
	_ping_lbl.offset_left = 14.0; _ping_lbl.offset_right = 366.0
	_ping_lbl.offset_top = 118.0; _ping_lbl.offset_bottom = 144.0
	_ping_lbl.text = "PING: ---   •   ROLLBACK: MAX 8F"
	SfxtUi.style_label(_ping_lbl, SfxtUi.font_meta(), 12, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	st_box.add_child(_ping_lbl)

	_enter_cs_btn = _make_action_btn("ENTER CHARACTER SELECT", 17, true)
	_enter_cs_btn.offset_left = 22.0; _enter_cs_btn.offset_right = 402.0
	_enter_cs_btn.offset_top = 414.0; _enter_cs_btn.offset_bottom = 474.0
	_enter_cs_btn.disabled = true
	_enter_cs_btn.pressed.connect(_on_enter_cs_pressed)
	rp.add_child(_enter_cs_btn)

	_disconnect_btn = _make_action_btn("DISCONNECT SESSION", 13, false)
	_disconnect_btn.offset_left = 22.0; _disconnect_btn.offset_right = 402.0
	_disconnect_btn.offset_top = 486.0; _disconnect_btn.offset_bottom = 526.0
	_disconnect_btn.disabled = true
	_disconnect_btn.pressed.connect(_on_disconnect_pressed)
	rp.add_child(_disconnect_btn)

	_refresh_config_buttons()


func _build_footer() -> void:
	var f := Label.new()
	f.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	f.offset_left = 56.0; f.offset_right = -56.0
	f.offset_top = -38.0; f.offset_bottom = -12.0
	f.text = "BOTH PLAYERS USE THEIR OWN P1 CONTROLS (WASD + U I O P / GAMEPAD 1) IN ONLINE & LAN MATCHES   •   [ESC] MAIN MENU"
	SfxtUi.style_label(f, SfxtUi.font_meta(), 12, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	add_child(f)


# =========================================================================
# ACTIONS & NETWORK CALLBACKS
# =========================================================================

func _switch_tab(tab: Tab) -> void:
	_active_tab = tab
	for i in _tab_panels.size():
		_tab_panels[i].visible = (i == int(tab))
		_style_toggle_btn(_tab_btns[i], i == int(tab))


func _on_mode_selected(m: int) -> void:
	var nm: Node = _nm()
	if bool(nm.get("online_active")) and not bool(nm.get("is_host")):
		return
	_selected_mode = m
	AudioManager.play_sfx(&"ui_move")
	_refresh_config_buttons()
	if bool(nm.get("online_active")) and bool(nm.get("is_host")):
		nm.call("sync_lobby_config", _selected_mode, _selected_delay)


func _on_delay_selected(d: int) -> void:
	var nm: Node = _nm()
	if bool(nm.get("online_active")) and not bool(nm.get("is_host")):
		return
	_selected_delay = clampi(d, 0, 4)
	AudioManager.play_sfx(&"ui_move")
	_refresh_config_buttons()
	if bool(nm.get("online_active")) and bool(nm.get("is_host")):
		nm.call("sync_lobby_config", _selected_mode, _selected_delay)


func _on_host_lan_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	_nm().call("host_lan", 7777, _selected_mode, _selected_delay)
	_refresh_status_ui()


func _on_host_direct_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	var port := int(_direct_host_port_edit.text.strip_edges())
	if port <= 0 or port > 65535:
		port = 7777
	_nm().call("host_direct", port, _selected_mode, _selected_delay)
	_refresh_status_ui()


func _on_join_direct_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	var ip := _direct_ip_edit.text.strip_edges()
	var port := int(_direct_port_edit.text.strip_edges())
	if port <= 0 or port > 65535:
		port = 7777
	_nm().call("join_enet", ip, port, false)
	_refresh_status_ui()


func _on_create_relay_room_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	var rh := _relay_host_edit.text.strip_edges()
	var rp := int(_relay_port_edit.text.strip_edges())
	if rp <= 0 or rp > 65535:
		rp = 7778
	_room_code_display.text = "...."
	_copy_code_btn.disabled = true
	_copy_code_btn.text = "COPY CODE"
	_nm().call("host_relay_room", rh, rp, _selected_mode, _selected_delay)
	_refresh_status_ui()


func _on_join_relay_room_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	var code := _room_code_input.text.strip_edges().to_upper()
	var rh := _relay_host_edit.text.strip_edges()
	var rp := int(_relay_port_edit.text.strip_edges())
	if rp <= 0 or rp > 65535:
		rp = 7778
	_nm().call("join_relay_room", code, rh, rp)
	_refresh_status_ui()


func _on_enter_cs_pressed() -> void:
	var nm: Node = _nm()
	if not bool(nm.get("is_host")) or not bool(nm.get("peer_connected")):
		return
	AudioManager.play_sfx(&"ui_confirm")
	nm.call("sync_lobby_config", _selected_mode, _selected_delay)
	nm.call("send_enter_char_select")
	GameState.start_online_character_select()


func _on_disconnect_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	_nm().call("disconnect_session", true)
	_room_code_display.text = "- - - -"
	_copy_code_btn.disabled = true
	_copy_code_btn.text = "COPY CODE"
	_refresh_status_ui()


func _on_return_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	GameState.go_to_main_menu()


func _on_status_changed(txt: String) -> void:
	_status_lbl.text = txt
	_refresh_status_ui()


func _on_room_code_received(code: String) -> void:
	var spaced := ""
	for i in code.length():
		if i > 0:
			spaced += " "
		spaced += code[i]
	_room_code_display.text = spaced
	_copy_code_btn.disabled = false
	_copy_code_btn.text = "COPY CODE (%s)" % code
	AudioManager.play_sfx(&"special_ready", -2.0)


func _on_peer_ready_changed(connected: bool, _host_flag: bool) -> void:
	if connected:
		AudioManager.play_sfx(&"special_ready", -1.0)
	_refresh_status_ui()


func _on_lobby_config_updated(cfg: Dictionary) -> void:
	_selected_mode = int(cfg.get("mode", _selected_mode))
	_selected_delay = clampi(int(cfg.get("delay", _selected_delay)), 0, 4)
	_refresh_config_buttons()


func _on_peer_disconnected_notice(reason: String) -> void:
	_status_lbl.text = reason.to_upper()
	_refresh_status_ui()


func _on_lan_hosts_updated(hosts: Array) -> void:
	_rebuild_lan_list(hosts)


func _rebuild_lan_list(hosts: Array) -> void:
	for c in _lan_list_box.get_children():
		c.queue_free()
	_lan_empty_lbl.visible = hosts.is_empty()
	for h_var in hosts:
		var h: Dictionary = h_var
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_plate_sb(Color(0.070, 0.074, 0.092, 0.96), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.45)))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row.add_child(hb)

		var mode_txt := "3V3 TAG" if int(h.get("mode", 1)) == GameState.TAG_TEAM else "1V1 VERSUS"
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.text = "  %s   •   %s   •   %s:%d" % [String(h.get("name", "HOST")), mode_txt, String(h.get("ip", "")), int(h.get("port", 7777))]
		SfxtUi.style_label(lbl, SfxtUi.font_header(), 14, SfxtUi.BONE, 2, Vector2i(1, 1))
		hb.add_child(lbl)

		var jb := _make_action_btn("JOIN", 13, true)
		jb.custom_minimum_size = Vector2(96, 36)
		var ip_val := String(h.get("ip", ""))
		var port_val := int(h.get("port", 7777))
		jb.pressed.connect(func():
			AudioManager.play_sfx(&"ui_confirm")
			_nm().call("join_enet", ip_val, port_val, true)
			_refresh_status_ui()
		)
		hb.add_child(jb)
		_lan_list_box.add_child(row)


func _refresh_config_buttons() -> void:
	if _mode_btns.size() >= 2:
		_style_toggle_btn(_mode_btns[0], _selected_mode == GameState.VERSUS)
		_style_toggle_btn(_mode_btns[1], _selected_mode == GameState.TAG_TEAM)
	for i in _delay_btns.size():
		_style_toggle_btn(_delay_btns[i], i == _selected_delay)


func _refresh_status_ui() -> void:
	var nm: Node = _nm()
	var is_on: bool = bool(nm.get("online_active"))
	var host_flag: bool = bool(nm.get("is_host"))
	var conn_flag: bool = bool(nm.get("peer_connected"))
	_status_lbl.text = String(nm.get("status_text"))
	if not is_on:
		_role_lbl.text = "ROLE: OFFLINE"
		_role_lbl.add_theme_color_override("font_color", SfxtUi.BONE_DIM)
		_enter_cs_btn.disabled = true
		_enter_cs_btn.text = "ENTER CHARACTER SELECT"
		_disconnect_btn.disabled = true
	else:
		_disconnect_btn.disabled = false
		if host_flag:
			_role_lbl.text = "ROLE: HOST (PLAYER 1)"
			_role_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
			_enter_cs_btn.disabled = not conn_flag
			_enter_cs_btn.text = "ENTER CHARACTER SELECT" if conn_flag else "WAITING FOR CHALLENGER..."
		else:
			_role_lbl.text = "ROLE: CHALLENGER (PLAYER 2)"
			_role_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			_enter_cs_btn.disabled = true
			_enter_cs_btn.text = "WAITING FOR HOST TO START..." if conn_flag else "CONNECTING..."
	var host_controls: bool = (not is_on) or host_flag
	for b in _mode_btns:
		b.disabled = not host_controls
	for b in _delay_btns:
		b.disabled = not host_controls


# =========================================================================
# STYLING HELPERS
# =========================================================================

func _make_plate_sb(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(1)
	sb.border_color = border
	sb.content_margin_left = 8; sb.content_margin_right = 8
	sb.content_margin_top = 6; sb.content_margin_bottom = 6
	return sb


func _make_section_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	SfxtUi.style_label(l, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	return l


func _make_field_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	SfxtUi.style_label(l, SfxtUi.font_meta(), 12, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	return l


func _make_line_edit(initial: String, placeholder: String) -> LineEdit:
	var le := LineEdit.new()
	le.text = initial
	le.placeholder_text = placeholder
	le.add_theme_font_override("font", SfxtUi.font_header())
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_color_override("font_color", SfxtUi.BONE)
	le.add_theme_color_override("font_placeholder_color", Color(0.55, 0.54, 0.58))
	var n := _make_plate_sb(Color(0.028, 0.030, 0.040, 0.98), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.40))
	var f := _make_plate_sb(Color(0.045, 0.044, 0.056, 0.98), SfxtUi.GOLD_HI)
	le.add_theme_stylebox_override("normal", n)
	le.add_theme_stylebox_override("focus", f)
	return le


func _make_action_btn(txt: String, font_sz: int, primary: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", SfxtUi.font_header())
	b.add_theme_font_size_override("font_size", font_sz)
	var bg := Color(0.14, 0.11, 0.05, 0.96) if primary else Color(0.068, 0.072, 0.088, 0.95)
	var brd := SfxtUi.GOLD if primary else Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.35)
	var n := _make_plate_sb(bg, brd)
	var h := _make_plate_sb(Color(0.22, 0.16, 0.06, 0.98) if primary else Color(0.11, 0.115, 0.14, 0.98), SfxtUi.GOLD_HI)
	var d := _make_plate_sb(Color(0.04, 0.042, 0.052, 0.72), Color(0.30, 0.30, 0.34, 0.30))
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_color_override("font_color", SfxtUi.GOLD_HI if primary else SfxtUi.BONE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.44, 0.48))
	return b


func _style_toggle_btn(b: Button, active: bool) -> void:
	var bg := Color(0.18, 0.13, 0.05, 0.98) if active else Color(0.052, 0.055, 0.068, 0.94)
	var brd := SfxtUi.GOLD_HI if active else Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.28)
	var sb := _make_plate_sb(bg, brd)
	if active:
		sb.border_width_bottom = 3
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("focus", sb)
	b.add_theme_color_override("font_color", SfxtUi.GOLD_HI if active else SfxtUi.BONE_DIM)

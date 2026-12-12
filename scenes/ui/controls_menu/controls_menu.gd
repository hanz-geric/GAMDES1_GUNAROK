class_name ControlsMenu
extends Control
## Clean Console Tekken 8 / SF6 Controls & Input Mapping Screen
## - Safe-zone aligned, spacious two-column console layout (zero nested boxes, zero micro-text)
## - Full controller-first navigation (D-Pad/Arrows, LB/RB or Q/E to switch P1/P2, A/Enter to rebind, B/Esc back)
## - Live Input Tester reacting to both keyboard and gamepad/fightstick inputs

signal closed

const ACTION_ROWS := [
	[&"left", "MOVE LEFT"],
	[&"right", "MOVE RIGHT"],
	[&"jump", "JUMP"],
	[&"crouch", "CROUCH"],
	[&"light", "LIGHT ATTACK"],
	[&"heavy", "HEAVY ATTACK"],
	[&"seize", "SEIZE / GRAB"],
	[&"ultimate", "ULTIMATE ART"],
	[&"tag", "3V3 TAG SWAP"],
	[&"skill_macro", "SKILL MACRO (L + H)"],
	[&"burst_macro", "BURST ESCAPE"],
]

var _player_tab := 1
var _row_idx := 0
var _col_mode := 0 # 0 = Keyboard, 1 = Controller
var _capturing := false
var _capture_cooldown := 0.0

var _p1_tab: TabItem
var _p2_tab: TabItem
var _device_btn: Button
var _reset_btn: Button
var _back_btn: Button
var _pad_diagram: LiveInputMonitor
var _bind_rows: Array[BindRow] = []
var _status_lbl: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_refresh_all()
	GameState.controls_changed.connect(_refresh_all)
	GameState.dual_keyboard_changed.connect(_on_dual_kb_changed)


func _exit_tree() -> void:
	if GameState.controls_changed.is_connected(_refresh_all):
		GameState.controls_changed.disconnect(_refresh_all)
	if GameState.dual_keyboard_changed.is_connected(_on_dual_kb_changed):
		GameState.dual_keyboard_changed.disconnect(_on_dual_kb_changed)


func _on_dual_kb_changed(_active: bool) -> void:
	_refresh_all()


func _process(delta: float) -> void:
	if _capture_cooldown > 0.0:
		_capture_cooldown = maxf(0.0, _capture_cooldown - delta)
	if _pad_diagram != null:
		_pad_diagram.player_idx = _player_tab
		_pad_diagram.queue_redraw()


func _build_ui() -> void:
	var blocker := ColorRect.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.color = Color(0.030, 0.032, 0.044, 1.0)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(blocker)

	var bg := ControlsBackdrop.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# --- TOP BAR: CONTROLS + PLAYER 1 / PLAYER 2 TABS ---
	var title := Label.new()
	title.offset_left = 48.0; title.offset_right = 460.0
	title.offset_top = 22.0; title.offset_bottom = 76.0
	title.text = "CONTROLS"
	SfxtUi.style_label(title, SfxtUi.font_display(), 44, SfxtUi.BONE, 4, Vector2i(2, 3))
	add_child(title)

	_p1_tab = TabItem.new("PLAYER 1", SfxtUi.GOLD)
	_p1_tab.offset_left = 780.0; _p1_tab.offset_right = 1002.0
	_p1_tab.offset_top = 28.0; _p1_tab.offset_bottom = 72.0
	_p1_tab.clicked.connect(func(): _switch_player(1))
	add_child(_p1_tab)

	_p2_tab = TabItem.new("PLAYER 2", SfxtUi.CRIMSON)
	_p2_tab.offset_left = 1012.0; _p2_tab.offset_right = 1232.0
	_p2_tab.offset_top = 28.0; _p2_tab.offset_bottom = 72.0
	_p2_tab.clicked.connect(func(): _switch_player(2))
	add_child(_p2_tab)

	# --- LEFT COLUMN (x=48..396): DEVICE + LIVE INPUT TEST + ACTIONS ---
	var dev_hdr := Label.new()
	dev_hdr.offset_left = 48.0; dev_hdr.offset_right = 396.0
	dev_hdr.offset_top = 102.0; dev_hdr.offset_bottom = 124.0
	dev_hdr.text = "CONTROLLER DEVICE"
	SfxtUi.style_label(dev_hdr, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	add_child(dev_hdr)

	_device_btn = Button.new()
	_device_btn.offset_left = 48.0; _device_btn.offset_right = 396.0
	_device_btn.offset_top = 130.0; _device_btn.offset_bottom = 174.0
	_device_btn.text = "‹  AUTO  ›"
	_device_btn.focus_mode = Control.FOCUS_NONE
	var d_norm := StyleBoxFlat.new()
	d_norm.bg_color = Color(0.062, 0.065, 0.082, 0.94)
	d_norm.set_border_width_all(1)
	d_norm.border_color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.36)
	var d_hov := StyleBoxFlat.new()
	d_hov.bg_color = Color(0.115, 0.105, 0.088, 0.98)
	d_hov.set_border_width_all(1)
	d_hov.border_color = SfxtUi.GOLD_HI
	_device_btn.add_theme_stylebox_override("normal", d_norm)
	_device_btn.add_theme_stylebox_override("hover", d_hov)
	_device_btn.add_theme_stylebox_override("pressed", d_hov)
	_device_btn.add_theme_font_override("font", SfxtUi.font_header())
	_device_btn.add_theme_font_size_override("font_size", 14)
	_device_btn.add_theme_color_override("font_color", SfxtUi.BONE)
	_device_btn.add_theme_color_override("font_hover_color", SfxtUi.GOLD_HI)
	_device_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	_device_btn.pressed.connect(_cycle_device)
	add_child(_device_btn)

	_pad_diagram = LiveInputMonitor.new()
	_pad_diagram.offset_left = 48.0; _pad_diagram.offset_right = 396.0
	_pad_diagram.offset_top = 198.0; _pad_diagram.offset_bottom = 582.0
	add_child(_pad_diagram)

	_reset_btn = Button.new()
	_reset_btn.offset_left = 48.0; _reset_btn.offset_right = 216.0
	_reset_btn.offset_top = 602.0; _reset_btn.offset_bottom = 652.0
	_reset_btn.text = "RESET"
	UiStyle.style_button(_reset_btn, 15)
	_reset_btn.pressed.connect(func():
		GameState.reset_controls_to_defaults()
		AudioManager.play_sfx(&"ui_confirm")
		_status_lbl.text = "RESTORED DEFAULT KEYBOARD & CONTROLLER BINDS"
	)
	add_child(_reset_btn)

	_back_btn = Button.new()
	_back_btn.offset_left = 228.0; _back_btn.offset_right = 396.0
	_back_btn.offset_top = 602.0; _back_btn.offset_bottom = 652.0
	_back_btn.text = "BACK"
	UiStyle.style_button(_back_btn, 15)
	_back_btn.pressed.connect(_close_self)
	add_child(_back_btn)

	# --- RIGHT COLUMN: SPACIOUS 3-COLUMN BINDING TABLE (x=444..1232) ---
	var hdr_data := [
		["ACTION", 460.0, 760.0, HORIZONTAL_ALIGNMENT_LEFT],
		["KEYBOARD", 772.0, 982.0, HORIZONTAL_ALIGNMENT_CENTER],
		["CONTROLLER", 1002.0, 1212.0, HORIZONTAL_ALIGNMENT_CENTER],
	]
	for hd in hdr_data:
		var hl := Label.new()
		hl.offset_left = float(hd[1]); hl.offset_right = float(hd[2])
		hl.offset_top = 100.0; hl.offset_bottom = 126.0
		hl.horizontal_alignment = hd[3] as HorizontalAlignment
		hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hl.text = String(hd[0])
		SfxtUi.style_label(hl, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
		add_child(hl)

	var y := 134.0
	for i in ACTION_ROWS.size():
		var rdata: Array = ACTION_ROWS[i]
		var row := BindRow.new(String(rdata[1]))
		row.offset_left = 444.0; row.offset_right = 1232.0
		row.offset_top = y; row.offset_bottom = y + 46.0
		row.row_clicked.connect(_on_row_clicked.bind(i))
		add_child(row)
		_bind_rows.append(row)
		y += 47.5

	_status_lbl = Label.new()
	_status_lbl.offset_left = 48.0; _status_lbl.offset_right = 1232.0
	_status_lbl.offset_top = 684.0; _status_lbl.offset_bottom = 714.0
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_status_lbl, SfxtUi.font_meta(), 13, Color(0.84, 0.82, 0.78), 2, Vector2i(1, 1))
	add_child(_status_lbl)


func _switch_player(p: int) -> void:
	if _player_tab == p:
		return
	_player_tab = p
	_capturing = false
	AudioManager.play_sfx(&"ui_move")
	_refresh_all()


func _cycle_device() -> void:
	var pads := Input.get_connected_joypads()
	var opts: Array[int] = [-1, -2]
	for d in pads:
		opts.append(d)
	var cur: int = GameState.joy_assignments[_player_tab - 1]
	var idx := opts.find(cur)
	var nxt := opts[(idx + 1) % opts.size()]
	GameState.set_joy_assignment(_player_tab, nxt)
	AudioManager.play_sfx(&"ui_confirm")
	_refresh_all()


func _on_row_clicked(col: int, idx: int) -> void:
	_row_idx = idx
	_col_mode = col
	_start_capture()


func _start_capture() -> void:
	_capturing = true
	_capture_cooldown = 0.12
	AudioManager.play_sfx(&"ui_confirm")
	_refresh_all()


func _refresh_all() -> void:
	_p1_tab.set_active(_player_tab == 1)
	_p2_tab.set_active(_player_tab == 2)
	_device_btn.text = "‹   %s   ›" % GameState.joy_assignment_label(_player_tab)

	var accent := SfxtUi.GOLD if _player_tab == 1 else SfxtUi.CRIMSON
	for i in ACTION_ROWS.size():
		var suf: StringName = ACTION_ROWS[i][0]
		var is_sel := (i == _row_idx)
		var kb_txt := GameState.get_action_key_label(_player_tab, suf)
		var joy_txt := GameState.get_action_joy_label(_player_tab, suf)
		if _capturing and is_sel:
			if _col_mode == 0: kb_txt = "PRESS KEY..."
			else: joy_txt = "PRESS BUTTON..."
		_bind_rows[i].set_state(is_sel, _col_mode, _capturing and is_sel, kb_txt, joy_txt, accent)

	if not _capturing:
		if GameState.is_dual_keyboard_active():
			_status_lbl.text = "DUAL KEYBOARD ACTIVE  •  REBINDS SYNC LIVE TO BOTH KEYBOARDS  •  [ENTER] REBIND  •  [ESC] BACK"
			_status_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
		else:
			_status_lbl.text = "[↑↓] SELECT  •  [←→] KEYBOARD / PAD  •  [Q / E / LB / RB] P1 / P2  •  [ENTER / A] REBIND  •  [ESC / B] BACK"
			_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.78))
	else:
		_status_lbl.text = "PRESS ANY KEY OR CONTROLLER BUTTON TO BIND   (ESC TO CANCEL)"
		_status_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _capturing:
		if _capture_cooldown > 0.0:
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var kev := event as InputEventKey
			var kc := kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode
			if kc == KEY_ESCAPE:
				_capturing = false
				AudioManager.play_sfx(&"ui_back")
				_refresh_all()
				get_viewport().set_input_as_handled()
				return
			var suf: StringName = ACTION_ROWS[_row_idx][0]
			GameState.rebind_keyboard(_player_tab, suf, kc)
			_capturing = false
			AudioManager.play_sfx(&"ui_confirm")
			_refresh_all()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
			var suf: StringName = ACTION_ROWS[_row_idx][0]
			GameState.rebind_joypad(_player_tab, suf, "btn:%d" % (event as InputEventJoypadButton).button_index)
			_capturing = false
			AudioManager.play_sfx(&"ui_confirm")
			_refresh_all()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadMotion:
			var jm := event as InputEventJoypadMotion
			if jm.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and jm.axis_value >= 0.55:
				var suf: StringName = ACTION_ROWS[_row_idx][0]
				GameState.rebind_joypad(_player_tab, suf, "axis:%d+" % jm.axis)
				_capturing = false
				AudioManager.play_sfx(&"ui_confirm")
				_refresh_all()
				get_viewport().set_input_as_handled()
				return
		return

	# Shoulder buttons or Q/E switch Player 1 / Player 2 tabs cleanly
	if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode in [KEY_Q, KEY_E]) \
			or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]):
		_switch_player(2 if _player_tab == 1 else 1)
		get_viewport().set_input_as_handled()
		return

	if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_BACKSPACE]) or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK]) or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		_close_self()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_up"):
		_row_idx = (_row_idx - 1 + ACTION_ROWS.size()) % ACTION_ROWS.size()
		AudioManager.play_sfx(&"ui_move")
		_refresh_all()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_down"):
		_row_idx = (_row_idx + 1) % ACTION_ROWS.size()
		AudioManager.play_sfx(&"ui_move")
		_refresh_all()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
		_col_mode = 1 - _col_mode
		AudioManager.play_sfx(&"ui_move")
		_refresh_all()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_accept"):
		_start_capture()
		get_viewport().set_input_as_handled()


func _close_self() -> void:
	AudioManager.play_sfx(&"ui_back")
	closed.emit()
	queue_free()


class ControlsBackdrop extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := maxf(size.x, 1280.0)
		var h := maxf(size.y, 720.0)
		# Clean header divider (y=86)
		draw_line(Vector2(48.0, 86.0), Vector2(w - 48.0, 86.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.45), 1.4)
		# Clean vertical column divider (x=420)
		draw_line(Vector2(420.0, 102.0), Vector2(420.0, h - 54.0), Color(1.0, 1.0, 1.0, 0.12), 1.0)
		# Right table column header underline
		draw_line(Vector2(444.0, 130.0), Vector2(w - 48.0, 130.0), Color(1.0, 1.0, 1.0, 0.16), 1.0)
		# Matte cinema footer bar
		draw_rect(Rect2(0.0, h - 42.0, w, 42.0), SfxtUi.INK)
		draw_line(Vector2(0.0, h - 42.0), Vector2(w, h - 42.0), Color(1.0, 1.0, 1.0, 0.14), 1.0)


class TabItem extends Control:
	signal clicked
	var _text := ""
	var _accent := SfxtUi.GOLD
	var _active := false
	var _lbl: Label

	func _init(txt: String, col: Color) -> void:
		_text = txt
		_accent = col
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_lbl = Label.new()
		_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.text = _text
		SfxtUi.style_label(_lbl, SfxtUi.font_header(), 15, SfxtUi.BONE, 0, Vector2i.ZERO)
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_lbl)

	func set_active(on: bool) -> void:
		_active = on
		if _lbl != null:
			_lbl.add_theme_color_override("font_color", SfxtUi.BONE if on else Color(0.62, 0.64, 0.70))
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var poly := SfxtUi.chamfer_rect(1.0, 1.0, w - 2.0, h - 2.0, 7.0)
		if _active:
			SfxtUi.draw_poly_grad_v(self, poly, Color(0.18, 0.20, 0.26, 0.96).lerp(_accent, 0.34), Color(0.06, 0.065, 0.09, 0.98))
			SfxtUi.draw_poly_outline(self, poly, _accent.lerp(SfxtUi.CHROME_HI, 0.35), 1.8)
			draw_rect(Rect2(8.0, h - 4.0, w - 16.0, 3.0), _accent)
		else:
			SfxtUi.draw_poly_grad_v(self, poly, Color(0.09, 0.095, 0.125, 0.80), Color(0.045, 0.048, 0.065, 0.80))
			SfxtUi.draw_poly_outline(self, poly, Color(0.45, 0.48, 0.56, 0.38), 1.0)


class BindRow extends Control:
	signal row_clicked(col: int)
	var _selected := false
	var _col := 0
	var _capturing := false
	var _kb_text := ""
	var _joy_text := ""
	var _accent := SfxtUi.GOLD
	var _anim_t := 0.0
	var _name_l: Label

	func _init(aname: String) -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_name_l = Label.new()
		_name_l.offset_left = 18.0; _name_l.offset_right = 316.0
		_name_l.offset_top = 0.0; _name_l.offset_bottom = 46.0
		_name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_l.text = aname
		SfxtUi.style_label(_name_l, SfxtUi.font_header(), 15, SfxtUi.BONE, 2, Vector2i(1, 1))
		_name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_name_l)

	func set_state(sel: bool, col: int, cap: bool, kb: String, joy: String, acc: Color) -> void:
		if sel and not _selected:
			_anim_t = 0.0
		_selected = sel
		_col = col
		_capturing = cap
		_kb_text = kb
		_joy_text = joy
		_accent = acc
		_name_l.add_theme_color_override("font_color", SfxtUi.GOLD_HI if sel else SfxtUi.BONE)
		queue_redraw()

	func _process(delta: float) -> void:
		if _selected and is_visible_in_tree():
			_anim_t += delta
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			row_clicked.emit(1 if event.position.x >= 548.0 else 0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if _selected:
			SfxtUi.draw_bevel_focus_bar(self, Rect2(0.0, 2.0, w - 4.0, h - 4.0), _accent, 10.0, 0.0, false, _anim_t)
		else:
			draw_line(Vector2(0.0, h - 1.0), Vector2(w, h - 1.0), Color(1.0, 1.0, 1.0, 0.08), 1.0)

		SfxtUi.draw_bevel_keycap(self, Rect2(328.0, 7.0, 210.0, 32.0), _kb_text, _accent, _selected and _col == 0, _capturing and _selected and _col == 0, 13)
		SfxtUi.draw_bevel_keycap(self, Rect2(558.0, 7.0, 210.0, 32.0), _joy_text, _accent, _selected and _col == 1, _capturing and _selected and _col == 1, 13)


class LiveInputMonitor extends Control:
	var player_idx := 1

	func _is_action_active(suffix: StringName, dev: int) -> bool:
		if GameState.is_dual_kb_action_pressed(player_idx, suffix):
			return true
		var act := StringName(("p%d_" % player_idx) + String(suffix))
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			return true
		if dev >= 0 and GameState.is_joy_action_pressed(player_idx, dev, suffix):
			return true
		return false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var dev := GameState.joy_device_for_player(player_idx)
		var accent := SfxtUi.GOLD if player_idx == 1 else SfxtUi.CRIMSON
		var font := SfxtUi.font_header()

		# Chamfered forged fightstick deck
		var deck := SfxtUi.chamfer_rect(1.0, 1.0, w - 2.0, h - 2.0, 10.0)
		SfxtUi.draw_poly_grad_v(self, deck, Color(0.075, 0.082, 0.11, 0.96), Color(0.036, 0.038, 0.054, 0.98))
		SfxtUi.draw_poly_outline(self, deck, accent.lerp(SfxtUi.CHROME_MID, 0.45), 1.6)
		draw_rect(Rect2(12.0, 2.0, w - 24.0, 3.0), accent)

		draw_string(font, Vector2(18.0, 30.0), "LIVE INPUT TEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, SfxtUi.BONE)
		draw_string(SfxtUi.font_meta(), Vector2(18.0, 48.0), "PRESS KEYS OR CONTROLLER BUTTONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SfxtUi.BONE_DIM)

		# Octagonal arcade restrictor gate (left)
		var sx := 86.0
		var sy := 184.0
		var gate := PackedVector2Array()
		for gi in 8:
			var a := PI / 8.0 + float(gi) * TAU / 8.0
			gate.append(Vector2(sx + cos(a) * 50.0, sy + sin(a) * 50.0))
		draw_colored_polygon(gate, Color(0.022, 0.024, 0.036, 1.0))
		SfxtUi.draw_poly_outline(self, gate, Color(0.56, 0.60, 0.70, 0.65), 1.8)

		var dx := 0.0
		var dy := 0.0
		if _is_action_active(&"left", dev): dx -= 1.0
		if _is_action_active(&"right", dev): dx += 1.0
		if _is_action_active(&"jump", dev): dy -= 1.0
		if _is_action_active(&"crouch", dev): dy += 1.0
		if dev >= 0 and dx == 0.0 and dy == 0.0:
			var ax := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
			var ay := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
			if absf(ax) > 0.35: dx = ax
			if absf(ay) > 0.35: dy = ay
		var sv := Vector2(dx, dy)
		if sv.length() > 1.0: sv = sv.normalized()
		var knob := Vector2(sx, sy) + sv * 22.0
		draw_line(Vector2(sx, sy), knob, SfxtUi.CHROME_MID, 5.0, true)
		draw_circle(knob + Vector2(2.0, 3.0), 18.0, SfxtUi.INK)
		draw_circle(knob, 18.0, accent if sv.length() > 0.2 else Color(0.24, 0.26, 0.34))
		draw_circle(knob + Vector2(-4.0, -5.0), 6.0, Color(1.0, 1.0, 1.0, 0.34))
		draw_arc(knob, 18.0, 0.0, TAU, 24, SfxtUi.CHROME_HI if sv.length() > 0.2 else Color(0.75, 0.78, 0.85, 0.45), 1.6, true)

		# 6-button fighting stick layout (strict Silver / Gold / Crimson palette — zero random blue!)
		var btns := [
			[Vector2(188, 148), &"light", SfxtUi.CHROME_HI, "L"],
			[Vector2(246, 134), &"heavy", SfxtUi.GOLD, "H"],
			[Vector2(304, 144), &"skill_macro", SfxtUi.CRIMSON_HI, "SKL"],
			[Vector2(186, 214), &"seize", SfxtUi.CRIMSON, "S"],
			[Vector2(244, 200), &"ultimate", SfxtUi.GOLD_HI, "ULT"],
			[Vector2(302, 210), &"tag", SfxtUi.CHROME_MID, "TAG"],
		]
		for b in btns:
			var pos: Vector2 = b[0]
			var suf: StringName = b[1]
			var col: Color = b[2]
			var tag: String = b[3]
			var pressed := _is_action_active(suf, dev)
			draw_circle(pos + Vector2(0.0, 2.5), 22.0, SfxtUi.INK)
			draw_circle(pos, 22.0, col if pressed else Color(0.09, 0.10, 0.14, 1.0))
			draw_arc(pos, 22.0, 0.0, TAU, 32, SfxtUi.CHROME_HI if pressed else col, 2.4 if pressed else 1.8, true)
			draw_arc(pos, 18.0, PI * 1.1, PI * 1.9, 16, Color(1.0, 1.0, 1.0, 0.45 if pressed else 0.18), 1.4, true)
			var sz := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			draw_string(font, Vector2(pos.x - sz.x * 0.5, pos.y + 4.5), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SfxtUi.INK if pressed else SfxtUi.BONE)

		# Forged chamfered Combo Burst indicator bar at bottom
		var burst_on := _is_action_active(&"burst_macro", dev)
		var br_key := GameState.get_action_key_label(player_idx, &"burst_macro")
		SfxtUi.draw_bevel_keycap(self, Rect2(18.0, h - 52.0, w - 36.0, 34.0), "COMBO BURST  [%s]" % br_key, SfxtUi.GOLD, burst_on, false, 13)

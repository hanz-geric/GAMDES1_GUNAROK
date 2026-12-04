class_name ControlsMenu
extends Control
## Handcrafted Tekken 8 / SF6 asymmetrical split-rail Controls & Fightstick Setup.
## Zero generic PanelContainer/form boxes: slanted obsidian-gold blades + live Pad diagram.

signal closed

const ACTION_ROWS := [
	[&"left", "MOVE LEFT", "Walk / Guard"],
	[&"right", "MOVE RIGHT", "Walk / Guard"],
	[&"jump", "JUMP", "Jump / Air Tech"],
	[&"crouch", "CROUCH", "Duck / Low Guard"],
	[&"light", "LIGHT ATTACK", "Fast Poke"],
	[&"heavy", "HEAVY ATTACK", "Heavy / Launcher"],
	[&"seize", "SEIZE / GRAB", "Throw / Command"],
	[&"ultimate", "ULTIMATE", "100% Meter Super"],
	[&"tag", "3V3 TAG SWAP", "Swap Partner"],
	[&"skill_macro", "SKILL MACRO (L+H)", "1-Btn Skill"],
	[&"burst_macro", "BURST MACRO (L+H+S)", "50% Combo Burst"],
]

var _player_tab := 1
var _row_idx := 0
var _col_mode := 0 # 0 = Keyboard, 1 = Controller
var _capturing := false
var _capture_cooldown := 0.0

var _p1_blade: TabBlade
var _p2_blade: TabBlade
var _device_blade: ActionBlade
var _reset_blade: ActionBlade
var _back_blade: ActionBlade
var _pad_diagram: LivePadDiagram
var _bind_rows: Array[BindBlade] = []
var _status_lbl: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 1280.0
	offset_bottom = 720.0
	custom_minimum_size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_refresh_all()
	GameState.controls_changed.connect(_refresh_all)


func _exit_tree() -> void:
	if GameState.controls_changed.is_connected(_refresh_all):
		GameState.controls_changed.disconnect(_refresh_all)


func _process(delta: float) -> void:
	if _capture_cooldown > 0.0:
		_capture_cooldown = maxf(0.0, _capture_cooldown - delta)
	if _pad_diagram != null:
		_pad_diagram.player_idx = _player_tab
		_pad_diagram.queue_redraw()


func _build_ui() -> void:
	var blocker := ColorRect.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.offset_left = 0.0
	blocker.offset_top = 0.0
	blocker.offset_right = 1280.0
	blocker.offset_bottom = 720.0
	blocker.custom_minimum_size = Vector2(1280.0, 720.0)
	blocker.color = Color(0.022, 0.025, 0.042, 1.0)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(blocker)

	var bg := ControlsBackdrop.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 0.0
	bg.offset_top = 0.0
	bg.offset_right = 1280.0
	bg.offset_bottom = 720.0
	bg.custom_minimum_size = Vector2(1280.0, 720.0)
	add_child(bg)

	# --- LEFT COMMAND RAIL (x=0..410) ---
	var title := Label.new()
	title.offset_left = 40.0
	title.offset_right = 390.0
	title.offset_top = 34.0
	title.offset_bottom = 86.0
	title.text = "CONTROLS"
	HudElements.apply_aaa_style(title, HudElements.kinetic_display(), 44, 10, Vector2(3, 4))
	title.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	add_child(title)

	var sub := Label.new()
	sub.offset_left = 42.0
	sub.offset_right = 390.0
	sub.offset_top = 86.0
	sub.offset_bottom = 108.0
	sub.text = "KEYBINDS  •  FIGHTSTICKS  •  GAMEPADS"
	HudElements.apply_aaa_style(sub, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	sub.add_theme_color_override("font_color", Color(0.86, 0.82, 0.72))
	add_child(sub)

	# P1 / P2 Slanted Tab Blades
	_p1_blade = TabBlade.new("PLAYER 1", Color(0.32, 0.84, 1.0))
	_p1_blade.offset_left = 40.0
	_p1_blade.offset_right = 212.0
	_p1_blade.offset_top = 128.0
	_p1_blade.offset_bottom = 168.0
	_p1_blade.clicked.connect(func(): _switch_player(1))
	add_child(_p1_blade)

	_p2_blade = TabBlade.new("PLAYER 2", Color(1.0, 0.42, 0.22))
	_p2_blade.offset_left = 220.0
	_p2_blade.offset_right = 392.0
	_p2_blade.offset_top = 128.0
	_p2_blade.offset_bottom = 168.0
	_p2_blade.clicked.connect(func(): _switch_player(2))
	add_child(_p2_blade)

	# Assigned Controller / Fightstick Blade
	var dev_hdr := Label.new()
	dev_hdr.offset_left = 42.0
	dev_hdr.offset_right = 390.0
	dev_hdr.offset_top = 186.0
	dev_hdr.offset_bottom = 204.0
	dev_hdr.text = "ASSIGNED INPUT DEVICE (CLICK TO CYCLE)"
	HudElements.apply_aaa_style(dev_hdr, HudElements.studio_caps(), 10, 3, Vector2(1, 1))
	dev_hdr.add_theme_color_override("font_color", Color(0.76, 0.74, 0.68))
	add_child(dev_hdr)

	_device_blade = ActionBlade.new("AUTO", Color(0.96, 0.78, 0.28))
	_device_blade.offset_left = 40.0
	_device_blade.offset_right = 392.0
	_device_blade.offset_top = 208.0
	_device_blade.offset_bottom = 252.0
	_device_blade.clicked.connect(_cycle_device)
	add_child(_device_blade)

	# Live Interactive Controller / Fightstick Visualizer
	_pad_diagram = LivePadDiagram.new()
	_pad_diagram.offset_left = 40.0
	_pad_diagram.offset_right = 392.0
	_pad_diagram.offset_top = 270.0
	_pad_diagram.offset_bottom = 528.0
	add_child(_pad_diagram)

	# Reset & Save/Back Blades
	_reset_blade = ActionBlade.new("RESET DEFAULTS", Color(0.95, 0.48, 0.22))
	_reset_blade.offset_left = 40.0
	_reset_blade.offset_right = 212.0
	_reset_blade.offset_top = 550.0
	_reset_blade.offset_bottom = 596.0
	_reset_blade.clicked.connect(func():
		GameState.reset_controls_to_defaults()
		AudioManager.play_sfx(&"ui_confirm")
		_status_lbl.text = "RESTORED DEFAULT KEYBOARD & CONTROLLER BINDS"
	)
	add_child(_reset_blade)

	_back_blade = ActionBlade.new("SAVE & BACK", Color(0.32, 0.88, 0.56))
	_back_blade.offset_left = 220.0
	_back_blade.offset_right = 392.0
	_back_blade.offset_top = 550.0
	_back_blade.offset_bottom = 596.0
	_back_blade.clicked.connect(_close_self)
	add_child(_back_blade)

	# --- RIGHT BINDINGS DECK (x=446..1244) ---
	var hdr_data := [["ACTION", 458.0, 718.0], ["KEYBOARD", 734.0, 902.0], ["PAD / STICK", 928.0, 1102.0], ["ROLE", 1112.0, 1242.0]]
	for hd in hdr_data:
		var hl := Label.new()
		hl.offset_left = float(hd[1])
		hl.offset_right = float(hd[2])
		hl.offset_top = 34.0
		hl.offset_bottom = 54.0
		hl.text = String(hd[0])
		if String(hd[0]) in ["KEYBOARD", "PAD / STICK"]:
			hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(hl, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
		hl.add_theme_color_override("font_color", Color(0.94, 0.78, 0.34))
		add_child(hl)

	var y := 60.0
	for i in ACTION_ROWS.size():
		var rdata: Array = ACTION_ROWS[i]
		var row := BindBlade.new(String(rdata[1]), String(rdata[2]), i % 2 == 0)
		row.offset_left = 446.0
		row.offset_right = 1246.0
		row.offset_top = y
		row.offset_bottom = y + 46.0
		row.row_clicked.connect(_on_row_clicked.bind(i))
		add_child(row)
		_bind_rows.append(row)
		y += 50.0

	_status_lbl = Label.new()
	_status_lbl.offset_left = 40.0
	_status_lbl.offset_right = 1246.0
	_status_lbl.offset_top = 674.0
	_status_lbl.offset_bottom = 704.0
	HudElements.apply_aaa_style(_status_lbl, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	_status_lbl.add_theme_color_override("font_color", Color(0.78, 0.76, 0.70))
	add_child(_status_lbl)


func _switch_player(p: int) -> void:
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
	_p1_blade.set_active(_player_tab == 1)
	_p2_blade.set_active(_player_tab == 2)
	_device_blade.set_label(GameState.joy_assignment_label(_player_tab))

	var accent := Color(0.32, 0.84, 1.0) if _player_tab == 1 else Color(1.0, 0.42, 0.22)
	for i in ACTION_ROWS.size():
		var suf: StringName = ACTION_ROWS[i][0]
		var is_sel := (i == _row_idx)
		var kb_txt := GameState.get_action_key_label(_player_tab, suf)
		var joy_txt := GameState.get_action_joy_label(_player_tab, suf)
		if _capturing and is_sel:
			if _col_mode == 0:
				kb_txt = "PRESS KEY..."
			else:
				joy_txt = "PRESS BTN..."
		_bind_rows[i].set_state(is_sel, _col_mode, _capturing and is_sel, kb_txt, joy_txt, accent)

	if not _capturing:
		_status_lbl.text = "UP/DOWN SELECT  •  LEFT/RIGHT SWITCH KB/PAD  •  ENTER REBIND  •  CLICK ANY KEYCAP  •  ESC BACK"
	else:
		_status_lbl.text = "WAITING FOR INPUT... PRESS ANY KEY OR CONTROLLER BUTTON (ESC TO CANCEL)"


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _capturing:
		if _capture_cooldown > 0.0:
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var kc := (event as InputEventKey).keycode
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
		# 100% opaque obsidian-slate backdrop so underlying menus never bleed through
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.024, 0.027, 0.044, 1.0))
		# Subtle diagonal studio hairline texture on right deck
		var gx := 450.0
		while gx < w + 240.0:
			draw_line(Vector2(gx, 0.0), Vector2(gx - 220.0, h), Color(1.0, 1.0, 1.0, 0.018), 1.0, true)
			gx += 64.0
		# Left obsidian command rail with diagonal gold slash boundary
		draw_colored_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(416.0, 0.0), Vector2(416.0, h), Vector2(0.0, h)]),
			Color(0.042, 0.048, 0.076, 1.0)
		)
		draw_line(Vector2(416.0, 0.0), Vector2(416.0, h), Color(0.92, 0.72, 0.24, 0.90), 2.5, true)
		draw_line(Vector2(418.0, 0.0), Vector2(418.0, h), Color(1.0, 1.0, 1.0, 0.18), 1.5, true)
		# Bottom status bar dark anchor strip
		draw_rect(Rect2(0.0, h - 54.0, w, 54.0), Color(0.016, 0.018, 0.030, 1.0))
		draw_line(Vector2(0.0, h - 54.0), Vector2(w, h - 54.0), Color(1.0, 1.0, 1.0, 0.16), 1.2, true)


class TabBlade extends Control:
	signal clicked
	var _text := ""
	var _accent := Color.WHITE
	var _active := false

	func _init(txt: String, col: Color) -> void:
		_text = txt
		_accent = col
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		var lbl := Label.new()
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.text = _text
		HudElements.apply_aaa_style(lbl, HudElements.kinetic_name(), 15, 5, Vector2(1, 2))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lbl)

	func set_active(on: bool) -> void:
		_active = on
		modulate = Color.WHITE if on else Color(0.62, 0.64, 0.70)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var s := 0.0
		var poly := PackedVector2Array([Vector2(s, 0.0), Vector2(w, 0.0), Vector2(w - s, h), Vector2(0.0, h)])
		draw_colored_polygon(poly, Color(0.11, 0.13, 0.20, 0.96) if _active else Color(0.06, 0.065, 0.10, 0.85))
		if _active:
			draw_line(Vector2(s, 1.5), Vector2(w, 1.5), _accent, 3.0, true)
			draw_line(Vector2(0.0, h - 1.5), Vector2(w - s, h - 1.5), _accent, 2.0, true)


class ActionBlade extends Control:
	signal clicked
	var _accent := Color.WHITE
	var _lbl: Label
	var _hover := false

	func _init(txt: String, col: Color) -> void:
		_accent = col
		process_mode = Node.PROCESS_MODE_ALWAYS
		_lbl = Label.new()
		_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.text = txt
		HudElements.apply_aaa_style(_lbl, HudElements.kinetic_name(), 13, 4, Vector2(1, 1))
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_lbl)

	func _ready() -> void:
		mouse_entered.connect(func(): _hover = true; queue_redraw())
		mouse_exited.connect(func(): _hover = false; queue_redraw())

	func set_label(txt: String) -> void:
		_lbl.text = txt

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var s := 0.0
		var poly := PackedVector2Array([Vector2(s, 0.0), Vector2(w, 0.0), Vector2(w - s, h), Vector2(0.0, h)])
		draw_colored_polygon(poly, Color(0.14, 0.14, 0.20, 0.96) if _hover else Color(0.075, 0.08, 0.125, 0.92))
		draw_colored_polygon(PackedVector2Array([Vector2(s, 0.0), Vector2(s + 5.0, 0.0), Vector2(5.0, h), Vector2(0.0, h)]), _accent)
		draw_line(Vector2(s, 1.0), Vector2(w, 1.0), Color(_accent.r, _accent.g, _accent.b, 0.70 if _hover else 0.35), 1.5, true)


class BindBlade extends Control:
	signal row_clicked(col: int)
	var _selected := false
	var _col := 0
	var _capturing := false
	var _kb_text := ""
	var _joy_text := ""
	var _accent := Color(0.32, 0.84, 1.0)
	var _even := false
	var _name_l: Label
	var _kb_l: Label
	var _joy_l: Label
	var _role_l: Label

	func _init(aname: String, role: String, even: bool) -> void:
		_even = even
		process_mode = Node.PROCESS_MODE_ALWAYS
		_name_l = Label.new()
		_name_l.offset_left = 20.0
		_name_l.offset_right = 276.0
		_name_l.offset_top = 4.0
		_name_l.offset_bottom = 44.0
		_name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_l.text = aname
		HudElements.apply_aaa_style(_name_l, HudElements.kinetic_name(), 15, 5, Vector2(1, 2))
		_name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_name_l)

		_kb_l = Label.new()
		_kb_l.offset_left = 292.0
		_kb_l.offset_right = 460.0
		_kb_l.offset_top = 8.0
		_kb_l.offset_bottom = 40.0
		_kb_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_kb_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_kb_l, HudElements.studio_caps(), 13, 4, Vector2(1, 1))
		_kb_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_kb_l)

		_joy_l = Label.new()
		_joy_l.offset_left = 486.0
		_joy_l.offset_right = 660.0
		_joy_l.offset_top = 8.0
		_joy_l.offset_bottom = 40.0
		_joy_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_joy_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_joy_l, HudElements.studio_caps(), 12, 4, Vector2(1, 1))
		_joy_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_joy_l)

		_role_l = Label.new()
		_role_l.offset_left = 668.0
		_role_l.offset_right = 794.0
		_role_l.offset_top = 6.0
		_role_l.offset_bottom = 40.0
		_role_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_role_l, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
		HudElements.fit_label_text(_role_l, role, 122.0, 11, 9)
		_role_l.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
		_role_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_role_l)

	func set_state(sel: bool, col: int, cap: bool, kb: String, joy: String, acc: Color) -> void:
		_selected = sel
		_col = col
		_capturing = cap
		_kb_text = kb
		_joy_text = joy
		_accent = acc
		_kb_l.text = kb
		_joy_l.text = joy
		_name_l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84) if sel else Color(0.86, 0.86, 0.88))
		_kb_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36) if (sel and col == 0) else Color(0.92, 0.95, 1.0))
		_joy_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36) if (sel and col == 1) else Color(0.72, 0.92, 1.0))
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			row_clicked.emit(1 if event.position.x >= 475.0 else 0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var s := 0.0
		var poly := PackedVector2Array([Vector2(s, 0.0), Vector2(w, 0.0), Vector2(w - s, h), Vector2(0.0, h)])
		var bg := Color(0.11, 0.11, 0.16, 0.96) if _selected else (Color(0.06, 0.065, 0.095, 0.88) if _even else Color(0.048, 0.052, 0.080, 0.86))
		draw_colored_polygon(poly, bg)
		if _selected:
			draw_colored_polygon(PackedVector2Array([Vector2(s, 0.0), Vector2(s + 5.0, 0.0), Vector2(5.0, h), Vector2(0.0, h)]), _accent)
			draw_line(Vector2(s, 1.0), Vector2(w, 1.0), Color(_accent.r, _accent.g, _accent.b, 0.72), 1.5, true)
		# 3D Beveled Keycap Badges for Keyboard & Pad columns
		_draw_keycap(292.0, 8.0, 168.0, 32.0, _selected and _col == 0)
		_draw_keycap(486.0, 8.0, 174.0, 32.0, _selected and _col == 1)

	func _draw_keycap(x: float, y: float, kw: float, kh: float, lit: bool) -> void:
		var c := 0.0
		var pts := PackedVector2Array([
			Vector2(x + c, y), Vector2(x + kw, y), Vector2(x + kw - c, y + kh), Vector2(x, y + kh)
		])
		draw_colored_polygon(pts, Color(0.20, 0.17, 0.10, 0.98) if lit else Color(0.09, 0.10, 0.15, 0.95))
		var bcol := Color(1.0, 0.84, 0.28, 0.95) if lit else Color(0.36, 0.40, 0.50, 0.55)
		draw_line(Vector2(x + c, y + 1.0), Vector2(x + kw, y + 1.0), bcol, 1.6, true)
		draw_line(Vector2(x, y + kh - 1.0), Vector2(x + kw - c, y + kh - 1.0), Color(0.02, 0.02, 0.04, 0.9), 1.5, true)


class LivePadDiagram extends Control:
	var player_idx := 1

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var dev := GameState.joy_device_for_player(player_idx)
		var accent := Color(0.32, 0.84, 1.0) if player_idx == 1 else Color(1.0, 0.42, 0.22)
		var font := HudElements.studio_caps()
		# Dark technical grid backing
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), Color(0.030, 0.036, 0.058, 0.98))
		draw_line(Vector2(0, 1), Vector2(w, 1), Color(accent.r, accent.g, accent.b, 0.55), 1.6, true)
		draw_string(font, Vector2(22.0, 26.0), "LIVE INPUT MONITOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.78, 0.82, 0.90, 0.90))
		# LT / RT Trigger Bars at top-right
		var lt_val := Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) if dev >= 0 else 0.0
		var rt_val := Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) if dev >= 0 else 0.0
		var lt_on := lt_val >= 0.45
		var rt_on := rt_val >= 0.45
		draw_rect(Rect2(212.0, 14.0, 52.0, 18.0), Color(0.95, 0.46, 0.22, 0.92) if lt_on else Color(0.09, 0.10, 0.16, 0.95))
		draw_rect(Rect2(212.0, 14.0, 52.0, 18.0), Color(0.95, 0.46, 0.22, 0.7), false, 1.2)
		draw_string(font, Vector2(212.0, 27.0), "LT / L2", HORIZONTAL_ALIGNMENT_CENTER, 52.0, 9, Color(0.04, 0.04, 0.06) if lt_on else Color(0.75, 0.78, 0.86))
		draw_rect(Rect2(272.0, 14.0, 52.0, 18.0), Color(1.0, 0.82, 0.24, 0.92) if rt_on else Color(0.09, 0.10, 0.16, 0.95))
		draw_rect(Rect2(272.0, 14.0, 52.0, 18.0), Color(1.0, 0.82, 0.24, 0.7), false, 1.2)
		draw_string(font, Vector2(272.0, 27.0), "RT / R2", HORIZONTAL_ALIGNMENT_CENTER, 52.0, 9, Color(0.04, 0.04, 0.06) if rt_on else Color(0.75, 0.78, 0.86))

		# Arcade Stick / D-Pad on left
		var sx := 94.0
		var sy := 138.0
		draw_circle(Vector2(sx, sy), 48.0, Color(0.06, 0.07, 0.11, 0.98))
		draw_arc(Vector2(sx, sy), 48.0, 0.0, TAU, 32, Color(0.45, 0.50, 0.62, 0.72), 2.0, true)
		draw_line(Vector2(sx - 34.0, sy), Vector2(sx + 34.0, sy), Color(0.32, 0.36, 0.46, 0.35), 1.2)
		draw_line(Vector2(sx, sy - 34.0), Vector2(sx, sy + 34.0), Color(0.32, 0.36, 0.46, 0.35), 1.2)
		var dx := 0.0
		var dy := 0.0
		if dev >= 0:
			dx = Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
			dy = Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
			if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT): dx = -1.0
			if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT): dx = 1.0
			if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP): dy = -1.0
			if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN): dy = 1.0
		var knob := Vector2(sx + clampf(dx, -1.0, 1.0) * 20.0, sy + clampf(dy, -1.0, 1.0) * 20.0)
		draw_circle(knob, 17.0, accent if (absf(dx) > 0.3 or absf(dy) > 0.3) else Color(0.22, 0.25, 0.34))
		draw_arc(knob, 17.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.32), 1.4, true)
		draw_string(font, Vector2(sx - 60.0, sy + 68.0), "STICK / D-PAD", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 9, Color(0.68, 0.72, 0.82))

		# 6-Button Fightstick / Pad Face Cluster on right
		var btns := [
			[Vector2(208, 114), JOY_BUTTON_X, Color(0.32, 0.84, 1.0), "L"],
			[Vector2(258, 98),  JOY_BUTTON_Y, Color(1.0, 0.82, 0.24), "H"],
			[Vector2(308, 114), JOY_BUTTON_RIGHT_SHOULDER, Color(0.95, 0.52, 0.22), "SKL"],
			[Vector2(208, 168), JOY_BUTTON_A, Color(0.36, 0.88, 0.56), "A"],
			[Vector2(258, 152), JOY_BUTTON_B, Color(1.0, 0.32, 0.32), "S"],
			[Vector2(308, 168), JOY_BUTTON_LEFT_SHOULDER, Color(0.76, 0.56, 1.0), "TAG"],
		]
		for b in btns:
			var pos: Vector2 = b[0]
			var b_idx: int = int(b[1])
			var b_col: Color = b[2]
			var b_lbl: String = String(b[3])
			var is_p := dev >= 0 and Input.is_joy_button_pressed(dev, b_idx)
			draw_circle(pos, 18.0, b_col if is_p else Color(0.08, 0.09, 0.14, 0.98))
			draw_arc(pos, 18.0, 0.0, TAU, 24, b_col, 2.4 if is_p else 1.5, true)
			var txt_col := Color(0.04, 0.04, 0.06) if is_p else Color(0.92, 0.95, 1.0)
			draw_string(font, Vector2(pos.x - 18.0, pos.y + 4.0), b_lbl, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 10, txt_col)

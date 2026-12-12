extends Control
## Tournament Mode Setup Screen (Local & Online/LAN Multiplayer)
## Step 1: Console Fighting-Game Controller Side Assignment (Tekken 8 / SF6 craft)
##         - Both CTRL 1 (WASD/Pad 1) and CTRL 2 (Arrows/Pad 2) start in the CENTER
##         - EITHER controller can slide LEFT (P1) or RIGHT (P2) freely and lock in!
##         - In Online/LAN mode, displays custom usernames for Host (P1) & Challenger (P2)
## Step 2: Open Editorial Tournament Rules Overlay (zero generic boxed web-modal!)
##         - Oversized metallic numeral selectors: RACE TO (2/3/4/5) & BANS EACH (1/2/3/4)

# Local side-select state: pos = -1 (P1 Left), 0 (Center), +1 (P2 Right)
var _ctrl_pos := [0, 0]
var _ctrl_locked := [false, false]
var _online_ready := [false, false]

var _modal_open := false
var _draft_started := false
var _rounds_target := 4
var _bans_per_player := 2
var _modal_row := 0 # 0=rounds, 1=bans, 2=confirm
var _time := 0.0
var _rq_auto_timer := 10.0
var _rq_auto_done := false
var _rq_timer_lbl: Label

var _split_fx: SplitArenaFx
var _p1_name_lbl: Label
var _p2_name_lbl: Label
var _p1_status: Label
var _p2_status: Label
var _p1_prompt: Label
var _p2_prompt: Label
var _ctrl_tokens: Array[CtrlTokenCard] = []

# Handcrafted Open Editorial Rules Overlay (NO boxed web card!)
var _rules_root: Control
var _rules_bg: RulesVeilFx
var _row_kickers: Array[Label] = []
var _round_nums: Array[Label] = []
var _round_lines: Array[ColorRect] = []
var _ban_nums: Array[Label] = []
var _ban_lines: Array[ColorRect] = []
var _begin_btn: Button
var _begin_lbl: Label
var _begin_bar: ColorRect

@onready var background_tex: TextureRect = $Background


func _nm() -> Node:
	return GameState.get_net()


func _ready() -> void:
	_rounds_target = clampi(GameState.tournament_rounds_to_win, 2, 5)
	_bans_per_player = clampi(GameState.tournament_bans_per_player, 1, 4)

	background_tex.modulate = Color(0.28, 0.27, 0.30, 1.0)
	background_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_split_fx = SplitArenaFx.new()
	_split_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_split_fx)

	_build_split_screen()
	_build_rules_overlay()

	if GameState.is_online():
		var nm: Node = _nm()
		nm.connect(&"tournament_event", _on_remote_tournament_event)
		nm.connect(&"remote_name_updated", _on_remote_name_updated)
		nm.call_deferred("flush_pending_screen_events")
	_refresh_split_ui()
	_refresh_rules_ui()


func _exit_tree() -> void:
	var nm: Node = _nm()
	if nm != null:
		if nm.is_connected(&"tournament_event", _on_remote_tournament_event):
			nm.disconnect(&"tournament_event", _on_remote_tournament_event)
		if nm.is_connected(&"remote_name_updated", _on_remote_name_updated):
			nm.disconnect(&"remote_name_updated", _on_remote_name_updated)


func _on_remote_name_updated(_rname: String) -> void:
	_refresh_split_ui()


func _process(delta: float) -> void:
	_time += delta
	_split_fx.p1_ready = _is_side_locked(0)
	_split_fx.p2_ready = _is_side_locked(1)
	_split_fx.tick_fx(delta)
	if GameState.is_online() and bool(_nm().get("is_random_queue_match")) and not _rq_auto_done:
		_rq_auto_timer = maxf(0.0, _rq_auto_timer - delta)
		if _rq_timer_lbl != null:
			_rq_timer_lbl.visible = true
			_rq_timer_lbl.text = "AUTO-START DRAFT IN %dS" % int(ceil(_rq_auto_timer))
		if _rq_auto_timer <= 0.0:
			_rq_auto_done = true
			_online_ready = [true, true]
			_refresh_split_ui()
			_check_both_ready()
	if not GameState.is_online():
		for ci in 2:
			if ci < _ctrl_tokens.size():
				var pos_i: int = int(_ctrl_pos[ci])
				var tx := 188.0 if pos_i == -1 else (856.0 if pos_i == 1 else 522.0)
				_ctrl_tokens[ci].position.x = lerpf(_ctrl_tokens[ci].position.x, tx, clampf(delta * 16.0, 0.0, 1.0))


func _is_side_locked(side: int) -> bool:
	if GameState.is_online():
		return bool(_online_ready[side])
	var want_pos := -1 if side == 0 else 1
	return (_ctrl_locked[0] and int(_ctrl_pos[0]) == want_pos) or (_ctrl_locked[1] and int(_ctrl_pos[1]) == want_pos)


func _make_return_button() -> Button:
	# Exact sleek Gunarok obsidian-and-brushed-silver Return button (matches CharacterSelect!)
	var btn := Button.new()
	btn.offset_left = 44.0; btn.offset_right = 176.0
	btn.offset_top = 20.0; btn.offset_bottom = 58.0
	btn.text = "‹  RETURN"
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.055, 0.058, 0.072, 0.92)
	sb_n.set_border_width_all(1)
	sb_n.border_color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.36)
	var sb_h := StyleBoxFlat.new()
	sb_h.bg_color = Color(0.12, 0.11, 0.095, 0.96)
	sb_h.set_border_width_all(1)
	sb_h.border_color = SfxtUi.GOLD_HI
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_font_override("font", SfxtUi.font_header())
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", SfxtUi.BONE)
	btn.add_theme_color_override("font_hover_color", SfxtUi.GOLD_HI)
	return btn


# =========================================================================
# SPLIT-SCREEN SIDE ASSIGNMENT (Free P1/P2 choice for BOTH controllers!)
# =========================================================================

func _build_split_screen() -> void:
	var ret := _make_return_button()
	if GameState.is_online():
		ret.offset_right = 216.0
		ret.text = "‹  LEAVE MATCH"
		ret.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
	ret.pressed.connect(_return_prev)
	add_child(ret)

	var hdr := Label.new()
	hdr.offset_left = 260.0; hdr.offset_right = 1020.0
	hdr.offset_top = 18.0; hdr.offset_bottom = 58.0
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.text = "TOURNAMENT SETUP"
	SfxtUi.style_label(hdr, SfxtUi.font_display(), 38, Color.WHITE, 5, Vector2i(2, 3))
	HudElements.apply_metallic_sheen(hdr, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.4, 0.50, 0.0, 38.0, 2.0)
	add_child(hdr)

	_rq_timer_lbl = Label.new()
	_rq_timer_lbl.offset_left = 420.0; _rq_timer_lbl.offset_right = 860.0
	_rq_timer_lbl.offset_top = 68.0; _rq_timer_lbl.offset_bottom = 96.0
	_rq_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rq_timer_lbl.visible = false
	SfxtUi.style_label(_rq_timer_lbl, SfxtUi.font_display(), 22, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
	add_child(_rq_timer_lbl)

	# Clickable Left Half (P1) & Right Half (P2)
	var p1_hit := Control.new()
	p1_hit.offset_left = 0.0; p1_hit.offset_right = 620.0
	p1_hit.offset_top = 96.0; p1_hit.offset_bottom = 660.0
	p1_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p1_hit.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _modal_open:
			_on_side_clicked(0)
	)
	add_child(p1_hit)

	var p2_hit := Control.new()
	p2_hit.offset_left = 660.0; p2_hit.offset_right = 1280.0
	p2_hit.offset_top = 96.0; p2_hit.offset_bottom = 660.0
	p2_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p2_hit.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _modal_open:
			_on_side_clicked(1)
	)
	add_child(p2_hit)

	# Left Half Typography (PLAYER 1)
	var p1_k := Label.new()
	p1_k.offset_left = 48.0; p1_k.offset_right = 564.0
	p1_k.offset_top = 148.0; p1_k.offset_bottom = 172.0
	p1_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_k.text = "FIRST PICK"
	SfxtUi.style_label(p1_k, SfxtUi.font_header(), 12, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	add_child(p1_k)

	_p1_name_lbl = Label.new()
	_p1_name_lbl.offset_left = 48.0; _p1_name_lbl.offset_right = 564.0
	_p1_name_lbl.offset_top = 174.0; _p1_name_lbl.offset_bottom = 266.0
	_p1_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p1_name_lbl.text = "PLAYER 1"
	SfxtUi.style_label(_p1_name_lbl, SfxtUi.font_display(), 72, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(_p1_name_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.5, 0.56, 0.0, 72.0, 2.0)
	add_child(_p1_name_lbl)

	_p1_status = Label.new()
	_p1_status.offset_left = 48.0; _p1_status.offset_right = 564.0
	_p1_status.offset_top = 270.0; _p1_status.offset_bottom = 318.0
	_p1_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_p1_status, SfxtUi.font_display(), 32, SfxtUi.BONE_DIM, 4, Vector2i(2, 2))
	add_child(_p1_status)

	_p1_prompt = Label.new()
	_p1_prompt.offset_left = 48.0; _p1_prompt.offset_right = 564.0
	_p1_prompt.offset_top = 548.0; _p1_prompt.offset_bottom = 594.0
	_p1_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_p1_prompt, SfxtUi.font_meta(), 12, Color(0.86, 0.85, 0.82), 2, Vector2i(1, 1))
	add_child(_p1_prompt)

	# Right Half Typography (PLAYER 2)
	var p2_k := Label.new()
	p2_k.offset_left = 716.0; p2_k.offset_right = 1232.0
	p2_k.offset_top = 148.0; p2_k.offset_bottom = 172.0
	p2_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_k.text = "COUNTER PICK"
	SfxtUi.style_label(p2_k, SfxtUi.font_header(), 12, SfxtUi.CRIMSON_HI, 3, Vector2i(1, 1))
	add_child(p2_k)

	_p2_name_lbl = Label.new()
	_p2_name_lbl.offset_left = 716.0; _p2_name_lbl.offset_right = 1232.0
	_p2_name_lbl.offset_top = 174.0; _p2_name_lbl.offset_bottom = 266.0
	_p2_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p2_name_lbl.text = "PLAYER 2"
	SfxtUi.style_label(_p2_name_lbl, SfxtUi.font_display(), 72, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(_p2_name_lbl, Color(1.0, 0.94, 0.90), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.5, 0.56, 0.0, 72.0, 2.0)
	add_child(_p2_name_lbl)

	_p2_status = Label.new()
	_p2_status.offset_left = 716.0; _p2_status.offset_right = 1232.0
	_p2_status.offset_top = 270.0; _p2_status.offset_bottom = 318.0
	_p2_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_p2_status, SfxtUi.font_display(), 32, SfxtUi.BONE_DIM, 4, Vector2i(2, 2))
	add_child(_p2_status)

	_p2_prompt = Label.new()
	_p2_prompt.offset_left = 716.0; _p2_prompt.offset_right = 1232.0
	_p2_prompt.offset_top = 548.0; _p2_prompt.offset_bottom = 594.0
	_p2_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_p2_prompt, SfxtUi.font_meta(), 12, Color(0.86, 0.85, 0.82), 2, Vector2i(1, 1))
	add_child(_p2_prompt)

	# Sculpted Forged-Steel Controller Plates (Offline: slide left/right & slam-lock with shockwave FX!)
	if not GameState.is_online():
		var tok_specs := [
			{"y": 356.0, "keys": "A / D   •   U"},
			{"y": 448.0, "keys": "← / →   •   ENTER"},
		]
		for ci in 2:
			var tok := CtrlTokenCard.new(ci + 1, String(tok_specs[ci]["keys"]))
			tok.position = Vector2(522.0, float(tok_specs[ci]["y"]))
			tok.size = Vector2(236.0, 72.0)
			tok.pivot_offset = Vector2(118.0, 36.0)
			add_child(tok)
			_ctrl_tokens.append(tok)


# =========================================================================
# HANDCRAFTED OPEN EDITORIAL RULES OVERLAY (Zero AI Gray Card!)
# =========================================================================

func _build_rules_overlay() -> void:
	_rules_root = Control.new()
	_rules_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_root.visible = false
	_rules_root.z_index = 25
	add_child(_rules_root)

	_rules_bg = RulesVeilFx.new()
	_rules_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_root.add_child(_rules_bg)

	var modal_back := _make_return_button()
	modal_back.text = "‹  BACK"
	modal_back.pressed.connect(func(): _close_modal(true))
	_rules_root.add_child(modal_back)

	var title := Label.new()
	title.offset_left = 240.0; title.offset_right = 1040.0
	title.offset_top = 138.0; title.offset_bottom = 206.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "TOURNAMENT RULES"
	SfxtUi.style_label(title, SfxtUi.font_display(), 58, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(title, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.58, 0.0, 58.0, 2.0)
	_rules_root.add_child(title)

	# ROW 0: RACE TO (2, 3, 4, 5) — Open Oversized Metallic Numerals!
	var rk1 := Label.new()
	rk1.offset_left = 260.0; rk1.offset_right = 510.0
	rk1.offset_top = 268.0; rk1.offset_bottom = 324.0
	rk1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rk1.text = "RACE TO WIN"
	SfxtUi.style_label(rk1, SfxtUi.font_display(), 28, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
	_rules_root.add_child(rk1)
	_row_kickers.append(rk1)

	var r_vals := [2, 3, 4, 5]
	for idx in r_vals.size():
		var rv: int = r_vals[idx]
		var cx := 570.0 + float(idx) * 116.0
		var hit := Control.new()
		hit.offset_left = cx - 44.0; hit.offset_right = cx + 44.0
		hit.offset_top = 252.0; hit.offset_bottom = 338.0
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_modal_row = 0
				_on_rounds_selected(rv)
		)
		_rules_root.add_child(hit)

		var num := Label.new()
		num.set_anchors_preset(Control.PRESET_FULL_RECT)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.text = str(rv)
		SfxtUi.style_label(num, SfxtUi.font_impact(), 44, SfxtUi.BONE_DIM, 5, Vector2i(2, 3))
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hit.add_child(num)
		_round_nums.append(num)

		var ul := ColorRect.new()
		ul.offset_left = 14.0; ul.offset_right = 74.0
		ul.offset_top = 78.0; ul.offset_bottom = 82.0
		ul.color = SfxtUi.GOLD_HI
		ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hit.add_child(ul)
		_round_lines.append(ul)

	# ROW 1: BANS PER PLAYER (1, 2, 3, 4) — Open Oversized Metallic Numerals!
	var rk2 := Label.new()
	rk2.offset_left = 260.0; rk2.offset_right = 510.0
	rk2.offset_top = 374.0; rk2.offset_bottom = 430.0
	rk2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rk2.text = "BANS PER SIDE"
	SfxtUi.style_label(rk2, SfxtUi.font_display(), 28, SfxtUi.BONE, 4, Vector2i(2, 2))
	_rules_root.add_child(rk2)
	_row_kickers.append(rk2)

	var b_vals := [1, 2, 3, 4]
	for idx in b_vals.size():
		var bv: int = b_vals[idx]
		var cx := 570.0 + float(idx) * 116.0
		var hit := Control.new()
		hit.offset_left = cx - 44.0; hit.offset_right = cx + 44.0
		hit.offset_top = 358.0; hit.offset_bottom = 444.0
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_modal_row = 1
				_on_bans_selected(bv)
		)
		_rules_root.add_child(hit)

		var num := Label.new()
		num.set_anchors_preset(Control.PRESET_FULL_RECT)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.text = str(bv)
		SfxtUi.style_label(num, SfxtUi.font_impact(), 44, SfxtUi.BONE_DIM, 5, Vector2i(2, 3))
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hit.add_child(num)
		_ban_nums.append(num)

		var ul := ColorRect.new()
		ul.offset_left = 14.0; ul.offset_right = 74.0
		ul.offset_top = 78.0; ul.offset_bottom = 82.0
		ul.color = SfxtUi.CRIMSON_HI
		ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hit.add_child(ul)
		_ban_lines.append(ul)

	# Clean Editorial Gliding Confirm Blade (zero boxed form button!)
	_begin_btn = Button.new()
	_begin_btn.flat = true
	_begin_btn.text = ""
	_begin_btn.offset_left = 440.0; _begin_btn.offset_right = 840.0
	_begin_btn.offset_top = 500.0; _begin_btn.offset_bottom = 562.0
	_begin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		_begin_btn.add_theme_stylebox_override(st, empty)
	_begin_btn.pressed.connect(_on_confirm_rules)
	_begin_btn.mouse_entered.connect(func():
		_modal_row = 2
		_refresh_rules_ui()
	)
	_rules_root.add_child(_begin_btn)

	_begin_lbl = Label.new()
	_begin_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_begin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_begin_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_begin_lbl.text = "BEGIN DRAFT  ›"
	_begin_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_begin_lbl, SfxtUi.font_display(), 36, Color.WHITE, 5, Vector2i(2, 3))
	HudElements.apply_metallic_sheen(_begin_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD, 1.8, 0.62, 0.0, 36.0, 2.0)
	_begin_btn.add_child(_begin_lbl)

	_begin_bar = ColorRect.new()
	_begin_bar.offset_left = 56.0; _begin_bar.offset_right = 344.0
	_begin_bar.offset_top = 54.0; _begin_bar.offset_bottom = 57.0
	_begin_bar.color = SfxtUi.GOLD_HI
	_begin_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_begin_btn.add_child(_begin_bar)


# =========================================================================
# INPUT & SIDE-ASSIGNMENT LOGIC
# =========================================================================

func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_pressed() and not event.is_echo()):
		return
	var is_back := event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause") \
		or (event is InputEventKey and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_BACKSPACE]) \
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK])

	if _modal_open:
		var can_edit := (not GameState.is_online()) or bool(_nm().get("is_host"))
		if is_back:
			get_viewport().set_input_as_handled()
			_close_modal(true)
			return
		if not can_edit:
			return
		if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"p1_jump") or event.is_action_pressed(&"p2_jump"):
			get_viewport().set_input_as_handled()
			_modal_row = (_modal_row - 1 + 3) % 3
			AudioManager.play_sfx(&"ui_move")
			_refresh_rules_ui()
		elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"p1_crouch") or event.is_action_pressed(&"p2_crouch"):
			get_viewport().set_input_as_handled()
			_modal_row = (_modal_row + 1) % 3
			AudioManager.play_sfx(&"ui_move")
			_refresh_rules_ui()
		elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"p1_left") or event.is_action_pressed(&"p2_left"):
			get_viewport().set_input_as_handled()
			if _modal_row == 0:
				_on_rounds_selected(maxi(2, _rounds_target - 1))
			elif _modal_row == 1:
				_on_bans_selected(maxi(1, _bans_per_player - 1))
		elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"p1_right") or event.is_action_pressed(&"p2_right"):
			get_viewport().set_input_as_handled()
			if _modal_row == 0:
				_on_rounds_selected(mini(5, _rounds_target + 1))
			elif _modal_row == 1:
				_on_bans_selected(mini(4, _bans_per_player + 1))
		elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p2_light"):
			get_viewport().set_input_as_handled()
			_on_confirm_rules()
		return

	if GameState.is_online():
		var my_s := clampi(int(_nm().get("local_player_index")) - 1, 0, 1)
		if is_back:
			get_viewport().set_input_as_handled()
			if _online_ready[my_s]:
				_set_online_ready(my_s, false, true)
			else:
				_return_prev()
			return
		if event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p1_heavy") or event.is_action_pressed(&"ui_accept") \
				or GameState.joy_event_matches_action(1, event, &"light"):
			get_viewport().set_input_as_handled()
			_set_online_ready(my_s, not bool(_online_ready[my_s]), true)
		return

	# LOCAL MODE: Both CTRL 1 (WASD/U/Pad 1) & CTRL 2 (Arrows/K/Enter/Pad 2) freely choose P1 OR P2!
	if is_back:
		get_viewport().set_input_as_handled()
		if _ctrl_locked[1]:
			_ctrl_locked[1] = false
			AudioManager.play_sfx(&"ui_back")
			_refresh_split_ui()
		elif _ctrl_locked[0]:
			_ctrl_locked[0] = false
			AudioManager.play_sfx(&"ui_back")
			_refresh_split_ui()
		else:
			_return_prev()
		return

	# CTRL 1 controls (WASD + U/I/Space + Pad 1)
	if event.is_action_pressed(&"p1_left") or GameState.joy_event_matches_action(1, event, &"left"):
		get_viewport().set_input_as_handled()
		_move_ctrl(0, -1)
	elif event.is_action_pressed(&"p1_right") or GameState.joy_event_matches_action(1, event, &"right"):
		get_viewport().set_input_as_handled()
		_move_ctrl(0, 1)
	elif event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p1_heavy") \
			or GameState.joy_event_matches_action(1, event, &"light") \
			or (event is InputEventKey and (event as InputEventKey).keycode == KEY_SPACE):
		get_viewport().set_input_as_handled()
		_toggle_lock_ctrl(0)
	elif event.is_action_pressed(&"p1_seize") or event.is_action_pressed(&"p1_block"):
		if _ctrl_locked[0]:
			get_viewport().set_input_as_handled()
			_ctrl_locked[0] = false
			AudioManager.play_sfx(&"ui_back")
			_refresh_split_ui()

	# CTRL 2 controls (Arrows + K/L/Enter + Pad 2) — CAN CHOOSE P1 OR P2 FREELY!
	if event.is_action_pressed(&"p2_left") or GameState.joy_event_matches_action(2, event, &"left"):
		get_viewport().set_input_as_handled()
		_move_ctrl(1, -1)
	elif event.is_action_pressed(&"p2_right") or GameState.joy_event_matches_action(2, event, &"right"):
		get_viewport().set_input_as_handled()
		_move_ctrl(1, 1)
	elif event.is_action_pressed(&"p2_light") or event.is_action_pressed(&"p2_heavy") \
			or GameState.joy_event_matches_action(2, event, &"light") \
			or (event is InputEventKey and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]):
		get_viewport().set_input_as_handled()
		_toggle_lock_ctrl(1)
	elif event.is_action_pressed(&"p2_seize") or event.is_action_pressed(&"p2_block"):
		if _ctrl_locked[1]:
			get_viewport().set_input_as_handled()
			_ctrl_locked[1] = false
			AudioManager.play_sfx(&"ui_back")
			_refresh_split_ui()


func _move_ctrl(ci: int, dir: int) -> void:
	if _ctrl_locked[ci]:
		return
	var next_p := clampi(int(_ctrl_pos[ci]) + dir, -1, 1)
	if next_p != int(_ctrl_pos[ci]):
		_ctrl_pos[ci] = next_p
		AudioManager.play_sfx(&"ui_move")
		_refresh_split_ui()


func _toggle_lock_ctrl(ci: int) -> void:
	if _ctrl_locked[ci]:
		_ctrl_locked[ci] = false
		AudioManager.play_sfx(&"ui_back")
		_refresh_split_ui()
		return
	var cur_p: int = int(_ctrl_pos[ci])
	if cur_p == 0:
		# Still in center — nudge toward an open side instead of silently failing!
		var other_p: int = int(_ctrl_pos[1 - ci]) if _ctrl_locked[1 - ci] else 0
		_ctrl_pos[ci] = 1 if other_p == -1 else -1
		AudioManager.play_sfx(&"ui_move")
		_refresh_split_ui()
		return
	# Prevent locking the exact same side already locked by the other controller
	if _ctrl_locked[1 - ci] and int(_ctrl_pos[1 - ci]) == cur_p:
		AudioManager.play_sfx(&"ui_back")
		return
	_ctrl_locked[ci] = true
	AudioManager.play_sfx(&"ui_confirm")
	AudioManager.play_sfx(&"hit_heavy", -6.0, 1.18)
	_play_lock_in_fx(ci, cur_p)
	_refresh_split_ui()
	_check_both_ready()


func _play_lock_in_fx(ci: int, side_pos: int) -> void:
	var side_idx := 0 if side_pos == -1 else 1
	if _split_fx != null:
		_split_fx.trigger_side_flash(side_idx)
	if ci >= 0 and ci < _ctrl_tokens.size():
		_ctrl_tokens[ci].trigger_lock_anim(side_pos)
	var st_lbl := _p1_status if side_idx == 0 else _p2_status
	if st_lbl != null:
		st_lbl.pivot_offset = st_lbl.size * 0.5
		st_lbl.scale = Vector2(1.42, 1.42)
		var tw := create_tween()
		tw.tween_property(st_lbl, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_side_clicked(side: int) -> void:
	if GameState.is_online():
		var my_s := clampi(int(_nm().get("local_player_index")) - 1, 0, 1)
		if side == my_s:
			_set_online_ready(my_s, not bool(_online_ready[my_s]), true)
		return
	var want_pos := -1 if side == 0 else 1
	# If a controller is already locked on this side, unlock it; else assign the first unlocked controller here!
	for ci in 2:
		if _ctrl_locked[ci] and int(_ctrl_pos[ci]) == want_pos:
			_ctrl_locked[ci] = false
			AudioManager.play_sfx(&"ui_back")
			_refresh_split_ui()
			return
	var pick_ci := 0 if not _ctrl_locked[0] else (1 if not _ctrl_locked[1] else -1)
	if pick_ci >= 0:
		_ctrl_pos[pick_ci] = want_pos
		_ctrl_locked[pick_ci] = true
		AudioManager.play_sfx(&"ui_confirm")
		AudioManager.play_sfx(&"hit_heavy", -6.0, 1.18)
		_play_lock_in_fx(pick_ci, want_pos)
		_refresh_split_ui()
		_check_both_ready()


func _set_online_ready(side: int, val: bool, send_net: bool) -> void:
	_online_ready[side] = val
	AudioManager.play_sfx(&"ui_confirm" if val else &"ui_back")
	if val and _split_fx != null:
		_split_fx.trigger_side_flash(side)
	if send_net and GameState.is_online():
		_nm().call("send_tournament_event", {"a": "join", "s": side, "v": val})
	_refresh_split_ui()
	_check_both_ready()


func _check_both_ready() -> void:
	if _draft_started:
		return
	if GameState.is_online() and not bool(_nm().get("peer_connected")):
		return
	if _is_side_locked(0) and _is_side_locked(1):
		if GameState.is_online() and bool(_nm().get("is_random_queue_match")):
			# Standard Random Queue Tournament rules: Race to 3, 2 Bans Each (auto-launch draft!)
			_rq_auto_done = true
			_draft_started = true
			_rounds_target = 3
			_bans_per_player = 2
			if bool(_nm().get("is_host")):
				_nm().call("send_tournament_event", {"a": "start_draft", "r": 3, "b": 2})
				GameState.start_tournament_draft(3, 2)
			return
		if not GameState.is_online():
			# Record whether CTRL 1 chose P2 (Right) and CTRL 2 chose P1 (Left)!
			GameState.tournament_swap_controls = (int(_ctrl_pos[0]) == 1)
		_open_modal()


func _open_modal() -> void:
	_modal_open = true
	_modal_row = 0
	_rules_root.visible = true
	_rules_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_rules_root, "modulate:a", 1.0, 0.18)
	_refresh_rules_ui()
	AudioManager.play_sfx(&"special_ready", -2.0)


func _close_modal(send_net: bool) -> void:
	_modal_open = false
	_rules_root.visible = false
	_ctrl_locked = [false, false]
	_online_ready = [false, false]
	if send_net and GameState.is_online():
		_nm().call("send_tournament_event", {"a": "modal_close"})
	_refresh_split_ui()
	AudioManager.play_sfx(&"ui_back")


func _on_rounds_selected(val: int) -> void:
	if GameState.is_online() and not bool(_nm().get("is_host")):
		return
	_rounds_target = clampi(val, 2, 5)
	AudioManager.play_sfx(&"ui_move")
	_refresh_rules_ui()
	if GameState.is_online():
		_nm().call("send_tournament_event", {"a": "cfg", "r": _rounds_target, "b": _bans_per_player})


func _on_bans_selected(val: int) -> void:
	if GameState.is_online() and not bool(_nm().get("is_host")):
		return
	_bans_per_player = clampi(val, 1, 4)
	AudioManager.play_sfx(&"ui_move")
	_refresh_rules_ui()
	if GameState.is_online():
		_nm().call("send_tournament_event", {"a": "cfg", "r": _rounds_target, "b": _bans_per_player})


func _on_confirm_rules() -> void:
	if _draft_started:
		return
	if GameState.is_online() and (not bool(_nm().get("is_host")) or not bool(_nm().get("peer_connected"))):
		return
	_draft_started = true
	AudioManager.play_sfx(&"ui_confirm")
	if GameState.is_online():
		_nm().call("send_tournament_event", {"a": "start_draft", "r": _rounds_target, "b": _bans_per_player})
	GameState.start_tournament_draft(_rounds_target, _bans_per_player)


func _on_remote_tournament_event(evt: Dictionary) -> void:
	var act := String(evt.get("a", ""))
	match act:
		"join":
			_set_online_ready(clampi(int(evt.get("s", 0)), 0, 1), bool(evt.get("v", true)), false)
		"modal_close":
			_close_modal(false)
		"cfg":
			_rounds_target = clampi(int(evt.get("r", 4)), 2, 5)
			_bans_per_player = clampi(int(evt.get("b", 2)), 1, 4)
			AudioManager.play_sfx(&"ui_move")
			_refresh_rules_ui()
		"start_draft":
			if _draft_started:
				return
			_draft_started = true
			_rq_auto_done = true
			_rounds_target = clampi(int(evt.get("r", 4)), 2, 5)
			_bans_per_player = clampi(int(evt.get("b", 2)), 1, 4)
			AudioManager.play_sfx(&"ui_confirm")
			GameState.start_tournament_draft(_rounds_target, _bans_per_player)


func _return_prev() -> void:
	AudioManager.play_sfx(&"ui_back")
	if GameState.is_online():
		_nm().call("disconnect_session", true)
		GameState.start_online_lobby()
	else:
		GameState.go_to_main_menu()


func _refresh_split_ui() -> void:
	var is_on := GameState.is_online()
	var p1_ok := _is_side_locked(0)
	var p2_ok := _is_side_locked(1)
	if is_on:
		var nm: Node = _nm()
		var p1_u := String(nm.call("get_p1_username"))
		var p2_u := String(nm.call("get_p2_username"))
		_p1_name_lbl.text = p1_u
		_p2_name_lbl.text = p2_u
		var my_s := clampi(int(nm.get("local_player_index")) - 1, 0, 1)
		_p1_prompt.text = "PRESS [ENTER / U]" if (my_s == 0 and not p1_ok) else ""
		_p2_prompt.text = "PRESS [ENTER / U]" if (my_s == 1 and not p2_ok) else ""
	else:
		_p1_name_lbl.text = "PLAYER 1"
		_p2_name_lbl.text = "PLAYER 2"
		_p1_prompt.text = ""
		_p2_prompt.text = ""
		for ci in 2:
			if ci < _ctrl_tokens.size():
				_ctrl_tokens[ci].set_state(int(_ctrl_pos[ci]), bool(_ctrl_locked[ci]))

	_p1_status.text = "LOCKED IN" if p1_ok else "OPEN SIDE"
	_p1_status.add_theme_color_override("font_color", SfxtUi.GOLD_HI if p1_ok else SfxtUi.BONE_DIM)
	_p2_status.text = "LOCKED IN" if p2_ok else "OPEN SIDE"
	_p2_status.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if p2_ok else SfxtUi.BONE_DIM)


func _refresh_rules_ui() -> void:
	var can_edit := (not GameState.is_online()) or bool(_nm().get("is_host"))
	_row_kickers[0].add_theme_color_override("font_color", SfxtUi.GOLD_HI if _modal_row == 0 else Color(0.75, 0.74, 0.72))
	_row_kickers[1].add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if _modal_row == 1 else Color(0.75, 0.74, 0.72))

	var r_vals := [2, 3, 4, 5]
	for i in r_vals.size():
		var active: bool = (_rounds_target == r_vals[i])
		var l := _round_nums[i]
		l.add_theme_font_size_override("font_size", 58 if active else 34)
		l.add_theme_color_override("font_color", Color.WHITE if active else Color(0.68, 0.67, 0.64, 0.65))
		if active:
			HudElements.apply_metallic_sheen(l, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.62, 0.0, 58.0, 2.0)
		else:
			l.material = null
		_round_lines[i].visible = active

	var b_vals := [1, 2, 3, 4]
	for i in b_vals.size():
		var active: bool = (_bans_per_player == b_vals[i])
		var l := _ban_nums[i]
		l.add_theme_font_size_override("font_size", 58 if active else 34)
		l.add_theme_color_override("font_color", Color.WHITE if active else Color(0.68, 0.67, 0.64, 0.65))
		if active:
			HudElements.apply_metallic_sheen(l, Color(1.0, 0.94, 0.90), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.6, 0.62, 0.0, 58.0, 2.0)
		else:
			l.material = null
		_ban_lines[i].visible = active

	_begin_btn.disabled = not can_edit
	_begin_lbl.text = "BEGIN DRAFT  ›" if can_edit else "WAITING FOR HOST..."
	_begin_bar.visible = (_modal_row == 2) and can_edit


class CtrlTokenCard extends Control:
	var ctrl_num := 1
	var key_hint := ""
	var side_pos := 0 # -1=P1, 0=Center, +1=P2
	var is_locked := false
	var _t := 0.0
	var _shock := 0.0
	var _sheen := 0.0
	var _title_lbl: Label
	var _sub_lbl: Label

	func _init(p_num: int = 1, p_keys: String = "") -> void:
		ctrl_num = p_num
		key_hint = p_keys
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		_title_lbl = Label.new()
		_title_lbl.offset_left = 54.0; _title_lbl.offset_right = 222.0
		_title_lbl.offset_top = 8.0; _title_lbl.offset_bottom = 42.0
		_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_title_lbl.text = "CTRL %d" % ctrl_num
		_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SfxtUi.style_label(_title_lbl, SfxtUi.font_display(), 26, Color.WHITE, 4, Vector2i(2, 2))
		add_child(_title_lbl)

		_sub_lbl = Label.new()
		_sub_lbl.offset_left = 54.0; _sub_lbl.offset_right = 222.0
		_sub_lbl.offset_top = 42.0; _sub_lbl.offset_bottom = 62.0
		_sub_lbl.text = key_hint
		_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SfxtUi.style_label(_sub_lbl, SfxtUi.font_meta(), 11, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
		add_child(_sub_lbl)

	func set_state(p_pos: int, p_locked: bool) -> void:
		side_pos = p_pos
		is_locked = p_locked
		if _title_lbl != null:
			_title_lbl.text = ("CTRL %d  •  P1" if side_pos == -1 else ("CTRL %d  •  P2" if side_pos == 1 else "CTRL %d")) % ctrl_num
			var accent_col := SfxtUi.GOLD_HI if side_pos == -1 else (SfxtUi.CRIMSON_HI if side_pos == 1 else Color.WHITE)
			_title_lbl.add_theme_color_override("font_color", accent_col if is_locked else Color.WHITE)
		if _sub_lbl != null:
			_sub_lbl.text = "LOCKED IN" if is_locked else key_hint
			_sub_lbl.add_theme_color_override("font_color", (SfxtUi.GOLD_HI if side_pos == -1 else SfxtUi.CRIMSON_HI) if is_locked else SfxtUi.CHROME_HI)
		queue_redraw()

	func trigger_lock_anim(p_pos: int) -> void:
		side_pos = p_pos
		is_locked = true
		_shock = 1.0
		_sheen = 1.0
		scale = Vector2(1.26, 1.26)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if _shock > 0.0:
			_shock = maxf(0.0, _shock - delta * 2.8)
		if _sheen > 0.0:
			_sheen = maxf(0.0, _sheen - delta * 3.4)
		queue_redraw()

	static func _chamfer_poly(rect: Rect2, cut: float) -> PackedVector2Array:
		var x0 := rect.position.x
		var y0 := rect.position.y
		var x1 := rect.end.x
		var y1 := rect.end.y
		return PackedVector2Array([
			Vector2(x0 + cut, y0), Vector2(x1 - cut, y0),
			Vector2(x1, y0 + cut), Vector2(x1, y1 - cut),
			Vector2(x1 - cut, y1), Vector2(x0 + cut, y1),
			Vector2(x0, y1 - cut), Vector2(x0, y0 + cut),
		])

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var acc := SfxtUi.GOLD_HI if side_pos == -1 else (SfxtUi.CRIMSON_HI if side_pos == 1 else SfxtUi.CHROME_HI)
		var dark_fill := Color(0.14, 0.10, 0.03, 0.96) if (is_locked and side_pos == -1) else (Color(0.16, 0.035, 0.045, 0.96) if (is_locked and side_pos == 1) else Color(0.048, 0.054, 0.072, 0.94))

		# Expanding lock-in shockwave outline!
		if _shock > 0.01:
			var grow := (1.0 - _shock) * 26.0
			var sp := _chamfer_poly(Rect2(-grow, -grow * 0.7, w + grow * 2.0, h + grow * 1.4), 12.0)
			sp.append(sp[0])
			draw_polyline(sp, Color(acc.r, acc.g, acc.b, _shock * 0.92), 3.0 * _shock + 1.0, true)

		# Sculpted chamfered dark-steel plate
		var body := _chamfer_poly(Rect2(0.0, 0.0, w, h), 10.0)
		draw_colored_polygon(body, dark_fill)
		# Inner top highlight bevel
		draw_line(Vector2(12.0, 2.0), Vector2(w - 12.0, 2.0), Color(1.0, 1.0, 1.0, 0.22 if is_locked else 0.12), 1.5, true)
		# Left accent blade
		draw_rect(Rect2(0.0, 12.0, 4.0, h - 24.0), acc)
		# Crisp metallic outline
		var ol := body.duplicate()
		ol.append(body[0])
		draw_polyline(ol, acc if is_locked else Color(acc.r, acc.g, acc.b, 0.55), 2.2 if is_locked else 1.4, true)

		# Sweeping diagonal metallic flash on lock-in
		if _sheen > 0.01:
			var prog := 1.0 - _sheen
			var sx := lerpf(-40.0, w + 40.0, prog)
			draw_line(Vector2(sx, 2.0), Vector2(sx - 26.0, h - 2.0), Color(1.0, 0.98, 0.92, _sheen * 0.65), 24.0, true)

		# Geometric Controller D-Pad + Buttons icon on left side (x=26, cy=36)
		var ic := Vector2(28.0, h * 0.5)
		var ic_col := acc if is_locked else SfxtUi.CHROME_HI
		draw_rect(Rect2(ic.x - 10.0, ic.y - 3.0, 20.0, 6.0), ic_col)
		draw_rect(Rect2(ic.x - 3.0, ic.y - 10.0, 6.0, 20.0), ic_col)
		draw_circle(ic + Vector2(0.0, 0.0), 2.2, Color(0.05, 0.055, 0.075))

		# Pulsing directional chevrons outside plate when unlocked so sliding feels super clear!
		if not is_locked:
			var nudge := sin(_t * 5.2) * 3.5
			var chev_a := 0.55 + 0.35 * sin(_t * 5.2)
			var lc := Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, chev_a)
			var rc := Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, chev_a)
			var lx := -14.0 - nudge
			draw_polyline(PackedVector2Array([Vector2(lx + 7.0, h * 0.5 - 8.0), Vector2(lx, h * 0.5), Vector2(lx + 7.0, h * 0.5 + 8.0)]), lc, 2.4, true)
			var rx_c := w + 14.0 + nudge
			draw_polyline(PackedVector2Array([Vector2(rx_c - 7.0, h * 0.5 - 8.0), Vector2(rx_c, h * 0.5), Vector2(rx_c - 7.0, h * 0.5 + 8.0)]), rc, 2.4, true)


class SplitArenaFx extends Control:
	var p1_ready := false
	var p2_ready := false
	var _flash := [0.0, 0.0]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func trigger_side_flash(side: int) -> void:
		if side >= 0 and side <= 1:
			_flash[side] = 1.0
			queue_redraw()

	func tick_fx(delta: float) -> void:
		for s in 2:
			if float(_flash[s]) > 0.0:
				_flash[s] = maxf(0.0, float(_flash[s]) - delta * 3.6)
		queue_redraw()

	func _draw() -> void:
		var w := maxf(size.x, 1280.0)
		var h := maxf(size.y, 720.0)
		var top_x := w * 0.5 + 32.0
		var bot_x := w * 0.5 - 32.0
		var l_col := Color(0.11, 0.085, 0.030, 0.84) if p1_ready else Color(0.025, 0.026, 0.036, 0.88)
		var r_col := Color(0.12, 0.032, 0.038, 0.84) if p2_ready else Color(0.028, 0.022, 0.030, 0.88)
		var l_poly := PackedVector2Array([Vector2(0, 0), Vector2(top_x, 0), Vector2(bot_x, h), Vector2(0, h)])
		var r_poly := PackedVector2Array([Vector2(top_x, 0), Vector2(w, 0), Vector2(w, h), Vector2(bot_x, h)])
		draw_colored_polygon(l_poly, l_col)
		draw_colored_polygon(r_poly, r_col)
		if float(_flash[0]) > 0.01:
			draw_colored_polygon(l_poly, Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, float(_flash[0]) * 0.28))
		if float(_flash[1]) > 0.01:
			draw_colored_polygon(r_poly, Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, float(_flash[1]) * 0.28))
		draw_line(Vector2(top_x - 3.0, 0.0), Vector2(bot_x - 3.0, h), SfxtUi.GOLD_HI if p1_ready else Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.50), 3.0, true)
		draw_line(Vector2(top_x + 3.0, 0.0), Vector2(bot_x + 3.0, h), SfxtUi.CRIMSON_HI if p2_ready else Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.50), 3.0, true)
		draw_line(Vector2(top_x, 0.0), Vector2(bot_x, h), Color(0.015, 0.015, 0.022, 1.0), 4.0, true)


class RulesVeilFx extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := maxf(size.x, 1280.0)
		var h := maxf(size.y, 720.0)
		var cx := w * 0.5
		# Full-bleed smoked-obsidian theatrical veil (NO boxed web rectangle!)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.014, 0.015, 0.022, 0.92))
		# Subtle horizontal tapering gold-to-silver framing rails above & below the open rules canvas
		for sy in [104.0, 646.0]:
			draw_polygon(
				PackedVector2Array([Vector2(cx, sy - 1.2), Vector2(120.0, sy), Vector2(cx, sy + 1.2)]),
				PackedColorArray([SfxtUi.GOLD_HI, Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.0), SfxtUi.GOLD])
			)
			draw_polygon(
				PackedVector2Array([Vector2(cx, sy - 1.2), Vector2(w - 120.0, sy), Vector2(cx, sy + 1.2)]),
				PackedColorArray([SfxtUi.GOLD_HI, Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.0), SfxtUi.CRIMSON])
			)
		# Whisper-thin divider between RACE TO and BANS PER SIDE
		draw_polygon(
			PackedVector2Array([Vector2(cx, 347.0), Vector2(260.0, 348.0), Vector2(cx, 349.0)]),
			PackedColorArray([Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.30), Color(1, 1, 1, 0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.30)])
		)
		draw_polygon(
			PackedVector2Array([Vector2(cx, 347.0), Vector2(w - 260.0, 348.0), Vector2(cx, 349.0)]),
			PackedColorArray([Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.30), Color(1, 1, 1, 0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.30)])
		)

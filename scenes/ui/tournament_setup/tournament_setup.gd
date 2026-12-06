extends Control
## Tournament Mode Setup Screen (Local & Online/LAN Multiplayer)
## Step 1: Dramatic full-screen split assignment (P1 Gold Left vs P2 Crimson Right)
## Step 2: Once BOTH sides enter -> Forged Tournament Rules Modal pops up:
##         - Section 1: Match Length (Race to 2, 3, 4, 5)
##         - Section 2: Bans Per Player (1, 2, 3, 4)

var _joined := [false, false]
var _modal_open := false
var _rounds_target := 4 # 2, 3, 4, 5
var _bans_per_player := 2 # 1, 2, 3, 4
var _modal_row := 0 # 0=rounds, 1=bans, 2=confirm
var _time := 0.0

var _split_fx: SplitArenaFx
var _p1_status: Label
var _p1_prompt: Label
var _p2_status: Label
var _p2_prompt: Label
var _p1_badge: Label
var _p2_badge: Label

var _modal_dim: ColorRect
var _modal_box: Panel
var _round_btns: Array[Button] = []
var _ban_btns: Array[Button] = []
var _summary_lbl: Label
var _start_btn: Button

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
	_build_rules_modal()

	if GameState.is_online():
		_nm().connect(&"tournament_event", _on_remote_tournament_event)
	_refresh_split_ui()
	_refresh_modal_ui()


func _exit_tree() -> void:
	var nm: Node = _nm()
	if nm != null and nm.is_connected(&"tournament_event", _on_remote_tournament_event):
		nm.disconnect(&"tournament_event", _on_remote_tournament_event)


func _process(delta: float) -> void:
	_time += delta
	_split_fx.p1_ready = bool(_joined[0])
	_split_fx.p2_ready = bool(_joined[1])
	_split_fx.queue_redraw()


# =========================================================================
# SPLIT-SCREEN P1 / P2 ASSIGNMENT VIEW
# =========================================================================

func _build_split_screen() -> void:
	# Clean top-left RETURN button
	var ret := Button.new()
	ret.text = "‹  RETURN"
	ret.offset_left = 44.0; ret.offset_right = 166.0
	ret.offset_top = 22.0; ret.offset_bottom = 58.0
	ret.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UiStyle.style_button(ret, 13)
	ret.pressed.connect(_return_prev)
	add_child(ret)

	# Centered top championship header
	var hdr := Label.new()
	hdr.offset_left = 260.0; hdr.offset_right = 1020.0
	hdr.offset_top = 18.0; hdr.offset_bottom = 56.0
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.text = "TOURNAMENT SETUP"
	SfxtUi.style_label(hdr, SfxtUi.font_display(), 38, Color.WHITE, 5, Vector2i(2, 3))
	HudElements.apply_metallic_sheen(hdr, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.4, 0.50, 0.0, 38.0, 2.0)
	add_child(hdr)

	var rules_kicker := Label.new()
	rules_kicker.offset_left = 240.0; rules_kicker.offset_right = 1040.0
	rules_kicker.offset_top = 60.0; rules_kicker.offset_bottom = 82.0
	rules_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_kicker.text = "COMPETITIVE RULES   •   NO GODS   •   NO HOME TURF   •   MUTUAL PAUSE ONLY"
	SfxtUi.style_label(rules_kicker, SfxtUi.font_header(), 12, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	add_child(rules_kicker)

	# Clickable Left Half (P1) & Right Half (P2)
	var p1_hit := Control.new()
	p1_hit.offset_left = 0.0; p1_hit.offset_right = 630.0
	p1_hit.offset_top = 96.0; p1_hit.offset_bottom = 660.0
	p1_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p1_hit.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _modal_open:
			_try_join_side(0)
	)
	add_child(p1_hit)

	var p2_hit := Control.new()
	p2_hit.offset_left = 650.0; p2_hit.offset_right = 1280.0
	p2_hit.offset_top = 96.0; p2_hit.offset_bottom = 660.0
	p2_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p2_hit.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _modal_open:
			_try_join_side(1)
	)
	add_child(p2_hit)

	# Left Half Typography (PLAYER 1 — Molten Gold)
	_p1_badge = Label.new()
	_p1_badge.offset_left = 48.0; _p1_badge.offset_right = 576.0
	_p1_badge.offset_top = 200.0; _p1_badge.offset_bottom = 228.0
	_p1_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p1_badge.text = "SIDE 01  •  FIRST BAN & FIRST PICK"
	SfxtUi.style_label(_p1_badge, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	add_child(_p1_badge)

	var p1_title := Label.new()
	p1_title.offset_left = 48.0; p1_title.offset_right = 576.0
	p1_title.offset_top = 232.0; p1_title.offset_bottom = 336.0
	p1_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_title.text = "PLAYER 1"
	SfxtUi.style_label(p1_title, SfxtUi.font_display(), 78, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(p1_title, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.5, 0.56, 0.0, 78.0, 2.0)
	add_child(p1_title)

	_p1_status = Label.new()
	_p1_status.offset_left = 48.0; _p1_status.offset_right = 576.0
	_p1_status.offset_top = 352.0; _p1_status.offset_bottom = 414.0
	_p1_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p1_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p1_status.pivot_offset = Vector2(264.0, 31.0)
	SfxtUi.style_label(_p1_status, SfxtUi.font_display(), 40, SfxtUi.BONE_DIM, 5, Vector2i(2, 3))
	add_child(_p1_status)

	_p1_prompt = Label.new()
	_p1_prompt.offset_left = 48.0; _p1_prompt.offset_right = 576.0
	_p1_prompt.offset_top = 428.0; _p1_prompt.offset_bottom = 478.0
	_p1_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p1_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SfxtUi.style_label(_p1_prompt, SfxtUi.font_header(), 14, Color(0.92, 0.90, 0.86), 3, Vector2i(1, 2))
	add_child(_p1_prompt)

	# Right Half Typography (PLAYER 2 — Blood Crimson)
	_p2_badge = Label.new()
	_p2_badge.offset_left = 704.0; _p2_badge.offset_right = 1232.0
	_p2_badge.offset_top = 200.0; _p2_badge.offset_bottom = 228.0
	_p2_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p2_badge.text = "SIDE 02  •  SECOND BAN & COUNTER PICK"
	SfxtUi.style_label(_p2_badge, SfxtUi.font_header(), 13, SfxtUi.CRIMSON_HI, 3, Vector2i(1, 1))
	add_child(_p2_badge)

	var p2_title := Label.new()
	p2_title.offset_left = 704.0; p2_title.offset_right = 1232.0
	p2_title.offset_top = 232.0; p2_title.offset_bottom = 336.0
	p2_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_title.text = "PLAYER 2"
	SfxtUi.style_label(p2_title, SfxtUi.font_display(), 78, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(p2_title, Color(1.0, 0.94, 0.90), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.5, 0.56, 0.0, 78.0, 2.0)
	add_child(p2_title)

	_p2_status = Label.new()
	_p2_status.offset_left = 704.0; _p2_status.offset_right = 1232.0
	_p2_status.offset_top = 352.0; _p2_status.offset_bottom = 414.0
	_p2_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p2_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p2_status.pivot_offset = Vector2(264.0, 31.0)
	SfxtUi.style_label(_p2_status, SfxtUi.font_display(), 40, SfxtUi.BONE_DIM, 5, Vector2i(2, 3))
	add_child(_p2_status)

	_p2_prompt = Label.new()
	_p2_prompt.offset_left = 704.0; _p2_prompt.offset_right = 1232.0
	_p2_prompt.offset_top = 428.0; _p2_prompt.offset_bottom = 478.0
	_p2_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p2_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SfxtUi.style_label(_p2_prompt, SfxtUi.font_header(), 14, Color(0.92, 0.90, 0.86), 3, Vector2i(1, 2))
	add_child(_p2_prompt)

	# Towering Center VS emblem
	var vs_lbl := Label.new()
	vs_lbl.offset_left = 560.0; vs_lbl.offset_right = 720.0
	vs_lbl.offset_top = 292.0; vs_lbl.offset_bottom = 398.0
	vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_lbl.text = "VS"
	SfxtUi.style_label(vs_lbl, SfxtUi.font_impact(), 72, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(vs_lbl, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.5, 0.58, 0.0, 72.0, 8.0)
	add_child(vs_lbl)

	var foot := Label.new()
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -36.0; foot.offset_bottom = -10.0
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.text = "BOTH SIDES MUST ENTER TO CONFIGURE ROUNDS & BANS   •   [ESC] BACK"
	SfxtUi.style_label(foot, SfxtUi.font_meta(), 12, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	add_child(foot)


# =========================================================================
# TOURNAMENT RULES MODAL (Section 1: Rounds 2-5, Section 2: Bans 1-4)
# =========================================================================

func _build_rules_modal() -> void:
	_modal_dim = ColorRect.new()
	_modal_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_dim.color = Color(0.012, 0.012, 0.018, 0.80)
	_modal_dim.visible = false
	_modal_dim.z_index = 20
	add_child(_modal_dim)

	_modal_box = Panel.new()
	_modal_box.offset_left = 290.0; _modal_box.offset_right = 990.0
	_modal_box.offset_top = 136.0; _modal_box.offset_bottom = 594.0
	_modal_box.pivot_offset = Vector2(350.0, 229.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.047, 0.060, 0.98)
	sb.border_width_top = 3; sb.border_width_bottom = 2
	sb.border_width_left = 1; sb.border_width_right = 1
	sb.border_color = SfxtUi.GOLD
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	sb.shadow_size = 24
	_modal_box.add_theme_stylebox_override("panel", sb)
	_modal_dim.add_child(_modal_box)

	var mk := Label.new()
	mk.offset_left = 24.0; mk.offset_right = 676.0
	mk.offset_top = 20.0; mk.offset_bottom = 40.0
	mk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mk.text = "BOTH CONTENDERS LOCKED IN"
	SfxtUi.style_label(mk, SfxtUi.font_header(), 12, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	_modal_box.add_child(mk)

	var mt := Label.new()
	mt.offset_left = 24.0; mt.offset_right = 676.0
	mt.offset_top = 40.0; mt.offset_bottom = 90.0
	mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mt.text = "TOURNAMENT RULES"
	SfxtUi.style_label(mt, SfxtUi.font_display(), 44, Color.WHITE, 5, Vector2i(2, 3))
	HudElements.apply_metallic_sheen(mt, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.5, 0.55, 0.0, 44.0, 2.0)
	_modal_box.add_child(mt)

	# SECTION 1: ROUNDS (RACE TO 2, 3, 4, 5)
	var s1 := Label.new()
	s1.offset_left = 40.0; s1.offset_right = 660.0
	s1.offset_top = 112.0; s1.offset_bottom = 136.0
	s1.text = "01   HOW MANY ROUNDS  (RACE TO WIN)"
	SfxtUi.style_label(s1, SfxtUi.font_header(), 13, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	_modal_box.add_child(s1)

	var r_row := HBoxContainer.new()
	r_row.offset_left = 40.0; r_row.offset_right = 660.0
	r_row.offset_top = 144.0; r_row.offset_bottom = 198.0
	r_row.add_theme_constant_override("separation", 10)
	_modal_box.add_child(r_row)

	for r_val in [2, 3, 4, 5]:
		var b := _make_option_btn("RACE TO %d" % r_val)
		b.pressed.connect(_on_rounds_selected.bind(r_val))
		r_row.add_child(b)
		_round_btns.append(b)

	# SECTION 2: BANS PER PLAYER (1, 2, 3, 4)
	var s2 := Label.new()
	s2.offset_left = 40.0; s2.offset_right = 660.0
	s2.offset_top = 222.0; s2.offset_bottom = 246.0
	s2.text = "02   HOW MANY CHAMPION BANS  (PER PLAYER)"
	SfxtUi.style_label(s2, SfxtUi.font_header(), 13, SfxtUi.CHROME_HI, 2, Vector2i(1, 1))
	_modal_box.add_child(s2)

	var b_row := HBoxContainer.new()
	b_row.offset_left = 40.0; b_row.offset_right = 660.0
	b_row.offset_top = 254.0; b_row.offset_bottom = 308.0
	b_row.add_theme_constant_override("separation", 10)
	_modal_box.add_child(b_row)

	for b_val in [1, 2, 3, 4]:
		var b := _make_option_btn("%d BAN%s" % [b_val, "" if b_val == 1 else "S"])
		b.pressed.connect(_on_bans_selected.bind(b_val))
		b_row.add_child(b)
		_ban_btns.append(b)

	_summary_lbl = Label.new()
	_summary_lbl.offset_left = 40.0; _summary_lbl.offset_right = 660.0
	_summary_lbl.offset_top = 326.0; _summary_lbl.offset_bottom = 354.0
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_summary_lbl, SfxtUi.font_meta(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	_modal_box.add_child(_summary_lbl)

	_start_btn = Button.new()
	_start_btn.text = "START BAN / PICK DRAFT"
	_start_btn.offset_left = 140.0; _start_btn.offset_right = 560.0
	_start_btn.offset_top = 368.0; _start_btn.offset_bottom = 426.0
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_btn.add_theme_font_override("font", SfxtUi.font_display())
	_start_btn.add_theme_font_size_override("font_size", 24)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.18, 0.12, 0.04, 0.96)
	csb.border_width_left = 4; csb.border_width_top = 1; csb.border_width_right = 1; csb.border_width_bottom = 1
	csb.border_color = SfxtUi.GOLD_HI
	csb.content_margin_bottom = 3
	var csb_h := csb.duplicate() as StyleBoxFlat
	csb_h.bg_color = Color(0.28, 0.20, 0.06, 1.0)
	_start_btn.add_theme_stylebox_override("normal", csb)
	_start_btn.add_theme_stylebox_override("hover", csb_h)
	_start_btn.add_theme_stylebox_override("focus", csb_h)
	_start_btn.add_theme_stylebox_override("pressed", csb_h)
	_start_btn.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
	_start_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_start_btn.pressed.connect(_on_confirm_rules)
	_modal_box.add_child(_start_btn)


func _make_option_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", SfxtUi.font_display())
	b.add_theme_font_size_override("font_size", 20)
	return b


# =========================================================================
# INPUT & ONLINE SYNC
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
		if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"p1_jump"):
			get_viewport().set_input_as_handled()
			_modal_row = (_modal_row - 1 + 3) % 3
			AudioManager.play_sfx(&"ui_move")
			_refresh_modal_ui()
		elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"p1_crouch"):
			get_viewport().set_input_as_handled()
			_modal_row = (_modal_row + 1) % 3
			AudioManager.play_sfx(&"ui_move")
			_refresh_modal_ui()
		elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"p1_left"):
			get_viewport().set_input_as_handled()
			if _modal_row == 0:
				_on_rounds_selected(maxi(2, _rounds_target - 1))
			elif _modal_row == 1:
				_on_bans_selected(maxi(1, _bans_per_player - 1))
		elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"p1_right"):
			get_viewport().set_input_as_handled()
			if _modal_row == 0:
				_on_rounds_selected(mini(5, _rounds_target + 1))
			elif _modal_row == 1:
				_on_bans_selected(mini(4, _bans_per_player + 1))
		elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p1_heavy"):
			get_viewport().set_input_as_handled()
			_on_confirm_rules()
		return

	if is_back:
		get_viewport().set_input_as_handled()
		if GameState.is_online():
			var my_s := 0 if bool(_nm().get("is_host")) else 1
			if _joined[my_s]:
				_set_side_joined(my_s, false, true)
			else:
				_return_prev()
		elif _joined[1]:
			_set_side_joined(1, false, false)
		elif _joined[0]:
			_set_side_joined(0, false, false)
		else:
			_return_prev()
		return

	if GameState.is_online():
		var my_s := 0 if bool(_nm().get("is_host")) else 1
		if event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p1_heavy") or event.is_action_pressed(&"ui_accept") \
				or GameState.joy_event_matches_action(1, event, &"light"):
			get_viewport().set_input_as_handled()
			_try_join_side(my_s)
		return

	# Local split-screen side assignment: P1 keys join Left, P2 keys join Right!
	var p1_join := event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p1_heavy") \
		or event.is_action_pressed(&"p1_jump") or event.is_action_pressed(&"p1_left") or event.is_action_pressed(&"p1_right") \
		or GameState.joy_event_matches_action(1, event, &"light") \
		or (event is InputEventKey and (event as InputEventKey).keycode == KEY_SPACE)
	var p2_join := event.is_action_pressed(&"p2_light") or event.is_action_pressed(&"p2_heavy") \
		or event.is_action_pressed(&"p2_jump") or event.is_action_pressed(&"p2_left") or event.is_action_pressed(&"p2_right") \
		or GameState.joy_event_matches_action(2, event, &"light") \
		or (event is InputEventKey and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER])

	if p1_join and not _joined[0]:
		get_viewport().set_input_as_handled()
		_set_side_joined(0, true, false)
	elif p2_join and not _joined[1]:
		get_viewport().set_input_as_handled()
		_set_side_joined(1, true, false)


func _try_join_side(side: int) -> void:
	if GameState.is_online():
		var my_s := 0 if bool(_nm().get("is_host")) else 1
		if side != my_s:
			return
		_set_side_joined(my_s, not bool(_joined[my_s]), true)
	else:
		_set_side_joined(side, not bool(_joined[side]), false)


func _set_side_joined(side: int, val: bool, send_net: bool) -> void:
	_joined[side] = val
	AudioManager.play_sfx(&"ui_confirm" if val else &"ui_back")
	if send_net and GameState.is_online():
		_nm().call("send_tournament_event", {"a": "join", "s": side, "v": val})
	_refresh_split_ui()
	var st_lbl := _p1_status if side == 0 else _p2_status
	if val:
		st_lbl.scale = Vector2(1.4, 0.85)
		var tw := create_tween()
		tw.tween_property(st_lbl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _joined[0] and _joined[1]:
		_open_modal()


func _open_modal() -> void:
	_modal_open = true
	_modal_dim.visible = true
	_modal_box.scale = Vector2(0.90, 0.90)
	_modal_box.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_modal_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_modal_box, "modulate:a", 1.0, 0.14)
	_refresh_modal_ui()
	AudioManager.play_sfx(&"special_ready", -2.0)


func _close_modal(send_net: bool) -> void:
	_modal_open = false
	_modal_dim.visible = false
	_joined = [false, false]
	if send_net and GameState.is_online():
		_nm().call("send_tournament_event", {"a": "modal_close"})
	_refresh_split_ui()
	AudioManager.play_sfx(&"ui_back")


func _on_rounds_selected(val: int) -> void:
	if GameState.is_online() and not bool(_nm().get("is_host")):
		return
	_rounds_target = clampi(val, 2, 5)
	AudioManager.play_sfx(&"ui_move")
	_refresh_modal_ui()
	if GameState.is_online():
		_nm().call("send_tournament_event", {"a": "cfg", "r": _rounds_target, "b": _bans_per_player})


func _on_bans_selected(val: int) -> void:
	if GameState.is_online() and not bool(_nm().get("is_host")):
		return
	_bans_per_player = clampi(val, 1, 4)
	AudioManager.play_sfx(&"ui_move")
	_refresh_modal_ui()
	if GameState.is_online():
		_nm().call("send_tournament_event", {"a": "cfg", "r": _rounds_target, "b": _bans_per_player})


func _on_confirm_rules() -> void:
	if GameState.is_online() and not bool(_nm().get("is_host")):
		return
	AudioManager.play_sfx(&"ui_confirm")
	if GameState.is_online():
		_nm().call("send_tournament_event", {"a": "start_draft", "r": _rounds_target, "b": _bans_per_player})
	GameState.start_tournament_draft(_rounds_target, _bans_per_player)


func _on_remote_tournament_event(evt: Dictionary) -> void:
	var act := String(evt.get("a", ""))
	match act:
		"join":
			var s := clampi(int(evt.get("s", 0)), 0, 1)
			var v := bool(evt.get("v", true))
			_set_side_joined(s, v, false)
		"modal_close":
			_close_modal(false)
		"cfg":
			_rounds_target = clampi(int(evt.get("r", 4)), 2, 5)
			_bans_per_player = clampi(int(evt.get("b", 2)), 1, 4)
			AudioManager.play_sfx(&"ui_move")
			_refresh_modal_ui()
		"start_draft":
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
	var is_host: bool = bool(_nm().get("is_host")) if is_on else true
	if _joined[0]:
		_p1_status.text = "LOCKED IN"
		_p1_status.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
		_p1_prompt.text = "READY FOR DRAFT"
	else:
		_p1_status.text = "WAITING..."
		_p1_status.add_theme_color_override("font_color", SfxtUi.BONE_DIM)
		_p1_prompt.text = ("PRESS [U / ENTER] OR CLICK TO ENTER AS HOST" if is_host else "WAITING FOR HOST (P1) TO ENTER...") if is_on else "PRESS [U / WASD / SPACE] OR CLICK TO JOIN P1"

	if _joined[1]:
		_p2_status.text = "LOCKED IN"
		_p2_status.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
		_p2_prompt.text = "READY FOR DRAFT"
	else:
		_p2_status.text = "WAITING..."
		_p2_status.add_theme_color_override("font_color", SfxtUi.BONE_DIM)
		_p2_prompt.text = ("PRESS [U / ENTER] OR CLICK TO ENTER AS CHALLENGER" if not is_host else "WAITING FOR CHALLENGER (P2) TO ENTER...") if is_on else "PRESS [K / ARROWS / ENTER] OR CLICK TO JOIN P2"


func _refresh_modal_ui() -> void:
	var can_edit := (not GameState.is_online()) or bool(_nm().get("is_host"))
	var r_vals := [2, 3, 4, 5]
	for i in _round_btns.size():
		_style_opt(_round_btns[i], _rounds_target == r_vals[i], can_edit)
	var b_vals := [1, 2, 3, 4]
	for i in _ban_btns.size():
		_style_opt(_ban_btns[i], _bans_per_player == b_vals[i], can_edit)
	_summary_lbl.text = "FIRST TO %d WINS   •   %d BAN%s EACH (%d TOTAL BANS)   •   MORTAL ROSTER ONLY" % [
		_rounds_target, _bans_per_player, "" if _bans_per_player == 1 else "S", _bans_per_player * 2
	]
	_start_btn.disabled = not can_edit
	_start_btn.text = "START BAN / PICK DRAFT" if can_edit else "WAITING FOR HOST TO START DRAFT..."


func _style_opt(b: Button, active: bool, enabled: bool) -> void:
	b.disabled = not enabled
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.14, 0.04, 0.98) if active else Color(0.065, 0.068, 0.084, 0.94)
	sb.set_border_width_all(2 if active else 1)
	sb.border_color = SfxtUi.GOLD_HI if active else Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.30)
	sb.content_margin_bottom = 3
	var h := sb.duplicate() as StyleBoxFlat
	h.border_color = SfxtUi.GOLD_HI
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_color", SfxtUi.GOLD_HI if active else SfxtUi.BONE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", SfxtUi.GOLD_HI if active else Color(0.55, 0.54, 0.50))


class SplitArenaFx extends Control:
	var p1_ready := false
	var p2_ready := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := maxf(size.x, 1280.0)
		var h := maxf(size.y, 720.0)
		var top_x := w * 0.5 + 34.0
		var bot_x := w * 0.5 - 34.0

		# Left half (P1 Obsidian-Gold)
		var l_col := Color(0.11, 0.085, 0.030, 0.84) if p1_ready else Color(0.025, 0.026, 0.036, 0.88)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(top_x, 0), Vector2(bot_x, h), Vector2(0, h)]), l_col)
		# Right half (P2 Obsidian-Crimson)
		var r_col := Color(0.12, 0.032, 0.038, 0.84) if p2_ready else Color(0.028, 0.022, 0.030, 0.88)
		draw_colored_polygon(PackedVector2Array([Vector2(top_x, 0), Vector2(w, 0), Vector2(w, h), Vector2(bot_x, h)]), r_col)

		# Diagonal forged chrome-gold/crimson split blade right down the center!
		draw_line(Vector2(top_x - 3.0, 0.0), Vector2(bot_x - 3.0, h), SfxtUi.GOLD_HI if p1_ready else Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.55), 3.0, true)
		draw_line(Vector2(top_x + 3.0, 0.0), Vector2(bot_x + 3.0, h), SfxtUi.CRIMSON_HI if p2_ready else Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.55), 3.0, true)
		draw_line(Vector2(top_x, 0.0), Vector2(bot_x, h), Color(0.015, 0.015, 0.022, 1.0), 4.0, true)

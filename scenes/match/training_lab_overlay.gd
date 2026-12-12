extends Node2D
## AAA Fighting-Game Training Lab Overlay:
## - World-space Hitbox / Hurtbox / Pushbox / Projectile / Invuln debug renderer ([F1])
## - Screen-space Live Frame Data & On-Hit/On-Block Advantage strip ([F2])
## - Screen-space Scrolling Input History tape with frame counts ([F3])
## - Zero runtime overhead outside Training Mode.

var match_ref: Node2D
var show_hitboxes := false
var show_frame_data := true
var show_input_history := true

var _ui_layer: CanvasLayer
var _frame_panel: PanelContainer
var _frame_label: Label
var _history_panel: PanelContainer
var _history_vbox: VBoxContainer

var _input_tape: Array[Dictionary] = [] # [{bits: int, frames: int}]
const MAX_TAPE := 11

var _last_move_name: StringName = &""
var _last_s := 0
var _last_a := 0
var _last_r := 0
var _last_adv_str := "--"
var _last_adv_col := Color(0.88, 0.90, 0.96)
var _last_dmg_str := "--"
var _tracked_serial := -1


func setup(m: Node2D) -> void:
	match_ref = m
	z_index = 40
	if _ui_layer == null:
		_build_ui()


func reset_display() -> void:
	_input_tape.clear()
	_last_move_name = &""
	_last_adv_str = "--"
	_last_dmg_str = "--"
	_tracked_serial = -1
	_rebuild_history_rows()


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 18
	add_child(_ui_layer)

	# Bottom-center Live Frame Data strip
	_frame_panel = PanelContainer.new()
	_frame_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_panel.offset_left = 340.0
	_frame_panel.offset_right = 940.0
	_frame_panel.offset_top = 568.0
	_frame_panel.offset_bottom = 606.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.10, 0.84)
	sb.border_color = Color(0.86, 0.72, 0.34, 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	_frame_panel.add_theme_stylebox_override("panel", sb)
	_frame_label = Label.new()
	_frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_frame_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_frame_label.add_theme_font_size_override("font_size", 12)
	_frame_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	_frame_panel.add_child(_frame_label)
	_ui_layer.add_child(_frame_panel)

	# Left-edge Scrolling Input History tape
	_history_panel = PanelContainer.new()
	_history_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_history_panel.offset_left = 16.0
	_history_panel.offset_right = 152.0
	_history_panel.offset_top = 266.0
	_history_panel.offset_bottom = 560.0
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.04, 0.05, 0.09, 0.72)
	hsb.border_color = Color(0.42, 0.62, 0.84, 0.55)
	hsb.set_border_width_all(1)
	hsb.set_corner_radius_all(4)
	hsb.content_margin_left = 8.0
	hsb.content_margin_right = 8.0
	hsb.content_margin_top = 6.0
	hsb.content_margin_bottom = 6.0
	_history_panel.add_theme_stylebox_override("panel", hsb)
	_history_vbox = VBoxContainer.new()
	_history_vbox.add_theme_constant_override("separation", 3)
	_history_panel.add_child(_history_vbox)
	_ui_layer.add_child(_history_panel)


func record_sim_tick(bits1: int) -> void:
	if match_ref == null or not GameState.is_training():
		return
	# Input history tape
	if _input_tape.is_empty() or int(_input_tape[0]["bits"]) != bits1:
		_input_tape.push_front({"bits": bits1, "frames": 1})
		if _input_tape.size() > MAX_TAPE:
			_input_tape.pop_back()
		_rebuild_history_rows()
	else:
		_input_tape[0]["frames"] = mini(999, int(_input_tape[0]["frames"]) + 1)
		if _history_vbox != null and _history_vbox.get_child_count() > 0:
			var top_lbl := _history_vbox.get_child(0) as Label
			if top_lbl != null:
				top_lbl.text = _format_input_row(bits1, int(_input_tape[0]["frames"]))

	# Live Frame Data tracking for P1
	var f1 := match_ref.get(&"fighter1") as Fighter
	var f2 := match_ref.get(&"fighter2") as Fighter
	if f1 != null and f2 != null:
		if f1.state_machine.state == StateMachine.State.ATTACK and f1.attack_serial != _tracked_serial:
			_tracked_serial = f1.attack_serial
			_last_move_name = f1.attack_name
			_last_s = f1._startup_frames
			_last_a = f1._active_frames
			_last_r = f1._recovery_frames
			_last_adv_str = "WHIFF"
			_last_adv_col = Color(0.75, 0.78, 0.85)
		if _tracked_serial == f1.attack_serial and f1.attack_phase != Fighter.Phase.STARTUP:
			var rem_atk := 0
			if f1.attack_phase == Fighter.Phase.ACTIVE:
				rem_atk = maxi(0, f1._active_frames - f1._phase_frames + f1._recovery_frames)
			elif f1.attack_phase == Fighter.Phase.RECOVERY:
				rem_atk = maxi(0, f1._recovery_frames - f1._phase_frames)
			if f2._blockstun_frames > 0:
				var adv := f2._blockstun_frames - rem_atk
				_last_adv_str = "BLK %+dF" % adv
				_last_adv_col = Color(0.40, 0.96, 0.56) if adv >= 0 else (Color(1.0, 0.84, 0.34) if adv >= -4 else Color(1.0, 0.40, 0.34))
			elif f2.state_machine.state == StateMachine.State.HITSTUN and f2._stun_frames > 0:
				var adv := f2._stun_frames - rem_atk
				_last_adv_str = "HIT %+dF" % adv
				_last_adv_col = Color(0.40, 0.96, 0.56) if adv >= 0 else Color(1.0, 0.78, 0.34)
			elif f2.state_machine.state == StateMachine.State.KNOCKDOWN:
				_last_adv_str = "KNOCKDOWN"
				_last_adv_col = Color(1.0, 0.82, 0.30)
		var g_pct := roundi((f2.guard_health / maxf(f2.guard_max, 1.0)) * 100.0)
		var mv_txt := String(_last_move_name).to_upper() if _last_move_name != &"" else "IDLE"
		_frame_label.text = "%s   |   S:%d  A:%d  R:%d   |   %s   |   DUMMY GUARD: %d%%" % [mv_txt, _last_s, _last_a, _last_r, _last_adv_str, g_pct]
		_frame_label.add_theme_color_override("font_color", _last_adv_col)


func _process(_delta: float) -> void:
	var active := GameState.is_training() and match_ref != null
	visible = active
	if _ui_layer != null:
		_ui_layer.visible = active
	if not active:
		return
	if _frame_panel != null:
		_frame_panel.visible = show_frame_data
	if _history_panel != null:
		_history_panel.visible = show_input_history
	if show_hitboxes:
		queue_redraw()


func _draw() -> void:
	if not show_hitboxes or match_ref == null or not GameState.is_training():
		return
	var f1 := match_ref.get(&"fighter1") as Fighter
	var f2 := match_ref.get(&"fighter2") as Fighter
	for f: Fighter in [f1, f2]:
		if f == null:
			continue
		# Pushbox (Yellow)
		var push_r := Rect2(f.sim_pos.x - Balance.BODY_HALF_WIDTH, f.sim_pos.y - 140.0, Balance.BODY_HALF_WIDTH * 2.0, 140.0)
		draw_rect(push_r, Color(1.0, 0.92, 0.22, 0.10), true)
		draw_rect(push_r, Color(1.0, 0.92, 0.22, 0.65), false, 1.5)
		# Hurtbox (Green, or Cyan if invulnerable, Gold if armored)
		var hurt_r := f.hurtbox.get_rect(f.sim_pos)
		var invuln := (f.wakeup_invuln_frames > 0 or f.evade_invuln_frames > 0 or f.proj_invuln_frames > 0)
		var h_col := Color(0.25, 0.92, 1.0) if invuln else (Color(1.0, 0.84, 0.22) if f.armor_active else Color(0.24, 0.95, 0.44))
		draw_rect(hurt_r, Color(h_col.r, h_col.g, h_col.b, 0.18), true)
		draw_rect(hurt_r, Color(h_col.r, h_col.g, h_col.b, 0.92), false, 2.0)
		# Active Hitbox (Crimson)
		if f.hitbox.active:
			var hit_r := f.hitbox.get_rect(f.sim_pos)
			draw_rect(hit_r, Color(1.0, 0.20, 0.20, 0.30), true)
			draw_rect(hit_r, Color(1.0, 0.25, 0.22, 0.98), false, 2.5)
	# Projectiles (Orange)
	var projs: Array = match_ref.get(&"projectiles") as Array
	for p_var in projs:
		var p: Projectile = p_var as Projectile
		if p != null and p.is_active_combat():
			var pr := p.get_rect()
			draw_rect(pr, Color(1.0, 0.56, 0.14, 0.26), true)
			draw_rect(pr, Color(1.0, 0.62, 0.18, 0.95), false, 2.0)


func _rebuild_history_rows() -> void:
	if _history_vbox == null:
		return
	for ch in _history_vbox.get_children():
		ch.queue_free()
	for entry in _input_tape:
		var lbl := Label.new()
		lbl.text = _format_input_row(int(entry["bits"]), int(entry["frames"]))
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
		_history_vbox.add_child(lbl)


func _format_input_row(bits: int, frames: int) -> String:
	var h := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	var v := int((bits & InputSource.DOWN) != 0) - int((bits & InputSource.UP) != 0)
	var dir_ch := "•"
	if h < 0 and v < 0: dir_ch = "↖"
	elif h > 0 and v < 0: dir_ch = "↗"
	elif h < 0 and v > 0: dir_ch = "↙"
	elif h > 0 and v > 0: dir_ch = "↘"
	elif h < 0: dir_ch = "←"
	elif h > 0: dir_ch = "→"
	elif v < 0: dir_ch = "↑"
	elif v > 0: dir_ch = "↓"
	var btns: PackedStringArray = []
	if (bits & InputSource.LIGHT) != 0: btns.append("L")
	if (bits & InputSource.HEAVY) != 0: btns.append("H")
	if (bits & InputSource.SEIZE) != 0: btns.append("S")
	if (bits & InputSource.ULTIMATE) != 0: btns.append("ULT")
	var btn_str := "+".join(btns) if not btns.is_empty() else "-"
	return "%3dF  %s  %s" % [frames, dir_ch, btn_str]

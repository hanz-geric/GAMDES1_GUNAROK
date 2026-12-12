extends Control
## Modern Full-Bleed SFxT Game Over Screen — matched 1:1 to ResultScreen & VictoryFx's
## forged diagonal blade (668->592), K.O. crest, rival quote, mode-aware run summary, and 3 fitted buttons.

class KoGradeCrest extends Control:
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return
		var c := minf(8.0, minf(w, h) * 0.45)
		var poly := PackedVector2Array([
			Vector2(c, 0.0), Vector2(w - c, 0.0), Vector2(w, c),
			Vector2(w, h - c), Vector2(w - c, h), Vector2(c, h),
			Vector2(0.0, h - c), Vector2(0.0, c),
		])
		draw_polygon(poly, PackedColorArray([
			Color(0.06, 0.025, 0.03, 0.94), Color(0.04, 0.02, 0.025, 0.94), Color(0.04, 0.02, 0.025, 0.94),
			Color(0.02, 0.015, 0.02, 0.96), Color(0.02, 0.015, 0.02, 0.96), Color(0.03, 0.018, 0.024, 0.96),
			Color(0.05, 0.022, 0.028, 0.94), Color(0.06, 0.025, 0.03, 0.94),
		]))
		var closed := poly.duplicate()
		closed.append(poly[0])
		draw_polyline(closed, SfxtUi.CRIMSON_HI, 1.8, true)


class CrimsonBoxBg extends Control:
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.055, 0.028, 0.036, 0.62))
		draw_rect(Rect2(0.0, 0.0, 3.0, h), SfxtUi.CRIMSON_HI)
		draw_line(Vector2(0.0, h - 1.0), Vector2(w, h - 1.0), Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.34), 1.0)


@onready var center_holder: CenterContainer = $Center
@onready var continue_button: Button = $Center/Card/Margin/VBox/ContinueButton

var _rival_port: TextureRect = null
var _buttons: Array[Button] = []
var _breath_time := 0.0


func _ready() -> void:
	center_holder.visible = false

	var vfx := VictoryFx.new()
	vfx.set_anchors_preset(Control.PRESET_FULL_RECT)
	vfx.configure(SfxtUi.CRIMSON, SfxtUi.CRIMSON_DARK, true)
	add_child(vfx)

	var rival: WarriorData = GameState.current_opponent()
	var player_w: WarriorData = GameState.picks[0]

	# 1. Left Full-Bleed Portrait Studio Stage strictly clipped to VictoryFx's (660,0)->(584,720) forged blade!
	var hero_clip := Control.new()
	hero_clip.offset_left = 0.0; hero_clip.offset_top = 0.0
	hero_clip.offset_right = 684.0; hero_clip.offset_bottom = 720.0
	hero_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero_clip)

	var diag_mask := Polygon2D.new()
	diag_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	diag_mask.polygon = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(660.0, 0.0),
		Vector2(584.0, 720.0), Vector2(0.0, 720.0),
	])
	hero_clip.add_child(diag_mask)

	var rival_shadow := TextureRect.new()
	rival_shadow.position = Vector2(-148.0, 44.0)
	rival_shadow.size = Vector2(920.0, 690.0)
	rival_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rival_shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rival_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rival_shadow.modulate = Color(0.015, 0.010, 0.018, 0.86)
	diag_mask.add_child(rival_shadow)

	_rival_port = TextureRect.new()
	_rival_port.position = Vector2(-132.0, 30.0)
	_rival_port.size = Vector2(920.0, 690.0)
	_rival_port.pivot_offset = Vector2(460.0, 345.0)
	_rival_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rival_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rival_port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rival_port.modulate = Color(0.96, 0.78, 0.76, 1.0)
	diag_mask.add_child(_rival_port)

	var tex: Texture2D = null
	if rival != null:
		if rival.cutin_texture != null:
			tex = rival.cutin_texture
		elif rival.sprite_frames != null and rival.sprite_frames.has_animation(&"idle"):
			tex = rival.sprite_frames.get_frame_texture(&"idle", 0)
	if tex != null:
		_rival_port.texture = tex
		rival_shadow.texture = tex

	# Soft bottom studio vignette strictly inside diagonal portrait clip
	var port_vig := Control.new()
	port_vig.position = Vector2(0.0, 520.0)
	port_vig.size = Vector2(664.0, 200.0)
	port_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_vig.draw.connect(func():
		port_vig.draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(664, 0), Vector2(664, 200), Vector2(0, 200)]),
			PackedColorArray([Color(0.015, 0.012, 0.018, 0.0), Color(0.015, 0.012, 0.018, 0.0), Color(0.015, 0.012, 0.018, 0.84), Color(0.015, 0.012, 0.018, 0.84)])
		)
	)
	diag_mask.add_child(port_vig)

	# 2. Subtle background watermark strictly behind RightColumn (680..1244)
	var wm := Label.new()
	wm.offset_left = 674.0; wm.offset_right = 1280.0
	wm.offset_top = 24.0; wm.offset_bottom = 200.0
	wm.text = "FALLEN"
	wm.clip_text = true
	wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(wm, SfxtUi.font_impact(), 144, Color(1.0, 0.30, 0.24, 0.055), 0, Vector2i.ZERO)
	add_child(wm)

	# 3. Modern Right Editorial Column (exact 680..1244, width=564px matching ResultScreen!)
	var col := Control.new()
	col.offset_left = 680.0; col.offset_right = 1244.0
	col.offset_top = 48.0; col.offset_bottom = 672.0
	add_child(col)

	var mode_tag := Label.new()
	mode_tag.offset_left = 0.0; mode_tag.offset_right = 564.0
	mode_tag.offset_top = 8.0; mode_tag.offset_bottom = 30.0
	if GameState.is_god_rush():
		mode_tag.text = "GOD RUSH  •  NO CONTINUES REMAINING"
	elif GameState.is_survival():
		mode_tag.text = "ENDLESS SURVIVAL  •  RUN ENDED"
	else:
		mode_tag.text = "ARCADE LADDER  •  NO CONTINUES REMAINING"
	SfxtUi.style_label(mode_tag, SfxtUi.font_header(), 13, SfxtUi.CRIMSON_HI, 2, Vector2i(1, 1))
	col.add_child(mode_tag)

	var title := Label.new()
	title.offset_left = -4.0; title.offset_right = 568.0
	title.offset_top = 30.0; title.offset_bottom = 126.0
	title.text = "GAME OVER"
	SfxtUi.style_label(title, SfxtUi.font_impact(), 86, Color.WHITE, 6, Vector2i(4, 6))
	HudElements.apply_metallic_sheen(title, Color(1.0, 0.92, 0.88), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.5, 0.58, 0.04, 80.0, 2.0)
	col.add_child(title)

	# Forged crimson editorial underline rule
	var rule_bar := Control.new()
	rule_bar.offset_left = 0.0; rule_bar.offset_right = 564.0
	rule_bar.offset_top = 132.0; rule_bar.offset_bottom = 140.0
	rule_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_bar.draw.connect(func():
		rule_bar.draw_polygon(
			PackedVector2Array([Vector2(0.0, 2.0), Vector2(564.0, 2.0), Vector2(564.0, 4.0), Vector2(0.0, 4.0)]),
			PackedColorArray([SfxtUi.CRIMSON, Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), SfxtUi.CRIMSON])
		)
		rule_bar.draw_rect(Rect2(0.0, 1.0, 110.0, 4.0), SfxtUi.CRIMSON_HI)
	)
	col.add_child(rule_bar)

	# Identity Row: K.O. Crest + Defeating Rival Name & Origin
	var id_row := HBoxContainer.new()
	id_row.offset_left = 0.0; id_row.offset_right = 564.0
	id_row.offset_top = 152.0; id_row.offset_bottom = 228.0
	id_row.add_theme_constant_override("separation", 16)
	col.add_child(id_row)

	var crest_box := Panel.new()
	crest_box.custom_minimum_size = Vector2(72.0, 72.0)
	crest_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crest_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	crest_box.add_child(KoGradeCrest.new())
	var ko_lbl := Label.new()
	ko_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ko_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ko_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ko_lbl.text = "K.O."
	SfxtUi.style_label(ko_lbl, SfxtUi.font_impact(), 26, SfxtUi.CRIMSON_HI, 3, Vector2i(2, 2))
	crest_box.add_child(ko_lbl)
	id_row.add_child(crest_box)

	var meta := VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.alignment = BoxContainer.ALIGNMENT_CENTER
	meta.add_theme_constant_override("separation", 2)
	id_row.add_child(meta)

	var rival_name := rival.display_name.to_upper() if rival != null else "THE PANTHEON"
	var p1_name := player_w.display_name.to_upper() if player_w != null else "CHALLENGER"
	var name_lbl := Label.new()
	name_lbl.text = "VANQUISHED BY %s" % rival_name
	SfxtUi.style_label(name_lbl, SfxtUi.font_display(), 32, SfxtUi.BONE, 4, Vector2i(2, 3))
	SfxtUi.fit_text(name_lbl, name_lbl.text, 470.0, 32, 18)
	meta.add_child(name_lbl)

	var orig_lbl := Label.new()
	if rival != null:
		orig_lbl.text = "%s  •  %s" % [rival.homeland.to_upper(), rival.era.to_upper()]
	else:
		orig_lbl.text = "%s FALLS IN THE ARENA" % p1_name
	SfxtUi.style_label(orig_lbl, SfxtUi.font_header(), 13, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	meta.add_child(orig_lbl)

	# Editorial Crimson Run Summary Card
	var summary := Panel.new()
	summary.offset_left = 0.0; summary.offset_right = 564.0
	summary.offset_top = 248.0; summary.offset_bottom = 376.0
	summary.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	summary.add_child(CrimsonBoxBg.new())
	col.add_child(summary)

	var total_steps := maxi(GameState.ladder_opponents.size(), 1)
	var progress_lbl := Label.new()
	progress_lbl.offset_left = 22.0; progress_lbl.offset_right = 544.0
	progress_lbl.offset_top = 14.0; progress_lbl.offset_bottom = 68.0
	progress_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if GameState.is_survival():
		progress_lbl.text = "%s FELL AT STREAK %d  •  ALL-TIME BEST: %d" % [p1_name, GameState.survival_streak, GameState.survival_best_streak]
	elif GameState.is_god_rush():
		progress_lbl.text = "%s FELL AT GOD %d OF %d AGAINST %s" % [p1_name, GameState.ladder_step + 1, total_steps, rival_name]
	else:
		progress_lbl.text = "%s FELL AT MATCH %d OF %d AGAINST %s" % [p1_name, GameState.ladder_step + 1, total_steps, rival_name]
	SfxtUi.style_label(progress_lbl, SfxtUi.font_display(), 20, SfxtUi.BONE, 3, Vector2i(1, 2))
	summary.add_child(progress_lbl)

	var score_lbl := Label.new()
	score_lbl.offset_left = 22.0; score_lbl.offset_right = 544.0
	score_lbl.offset_top = 74.0; score_lbl.offset_bottom = 116.0
	var hi_txt := "   •   HIGH SCORE: %d" % maxi(GameState.arcade_high_score, GameState.score) if GameState.is_arcade() else ""
	score_lbl.text = "FINAL SCORE:  %d PTS%s" % [GameState.score, hi_txt]
	SfxtUi.style_label(score_lbl, SfxtUi.font_display(), 24, SfxtUi.GOLD_HI, 3, Vector2i(2, 2))
	SfxtUi.fit_text(score_lbl, score_lbl.text, 520.0, 24, 16)
	summary.add_child(score_lbl)

	# Sub-detail motivational / unlocked gods tracker
	var detail_lbl := Label.new()
	detail_lbl.offset_left = 0.0; detail_lbl.offset_right = 564.0
	detail_lbl.offset_top = 398.0; detail_lbl.offset_bottom = 446.0
	detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_lbl.text = "ROUNDS WON THIS RUN: %d   •   GODS UNLOCKED: %d / %d" % [
		GameState.rounds_won_in_run, GameState.unlocked_god_count(), GameState.bosses.size()
	]
	SfxtUi.style_label(detail_lbl, SfxtUi.font_header(), 13, Color(0.84, 0.80, 0.80), 2, Vector2i(1, 1))
	col.add_child(detail_lbl)

	# Live Match Stats Strip matching ResultScreen
	var st: Dictionary = GameState.last_match_stats
	if not st.is_empty():
		var stats_lbl := Label.new()
		stats_lbl.offset_left = 0.0; stats_lbl.offset_right = 564.0
		stats_lbl.offset_top = 524.0; stats_lbl.offset_bottom = 548.0
		stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stats_lbl.text = "DMG %d/%d  •  MAX COMBO %d/%d  •  PARRY %d/%d  •  CRUSH %d/%d" % [
			int(st.get("p1_dmg", 0)), int(st.get("p2_dmg", 0)),
			int(st.get("p1_combo", 0)), int(st.get("p2_combo", 0)),
			int(st.get("p1_parries", 0)), int(st.get("p2_parries", 0)),
			int(st.get("p1_gc", 0)), int(st.get("p2_gc", 0)),
		]
		SfxtUi.style_label(stats_lbl, SfxtUi.font_header(), 11, Color(0.84, 0.90, 0.98), 2, Vector2i(1, 1))
		col.add_child(stats_lbl)

	# 4. Action Buttons Row — 3 cleanly fitted buttons strictly inside 564px!
	var btn_row := HBoxContainer.new()
	btn_row.offset_left = 0.0; btn_row.offset_right = 564.0
	btn_row.offset_top = 550.0; btn_row.offset_bottom = 608.0
	btn_row.add_theme_constant_override("separation", 10)
	col.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.text = "RETRY RUN"
	retry_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_confirm")
		GameState.retry_run()
	)

	var select_btn := Button.new()
	select_btn.text = "CHAR SELECT"
	select_btn.pressed.connect(_on_continue_pressed)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_back")
		GameState.go_to_main_menu()
	)

	_buttons = [retry_btn, select_btn, menu_btn]
	for b in _buttons:
		b.custom_minimum_size = Vector2(0.0, 54.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiStyle.style_button(b, 15)
		b.focus_entered.connect(func(): AudioManager.play_sfx(&"ui_move"))
		btn_row.add_child(b)
	retry_btn.add_theme_color_override("font_color", SfxtUi.GOLD_HI)

	# Entrance impact flash & slide matching ResultScreen
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(0.95, 0.16, 0.14, 0.44)
	add_child(flash)

	_rival_port.position.x = -290.0
	rival_shadow.position.x = -306.0
	_rival_port.modulate.a = 0.0
	rival_shadow.modulate.a = 0.0
	col.position.x = 736.0
	col.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_rival_port, "position:x", -132.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(rival_shadow, "position:x", -148.0, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_rival_port, "modulate:a", 1.0, 0.22)
	tw.parallel().tween_property(rival_shadow, "modulate:a", 0.86, 0.24)
	tw.parallel().tween_property(col, "position:x", 680.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(col, "modulate:a", 1.0, 0.22)

	retry_btn.grab_focus.call_deferred()
	AudioManager.play_sfx(&"lose")


func _process(delta: float) -> void:
	_breath_time += delta
	if _rival_port != null:
		_rival_port.position.y = 30.0 + sin(_breath_time * 1.6) * 3.5


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _buttons.is_empty() or not (event.is_pressed() and not event.is_echo()):
		return
	var cur_i := -1
	var foc := get_viewport().gui_get_focus_owner()
	for i in _buttons.size():
		if _buttons[i] == foc:
			cur_i = i
			break
	if event.is_action_pressed(&"p1_right") or (event is InputEventKey and event.keycode in [KEY_D, KEY_RIGHT]):
		get_viewport().set_input_as_handled()
		_buttons[(cur_i + 1) % _buttons.size()].grab_focus()
	elif event.is_action_pressed(&"p1_left") or (event is InputEventKey and event.keycode in [KEY_A, KEY_LEFT]):
		get_viewport().set_input_as_handled()
		_buttons[(cur_i - 1 + _buttons.size()) % _buttons.size()].grab_focus()
	elif event.is_action_pressed(&"p1_jump") or (event is InputEventKey and event.keycode == KEY_W):
		get_viewport().set_input_as_handled()
		_buttons[0].grab_focus()
	elif event.is_action_pressed(&"p1_crouch") or (event is InputEventKey and event.keycode == KEY_S):
		get_viewport().set_input_as_handled()
		_buttons[_buttons.size() - 1].grab_focus()


func _on_continue_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	GameState.open_character_select()

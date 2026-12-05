extends Control
## AAA Street Fighter x Tekken Full-Screen Battle-Scarred Game Over Screen
## Replaces the old centered PanelContainer popup with a full graphic poster
## featuring the victorious rival's crimson silhouette, shattered backdrop, and forged blades.

@onready var center_holder: CenterContainer = $Center
@onready var continue_button: Button = $Center/Card/Margin/VBox/ContinueButton

var _menu_btn: Button


func _ready() -> void:
	# Hide old centered popup container and build full-screen SFxT Game Over poster
	center_holder.visible = false

	var vfx := VictoryFx.new()
	vfx.set_anchors_preset(Control.PRESET_FULL_RECT)
	vfx.configure(SfxtUi.CRIMSON, SfxtUi.CRIMSON_DARK, true)
	add_child(vfx)

	var rival: WarriorData = GameState.current_opponent()

	# Left looming defeated-by rival portrait clipped strictly along the diagonal divider (ZERO overlap!)
	var hero_clip := Control.new()
	hero_clip.offset_left = 0.0; hero_clip.offset_top = 0.0
	hero_clip.offset_right = 600.0; hero_clip.offset_bottom = 720.0
	hero_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero_clip)

	var diag_mask := Polygon2D.new()
	diag_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	diag_mask.polygon = PackedVector2Array([
		Vector2(0.0, 36.0), Vector2(572.0, 36.0),
		Vector2(508.0, 684.0), Vector2(0.0, 684.0),
	])
	hero_clip.add_child(diag_mask)

	var rival_shadow := TextureRect.new()
	rival_shadow.offset_left = -126.0; rival_shadow.offset_top = 4.0
	rival_shadow.offset_right = 654.0; rival_shadow.offset_bottom = 744.0
	rival_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rival_shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rival_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rival_shadow.modulate = Color(0.015, 0.010, 0.018, 0.88)
	diag_mask.add_child(rival_shadow)

	var rival_port := TextureRect.new()
	rival_port.offset_left = -110.0; rival_port.offset_top = -10.0
	rival_port.offset_right = 670.0; rival_port.offset_bottom = 730.0
	rival_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rival_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rival_port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rival_port.modulate = Color(0.95, 0.72, 0.70, 1.0)
	diag_mask.add_child(rival_port)

	if rival != null:
		rival_port.texture = rival.cutin_texture
		rival_shadow.texture = rival.cutin_texture

	# Top cinema rail header
	var rail_l := Label.new()
	rail_l.offset_left = 48.0; rail_l.offset_top = 7.0
	rail_l.offset_right = 520.0; rail_l.offset_bottom = 29.0
	rail_l.text = "RUN ENDED"
	SfxtUi.style_label(rail_l, SfxtUi.font_header(), 13, SfxtUi.CRIMSON_HI, 2, Vector2i(1, 1))
	add_child(rail_l)

	# Giant background watermark
	var wm := Label.new()
	wm.offset_left = 560.0; wm.offset_right = 1280.0
	wm.offset_top = 48.0; wm.offset_bottom = 224.0
	wm.text = "GAME OVER"
	wm.clip_text = true
	wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(wm, SfxtUi.font_display(), 120, Color(1.0, 0.28, 0.22, 0.07), 0, Vector2i.ZERO)
	add_child(wm)

	# Right editorial column
	var col := Control.new()
	col.offset_left = 612.0; col.offset_top = 60.0
	col.offset_right = 1244.0; col.offset_bottom = 660.0
	add_child(col)

	var tag := Label.new()
	tag.offset_top = 12.0; tag.offset_right = 620.0; tag.offset_bottom = 36.0
	tag.text = "NO CONTINUES REMAINING"
	SfxtUi.style_label(tag, SfxtUi.font_header(), 14, SfxtUi.CRIMSON_HI, 3, Vector2i(1, 1))
	col.add_child(tag)

	var title := Label.new()
	title.offset_top = 34.0; title.offset_right = 620.0; title.offset_bottom = 118.0
	title.text = "GAME OVER"
	SfxtUi.style_label(title, SfxtUi.font_impact(), 82, Color.WHITE, 7, Vector2i(4, 6))
	HudElements.apply_metallic_sheen(title, Color(1.0, 0.92, 0.86), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.5, 0.58, 0.04, 78.0, 2.0)
	col.add_child(title)

	# Clean editorial Run Summary block matching Victory Screen craft
	var summary := Control.new()
	summary.offset_top = 156.0; summary.offset_right = 612.0; summary.offset_bottom = 304.0
	summary.draw.connect(func():
		summary.draw_rect(Rect2(0.0, 0.0, summary.size.x, summary.size.y), Color(0.05, 0.045, 0.06, 0.56))
		summary.draw_rect(Rect2(0.0, 0.0, 3.0, summary.size.y), SfxtUi.CRIMSON)
		summary.draw_line(Vector2(0.0, summary.size.y - 1.0), Vector2(summary.size.x, summary.size.y - 1.0), Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.30), 1.0)
	)
	col.add_child(summary)

	var rival_name := rival.display_name.to_upper() if rival != null else "THE PANTHEON"
	var line := Label.new()
	line.offset_left = 30.0; line.offset_right = 582.0
	line.offset_top = 20.0; line.offset_bottom = 78.0
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.text = "DEFEATED AT MATCH %d OF %d\nFALLING TO %s" % [GameState.ladder_step + 1, GameState.LADDER.size(), rival_name]
	SfxtUi.style_label(line, SfxtUi.font_display(), 22, SfxtUi.BONE, 4, Vector2i(2, 3))
	summary.add_child(line)

	var score := Label.new()
	score.offset_left = 30.0; score.offset_right = 582.0
	score.offset_top = 92.0; score.offset_bottom = 136.0
	score.text = "FINAL SCORE  •  %d PTS" % GameState.score
	SfxtUi.style_label(score, SfxtUi.font_display(), 26, SfxtUi.GOLD_HI, 4, Vector2i(2, 3))
	summary.add_child(score)

	# Action Buttons Row
	var btn_row := HBoxContainer.new()
	btn_row.offset_top = 486.0; btn_row.offset_right = 612.0; btn_row.offset_bottom = 548.0
	btn_row.add_theme_constant_override("separation", 18)
	col.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.custom_minimum_size = Vector2(296.0, 58.0)
	retry_btn.text = "CHARACTER SELECT"
	UiStyle.style_button(retry_btn, 18)
	retry_btn.pressed.connect(_on_continue_pressed)
	retry_btn.focus_entered.connect(func(): AudioManager.play_sfx(&"ui_move"))
	btn_row.add_child(retry_btn)

	_menu_btn = Button.new()
	_menu_btn.custom_minimum_size = Vector2(280.0, 58.0)
	_menu_btn.text = "MAIN MENU"
	UiStyle.style_button(_menu_btn, 18)
	_menu_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_back")
		GameState.go_to_main_menu()
	)
	_menu_btn.focus_entered.connect(func(): AudioManager.play_sfx(&"ui_move"))
	btn_row.add_child(_menu_btn)

	# Entrance impact flash & slide
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(0.95, 0.16, 0.14, 0.50)
	add_child(flash)

	rival_port.position.x = -250.0
	rival_port.modulate.a = 0.0
	col.position.x = 682.0
	col.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(rival_port, "position:x", -110.0, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(rival_port, "modulate:a", 1.0, 0.24)
	tw.parallel().tween_property(col, "position:x", 612.0, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(col, "modulate:a", 1.0, 0.24)

	retry_btn.grab_focus.call_deferred()
	AudioManager.play_sfx(&"lose")


func _on_continue_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	GameState.open_character_select()

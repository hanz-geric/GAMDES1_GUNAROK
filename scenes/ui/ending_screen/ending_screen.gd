extends Control
## AAA Street Fighter x Tekken Champion Ascension & God-Unlock Celebration Screen

@onready var victory_fx: VictoryFx = $VictoryFx
@onready var champ_shadow: TextureRect = $ChampClip/ChampShadow
@onready var champ_portrait: TextureRect = $ChampClip/ChampPortrait
@onready var right_col: Control = $RightColumn
@onready var banner_label: Label = $RightColumn/Banner
@onready var title_label: Label = $RightColumn/Title
@onready var line_label: Label = $RightColumn/Line
@onready var unlock_panel: Panel = $RightColumn/UnlockPanel
@onready var god_portrait: TextureRect = $RightColumn/UnlockPanel/UnlockHBox/GodPortrait
@onready var god_unlock_text: Label = $RightColumn/UnlockPanel/UnlockHBox/GodUnlockText
@onready var score_label: Label = $RightColumn/Score
@onready var continue_button: Button = $RightColumn/ContinueButton
@onready var flash_overlay: ColorRect = $FlashOverlay


func _ready() -> void:
	unlock_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var ubg := Control.new()
	ubg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ubg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ubg.draw.connect(func():
		ubg.draw_rect(Rect2(0.0, 0.0, ubg.size.x, ubg.size.y), Color(0.05, 0.055, 0.075, 0.65))
		ubg.draw_rect(Rect2(0.0, 0.0, 3.0, ubg.size.y), SfxtUi.GOLD)
		ubg.draw_line(Vector2(0.0, 0.0), Vector2(ubg.size.x, 0.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.35), 1.0)
		ubg.draw_line(Vector2(0.0, ubg.size.y - 1.0), Vector2(ubg.size.x, ubg.size.y - 1.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.35), 1.0)
	)
	unlock_panel.add_child(ubg)
	unlock_panel.move_child(ubg, 0)

	var wm := Label.new()
	wm.offset_left = 674.0; wm.offset_right = 1280.0
	wm.offset_top = 46.0; wm.offset_bottom = 220.0
	wm.text = "CHAMPION"
	wm.clip_text = true
	wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(wm, SfxtUi.font_display(), 126, Color(1.0, 0.94, 0.72, 0.06), 0, Vector2i.ZERO)
	add_child(wm)
	move_child(wm, victory_fx.get_index() + 1)

	var rail_l := Label.new()
	rail_l.offset_left = 48.0; rail_l.offset_top = 7.0
	rail_l.offset_right = 520.0; rail_l.offset_bottom = 29.0
	rail_l.visible = false
	rail_l.text = "CHAMPION ASCENSION"
	SfxtUi.style_label(rail_l, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	add_child(rail_l)

	SfxtUi.style_label(title_label, SfxtUi.font_impact(), 56, Color.WHITE, 6, Vector2i(4, 5))
	HudElements.apply_metallic_sheen(title_label, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.62, 0.0, 56.0, 2.0)
	SfxtUi.style_label(line_label, SfxtUi.font_header(), 16, SfxtUi.BONE, 3, Vector2i(1, 2))
	SfxtUi.style_label(god_unlock_text, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 2))
	SfxtUi.style_label(score_label, SfxtUi.font_display(), 28, SfxtUi.GOLD_HI, 4, Vector2i(2, 3))

	var champion: WarriorData = GameState.picks[0]
	var defeated_god: WarriorData = GameState.last_result.get("defeated_god")
	var newly_unlocked: bool = bool(GameState.last_result.get("newly_unlocked_god", false))
	var god_name := defeated_god.display_name if defeated_god != null else "THE GODS"

	var champ_name := champion.display_name if champion != null else "A Mortal Champion"
	var champ_home := champion.homeland if champion != null else "History"
	if banner_label != null:
		banner_label.text = "GOD SLAYER   /   GOD RUSH CHAMPION" if GameState.is_god_rush() else "GOD SLAYER   /   ARCADE CHAMPION"
	SfxtUi.fit_text(title_label, "%s HAS FALLEN" % god_name.to_upper(), 560.0, 52, 26)
	line_label.text = "The gods said no mortal could stand against %s.\n%s of %s has proven them wrong." % [
		god_name, champ_name, champ_home
	]
	score_label.text = "FINAL SCORE  •  %d" % GameState.score

	if champion != null:
		victory_fx.configure(SfxtUi.GOLD, champion.primary_color, false)
		if champion.cutin_texture != null:
			champ_portrait.texture = champion.cutin_texture
		elif champion.sprite_frames != null and champion.sprite_frames.has_animation(&"idle"):
			champ_portrait.texture = champion.sprite_frames.get_frame_texture(&"idle", 0)
		champ_shadow.texture = champ_portrait.texture
		champ_shadow.modulate = Color(0.015, 0.015, 0.025, 0.84)

	if defeated_god != null:
		unlock_panel.visible = true
		if defeated_god.cutin_texture != null:
			god_portrait.texture = defeated_god.cutin_texture
		elif defeated_god.sprite_frames != null and defeated_god.sprite_frames.has_animation(&"idle"):
			god_portrait.texture = defeated_god.sprite_frames.get_frame_texture(&"idle", 0)
		if newly_unlocked:
			god_unlock_text.text = "★ NEW MYTHIC GOD UNLOCKED ★\n%s IS NOW PLAYABLE IN VERSUS, TAG & TRAINING!" % defeated_god.display_name.to_upper()
		else:
			god_unlock_text.text = "PANTHEON CONQUERED\n%d / %d MYTHIC GODS UNLOCKED" % [GameState.unlocked_god_count(), GameState.bosses.size()]

	continue_button.offset_right = 272.0
	UiStyle.style_button(continue_button, 17)
	continue_button.pressed.connect(_on_continue_pressed)

	var menu_button := Button.new()
	menu_button.text = "MAIN MENU"
	menu_button.offset_left = 290.0
	menu_button.offset_top = 516.0
	menu_button.offset_right = 564.0
	menu_button.offset_bottom = 572.0
	UiStyle.style_button(menu_button, 17)
	menu_button.pressed.connect(_on_menu_pressed)
	right_col.add_child(menu_button)

	continue_button.grab_focus.call_deferred()
	AudioManager.play_sfx(&"win")

	# True full-height diagonal Polygon2D clip + FULL-BLEED portrait photo!
	var champ_clip := champ_portrait.get_parent() as Control
	if champ_clip != null:
		champ_clip.offset_left = 0.0; champ_clip.offset_top = 0.0
		champ_clip.offset_right = 684.0; champ_clip.offset_bottom = 720.0
		champ_clip.clip_contents = false
		var dmask := Polygon2D.new()
		dmask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		dmask.polygon = PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(660.0, 0.0),
			Vector2(584.0, 720.0), Vector2(0.0, 720.0),
		])
		champ_clip.add_child(dmask)
		champ_shadow.reparent(dmask, false)
		champ_portrait.reparent(dmask, false)
		champ_shadow.set_anchors_preset(Control.PRESET_TOP_LEFT)
		champ_shadow.position = Vector2(-132.0, 14.0)
		champ_shadow.size = Vector2(820.0, 720.0)
		champ_shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		champ_portrait.set_anchors_preset(Control.PRESET_TOP_LEFT)
		champ_portrait.position = Vector2(-115.0, 0.0)
		champ_portrait.size = Vector2(820.0, 720.0)
		champ_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

	var target_px := -115.0
	var target_sx := -132.0

	champ_portrait.position.x = target_px - 150.0
	champ_shadow.position.x = target_sx - 150.0
	champ_portrait.modulate.a = 0.0
	champ_shadow.modulate.a = 0.0
	right_col.offset_left = 680.0; right_col.offset_right = 1244.0
	for child in right_col.get_children():
		if child is Control:
			(child as Control).offset_right = minf((child as Control).offset_right, 564.0)
	right_col.position.x = 736.0
	right_col.modulate.a = 0.0
	flash_overlay.color = Color(1.0, 0.96, 0.82, 0.55)
	var tw := create_tween()
	tw.tween_property(flash_overlay, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(champ_portrait, "position:x", target_px, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(champ_shadow, "position:x", target_sx, 0.36).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(champ_portrait, "modulate:a", 1.0, 0.22)
	tw.parallel().tween_property(champ_shadow, "modulate:a", 0.84, 0.24)
	tw.parallel().tween_property(right_col, "position:x", 680.0, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(right_col, "modulate:a", 1.0, 0.24)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_menu_pressed()


func _on_continue_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	GameState.open_character_select()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	GameState.go_to_main_menu()

extends Control
## Handcrafted Editorial Arcade Champion & God-Unlock Celebration Screen:
## Cinema letterbox framing, stark ink-silhouette champion portrait, open editorial copy,
## hard-edged forged-bronze God Unlock showcase, and zero neon AI dashboard cards!

@onready var victory_fx: VictoryFx = $VictoryFx
@onready var champ_shadow: TextureRect = $ChampClip/ChampShadow
@onready var champ_portrait: TextureRect = $ChampClip/ChampPortrait
@onready var right_col: Control = $RightColumn
@onready var title_label: Label = $RightColumn/Title
@onready var line_label: Label = $RightColumn/Line
@onready var unlock_panel: Panel = $RightColumn/UnlockPanel
@onready var god_portrait: TextureRect = $RightColumn/UnlockPanel/UnlockHBox/GodPortrait
@onready var god_unlock_text: Label = $RightColumn/UnlockPanel/UnlockHBox/GodUnlockText
@onready var score_label: Label = $RightColumn/Score
@onready var continue_button: Button = $RightColumn/ContinueButton
@onready var flash_overlay: ColorRect = $FlashOverlay


func _ready() -> void:
	unlock_panel.add_theme_stylebox_override("panel", UiStyle.make_plate_stylebox(Color(0.90, 0.68, 0.24), 0.94, 18.0, 10.0))

	var rail_l := Label.new()
	rail_l.offset_left = 26.0
	rail_l.offset_top = 8.0
	rail_l.offset_right = 460.0
	rail_l.offset_bottom = 30.0
	rail_l.text = "GUNAROK   //   CHAMPION ASCENSION"
	HudElements.apply_aaa_style(rail_l, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
	rail_l.add_theme_color_override("font_color", Color(0.86, 0.72, 0.38, 0.82))
	add_child(rail_l)

	HudElements.apply_aaa_style(title_label, HudElements.kinetic_display(), 38, 6, Vector2(3, 4))
	HudElements.apply_aaa_style(line_label, HudElements.studio_caps(), 14, 3, Vector2(1, 1))
	HudElements.apply_aaa_style(god_unlock_text, HudElements.kinetic_name(), 14, 4, Vector2(1, 2))
	HudElements.apply_aaa_style(score_label, HudElements.kinetic_name(), 20, 4, Vector2(2, 2))

	var champion: WarriorData = GameState.picks[0]
	var defeated_god: WarriorData = GameState.last_result.get("defeated_god")
	var newly_unlocked: bool = bool(GameState.last_result.get("newly_unlocked_god", false))
	var god_name := defeated_god.display_name if defeated_god != null else "THE GODS"

	title_label.text = "%s HAS FALLEN" % god_name.to_upper()
	line_label.text = "The gods said no mortal could stand against %s.\n%s of %s has proven them wrong." % [
		god_name, champion.display_name, champion.homeland
	]
	score_label.text = "FINAL SCORE   %d" % GameState.score

	if champion != null:
		victory_fx.configure(Color(0.84, 0.66, 0.30), champion.primary_color, false)
		if champion.cutin_texture != null:
			champ_portrait.texture = champion.cutin_texture
		elif champion.sprite_frames != null and champion.sprite_frames.has_animation(&"idle"):
			champ_portrait.texture = champion.sprite_frames.get_frame_texture(&"idle", 0)
		champ_shadow.texture = champ_portrait.texture
		champ_shadow.modulate = Color(0.02, 0.02, 0.03, 0.78)

	if defeated_god != null:
		unlock_panel.visible = true
		if defeated_god.cutin_texture != null:
			god_portrait.texture = defeated_god.cutin_texture
		elif defeated_god.sprite_frames != null and defeated_god.sprite_frames.has_animation(&"idle"):
			god_portrait.texture = defeated_god.sprite_frames.get_frame_texture(&"idle", 0)
		if newly_unlocked:
			god_unlock_text.text = "NEW GOD UNLOCKED\n%s IS NOW PLAYABLE IN ARCADE & VERSUS." % defeated_god.display_name.to_upper()
		else:
			god_unlock_text.text = "PANTHEON CONQUERED\n%d / %d GODS UNLOCKED" % [GameState.unlocked_god_count(), GameState.bosses.size()]

	UiStyle.style_button(continue_button, 18)
	continue_button.pressed.connect(_on_continue_pressed)
	continue_button.grab_focus.call_deferred()
	AudioManager.play_sfx(&"win")

	var target_px := -160.0
	var target_sx := -174.0
	if champion != null and champion.id == &"lapu_lapu":
		target_px = -212.0
		target_sx = -226.0
		champ_portrait.offset_top = -98.0
		champ_portrait.offset_bottom = 658.0
		champ_portrait.offset_right = 846.0
		champ_shadow.offset_top = -86.0
		champ_shadow.offset_bottom = 670.0
		champ_shadow.offset_right = 832.0

	champ_portrait.position.x = target_px - 170.0
	champ_shadow.position.x = target_sx - 170.0
	champ_portrait.modulate.a = 0.0
	champ_shadow.modulate.a = 0.0
	right_col.position.x = 672.0
	right_col.modulate.a = 0.0
	flash_overlay.color.a = 0.50
	var tw := create_tween()
	tw.tween_property(flash_overlay, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(champ_portrait, "position:x", target_px, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(champ_shadow, "position:x", target_sx, 0.38).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(champ_portrait, "modulate:a", 1.0, 0.24)
	tw.parallel().tween_property(champ_shadow, "modulate:a", 0.78, 0.26)
	tw.parallel().tween_property(right_col, "position:x", 612.0, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(right_col, "modulate:a", 1.0, 0.26)


func _on_continue_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	GameState.open_character_select()

extends Control
## Handcrafted Editorial Arcade Match Result / Win Screen (Samurai Shodown / SF3 / Tekken 8):
## Matte cinema letterbox framing, full-bleed champion portrait with stark ink silhouette,
## open editorial typography, geometric stamped Grade Seal, left-bordered quote block,
## and forged-iron arcade buttons — zero rounded AI dashboard cards or neon slop!

signal next_chosen
signal retry_chosen
signal quit_chosen

const VICTORY_QUOTES := {
	&"leonidas": "\"Come back with your shield — or on it.\"",
	&"julius_caesar": "\"Veni. Vidi. Vici. Rome answers to no rival.\"",
	&"ragnar": "\"Valhalla awaits the worthy — today is not my day.\"",
	&"musashi": "\"Two blades. Zero hesitation. The Way is clear.\"",
	&"lapu_lapu": "\"Mactan will never bow to any invader.\"",
	&"simo_hayha": "\"You never even saw the snow move.\"",
	&"nai_khanom_tom": "\"Eight limbs strike truer than any forged steel.\"",
	&"crazy_horse": "\"The wind cannot be caged — nor defeated.\"",
	&"zeus": "\"Kneel before Olympus. Thunder answers no mortal.\"",
	&"thor": "\"Mjolnir shatters all who stand before Asgard.\"",
	&"susanoo": "\"The tempest devours every challenger of the sea.\"",
	&"anubis": "\"Your heart has been weighed — and found wanting.\"",
}

var _outcome: StringName = &""
var _target_portrait_x := -160.0
var _target_shadow_x := -174.0

@onready var victory_fx: VictoryFx = $VictoryFx
@onready var hero_shadow: TextureRect = $HeroClip/HeroShadow
@onready var hero_portrait: TextureRect = $HeroClip/HeroPortrait
@onready var right_col: Control = $RightColumn
@onready var mode_tag: Label = $RightColumn/ModeTag
@onready var title_label: Label = $RightColumn/Title
@onready var rank_panel: Panel = $RightColumn/IdentityRow/RankPanel
@onready var rank_badge: Label = $RightColumn/IdentityRow/RankPanel/RankBadge
@onready var hero_name: Label = $RightColumn/IdentityRow/HeroMeta/HeroName
@onready var hero_origin: Label = $RightColumn/IdentityRow/HeroMeta/HeroOrigin
@onready var quote_box: Panel = $RightColumn/QuoteBox
@onready var hero_quote: Label = $RightColumn/QuoteBox/HeroQuote
@onready var subtitle_label: Label = $RightColumn/Subtitle
@onready var detail_label: Label = $RightColumn/Detail
@onready var next_rival_panel: Panel = $RightColumn/NextRivalPanel
@onready var next_portrait: TextureRect = $RightColumn/NextRivalPanel/NextHBox/NextPortrait
@onready var next_info: Label = $RightColumn/NextRivalPanel/NextHBox/NextInfo
@onready var primary_button: Button = $RightColumn/Buttons/PrimaryButton
@onready var secondary_button: Button = $RightColumn/Buttons/SecondaryButton
@onready var flash_overlay: ColorRect = $FlashOverlay


func _ready() -> void:
	next_chosen.connect(GameState.on_next_chosen)
	retry_chosen.connect(GameState.on_retry_chosen)
	quit_chosen.connect(GameState.on_quit_chosen)

	# Hard-edged forged-iron & bronze editorial accents (zero rounded corners!)
	var seal_sb := StyleBoxFlat.new()
	seal_sb.bg_color = Color(0.46, 0.10, 0.09, 0.96)
	seal_sb.border_color = Color(0.86, 0.68, 0.32, 1.0)
	seal_sb.set_border_width_all(2)
	rank_panel.add_theme_stylebox_override("panel", seal_sb)

	var quote_sb := StyleBoxFlat.new()
	quote_sb.bg_color = Color(0.09, 0.085, 0.095, 0.84)
	quote_sb.border_color = Color(0.79, 0.62, 0.30, 0.95)
	quote_sb.border_width_left = 4
	quote_box.add_theme_stylebox_override("panel", quote_sb)

	var next_sb := StyleBoxFlat.new()
	next_sb.bg_color = Color(0.09, 0.085, 0.095, 0.92)
	next_sb.border_color = Color(0.62, 0.48, 0.24, 0.90)
	next_sb.set_border_width_all(1)
	next_sb.border_width_left = 4
	next_rival_panel.add_theme_stylebox_override("panel", next_sb)

	for button: Button in [primary_button, secondary_button]:
		UiStyle.style_button(button, 20)
	primary_button.pressed.connect(_on_primary_pressed)
	secondary_button.pressed.connect(_on_secondary_pressed)
	primary_button.focus_entered.connect(_on_focus_changed)
	secondary_button.focus_entered.connect(_on_focus_changed)
	_show(GameState.last_result)
	_play_entrance_anim()
	primary_button.grab_focus.call_deferred()


func _set_portrait(rect: TextureRect, warrior: WarriorData) -> void:
	if warrior == null:
		rect.texture = null
		return
	if warrior.cutin_texture != null:
		rect.texture = warrior.cutin_texture
	elif warrior.sprite_frames != null and warrior.sprite_frames.has_animation(&"idle"):
		rect.texture = warrior.sprite_frames.get_frame_texture(&"idle", 0)
	else:
		rect.texture = null


func _show(result: Dictionary) -> void:
	_outcome = result.get("outcome", &"")
	var p1: WarriorData = GameState.picks[0]
	var opp: WarriorData = GameState.current_opponent()
	var featured: WarriorData = p1
	var accent := Color(0.82, 0.64, 0.30)
	var is_defeat := false
	next_rival_panel.visible = false
	rank_panel.visible = false

	match _outcome:
		&"win":
			featured = p1
			accent = p1.accent_color
			mode_tag.text = "ARCADE LADDER   /   MATCH %d OF %d CLEARED" % [GameState.ladder_step + 1, GameState.LADDER.size()]
			title_label.text = "VICTORY"
			title_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
			var perfect: bool = bool(result.get("perfect", false))
			var gained: int = int(result.get("gained", 0))
			rank_badge.text = "S+" if perfect else ("S" if gained >= 2400 else "A")
			rank_panel.visible = true
			subtitle_label.text = "+%d PTS   /   TOTAL SCORE  %d" % [gained, GameState.score]
			detail_label.text = "%s defeated %s." % [p1.display_name, opp.display_name]
			var next_rival: WarriorData = result.get("next")
			if next_rival != null:
				next_rival_panel.visible = true
				_set_portrait(next_portrait, next_rival)
				var boss_tag := "FINAL GOD BOSS\n" if next_rival.is_boss else "NEXT CHALLENGER\n"
				next_info.text = "%s%s  —  %s" % [boss_tag, next_rival.display_name.to_upper(), next_rival.homeland]
			primary_button.text = "NEXT MATCH"
			secondary_button.text = "QUIT RUN"
			AudioManager.play_sfx(&"win")
		&"lose":
			featured = opp
			accent = Color(0.82, 0.24, 0.20)
			is_defeat = true
			mode_tag.text = "ARCADE LADDER   /   MATCH %d OF %d" % [GameState.ladder_step + 1, GameState.LADDER.size()]
			title_label.text = "DEFEAT"
			title_label.add_theme_color_override("font_color", Color(0.88, 0.26, 0.22))
			subtitle_label.text = "%s falls to %s" % [p1.display_name, opp.display_name]
			if GameState.continues > 0:
				detail_label.text = "Continues remaining: %d. Step back into the arena." % GameState.continues
				primary_button.text = "RETRY (%d LEFT)" % GameState.continues
			else:
				detail_label.text = "No continues remaining."
				primary_button.text = "CONTINUE"
			secondary_button.text = "QUIT RUN"
			AudioManager.play_sfx(&"lose")
		&"versus":
			var winner: int = int(result.get("winner", 1))
			var champion: WarriorData = GameState.picks[winner - 1]
			featured = champion
			accent = champion.accent_color
			mode_tag.text = "VERSUS   /   %s" % GameState.stage_name(GameState.current_stage()).to_upper()
			title_label.text = "PLAYER %d WINS" % winner
			title_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
			var perfect: bool = bool(result.get("perfect", false))
			rank_badge.text = "S+" if perfect else "WIN"
			rank_badge.add_theme_font_size_override("font_size", 34 if perfect else 24)
			rank_panel.visible = true
			subtitle_label.text = "PERFECT VICTORY" if perfect else "CHAMPION OF THE ARENA"
			detail_label.text = "Signature Ultimate: %s" % champion.special_name
			primary_button.text = "REMATCH"
			secondary_button.text = "CHARACTER SELECT"
			AudioManager.play_sfx(&"win")
		_:
			featured = p1
			mode_tag.text = "VERSUS"
			title_label.text = "NO CONTEST"
			subtitle_label.text = "Three draws — no victor declared."
			detail_label.text = ""
			primary_button.text = "REMATCH"
			secondary_button.text = "CHARACTER SELECT"
			AudioManager.play_sfx(&"lose")

	_set_portrait(hero_portrait, featured)
	hero_shadow.texture = hero_portrait.texture
	# Stark graphic ink-black offset silhouette (no muddy neon shadow!)
	hero_shadow.modulate = Color(0.02, 0.02, 0.03, 0.78)

	# Auto-compensate portraits with larger top headroom (e.g. Lapu-Lapu's cutin) so every
	# champion's head rides high & proud while staying anchored flush to the bottom cinema bar!
	if featured != null and featured.id == &"lapu_lapu":
		_target_portrait_x = -212.0
		_target_shadow_x = -226.0
		hero_portrait.offset_top = -98.0
		hero_portrait.offset_bottom = 658.0
		hero_portrait.offset_right = 846.0
		hero_shadow.offset_top = -86.0
		hero_shadow.offset_bottom = 670.0
		hero_shadow.offset_right = 832.0
	else:
		_target_portrait_x = -160.0
		_target_shadow_x = -174.0

	if featured != null:
		hero_name.text = featured.display_name.to_upper()
		hero_origin.text = "%s   /   %s" % [featured.homeland.to_upper(), featured.era]
		hero_quote.text = String(VICTORY_QUOTES.get(featured.id, "\"Victory belongs to the bold.\""))
		victory_fx.configure(accent, featured.primary_color, is_defeat)


func _play_entrance_anim() -> void:
	hero_portrait.position.x = _target_portrait_x - 170.0
	hero_shadow.position.x = _target_shadow_x - 170.0
	hero_portrait.modulate.a = 0.0
	hero_shadow.modulate.a = 0.0
	right_col.position.x = 672.0
	right_col.modulate.a = 0.0
	rank_badge.scale = Vector2(2.0, 2.0)
	rank_badge.modulate.a = 0.0
	flash_overlay.color.a = 0.45

	var tw := create_tween()
	tw.tween_property(flash_overlay, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_portrait, "position:x", _target_portrait_x, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_shadow, "position:x", _target_shadow_x, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_portrait, "modulate:a", 1.0, 0.22)
	tw.parallel().tween_property(hero_shadow, "modulate:a", 0.78, 0.24)
	tw.parallel().tween_property(right_col, "position:x", 612.0, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(right_col, "modulate:a", 1.0, 0.24)
	tw.tween_property(rank_badge, "modulate:a", 1.0, 0.06)
	tw.parallel().tween_property(rank_badge, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_focus_changed() -> void:
	AudioManager.play_sfx(&"ui_move")


func _on_primary_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	if _outcome == &"lose":
		retry_chosen.emit()
	else:
		next_chosen.emit()


func _on_secondary_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	quit_chosen.emit()

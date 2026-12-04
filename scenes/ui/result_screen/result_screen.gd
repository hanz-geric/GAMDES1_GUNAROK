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
	&"magellan": "\"The horizon belongs to those bold enough to cross it.\"",
	&"genghis_khan": "\"The steppe stretches forever—and so does my conquest.\"",
	&"sun_tzu": "\"The battle was decided long before you drew your weapon.\"",
	&"jack_the_ripper": "\"When the Whitechapel mist clears, nothing remains.\"",
	&"joan_of_arc": "\"Under the banner of Orleans, faith never falters.\"",
	&"poseidon": "\"All shores bow before the wrath of the deep.\"",
	&"dev_king": "\"Twelve rounds or twelve seconds—the belt stays right here.\"",
	&"dev_kharl": "\"CHOLEEEE! Spin, smash, game over!\"",
	&"dev_jenny": "\"Match point from the rafters—nobody returns that smash.\"",
	&"dev_hans": "\"Light weight, baby! Never skip pose day.\"",
	&"dev_kei": "\"Under the Crimson Eclipse, not even time can touch me.\"",
}

class GradeCrest extends Control:
	var is_perfect := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _octa(cx: float, cy: float, r: float, cut: float) -> PackedVector2Array:
		return PackedVector2Array([
			Vector2(cx - r + cut, cy - r), Vector2(cx + r - cut, cy - r),
			Vector2(cx + r, cy - r + cut), Vector2(cx + r, cy + r - cut),
			Vector2(cx + r - cut, cy + r), Vector2(cx - r + cut, cy + r),
			Vector2(cx - r, cy + r - cut), Vector2(cx - r, cy - r + cut),
		])

	func _draw() -> void:
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		var r := minf(cx, cy) - 2.0
		var obsidian := Color(0.025, 0.025, 0.035, 1.0)
		# Outer obsidian keyline
		draw_colored_polygon(_octa(cx, cy, r + 1.8, r * 0.36), obsidian)
		# Multi-stop forged gold octagonal bezel
		var bezel := _octa(cx, cy, r, r * 0.34)
		var g_hi := Color(1.0, 0.96, 0.72) if is_perfect else Color(0.98, 0.88, 0.52)
		var g_mid := Color(0.90, 0.66, 0.20)
		var g_lo := Color(0.46, 0.28, 0.08)
		draw_polygon(bezel, PackedColorArray([g_hi, g_hi, g_mid, g_lo, g_lo, g_lo, g_mid, g_hi]))
		# Inner dark keyline
		draw_colored_polygon(_octa(cx, cy, r - 4.5, r * 0.28), obsidian)
		# Faceted crimson-to-burgundy championship core
		var core := _octa(cx, cy, r - 6.2, r * 0.26)
		var c_hi := Color(0.78, 0.20, 0.16) if is_perfect else Color(0.62, 0.14, 0.12)
		var c_lo := Color(0.28, 0.04, 0.06)
		draw_polygon(core, PackedColorArray([c_hi, c_hi, c_hi.lerp(c_lo, 0.45), c_lo, c_lo, c_lo, c_hi.lerp(c_lo, 0.45), c_hi]))
		# Crisp diagonal glass reflection streak across top-left half
		var glint := PackedVector2Array([
			Vector2(cx - r * 0.52, cy - r * 0.78), Vector2(cx + r * 0.52, cy - r * 0.78),
			Vector2(cx + r * 0.74, cy - r * 0.26), Vector2(cx - r * 0.74, cy + r * 0.12),
		])
		draw_colored_polygon(glint, Color(1.0, 0.96, 0.84, 0.14))


var _outcome: StringName = &""
var _target_portrait_x := -160.0
var _target_shadow_x := -174.0
var _grade_crest: GradeCrest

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

	# Custom-drawn faceted octagonal Championship Grade Crest (replaces flat square panel!)
	var transparent_sb := StyleBoxEmpty.new()
	rank_panel.add_theme_stylebox_override("panel", transparent_sb)
	_grade_crest = GradeCrest.new()
	rank_panel.add_child(_grade_crest)
	rank_panel.move_child(_grade_crest, 0)

	# Bespoke chamfered forged-steel & metallic-gold editorial plates (matching arcade_button_pixel.png!)
	var q_sb := StyleBoxFlat.new()
	q_sb.bg_color = Color(0.06, 0.065, 0.09, 0.52)
	q_sb.border_width_left = 3
	q_sb.border_color = Color(0.92, 0.74, 0.28, 0.92)
	q_sb.content_margin_left = 18.0
	q_sb.content_margin_right = 14.0
	q_sb.content_margin_top = 10.0
	q_sb.content_margin_bottom = 10.0
	quote_box.add_theme_stylebox_override("panel", q_sb)
	var nr_sb := StyleBoxFlat.new()
	nr_sb.bg_color = Color(0.05, 0.055, 0.075, 0.72)
	nr_sb.border_width_top = 1
	nr_sb.border_width_bottom = 1
	nr_sb.border_color = Color(0.92, 0.74, 0.28, 0.42)
	nr_sb.content_margin_left = 14.0
	nr_sb.content_margin_right = 14.0
	next_rival_panel.add_theme_stylebox_override("panel", nr_sb)

	# Subtle AAA cinema rail watermark on the top letterbox bar
	var rail_l := Label.new()
	rail_l.offset_left = 26.0
	rail_l.offset_top = 8.0
	rail_l.offset_right = 420.0
	rail_l.offset_bottom = 30.0
	rail_l.text = "GUNAROK   //   BATTLE RECORD"
	HudElements.apply_aaa_style(rail_l, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
	rail_l.add_theme_color_override("font_color", Color(0.78, 0.68, 0.46, 0.80))
	add_child(rail_l)

	HudElements.apply_aaa_style(mode_tag, HudElements.studio_caps(), 12, 3, Vector2(1, 1))
	HudElements.apply_aaa_style(title_label, HudElements.kinetic_display(), 44, 7, Vector2(3, 4))
	HudElements.apply_aaa_style(rank_badge, HudElements.kinetic_display(), 38, 6, Vector2(2, 2))
	HudElements.apply_aaa_style(hero_name, HudElements.kinetic_name(), 26, 5, Vector2(2, 2))
	HudElements.apply_aaa_style(hero_origin, HudElements.studio_caps(), 12, 3, Vector2(1, 1))
	HudElements.apply_aaa_style(hero_quote, HudElements.studio_caps(), 13, 3, Vector2(1, 1))
	HudElements.apply_aaa_style(subtitle_label, HudElements.kinetic_name(), 16, 4, Vector2(1, 2))
	HudElements.apply_aaa_style(detail_label, HudElements.studio_caps(), 12, 3, Vector2(1, 1))
	HudElements.apply_aaa_style(next_info, HudElements.studio_caps(), 12, 3, Vector2(1, 1))

	for button: Button in [primary_button, secondary_button]:
		UiStyle.style_button(button, 18)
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
			var total_steps := maxi(GameState.ladder_opponents.size(), 1)
			if GameState.is_god_rush():
				mode_tag.text = "GOD RUSH   /   GOD %d OF %d DEFEATED" % [GameState.ladder_step + 1, total_steps]
			elif GameState.is_survival():
				mode_tag.text = "ENDLESS SURVIVAL   /   STREAK %d  (BEST %d)" % [GameState.survival_streak, GameState.survival_best_streak]
			else:
				mode_tag.text = "ARCADE LADDER   /   MATCH %d OF %d CLEARED" % [GameState.ladder_step + 1, total_steps]
			title_label.text = "VICTORY"
			title_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
			var perfect: bool = bool(result.get("perfect", false))
			var gained: int = int(result.get("gained", 0))
			rank_badge.text = "S+" if perfect else ("S" if gained >= 2400 else "A")
			_grade_crest.is_perfect = perfect
			_grade_crest.queue_redraw()
			rank_panel.visible = true
			if GameState.is_survival():
				subtitle_label.text = "STREAK %d   /   HP CARRIED: %d%%" % [GameState.survival_streak, int(roundf(GameState.survival_carry_hp))]
				detail_label.text = "%s defeated %s (+%d%% heal)." % [p1.display_name, opp.display_name, 45 if perfect else 30]
			else:
				subtitle_label.text = "+%d PTS   /   TOTAL SCORE  %d" % [gained, GameState.score]
				detail_label.text = "%s defeated %s." % [p1.display_name, opp.display_name]
			var next_rival: WarriorData = result.get("next")
			if next_rival != null:
				next_rival_panel.visible = true
				_set_portrait(next_portrait, next_rival)
				var is_final := (not GameState.is_survival()) and (GameState.ladder_step + 1 >= total_steps - 1)
				var boss_tag := "FINAL GOD\n" if is_final else ("GOD BOSS\n" if next_rival.is_boss else "NEXT CHALLENGER\n")
				next_info.text = "%s%s  —  %s" % [boss_tag, next_rival.display_name.to_upper(), next_rival.homeland]
			primary_button.text = "NEXT CHALLENGER" if GameState.is_survival() else "NEXT MATCH"
			secondary_button.text = "QUIT RUN"
			AudioManager.play_sfx(&"win")
		&"lose":
			featured = opp
			accent = Color(0.82, 0.24, 0.20)
			is_defeat = true
			var total_steps_l := maxi(GameState.ladder_opponents.size(), 1)
			if GameState.is_survival():
				mode_tag.text = "ENDLESS SURVIVAL   /   STREAK %d  (BEST %d)" % [GameState.survival_streak, GameState.survival_best_streak]
			elif GameState.is_god_rush():
				mode_tag.text = "GOD RUSH   /   GOD %d OF %d" % [GameState.ladder_step + 1, total_steps_l]
			else:
				mode_tag.text = "ARCADE LADDER   /   MATCH %d OF %d" % [GameState.ladder_step + 1, total_steps_l]
			title_label.text = "DEFEAT"
			title_label.add_theme_color_override("font_color", Color(0.88, 0.26, 0.22))
			subtitle_label.text = "%s falls to %s" % [p1.display_name, opp.display_name]
			if GameState.is_survival():
				detail_label.text = "Final Streak: %d   •   All-Time Best: %d." % [GameState.survival_streak, GameState.survival_best_streak]
				primary_button.text = "NEW SURVIVAL RUN"
			elif GameState.continues > 0:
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
			if GameState.is_tag_team():
				mode_tag.text = "3V3 TAG BATTLE   /   %s" % GameState.stage_name(GameState.current_stage()).to_upper()
				title_label.text = "TEAM %d WINS" % winner
			else:
				mode_tag.text = "VERSUS   /   %s" % GameState.stage_name(GameState.current_stage()).to_upper()
				title_label.text = "PLAYER %d WINS" % winner
			title_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
			var perfect: bool = bool(result.get("perfect", false))
			rank_badge.text = "S+" if perfect else "WIN"
			rank_badge.add_theme_font_size_override("font_size", 32 if perfect else 22)
			_grade_crest.is_perfect = perfect
			_grade_crest.queue_redraw()
			rank_panel.visible = true
			subtitle_label.text = "PERFECT VICTORY" if perfect else ("TAG TEAM CHAMPIONS" if GameState.is_tag_team() else "CHAMPION OF THE ARENA")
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

	# Spoken line: Victory -> your champion, Defeat -> the champion who beat you
	# (featured is already that champion for win / lose / versus).
	if featured != null and (_outcome == &"win" or _outcome == &"lose" or _outcome == &"versus"):
		AudioManager.play_champion_line(featured.id, &"win", 0.55)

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


func _exit_tree() -> void:
	AudioManager.stop_champion_line()


func _on_primary_pressed() -> void:
	AudioManager.stop_champion_line()
	AudioManager.play_sfx(&"ui_confirm")
	if _outcome == &"lose":
		retry_chosen.emit()
	else:
		next_chosen.emit()


func _on_secondary_pressed() -> void:
	AudioManager.stop_champion_line()
	AudioManager.play_sfx(&"ui_back")
	quit_chosen.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event.is_pressed() and not event.is_echo()):
		return
	if event.is_action_pressed(&"p1_jump") or (event is InputEventKey and event.keycode == KEY_W):
		get_viewport().set_input_as_handled()
		primary_button.grab_focus()
	elif event.is_action_pressed(&"p1_crouch") or (event is InputEventKey and event.keycode == KEY_S):
		get_viewport().set_input_as_handled()
		secondary_button.grab_focus()

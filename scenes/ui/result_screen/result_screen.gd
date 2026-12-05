extends Control
## AAA Street Fighter x Tekken Victory & Defeat Poster Screen
## - Victory: radiant metallic gold headline, octagonal Championship Grade Seal, skewed quote & next-challenger blades
## - Defeat: stark blood-crimson DEFEAT slash, glowing diamond Continues pips, distinct dramatic framing
## - Preserves every @onready node & signal connection in result_screen.tscn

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
	var is_defeat := false
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		# Sleek AAA brushed-silver & gold/crimson diamond frame (NO plastic octagon!)
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		var r := minf(cx, cy) - 2.0
		var pulse := 0.5 + 0.5 * sin(_t * 3.4)
		var rim_hi := SfxtUi.CRIMSON_HI if is_defeat else (SfxtUi.GOLD_HI if is_perfect else SfxtUi.CHROME_HI)
		var rim_mid := SfxtUi.CRIMSON if is_defeat else SfxtUi.GOLD

		var outer := PackedVector2Array([
			Vector2(cx, cy - r), Vector2(cx + r, cy),
			Vector2(cx, cy + r), Vector2(cx - r, cy),
		])
		var inner := PackedVector2Array([
			Vector2(cx, cy - r + 4.0), Vector2(cx + r - 4.0, cy),
			Vector2(cx, cy + r - 4.0), Vector2(cx - r + 4.0, cy),
		])
		# Deep smoked-obsidian diamond plate
		draw_colored_polygon(outer, Color(0.04, 0.04, 0.055, 0.94))
		# Crisp brushed outer metallic outline
		var ol := outer.duplicate()
		ol.append(outer[0])
		draw_polyline(ol, rim_mid.lerp(rim_hi, 0.35 + 0.30 * pulse), 2.0, true)
		# Fine inner brushed-silver hairline diamond
		var il := inner.duplicate()
		il.append(inner[0])
		draw_polyline(il, Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.34), 1.0, true)


class EditorialQuoteBg extends Control:
	var accent := SfxtUi.GOLD
	var _t := 0.0

	func _init(acc: Color) -> void:
		accent = acc
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Open editorial gradient fade (no clunky bordered box!)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.075, 0.076, 0.092, 0.54), Color(0.03, 0.03, 0.04, 0.0),
				Color(0.03, 0.03, 0.04, 0.0), Color(0.075, 0.076, 0.092, 0.54),
			])
		)
		var pulse := 0.65 + 0.35 * sin(_t * 2.8)
		draw_rect(Rect2(0.0, 6.0, 3.0, h - 12.0), accent.lerp(SfxtUi.CHROME_HI, 0.25 * pulse))


class NextRivalStripBg extends Control:
	var accent := SfxtUi.CRIMSON
	var _t := 0.0

	func _init(acc: Color) -> void:
		accent = acc
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.072, 0.068, 0.084, 0.86), Color(0.035, 0.035, 0.045, 0.55),
				Color(0.035, 0.035, 0.045, 0.55), Color(0.072, 0.068, 0.084, 0.86),
			])
		)
		draw_rect(Rect2(0.0, 0.0, 3.5, h), accent)
		draw_line(Vector2(0.0, 0.5), Vector2(w, 0.5), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.22), 1.0)
		draw_line(Vector2(0.0, h - 0.5), Vector2(w, h - 0.5), Color(accent.r, accent.g, accent.b, 0.42), 1.0)
		var st := fmod(_t * 0.40, 2.2)
		if st < 1.0:
			var sx := st * (w - 20.0)
			draw_line(Vector2(sx + 10.0, 1.0), Vector2(sx, h - 1.0), Color(1.0, 0.98, 0.92, 0.12 * sin(st * PI)), 20.0, true)


var _outcome: StringName = &""
var _target_portrait_x := -110.0
var _target_shadow_x := -126.0
var _breath_time := 0.0
var _grade_crest: GradeCrest
var _quote_bg: EditorialQuoteBg
var _rival_bg: NextRivalStripBg
var _rule_bar: Control
var _rule_accent := SfxtUi.GOLD
var _watermark: Label

@onready var victory_fx: VictoryFx = $VictoryFx
@onready var hero_clip: Control = $HeroClip
@onready var hero_shadow: TextureRect = $HeroClip/HeroShadow
@onready var hero_portrait: TextureRect = $HeroClip/HeroPortrait
@onready var right_col: Control = $RightColumn
@onready var mode_tag: Label = $RightColumn/ModeTag
@onready var title_label: Label = $RightColumn/Title
@onready var identity_row: HBoxContainer = $RightColumn/IdentityRow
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
@onready var buttons_row: HBoxContainer = $RightColumn/Buttons
@onready var primary_button: Button = $RightColumn/Buttons/PrimaryButton
@onready var secondary_button: Button = $RightColumn/Buttons/SecondaryButton
@onready var flash_overlay: ColorRect = $FlashOverlay


func _ready() -> void:
	next_chosen.connect(GameState.on_next_chosen)
	retry_chosen.connect(GameState.on_retry_chosen)
	quit_chosen.connect(GameState.on_quit_chosen)

	# True diagonal Polygon2D clip matching VictoryFx's forged divider (ZERO bleed into right column!)
	hero_clip.offset_left = 0.0; hero_clip.offset_top = 0.0
	hero_clip.offset_right = 600.0; hero_clip.offset_bottom = 720.0
	hero_clip.clip_contents = false
	var diag_mask := Polygon2D.new()
	diag_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	diag_mask.polygon = PackedVector2Array([
		Vector2(0.0, 36.0), Vector2(573.0, 36.0),
		Vector2(509.0, 684.0), Vector2(0.0, 684.0),
	])
	hero_clip.add_child(diag_mask)
	hero_shadow.reparent(diag_mask, false)
	hero_portrait.reparent(diag_mask, false)
	# Dramatic FULL-BLEED Portrait Photo framing (780x740 filling the entire left diagonal half edge-to-edge!)
	hero_shadow.offset_left = -126.0; hero_shadow.offset_right = 654.0
	hero_shadow.offset_top = 4.0; hero_shadow.offset_bottom = 744.0
	hero_shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_portrait.offset_left = -110.0; hero_portrait.offset_right = 670.0
	hero_portrait.offset_top = -10.0; hero_portrait.offset_bottom = 730.0
	hero_portrait.pivot_offset = Vector2(390.0, 370.0)
	hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	# Soft photography vignette at the bottom of the portrait stage so the bust melts cleanly into the cinema bar
	var port_vig := Control.new()
	port_vig.offset_left = 0.0; port_vig.offset_right = 580.0
	port_vig.offset_top = 510.0; port_vig.offset_bottom = 684.0
	port_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_vig.draw.connect(func():
		port_vig.draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(580, 0), Vector2(580, 174), Vector2(0, 174)]),
			PackedColorArray([Color(0.015, 0.014, 0.02, 0.0), Color(0.015, 0.014, 0.02, 0.0), Color(0.015, 0.014, 0.02, 0.86), Color(0.015, 0.014, 0.02, 0.86)])
		)
	)
	diag_mask.add_child(port_vig)

	# Giant subtle background poster watermark strictly behind RightColumn
	_watermark = Label.new()
	_watermark.offset_left = 590.0; _watermark.offset_right = 1280.0
	_watermark.offset_top = 42.0; _watermark.offset_bottom = 200.0
	_watermark.clip_text = true
	_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_watermark, SfxtUi.font_impact(), 132, Color(1.0, 0.96, 0.88, 0.05), 0, Vector2i.ZERO)
	add_child(_watermark)
	move_child(_watermark, victory_fx.get_index() + 1)

	# Mathematically verified non-overlapping Y-bands inside RightColumn (608..1236, 48..668)
	right_col.offset_left = 608.0; right_col.offset_right = 1236.0
	right_col.offset_top = 48.0; right_col.offset_bottom = 668.0
	mode_tag.offset_top = 4.0; mode_tag.offset_bottom = 28.0
	title_label.offset_top = 28.0; title_label.offset_bottom = 112.0
	identity_row.offset_top = 132.0; identity_row.offset_bottom = 210.0
	quote_box.offset_top = 224.0; quote_box.offset_bottom = 298.0
	subtitle_label.offset_top = 312.0; subtitle_label.offset_bottom = 344.0
	detail_label.offset_top = 348.0; detail_label.offset_bottom = 400.0
	next_rival_panel.offset_top = 414.0; next_rival_panel.offset_bottom = 504.0
	buttons_row.offset_top = 528.0; buttons_row.offset_bottom = 588.0

	# Clean forged editorial rule sitting strictly between Title (112) and IdentityRow (132)
	_rule_bar = Control.new()
	_rule_bar.offset_left = 0.0; _rule_bar.offset_right = 620.0
	_rule_bar.offset_top = 116.0; _rule_bar.offset_bottom = 124.0
	_rule_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule_bar.draw.connect(func():
		_rule_bar.draw_line(Vector2(0.0, 4.0), Vector2(616.0, 4.0), Color(_rule_accent.r, _rule_accent.g, _rule_accent.b, 0.36), 1.4)
		var b := SfxtUi.skew_rect_left_flush(0.0, 1.0, 140.0, 5.0, 8.0)
		SfxtUi.draw_poly_grad_v(_rule_bar, b, _rule_accent.lerp(SfxtUi.CHROME_HI, 0.40), _rule_accent)
	)
	right_col.add_child(_rule_bar)

	var transparent_sb := StyleBoxEmpty.new()
	rank_panel.add_theme_stylebox_override("panel", transparent_sb)
	_grade_crest = GradeCrest.new()
	rank_panel.add_child(_grade_crest)
	rank_panel.move_child(_grade_crest, 0)

	quote_box.add_theme_stylebox_override("panel", transparent_sb)
	_quote_bg = EditorialQuoteBg.new(SfxtUi.GOLD)
	quote_box.add_child(_quote_bg)
	quote_box.move_child(_quote_bg, 0)

	next_rival_panel.add_theme_stylebox_override("panel", transparent_sb)
	_rival_bg = NextRivalStripBg.new(SfxtUi.CRIMSON)
	next_rival_panel.add_child(_rival_bg)
	next_rival_panel.move_child(_rival_bg, 0)

	# Top cinema rail header
	var rail_l := Label.new()
	rail_l.offset_left = 48.0; rail_l.offset_top = 7.0
	rail_l.offset_right = 520.0; rail_l.offset_bottom = 29.0
	rail_l.text = "MATCH RESULT"
	SfxtUi.style_label(rail_l, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	add_child(rail_l)

	SfxtUi.style_label(mode_tag, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	SfxtUi.style_label(title_label, SfxtUi.font_impact(), 76, Color.WHITE, 7, Vector2i(4, 6))
	SfxtUi.style_label(rank_badge, SfxtUi.font_impact(), 38, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
	SfxtUi.style_label(hero_name, SfxtUi.font_display(), 36, SfxtUi.BONE, 4, Vector2i(2, 3))
	SfxtUi.style_label(hero_origin, SfxtUi.font_header(), 14, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	SfxtUi.style_label(hero_quote, SfxtUi.font_header(), 16, SfxtUi.BONE, 2, Vector2i(1, 2))
	SfxtUi.style_label(subtitle_label, SfxtUi.font_display(), 24, SfxtUi.GOLD_HI, 3, Vector2i(2, 2))
	SfxtUi.style_label(detail_label, SfxtUi.font_meta(), 15, Color(0.84, 0.82, 0.78), 2, Vector2i(1, 1))
	SfxtUi.style_label(next_info, SfxtUi.font_header(), 14, SfxtUi.BONE, 2, Vector2i(1, 2))

	for button: Button in [primary_button, secondary_button]:
		UiStyle.style_button(button, 18)
	primary_button.pressed.connect(_on_primary_pressed)
	secondary_button.pressed.connect(_on_secondary_pressed)
	primary_button.focus_entered.connect(_on_focus_changed)
	secondary_button.focus_entered.connect(_on_focus_changed)
	_show(GameState.last_result)
	_play_entrance_anim()
	primary_button.grab_focus.call_deferred()


func _process(delta: float) -> void:
	_breath_time += delta
	# Subtle living studio breathing on the champion portrait
	if hero_portrait != null:
		var bs := 1.0 + 0.012 * sin(_breath_time * 1.9)
		hero_portrait.scale = Vector2(bs, bs)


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
	var accent := SfxtUi.GOLD
	var is_defeat := false
	next_rival_panel.visible = false
	rank_panel.visible = false

	match _outcome:
		&"win":
			featured = p1
			accent = p1.accent_color
			var total_steps := maxi(GameState.ladder_opponents.size(), 1)
			if GameState.is_god_rush():
				mode_tag.text = "GOD RUSH  •  GOD %d OF %d VANQUISHED" % [GameState.ladder_step + 1, total_steps]
			elif GameState.is_survival():
				mode_tag.text = "ENDLESS SURVIVAL  •  STREAK %d  (BEST %d)" % [GameState.survival_streak, GameState.survival_best_streak]
			else:
				mode_tag.text = "ARCADE LADDER  •  MATCH %d OF %d CLEARED" % [GameState.ladder_step + 1, total_steps]
			title_label.text = "VICTORY"
			title_label.add_theme_color_override("font_color", Color.WHITE)
			HudElements.apply_metallic_sheen(title_label, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.62, 0.0, 74.0, 2.0)
			_watermark.text = "VICTORY"
			var perfect: bool = bool(result.get("perfect", false))
			var gained: int = int(result.get("gained", 0))
			rank_badge.text = "S+" if perfect else ("S" if gained >= 2400 else "A")
			_grade_crest.is_perfect = perfect
			_grade_crest.is_defeat = false
			_grade_crest.queue_redraw()
			rank_panel.visible = true
			if GameState.is_survival():
				subtitle_label.text = "STREAK %d  •  HP CARRIED: %d%%" % [GameState.survival_streak, int(roundf(GameState.survival_carry_hp))]
				detail_label.text = "%s defeated %s (+%d%% heal)." % [p1.display_name, opp.display_name, 45 if perfect else 30]
			else:
				subtitle_label.text = "+%d PTS  •  TOTAL SCORE %d" % [gained, GameState.score]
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
			accent = SfxtUi.CRIMSON
			is_defeat = true
			var total_steps_l := maxi(GameState.ladder_opponents.size(), 1)
			if GameState.is_survival():
				mode_tag.text = "ENDLESS SURVIVAL  •  STREAK %d  (BEST %d)" % [GameState.survival_streak, GameState.survival_best_streak]
			elif GameState.is_god_rush():
				mode_tag.text = "GOD RUSH  •  GOD %d OF %d" % [GameState.ladder_step + 1, total_steps_l]
			else:
				mode_tag.text = "ARCADE LADDER  •  MATCH %d OF %d" % [GameState.ladder_step + 1, total_steps_l]
			mode_tag.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			title_label.text = "DEFEAT"
			title_label.add_theme_color_override("font_color", Color.WHITE)
			HudElements.apply_metallic_sheen(title_label, Color(1.0, 0.92, 0.86), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.5, 0.58, 0.04, 74.0, 2.0)
			_watermark.text = "DEFEAT"
			rank_badge.text = "K.O."
			rank_badge.add_theme_font_size_override("font_size", 24)
			rank_badge.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			_grade_crest.is_defeat = true
			_grade_crest.queue_redraw()
			rank_panel.visible = true
			_quote_bg.accent = SfxtUi.CRIMSON
			_quote_bg.queue_redraw()
			subtitle_label.text = "%s FALLS TO %s" % [p1.display_name.to_upper(), opp.display_name.to_upper()]
			subtitle_label.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			if GameState.is_survival():
				detail_label.text = "FINAL STREAK: %d  •  ALL-TIME BEST: %d" % [GameState.survival_streak, GameState.survival_best_streak]
				primary_button.text = "NEW SURVIVAL RUN"
			elif GameState.continues > 0:
				var pips := "◆ ".repeat(GameState.continues).strip_edges()
				detail_label.text = "CONTINUES REMAINING:  %s  (%d LEFT)" % [pips, GameState.continues]
				primary_button.text = "RETRY (%d LEFT)" % GameState.continues
			else:
				detail_label.text = "NO CONTINUES REMAINING."
				primary_button.text = "CONTINUE"
			secondary_button.text = "QUIT RUN"
			AudioManager.play_sfx(&"lose")
		&"versus":
			var winner: int = int(result.get("winner", 1))
			var champion: WarriorData = GameState.picks[winner - 1]
			featured = champion
			accent = champion.accent_color
			if GameState.is_tag_team():
				mode_tag.text = "3V3 TAG BATTLE  •  %s" % GameState.stage_name(GameState.current_stage()).to_upper()
				title_label.text = "TEAM %d WINS" % winner
			else:
				mode_tag.text = "VERSUS  •  %s" % GameState.stage_name(GameState.current_stage()).to_upper()
				title_label.text = "PLAYER %d WINS" % winner
			title_label.add_theme_color_override("font_color", Color.WHITE)
			HudElements.apply_metallic_sheen(title_label, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.62, 0.0, 74.0, 2.0)
			_watermark.text = "WINNER"
			var perfect: bool = bool(result.get("perfect", false))
			rank_badge.text = "S+" if perfect else "WIN"
			rank_badge.add_theme_font_size_override("font_size", 32 if perfect else 22)
			_grade_crest.is_perfect = perfect
			_grade_crest.is_defeat = false
			_grade_crest.queue_redraw()
			rank_panel.visible = true
			subtitle_label.text = "★ PERFECT VICTORY ★" if perfect else ("TAG TEAM CHAMPIONS" if GameState.is_tag_team() else "CHAMPION OF THE ARENA")
			detail_label.text = "SIGNATURE ULTIMATE: %s" % champion.special_name.to_upper()
			primary_button.text = "REMATCH"
			secondary_button.text = "CHARACTER SELECT"
			AudioManager.play_sfx(&"win")
		_:
			featured = p1
			mode_tag.text = "VERSUS"
			title_label.text = "NO CONTEST"
			_watermark.text = "DRAW"
			subtitle_label.text = "THREE DRAWS — NO VICTOR DECLARED."
			detail_label.text = ""
			primary_button.text = "REMATCH"
			secondary_button.text = "CHARACTER SELECT"
			AudioManager.play_sfx(&"lose")

	if featured != null and (_outcome == &"win" or _outcome == &"lose" or _outcome == &"versus"):
		AudioManager.play_champion_line(featured.id, &"win", 0.55)

	_set_portrait(hero_portrait, featured)
	hero_shadow.texture = hero_portrait.texture
	hero_shadow.modulate = Color(0.015, 0.015, 0.025, 0.84)

	_target_portrait_x = -110.0
	_target_shadow_x = -126.0
	_rule_accent = SfxtUi.CRIMSON if is_defeat else SfxtUi.GOLD
	if _rule_bar != null:
		_rule_bar.queue_redraw()

	if featured != null:
		SfxtUi.fit_text(hero_name, featured.display_name.to_upper(), 480.0, 36, 20)
		hero_origin.text = "%s  •  %s" % [featured.homeland.to_upper(), featured.era.to_upper()]
		hero_quote.text = String(VICTORY_QUOTES.get(featured.id, "\"Victory belongs to the bold.\""))
		victory_fx.configure(SfxtUi.GOLD, SfxtUi.STEEL_DARK, is_defeat)


func _play_entrance_anim() -> void:
	hero_portrait.position.x = _target_portrait_x - 160.0
	hero_shadow.position.x = _target_shadow_x - 160.0
	hero_portrait.modulate.a = 0.0
	hero_shadow.modulate.a = 0.0
	right_col.position.x = 672.0
	right_col.modulate.a = 0.0
	title_label.pivot_offset = Vector2(0.0, 42.0)
	title_label.scale = Vector2(1.18, 1.18)
	rank_badge.scale = Vector2(2.0, 2.0)
	rank_badge.modulate.a = 0.0
	flash_overlay.color = Color(1.0, 0.30, 0.22, 0.42) if _outcome == &"lose" else Color(1.0, 0.94, 0.78, 0.46)

	var tw := create_tween()
	tw.tween_property(flash_overlay, "color:a", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_portrait, "position:x", _target_portrait_x, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_shadow, "position:x", _target_shadow_x, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_portrait, "modulate:a", 1.0, 0.20)
	tw.parallel().tween_property(hero_shadow, "modulate:a", 0.84, 0.22)
	tw.parallel().tween_property(right_col, "position:x", 608.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(right_col, "modulate:a", 1.0, 0.22)
	tw.parallel().tween_property(title_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rank_badge, "modulate:a", 1.0, 0.06)
	tw.parallel().tween_property(rank_badge, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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

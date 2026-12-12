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
	&"wojtek": "\"ROAR! Pass the ammo — and pour the Corporal a cold one!\"",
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
var _target_portrait_x := -132.0
var _target_shadow_x := -148.0
var _breath_time := 0.0
var _diag_mask: Polygon2D
var _trio_portraits: Array[TextureRect] = []
var _trio_shadows: Array[TextureRect] = []
var _trio_target_pos: Array[Vector2] = []
var _versus_card: Control
var _grade_crest: GradeCrest
var _quote_bg: EditorialQuoteBg
var _rival_bg: NextRivalStripBg
var _rule_bar: Control
var _rule_accent := SfxtUi.GOLD
var _watermark: Label
var _find_new_btn: Button = null
var _leave_btn: Button = null
var _top_leave_btn: Button = null
var _replay_btn: Button = null
var _stats_lbl: Label = null
var _online_action_sent := false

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
	if GameState.is_online():
		var nm_r: Node = GameState.get_net()
		nm_r.connect(&"rematch_status_updated", _on_online_rematch_updated)
		nm_r.connect(&"char_select_status_updated", _on_online_char_select_updated)

	# True full-height widened diagonal Polygon2D clip matching VictoryFx's forged divider (ZERO bleed into right column!)
	hero_clip.offset_left = 0.0; hero_clip.offset_top = 0.0
	hero_clip.offset_right = 684.0; hero_clip.offset_bottom = 720.0
	hero_clip.clip_contents = false
	_diag_mask = Polygon2D.new()
	_diag_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_diag_mask.polygon = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(660.0, 0.0),
		Vector2(584.0, 720.0), Vector2(0.0, 720.0),
	])
	hero_clip.add_child(_diag_mask)
	hero_shadow.reparent(_diag_mask, false)
	hero_portrait.reparent(_diag_mask, false)
	# Big, full-height heroic portrait framing inside the widened diagonal stage (920x657 rendered size!)
	hero_shadow.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hero_shadow.position = Vector2(-148.0, 44.0)
	hero_shadow.size = Vector2(920.0, 690.0)
	hero_shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_portrait.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hero_portrait.position = Vector2(-132.0, 30.0)
	hero_portrait.size = Vector2(920.0, 690.0)
	hero_portrait.pivot_offset = Vector2(460.0, 345.0)
	hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	# Soft photography bottom vignette inside the diagonal portrait stage (z_index = 0 so it stays strictly clipped!)
	var port_vig := Control.new()
	port_vig.name = "PortraitVignette"
	port_vig.position = Vector2(0.0, 520.0)
	port_vig.size = Vector2(664.0, 200.0)
	port_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_vig.draw.connect(func():
		port_vig.draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(664, 0), Vector2(664, 200), Vector2(0, 200)]),
			PackedColorArray([Color(0.015, 0.014, 0.02, 0.0), Color(0.015, 0.014, 0.02, 0.0), Color(0.015, 0.014, 0.02, 0.82), Color(0.015, 0.014, 0.02, 0.82)])
		)
	)
	_diag_mask.add_child(port_vig)

	# Quiet subtle background watermark strictly behind RightColumn
	_watermark = Label.new()
	_watermark.offset_left = 674.0; _watermark.offset_right = 1280.0
	_watermark.offset_top = 24.0; _watermark.offset_bottom = 200.0
	_watermark.clip_text = true
	_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_watermark, SfxtUi.font_impact(), 148, Color(1.0, 0.96, 0.88, 0.045), 0, Vector2i.ZERO)
	add_child(_watermark)
	move_child(_watermark, victory_fx.get_index() + 1)

	# Clean, spacious editorial Y-bands inside RightColumn (680..1244, width=564 — ZERO overlap with widened left portrait!)
	right_col.offset_left = 680.0; right_col.offset_right = 1244.0
	right_col.offset_top = 48.0; right_col.offset_bottom = 672.0
	mode_tag.offset_left = 0.0; mode_tag.offset_right = 564.0
	mode_tag.offset_top = 8.0; mode_tag.offset_bottom = 30.0
	title_label.offset_left = -4.0; title_label.offset_right = 568.0
	title_label.offset_top = 30.0; title_label.offset_bottom = 126.0
	identity_row.offset_left = 0.0; identity_row.offset_right = 564.0
	identity_row.offset_top = 152.0; identity_row.offset_bottom = 228.0
	quote_box.offset_left = 0.0; quote_box.offset_right = 564.0
	quote_box.offset_top = 248.0; quote_box.offset_bottom = 318.0
	subtitle_label.offset_left = 0.0; subtitle_label.offset_right = 564.0
	subtitle_label.offset_top = 338.0; subtitle_label.offset_bottom = 372.0
	detail_label.offset_left = 0.0; detail_label.offset_right = 564.0
	detail_label.offset_top = 376.0; detail_label.offset_bottom = 418.0
	next_rival_panel.offset_left = 0.0; next_rival_panel.offset_right = 564.0
	next_rival_panel.offset_top = 434.0; next_rival_panel.offset_bottom = 520.0
	buttons_row.offset_left = 0.0; buttons_row.offset_right = 564.0
	buttons_row.offset_top = 550.0; buttons_row.offset_bottom = 608.0

	# Clean forged editorial underline rule strictly between Title (126) and IdentityRow (152)
	_rule_bar = Control.new()
	_rule_bar.offset_left = 0.0; _rule_bar.offset_right = 564.0
	_rule_bar.offset_top = 132.0; _rule_bar.offset_bottom = 140.0
	_rule_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule_bar.draw.connect(func():
		_rule_bar.draw_polygon(
			PackedVector2Array([Vector2(0.0, 2.0), Vector2(564.0, 2.0), Vector2(564.0, 4.0), Vector2(0.0, 4.0)]),
			PackedColorArray([_rule_accent, Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), _rule_accent])
		)
		_rule_bar.draw_rect(Rect2(0.0, 1.0, 110.0, 4.0), _rule_accent.lerp(SfxtUi.CHROME_HI, 0.35))
	)
	right_col.add_child(_rule_bar)

	var transparent_sb := StyleBoxEmpty.new()
	rank_panel.custom_minimum_size = Vector2(72.0, 72.0)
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

	SfxtUi.style_label(mode_tag, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	SfxtUi.style_label(title_label, SfxtUi.font_impact(), 88, Color.WHITE, 6, Vector2i(4, 6))
	SfxtUi.style_label(rank_badge, SfxtUi.font_impact(), 34, SfxtUi.GOLD_HI, 3, Vector2i(2, 2))
	SfxtUi.style_label(hero_name, SfxtUi.font_display(), 40, SfxtUi.BONE, 4, Vector2i(2, 3))
	SfxtUi.style_label(hero_origin, SfxtUi.font_header(), 13, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	SfxtUi.style_label(hero_quote, SfxtUi.font_meta(), 16, Color(0.94, 0.93, 0.90), 2, Vector2i(1, 1))
	SfxtUi.style_label(subtitle_label, SfxtUi.font_display(), 26, SfxtUi.GOLD_HI, 3, Vector2i(2, 2))
	SfxtUi.style_label(detail_label, SfxtUi.font_meta(), 14, Color(0.84, 0.83, 0.80), 2, Vector2i(1, 1))
	SfxtUi.style_label(next_info, SfxtUi.font_header(), 14, SfxtUi.BONE, 2, Vector2i(1, 2))

	_stats_lbl = Label.new()
	_stats_lbl.offset_left = 0.0; _stats_lbl.offset_right = 564.0
	_stats_lbl.offset_top = 524.0; _stats_lbl.offset_bottom = 548.0
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_stats_lbl, SfxtUi.font_header(), 11, Color(0.84, 0.90, 0.98), 2, Vector2i(1, 1))
	right_col.add_child(_stats_lbl)

	for button: Button in [primary_button, secondary_button]:
		button.custom_minimum_size = Vector2(0.0, 54.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiStyle.style_button(button, 17)
	primary_button.pressed.connect(_on_primary_pressed)
	secondary_button.pressed.connect(_on_secondary_pressed)
	primary_button.focus_entered.connect(_on_focus_changed)
	secondary_button.focus_entered.connect(_on_focus_changed)
	if GameState.is_online():
		var nm_init: Node = GameState.get_net()
		var is_rq := bool(nm_init.get("is_random_queue_match"))
		if is_rq:
			_find_new_btn = Button.new()
			_find_new_btn.text = "NEW OPPONENT"
			_find_new_btn.custom_minimum_size = Vector2(0.0, 54.0)
			_find_new_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_find_new_btn.clip_text = true
			_find_new_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			UiStyle.style_button(_find_new_btn, 14)
			_find_new_btn.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
			_find_new_btn.pressed.connect(_on_find_new_opponent_pressed)
			_find_new_btn.focus_entered.connect(_on_focus_changed)
			buttons_row.add_child(_find_new_btn)
			buttons_row.move_child(_find_new_btn, 1)
			_build_top_leave_button()
		elif not GameState.is_tournament():
			_leave_btn = Button.new()
			_leave_btn.text = "LEAVE"
			_leave_btn.custom_minimum_size = Vector2(0.0, 54.0)
			_leave_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_leave_btn.clip_text = true
			_leave_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			UiStyle.style_button(_leave_btn, 14)
			_leave_btn.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			_leave_btn.pressed.connect(_on_leave_online_pressed)
			_leave_btn.focus_entered.connect(_on_focus_changed)
			buttons_row.add_child(_leave_btn)
	elif GameState.has_replay() and not GameState.is_tag_team() and not GameState.is_training():
		_replay_btn = Button.new()
		_replay_btn.text = "REPLAY"
		_replay_btn.custom_minimum_size = Vector2(0.0, 54.0)
		_replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_replay_btn.clip_text = true
		_replay_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UiStyle.style_button(_replay_btn, 15)
		_replay_btn.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
		_replay_btn.pressed.connect(_on_replay_pressed)
		_replay_btn.focus_entered.connect(_on_focus_changed)
		buttons_row.add_child(_replay_btn)
		buttons_row.move_child(_replay_btn, 1)
	_show(GameState.last_result)
	if GameState.is_online():
		_refresh_online_vote_buttons()
	_reflow_buttons_row()
	_play_entrance_anim()
	primary_button.grab_focus.call_deferred()


func _build_top_leave_button() -> void:
	_top_leave_btn = Button.new()
	_top_leave_btn.offset_left = 36.0; _top_leave_btn.offset_right = 212.0
	_top_leave_btn.offset_top = 20.0; _top_leave_btn.offset_bottom = 58.0
	_top_leave_btn.text = "‹  LEAVE TO LOBBY"
	_top_leave_btn.focus_mode = Control.FOCUS_NONE
	_top_leave_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.055, 0.058, 0.072, 0.92)
	sb_n.set_border_width_all(1)
	sb_n.border_color = Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.65)
	var sb_h := StyleBoxFlat.new()
	sb_h.bg_color = Color(0.16, 0.045, 0.055, 0.96)
	sb_h.set_border_width_all(1)
	sb_h.border_color = SfxtUi.CRIMSON_HI
	_top_leave_btn.add_theme_stylebox_override("normal", sb_n)
	_top_leave_btn.add_theme_stylebox_override("hover", sb_h)
	_top_leave_btn.add_theme_stylebox_override("pressed", sb_h)
	_top_leave_btn.add_theme_font_override("font", SfxtUi.font_header())
	_top_leave_btn.add_theme_font_size_override("font_size", 13)
	_top_leave_btn.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
	_top_leave_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_top_leave_btn.pressed.connect(_on_leave_online_pressed)
	add_child(_top_leave_btn)


func _process(delta: float) -> void:
	_breath_time += delta
	# Subtle living studio breathing on single champion OR 3v3 winning squad trio!
	if not _trio_portraits.is_empty():
		for ti in _trio_portraits.size():
			var tp := _trio_portraits[ti]
			var bs := 1.0 + 0.010 * sin(_breath_time * 1.8 + float(ti) * 1.1)
			tp.scale = Vector2(bs, bs)
	elif hero_portrait != null and hero_portrait.visible:
		var bs := 1.0 + 0.012 * sin(_breath_time * 1.9)
		hero_portrait.scale = Vector2(bs, bs)


func _build_3v3_trio_showcase(team: Array) -> void:
	## Restores the heroic layered 3v3 Trio Poster (Teammates #2 & #3 flanking behind, Leader #1 front-center!)
	## ALL children keep z_index = 0 inside _diag_mask so Godot 4 strictly clips them along the diagonal divider (ZERO right-div overlap!)
	hero_portrait.visible = false
	hero_shadow.visible = false
	_trio_portraits.clear()
	_trio_shadows.clear()
	_trio_target_pos.clear()

	# Natural scene-tree draw order: back-left (#2), back-right (#3), front-center leader (#1), then bottom vignette!
	var slots := [
		{"idx": 1, "pos": Vector2(-86.0, 24.0), "sz": Vector2(460.0, 380.0), "flip": false, "mod": Color(0.84, 0.84, 0.90, 0.96)},
		{"idx": 2, "pos": Vector2(212.0, 28.0), "sz": Vector2(460.0, 380.0), "flip": true, "mod": Color(0.84, 0.84, 0.90, 0.96)},
		{"idx": 0, "pos": Vector2(12.0, 212.0), "sz": Vector2(580.0, 508.0), "flip": false, "mod": Color.WHITE},
	]
	for sp in slots:
		var w_idx: int = int(sp["idx"])
		if w_idx >= team.size():
			continue
		var w: WarriorData = team[w_idx] as WarriorData
		var p_pos: Vector2 = sp["pos"]
		var p_sz: Vector2 = sp["sz"]

		var sh := TextureRect.new()
		sh.position = p_pos + Vector2(-10.0, 10.0)
		sh.size = p_sz
		sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		sh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sh.flip_h = bool(sp["flip"])
		sh.modulate = Color(0.015, 0.015, 0.025, 0.78)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_portrait(sh, w)
		_diag_mask.add_child(sh)

		var tr := TextureRect.new()
		tr.position = p_pos
		tr.size = p_sz
		tr.pivot_offset = p_sz * 0.5
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.flip_h = bool(sp["flip"])
		tr.modulate = sp["mod"] as Color
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_portrait(tr, w)
		_diag_mask.add_child(tr)

		_trio_portraits.append(tr)
		_trio_shadows.append(sh)
		_trio_target_pos.append(p_pos)

	# Keep bottom vignette on top of all 3 portraits (still z_index = 0 inside _diag_mask!)
	var vig := _diag_mask.get_node_or_null("PortraitVignette")
	if vig != null:
		_diag_mask.move_child(vig, _diag_mask.get_child_count() - 1)


func _make_recap_thumb(w: WarriorData, border_col: Color, sz: float, flip_x: bool = false, defeated: bool = false) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(sz, sz)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.026, 0.032, 0.96) if defeated else SfxtUi.INK
	sb.set_border_width_all(2)
	sb.border_color = Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.85) if defeated else border_col
	frame.add_theme_stylebox_override("panel", sb)

	var clip := Control.new()
	clip.custom_minimum_size = Vector2(sz - 4.0, sz - 4.0)
	clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)

	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_bottom = 6.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.flip_h = flip_x
	tr.modulate = Color(0.45, 0.28, 0.32, 0.92) if defeated else Color.WHITE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_portrait(tr, w)
	clip.add_child(tr)

	if defeated:
		# Exact same clean crimson X stamp used on the Tournament banned boxes!
		var x_lbl := Label.new()
		x_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		x_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		x_lbl.text = "X"
		SfxtUi.style_label(x_lbl, SfxtUi.font_display(), maxi(18, int(sz * 0.52)), SfxtUi.CRIMSON_HI, 3, Vector2i(1, 1))
		x_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(x_lbl)
	return frame


func _make_banned_thumb(w: WarriorData, sz: float) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(sz, sz)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.026, 0.032, 0.96)
	sb.set_border_width_all(1)
	sb.border_color = Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.78)
	frame.add_theme_stylebox_override("panel", sb)

	var clip := Control.new()
	clip.custom_minimum_size = Vector2(sz - 2.0, sz - 2.0)
	clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)

	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_bottom = 4.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.modulate = Color(0.45, 0.28, 0.32, 0.92)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_portrait(tr, w)
	clip.add_child(tr)

	var x_lbl := Label.new()
	x_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	x_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	x_lbl.text = "X"
	SfxtUi.style_label(x_lbl, SfxtUi.font_display(), maxi(14, int(sz * 0.48)), SfxtUi.CRIMSON_HI, 3, Vector2i(1, 1))
	x_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(x_lbl)
	return frame


func _build_versus_lower_card(winner: int, perfect: bool, banned_ids: Array = [], scores: Array = []) -> void:
	## Fills the lower-right editorial slot (y=434..526) in 1v1 Versus, 3v3 Tag Team & Tournament so there is ZERO empty void or overlap!
	winner = clampi(winner, 1, 2)
	if _versus_card != null:
		_versus_card.queue_free()
	_versus_card = Control.new()
	_versus_card.offset_left = 0.0; _versus_card.offset_right = 564.0
	_versus_card.offset_top = 434.0; _versus_card.offset_bottom = 526.0
	right_col.add_child(_versus_card)

	var bg := NextRivalStripBg.new(SfxtUi.GOLD)
	_versus_card.add_child(bg)

	if GameState.is_tournament():
		var w_champ: WarriorData = GameState.picks[winner - 1]
		var l_champ: WarriorData = GameState.picks[2 - winner]
		var has_bans := not banned_ids.is_empty()
		var left_end := 310.0 if has_bans else 548.0

		var row := HBoxContainer.new()
		row.offset_left = 14.0; row.offset_right = left_end
		row.offset_top = 14.0; row.offset_bottom = 78.0
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		_versus_card.add_child(row)

		row.add_child(_make_recap_thumb(w_champ, SfxtUi.GOLD_HI, 56.0, false, false))

		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.add_theme_constant_override("separation", 0)

		var sc_txt := "%d — %d" % [int(scores[0]), int(scores[1])] if scores.size() >= 2 else "FINAL"
		var k_lbl := Label.new()
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k_lbl.text = "SET RECAP  •  %s" % sc_txt
		SfxtUi.style_label(k_lbl, SfxtUi.font_header(), 10, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
		mid.add_child(k_lbl)

		var vs_lbl := Label.new()
		vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vs_lbl.text = "VS"
		SfxtUi.style_label(vs_lbl, SfxtUi.font_impact(), 34, Color.WHITE, 4, Vector2i(2, 3))
		HudElements.apply_metallic_sheen(vs_lbl, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.62, 0.0, 34.0, 2.0)
		mid.add_child(vs_lbl)

		row.add_child(mid)
		row.add_child(_make_recap_thumb(l_champ, SfxtUi.CRIMSON_HI, 56.0, true, true))

		if has_bans:
			var sep := ColorRect.new()
			sep.offset_left = 318.0; sep.offset_right = 320.0
			sep.offset_top = 14.0; sep.offset_bottom = 78.0
			sep.color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.28)
			sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_versus_card.add_child(sep)

			var b_hdr := Label.new()
			b_hdr.offset_left = 328.0; b_hdr.offset_right = 552.0
			b_hdr.offset_top = 10.0; b_hdr.offset_bottom = 26.0
			b_hdr.text = "BANNED THIS SET (%d)" % banned_ids.size()
			SfxtUi.style_label(b_hdr, SfxtUi.font_header(), 10, SfxtUi.CRIMSON_HI, 2, Vector2i(1, 1))
			_versus_card.add_child(b_hdr)

			var b_row := HBoxContainer.new()
			b_row.offset_left = 328.0; b_row.offset_right = 552.0
			b_row.offset_top = 30.0; b_row.offset_bottom = 80.0
			b_row.alignment = BoxContainer.ALIGNMENT_BEGIN
			var n_b := banned_ids.size()
			var b_sep := 4 if n_b >= 7 else 5
			var b_sz := clampf(floorf((224.0 - float(maxi(n_b - 1, 0)) * float(b_sep)) / float(maxi(n_b, 1))), 24.0, 42.0)
			b_row.add_theme_constant_override("separation", b_sep)
			_versus_card.add_child(b_row)

			for bid in banned_ids:
				var bw := GameState.find_warrior_by_id(StringName(bid))
				if bw != null:
					b_row.add_child(_make_banned_thumb(bw, b_sz))
		return

	if GameState.is_tag_team():
		var win_team: Array = GameState.team_picks[winner - 1] if winner >= 1 and winner <= 2 else []
		var hdr := Label.new()
		hdr.offset_left = 14.0; hdr.offset_right = 550.0
		hdr.offset_top = 6.0; hdr.offset_bottom = 24.0
		hdr.text = "WINNING SQUAD  •  TEAM %d LINEUP" % winner
		SfxtUi.style_label(hdr, SfxtUi.font_header(), 11, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
		_versus_card.add_child(hdr)

		var row := HBoxContainer.new()
		row.offset_left = 14.0; row.offset_right = 550.0
		row.offset_top = 26.0; row.offset_bottom = 86.0
		row.add_theme_constant_override("separation", 10)
		_versus_card.add_child(row)

		for idx in mini(win_team.size(), 3):
			var w: WarriorData = win_team[idx] as WarriorData
			var cell := HBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_theme_constant_override("separation", 6)
			cell.add_child(_make_recap_thumb(w, SfxtUi.GOLD if idx == 0 else SfxtUi.CHROME_MID, 50.0))

			var meta := VBoxContainer.new()
			meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meta.alignment = BoxContainer.ALIGNMENT_CENTER
			meta.add_theme_constant_override("separation", 1)

			var n_lbl := Label.new()
			n_lbl.clip_text = true
			n_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			n_lbl.text = w.display_name.to_upper()
			SfxtUi.style_label(n_lbl, SfxtUi.font_display(), 15, SfxtUi.BONE, 3, Vector2i(1, 2))
			meta.add_child(n_lbl)

			var r_lbl := Label.new()
			r_lbl.clip_text = true
			r_lbl.text = "0%d  •  %s" % [idx + 1, w.homeland.to_upper()]
			SfxtUi.style_label(r_lbl, SfxtUi.font_meta(), 10, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
			meta.add_child(r_lbl)

			cell.add_child(meta)
			row.add_child(cell)
	else:
		# 1v1 Versus Match Recap Strip: [Winner Box]  WINNER  VS  LOSER  [Red-Out Loser Box]
		var w_champ: WarriorData = GameState.picks[winner - 1]
		var l_champ: WarriorData = GameState.picks[2 - winner]
		var row := HBoxContainer.new()
		row.offset_left = 14.0; row.offset_right = 550.0
		row.offset_top = 14.0; row.offset_bottom = 78.0
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		_versus_card.add_child(row)

		row.add_child(_make_recap_thumb(w_champ, SfxtUi.GOLD_HI, 58.0, false, false))

		var w_name_lbl := Label.new()
		w_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		w_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var w_name := w_champ.display_name.to_upper() if w_champ != null else "P%d" % winner
		SfxtUi.style_label(w_name_lbl, SfxtUi.font_display(), 18, SfxtUi.GOLD_HI, 3, Vector2i(1, 2))
		SfxtUi.fit_text(w_name_lbl, w_name, 142.0, 18, 12)
		row.add_child(w_name_lbl)

		var mid := VBoxContainer.new()
		mid.custom_minimum_size = Vector2(92.0, 0.0)
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.add_theme_constant_override("separation", 0)

		var k_lbl := Label.new()
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k_lbl.text = "PERFECT" if perfect else "MATCH RECAP"
		SfxtUi.style_label(k_lbl, SfxtUi.font_header(), 10, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
		mid.add_child(k_lbl)

		var vs_lbl := Label.new()
		vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vs_lbl.text = "VS"
		SfxtUi.style_label(vs_lbl, SfxtUi.font_impact(), 34, Color.WHITE, 4, Vector2i(2, 3))
		HudElements.apply_metallic_sheen(vs_lbl, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.62, 0.0, 34.0, 2.0)
		mid.add_child(vs_lbl)
		row.add_child(mid)

		var l_name_lbl := Label.new()
		l_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var l_name := l_champ.display_name.to_upper() if l_champ != null else "RIVAL"
		SfxtUi.style_label(l_name_lbl, SfxtUi.font_display(), 18, Color(0.84, 0.42, 0.44), 3, Vector2i(1, 2))
		SfxtUi.fit_text(l_name_lbl, l_name, 142.0, 18, 12)
		row.add_child(l_name_lbl)

		row.add_child(_make_recap_thumb(l_champ, SfxtUi.CRIMSON_HI, 58.0, true, true))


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
				var hp_pct := int(roundf((GameState.survival_carry_hp / maxf(1.0, float(p1.max_health))) * 100.0)) if p1 != null else 100
				subtitle_label.text = "STREAK %d  •  HP CARRIED: %d%%" % [GameState.survival_streak, clampi(hp_pct, 0, 100)]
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
				title_label.text = "TEAM %d VICTORY" % winner
			else:
				mode_tag.text = "VERSUS  •  %s" % GameState.stage_name(GameState.current_stage()).to_upper()
				if GameState.is_online():
					var nm_v: Node = GameState.get_net()
					var win_u := String(nm_v.call("get_p1_username" if winner == 1 else "get_p2_username")) if nm_v != null else ("PLAYER %d" % winner)
					title_label.text = "%s WINS" % win_u
					SfxtUi.fit_text(title_label, title_label.text, 558.0, 78, 38)
				else:
					title_label.text = "PLAYER %d WINS" % winner
			title_label.add_theme_color_override("font_color", Color.WHITE)
			HudElements.apply_metallic_sheen(title_label, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.6, 0.62, 0.0, 86.0, 2.0)
			_watermark.text = "3V3 WIN" if GameState.is_tag_team() else "WINNER"
			var perfect: bool = bool(result.get("perfect", false))
			rank_badge.text = "S+" if perfect else ("3V3" if GameState.is_tag_team() else "WIN")
			rank_badge.add_theme_font_size_override("font_size", 32 if perfect else 22)
			_grade_crest.is_perfect = perfect
			_grade_crest.is_defeat = false
			_grade_crest.queue_redraw()
			rank_panel.visible = true
			if GameState.is_tag_team():
				var win_team: Array = GameState.team_picks[winner - 1] if winner >= 1 and winner <= 2 else []
				var names: Array[String] = []
				for tw_w in win_team:
					if tw_w != null:
						names.append((tw_w as WarriorData).display_name.to_upper())
				subtitle_label.text = "★ PERFECT 3V3 SWEEP ★" if perfect else "3V3 TAG TEAM CHAMPIONS"
				detail_label.text = "  •  ".join(names) if not names.is_empty() else "TAG SQUAD TRIUMPH"
				if win_team.size() >= 3:
					_build_3v3_trio_showcase(win_team)
			else:
				subtitle_label.text = "★ PERFECT VICTORY ★" if perfect else "CHAMPION OF THE ARENA"
				detail_label.text = "SIGNATURE ULTIMATE: %s" % champion.special_name.to_upper()
			_build_versus_lower_card(winner, perfect)
			primary_button.text = "REMATCH"
			secondary_button.text = "CHARACTER SELECT"
			AudioManager.play_sfx(&"win")
		&"tournament":
			var winner: int = int(result.get("winner", 1))
			var champion: WarriorData = GameState.picks[winner - 1] if winner >= 1 and winner <= 2 else p1
			var scores: Array = result.get("scores", GameState.tournament_last_scores)
			var s1: int = int(scores[0]) if scores.size() >= 2 else 0
			var s2: int = int(scores[1]) if scores.size() >= 2 else 0
			var tgt: int = int(result.get("target_rounds", GameState.tournament_rounds_to_win))
			var perfect: bool = bool(result.get("perfect", false)) or (winner == 1 and s2 == 0) or (winner == 2 and s1 == 0)
			featured = champion
			accent = SfxtUi.GOLD
			mode_tag.text = "TOURNAMENT GRAND FINALS   •   RACE TO %d   •   %s" % [tgt, GameState.stage_name(GameState.current_stage()).to_upper()]
			mode_tag.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
			title_label.text = "TOURNAMENT WINNER"
			title_label.add_theme_color_override("font_color", Color.WHITE)
			HudElements.apply_metallic_sheen(title_label, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.0, 0.72, 0.04, 68.0, 2.0)
			SfxtUi.fit_text(title_label, "TOURNAMENT WINNER", 558.0, 66, 38)
			_watermark.text = "WINNER"
			rank_badge.text = "S+" if perfect else "WIN"
			rank_badge.add_theme_font_size_override("font_size", 32 if perfect else 24)
			_grade_crest.is_perfect = true
			_grade_crest.is_defeat = false
			_grade_crest.queue_redraw()
			rank_panel.visible = true
			var win_tag := "PLAYER %d" % winner
			if GameState.is_online():
				var nm_t: Node = GameState.get_net()
				if nm_t != null:
					win_tag = String(nm_t.call("get_p1_username" if winner == 1 else "get_p2_username"))
			subtitle_label.text = "%s TAKES THE SET   •   FINAL SCORE  %d  —  %d" % [win_tag, s1, s2]
			subtitle_label.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
			detail_label.clip_text = true
			detail_label.text = "★ FLAWLESS TOURNAMENT SWEEP ★" if perfect else ""
			var ban_ids: Array = result.get("banned_ids", GameState.tournament_banned_ids)
			_build_versus_lower_card(winner, perfect, ban_ids, [s1, s2])
			primary_button.text = "NEW TOURNAMENT"
			secondary_button.text = "LEAVE TO LOBBY" if GameState.is_online() else "MAIN MENU"
			if GameState.is_online():
				secondary_button.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			AudioManager.play_sfx(&"special_ready", 1.0)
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

	if featured != null and (_outcome == &"win" or _outcome == &"lose" or _outcome == &"versus" or _outcome == &"tournament"):
		AudioManager.play_champion_line(featured.id, &"win", 0.55)

	_set_portrait(hero_portrait, featured)
	hero_shadow.texture = hero_portrait.texture
	hero_shadow.modulate = Color(0.015, 0.015, 0.025, 0.84)

	_target_portrait_x = -115.0
	_target_shadow_x = -132.0
	_rule_accent = SfxtUi.CRIMSON if is_defeat else SfxtUi.GOLD
	if _rule_bar != null:
		_rule_bar.queue_redraw()

	if featured != null:
		SfxtUi.fit_text(hero_name, featured.display_name.to_upper(), 480.0, 36, 20)
		hero_origin.text = "%s  •  %s" % [featured.homeland.to_upper(), featured.era.to_upper()]
		hero_quote.text = String(VICTORY_QUOTES.get(featured.id, "\"Victory belongs to the bold.\""))
		victory_fx.configure(SfxtUi.GOLD, SfxtUi.STEEL_DARK, is_defeat)
	if _stats_lbl != null:
		var st: Dictionary = GameState.last_match_stats
		if not st.is_empty():
			var rank_part := "  |  RANK %s (%d)" % [GameState.online_rank_name(), GameState.online_elo] if GameState.is_online() else ""
			_stats_lbl.text = "DMG %d/%d  •  MAX COMBO %d/%d  •  PARRY %d/%d  •  CRUSH %d/%d%s" % [
				int(st.get("p1_dmg", 0)), int(st.get("p2_dmg", 0)),
				int(st.get("p1_combo", 0)), int(st.get("p2_combo", 0)),
				int(st.get("p1_parries", 0)), int(st.get("p2_parries", 0)),
				int(st.get("p1_gc", 0)), int(st.get("p2_gc", 0)),
				rank_part,
			]
			_stats_lbl.visible = true
		else:
			_stats_lbl.visible = false


func _play_entrance_anim() -> void:
	if not _trio_portraits.is_empty():
		for ti in _trio_portraits.size():
			var tp := _trio_portraits[ti]
			var ts := _trio_shadows[ti]
			var target_p := _trio_target_pos[ti]
			var target_s := target_p + Vector2(-10.0, 10.0)
			var dx := -120.0 if ti == 0 else (120.0 if ti == 1 else 0.0)
			var dy := 110.0 if ti == 2 else 0.0
			tp.position = target_p + Vector2(dx, dy)
			ts.position = target_s + Vector2(dx, dy)
			tp.modulate.a = 0.0
			ts.modulate.a = 0.0
			var ttw := create_tween()
			ttw.tween_interval(float(ti) * 0.07)
			ttw.tween_property(tp, "position", target_p, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			ttw.parallel().tween_property(ts, "position", target_s, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			ttw.parallel().tween_property(tp, "modulate:a", 1.0 if ti == 2 else 0.96, 0.22)
			ttw.parallel().tween_property(ts, "modulate:a", 0.78, 0.24)
	else:
		hero_portrait.position.x = _target_portrait_x - 160.0
		hero_shadow.position.x = _target_shadow_x - 160.0
		hero_portrait.modulate.a = 0.0
		hero_shadow.modulate.a = 0.0
	right_col.position.x = 736.0
	right_col.modulate.a = 0.0
	title_label.pivot_offset = Vector2(0.0, 42.0)
	title_label.scale = Vector2(1.18, 1.18)
	rank_badge.scale = Vector2(2.0, 2.0)
	rank_badge.modulate.a = 0.0
	flash_overlay.color = Color(1.0, 0.30, 0.22, 0.42) if _outcome == &"lose" else Color(1.0, 0.94, 0.78, 0.46)

	var tw := create_tween()
	tw.tween_property(flash_overlay, "color:a", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _trio_portraits.is_empty():
		tw.parallel().tween_property(hero_portrait, "position:x", _target_portrait_x, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(hero_shadow, "position:x", _target_shadow_x, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(hero_portrait, "modulate:a", 1.0, 0.20)
		tw.parallel().tween_property(hero_shadow, "modulate:a", 0.84, 0.22)
	tw.parallel().tween_property(right_col, "position:x", 680.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(right_col, "modulate:a", 1.0, 0.22)
	tw.parallel().tween_property(title_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rank_badge, "modulate:a", 1.0, 0.06)
	tw.parallel().tween_property(rank_badge, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_focus_changed() -> void:
	AudioManager.play_sfx(&"ui_move")


func _exit_tree() -> void:
	AudioManager.stop_champion_line()
	var nm: Node = GameState.get_net()
	if nm != null:
		if nm.is_connected(&"rematch_status_updated", _on_online_rematch_updated):
			nm.disconnect(&"rematch_status_updated", _on_online_rematch_updated)
		if nm.is_connected(&"char_select_status_updated", _on_online_char_select_updated):
			nm.disconnect(&"char_select_status_updated", _on_online_char_select_updated)


func _reflow_buttons_row() -> void:
	var vis_btns: Array[Button] = []
	for ch in buttons_row.get_children():
		if ch is Button and (ch as Button).visible:
			vis_btns.append(ch as Button)
	var is_three := vis_btns.size() >= 3
	buttons_row.add_theme_constant_override("separation", 10 if is_three else 14)
	var fsz := 14 if is_three else 17
	if is_three and GameState.is_online() and secondary_button.text == "CHARACTER SELECT":
		secondary_button.text = "CHAR SELECT"
	for b in vis_btns:
		b.custom_minimum_size = Vector2(100.0 if b == _replay_btn else 0.0, 54.0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END if b == _replay_btn else Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", fsz)


func _on_online_rematch_updated(_local_ready: bool, _remote_ready: bool) -> void:
	_refresh_online_vote_buttons()


func _on_online_char_select_updated(_local_ready: bool, _remote_ready: bool) -> void:
	_refresh_online_vote_buttons()


func _refresh_online_vote_buttons() -> void:
	if not GameState.is_online() or _online_action_sent:
		return
	var nm: Node = GameState.get_net()
	if nm == null:
		return
	var l_rm := bool(nm.get("local_rematch_ready"))
	var r_rm := bool(nm.get("remote_rematch_ready"))
	var l_cs := bool(nm.get("local_char_select_ready"))
	var r_cs := bool(nm.get("remote_char_select_ready"))
	var vis_count := 0
	for ch in buttons_row.get_children():
		if ch is Button and (ch as Button).visible:
			vis_count += 1
	var compact := vis_count >= 3

	if l_rm and not r_rm:
		primary_button.text = "WAITING..." if compact else "WAITING FOR OPPONENT..."
		primary_button.disabled = true
		primary_button.remove_theme_color_override("font_color")
	elif r_rm and not l_rm:
		if _outcome == &"tournament":
			primary_button.text = "ACCEPT SET!" if compact else "ACCEPT NEW TOURNAMENT!"
		else:
			primary_button.text = "ACCEPT REMATCH!"
		primary_button.disabled = false
		primary_button.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
	else:
		primary_button.text = "NEW TOURNAMENT" if _outcome == &"tournament" else "REMATCH"
		primary_button.disabled = false
		primary_button.remove_theme_color_override("font_color")

	if _outcome != &"tournament":
		if l_cs and not r_cs:
			secondary_button.text = "WAITING..." if compact else "WAITING FOR OPPONENT..."
			secondary_button.disabled = true
			secondary_button.remove_theme_color_override("font_color")
		elif r_cs and not l_cs:
			secondary_button.text = "ACCEPT CHAR SELECT!" if not compact else "ACCEPT SELECT!"
			secondary_button.disabled = false
			secondary_button.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
		else:
			secondary_button.text = "CHAR SELECT" if compact else "CHARACTER SELECT"
			secondary_button.disabled = false
			secondary_button.remove_theme_color_override("font_color")
	_reflow_buttons_row()


func _disable_all_online_buttons() -> void:
	primary_button.disabled = true
	secondary_button.disabled = true
	if _find_new_btn != null and is_instance_valid(_find_new_btn):
		_find_new_btn.disabled = true
	if _leave_btn != null and is_instance_valid(_leave_btn):
		_leave_btn.disabled = true
	if _top_leave_btn != null and is_instance_valid(_top_leave_btn):
		_top_leave_btn.disabled = true


func _on_leave_online_pressed() -> void:
	if _online_action_sent:
		return
	_online_action_sent = true
	_disable_all_online_buttons()
	AudioManager.stop_champion_line()
	AudioManager.play_sfx(&"ui_back")
	var nm: Node = GameState.get_net()
	if nm != null:
		nm.call("disconnect_session", true)
	GameState.start_online_lobby()


func _on_find_new_opponent_pressed() -> void:
	if _online_action_sent:
		return
	_online_action_sent = true
	_disable_all_online_buttons()
	AudioManager.stop_champion_line()
	AudioManager.play_sfx(&"ui_confirm")
	var nm: Node = GameState.get_net()
	if nm != null:
		nm.set("last_rq_mode", int(nm.get("match_mode")))
		nm.set("auto_requeue_on_lobby", true)
		nm.call("disconnect_session", true)
	GameState.start_online_lobby()


func _on_replay_pressed() -> void:
	AudioManager.stop_champion_line()
	AudioManager.play_sfx(&"ui_confirm")
	GameState.start_last_replay()


func _on_primary_pressed() -> void:
	AudioManager.stop_champion_line()
	AudioManager.play_sfx(&"ui_confirm")
	if GameState.is_online():
		if _online_action_sent:
			return
		GameState.get_net().call("request_rematch")
		return
	if _outcome == &"tournament":
		GameState.start_tournament_setup()
		return
	if _outcome == &"lose":
		retry_chosen.emit()
	else:
		next_chosen.emit()


func _on_secondary_pressed() -> void:
	AudioManager.stop_champion_line()
	if _outcome == &"tournament":
		AudioManager.play_sfx(&"ui_back")
		if GameState.is_online():
			_on_leave_online_pressed()
			return
		GameState.go_to_main_menu()
		return
	if GameState.is_online():
		if _online_action_sent:
			return
		AudioManager.play_sfx(&"ui_confirm")
		GameState.get_net().call("request_return_to_char_select")
		return
	AudioManager.play_sfx(&"ui_back")
	quit_chosen.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event.is_pressed() and not event.is_echo()):
		return
	var vis_btns: Array[Button] = []
	for ch in buttons_row.get_children():
		if ch is Button and (ch as Button).visible and not (ch as Button).disabled:
			vis_btns.append(ch as Button)
	if vis_btns.is_empty():
		return
	var cur_i := -1
	var foc := get_viewport().gui_get_focus_owner()
	for i in vis_btns.size():
		if vis_btns[i] == foc:
			cur_i = i
			break
	if event.is_action_pressed(&"p1_right") or (event is InputEventKey and event.keycode in [KEY_D, KEY_RIGHT]):
		get_viewport().set_input_as_handled()
		vis_btns[(cur_i + 1) % vis_btns.size()].grab_focus()
	elif event.is_action_pressed(&"p1_left") or (event is InputEventKey and event.keycode in [KEY_A, KEY_LEFT]):
		get_viewport().set_input_as_handled()
		vis_btns[(cur_i - 1 + vis_btns.size()) % vis_btns.size()].grab_focus()
	elif event.is_action_pressed(&"p1_jump") or (event is InputEventKey and event.keycode == KEY_W):
		get_viewport().set_input_as_handled()
		vis_btns[0].grab_focus()
	elif event.is_action_pressed(&"p1_crouch") or (event is InputEventKey and event.keycode == KEY_S):
		get_viewport().set_input_as_handled()
		vis_btns[vis_btns.size() - 1].grab_focus()

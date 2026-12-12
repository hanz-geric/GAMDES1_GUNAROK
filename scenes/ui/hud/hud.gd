class_name Hud
extends CanvasLayer
## Fixed HUD on its own CanvasLayer. Reacts only to simulation signals/events
## and never mutates fight state (Design Plan v3 Section 13.3).
## Includes skill cooldown badges, live combo counters, counter-hit callouts,
## and the 0.90 s Ultimate side cut-in (Section 8).

const GAUGE_SHADER := preload("res://scenes/ui/hud/hud_gauge.gdshader")
const HOME_TURF_BADGE_TEX := preload("res://assets/sprites/ui/home_turf_badge.png")
const BAR_WIDTH := 464.0
const P1_COLOR := Color(0.96, 0.93, 0.86)
const P2_COLOR := Color(0.96, 0.93, 0.86)
const HEALTH_COLOR := Color(0.92, 0.68, 0.18)
const HEALTH_LOW_COLOR := Color(0.92, 0.20, 0.15)
const METER_COLOR := Color(0.22, 0.58, 0.88)
const METER_READY_COLOR := Color(1.0, 0.86, 0.34)
const MARKER_OFF := Color(0.11, 0.10, 0.11, 0.95)
const MARKER_ON := Color(0.88, 0.24, 0.18, 1.0)
const SKILL_READY_BG := Color(0.14, 0.12, 0.12, 0.92)
const SKILL_COOL_BG := Color(0.07, 0.06, 0.07, 0.85)
const SKILL_SLOTS := [
	{"key": &"skill_ground", "tag": "SKL"},
	{"key": &"skill_forward", "tag": "FWD"},
	{"key": &"skill_back", "tag": "BCK"},
	{"key": &"skill_air", "tag": "AIR"},
	{"key": &"skill_low", "tag": "LOW"},
]

var _rounds_won := [0, 0]
var _max_health := [100.0, 100.0]
var _health_low := [false, false]
var _meter_ready := [false, false]
var _timer_low := false
var _meter_tweens: Array = [null, null]
var _timer_tween: Tween
var _announce_serial := 0
var _announce_tween: Tween
var _announce_out_tween: Tween
var _callout_serial := 0
var _combo_serial := [0, 0]
var _cooldown_pips: Array = [{}, {}]
var _combo_plates: Array = []
var _move_labels: Array[Label] = []
var _move_serial := [0, 0]
var _passive_labels: Array[Label] = []
var _passive_serial := [0, 0]
var _side_callouts: Array[Label] = []
var _side_callout_serial := [0, 0]
var _guard_gauges: Array[HudElements.GuardGauge] = []
var _burst_pips: Array[HudElements.SkillPip] = []
var _passive_emblems: Array[HudElements.PassiveEmblem] = []
var _combo_damage: Array[float] = [0.0, 0.0]
var _first_attack_awarded := false
var _fighters_ref: Array[Fighter] = []
var _hp_gauges: Array[ColorRect] = []
var _hp_mats: Array[ShaderMaterial] = []
var _hp_trail_ratios: Array[float] = [1.0, 1.0]
var _meter_gauges: Array[ColorRect] = []
var _meter_mats: Array[ShaderMaterial] = []
var _trail_tweens: Array = [null, null]
var _flash_hp_tweens: Array = [null, null]
var _rage_labels: Array[Label] = []
var _home_turf_boxes: Array[HBoxContainer] = []
var _home_turf_labels: Array[Label] = []
var _tag_bench_boxes: Array[HBoxContainer] = []
var _tag_bench_slots: Array = [[], []] # 2 bench slot dicts {panel, tex, hp_fill, ko_lbl} per side
var _training_lbl: Label
var _net_badge_lbl: Label
var _pause_req_lbl: Label
var _t_score_overlay: TournamentScoreOverlay
var _t_slam_serial := 0
var _tag_hint_labels: Array[Label] = []
var _tag_last_hp: Array = [[], []]
var _stage_id_cached: StringName = &"ancient_arena"
var _portrait_textures: Array[TextureRect] = []
var _portrait_holders: Array[Control] = []
var _portrait_shake: Array[float] = [0.0, 0.0]
var _hud_time := 0.0
var _announcer_mat: ShaderMaterial
var _timer_mat: ShaderMaterial
var _hud_chrome: HudChrome
var _callout_label: Label
var _screen_flash: ColorRect
var _flash_tween: Tween

# Ultimate cinema cut-in overlay nodes (supports Single AND Dual Ultimate Clash!)
var _cutin_root: Control
var _cutin_dim: ColorRect
var _letterbox_top: ColorRect
var _letterbox_bot: ColorRect
var _cutin_panels: Array[Control] = []
var _cutin_bands: Array[Polygon2D] = []
var _cutin_kei_banners: Array[AnimatedSprite2D] = []
var _cutin_glows: Array[ColorRect] = []
var _cutin_top_rails: Array[Polygon2D] = []
var _cutin_bot_rails: Array[Polygon2D] = []
var _cutin_speed_lines: Array = [[], []]
var _cutin_portrait_clips: Array[Polygon2D] = []
var _cutin_title_shades: Array[Polygon2D] = []
var _cutin_portrait_shadows: Array[TextureRect] = []
var _cutin_portraits: Array[TextureRect] = []
var _cutin_titles: Array[Label] = []
var _cutin_tags: Array[Label] = []
var _cutin_clash_divider: Polygon2D
var _cutin_clash_label: Label
var _cutin_fx_bg: CutinFxLayer
var _cutin_fx: CutinFxLayer
var _cutin_tween: Tween
var _letterbox_tween: Tween

@onready var root: Control = $Root
@onready var health_bars: Array = [$Root/HealthBar1, $Root/HealthBar2]
@onready var name_labels: Array = [$Root/NameLabel1, $Root/NameLabel2]
@onready var meter_bars: Array = [$Root/MeterBar1, $Root/MeterBar2]
var _simo_ammo_boxes: Array = []
var _simo_ammo_pips: Array = []
var _simo_ammo_labels: Array = []
@onready var ready_labels: Array = [$Root/ReadyLabel1, $Root/ReadyLabel2]
@onready var round_markers: Array = [$Root/RoundMarkers1, $Root/RoundMarkers2]
@onready var timer_label: Label = $Root/TimerLabel
@onready var info_label: Label = $Root/InfoLabel
@onready var announcer: Label = $Root/Announcer
@onready var sub_announcer: Label = $Root/SubAnnouncer
@onready var intro_card: Panel = $Root/IntroCard
@onready var intro_title: Label = $Root/IntroCard/IntroTitle
@onready var intro_name: Label = $Root/IntroCard/IntroName
@onready var intro_origin: Label = $Root/IntroCard/IntroOrigin
var _intro_p1_lbl: Label
var _intro_vs_lbl: Label
var _intro_p2_lbl: Label
var _intro_p1_port: TextureRect
var _intro_p2_port: TextureRect
var _intro_p1_sub: Label
var _intro_p2_sub: Label
var _impact_fx: ImpactCalloutFX
var _announcer_echo: Label
var _announcer_top_tag: Label


func _ready() -> void:
	GameState.match_started.connect(_on_match_started)
	announcer.visible = false
	sub_announcer.visible = false
	intro_card.visible = false
	_hud_chrome = HudChrome.new()
	_hud_chrome.name = "HudChrome"
	_hud_chrome.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_hud_chrome)
	root.move_child(_hud_chrome, 0)
	intro_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	intro_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_card.z_index = 25

	# Centered animated Diagonal Gold-vs-Crimson Clash Emblem (NOT a low banner, exact 1280x720!)
	var intro_chrome := IntroBannerChrome.new()
	intro_chrome.name = "IntroBannerChrome"
	intro_chrome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_card.add_child(intro_chrome)
	intro_card.move_child(intro_chrome, 0)

	# Centered P1  VS  P2 matchup typography at vertical screen center (y=304..376, midpoint=340!)
	_intro_p1_lbl = Label.new()
	_intro_p1_lbl.offset_left = 40.0
	_intro_p1_lbl.offset_right = 564.0
	_intro_p1_lbl.offset_top = 304.0
	_intro_p1_lbl.offset_bottom = 376.0
	_intro_p1_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_intro_p1_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_intro_p1_lbl, SfxtUi.font_display(), 52, SfxtUi.BONE, 5, Vector2i(3, 4))
	intro_card.add_child(_intro_p1_lbl)

	_intro_vs_lbl = Label.new()
	_intro_vs_lbl.offset_left = 584.0
	_intro_vs_lbl.offset_right = 696.0
	_intro_vs_lbl.offset_top = 304.0
	_intro_vs_lbl.offset_bottom = 376.0
	_intro_vs_lbl.pivot_offset = Vector2(56.0, 36.0)
	_intro_vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro_vs_lbl.text = "VS"
	SfxtUi.style_label(_intro_vs_lbl, SfxtUi.font_impact(), 48, Color.WHITE, 6, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(_intro_vs_lbl, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.0, 0.70, 0.0, 48.0, 12.0)
	intro_card.add_child(_intro_vs_lbl)

	_intro_p2_lbl = Label.new()
	_intro_p2_lbl.offset_left = 716.0
	_intro_p2_lbl.offset_right = 1240.0
	_intro_p2_lbl.offset_top = 304.0
	_intro_p2_lbl.offset_bottom = 376.0
	_intro_p2_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_intro_p2_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_intro_p2_lbl, SfxtUi.font_display(), 52, SfxtUi.BONE, 5, Vector2i(3, 4))
	intro_card.add_child(_intro_p2_lbl)

	_impact_fx = ImpactCalloutFX.new()
	_impact_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_impact_fx.visible = false
	_impact_fx.z_index = 18
	_impact_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_impact_fx)

	_announcer_top_tag = Label.new()
	_announcer_top_tag.anchor_left = 0.0; _announcer_top_tag.anchor_right = 1.0
	_announcer_top_tag.anchor_top = 0.0; _announcer_top_tag.anchor_bottom = 0.0
	_announcer_top_tag.offset_left = 0.0; _announcer_top_tag.offset_right = 0.0
	_announcer_top_tag.offset_top = 204.0; _announcer_top_tag.offset_bottom = 242.0
	_announcer_top_tag.pivot_offset = Vector2(640.0, 19.0)
	_announcer_top_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announcer_top_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_announcer_top_tag.visible = false
	_announcer_top_tag.z_index = 22
	_announcer_top_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_announcer_top_tag, SfxtUi.font_callout(), 26, SfxtUi.GOLD_HI, 4, Vector2i(2, 3))
	root.add_child(_announcer_top_tag)

	_announcer_echo = Label.new()
	_announcer_echo.anchor_left = 0.0; _announcer_echo.anchor_right = 1.0
	_announcer_echo.anchor_top = 0.0; _announcer_echo.anchor_bottom = 0.0
	_announcer_echo.offset_left = 0.0; _announcer_echo.offset_right = 0.0
	_announcer_echo.offset_top = 236.0; _announcer_echo.offset_bottom = 444.0
	_announcer_echo.pivot_offset = Vector2(640.0, 104.0)
	_announcer_echo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announcer_echo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_announcer_echo.visible = false
	_announcer_echo.z_index = 19
	_announcer_echo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_announcer_echo, SfxtUi.font_callout(), 126, SfxtUi.GOLD, 0, Vector2i.ZERO)
	root.add_child(_announcer_echo)

	announcer.anchor_left = 0.0; announcer.anchor_right = 1.0
	announcer.anchor_top = 0.0; announcer.anchor_bottom = 0.0
	announcer.offset_left = 0.0; announcer.offset_right = 0.0
	announcer.offset_top = 236.0; announcer.offset_bottom = 444.0
	announcer.pivot_offset = Vector2(640.0, 104.0)
	announcer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announcer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	announcer.z_index = 21

	sub_announcer.anchor_left = 0.0; sub_announcer.anchor_right = 1.0
	sub_announcer.anchor_top = 0.0; sub_announcer.anchor_bottom = 0.0
	sub_announcer.offset_left = 0.0; sub_announcer.offset_right = 0.0
	sub_announcer.offset_top = 434.0; sub_announcer.offset_bottom = 472.0
	sub_announcer.pivot_offset = Vector2(640.0, 19.0)
	sub_announcer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_announcer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_announcer.z_index = 22
	_apply_aaa_battle_typography()
	_build_callout_label()
	for i in 2:
		var bar: TextureProgressBar = health_bars[i]
		bar.visible = false
		var meter: TextureProgressBar = meter_bars[i]
		meter.visible = false
		meter.value = 0.0
		(ready_labels[i] as Label).visible = false
		var nlbl := name_labels[i] as Label
		HudElements.apply_aaa_style(nlbl, HudElements.kinetic_name(), 21, 6, Vector2(2, 3))
		HudElements.apply_metallic_sheen(nlbl, Color(1.0, 0.99, 0.95), Color(0.95, 0.90, 0.80), Color(0.76, 0.68, 0.56), 0.75, 0.35, 0.0, 26.0)
		var rlbl := ready_labels[i] as Label
		HudElements.apply_aaa_style(rlbl, HudElements.kinetic_name(), 16, 6, Vector2(2, 2))
		HudElements.apply_metallic_sheen(rlbl, Color(1.0, 0.99, 0.85), Color(1.0, 0.84, 0.30), Color(0.86, 0.48, 0.10), 2.4, 0.70, 0.08, 22.0)
		_build_shader_gauges(i)
		_build_portrait_medallion(i)
		_build_markers(i)
		_build_cooldown_icons(i)
		_build_combo_label(i)
	_build_screen_flash()
	_build_cutin_overlay()
	_build_net_badge()
	_build_tournament_overlays()
	var net_mgr: Node = GameState.get_net()
	if net_mgr != null and net_mgr.has_signal(&"telemetry_updated"):
		net_mgr.connect(&"telemetry_updated", _on_net_telemetry_updated)
	if not GameState.controls_changed.is_connected(_sync_dynamic_keybinds):
		GameState.controls_changed.connect(_sync_dynamic_keybinds)


func _process(delta: float) -> void:
	_hud_time += delta
	# Continuous subtle breathing & hit-recoil shake on fighter portrait crests + Home-Turf pulse!
	for i in 2:
		if i < _portrait_textures.size():
			var tex := _portrait_textures[i]
			var breath := 1.0 + 0.028 * sin(_hud_time * 2.8 + float(i) * 1.4)
			tex.pivot_offset = tex.size * 0.5
			tex.scale = Vector2(breath, breath)
		if i < _portrait_holders.size():
			var base_x := 22.0 if i == 0 else 1190.0
			if _portrait_shake[i] > 0.0:
				_portrait_shake[i] = maxf(0.0, _portrait_shake[i] - delta * 5.2)
				var s := _portrait_shake[i] * 7.5
				_portrait_holders[i].offset_left = base_x + sin(_hud_time * 68.0) * s
				_portrait_holders[i].offset_right = base_x + 68.0 + sin(_hud_time * 68.0) * s
				_portrait_holders[i].offset_top = 18.0 + cos(_hud_time * 54.0) * s * 0.6
				_portrait_holders[i].offset_bottom = 86.0 + cos(_hud_time * 54.0) * s * 0.6
			else:
				_portrait_holders[i].offset_left = base_x
				_portrait_holders[i].offset_right = base_x + 68.0
				_portrait_holders[i].offset_top = 18.0
				_portrait_holders[i].offset_bottom = 86.0
		if i < _home_turf_boxes.size() and _home_turf_boxes[i].visible:
			var p := 0.88 + 0.12 * sin(_hud_time * 3.8 + float(i))
			_home_turf_boxes[i].modulate = Color(1.0, p, 0.72 + 0.28 * p, 1.0)
	_refresh_live_fighter_status()


func bind_fighters(f1: Fighter, f2: Fighter) -> void:
	_fighters_ref = [f1, f2]
	_first_attack_awarded = false
	_combo_damage = [0.0, 0.0]
	_sync_dynamic_keybinds()
	for i in 2:
		if i < _fighters_ref.size() and _fighters_ref[i] != null and i < _guard_gauges.size():
			_guard_gauges[i].set_guard(_fighters_ref[i].guard_health, _fighters_ref[i].guard_max, true)


func _sync_dynamic_keybinds() -> void:
	if ready_labels.size() >= 2:
		var k1 := GameState.get_action_key_label(1, &"ultimate")
		var k2 := GameState.get_action_key_label(1 if GameState.is_online() else 2, &"ultimate")
		(ready_labels[0] as Label).text = "MAX  [%s]" % k1
		(ready_labels[1] as Label).text = "[%s]  MAX" % k2
	for side in _tag_hint_labels.size():
		var lbl := _tag_hint_labels[side]
		if lbl != null and is_instance_valid(lbl):
			var p_idx := 1 if GameState.is_online() else (side + 1)
			lbl.text = "[%s] TAG" % GameState.get_action_key_label(p_idx, &"tag")


func _refresh_live_fighter_status() -> void:
	for i in mini(2, _fighters_ref.size()):
		var f := _fighters_ref[i]
		if f == null or not is_instance_valid(f) or f.data == null:
			continue
		if i < _burst_pips.size():
			var bp := _burst_pips[i]
			if f.burst_cooldown_frames > 0:
				var cd_r := clampf(float(f.burst_cooldown_frames) / 600.0, 0.0, 1.0)
				bp.set_cooldown(false, cd_r, "BURST", 0.0)
			elif f.meter >= Balance.BURST_METER_COST:
				bp.set_cooldown(true, 0.0, "BURST", 1.0)
			else:
				var mf := clampf(f.meter / maxf(Balance.BURST_METER_COST, 1.0), 0.0, 1.0)
				bp.set_cooldown(false, 0.0, "BURST", mf)
		if i < _passive_emblems.size():
			var pe := _passive_emblems[i]
			var is_woj := (f.data.id == &"wojtek")
			# Stack Wojtek's High Morale cleanly ABOVE his brass Shells bar so zero overlap ever!
			pe.offset_top = 582.0 if is_woj else 608.0
			pe.offset_bottom = pe.offset_top + 26.0
			if i == 0:
				pe.offset_left = 28.0
				pe.offset_right = 238.0
			else:
				pe.offset_left = 1042.0
				pe.offset_right = 1252.0
			match f.data.id:
				&"julius_caesar":
					pe.configure_stacks(&"julius_caesar", "IMPERIAL", f._passive_hits, 4, Color(0.92, 0.62, 1.0), Color(0.46, 0.14, 0.72), f._riposte_frames > 0)
				&"ragnar":
					pe.configure_timer(&"ragnar", "BERSERKER", "BERSERKER +15%", 1.0, f._berserker_active, Color(1.0, 0.36, 0.22), Color(0.62, 0.08, 0.08))
				&"leonidas":
					pe.configure_timer(&"leonidas", "PHALANX", "PHALANX RIPOSTE", float(f._riposte_frames) / 120.0, f._riposte_frames > 0, Color(1.0, 0.86, 0.34), Color(0.72, 0.38, 0.06))
				&"joan_of_arc":
					pe.configure_timer(&"joan_of_arc", "ORLEANS", "HOLY RIPOSTE", float(f._riposte_frames) / 120.0, f._riposte_frames > 0, Color(1.0, 0.94, 0.56), Color(0.28, 0.62, 0.96))
				&"sun_tzu":
					pe.configure_timer(&"sun_tzu", "ART OF WAR", "COUNTER READY", float(f._riposte_frames) / 120.0, f._riposte_frames > 0, Color(0.34, 0.96, 0.64), Color(0.08, 0.48, 0.32))
				&"susanoo":
					pe.configure_timer(&"susanoo", "TEMPEST", "TEMPEST +12%", float(f._tempest_frames) / 90.0, f._tempest_frames > 0, Color(0.42, 0.92, 1.0), Color(0.10, 0.38, 0.78))
				&"wojtek":
					pe.configure_timer(&"wojtek", "MORALE", "HIGH MORALE +12%", float(f._wojtek_morale_frames) / 360.0, f._wojtek_morale_frames > 0, Color(1.0, 0.86, 0.32), Color(0.74, 0.40, 0.06))
				&"dev_king":
					var k_hits := mini(3, f.opponent.combo_taken) if f.opponent != null else 0
					pe.configure_stacks(&"dev_king", "RHYTHM", k_hits, 3, Color(1.0, 0.24, 0.24), Color(0.72, 0.10, 0.14), k_hits >= 3 or f.evade_invuln_frames > 0)
				&"dev_kharl":
					pe.configure_stacks(&"dev_kharl", "TOPSPIN", f.kharl_topspin_stacks, 3, Color(1.0, 0.52, 0.14), Color(0.86, 0.22, 0.08), f.kharl_chain_active or f.kharl_topspin_stacks >= 3)
				&"dev_hans":
					pe.configure_stacks(&"dev_hans", "PUMP", f.hans_pump_stacks, 5, Color(1.0, 0.84, 0.24), Color(0.76, 0.48, 0.08), f.hans_pump_stacks >= 3 or f.hans_pose_invuln_frames > 0)
				&"dev_jenny":
					var alt_r := clampf((Balance.FLOOR_Y - f.sim_pos.y) / 260.0, 0.0, 1.0)
					var alt_pct := int(round((0.15 + alt_r * 0.30) * 100.0)) if not f.grounded else 0
					var alt_txt := ("ALTITUDE +%d%%" % alt_pct) if not f.grounded else ("HOPS x%d" % f.air_jumps_left)
					pe.configure_timer(&"dev_jenny", "ALTITUDE", alt_txt, alt_r if not f.grounded else (float(f.air_jumps_left) * 0.25), not f.grounded, Color(0.24, 0.90, 1.0), Color(0.08, 0.42, 0.72))
				_:
					pe.hide_emblem()


func _on_guard_changed(fighter: Fighter, value: float, max_value: float) -> void:
	var i := fighter.player_index - 1
	if i < 0 or i >= _guard_gauges.size():
		return
	_guard_gauges[i].set_guard(value, max_value, false)


func _on_punish_landed(attacker: Fighter, _defender: Fighter, kind: StringName) -> void:
	var ai := attacker.player_index - 1
	if kind == &"punish":
		_show_side_callout(ai, "PUNISH!", Color(1.0, 0.78, 0.22))


func _apply_aaa_battle_typography() -> void:
	# Kinetic forward-slanted forged-gold fighting-game typography (zero generic system font look!)
	HudElements.apply_aaa_style(timer_label, HudElements.kinetic_display(), 48, 9, Vector2(3, 4))
	_timer_mat = HudElements.apply_metallic_sheen(timer_label, Color(1.0, 0.99, 0.90), Color(0.98, 0.86, 0.52), Color(0.80, 0.56, 0.20), 1.15, 0.45, 0.0, 56.0)
	HudElements.apply_aaa_style(info_label, HudElements.studio_caps(), 13, 5, Vector2(1, 2))
	HudElements.apply_aaa_style(announcer, HudElements.kinetic_display(), 88, 13, Vector2(4, 6))
	_announcer_mat = HudElements.apply_metallic_sheen(announcer, Color(1.0, 0.99, 0.84), Color(1.0, 0.80, 0.26), Color(0.84, 0.38, 0.08), 2.3, 0.72, 0.05, 92.0)
	HudElements.apply_aaa_style(sub_announcer, HudElements.kinetic_name(), 24, 7, Vector2(2, 3))
	HudElements.apply_aaa_style(intro_title, HudElements.studio_caps(), 18, 6, Vector2(2, 3))
	HudElements.apply_aaa_style(intro_name, HudElements.kinetic_display(), 58, 11, Vector2(4, 5))
	HudElements.apply_metallic_sheen(intro_name, Color(1.0, 0.99, 0.92), Color(1.0, 0.86, 0.40), Color(0.82, 0.48, 0.14), 1.9, 0.65, 0.0, 62.0)
	HudElements.apply_aaa_style(intro_origin, HudElements.studio_caps(), 15, 5, Vector2(2, 2))


func _exit_tree() -> void:
	if GameState.match_started.is_connected(_on_match_started):
		GameState.match_started.disconnect(_on_match_started)
	if GameState.controls_changed.is_connected(_sync_dynamic_keybinds):
		GameState.controls_changed.disconnect(_sync_dynamic_keybinds)
	var net_mgr: Node = GameState.get_net()
	if net_mgr != null and net_mgr.has_signal(&"telemetry_updated") and net_mgr.is_connected(&"telemetry_updated", _on_net_telemetry_updated):
		net_mgr.disconnect(&"telemetry_updated", _on_net_telemetry_updated)


func _format_hud_name(side: int, warrior: WarriorData) -> String:
	var base := warrior.display_name.to_upper() if warrior != null else ""
	if GameState.is_online():
		var nm_u: Node = GameState.get_net()
		if nm_u != null:
			if side == 0:
				return "%s  •  %s" % [String(nm_u.call("get_p1_username")), base]
			return "%s  •  %s" % [base, String(nm_u.call("get_p2_username"))]
	return base


func _on_match_started(stage_id: StringName, p1: WarriorData, opponent: WarriorData) -> void:
	_stage_id_cached = stage_id
	_rounds_won = [0, 0]
	_health_low = [false, false]
	_meter_ready = [false, false]
	_timer_low = false
	_first_attack_awarded = false
	_combo_damage = [0.0, 0.0]
	_sync_dynamic_keybinds()
	var p1_max := 155.0 if GameState.is_tag_team() else float(p1.max_health)
	var p2_max := 155.0 if GameState.is_tag_team() else float(GameState.opponent_max_health())
	_max_health = [p1_max, p2_max]
	var fighters_data: Array[WarriorData] = [p1, opponent]
	for i in 2:
		_build_markers(i)
		var bar: TextureProgressBar = health_bars[i]
		bar.max_value = _max_health[i]
		bar.value = _max_health[i]
		(meter_bars[i] as TextureProgressBar).value = 0.0
		(ready_labels[i] as Label).visible = false
		_hp_mats[i].set_shader_parameter(&"fill_ratio", 1.0)
		_hp_mats[i].set_shader_parameter(&"trail_ratio", 1.0)
		_hp_mats[i].set_shader_parameter(&"is_low", 0.0)
		_hp_mats[i].set_shader_parameter(&"hit_flash", 0.0)
		_hp_trail_ratios[i] = 1.0
		_meter_mats[i].set_shader_parameter(&"fill_ratio", 0.0)
		_meter_mats[i].set_shader_parameter(&"is_ready", 0.0)
		_update_markers(i)
		(_combo_plates[i] as Control).visible = false
		_rage_labels[i].visible = false
		if i < _guard_gauges.size():
			_guard_gauges[i].set_guard(Balance.GUARD_MAX, Balance.GUARD_MAX, true)
		if i < _burst_pips.size():
			_burst_pips[i].set_cooldown(false, 0.0, "BURST", 0.0)
		if i < _passive_emblems.size():
			_passive_emblems[i].hide_emblem()
		_refresh_home_turf(i, stage_id, fighters_data[i])
	_sync_chrome_state()
	_set_portrait_medallion(0, p1)
	_set_portrait_medallion(1, opponent)
	HudElements.fit_label_text(name_labels[0] as Label, _format_hud_name(0, p1), 256.0, 21, 12)
	HudElements.fit_label_text(name_labels[1] as Label, _format_hud_name(1, opponent), 256.0, 21, 12)
	info_label.text = GameState.match_label()
	_ensure_training_and_tag_hud()
	# Shift side move/passive labels & combo plates cleanly below Nameplate (y=65..90) and Tag Bench (y=96..132)!
	var is_tag := GameState.is_tag_team()
	for side in 2:
		if side < _move_labels.size():
			_move_labels[side].offset_top = 136.0 if is_tag else 116.0
			_move_labels[side].offset_bottom = 162.0 if is_tag else 142.0
		if side < _passive_labels.size():
			_passive_labels[side].offset_top = 162.0 if is_tag else 142.0
			_passive_labels[side].offset_bottom = 184.0 if is_tag else 164.0
		if side < _combo_plates.size():
			(_combo_plates[side] as Control).position.y = 186.0 if is_tag else 166.0
	_ensure_simo_ammo_hud()
	for si in 2:
		var fid: StringName = fighters_data[si].id
		(_simo_ammo_boxes[si] as Control).visible = (fid == &"simo_hayha" or fid == &"wojtek")
		(_simo_ammo_labels[si] as Label).text = "SHELLS" if fid == &"wojtek" else "AMMO"
		var pips: Array = _simo_ammo_pips[si]
		for p in pips.size():
			var pip: AmmoBulletPip = pips[p]
			if fid == &"wojtek":
				pip.visible = (p < 3)
				pip.configure(true, p < 2, false, false)
			else:
				pip.visible = true
				pip.configure(false, true, false, false)
	if GameState.is_training():
		intro_card.visible = false
		timer_label.text = "INF"
		_update_training_banner()
	else:
		if _training_lbl != null:
			_training_lbl.visible = false
		_show_intro(p1, opponent)
	if _net_badge_lbl != null:
		_net_badge_lbl.visible = GameState.is_online()
		if _net_badge_lbl.visible:
			var nm: Node = GameState.get_net()
			_on_net_telemetry_updated(int(nm.get("ping_ms")) if nm != null else 0, 0, false)


func _build_tournament_overlays() -> void:
	_pause_req_lbl = Label.new()
	_pause_req_lbl.offset_left = 260.0; _pause_req_lbl.offset_right = 1020.0
	_pause_req_lbl.offset_top = 110.0; _pause_req_lbl.offset_bottom = 140.0
	_pause_req_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_req_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause_req_lbl.visible = false
	_pause_req_lbl.z_index = 26
	_pause_req_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.05, 0.03, 0.04, 0.90)
	psb.border_width_top = 1; psb.border_width_bottom = 2
	psb.border_color = SfxtUi.GOLD_HI
	_pause_req_lbl.add_theme_stylebox_override("normal", psb)
	SfxtUi.style_label(_pause_req_lbl, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	root.add_child(_pause_req_lbl)

	_t_score_overlay = TournamentScoreOverlay.new()
	_t_score_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_t_score_overlay.visible = false
	_t_score_overlay.z_index = 24
	root.add_child(_t_score_overlay)


func show_pause_request(txt: String) -> void:
	if _pause_req_lbl == null:
		return
	_pause_req_lbl.text = txt
	_pause_req_lbl.visible = not txt.is_empty()


func sync_from_round_manager(rm: RoundManager) -> void:
	if rm == null:
		return
	if rm.rounds_won.size() >= 2:
		_rounds_won[0] = int(rm.rounds_won[0])
		_rounds_won[1] = int(rm.rounds_won[1])
		_update_markers(0)
		_update_markers(1)
	if rm.round_timer != null and not GameState.is_training():
		_on_time_changed(rm.round_timer.seconds_left)
	# Rollback safety: if a mispredicted KO flashed on frame N and rollback restored LIVE, clear phantom banner!
	if rm.phase == RoundManager.Phase.LIVE:
		_t_slam_serial += 1
		if _t_score_overlay != null:
			_t_score_overlay.visible = false
	if rm.phase == RoundManager.Phase.LIVE and announcer != null and announcer.visible:
		if announcer.text in ["K.O.", "DOUBLE K.O.", "TIME OVER", "DECISION", "NO CONTEST"]:
			_announce_serial += 1
			if _announce_tween != null:
				_announce_tween.kill()
				_announce_tween = null
			if _announce_out_tween != null:
				_announce_out_tween.kill()
				_announce_out_tween = null
			announcer.visible = false
			if _announcer_echo != null:
				_announcer_echo.visible = false
			if _announcer_top_tag != null:
				_announcer_top_tag.visible = false
			if sub_announcer != null:
				sub_announcer.visible = false


func _play_tournament_score_slam(winner: int) -> void:
	if _t_score_overlay == null:
		return
	_t_slam_serial += 1
	var my_serial := _t_slam_serial
	await _wait(0.56)
	if not is_inside_tree() or my_serial != _t_slam_serial:
		return
	var p1_n := (name_labels[0] as Label).text
	var p2_n := (name_labels[1] as Label).text
	if GameState.is_online():
		var nm: Node = GameState.get_net()
		if nm != null:
			p1_n = String(nm.call("get_p1_username"))
			p2_n = String(nm.call("get_p2_username"))
	var target := GameState.rounds_to_win_current()
	_t_score_overlay.trigger(p1_n, p2_n, int(_rounds_won[0]), int(_rounds_won[1]), target, winner)
	flash_screen(SfxtUi.GOLD_HI if winner == 1 else SfxtUi.CRIMSON_HI, 0.20)
	AudioManager.play_sfx(&"special_ready", -1.5)
	await _wait(1.32)
	if not is_inside_tree() or my_serial != _t_slam_serial:
		return
	_t_score_overlay.fade_out()


func _build_net_badge() -> void:
	_net_badge_lbl = Label.new()
	_net_badge_lbl.offset_left = 480.0
	_net_badge_lbl.offset_right = 800.0
	_net_badge_lbl.offset_top = 86.0
	_net_badge_lbl.offset_bottom = 108.0
	_net_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_net_badge_lbl.visible = false
	_net_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_net_badge_lbl, SfxtUi.font_meta(), 12, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	root.add_child(_net_badge_lbl)


func _on_net_telemetry_updated(ping_ms: int, rb_depth: int, stalled: bool) -> void:
	if _net_badge_lbl == null:
		return
	if not GameState.is_online():
		_net_badge_lbl.visible = false
		return
	_net_badge_lbl.visible = true
	if stalled:
		_net_badge_lbl.text = "WAITING FOR OPPONENT...  (%d MS)" % ping_ms
		_net_badge_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
	else:
		var nm: Node = GameState.get_net()
		var mode_tag: String = "LAN" if (nm != null and int(nm.get("transport")) == 1) else "ONLINE"
		var side_tag: String = "P1" if (nm == null or int(nm.get("local_player_index")) == 1) else "P2"
		var d_frames: int = int(nm.get("input_delay")) if nm != null else 2
		_net_badge_lbl.text = "%s (%s)  •  %d MS  •  RB %dF  •  D%dF" % [mode_tag, side_tag, ping_ms, rb_depth, d_frames]
		_net_badge_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI if ping_ms < 90 else SfxtUi.CRIMSON_HI)


func _refresh_home_turf(i: int, stage_id: StringName, warrior: WarriorData) -> void:
	if GameState.is_tournament():
		_home_turf_boxes[i].visible = false
		return
	var blocked_boss_turf := (i == 1 and GameState.is_cpu_opponent() and warrior.is_boss)
	var turf: Dictionary = {} if blocked_boss_turf else Balance.home_turf_for(stage_id, warrior.id)
	var has_turf := not turf.is_empty()
	_home_turf_boxes[i].visible = has_turf
	if has_turf:
		_home_turf_labels[i].text = "HOME TURF  %s" % String(turf.get("desc", "")).to_upper()


func _ensure_simo_ammo_hud() -> void:
	if not _simo_ammo_boxes.is_empty():
		return
	for i in 2:
		var bar: Control = meter_bars[i]
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 4)
		hbox.alignment = BoxContainer.ALIGNMENT_BEGIN if i == 0 else BoxContainer.ALIGNMENT_END
		# Positioned cleanly ABOVE the Skill Cooldown pips (y=612..634), flush left for P1 and flush right for P2!
		hbox.offset_top = 612.0
		hbox.offset_bottom = 634.0
		if i == 0:
			hbox.offset_left = 28.0
			hbox.offset_right = 290.0
		else:
			hbox.offset_left = 990.0
			hbox.offset_right = 1252.0
		hbox.visible = false
		var lbl := Label.new()
		lbl.text = "AMMO"
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.36))
		hbox.add_child(lbl)
		var pips: Array = []
		for p in 5:
			var pip := AmmoBulletPip.new()
			hbox.add_child(pip)
			pips.append(pip)
		$Root.add_child(hbox)
		_simo_ammo_boxes.append(hbox)
		_simo_ammo_pips.append(pips)
		_simo_ammo_labels.append(lbl)


func _on_simo_ammo_changed(fighter: Fighter, ammo: int, _max_ammo: int, reloading: bool) -> void:
	_ensure_simo_ammo_hud()
	var idx := 0 if fighter.player_index == 1 else 1
	if idx >= _simo_ammo_boxes.size():
		return
	var is_simo := fighter.data != null and fighter.data.id == &"simo_hayha"
	(_simo_ammo_boxes[idx] as Control).visible = is_simo
	if not is_simo:
		return
	var lbl: Label = _simo_ammo_labels[idx]
	if reloading:
		lbl.text = "RELOADING..."
		lbl.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	elif ammo <= 0:
		var k_dn := GameState.get_action_key_label(fighter.player_index, &"crouch")
		lbl.text = "EMPTY! [%s,%s]" % [k_dn, k_dn]
		lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
	else:
		lbl.text = "AMMO"
		lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.36))
	var pips: Array = _simo_ammo_pips[idx]
	for p in pips.size():
		var pip: AmmoBulletPip = pips[p]
		pip.visible = true
		pip.configure(false, p < ammo, false, reloading)


func _on_wojtek_shells_changed(fighter: Fighter, shells: int, max_shells: int, morale: bool) -> void:
	_ensure_simo_ammo_hud()
	var idx := 0 if fighter.player_index == 1 else 1
	if idx >= _simo_ammo_boxes.size():
		return
	var is_woj := fighter.data != null and fighter.data.id == &"wojtek"
	(_simo_ammo_boxes[idx] as Control).visible = is_woj
	if not is_woj:
		return
	var lbl: Label = _simo_ammo_labels[idx]
	if shells <= 0:
		var k_l := GameState.get_action_key_label(fighter.player_index, &"light")
		var k_h := GameState.get_action_key_label(fighter.player_index, &"heavy")
		lbl.text = "NO SHELLS [↓+%s+%s]" % [k_l, k_h]
		lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.32))
	elif morale:
		lbl.text = "SHELLS"
		lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	else:
		lbl.text = "SHELLS"
		lbl.add_theme_color_override("font_color", Color(0.96, 0.74, 0.24))
	var pips: Array = _simo_ammo_pips[idx]
	for p in pips.size():
		var pip: AmmoBulletPip = pips[p]
		pip.visible = (p < max_shells)
		pip.configure(true, p < shells, morale, false)


func _ensure_training_and_tag_hud() -> void:
	if _training_lbl == null:
		_training_lbl = Label.new()
		_training_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_training_lbl.offset_top = 112.0
		_training_lbl.offset_bottom = 134.0
		_training_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_training_lbl, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
		_training_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0, 0.90))
		_training_lbl.visible = false
		root.add_child(_training_lbl)
	if _tag_bench_boxes.is_empty():
		for side in 2:
			var box := HBoxContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_theme_constant_override("separation", 8)
			box.offset_top = 96.0
			box.offset_bottom = 132.0
			if side == 0:
				box.offset_left = 102.0
				box.offset_right = 420.0
				box.alignment = BoxContainer.ALIGNMENT_BEGIN
			else:
				box.offset_left = 860.0
				box.offset_right = 1178.0
				box.alignment = BoxContainer.ALIGNMENT_END
			box.visible = false
			root.add_child(box)
			_tag_bench_boxes.append(box)

			var tag_hint := Label.new()
			var p_idx_tag := 1 if GameState.is_online() else (side + 1)
			var k_tag := GameState.get_action_key_label(p_idx_tag, &"tag")
			tag_hint.text = "[%s] TAG" % k_tag
			HudElements.apply_aaa_style(tag_hint, HudElements.studio_caps(), 10, 3, Vector2(1, 1))
			tag_hint.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
			_tag_hint_labels.append(tag_hint)
			if side == 0:
				box.add_child(tag_hint)
			var slots: Array = []
			for s in 2:
				var holder := VBoxContainer.new()
				holder.custom_minimum_size = Vector2(44.0, 36.0)
				holder.add_theme_constant_override("separation", 2)
				var p_bg := Panel.new()
				p_bg.custom_minimum_size = Vector2(44.0, 26.0)
				var psb := StyleBoxFlat.new()
				psb.bg_color = Color(0.05, 0.06, 0.09, 0.95)
				psb.set_border_width_all(1)
				psb.border_color = Color(0.86, 0.68, 0.28, 0.9)
				p_bg.add_theme_stylebox_override("panel", psb)
				var clip := Control.new()
				clip.set_anchors_preset(Control.PRESET_FULL_RECT)
				clip.offset_left = 1.0; clip.offset_top = 1.0; clip.offset_right = -1.0; clip.offset_bottom = -1.0
				clip.clip_contents = true
				p_bg.add_child(clip)
				var tr := TextureRect.new()
				tr.set_anchors_preset(Control.PRESET_FULL_RECT)
				tr.offset_bottom = 6.0
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tr.flip_h = (side == 1)
				clip.add_child(tr)
				var ko_l := Label.new()
				ko_l.set_anchors_preset(Control.PRESET_FULL_RECT)
				ko_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ko_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				ko_l.text = "K.O."
				ko_l.visible = false
				HudElements.apply_aaa_style(ko_l, HudElements.studio_caps(), 9, 3, Vector2(1, 1))
				ko_l.add_theme_color_override("font_color", Color(1.0, 0.30, 0.24))
				p_bg.add_child(ko_l)
				holder.add_child(p_bg)

				var hp_bg := ColorRect.new()
				hp_bg.custom_minimum_size = Vector2(44.0, 5.0)
				hp_bg.color = Color(0.10, 0.10, 0.14, 0.95)
				var hp_fill := ColorRect.new()
				hp_fill.offset_left = 0.0; hp_fill.offset_top = 0.0; hp_fill.offset_right = 44.0; hp_fill.offset_bottom = 5.0
				hp_fill.color = Color(0.95, 0.78, 0.26, 1.0)
				hp_bg.add_child(hp_fill)
				holder.add_child(hp_bg)

				box.add_child(holder)
				slots.append({"holder": holder, "tex": tr, "hp_fill": hp_fill, "ko": ko_l})
			if side == 1:
				box.add_child(tag_hint)
			_tag_bench_slots[side] = slots
	for side in 2:
		_tag_bench_boxes[side].visible = GameState.is_tag_team()


func _update_training_banner() -> void:
	if _training_lbl == null:
		return
	var dummy_names := ["STAND", "BLOCK ALL", "BLOCK 2ND", "AUTO JUMP", "AUTO TECH", "CPU FIGHT"]
	var d_name: String = dummy_names[clampi(GameState.training_dummy_mode, 0, dummy_names.size() - 1)]
	_training_lbl.text = "TRAINING LAB  •  DUMMY: %s  •  [F1] BOXES  [F2] FRAMES  [F3] INPUTS  [R] RESET  [ESC] MENU" % d_name
	_training_lbl.visible = GameState.is_training()


func refresh_training_banner() -> void:
	_update_training_banner()


func sync_tag_team(side: int, team: Array, team_hp: Array, active_idx: int, max_hp: float) -> void:
	_ensure_training_and_tag_hud()
	_tag_last_hp[side] = team_hp.duplicate()
	_tag_bench_boxes[side].visible = true
	var slots: Array = _tag_bench_slots[side]
	var bench_pos := 0
	for k in team.size():
		if k == active_idx or bench_pos >= slots.size():
			continue
		var slot: Dictionary = slots[bench_pos]
		var w: WarriorData = team[k]
		(slot["tex"] as TextureRect).texture = w.cutin_texture
		var hp_val := clampf(float(team_hp[k]), 0.0, max_hp)
		var ratio := clampf(hp_val / maxf(max_hp, 1.0), 0.0, 1.0)
		var dead := hp_val <= 0.0
		(slot["hp_fill"] as ColorRect).offset_right = 44.0 * ratio
		(slot["hp_fill"] as ColorRect).color = Color(0.95, 0.26, 0.20) if ratio <= 0.28 else Color(0.95, 0.78, 0.26)
		(slot["tex"] as TextureRect).modulate = Color(0.28, 0.26, 0.30, 0.85) if dead else Color.WHITE
		(slot["ko"] as Label).visible = dead
		bench_pos += 1


func update_tag_bench_hp(side: int, team_hp: Array, active_idx: int, max_hp: float) -> void:
	_tag_last_hp[side] = team_hp.duplicate()
	if _tag_bench_boxes.is_empty() or not _tag_bench_boxes[side].visible:
		return
	var slots: Array = _tag_bench_slots[side]
	var bench_pos := 0
	for k in team_hp.size():
		if k == active_idx or bench_pos >= slots.size():
			continue
		var slot: Dictionary = slots[bench_pos]
		var hp_val := clampf(float(team_hp[k]), 0.0, max_hp)
		var ratio := clampf(hp_val / maxf(max_hp, 1.0), 0.0, 1.0)
		var dead := hp_val <= 0.0
		(slot["hp_fill"] as ColorRect).offset_right = 44.0 * ratio
		(slot["hp_fill"] as ColorRect).color = Color(0.95, 0.26, 0.20) if ratio <= 0.28 else Color(0.95, 0.78, 0.26)
		(slot["tex"] as TextureRect).modulate = Color(0.28, 0.26, 0.30, 0.85) if dead else Color.WHITE
		(slot["ko"] as Label).visible = dead
		bench_pos += 1


func on_tag_switched(side: int, incoming: WarriorData, team: Array, team_hp: Array, active_idx: int, max_hp: float, show_callout: bool) -> void:
	_max_health[side] = max_hp
	var cur_hp := clampf(float(team_hp[active_idx]), 0.0, max_hp)
	var bar: TextureProgressBar = health_bars[side]
	bar.max_value = max_hp
	bar.value = cur_hp
	var ratio := clampf(cur_hp / maxf(max_hp, 1.0), 0.0, 1.0)
	_hp_mats[side].set_shader_parameter(&"fill_ratio", ratio)
	_sync_health_trail_immediate(side, cur_hp)
	_set_portrait_medallion(side, incoming)
	HudElements.fit_label_text(name_labels[side] as Label, _format_hud_name(side, incoming), 256.0, 21, 12)
	_refresh_home_turf(side, _stage_id_cached, incoming)
	_ensure_simo_ammo_hud()
	if side < _simo_ammo_boxes.size():
		var is_ammo_champ := incoming.id == &"simo_hayha" or incoming.id == &"wojtek"
		(_simo_ammo_boxes[side] as Control).visible = is_ammo_champ
	sync_tag_team(side, team, team_hp, active_idx, max_hp)
	if show_callout:
		_show_callout("TAG IN!  %s" % incoming.display_name.to_upper(), 0.65, incoming.accent_color.lerp(Color.WHITE, 0.25))


func _short_intro_name(w: WarriorData) -> String:
	## Presents concise iconic/last names on the pre-round clash intro when a fighter's full name is long
	## (e.g. "Ferdinand Magellan" -> "MAGELLAN", "Julius Caesar" -> "CAESAR", "Miyamoto Musashi" -> "MUSASHI").
	if w == null:
		return ""
	var raw := w.display_name.strip_edges().to_upper()
	if raw.length() <= 11:
		return raw
	match w.id:
		&"joan_of_arc":
			return "JOAN OF ARC"
		&"wojtek":
			return "CPL. WOJTEK"
		&"jack_the_ripper":
			return "JACK THE RIPPER"
		&"nai_khanom_tom":
			return "KHANOM TOM"
		_:
			var parts := raw.split(" ", false)
			return parts[parts.size() - 1] if parts.size() >= 2 else raw


func _show_intro(p1: WarriorData, opponent: WarriorData) -> void:
	if GameState.is_god_rush():
		var step := GameState.ladder_step
		var total := maxi(GameState.ladder_opponents.size(), 1)
		intro_title.text = "FINAL GOD  •  GOD RUSH" if step >= total - 1 else "GOD RUSH  •  GOD %d OF %d" % [step + 1, total]
		intro_name.text = opponent.display_name.to_upper()
		intro_origin.text = "%s, %s" % [opponent.homeland.to_upper(), opponent.era.to_upper()]
	elif GameState.is_survival():
		intro_title.text = "ENDLESS SURVIVAL  •  BOUT #%d" % (GameState.survival_streak + 1)
		intro_name.text = opponent.display_name.to_upper()
		intro_origin.text = "STREAK %d  •  BEST %d" % [GameState.survival_streak, GameState.survival_best_streak]
	elif GameState.is_arcade():
		var step := GameState.ladder_step
		var total := GameState.LADDER.size()
		if step >= total - 1:
			intro_title.text = "FINAL BOSS"
		elif opponent.is_boss:
			intro_title.text = "GOD BOSS   MATCH %d OF %d" % [step + 1, total]
		else:
			intro_title.text = "MATCH %d OF %d" % [step + 1, total]
		intro_name.text = opponent.display_name.to_upper()
		intro_origin.text = "%s, %s" % [opponent.homeland.to_upper(), opponent.era.to_upper()]
	elif GameState.is_tag_team():
		intro_title.text = "3V3 TAG BATTLE  •  %s" % GameState.stage_name(GameState.current_stage()).to_upper()
		intro_name.text = "%s  VS  %s" % [p1.display_name.to_upper(), opponent.display_name.to_upper()]
		if GameState.is_dual_keyboard_active():
			intro_origin.text = "DUAL KEYBOARD  •  TAG SWITCH: BOTH P1 & P2 [Q / E]"
		else:
			intro_origin.text = "TAG SWITCH:  P1 [Q/E]   •   P2 [\\ / ] / NUM9]"
	else:
		intro_title.text = GameState.stage_name(GameState.current_stage()).to_upper()
		intro_name.text = "%s  VS  %s" % [p1.display_name.to_upper(), opponent.display_name.to_upper()]
		intro_origin.text = ""
	var ich := intro_card.get_node_or_null("IntroBannerChrome") as IntroBannerChrome
	if ich != null:
		ich.trigger(SfxtUi.GOLD, SfxtUi.CRIMSON)
	intro_name.visible = false
	intro_title.anchor_left = 0.0; intro_title.anchor_right = 1.0
	intro_title.offset_left = 0.0; intro_title.offset_right = 0.0
	intro_title.offset_top = 266.0; intro_title.offset_bottom = 294.0
	intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(intro_title, SfxtUi.font_header(), 15, SfxtUi.GOLD_HI, 3, Vector2i(1, 2))

	intro_origin.anchor_left = 0.0; intro_origin.anchor_right = 1.0
	intro_origin.offset_left = 0.0; intro_origin.offset_right = 0.0
	intro_origin.offset_top = 386.0; intro_origin.offset_bottom = 414.0
	intro_origin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(intro_origin, SfxtUi.font_meta(), 14, SfxtUi.BONE, 3, Vector2i(1, 2))

	_intro_p1_lbl.visible = true
	_intro_vs_lbl.visible = true
	_intro_p2_lbl.visible = true
	var p1_full := p1.display_name.strip_edges().to_upper() if p1 != null else ""
	var p2_full := opponent.display_name.strip_edges().to_upper() if opponent != null else ""
	SfxtUi.fit_text(_intro_p1_lbl, p1_full, 510.0, 54, 22)
	SfxtUi.fit_text(_intro_p2_lbl, p2_full, 510.0, 54, 22)
	SfxtUi.fit_text(intro_title, intro_title.text, 1080.0, 15, 12)
	SfxtUi.fit_text(intro_origin, intro_origin.text, 1080.0, 14, 11)

	# Animated inward clash entrance at exact screen center!
	_intro_p1_lbl.offset_left = -20.0; _intro_p1_lbl.offset_right = 504.0
	_intro_p2_lbl.offset_left = 776.0; _intro_p2_lbl.offset_right = 1300.0
	_intro_vs_lbl.scale = Vector2(1.65, 1.65)
	intro_card.visible = true
	intro_card.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(intro_card, "modulate:a", 1.0, 0.14)
	tween.parallel().tween_property(_intro_p1_lbl, "offset_left", 40.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_intro_p1_lbl, "offset_right", 564.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_intro_p2_lbl, "offset_left", 716.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_intro_p2_lbl, "offset_right", 1240.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_intro_vs_lbl, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(maxf(0.45, Balance.INTRO_CARD_TIME - 0.42))
	tween.tween_property(intro_card, "modulate:a", 0.0, 0.18)
	tween.tween_callback(intro_card.hide)
	AudioManager.play_sfx(&"intro")


func _on_round_started(round_no: int) -> void:
	_reset_timer_label()
	for plate in _combo_plates:
		(plate as Control).visible = false
	var target_w := GameState.rounds_to_win_current()
	var is_final: bool = (not GameState.is_survival()) and (int(_rounds_won[0]) >= target_w - 1) and (int(_rounds_won[1]) >= target_w - 1)
	var round_title := "FINAL ROUND" if is_final else ("ROUND %d" % round_no)
	var round_sub := "MATCH POINT  •  ALL OR NOTHING" if is_final else "GET READY FOR THE NEXT BATTLE"
	_announce(round_title, round_sub, 0.54, &"round", &"round")
	await _wait(0.52)
	_announce("READY", "", 0.48, &"ui_move", &"ready")
	await _wait(0.46)
	_announce("SET!", "", 0.48, &"ui_confirm", &"set")
	await _wait(0.46)
	_announce("FIGHT!", "", 0.80, &"fight", &"fight")


func _sync_chrome_state() -> void:
	if _hud_chrome != null:
		_hud_chrome.set_reactive_state(_health_low[0], _health_low[1], _meter_ready[0], _meter_ready[1], _timer_low)


func _on_health_changed(fighter: Fighter, value: float) -> void:
	var i := fighter.player_index - 1
	var bar: TextureProgressBar = health_bars[i]
	var prev := bar.value
	bar.value = value
	var max_value: float = _max_health[i]
	var ratio := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
	var low := fighter.is_in_rage()
	_health_low[i] = low
	_hp_mats[i].set_shader_parameter(&"fill_ratio", ratio)
	_hp_mats[i].set_shader_parameter(&"is_low", 1.0 if low else 0.0)
	_rage_labels[i].visible = low
	_sync_chrome_state()
	if value >= prev:
		_sync_health_trail_immediate(i, value)
	else:
		_animate_health_trail(i, value)


func flash_screen(color: Color, max_alpha: float = 0.30) -> void:
	if _screen_flash == null:
		return
	if _flash_tween != null:
		_flash_tween.kill()
	_screen_flash.color = Color(color.r, color.g, color.b, max_alpha)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_screen_flash, "color:a", 0.0, 0.22)


func _on_meter_changed(fighter: Fighter, value: float) -> void:
	var i := fighter.player_index - 1
	var bar: TextureProgressBar = meter_bars[i]
	bar.value = value
	var ratio := clampf(value / maxf(Balance.METER_MAX, 1.0), 0.0, 1.0)
	_meter_mats[i].set_shader_parameter(&"fill_ratio", ratio)
	var is_ready := value >= Balance.ULTIMATE_COST
	if is_ready == _meter_ready[i]:
		return
	_meter_ready[i] = is_ready
	_meter_mats[i].set_shader_parameter(&"is_ready", 1.0 if is_ready else 0.0)
	var rlbl := ready_labels[i] as Label
	rlbl.visible = is_ready
	var old_tween: Tween = _meter_tweens[i]
	if old_tween != null:
		old_tween.kill()
	rlbl.modulate = Color.WHITE
	if is_ready:
		var tween := create_tween().set_loops()
		tween.tween_property(rlbl, "modulate", Color(1.3, 1.22, 0.85), 0.32)
		tween.tween_property(rlbl, "modulate", Color.WHITE, 0.32)
		_meter_tweens[i] = tween
		AudioManager.play_sfx(&"special_ready", -4.0)
	else:
		_meter_tweens[i] = null
	_sync_chrome_state()


func _on_cooldowns_changed(fighter: Fighter, cooldowns: Dictionary) -> void:
	var i := fighter.player_index - 1
	var pips: Dictionary = _cooldown_pips[i]
	for slot in SKILL_SLOTS:
		var key: StringName = slot["key"]
		var tag: String = slot["tag"]
		var frames: int = int(cooldowns.get(key, 0))
		var pip: HudElements.SkillPip = pips[key]
		if frames <= 0:
			pip.set_cooldown(true, 0.0, tag)
		else:
			var max_cd := float(Balance.SKILL_COOLDOWNS.get(key, 300))
			var cd_r := clampf(float(frames) / maxf(max_cd, 1.0), 0.0, 1.0)
			pip.set_cooldown(false, cd_r, tag)


func _on_time_changed(seconds: int) -> void:
	timer_label.text = str(maxi(seconds, 0))
	var is_t_low := seconds <= 10 and seconds > 0
	if _timer_low != is_t_low:
		_timer_low = is_t_low
		_sync_chrome_state()
		if _timer_mat != null:
			if is_t_low:
				_timer_mat.set_shader_parameter(&"top_color", Color(1.0, 0.90, 0.72))
				_timer_mat.set_shader_parameter(&"mid_color", Color(1.0, 0.34, 0.22))
				_timer_mat.set_shader_parameter(&"bot_color", Color(0.68, 0.08, 0.08))
				_timer_mat.set_shader_parameter(&"pulse_amount", 0.14)
			else:
				_timer_mat.set_shader_parameter(&"top_color", Color(1.0, 0.99, 0.90))
				_timer_mat.set_shader_parameter(&"mid_color", Color(0.98, 0.86, 0.52))
				_timer_mat.set_shader_parameter(&"bot_color", Color(0.80, 0.56, 0.20))
				_timer_mat.set_shader_parameter(&"pulse_amount", 0.0)
	if _timer_tween != null:
		_timer_tween.kill()
	if is_t_low:
		timer_label.scale = Vector2(1.36, 1.36)
		_timer_tween = create_tween()
		_timer_tween.tween_property(timer_label, "scale", Vector2(1.08, 1.08), 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		AudioManager.play_sfx(&"timer_tick", -6.0)
	else:
		timer_label.scale = Vector2(1.08, 1.08)
		_timer_tween = create_tween()
		_timer_tween.tween_property(timer_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_hit_landed(attacker: Fighter, defender: Fighter, damage: float, blocked: bool, move_name: StringName, is_counter: bool, combo_count: int) -> void:
	var di := defender.player_index - 1
	var ai := attacker.player_index - 1
	var old_ftw: Tween = _flash_hp_tweens[di]
	if old_ftw != null:
		old_ftw.kill()
	var mat: ShaderMaterial = _hp_mats[di]
	mat.set_shader_parameter(&"hit_flash", 1.0 if not blocked else 0.45)
	var ftw := create_tween()
	ftw.tween_method(func(v: float) -> void: mat.set_shader_parameter(&"hit_flash", v), 1.0 if not blocked else 0.45, 0.0, 0.20)
	_flash_hp_tweens[di] = ftw
	if not blocked:
		_portrait_shake[di] = 1.0
		if di < _portrait_textures.size():
			_portrait_textures[di].modulate = Color(1.5, 0.52, 0.48)
			var ptw := create_tween()
			ptw.tween_property(_portrait_textures[di], "modulate", Color.WHITE, 0.22)
		if combo_count <= 1:
			_combo_damage[ai] = damage
		else:
			_combo_damage[ai] += damage
		if not _first_attack_awarded and not GameState.is_training():
			_first_attack_awarded = true
			_show_side_callout(ai, "FIRST ATTACK!", Color(0.98, 0.90, 0.42))
		if combo_count >= 2:
			var sc_pct := int(round(Balance.combo_scale(combo_count) * 100.0))
			_show_combo(ai, combo_count, _combo_damage[ai], sc_pct)
		if is_counter:
			_show_side_callout(ai, "COUNTER!", Color(1.0, 0.50, 0.18))
		elif move_name == &"ultimate":
			_show_callout(attacker.data.special_name.to_upper() + "!", 0.85, Color(1.0, 0.9, 0.35))


func _on_parry_landed(defender: Fighter, _attacker: Fighter) -> void:
	var pi := defender.player_index - 1
	var mg: ColorRect = _meter_gauges[pi]
	mg.modulate = Color(1.4, 1.32, 0.8)
	var tween := create_tween()
	tween.tween_property(mg, "modulate", Color.WHITE, 0.25)
	_show_side_callout(pi, "JUST PARRY!", Color(1.0, 0.92, 0.35))


func _on_seize_teched(_attacker: Fighter, _defender: Fighter) -> void:
	_show_callout("TECH!", 0.55, Color(0.55, 0.9, 1.0))


func _on_burst_triggered(_defender: Fighter, _attacker: Fighter) -> void:
	_show_callout("BURST ESCAPE!", 0.65, Color(1.0, 0.92, 0.35))


func show_sniper_callout(text: String) -> void:
	_show_callout(text, 0.65, Color(0.75, 0.96, 1.0))


func show_passive_callout(fighter: Fighter, label_text: String, color: Color) -> void:
	var i := fighter.player_index - 1
	if i >= 0 and i < _passive_labels.size():
		_passive_serial[i] += 1
		var serial: int = _passive_serial[i]
		var lbl := _passive_labels[i]
		lbl.text = label_text
		lbl.add_theme_color_override("font_color", color)
		lbl.visible = true
		lbl.modulate.a = 1.0
		lbl.scale = Vector2(1.26, 1.26)
		var tw := create_tween()
		tw.tween_property(lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.76)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.22)
		tw.tween_callback(func() -> void:
			if serial == _passive_serial[i]:
				lbl.visible = false
		)


func _show_side_callout(side: int, text: String, color: Color) -> void:
	if side < 0 or side >= _side_callouts.size():
		return
	_side_callout_serial[side] += 1
	var serial: int = _side_callout_serial[side]
	var lbl := _side_callouts[side]
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.visible = true
	lbl.modulate.a = 1.0
	lbl.scale = Vector2(1.28, 1.28)
	var tw := create_tween()
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		if serial == _side_callout_serial[side]:
			lbl.visible = false
	)


func show_guard_crush_callout() -> void:
	_show_callout("GUARD CRUSH!", 0.65, Color(1.0, 0.45, 0.18))


func show_wall_bounce_callout() -> void:
	_show_callout("WALL BOUNCE!", 0.65, Color(1.0, 0.80, 0.25))


func show_rush_cancel_callout() -> void:
	_show_callout("RUSH CANCEL!", 0.55, Color(0.32, 0.96, 1.0))


func show_move_name(fighter: Fighter, label_text: String) -> void:
	var i := fighter.player_index - 1
	if i < 0 or i >= _move_labels.size():
		return
	_move_serial[i] += 1
	var serial: int = _move_serial[i]
	var lbl := _move_labels[i]
	lbl.text = label_text
	lbl.visible = true
	lbl.modulate.a = 1.0
	lbl.scale = Vector2(1.25, 1.25)
	var tw := create_tween()
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.20)
	tw.tween_callback(func() -> void:
		if serial == _move_serial[i]:
			lbl.visible = false
	)


func _show_combo(attacker_idx: int, count: int, total_dmg: float = 0.0, scale_pct: int = 100) -> void:
	_combo_serial[attacker_idx] += 1
	var serial: int = _combo_serial[attacker_idx]
	var plate: HudElements.ComboPlate = _combo_plates[attacker_idx]
	plate.set_combo(count, total_dmg, scale_pct)
	plate.visible = true
	plate.modulate.a = 1.0
	plate.scale = Vector2(1.22, 1.22)
	var tw := create_tween()
	tw.tween_property(plate, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.00)
	tw.tween_property(plate, "modulate:a", 0.0, 0.24)
	tw.tween_callback(func() -> void:
		if serial == _combo_serial[attacker_idx]:
			plate.visible = false
	)


func _show_callout(text: String, duration: float, color: Color = Color.WHITE) -> void:
	if announcer.visible or _callout_label == null:
		return
	_callout_serial += 1
	var serial := _callout_serial
	_callout_label.text = text
	_callout_label.add_theme_color_override("font_color", color)
	_callout_label.visible = true
	_callout_label.modulate.a = 1.0
	_callout_label.scale = Vector2(1.22, 1.22)
	var callout := create_tween()
	callout.tween_property(_callout_label, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	callout.tween_interval(maxf(0.18, duration - 0.22))
	callout.tween_property(_callout_label, "modulate:a", 0.0, 0.16)
	callout.tween_callback(func() -> void:
		if serial == _callout_serial:
			_callout_label.visible = false
	)


# --- Ultimate Cinema Cut-In (Single & Simultaneous Dual Clash!) ------------

func _configure_cutin_slot(slot: int, fighter: Fighter, dual: bool) -> void:
	var is_left := (slot == 0)
	var accent := fighter.data.accent_color
	var dark_band := fighter.data.primary_color.darkened(0.55)
	if dark_band.get_luminance() < 0.08:
		dark_band = Color(0.10, 0.12, 0.22)

	var band := _cutin_bands[slot]
	var top_rail := _cutin_top_rails[slot]
	var bot_rail := _cutin_bot_rails[slot]
	var p_clip := _cutin_portrait_clips[slot]
	var title_shade := _cutin_title_shades[slot]
	var shadow := _cutin_portrait_shadows[slot]
	var portrait := _cutin_portraits[slot]
	var title := _cutin_titles[slot]
	var tag := _cutin_tags[slot]

	var is_kei_cutin := (fighter.data != null and fighter.data.id == &"dev_kei")
	band.color = Color(dark_band.r, dark_band.g, dark_band.b, 0.96)
	band.visible = not is_kei_cutin
	_cutin_glows[slot].color = Color(accent.r, accent.g, accent.b, 0.16)
	_cutin_glows[slot].visible = not is_kei_cutin
	top_rail.color = Color(accent.r, accent.g, accent.b, 1.0)
	top_rail.visible = not is_kei_cutin
	bot_rail.color = Color(accent.r, accent.g, accent.b, 1.0)
	bot_rail.visible = not is_kei_cutin
	if slot < _cutin_kei_banners.size():
		var kb := _cutin_kei_banners[slot]
		kb.visible = is_kei_cutin
		if is_kei_cutin:
			kb.flip_h = not is_left
			kb.position = Vector2(340.0 if dual else 440.0, 365.0)
			kb.scale = Vector2(0.76, 1.06) if dual else Vector2(0.98, 1.12)
			kb.play(&"default")
		else:
			kb.stop()
	for line in _cutin_speed_lines[slot]:
		(line as ColorRect).visible = false

	if fighter.data.cutin_texture != null:
		portrait.texture = fighter.data.cutin_texture
		portrait.visible = true
	elif fighter.data.sprite_frames != null and fighter.data.sprite_frames.has_animation(&"idle"):
		portrait.texture = fighter.data.sprite_frames.get_frame_texture(&"idle", 0)
		portrait.visible = true
	else:
		portrait.visible = false
	portrait.flip_h = not is_left
	portrait.scale = Vector2.ONE

	# 3D pop-out depth shadow silhouette behind the champion bust!
	shadow.texture = portrait.texture
	shadow.visible = portrait.visible
	shadow.flip_h = portrait.flip_h
	shadow.modulate = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.65)
	shadow.scale = Vector2.ONE

	title.text = fighter.data.special_name.to_upper() + "!"
	tag.text = "%s  •  %s" % [fighter.data.display_name.to_upper(), fighter.data.homeland.to_upper()]

	# Mathematically exact 50/50 mirrored 3D FRAME-BREAK polygons:
	# Bust pops boldly OUT above y=225 while clipped cleanly along the bottom rail (y=505)
	# AND along the exact diagonal center seam (x=676@225 -> x=604@505) so both sides are 100% equal!
	var shadow_off := Vector2(-16.0, 10.0) if is_left else Vector2(16.0, 10.0)
	if dual:
		if is_left:
			# Panel hold_x = 0.0 -> screen x: 0..676 (top), 0..604 (bottom), exact midpoint 640!
			band.polygon = PackedVector2Array([Vector2(0, 225), Vector2(676, 225), Vector2(604, 505), Vector2(0, 505)])
			top_rail.polygon = PackedVector2Array([Vector2(0, 218), Vector2(678, 218), Vector2(675, 229), Vector2(0, 229)])
			bot_rail.polygon = PackedVector2Array([Vector2(0, 501), Vector2(605, 501), Vector2(602, 513), Vector2(0, 513)])
			p_clip.polygon = PackedVector2Array([Vector2(0, 0), Vector2(734, 0), Vector2(604, 505), Vector2(0, 505)])
			title_shade.polygon = PackedVector2Array([Vector2(0, 412), Vector2(628, 412), Vector2(604, 505), Vector2(0, 505)])
			portrait.size = Vector2(540, 420)
			portrait.position = Vector2(40, 96)
			portrait.pivot_offset = Vector2(270, 320)
			title.clip_text = true
			title.add_theme_font_size_override("font_size", 26 if title.text.length() > 18 else 32)
			title.size = Vector2(540, 56)
			title.position = Vector2(22, 420)
			title.pivot_offset = Vector2(0, 28)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			tag.size = Vector2(560, 26)
			tag.position = Vector2(30, 474)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			# Panel hold_x = 604.0 -> screen x: 676..1280 (top), 604..1280 (bottom), 100% mirror of P1!
			band.polygon = PackedVector2Array([Vector2(72, 225), Vector2(676, 225), Vector2(676, 505), Vector2(0, 505)])
			top_rail.polygon = PackedVector2Array([Vector2(74, 218), Vector2(676, 218), Vector2(676, 229), Vector2(71, 229)])
			bot_rail.polygon = PackedVector2Array([Vector2(1, 501), Vector2(676, 501), Vector2(676, 513), Vector2(-2, 513)])
			p_clip.polygon = PackedVector2Array([Vector2(130, 0), Vector2(676, 0), Vector2(676, 505), Vector2(0, 505)])
			title_shade.polygon = PackedVector2Array([Vector2(24, 412), Vector2(676, 412), Vector2(676, 505), Vector2(0, 505)])
			portrait.size = Vector2(540, 420)
			portrait.position = Vector2(96, 96)
			portrait.pivot_offset = Vector2(270, 320)
			title.clip_text = true
			title.add_theme_font_size_override("font_size", 26 if title.text.length() > 18 else 32)
			title.size = Vector2(540, 56)
			title.position = Vector2(118, 420)
			title.pivot_offset = Vector2(540, 28)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tag.size = Vector2(560, 26)
			tag.position = Vector2(86, 474)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		if is_left:
			# Single Left hold_x = 0.0 -> screen x: 0..880 (top), 0..790 (bottom)
			band.polygon = PackedVector2Array([Vector2(0, 225), Vector2(880, 225), Vector2(790, 505), Vector2(0, 505)])
			top_rail.polygon = PackedVector2Array([Vector2(0, 218), Vector2(883, 218), Vector2(879, 229), Vector2(0, 229)])
			bot_rail.polygon = PackedVector2Array([Vector2(0, 501), Vector2(792, 501), Vector2(788, 513), Vector2(0, 513)])
			p_clip.polygon = PackedVector2Array([Vector2(0, 0), Vector2(952, 0), Vector2(790, 505), Vector2(0, 505)])
			title_shade.polygon = PackedVector2Array([Vector2(0, 412), Vector2(820, 412), Vector2(790, 505), Vector2(0, 505)])
			portrait.size = Vector2(665, 475)
			portrait.position = Vector2(28, 60)
			portrait.pivot_offset = Vector2(332, 370)
			title.clip_text = true
			title.add_theme_font_size_override("font_size", 36 if title.text.length() > 22 else 44)
			title.size = Vector2(720, 62)
			title.position = Vector2(44, 416)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			tag.size = Vector2(720, 28)
			tag.position = Vector2(46, 472)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			# Single Right hold_x = 400.0 -> screen x: 490..1280 (top), 400..1280 (bottom) — exact mirror of Left!
			band.polygon = PackedVector2Array([Vector2(90, 225), Vector2(880, 225), Vector2(880, 505), Vector2(0, 505)])
			top_rail.polygon = PackedVector2Array([Vector2(92, 218), Vector2(880, 218), Vector2(880, 229), Vector2(88, 229)])
			bot_rail.polygon = PackedVector2Array([Vector2(1, 501), Vector2(880, 501), Vector2(880, 513), Vector2(-3, 513)])
			p_clip.polygon = PackedVector2Array([Vector2(162, 0), Vector2(880, 0), Vector2(880, 505), Vector2(0, 505)])
			title_shade.polygon = PackedVector2Array([Vector2(30, 412), Vector2(880, 412), Vector2(880, 505), Vector2(0, 505)])
			portrait.size = Vector2(665, 475)
			portrait.position = Vector2(187, 60)
			portrait.pivot_offset = Vector2(332, 370)
			title.clip_text = true
			title.add_theme_font_size_override("font_size", 36 if title.text.length() > 22 else 44)
			title.size = Vector2(720, 62)
			title.position = Vector2(116, 416)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tag.size = Vector2(720, 28)
			tag.position = Vector2(114, 472)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shadow.size = portrait.size
	shadow.position = portrait.position + shadow_off
	shadow.pivot_offset = portrait.pivot_offset


func _trigger_letterbox(hold_sec: float = 1.45) -> void:
	if _letterbox_tween != null:
		_letterbox_tween.kill()
	_letterbox_top.visible = true
	_letterbox_bot.visible = true
	_letterbox_top.offset_bottom = 0.0
	_letterbox_bot.offset_top = 720.0
	_letterbox_tween = create_tween()
	_letterbox_tween.tween_property(_letterbox_top, "offset_bottom", 62.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_letterbox_tween.parallel().tween_property(_letterbox_bot, "offset_top", 658.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_letterbox_tween.tween_interval(hold_sec)
	_letterbox_tween.tween_property(_letterbox_top, "offset_bottom", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_letterbox_tween.parallel().tween_property(_letterbox_bot, "offset_top", 720.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_letterbox_tween.tween_callback(func() -> void:
		_letterbox_top.visible = false
		_letterbox_bot.visible = false
	)


func play_ultimate_cutin(fighter: Fighter) -> void:
	if _cutin_tween != null:
		_cutin_tween.kill()
	_trigger_letterbox(1.50)
	var slot := 0 if fighter.player_index == 1 else 1
	var other := 1 - slot
	_configure_cutin_slot(slot, fighter, false)
	_cutin_panels[slot].visible = true
	_cutin_panels[other].visible = false
	_cutin_clash_divider.visible = false
	_cutin_clash_label.visible = false

	var start_x := -940.0 if slot == 0 else 1340.0
	var hold_x := 0.0 if slot == 0 else 400.0
	var exit_x := -940.0 if slot == 0 else 1340.0

	_cutin_root.visible = true
	_cutin_dim.color.a = 0.0
	if _cutin_fx_bg != null:
		_cutin_fx_bg.start_single(slot, fighter.data.accent_color)
	if _cutin_fx != null:
		_cutin_fx.start_single(slot, fighter.data.accent_color)
	_cutin_panels[slot].position = Vector2(start_x, 0.0)
	_cutin_portraits[slot].scale = Vector2(0.76, 0.76)
	_cutin_portrait_shadows[slot].scale = Vector2(0.76, 0.76)
	_cutin_titles[slot].scale = Vector2(1.85, 1.85)
	AudioManager.play_sfx(&"special_ready", 3.5)
	flash_screen(Color(1.0, 0.98, 0.92), 0.65)

	_cutin_tween = create_tween()
	_cutin_tween.tween_property(_cutin_dim, "color:a", 0.74, 0.08)
	_cutin_tween.parallel().tween_property(_cutin_panels[slot], "position:x", hold_x, 0.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# 3D POP-OUT overshoot right out of the frame!
	_cutin_tween.parallel().tween_property(_cutin_portraits[slot], "scale", Vector2(1.10, 1.10), 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_portrait_shadows[slot], "scale", Vector2(1.14, 1.14), 0.21).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_titles[slot], "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Impact shudder right as the panel slams in!
	_cutin_tween.tween_property(_cutin_panels[slot], "position:y", -8.0, 0.03)
	_cutin_tween.tween_property(_cutin_panels[slot], "position:y", 6.0, 0.03)
	_cutin_tween.tween_property(_cutin_panels[slot], "position:y", 0.0, 0.03)
	_cutin_tween.tween_property(_cutin_portraits[slot], "scale", Vector2(1.18, 1.18), 0.45)
	_cutin_tween.parallel().tween_property(_cutin_portrait_shadows[slot], "scale", Vector2(1.23, 1.23), 0.45)
	_cutin_tween.tween_property(_cutin_panels[slot], "position:x", exit_x, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_cutin_tween.parallel().tween_property(_cutin_dim, "color:a", 0.0, 0.14)
	_cutin_tween.tween_callback(func() -> void:
		if _cutin_fx_bg != null:
			_cutin_fx_bg.stop_fx()
		if _cutin_fx != null:
			_cutin_fx.stop_fx()
		_cutin_root.visible = false
	)


func play_dual_ultimate_cutin(f1: Fighter, f2: Fighter) -> void:
	if _cutin_tween != null:
		_cutin_tween.kill()
	_trigger_letterbox(1.80)
	_configure_cutin_slot(0, f1, true)
	_configure_cutin_slot(1, f2, true)
	_cutin_panels[0].visible = true
	_cutin_panels[1].visible = true
	_cutin_clash_divider.visible = false
	_cutin_clash_label.visible = true
	_cutin_clash_label.text = "OVERDRIVE SHOWDOWN!"

	_cutin_root.visible = true
	_cutin_dim.color.a = 0.0
	if _cutin_fx_bg != null:
		_cutin_fx_bg.start_dual(f1.data.accent_color, f2.data.accent_color)
	if _cutin_fx != null:
		_cutin_fx.start_dual(f1.data.accent_color, f2.data.accent_color)
	_cutin_panels[0].position = Vector2(-720.0, 0.0)
	_cutin_panels[1].position = Vector2(1324.0, 0.0)
	_cutin_portraits[0].scale = Vector2(0.78, 0.78)
	_cutin_portraits[1].scale = Vector2(0.78, 0.78)
	_cutin_portrait_shadows[0].scale = Vector2(0.78, 0.78)
	_cutin_portrait_shadows[1].scale = Vector2(0.78, 0.78)
	_cutin_titles[0].scale = Vector2(1.75, 1.75)
	_cutin_titles[1].scale = Vector2(1.75, 1.75)
	_cutin_clash_label.scale = Vector2(2.6, 2.6)
	_cutin_clash_label.modulate.a = 0.0
	AudioManager.play_sfx(&"special_ready", 4.5)
	flash_screen(Color(1.0, 0.96, 0.72), 0.80)

	_cutin_tween = create_tween()
	_cutin_tween.tween_property(_cutin_dim, "color:a", 0.82, 0.08)
	_cutin_tween.parallel().tween_property(_cutin_panels[0], "position:x", 0.0, 0.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_panels[1], "position:x", 604.0, 0.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_portraits[0], "scale", Vector2(1.08, 1.08), 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_portraits[1], "scale", Vector2(1.08, 1.08), 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_portrait_shadows[0], "scale", Vector2(1.12, 1.12), 0.21).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_portrait_shadows[1], "scale", Vector2(1.12, 1.12), 0.21).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_titles[0], "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_titles[1], "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cutin_tween.parallel().tween_property(_cutin_clash_label, "modulate:a", 1.0, 0.10)
	_cutin_tween.parallel().tween_property(_cutin_clash_label, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Violent clash impact vibration!
	_cutin_tween.tween_property(_cutin_panels[0], "position:y", -10.0, 0.03)
	_cutin_tween.parallel().tween_property(_cutin_panels[1], "position:y", 10.0, 0.03)
	_cutin_tween.tween_property(_cutin_panels[0], "position:y", 7.0, 0.03)
	_cutin_tween.parallel().tween_property(_cutin_panels[1], "position:y", -7.0, 0.03)
	_cutin_tween.tween_property(_cutin_panels[0], "position:y", 0.0, 0.03)
	_cutin_tween.parallel().tween_property(_cutin_panels[1], "position:y", 0.0, 0.03)
	# Intense rival stare-down push-in popping out of the frame!
	_cutin_tween.tween_property(_cutin_portraits[0], "scale", Vector2(1.18, 1.18), 0.52)
	_cutin_tween.parallel().tween_property(_cutin_portraits[1], "scale", Vector2(1.18, 1.18), 0.52)
	_cutin_tween.parallel().tween_property(_cutin_portrait_shadows[0], "scale", Vector2(1.23, 1.23), 0.52)
	_cutin_tween.parallel().tween_property(_cutin_portrait_shadows[1], "scale", Vector2(1.23, 1.23), 0.52)
	_cutin_tween.parallel().tween_property(_cutin_clash_label, "scale", Vector2(1.10, 1.10), 0.52)
	_cutin_tween.tween_property(_cutin_panels[0], "position:x", -720.0, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_cutin_tween.parallel().tween_property(_cutin_panels[1], "position:x", 1324.0, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_cutin_tween.parallel().tween_property(_cutin_clash_label, "modulate:a", 0.0, 0.12)
	_cutin_tween.parallel().tween_property(_cutin_dim, "color:a", 0.0, 0.14)
	_cutin_tween.tween_callback(func() -> void:
		if _cutin_fx_bg != null:
			_cutin_fx_bg.stop_fx()
		if _cutin_fx != null:
			_cutin_fx.stop_fx()
		_cutin_root.visible = false
	)


func _on_round_ended(winner: int, reason: StringName) -> void:
	var title := "K.O."
	var sound: StringName = &"ko"
	var kind: StringName = &"ko"
	var top_badge := ""
	match reason:
		&"TIME":
			title = "TIME OVER"
			sound = &"time_up"
			kind = &"time"
		&"DOUBLE KO":
			title = "DOUBLE K.O."
			kind = &"ko"
			top_badge = "DOUBLE"
		&"DECISION":
			title = "DECISION"
			sound = &"time_up"
			kind = &"time"
		&"NO CONTEST":
			title = "NO CONTEST"
			sound = &"time_up"
			kind = &"time"
	var sub := "FINAL ROUND TIE  •  REPLAY!"
	var target_w := GameState.rounds_to_win_current()
	if winner == 3:
		_rounds_won[0] = mini(_rounds_won[0] + 1, target_w)
		_rounds_won[1] = mini(_rounds_won[1] + 1, target_w)
		_update_markers(0)
		_update_markers(1)
		sub = "TIE  •  BOTH WARRIORS SCORE!"
	elif winner == 1 or winner == 2:
		_rounds_won[winner - 1] += 1
		_update_markers(winner - 1)
		var w_bar: TextureProgressBar = health_bars[winner - 1]
		var max_hp_w := float(_max_health[winner - 1])
		var is_perf_round: bool = (kind == &"ko" and w_bar.value >= max_hp_w - 0.5)
		if is_perf_round and GameState.is_tag_team():
			var thp: Array = _tag_last_hp[winner - 1]
			for hp_v in thp:
				if float(hp_v) < max_hp_w - 0.5:
					is_perf_round = false
					break
		if is_perf_round:
			top_badge = "★  PERFECT  ★"
		sub = "%s WINS THE ROUND" % (name_labels[winner - 1] as Label).text
	elif reason == &"NO CONTEST":
		sub = "NO HITS LANDED"
	if kind == &"ko":
		flash_screen(Color(1.0, 0.88, 0.62), 0.58)
		_trigger_letterbox(maxf(0.85, Balance.ROUND_END_TIME - 0.65))
	if GameState.is_tournament() and (winner == 1 or winner == 2 or winner == 3):
		GameState.tournament_last_scores = _rounds_won.duplicate()
		_announce(title, sub, 0.68, sound, kind, top_badge)
		_play_tournament_score_slam(winner)
	else:
		_announce(title, sub, Balance.ROUND_END_TIME - 0.25, sound, kind, top_badge)


func _announce(text: String, sub_text: String, duration: float, sound: StringName, kind: StringName = &"round", top_badge: String = "") -> void:
	_announce_serial += 1
	var serial := _announce_serial
	if _announce_tween != null:
		_announce_tween.kill()
		_announce_tween = null
	if _announce_out_tween != null:
		_announce_out_tween.kill()
		_announce_out_tween = null
	if _callout_label != null:
		_callout_label.visible = false
	if _impact_fx != null:
		_impact_fx.trigger(kind)

	# Street Fighter-level heavyweight K.O. & READY / SET! / FIGHT! impact lettering!
	var is_ko := (kind == &"ko")
	var is_big := (is_ko or kind == &"fight")
	var base_sz := 184 if is_ko else (164 if kind == &"fight" else (128 if kind == &"set" else (116 if kind == &"ready" else 98)))
	var echo_col := SfxtUi.GOLD_HI

	announcer.anchor_left = 0.0; announcer.anchor_right = 1.0
	announcer.anchor_top = 0.0; announcer.anchor_bottom = 0.0
	announcer.offset_left = 0.0; announcer.offset_right = 0.0
	# Optically centered inside ImpactCalloutFX's framing rails (cy = 336):
	# ALL-CAPS display glyphs + bottom shadow sit ~16px low if box midpoint == 336, so lift box by 16px!
	var ann_top := 196.0 if is_big else 200.0
	var ann_bot := ann_top + 240.0
	announcer.offset_top = ann_top; announcer.offset_bottom = ann_bot
	announcer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announcer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var out_px := 16 if is_ko else (14 if kind == &"fight" else 10)
	var sh_off := Vector2i(8, 10) if is_big else Vector2i(5, 7)
	SfxtUi.style_label(announcer, SfxtUi.font_callout(), base_sz, Color.WHITE, out_px, sh_off)
	SfxtUi.fit_text(announcer, text, 1100.0, base_sz, 58)
	var fitted_sz: int = announcer.get_theme_font_size("font_size")
	var y_off := maxf(0.0, (240.0 - float(fitted_sz)) * 0.5)
	if is_ko:
		echo_col = SfxtUi.GOLD_HI
		# Iconic Street Fighter K.O. molten-gold-to-crimson chrome metallic gradient!
		HudElements.apply_metallic_sheen(announcer, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.CRIMSON, 3.0, 0.88, 0.07, float(fitted_sz), y_off)
		flash_screen(Color(1.0, 0.92, 0.72), 0.52)
	elif kind == &"fight":
		echo_col = SfxtUi.GOLD_HI
		HudElements.apply_metallic_sheen(announcer, Color.WHITE, SfxtUi.GOLD_HI, Color(0.84, 0.24, 0.06), 2.8, 0.85, 0.06, float(fitted_sz), y_off)
		flash_screen(Color(1.0, 0.94, 0.74), 0.36)
	elif kind == &"set":
		echo_col = SfxtUi.GOLD
		HudElements.apply_metallic_sheen(announcer, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.2, 0.68, 0.02, float(fitted_sz), y_off)
	elif kind == &"time":
		echo_col = SfxtUi.CRIMSON_HI
		HudElements.apply_metallic_sheen(announcer, Color.WHITE, SfxtUi.GOLD, SfxtUi.CRIMSON_DARK, 1.9, 0.62, 0.0, float(fitted_sz), y_off)
	else:
		echo_col = SfxtUi.CHROME_HI
		HudElements.apply_metallic_sheen(announcer, Color.WHITE, SfxtUi.CHROME_HI, SfxtUi.CHROME_MID, 1.8, 0.58, 0.0, float(fitted_sz), y_off)

	var vw := maxf(root.size.x, 1280.0)
	announcer.pivot_offset = Vector2(vw * 0.5, 120.0)

	announcer.visible = true
	announcer.modulate.a = 1.0
	announcer.scale = Vector2(2.35, 2.35) if is_ko else (Vector2(2.10, 2.10) if kind == &"fight" else Vector2(1.48, 1.48))

	_announcer_top_tag.visible = (top_badge != "")
	if _announcer_top_tag.visible:
		_announcer_top_tag.anchor_left = 0.0; _announcer_top_tag.anchor_right = 1.0
		_announcer_top_tag.offset_left = 0.0; _announcer_top_tag.offset_right = 0.0
		_announcer_top_tag.offset_top = 186.0; _announcer_top_tag.offset_bottom = 226.0
		_announcer_top_tag.pivot_offset = Vector2(vw * 0.5, 20.0)
		_announcer_top_tag.text = top_badge
		_announcer_top_tag.modulate.a = 1.0
		_announcer_top_tag.scale = Vector2(1.28, 1.28)

	_announcer_echo.anchor_left = 0.0; _announcer_echo.anchor_right = 1.0
	_announcer_echo.offset_left = 0.0; _announcer_echo.offset_right = 0.0
	_announcer_echo.offset_top = ann_top; _announcer_echo.offset_bottom = ann_bot
	_announcer_echo.pivot_offset = Vector2(vw * 0.5, 120.0)
	SfxtUi.style_label(_announcer_echo, SfxtUi.font_callout(), fitted_sz, echo_col, 0, Vector2i.ZERO)
	_announcer_echo.text = text
	_announcer_echo.visible = true
	_announcer_echo.modulate.a = 0.62 if is_big else 0.34
	_announcer_echo.scale = Vector2(1.04, 1.04)

	var has_sub := (sub_text != "")
	sub_announcer.anchor_left = 0.0; sub_announcer.anchor_right = 1.0
	sub_announcer.offset_left = 0.0; sub_announcer.offset_right = 0.0
	sub_announcer.offset_top = 428.0; sub_announcer.offset_bottom = 466.0
	sub_announcer.pivot_offset = Vector2(vw * 0.5, 19.0)
	sub_announcer.text = sub_text
	SfxtUi.style_label(sub_announcer, SfxtUi.font_header(), 18, SfxtUi.BONE, 4, Vector2i(2, 2))
	sub_announcer.visible = has_sub
	sub_announcer.modulate.a = 1.0

	_announce_tween = create_tween()
	if is_big:
		# Heavy Street Fighter steel-stamp slam + crisp 4-tick impact shudder!
		_announce_tween.tween_property(announcer, "scale", Vector2(0.93, 0.93), 0.09).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if _announcer_top_tag.visible:
			_announce_tween.parallel().tween_property(_announcer_top_tag, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_announce_tween.parallel().tween_property(_announcer_echo, "scale", Vector2(1.52, 1.30), 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_announce_tween.parallel().tween_property(_announcer_echo, "modulate:a", 0.0, 0.24)
		_announce_tween.tween_property(announcer, "scale", Vector2(1.04, 1.04), 0.04)
		_announce_tween.parallel().tween_property(announcer, "offset_top", ann_top - 6.0, 0.025)
		_announce_tween.tween_property(announcer, "offset_top", ann_top + 6.0, 0.025)
		_announce_tween.tween_property(announcer, "offset_top", ann_top - 2.0, 0.025)
		_announce_tween.tween_property(announcer, "offset_top", ann_top, 0.025)
		_announce_tween.parallel().tween_property(announcer, "scale", Vector2.ONE, 0.06)
	else:
		_announce_tween.tween_property(announcer, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if _announcer_top_tag.visible:
			_announce_tween.parallel().tween_property(_announcer_top_tag, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_announce_tween.parallel().tween_property(_announcer_echo, "scale", Vector2(1.30, 1.18), 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_announce_tween.parallel().tween_property(_announcer_echo, "modulate:a", 0.0, 0.18)

	AudioManager.play_round_end_sound(sound)
	await _wait(maxf(0.15, duration - 0.13))
	if serial == _announce_serial:
		_announce_out_tween = create_tween()
		_announce_out_tween.parallel().tween_property(announcer, "modulate:a", 0.0, 0.11)
		if _announcer_top_tag.visible:
			_announce_out_tween.parallel().tween_property(_announcer_top_tag, "modulate:a", 0.0, 0.11)
		if _impact_fx != null:
			_announce_out_tween.parallel().tween_property(_impact_fx, "modulate:a", 0.0, 0.11)
		if has_sub:
			_announce_out_tween.parallel().tween_property(sub_announcer, "modulate:a", 0.0, 0.11)
		await _wait(0.12)
	if serial == _announce_serial:
		announcer.visible = false
		announcer.modulate.a = 1.0
		_announcer_top_tag.visible = false
		sub_announcer.visible = false
		sub_announcer.modulate.a = 1.0
		_announcer_echo.visible = false
		if _impact_fx != null:
			_impact_fx.visible = false
			_impact_fx.modulate.a = 1.0

func _build_callout_label() -> void:
	# Pure text-only top-center combat callout (COUNTER!, PARRY!, GUARD CRUSH!) — zero box/pill clutter!
	_callout_label = Label.new()
	_callout_label.name = "CalloutLabel"
	_callout_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_label.visible = false
	_callout_label.offset_left = 420.0
	_callout_label.offset_right = 860.0
	_callout_label.offset_top = 114.0
	_callout_label.offset_bottom = 144.0
	_callout_label.pivot_offset = Vector2(220.0, 15.0)
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	HudElements.apply_aaa_style(_callout_label, HudElements.kinetic_display(), 26, 8, Vector2(3, 3))
	root.add_child(_callout_label)


func _reset_timer_label() -> void:
	if _timer_tween != null:
		_timer_tween.kill()
	_timer_low = false
	_sync_chrome_state()
	timer_label.text = str(Balance.ROUND_TIME)
	timer_label.scale = Vector2.ONE
	timer_label.remove_theme_color_override("font_color")
	if _timer_mat != null:
		_timer_mat.set_shader_parameter(&"top_color", Color(1.0, 0.99, 0.90))
		_timer_mat.set_shader_parameter(&"mid_color", Color(0.98, 0.86, 0.52))
		_timer_mat.set_shader_parameter(&"bot_color", Color(0.80, 0.56, 0.20))
		_timer_mat.set_shader_parameter(&"pulse_amount", 0.0)


func _build_shader_gauges(i: int) -> void:
	# Slanted Liquid-Metal Health Gauge (anchored inside HudChrome's blade-wing channel)
	var hp := ColorRect.new()
	hp.name = "HealthGauge%d" % (i + 1)
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if i == 0:
		hp.offset_left = 96.0
		hp.offset_right = 560.0
	else:
		hp.offset_left = 720.0
		hp.offset_right = 1184.0
	hp.offset_top = 22.0
	hp.offset_bottom = 50.0
	var hp_mat := ShaderMaterial.new()
	hp_mat.shader = GAUGE_SHADER
	hp_mat.set_shader_parameter(&"flip_dir", 0.0 if i == 0 else 1.0)
	hp_mat.set_shader_parameter(&"skew_px", 12.0)
	hp_mat.set_shader_parameter(&"bar_size", Vector2(464.0, 28.0))
	hp_mat.set_shader_parameter(&"is_meter", 0.0)
	hp_mat.set_shader_parameter(&"fill_ratio", 1.0)
	hp_mat.set_shader_parameter(&"trail_ratio", 1.0)
	hp.material = hp_mat
	root.add_child(hp)
	root.move_child(hp, 1 + i)
	_hp_gauges.append(hp)
	_hp_mats.append(hp_mat)

	# Slanted 4-Segment Super Meter Gauge (bottom corners)
	var mg := ColorRect.new()
	mg.name = "MeterGauge%d" % (i + 1)
	mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if i == 0:
		mg.offset_left = 30.0
		mg.offset_right = 374.0
	else:
		mg.offset_left = 906.0
		mg.offset_right = 1250.0
	mg.offset_top = 674.0
	mg.offset_bottom = 694.0
	var mg_mat := ShaderMaterial.new()
	mg_mat.shader = GAUGE_SHADER
	mg_mat.set_shader_parameter(&"flip_dir", 0.0 if i == 0 else 1.0)
	mg_mat.set_shader_parameter(&"skew_px", 10.0)
	mg_mat.set_shader_parameter(&"bar_size", Vector2(344.0, 20.0))
	mg_mat.set_shader_parameter(&"is_meter", 1.0)
	mg_mat.set_shader_parameter(&"fill_ratio", 0.0)
	mg_mat.set_shader_parameter(&"trail_ratio", 0.0)
	mg.material = mg_mat
	root.add_child(mg)
	root.move_child(mg, 1 + i)
	_meter_gauges.append(mg)
	_meter_mats.append(mg_mat)

	# Forged-Steel Slanted Guard Gauge fused cleanly onto the lower lip of the Health Bar (Champion Name sits cleanly below!)
	var gg := HudElements.GuardGauge.new(i == 1)
	gg.name = "GuardGauge%d" % (i + 1)
	gg.offset_top = 53.0
	gg.offset_bottom = 64.0
	gg.offset_left = 96.0 if i == 0 else 904.0
	gg.offset_right = 376.0 if i == 0 else 1184.0
	root.add_child(gg)
	_guard_gauges.append(gg)

	var rage := Label.new()
	rage.name = "RageLabel%d" % (i + 1)
	rage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rage.visible = false
	rage.text = "RAGE +12%"
	rage.offset_top = 65.0
	rage.offset_bottom = 87.0
	if i == 0:
		rage.offset_left = 324.0
		rage.offset_right = 462.0
		rage.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		rage.offset_left = 818.0
		rage.offset_right = 956.0
		rage.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rage.add_theme_font_size_override("font_size", 14)
	rage.add_theme_color_override("font_color", Color(1.0, 0.34, 0.22))
	rage.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.04, 1.0))
	rage.add_theme_constant_override("outline_size", 5)
	root.add_child(rage)
	_rage_labels.append(rage)

	var turf_box := HBoxContainer.new()
	turf_box.name = "HomeTurfBadge%d" % (i + 1)
	turf_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turf_box.visible = false
	turf_box.add_theme_constant_override("separation", 5)
	turf_box.offset_top = 93.0
	turf_box.offset_bottom = 113.0
	if i == 0:
		turf_box.offset_left = 102.0
		turf_box.offset_right = 468.0
		turf_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	else:
		turf_box.offset_left = 812.0
		turf_box.offset_right = 1178.0
		turf_box.alignment = BoxContainer.ALIGNMENT_END
	var badge_icon := TextureRect.new()
	badge_icon.texture = HOME_TURF_BADGE_TEX
	badge_icon.custom_minimum_size = Vector2(20.0, 20.0)
	badge_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var turf_lbl := Label.new()
	turf_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudElements.apply_aaa_style(turf_lbl, HudElements.studio_caps(), 12, 5, Vector2(1, 2))
	turf_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	if i == 0:
		turf_box.add_child(badge_icon)
		turf_box.add_child(turf_lbl)
	else:
		turf_box.add_child(turf_lbl)
		turf_box.add_child(badge_icon)
	root.add_child(turf_box)
	_home_turf_boxes.append(turf_box)
	_home_turf_labels.append(turf_lbl)


func _build_portrait_medallion(i: int) -> void:
	# Razor-sharp octagonal clip sitting cleanly inside HudChrome's forged gold/steel warrior crest!
	var holder := Control.new()
	holder.name = "PortraitFrame%d" % (i + 1)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if i == 0:
		holder.offset_left = 22.0
		holder.offset_right = 90.0
	else:
		holder.offset_left = 1190.0
		holder.offset_right = 1258.0
	holder.offset_top = 18.0
	holder.offset_bottom = 86.0
	root.add_child(holder)
	_portrait_holders.append(holder)

	var mask := Polygon2D.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.polygon = PackedVector2Array([
		Vector2(10, 0), Vector2(58, 0), Vector2(68, 10), Vector2(68, 58),
		Vector2(58, 68), Vector2(10, 68), Vector2(0, 58), Vector2(0, 10),
	])
	holder.add_child(mask)

	var tex_rect := TextureRect.new()
	tex_rect.position = Vector2(0.0, 2.0)
	tex_rect.size = Vector2(68.0, 82.0)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.flip_h = (i == 1)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(tex_rect)
	_portrait_textures.append(tex_rect)


func _set_portrait_medallion(i: int, warrior: WarriorData) -> void:
	if i < 0 or i >= _portrait_textures.size() or warrior == null:
		return
	var tr := _portrait_textures[i]
	if warrior.cutin_texture != null:
		tr.texture = warrior.cutin_texture
	elif warrior.sprite_frames != null and warrior.sprite_frames.has_animation(&"idle"):
		tr.texture = warrior.sprite_frames.get_frame_texture(&"idle", 0)
	else:
		tr.texture = null


func _build_markers(i: int) -> void:
	var box: HBoxContainer = round_markers[i]
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var count := 0 if GameState.is_training() else mini(GameState.rounds_to_win_current(), 5)
	box.add_theme_constant_override("separation", 3 if count >= 5 else 6)
	for k in count:
		var gem := HudElements.RoundGem.new()
		if count >= 5:
			gem.custom_minimum_size = Vector2(18.0, 18.0)
		box.add_child(gem)


func _update_markers(i: int) -> void:
	var box: HBoxContainer = round_markers[i]
	var markers := box.get_children()
	for k in markers.size():
		var gem := markers[k] as HudElements.RoundGem
		if gem != null:
			gem.set_won(k < _rounds_won[i])


func _build_cooldown_icons(i: int) -> void:
	var box := HBoxContainer.new()
	box.name = "SkillCooldowns%d" % (i + 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 5)
	box.offset_top = 640.0
	box.offset_bottom = 664.0
	if i == 0:
		box.offset_left = 28.0
		box.offset_right = 330.0
	else:
		box.offset_left = 950.0
		box.offset_right = 1252.0
		box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(box)

	var pips: Dictionary = _cooldown_pips[i]
	for slot in SKILL_SLOTS:
		var key: StringName = slot["key"]
		var tag: String = slot["tag"]
		var pip := HudElements.SkillPip.new(tag)
		box.add_child(pip)
		pips[key] = pip

	# Matching Chamfered Burst Pip aligned flush with the 5 Skill Pips & Super Meter below!
	var bp := HudElements.SkillPip.new("BURST", 64.0, true)
	bp.name = "BurstPip%d" % (i + 1)
	bp.offset_top = 640.0
	bp.offset_bottom = 662.0
	if i == 0:
		bp.offset_left = 314.0
		bp.offset_right = 378.0
	else:
		bp.offset_left = 902.0
		bp.offset_right = 966.0
	bp.set_cooldown(false, 0.0, "BURST", 0.0)
	root.add_child(bp)
	_burst_pips.append(bp)

	# Open Diegetic Champion Passive Crest & Track cleanly docked above the Skill Pips!
	var pe := HudElements.PassiveEmblem.new(i == 1)
	pe.name = "PassiveEmblem%d" % (i + 1)
	pe.offset_top = 608.0
	pe.offset_bottom = 634.0
	if i == 0:
		pe.offset_left = 28.0
		pe.offset_right = 238.0
	else:
		pe.offset_left = 1042.0
		pe.offset_right = 1252.0
	root.add_child(pe)
	_passive_emblems.append(pe)


func _build_combo_label(i: int) -> void:
	var plate := HudElements.ComboPlate.new(i == 1)
	plate.name = "ComboPlate%d" % (i + 1)
	plate.visible = false
	plate.position = Vector2(28.0 if i == 0 else 952.0, 166.0)
	root.add_child(plate)
	_combo_plates.append(plate)

	var mv := Label.new()
	mv.name = "MoveLabel%d" % (i + 1)
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.visible = false
	mv.offset_top = 116.0
	mv.offset_bottom = 142.0
	if i == 0:
		mv.offset_left = 28.0
		mv.offset_right = 388.0
		mv.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		mv.pivot_offset = Vector2(0.0, 13.0)
	else:
		mv.offset_left = 892.0
		mv.offset_right = 1252.0
		mv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mv.pivot_offset = Vector2(360.0, 13.0)
	HudElements.apply_aaa_style(mv, HudElements.kinetic_name(), 17, 6, Vector2(2, 2))
	mv.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
	mv.add_theme_constant_override("outline_size", 5)
	root.add_child(mv)
	_move_labels.append(mv)

	# Dedicated Passive Callout label (never overwritten by MoveLabel!)
	var pv := Label.new()
	pv.name = "PassiveLabel%d" % (i + 1)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.visible = false
	pv.offset_top = 142.0
	pv.offset_bottom = 164.0
	if i == 0:
		pv.offset_left = 28.0
		pv.offset_right = 388.0
		pv.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		pv.pivot_offset = Vector2(0.0, 11.0)
	else:
		pv.offset_left = 892.0
		pv.offset_right = 1252.0
		pv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pv.pivot_offset = Vector2(360.0, 11.0)
	HudElements.apply_aaa_style(pv, HudElements.studio_caps(), 14, 5, Vector2(1, 2))
	root.add_child(pv)
	_passive_labels.append(pv)

	# Dedicated Per-Side Callout label (COUNTER! / PUNISH! / JUST PARRY! / FIRST ATTACK!)
	var sc := Label.new()
	sc.name = "SideCallout%d" % (i + 1)
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc.visible = false
	sc.offset_top = 262.0
	sc.offset_bottom = 298.0
	if i == 0:
		sc.offset_left = 28.0
		sc.offset_right = 360.0
		sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sc.pivot_offset = Vector2(0.0, 18.0)
	else:
		sc.offset_left = 920.0
		sc.offset_right = 1252.0
		sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sc.pivot_offset = Vector2(332.0, 18.0)
	HudElements.apply_aaa_style(sc, HudElements.kinetic_display(), 26, 7, Vector2(2, 3))
	root.add_child(sc)
	_side_callouts.append(sc)


func _sync_health_trail_immediate(i: int, value: float) -> void:
	var old_tw: Tween = _trail_tweens[i]
	if old_tw != null:
		old_tw.kill()
		_trail_tweens[i] = null
	var ratio := clampf(value / maxf(_max_health[i], 1.0), 0.0, 1.0)
	_hp_trail_ratios[i] = ratio
	_hp_mats[i].set_shader_parameter(&"trail_ratio", ratio)


func _animate_health_trail(i: int, value: float) -> void:
	var old_tw: Tween = _trail_tweens[i]
	if old_tw != null:
		old_tw.kill()
	var target_ratio := clampf(value / maxf(_max_health[i], 1.0), 0.0, 1.0)
	var start_ratio: float = maxf(_hp_trail_ratios[i], target_ratio)
	var mat: ShaderMaterial = _hp_mats[i]
	var tw := create_tween()
	tw.tween_interval(0.28)
	tw.tween_method(func(v: float) -> void:
		_hp_trail_ratios[i] = v
		mat.set_shader_parameter(&"trail_ratio", v)
	, start_ratio, target_ratio, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_trail_tweens[i] = tw


func _build_screen_flash() -> void:
	_screen_flash = ColorRect.new()
	_screen_flash.name = "ScreenFlash"
	_screen_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	root.add_child(_screen_flash)


func _build_cutin_overlay() -> void:
	# Cinematic widescreen black letterbox bars for Ultimate cutscenes!
	_letterbox_top = ColorRect.new()
	_letterbox_top.name = "LetterboxTop"
	_letterbox_top.offset_left = 0.0
	_letterbox_top.offset_right = 1280.0
	_letterbox_top.offset_top = 0.0
	_letterbox_top.offset_bottom = 0.0
	_letterbox_top.color = Color(0.02, 0.02, 0.04, 0.96)
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_top.visible = false
	root.add_child(_letterbox_top)

	_letterbox_bot = ColorRect.new()
	_letterbox_bot.name = "LetterboxBot"
	_letterbox_bot.offset_left = 0.0
	_letterbox_bot.offset_right = 1280.0
	_letterbox_bot.offset_top = 720.0
	_letterbox_bot.offset_bottom = 720.0
	_letterbox_bot.color = Color(0.02, 0.02, 0.04, 0.96)
	_letterbox_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_bot.visible = false
	root.add_child(_letterbox_bot)

	_cutin_root = Control.new()
	_cutin_root.name = "UltimateCutIn"
	_cutin_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutin_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.visible = false
	root.add_child(_cutin_root)

	_cutin_dim = ColorRect.new()
	_cutin_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutin_dim.color = Color(0.0, 0.0, 0.0, 0.0)
	_cutin_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_dim)

	for slot in 2:
		var panel := Control.new()
		panel.size = Vector2(900, 720)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cutin_root.add_child(panel)
		_cutin_panels.append(panel)

		var band := Polygon2D.new()
		band.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		panel.add_child(band)
		_cutin_bands.append(band)

		# Animated jagged battle-worn noir cloth cut-in frame exclusively for Kei!
		var k_banner := AnimatedSprite2D.new()
		var k_sf := load("res://assets/sprites/fx/kei_cutin_banner_frames.tres") as SpriteFrames
		if k_sf != null:
			k_banner.sprite_frames = k_sf
		k_banner.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		k_banner.visible = false
		panel.add_child(k_banner)
		_cutin_kei_banners.append(k_banner)

		# Luminous energy flare behind the champion portrait
		var glow := ColorRect.new()
		glow.position = Vector2(0, 175)
		glow.size = Vector2(900, 340)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glow_mat := CanvasItemMaterial.new()
		glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = glow_mat
		band.add_child(glow)
		_cutin_glows.append(glow)

		var lines: Array[ColorRect] = []
		for s in 7:
			var line := ColorRect.new()
			line.size = Vector2(820.0 - s * 40.0, 4.0 + (s % 3) * 3.0)
			line.position = Vector2(10.0 + s * 22.0, 196.0 + s * 46.0)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			band.add_child(line)
			lines.append(line)
		_cutin_speed_lines[slot] = lines

		var top_rail := Polygon2D.new()
		top_rail.z_index = 1
		panel.add_child(top_rail)
		_cutin_top_rails.append(top_rail)

		# 3D FRAME-BREAK POP-OUT CLIP (z_index = 3: IN FRONT of ribbon, top rail, AND bg speed-lines/top-rail glow!)
		var p_clip := Polygon2D.new()
		p_clip.z_index = 3
		p_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		panel.add_child(p_clip)
		_cutin_portrait_clips.append(p_clip)

		var shadow := TextureRect.new()
		shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p_clip.add_child(shadow)
		_cutin_portrait_shadows.append(shadow)

		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p_clip.add_child(portrait)
		_cutin_portraits.append(portrait)

		# Sleek slanted dark bottom title strip matching the exact ribbon polygon!
		var title_shade := Polygon2D.new()
		title_shade.color = Color(0.03, 0.02, 0.06, 0.72)
		p_clip.add_child(title_shade)
		_cutin_title_shades.append(title_shade)

		var bot_rail := Polygon2D.new()
		bot_rail.z_index = 4
		panel.add_child(bot_rail)
		_cutin_bot_rails.append(bot_rail)

		var title := Label.new()
		title.z_index = 6
		title.pivot_offset = Vector2(280, 30)
		HudElements.apply_aaa_style(title, HudElements.kinetic_display(), 44, 11, Vector2(3, 4))
		HudElements.apply_metallic_sheen(title, Color(1.0, 0.99, 0.86), Color(1.0, 0.82, 0.28), Color(0.84, 0.44, 0.10), 2.4, 0.72, 0.04, 48.0)
		panel.add_child(title)
		_cutin_titles.append(title)

		var tag := Label.new()
		tag.z_index = 6
		HudElements.apply_aaa_style(tag, HudElements.studio_caps(), 16, 6, Vector2(2, 2))
		tag.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
		panel.add_child(tag)
		_cutin_tags.append(tag)

	# Background FX layer (z_index = 2: halos, scrolling speed-lines, & top rail glow strictly BEHIND bust!)
	_cutin_fx_bg = CutinFxLayer.new()
	_cutin_fx_bg.name = "CutinFxBg"
	_cutin_fx_bg.is_foreground = false
	_cutin_fx_bg.z_index = 2
	_cutin_fx_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutin_fx_bg.visible = false
	_cutin_root.add_child(_cutin_fx_bg)

	# Foreground FX layer (z_index = 5: bottom rail glow, center crackling lightning fissure, clash rings & sparks!)
	_cutin_fx = CutinFxLayer.new()
	_cutin_fx.name = "CutinFxLayer"
	_cutin_fx.is_foreground = true
	_cutin_fx.z_index = 5
	_cutin_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cutin_fx.visible = false
	_cutin_root.add_child(_cutin_fx)

	# Glowing diagonal clash divider (kept hidden in favor of live crackling lightning fissure)
	_cutin_clash_divider = Polygon2D.new()
	_cutin_clash_divider.polygon = PackedVector2Array([
		Vector2(670, 155), Vector2(688, 155), Vector2(616, 535), Vector2(598, 535)
	])
	_cutin_clash_divider.color = Color(1.0, 0.96, 0.55, 1.0)
	_cutin_clash_divider.visible = false
	_cutin_root.add_child(_cutin_clash_divider)

	_cutin_clash_label = Label.new()
	_cutin_clash_label.z_index = 6
	_cutin_clash_label.text = "ULTIMATE CLASH!"
	_cutin_clash_label.position = Vector2(180, 88)
	_cutin_clash_label.size = Vector2(920, 86)
	_cutin_clash_label.pivot_offset = Vector2(460, 43)
	_cutin_clash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutin_clash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_cutin_clash_label, SfxtUi.font_callout(), 66, Color.WHITE, 14, Vector2i(5, 7))
	HudElements.apply_metallic_sheen(_cutin_clash_label, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.CRIMSON, 3.0, 0.86, 0.08, 66.0, 4.0)
	_cutin_clash_label.visible = false
	_cutin_root.add_child(_cutin_clash_label)


func _wait(seconds: float) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.start(seconds)
	await timer.timeout
	timer.queue_free()


class IntroBannerChrome extends Control:
	var left_col := SfxtUi.GOLD
	var right_col := SfxtUi.CRIMSON
	var _t := 0.0

	func trigger(p1_c: Color, p2_c: Color) -> void:
		left_col = p1_c
		right_col = p2_c
		_t = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		# Brand-new centered animated Clash Crest (NO horizontal rectangle banner!)
		var cx := size.x * 0.5
		var cy := 340.0
		var p := ease(clampf(_t * 4.5, 0.0, 1.0), 0.25)

		# Localized soft radial dark spotlight strictly behind the centered VS text
		for si in 6:
			var frac := 1.0 - float(si) / 6.0
			draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, 0.26))
			draw_circle(Vector2.ZERO, 440.0 * frac * p, Color(0.015, 0.015, 0.022, 0.14))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Animated forged center diamond emblem behind VS
		var dr := 46.0 * p
		var diamond := PackedVector2Array([
			Vector2(cx, cy - dr), Vector2(cx + dr * 0.85, cy),
			Vector2(cx, cy + dr), Vector2(cx - dr * 0.85, cy),
		])
		draw_colored_polygon(diamond, Color(0.03, 0.03, 0.045, 0.86))
		SfxtUi.draw_poly_outline(self, diamond, SfxtUi.GOLD_HI, 2.2)

		# Outer pulsing faint diamond ring
		var r2 := dr + 12.0 + sin(_t * 5.0) * 3.0
		var d2 := PackedVector2Array([
			Vector2(cx, cy - r2), Vector2(cx + r2 * 0.85, cy),
			Vector2(cx, cy + r2), Vector2(cx - r2 * 0.85, cy),
		])
		SfxtUi.draw_poly_outline(self, d2, Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.35), 1.2)

		# Dual animated tapered kinetic spear-lines radiating left (Gold) and right (Crimson)
		var reach := 430.0 * p
		if reach > 20.0:
			var l_spear := PackedVector2Array([
				Vector2(cx - dr * 0.95, cy - 2.2), Vector2(cx - dr * 0.95 - reach, cy),
				Vector2(cx - dr * 0.95, cy + 2.2),
			])
			draw_polygon(l_spear, PackedColorArray([SfxtUi.GOLD_HI, Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.0), SfxtUi.GOLD]))
			var r_spear := PackedVector2Array([
				Vector2(cx + dr * 0.95, cy - 2.2), Vector2(cx + dr * 0.95 + reach, cy),
				Vector2(cx + dr * 0.95, cy + 2.2),
			])
			draw_polygon(r_spear, PackedColorArray([SfxtUi.CRIMSON_HI, Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.0), SfxtUi.CRIMSON]))

		# Subtle diagonal accent blades flanking the center diamond
		var slash_len := 88.0 * p
		draw_line(Vector2(cx - 26.0, cy + slash_len * 0.7), Vector2(cx + 26.0, cy - slash_len * 0.7), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.32), 1.5, true)


class ImpactCalloutFX extends Control:
	var kind: StringName = &"round"
	var _t := 0.0

	func trigger(callout_kind: StringName) -> void:
		kind = callout_kind
		_t = 0.0
		visible = true
		modulate.a = 1.0
		queue_redraw()

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		# Clean AAA Tekken 8 / SF6 Broadcast Motion Graphics (ZERO spiky cartoon starbursts or wobbly blobs!)
		var w := size.x
		var cx := w * 0.5
		var cy := 336.0
		var p := ease(clampf(_t * 6.5, 0.0, 1.0), 0.22)
		var is_ko := (kind == &"ko")
		var is_fight := (kind == &"fight")
		var is_ready := (kind == &"ready" or kind == &"set")
		var is_big := is_ko or is_fight
		var accent := SfxtUi.CRIMSON if is_ko else (SfxtUi.GOLD_HI if (is_fight or kind == &"set") else SfxtUi.CHROME_HI)
		var hi_col := SfxtUi.CRIMSON_HI if is_ko else SfxtUi.GOLD_HI

		# 1. Soft feather-edged dark cinema contrast band strictly behind the lettering (guarantees readability over any stage)
		var band_h := 112.0 if is_big else 76.0
		var b_a := (0.64 if is_big else 0.48) * p
		var c_mid := Color(0.012, 0.012, 0.018, b_a)
		var c_out := Color(0.012, 0.012, 0.018, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, cy - band_h), Vector2(w, cy - band_h), Vector2(w, cy), Vector2(0.0, cy)]),
			PackedColorArray([c_out, c_out, c_mid, c_mid])
		)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, cy), Vector2(w, cy), Vector2(w, cy + band_h), Vector2(0.0, cy + band_h)]),
			PackedColorArray([c_mid, c_mid, c_out, c_out])
		)

		# 2. Animated precision architectural framing hairlines (top & bottom) drawing smoothly outward from center
		var rule_off := 88.0 if is_big else 60.0
		var rule_reach := (420.0 if is_big else 290.0) * p
		var r_a := 0.72 if is_big else 0.52
		for sy in [cy - rule_off, cy + rule_off]:
			draw_polygon(
				PackedVector2Array([Vector2(cx, sy - 1.0), Vector2(cx - rule_reach, sy), Vector2(cx, sy + 1.0)]),
				PackedColorArray([Color(accent.r, accent.g, accent.b, r_a), Color(accent.r, accent.g, accent.b, 0.0), Color(accent.r, accent.g, accent.b, r_a)])
			)
			draw_polygon(
				PackedVector2Array([Vector2(cx, sy - 1.0), Vector2(cx + rule_reach, sy), Vector2(cx, sy + 1.0)]),
				PackedColorArray([Color(accent.r, accent.g, accent.b, r_a), Color(accent.r, accent.g, accent.b, 0.0), Color(accent.r, accent.g, accent.b, r_a)])
			)
			# Crisp traveling brushed-silver catchlight glinting symmetrically along both framing rails
			var gl := fposmod(_t * 1.6, 1.0)
			var gx := rule_reach * gl
			var ga := sin(gl * PI) * 0.75
			if gx > 6.0 and ga > 0.02:
				draw_line(Vector2(cx - gx - 18.0, sy), Vector2(cx - gx + 18.0, sy), Color(1.0, 0.99, 0.94, ga), 2.2, true)
				draw_line(Vector2(cx + gx - 18.0, sy), Vector2(cx + gx + 18.0, sy), Color(1.0, 0.99, 0.94, ga), 2.2, true)

		# 3. Impact-specific clean broadcast motion beat (NO cartoon starbursts!)
		if is_big:
			# Edge-to-edge razor cinema light-shear flare collapsing cleanly from 32px -> 0px on impact
			var sh_t := clampf(_t * 4.2, 0.0, 1.0)
			var sh_a := (1.0 - sh_t)
			if sh_a > 0.02:
				var half_h := 28.0 * sh_a * sh_a
				draw_polygon(
					PackedVector2Array([Vector2(0.0, cy - half_h), Vector2(w, cy - half_h), Vector2(w, cy + half_h), Vector2(0.0, cy + half_h)]),
					PackedColorArray([
						Color(accent.r, accent.g, accent.b, 0.0), Color(accent.r, accent.g, accent.b, 0.0),
						Color(accent.r, accent.g, accent.b, 0.0), Color(accent.r, accent.g, accent.b, 0.0),
					])
				)
				draw_line(Vector2(0.0, cy), Vector2(w, cy), Color(accent.r, accent.g, accent.b, sh_a * 0.55), half_h * 2.0 + 4.0, true)
				draw_line(Vector2(cx - 560.0 * (0.4 + 0.6 * sh_t), cy), Vector2(cx + 560.0 * (0.4 + 0.6 * sh_t), cy), Color(1.0, 0.99, 0.94, sh_a * 0.92), maxf(1.5, half_h * 0.65), true)

			# Clean precision circular shockwave ring expanding smoothly outward and fading cleanly
			var ring_t := clampf(_t * 2.4, 0.0, 1.0)
			var ring_a := (1.0 - ring_t) * 0.78
			if ring_a > 0.02:
				var rad := 54.0 + ease(ring_t, 0.30) * 290.0
				draw_arc(Vector2(cx, cy), rad, 0.0, TAU, 64, Color(hi_col.r, hi_col.g, hi_col.b, ring_a), 2.8 * (1.0 - ring_t * 0.6), true)
				draw_arc(Vector2(cx, cy), rad * 0.82, 0.0, TAU, 48, Color(1.0, 0.99, 0.95, ring_a * 0.55), 1.4, true)

			# Fast horizontal micro-sparks zipping crisply past center (6 clean motion streaks)
			var sp_t := clampf(_t * 3.0, 0.0, 1.0)
			var sp_a := (1.0 - sp_t) * 0.85
			if sp_a > 0.02:
				var y_offs := [-54.0, -28.0, -10.0, 14.0, 34.0, 58.0]
				for idx in y_offs.size():
					var dir_x := -1.0 if (idx % 2 == 0) else 1.0
					var dist := 90.0 + sp_t * (240.0 + float(idx) * 32.0)
					var ln := (42.0 + float(idx % 3) * 18.0) * (1.0 - sp_t * 0.5)
					var py := cy + float(y_offs[idx])
					draw_line(Vector2(cx + dir_x * dist, py), Vector2(cx + dir_x * (dist + ln), py), Color(1.0, 0.98, 0.90, sp_a), 1.8, true)
		elif is_ready:
			# Crisp tightening vertical bracket ticks snapping cleanly inward on READY / SET!
			var snap := 1.0 - ease(clampf(_t * 5.2, 0.0, 1.0), 0.24)
			var bx := 230.0 + snap * 120.0
			var bh := 22.0
			var bc := Color(accent.r, accent.g, accent.b, 0.78)
			draw_line(Vector2(cx - bx, cy - bh), Vector2(cx - bx, cy + bh), bc, 2.2, true)
			draw_line(Vector2(cx + bx, cy - bh), Vector2(cx + bx, cy + bh), bc, 2.2, true)


class TournamentScoreOverlay extends Control:
	## Sculptural open-air Tournament set-score overlay (ZERO opaque banner box — fighters stay fully visible!)
	var _t := 0.0
	var _winner := 1
	var _s1 := 0
	var _s2 := 0
	var _target := 4
	var _p1_lbl: Label
	var _p2_lbl: Label
	var _s1_lbl: Label
	var _s2_lbl: Label
	var _mp_lbl: Label
	var _tw: Tween

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		# Crisp player callsigns floating cleanly above each sculptural numeral
		_p1_lbl = Label.new()
		_p1_lbl.offset_left = 360.0; _p1_lbl.offset_right = 612.0
		_p1_lbl.offset_top = 216.0; _p1_lbl.offset_bottom = 242.0
		_p1_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_p1_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_p1_lbl.clip_text = true
		SfxtUi.style_label(_p1_lbl, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 5, Vector2i(2, 2))
		add_child(_p1_lbl)

		_p2_lbl = Label.new()
		_p2_lbl.offset_left = 668.0; _p2_lbl.offset_right = 920.0
		_p2_lbl.offset_top = 216.0; _p2_lbl.offset_bottom = 242.0
		_p2_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_p2_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_p2_lbl.clip_text = true
		SfxtUi.style_label(_p2_lbl, SfxtUi.font_header(), 14, SfxtUi.CRIMSON_HI, 5, Vector2i(2, 2))
		add_child(_p2_lbl)

		# Monumental open-air forged metallic score numerals (readable over any arena without a dark box!)
		_s1_lbl = Label.new()
		_s1_lbl.offset_left = 448.0; _s1_lbl.offset_right = 604.0
		_s1_lbl.offset_top = 240.0; _s1_lbl.offset_bottom = 382.0
		_s1_lbl.pivot_offset = Vector2(78.0, 71.0)
		_s1_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_s1_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_s1_lbl, HudElements.kinetic_display(), 108, 14, Vector2(5, 7))
		HudElements.apply_metallic_sheen(_s1_lbl, Color(1.0, 0.99, 0.90), SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.68, 0.0, 108.0, 8.0)
		add_child(_s1_lbl)

		_s2_lbl = Label.new()
		_s2_lbl.offset_left = 676.0; _s2_lbl.offset_right = 832.0
		_s2_lbl.offset_top = 240.0; _s2_lbl.offset_bottom = 382.0
		_s2_lbl.pivot_offset = Vector2(78.0, 71.0)
		_s2_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_s2_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_s2_lbl, HudElements.kinetic_display(), 108, 14, Vector2(5, 7))
		HudElements.apply_metallic_sheen(_s2_lbl, Color(1.0, 0.95, 0.92), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.8, 0.66, 0.04, 108.0, 8.0)
		add_child(_s2_lbl)

		# Open-air Match Point / Set Decided floating stamp beneath the diamond progress pips
		_mp_lbl = Label.new()
		_mp_lbl.offset_left = 240.0; _mp_lbl.offset_right = 1040.0
		_mp_lbl.offset_top = 416.0; _mp_lbl.offset_bottom = 456.0
		_mp_lbl.pivot_offset = Vector2(400.0, 20.0)
		_mp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_mp_lbl, SfxtUi.font_display(), 28, 8, Vector2(3, 4))
		HudElements.apply_metallic_sheen(_mp_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.2, 0.72, 0.02, 28.0, 2.0)
		add_child(_mp_lbl)

	func trigger(p1_name: String, p2_name: String, s1: int, s2: int, target: int, winner: int) -> void:
		_t = 0.0
		_winner = winner
		_s1 = s1; _s2 = s2; _target = clampi(target, 1, 7)
		_p1_lbl.text = p1_name.to_upper()
		_p2_lbl.text = p2_name.to_upper()
		_s1_lbl.text = str(s1)
		_s2_lbl.text = str(s2)

		var is_set_win := (s1 >= _target or s2 >= _target)
		var is_mp := (not is_set_win) and (s1 == _target - 1 or s2 == _target - 1)
		_mp_lbl.visible = is_mp or is_set_win
		if is_set_win:
			_mp_lbl.text = "★   TOURNAMENT SET DECIDED   ★"
		elif s1 == _target - 1 and s2 == _target - 1:
			_mp_lbl.text = "★   DOUBLE MATCH POINT   ★"
		elif is_mp:
			_mp_lbl.text = "★   MATCH POINT  •  %s   ★" % (p1_name.to_upper() if s1 == _target - 1 else p2_name.to_upper())

		visible = true
		modulate.a = 1.0
		if _tw != null:
			_tw.kill()
		_tw = create_tween().set_parallel(true)
		var win_lbl := _s1_lbl if winner == 1 else _s2_lbl
		var other_lbl := _s2_lbl if winner == 1 else _s1_lbl
		win_lbl.scale = Vector2(2.35, 2.35)
		other_lbl.scale = Vector2(0.86, 0.86)
		_tw.tween_property(win_lbl, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tw.tween_property(other_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if _mp_lbl.visible:
			_mp_lbl.scale = Vector2(1.42, 0.82)
			_tw.tween_property(_mp_lbl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func fade_out() -> void:
		if not visible:
			return
		var ftw := create_tween()
		ftw.tween_property(self, "modulate:a", 0.0, 0.20)
		ftw.tween_callback(func(): visible = false; modulate.a = 1.0)

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw_diamond(center: Vector2, r: float, fill: Color, border: Color, bw: float = 1.6) -> void:
		var pts := PackedVector2Array([
			center + Vector2(0.0, -r),
			center + Vector2(r * 0.92, 0.0),
			center + Vector2(0.0, r),
			center + Vector2(-r * 0.92, 0.0),
		])
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, border, bw, true)

	func _draw() -> void:
		var cx := 640.0
		var cy := 312.0
		var entry := ease(clampf(_t * 6.5, 0.0, 1.0), 0.24)
		var acc := SfxtUi.GOLD_HI if _winner == 1 else SfxtUi.CRIMSON_HI
		var wx := 526.0 if _winner == 1 else 754.0

		# 1. Forged Center Diamond Crest + delicate outward-tapering steel hairlines (NO opaque box!)
		var wing := 165.0 * entry
		draw_line(Vector2(cx - 24.0, cy), Vector2(cx - 24.0 - wing, cy), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.32 * entry), 1.5, true)
		draw_line(Vector2(cx + 24.0, cy), Vector2(cx + 24.0 + wing, cy), Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.32 * entry), 1.5, true)
		_draw_diamond(Vector2(cx, cy), 12.0 * entry, Color(0.04, 0.04, 0.055, 0.90), SfxtUi.CHROME_HI, 2.0)
		_draw_diamond(Vector2(cx, cy), 5.2 * entry, acc, Color(1.0, 0.98, 0.90, 0.92), 1.0)

		# 2. Forged Diamond Round-Progress Pips directly beneath each player's numeral (y = 392)
		var pip_y := 392.0
		var pip_step := 22.0 if _target <= 4 else 18.0
		var pip_r := 7.2 if _target <= 4 else 6.0
		for side in 2:
			var won := _s1 if side == 0 else _s2
			var base_x := 526.0 if side == 0 else 754.0
			var span := float(_target - 1) * pip_step
			var side_acc := SfxtUi.GOLD_HI if side == 0 else SfxtUi.CRIMSON_HI
			var side_deep := SfxtUi.GOLD_DEEP if side == 0 else SfxtUi.CRIMSON_DARK
			for k in _target:
				var px := base_x - span * 0.5 + float(k) * pip_step
				var is_filled := (k < won)
				var is_new := is_filled and (k == won - 1) and ((side == 0 and _winner == 1) or (side == 1 and _winner == 2))
				if is_filled:
					var pulse := 1.0 + (0.38 * maxf(0.0, 1.0 - _t * 2.8)) if is_new else 1.0
					if is_new:
						var ga := maxf(0.0, 1.0 - _t * 2.2) * 0.65
						if ga > 0.01:
							draw_circle(Vector2(px, pip_y), pip_r * (1.8 + _t * 3.0), Color(side_acc.r, side_acc.g, side_acc.b, ga))
					_draw_diamond(Vector2(px, pip_y), pip_r * pulse, side_acc.lerp(Color.WHITE, 0.25 if is_new else 0.0), Color(0.04, 0.04, 0.06, 0.95), 2.0)
				else:
					_draw_diamond(Vector2(px, pip_y), pip_r * 0.84, Color(0.05, 0.055, 0.075, 0.78), Color(side_deep.r, side_deep.g, side_deep.b, 0.55), 1.5)

		# 3. Crisp Kinetic Diagonal Light-Slash across newly scored numeral (0.0 -> 0.28s)
		var sl_t := clampf(_t * 3.8, 0.0, 1.0)
		var sl_a := (1.0 - sl_t)
		if sl_a > 0.02:
			var sl_len := 115.0 + sl_t * 60.0
			var dir := Vector2(0.76, -0.65)
			draw_line(Vector2(wx, cy) - dir * sl_len, Vector2(wx, cy) + dir * sl_len, Color(acc.r, acc.g, acc.b, sl_a * 0.60), 10.0 * sl_a, true)
			draw_line(Vector2(wx, cy) - dir * sl_len * 0.85, Vector2(wx, cy) + dir * sl_len * 0.85, Color(1.0, 0.99, 0.94, sl_a * 0.95), 3.0 * sl_a, true)

		# 4. Twin Concentric Expanding Shockwave Rings + 8 Radial Forged Micro-Sparks
		var ring_t := clampf(_t * 2.3, 0.0, 1.0)
		var ring_a := (1.0 - ring_t) * 0.84
		if ring_a > 0.02:
			var rad := 34.0 + ease(ring_t, 0.28) * 142.0
			draw_arc(Vector2(wx, cy), rad, 0.0, TAU, 56, Color(acc.r, acc.g, acc.b, ring_a), 2.6 * (1.0 - ring_t * 0.5), true)
			draw_arc(Vector2(wx, cy), rad * 0.76, 0.0, TAU, 44, Color(1.0, 0.99, 0.92, ring_a * 0.55), 1.4, true)
			for s_i in 8:
				var ang := float(s_i) * (TAU / 8.0) + 0.35
				var dv := Vector2(cos(ang), sin(ang))
				var r0 := 48.0 + ease(ring_t, 0.30) * (105.0 + float(s_i % 2) * 32.0)
				var r1 := r0 + 22.0 * (1.0 - ring_t * 0.7)
				draw_line(Vector2(wx, cy) + dv * r0, Vector2(wx, cy) + dv * r1, Color(1.0, 0.98, 0.88, ring_a), 2.0, true)

		# 5. Subtle Tapered Underline Glow beneath Match Point stamp (if visible)
		if _mp_lbl.visible:
			var mp_w := 240.0 * entry
			draw_line(Vector2(cx - mp_w, 456.0), Vector2(cx + mp_w, 456.0), Color(acc.r, acc.g, acc.b, 0.65 * entry), 2.0, true)


class AmmoBulletPip extends Control:
	## Custom-drawn crisp Mosin-Nagant rifle bullet (Simo) and WWII 25-pounder brass artillery shell (Wojtek).
	var is_shell := false
	var loaded := true
	var morale := false
	var reloading := false

	func _init() -> void:
		custom_minimum_size = Vector2(12, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_shell: bool, p_loaded: bool, p_morale: bool, p_reloading: bool) -> void:
		is_shell = p_shell
		loaded = p_loaded
		morale = p_morale
		reloading = p_reloading
		custom_minimum_size = Vector2(15, 22) if is_shell else Vector2(11, 21)
		queue_redraw()

	func _draw() -> void:
		var w := size.x if size.x > 0.0 else custom_minimum_size.x
		var h := size.y if size.y > 0.0 else custom_minimum_size.y
		var cx := w * 0.5
		var outline := Color(0.05, 0.05, 0.07, 0.96)
		if is_shell:
			# Corporal Wojtek: chunky WWII brass 25-pounder artillery shell!
			var shell_pts := PackedVector2Array([
				Vector2(cx, 1.0),
				Vector2(cx + 3.2, 4.5),
				Vector2(cx + 5.0, 9.0),
				Vector2(cx + 5.0, 18.0),
				Vector2(cx + 6.0, 18.5),
				Vector2(cx + 6.0, 20.5),
				Vector2(cx - 6.0, 20.5),
				Vector2(cx - 6.0, 18.5),
				Vector2(cx - 5.0, 18.0),
				Vector2(cx - 5.0, 9.0),
				Vector2(cx - 3.2, 4.5),
			])
			if loaded:
				if morale:
					draw_circle(Vector2(cx, h * 0.52), 9.5, Color(1.0, 0.82, 0.24, 0.24))
				draw_colored_polygon(shell_pts, Color(0.94, 0.72, 0.20) if not morale else Color(1.0, 0.84, 0.28))
				# Steel/copper artillery warhead cone + bright fuse tip
				var head_pts := PackedVector2Array([
					Vector2(cx, 1.0),
					Vector2(cx + 3.2, 4.5),
					Vector2(cx + 4.8, 8.8),
					Vector2(cx - 4.8, 8.8),
					Vector2(cx - 3.2, 4.5),
				])
				draw_colored_polygon(head_pts, Color(0.76, 0.40, 0.18) if not morale else Color(0.98, 0.52, 0.20))
				draw_colored_polygon(PackedVector2Array([Vector2(cx, 1.0), Vector2(cx + 2.0, 3.6), Vector2(cx - 2.0, 3.6)]), Color(0.94, 0.94, 0.96))
				# Driving band & specular metallic gleam
				draw_rect(Rect2(cx - 4.8, 10.2, 9.6, 2.2), Color(0.84, 0.24, 0.16), true)
				draw_rect(Rect2(cx - 3.6, 9.2, 1.8, 8.5), Color(1.0, 0.96, 0.78, 0.75), true)
				draw_rect(Rect2(cx - 5.8, 18.6, 11.6, 1.6), Color(0.74, 0.54, 0.14), true)
				draw_polyline(shell_pts + PackedVector2Array([shell_pts[0]]), outline, 1.4, true)
			else:
				draw_colored_polygon(shell_pts, Color(0.14, 0.15, 0.18, 0.78))
				draw_polyline(shell_pts + PackedVector2Array([shell_pts[0]]), Color(0.42, 0.40, 0.36, 0.72), 1.2, true)
		else:
			# Simo Hayha: sleek Mosin-Nagant 7.62mm spitzer rifle cartridge!
			var bul_pts := PackedVector2Array([
				Vector2(cx, 1.0),
				Vector2(cx + 2.3, 5.8),
				Vector2(cx + 3.3, 9.0),
				Vector2(cx + 3.5, 17.5),
				Vector2(cx + 4.4, 18.2),
				Vector2(cx + 4.4, 19.8),
				Vector2(cx - 4.4, 19.8),
				Vector2(cx - 4.4, 18.2),
				Vector2(cx - 3.5, 17.5),
				Vector2(cx - 3.3, 9.0),
				Vector2(cx - 2.3, 5.8),
			])
			if loaded:
				draw_colored_polygon(bul_pts, Color(0.96, 0.78, 0.26))
				# Copper spitzer projectile tip
				var tip_pts := PackedVector2Array([
					Vector2(cx, 1.0),
					Vector2(cx + 2.3, 5.8),
					Vector2(cx + 2.6, 7.6),
					Vector2(cx - 2.6, 7.6),
					Vector2(cx - 2.3, 5.8),
				])
				draw_colored_polygon(tip_pts, Color(0.84, 0.44, 0.20))
				# Crisp metallic highlight along casing
				draw_rect(Rect2(cx - 2.2, 8.6, 1.3, 8.4), Color(1.0, 0.97, 0.80, 0.80), true)
				draw_rect(Rect2(cx - 4.2, 18.2, 8.4, 1.5), Color(0.76, 0.58, 0.16), true)
				draw_polyline(bul_pts + PackedVector2Array([bul_pts[0]]), Color(0.55, 0.94, 1.0, 0.9) if reloading else outline, 1.3, true)
			else:
				draw_colored_polygon(bul_pts, Color(0.14, 0.16, 0.20, 0.76))
				var empty_rim := Color(0.46, 0.86, 0.98, 0.78) if reloading else Color(0.42, 0.44, 0.50, 0.65)
				draw_polyline(bul_pts + PackedVector2Array([bul_pts[0]]), empty_rim, 1.1, true)

extends Control
## Clean Tekken 8 Editorial Character Select + Spacious Open Panoramic Map Selection
## Matches the clean, uncluttered, luxury craft of Gunarok's Victory Screen:
## - ZERO AI-generated VS PNGs, ZERO starbursts, ZERO halftone spam, ZERO bulky boxes!
## - Open studio showcase with giant subtle fighter watermarks, live 3.45x sprites,
##   open flank typography + slim segmented stat bars, and a sharp 2-row Tekken 8 roster dock.
## - Clean open full-bleed Map Selection with floating stage typography and 5-card carousel.

signal warrior_selected(player: int, warrior: WarriorData)

const CARD_SCENE := preload("res://scenes/ui/character_select/warrior_card.tscn")
const LOCK_CREST_TEX := preload("res://assets/sprites/ui/lock_crest_pixel.png")
const HOME_TURF_TEX := preload("res://assets/sprites/ui/home_turf_badge.png")

const STAGE_PREVIEW_PATHS := {
	&"ancient_arena": "res://assets/sprites/stages/stage_1_ancient_arena.png",
	&"battlefield": "res://assets/sprites/stages/stage_2_battlefield.png",
	&"mythic_summit": "res://assets/sprites/stages/stage_3_mythic_summit.png",
	&"mactan_shore": "res://assets/sprites/stages/stage_mactan_shore.png",
	&"winter_forest": "res://assets/sprites/stages/stage_winter_forest.png",
	&"viking_fjord": "res://assets/sprites/stages/stage_viking_fjord.png",
	&"kyoto_shrine": "res://assets/sprites/stages/stage_kyoto_shrine.png",
	&"great_plains": "res://assets/sprites/stages/stage_great_plains.png",
	&"ayutthaya_ring": "res://assets/sprites/stages/stage_ayutthaya_ring.png",
	&"duat_temple": "res://assets/sprites/stages/stage_duat_temple.png",
	&"thermopylae_pass": "res://assets/sprites/stages/stage_thermopylae_pass.png",
	&"magellan_strait": "res://assets/sprites/stages/stage_magellan_strait.png",
	&"mongol_steppe": "res://assets/sprites/stages/stage_mongol_steppe.png",
	&"wu_pavilion": "res://assets/sprites/stages/stage_wu_pavilion.png",
	&"whitechapel_alley": "res://assets/sprites/stages/stage_whitechapel_alley.png",
	&"orleans_ramparts": "res://assets/sprites/stages/stage_orleans_ramparts.png",
	&"monte_cassino": "res://assets/sprites/stages/stage_monte_cassino.png",
	&"sunken_atlantis": "res://assets/sprites/stages/stage_sunken_atlantis.png",
	&"asgard_bifrost": "res://assets/sprites/stages/stage_asgard_bifrost.png",
	&"takamagahara_storm": "res://assets/sprites/stages/stage_takamagahara_storm.png",
}

const STAGE_META := {
	&"ancient_arena": "MEDITERRANEAN COLOSSEUM  •  SUNLIT MARBLE",
	&"battlefield": "SCORCHED FRONTIER  •  ASH & EMBER",
	&"mythic_summit": "PEAK OF OLYMPUS  •  DIVINE STORM",
	&"mactan_shore": "PHILIPPINE COASTLINE  •  TROPICAL DAWN",
	&"winter_forest": "KARELIAN TAIGA  •  ARCTIC SNOWFALL",
	&"viking_fjord": "NORSE FJORD  •  FROZEN SEA MIST",
	&"kyoto_shrine": "GANRYUJIMA SHRINE  •  CHERRY BLOSSOMS",
	&"great_plains": "BLACK HILLS  •  GOLDEN PRAIRIE WIND",
	&"ayutthaya_ring": "AYUTTHAYA TEMPLE  •  TORCHLIT RING",
	&"duat_temple": "HALLS OF DUAT  •  OBSIDIAN UNDERWORLD",
	&"thermopylae_pass": "THERMOPYLAE  •  HOT GATES OF SPARTA",
	&"magellan_strait": "STRAIT OF MAGELLAN  •  ARMADA FLAGSHIP",
	&"mongol_steppe": "ORKHON VALLEY  •  MONGOL WAR CAMP",
	&"wu_pavilion": "STATE OF WU  •  LAKESIDE WAR PAVILION",
	&"whitechapel_alley": "WHITECHAPEL  •  MIDNIGHT LONDON FOG",
	&"orleans_ramparts": "ORLEANS  •  DAWN CASTLE RAMPARTS",
	&"monte_cassino": "MONTE CASSINO  •  ARTILLERY RIDGE",
	&"sunken_atlantis": "SUNKEN ATLANTIS  •  ABYSSAL SANCTUARY",
	&"asgard_bifrost": "ASGARD  •  BIFROST RAINBOW BRIDGE",
	&"takamagahara_storm": "TAKAMAGAHARA  •  CELESTIAL TEMPEST",
}

const STAGE_COLS := 5
const GOD_CODE := "0926"
const DEV_CODE := "husshusshuss"

var _cards: Array[WarriorCard] = []
var _cursor := [0, 3]
var _locked := [false, false]
var _tag_draft: Array = [[], []]
var _tag_slot_thumbs: Array = [[], []]
var _tag_slot_labels: Array = [[], []]
var _picking_stage := false
var _skip_announcer := false
var _starting := false
var _mortal_count := 0
var _grid_cols := 9
var _cheat_buffer := ""
var _dev_code_buffer := ""
var _stage_index := 1
var _time := 0.0
var _arcade_cycle_timer := 0.0
var _arcade_preview_idx := 0
var _controls_open := false
var _controls_menu: ControlsMenu = null

var _backdrop: SelectBackdrop
var _return_btn: Button
var _vs_label: Label
var _hint_label: Label
var _controls_btn: Button
var _roster_grid: GridContainer
var _sprite_cx_cache: Dictionary = {}

# Hero showcase nodes [P1, P2]
var _hero_watermarks: Array[Label] = []
var _hero_busts: Array[TextureRect] = []
var _hero_sprites: Array[AnimatedSprite2D] = []
var _hero_locks: Array[TextureRect] = []
var _hero_flanks: Array[OpenFighterFlank] = []
var _hero_ready: Array[Label] = []
var _bust_tweens: Array = [null, null]
var _cutin_tweens: Array = [null, null]

# Clean Open Panoramic Stage Showcase Carousel
var _stage_overlay: Control
var _stage_return_btn: Button
var _stage_hint_lbl: Label
var _stage_arrows: Array[Label] = []
var _stage_timer_widget: StageTimerMedallion
var _stage_timer := 20.0
var _stage_last_warn_sec := -1
var _online_pick_timer_widget: StageTimerMedallion
var _online_pick_timer := 30.0
var _online_pick_total := 30.0
var _online_pick_last_warn_sec := -1
var _leave_confirm_overlay: Control = null
var _stage_bg_cur: TextureRect
var _stage_bg_next: TextureRect
var _stage_bg_tween: Tween
var _stage_counter_lbl: Label
var _stage_name_lbl: Label
var _stage_meta_lbl: Label
var _stage_turf_lbl: Label
var _stage_turf_icon: TextureRect
var _stage_p1_thumb: TextureRect
var _stage_p2_thumb: TextureRect
var _stage_p1_name_lbl: Label
var _stage_vs_lbl: Label
var _stage_p2_name_lbl: Label
var _carousel_cards: Array[Panel] = []
var _carousel_imgs: Array[TextureRect] = []
var _carousel_lbls: Array[Label] = []
var _carousel_turfs: Array[Label] = []
var _stage_textures: Dictionary = {}

# Tournament Mode Ban / Pick Draft state
enum DraftPhase { NONE, BAN, PICK_P1, PICK_P2, DONE }
const TOURNAMENT_TURN_SEC := 20.0
const TOURNAMENT_NET_GRACE_SEC := 1.5
const TOURNAMENT_STEP_PAUSE_SEC := 0.65
var _draft_phase: DraftPhase = DraftPhase.NONE
var _draft_turn := 0 # 0=P1, 1=P2
var _draft_transition_pause := 0.0
var _t_bans: Array = [[], []] # Array of WarriorData (or null when a 20s ban turn times out with no ban)
var _t_ban_thumbs: Array = [[], []]
var _t_ban_banner: TournamentDraftHeader
var _t_ban_phase_lbl: Label
var _t_ban_turn_lbl: Label
var _t_draft_timer := TOURNAMENT_TURN_SEC
var _t_last_warn_sec := -1
var _random_card: WarriorCard = null
var _vs_cpu_btn: Button = null

@onready var background_tex: TextureRect = $Background


func _ready() -> void:
	warrior_selected.connect(GameState.on_warrior_selected)
	GameState.dual_keyboard_changed.connect(_on_dual_keyboard_changed)
	if GameState.is_online():
		var nm: Node = GameState.get_net()
		nm.connect(&"char_select_event", _on_remote_cs_event)
		nm.connect(&"match_launch_received", _on_remote_match_launch)
		nm.connect(&"remote_name_updated", _on_remote_name_updated)
	var found_stage := GameState.STAGE_ORDER.find(GameState.versus_stage)
	_stage_index = (found_stage + 1) if found_stage >= 0 else 0

	_backdrop = SelectBackdrop.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	_build_hero_showcases()
	_build_header_and_vs()
	_build_roster_dock()
	_build_stage_overlay()
	_build_footer()
	_build_versus_cpu_toggle()
	if GameState.is_tournament():
		_init_tournament_draft()
	elif GameState.is_online():
		_init_online_pick_timer()
	_refresh(true)
	if GameState.is_online():
		var nm_flush: Node = GameState.get_net()
		if nm_flush != null and nm_flush.has_method(&"flush_pending_screen_events"):
			nm_flush.call_deferred("flush_pending_screen_events")


func _exit_tree() -> void:
	AudioManager.stop_pick_voice()
	if GameState.dual_keyboard_changed.is_connected(_on_dual_keyboard_changed):
		GameState.dual_keyboard_changed.disconnect(_on_dual_keyboard_changed)
	var nm: Node = GameState.get_net()
	if nm != null:
		if nm.is_connected(&"char_select_event", _on_remote_cs_event):
			nm.disconnect(&"char_select_event", _on_remote_cs_event)
		if nm.is_connected(&"match_launch_received", _on_remote_match_launch):
			nm.disconnect(&"match_launch_received", _on_remote_match_launch)
		if nm.is_connected(&"remote_name_updated", _on_remote_name_updated):
			nm.disconnect(&"remote_name_updated", _on_remote_name_updated)


func _style_header_button(btn: Button, border_tint: Color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.36), text_col: Color = SfxtUi.BONE) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.055, 0.058, 0.072, 0.92)
	sb_n.set_border_width_all(1)
	sb_n.border_color = border_tint
	var sb_h := StyleBoxFlat.new()
	sb_h.bg_color = Color(0.12, 0.11, 0.095, 0.96)
	sb_h.set_border_width_all(1)
	sb_h.border_color = SfxtUi.GOLD_HI
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_font_override("font", SfxtUi.font_header())
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", SfxtUi.GOLD_HI)
	btn.add_theme_color_override("font_pressed_color", SfxtUi.GOLD_HI)


func _can_use_cpu_toggle() -> bool:
	if GameState.is_online():
		return false
	return GameState.mode in [GameState.VERSUS, GameState.TAG_TEAM, GameState.ARCADE, GameState.GOD_RUSH, GameState.SURVIVAL]


func _build_versus_cpu_toggle() -> void:
	if not _can_use_cpu_toggle():
		return
	_vs_cpu_btn = Button.new()
	_vs_cpu_btn.offset_left = 814.0
	_vs_cpu_btn.offset_right = 1034.0
	_vs_cpu_btn.offset_top = 20.0
	_vs_cpu_btn.offset_bottom = 58.0
	_style_header_button(_vs_cpu_btn)
	_vs_cpu_btn.pressed.connect(func() -> void: _cycle_versus_cpu(1))
	_vs_cpu_btn.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			_cycle_versus_cpu(-1)
	)
	add_child(_vs_cpu_btn)
	_refresh_versus_cpu_btn()


func _cycle_versus_cpu(step: int = 1) -> void:
	if GameState.is_cpu_opponent():
		# Arcade / God Rush / Survival: cycle AUTO (-1) <-> LV.1..LV.10 PRO (0..9)
		if step < 0:
			if GameState.ladder_cpu_tier < 0:
				GameState.ladder_cpu_tier = 9
			elif GameState.ladder_cpu_tier > 0:
				GameState.ladder_cpu_tier -= 1
			else:
				GameState.ladder_cpu_tier = -1
		else:
			if GameState.ladder_cpu_tier < 0:
				GameState.ladder_cpu_tier = 0
			elif GameState.ladder_cpu_tier < 9:
				GameState.ladder_cpu_tier += 1
			else:
				GameState.ladder_cpu_tier = -1
	else:
		# Local Versus & 3v3 Tag Team: cycle P2 HUMAN <-> P2 CPU LV.1..LV.10 PRO
		if step < 0:
			if not GameState.versus_p2_cpu:
				GameState.versus_p2_cpu = true
				GameState.versus_cpu_tier = 9 # Jump straight to LV.10 PRO!
			elif GameState.versus_cpu_tier > 0:
				GameState.versus_cpu_tier -= 1
			else:
				GameState.versus_p2_cpu = false
		else:
			if not GameState.versus_p2_cpu:
				GameState.versus_p2_cpu = true
				GameState.versus_cpu_tier = 0 # LV.1..LV.10 PRO
			elif GameState.versus_cpu_tier < 9:
				GameState.versus_cpu_tier += 1
			else:
				GameState.versus_p2_cpu = false
	AudioManager.play_sfx(&"ui_move")
	_refresh_versus_cpu_btn()


func _refresh_versus_cpu_btn() -> void:
	if _vs_cpu_btn == null:
		return
	if GameState.is_cpu_opponent():
		if GameState.ladder_cpu_tier >= 0:
			var lvl := GameState.ladder_cpu_tier + 1
			if lvl >= 10:
				_vs_cpu_btn.text = "CPU: LV.10 PRO  [TAB]"
				_style_header_button(_vs_cpu_btn, Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, 0.90), Color(1.0, 0.86, 0.36))
			elif lvl == 9:
				_vs_cpu_btn.text = "CPU: LV.9 MST  [TAB]"
				_style_header_button(_vs_cpu_btn, Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, 0.85), SfxtUi.GOLD_HI)
			else:
				_vs_cpu_btn.text = "CPU: LV.%d  [TAB]" % lvl
				_style_header_button(_vs_cpu_btn, Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.72), SfxtUi.GOLD_HI)
		else:
			_vs_cpu_btn.text = "CPU: AUTO  [TAB]"
			_style_header_button(_vs_cpu_btn, Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.36), SfxtUi.BONE)
		return
	if GameState.versus_p2_cpu:
		var lvl := GameState.versus_cpu_tier + 1
		if lvl >= 10:
			_vs_cpu_btn.text = "P2: CPU LV.10 PRO  [TAB]"
			_style_header_button(_vs_cpu_btn, Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, 0.90), Color(1.0, 0.86, 0.36))
		elif lvl == 9:
			_vs_cpu_btn.text = "P2: CPU LV.9 MST  [TAB]"
			_style_header_button(_vs_cpu_btn, Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, 0.85), SfxtUi.GOLD_HI)
		else:
			_vs_cpu_btn.text = "P2: CPU LV.%d  [TAB]" % lvl
			_style_header_button(_vs_cpu_btn, Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.72), SfxtUi.GOLD_HI)
	else:
		_vs_cpu_btn.text = "P2: HUMAN  [TAB]"
		_style_header_button(_vs_cpu_btn, Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.36), SfxtUi.BONE)


func _on_remote_name_updated(_rname: String) -> void:
	_refresh(false)


func _card_wid(idx: int) -> String:
	if idx < 0 or idx >= _cards.size():
		return ""
	var c := _cards[idx]
	if c == null:
		return ""
	if c.is_random:
		return "__random__"
	return String(c.warrior.id) if c.warrior != null else ""


func _resolve_remote_card_idx(evt: Dictionary, fallback_idx: int) -> int:
	var wid := String(evt.get("wid", ""))
	if not wid.is_empty():
		if wid == "__random__":
			for i in _cards.size():
				if _cards[i] != null and _cards[i].is_random:
					return i
		else:
			var w_sn := StringName(wid)
			for i in _cards.size():
				var c := _cards[i]
				if c != null and not c.is_random and c.warrior != null and c.warrior.id == w_sn:
					return i
	var raw_idx := int(evt.get("idx", fallback_idx))
	return raw_idx if (raw_idx >= 0 and raw_idx < _cards.size()) else -1


func _init_online_pick_timer() -> void:
	_online_pick_total = 45.0 if GameState.is_tag_team() else 30.0
	_online_pick_timer = _online_pick_total
	_online_pick_last_warn_sec = -1
	_online_pick_timer_widget = StageTimerMedallion.new()
	_online_pick_timer_widget.offset_left = 440.0; _online_pick_timer_widget.offset_right = 840.0
	_online_pick_timer_widget.offset_top = 66.0; _online_pick_timer_widget.offset_bottom = 172.0
	_online_pick_timer_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_online_pick_timer_widget)
	_online_pick_timer_widget.sub_lbl.text = "PICK"
	_online_pick_timer_widget.reset_and_set(_online_pick_total)


func _tick_online_pick_timer(delta: float) -> void:
	if _online_pick_timer_widget == null:
		return
	var show_t: bool = (not _picking_stage) and (not _starting) and (not (bool(_locked[0]) and bool(_locked[1])))
	_online_pick_timer_widget.visible = show_t
	if not show_t:
		return
	_online_pick_timer -= delta
	var disp := maxf(_online_pick_timer, 0.0)
	_online_pick_timer_widget.set_timer(disp, _online_pick_total)
	var ceil_s := int(ceil(disp))
	if ceil_s >= 1 and ceil_s <= 5 and ceil_s != _online_pick_last_warn_sec:
		_online_pick_last_warn_sec = ceil_s
		AudioManager.play_sfx(&"ui_move", -2.0, 1.38)
	var my_slot := _online_local_slot()
	if _online_pick_timer <= 0.0 and not bool(_locked[my_slot]):
		# Auto-pick remaining champion(s) for local player on timeout!
		var loops := 3 if GameState.is_tag_team() else 1
		for _k in loops:
			if bool(_locked[my_slot]):
				break
			var pick_i := _pick_random_card_index(my_slot)
			_cursor[my_slot] = pick_i
			_apply_lock(my_slot, true)
	elif _online_pick_timer <= -2.0 and not bool(_locked[1 - my_slot]):
		# Failsafe if remote peer stalled past grace period -> deterministic auto-pick so lobby never hangs
		var opp := 1 - my_slot
		var loops2 := 3 if GameState.is_tag_team() else 1
		for _k2 in loops2:
			if bool(_locked[opp]):
				break
			var det_idx := _pick_deterministic_card_index(opp)
			_cursor[opp] = det_idx
			_apply_lock(opp, false)


func _pick_deterministic_card_index(side: int) -> int:
	var drafted: Array = (_tag_draft[side] as Array) if GameState.is_tag_team() else []
	for idx in _cards.size():
		if not _is_card_navigable(idx):
			continue
		var c := _cards[idx]
		if c != null and not c.is_random and c.warrior != null and c.is_unlocked and not c.is_banned and not (c.warrior in drafted):
			return idx
	return 0


func _online_local_slot() -> int:
	return clampi(int(GameState.get_net().get("local_player_index")) - 1, 0, 1)


func _stage_choices() -> Array[StringName]:
	var out: Array[StringName] = [&"random"]
	for sid: StringName in GameState.STAGE_ORDER:
		out.append(sid)
	return out


func _on_remote_cs_event(evt: Dictionary) -> void:
	if not GameState.is_online():
		return
	var kind := String(evt.get("a", ""))
	var slot := clampi(int(evt.get("s", 1 - _online_local_slot())), 0, 1)
	match kind:
		"move":
			var idx := _resolve_remote_card_idx(evt, _cursor[slot])
			if idx >= 0:
				_cursor[slot] = idx
				AudioManager.play_sfx(&"ui_move")
				_refresh(true, slot)
		"lock":
			var idx := _resolve_remote_card_idx(evt, _cursor[slot])
			if idx >= 0:
				_cursor[slot] = idx
				_apply_lock(slot, false)
		"unlock":
			if GameState.is_tournament():
				return
			_skip_announcer = true
			_starting = false
			if _picking_stage:
				_picking_stage = false
				if _stage_overlay != null:
					_stage_overlay.visible = false
			_locked[slot] = false
			if GameState.is_tag_team() and not (_tag_draft[slot] as Array).is_empty():
				(_tag_draft[slot] as Array).pop_back()
			AudioManager.play_sfx(&"ui_back")
			_refresh(false)
		"t_ban":
			var cur_done := (_t_bans[0] as Array).size() + (_t_bans[1] as Array).size()
			if evt.has("turn") and int(evt.get("turn", -1)) != cur_done:
				return
			var idx := _resolve_remote_card_idx(evt, _cursor[slot])
			if idx >= 0:
				_cursor[slot] = idx
				_apply_tournament_ban(slot, false)
		"t_ban_skip":
			var cur_done := (_t_bans[0] as Array).size() + (_t_bans[1] as Array).size()
			if evt.has("turn") and int(evt.get("turn", -1)) != cur_done:
				return
			_apply_tournament_ban_skip(slot, false)
		"stage_move":
			var s_idx := int(evt.get("idx", 0))
			if s_idx >= 0 and s_idx < _stage_choices().size():
				_stage_index = s_idx
				AudioManager.play_sfx(&"ui_move")
				_update_stage_preview(false)
		"stage_back":
			_picking_stage = false
			_locked = [false, false]
			if GameState.is_tournament():
				_draft_phase = DraftPhase.PICK_P1
				_draft_turn = 0
				_t_draft_timer = TOURNAMENT_TURN_SEC
				_t_last_warn_sec = -1
				_advance_cursor_past_banned(0)
			if GameState.is_tag_team():
				for side in 2:
					if not (_tag_draft[side] as Array).is_empty():
						(_tag_draft[side] as Array).pop_back()
			AudioManager.play_sfx(&"ui_back")
			_refresh(false)


func _close_controls_menu_if_open() -> void:
	if _controls_menu != null and is_instance_valid(_controls_menu):
		_controls_menu.queue_free()
	_controls_menu = null
	_controls_open = false
	if _controls_btn != null:
		_controls_btn.disabled = false
	if _vs_cpu_btn != null:
		_vs_cpu_btn.disabled = false


func _on_remote_match_launch(payload: Dictionary) -> void:
	if _starting and _picking_stage:
		return
	_close_controls_menu_if_open()
	_starting = true
	AudioManager.stop_pick_voice()
	AudioManager.play_sfx(&"ui_confirm")
	var sid := StringName(String(payload.get("stage", "ancient_arena")))
	var p1_id := StringName(String(payload.get("p1", "leonidas")))
	var p2_id := StringName(String(payload.get("p2", "ragnar")))
	var t1: Array = payload.get("t1", [])
	var t2: Array = payload.get("t2", [])
	GameState.launch_online_match(sid, p1_id, p2_id, t1, t2)


func _on_dual_keyboard_changed(_active: bool) -> void:
	_refresh(false)


func _make_return_button() -> Button:
	var btn := Button.new()
	btn.offset_left = 44.0; btn.offset_right = 176.0
	btn.offset_top = 20.0; btn.offset_bottom = 58.0
	btn.text = "‹  RETURN"
	_style_header_button(btn)
	return btn


func _build_header_and_vs() -> void:
	# Clean top-left RETURN / LEAVE button (always available in Online mode so players are never trapped!)
	_return_btn = _make_return_button()
	if GameState.is_online():
		_return_btn.offset_right = 216.0
		_return_btn.text = "‹  LEAVE DRAFT" if GameState.is_tournament() else "‹  LEAVE MATCH"
		_style_header_button(_return_btn, Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.70), SfxtUi.CRIMSON_HI)
		_return_btn.visible = true
	else:
		_return_btn.visible = not GameState.is_tournament()
	_return_btn.pressed.connect(_return_to_main_menu)
	add_child(_return_btn)

	# Towering forged chrome-to-gold VS (Barlow Condensed Black Italic + crisp metallic bevel!)
	_vs_label = Label.new()
	_vs_label.offset_left = 548.0; _vs_label.offset_right = 732.0
	_vs_label.offset_top = 180.0; _vs_label.offset_bottom = 286.0
	_vs_label.pivot_offset = Vector2(92.0, 53.0)
	_vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vs_label.text = "VS"
	SfxtUi.style_label(_vs_label, SfxtUi.font_impact(), 84, SfxtUi.BONE, 7, Vector2i(4, 5))
	HudElements.apply_metallic_sheen(_vs_label, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.4, 0.55, 0.0, 76.0, 14.0)
	add_child(_vs_label)


func _build_hero_showcases() -> void:
	for i in 2:
		var is_p2 := (i == 1)

		var wm := Label.new()
		wm.visible = false
		add_child(wm)
		_hero_watermarks.append(wm)

		# Half-screen clipped showcase container so P1/P2 cut-ins frame directly behind their own sprite
		# and NEVER cross center or bleed into the roster dock!
		var bust_clip := Control.new()
		bust_clip.offset_left = 0.0 if not is_p2 else 640.0
		bust_clip.offset_right = 640.0 if not is_p2 else 1280.0
		bust_clip.offset_top = 0.0; bust_clip.offset_bottom = 480.0
		bust_clip.clip_contents = true
		bust_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bust_clip)

		# Large atmospheric cut-in portrait framed HIGH above & behind each fighter's live sprite
		# (STRETCH_KEEP_ASPECT_COVERED + high top anchor keeps faces like Lapu-Lapu / Magellan clear above sprites!)
		var bust := TextureRect.new()
		bust.offset_left = 110.0 if not is_p2 else 10.0
		bust.offset_right = 630.0 if not is_p2 else 530.0
		bust.offset_top = -22.0; bust.offset_bottom = 454.0
		bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bust.flip_h = is_p2
		bust.modulate = Color(1.0, 0.96, 0.90, 0.26) if not is_p2 else Color(1.0, 0.90, 0.92, 0.26)
		bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bust_clip.add_child(bust)
		_hero_busts.append(bust)

		# Live animated fighter sprite grounded cleanly in the foreground below the looming cut-in face
		var spr := AnimatedSprite2D.new()
		spr.position = Vector2(468.0 if not is_p2 else 812.0, 296.0)
		spr.scale = Vector2(3.05, 3.05)
		spr.flip_h = is_p2
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(spr)
		_hero_sprites.append(spr)

		# Lock emblem centered over locked God sprite
		var lock_ic := TextureRect.new()
		lock_ic.texture = LOCK_CREST_TEX
		lock_ic.visible = false
		lock_ic.offset_left = (432.0 if not is_p2 else 776.0)
		lock_ic.offset_right = lock_ic.offset_left + 72.0
		lock_ic.offset_top = 240.0; lock_ic.offset_bottom = 312.0
		lock_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lock_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lock_ic)
		_hero_locks.append(lock_ic)

		# Clean Outer Flank Fighter Identity + Animated Stat Bars (strictly x=44..332 and x=948..1236!)
		var flank := OpenFighterFlank.new(is_p2)
		if not is_p2:
			flank.offset_left = 44.0; flank.offset_right = 332.0
		else:
			flank.offset_left = 948.0; flank.offset_right = 1236.0
		flank.offset_top = 122.0; flank.offset_bottom = 350.0
		add_child(flank)
		_hero_flanks.append(flank)

		# Cleanly Oriented 3-Slot Squad Dock tucked neatly BELOW stat bars (y=360..438, exact flank alignment!)
		if GameState.is_tag_team():
			var squad_row := HBoxContainer.new()
			squad_row.offset_left = 44.0 if not is_p2 else 948.0
			squad_row.offset_right = 332.0 if not is_p2 else 1236.0
			squad_row.offset_top = 360.0; squad_row.offset_bottom = 438.0
			squad_row.alignment = BoxContainer.ALIGNMENT_END if is_p2 else BoxContainer.ALIGNMENT_BEGIN
			squad_row.add_theme_constant_override("separation", 9)
			add_child(squad_row)
			var thumbs: Array = []
			var lbls: Array = []
			for s in 3:
				var slot_p := Panel.new()
				slot_p.custom_minimum_size = Vector2(90.0, 76.0)
				var ssb := StyleBoxFlat.new()
				ssb.bg_color = Color(0.055, 0.058, 0.072, 0.94)
				ssb.set_border_width_all(2)
				ssb.border_color = SfxtUi.CRIMSON if is_p2 else SfxtUi.GOLD
				slot_p.add_theme_stylebox_override("panel", ssb)
				var clip := Control.new()
				clip.set_anchors_preset(Control.PRESET_FULL_RECT)
				clip.offset_left = 2.0; clip.offset_top = 2.0; clip.offset_right = -2.0; clip.offset_bottom = -2.0
				clip.clip_contents = true
				slot_p.add_child(clip)
				var tr := TextureRect.new()
				tr.set_anchors_preset(Control.PRESET_FULL_RECT)
				tr.offset_bottom = 6.0
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tr.flip_h = is_p2
				clip.add_child(tr)
				var sl := Label.new()
				sl.set_anchors_preset(Control.PRESET_FULL_RECT)
				sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				sl.text = "0%d" % (s + 1)
				SfxtUi.style_label(sl, SfxtUi.font_header(), 14, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
				slot_p.add_child(sl)
				squad_row.add_child(slot_p)
				thumbs.append(tr)
				lbls.append(sl)
			_tag_slot_thumbs[i] = thumbs
			_tag_slot_labels[i] = lbls

		# Clean typographic READY stamp positioned ABOVE the flank (y=80..114 — ZERO overlap!)
		var rdy := Label.new()
		rdy.visible = false
		rdy.text = "READY"
		rdy.offset_left = 44.0 if not is_p2 else 948.0
		rdy.offset_right = 332.0 if not is_p2 else 1236.0
		rdy.offset_top = 80.0; rdy.offset_bottom = 114.0
		rdy.pivot_offset = Vector2(144.0, 17.0)
		rdy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_p2 else HORIZONTAL_ALIGNMENT_LEFT
		SfxtUi.style_label(rdy, SfxtUi.font_display(), 32, Color.WHITE, 5, Vector2i(2, 3))
		HudElements.apply_metallic_sheen(rdy, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.0, 0.65, 0.0, 32.0, 2.0)
		add_child(rdy)
		_hero_ready.append(rdy)


func _build_roster_dock() -> void:
	# Soft transparent bottom gradient behind the clean 2-row Tekken 8 grid
	var dock_bg := Control.new()
	dock_bg.offset_left = 0.0; dock_bg.offset_right = 1280.0
	dock_bg.offset_top = 468.0; dock_bg.offset_bottom = 720.0
	dock_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_bg.draw.connect(func():
		for step_i in 6:
			var t0 := float(step_i) / 6.0
			var t1 := float(step_i + 1) / 6.0
			dock_bg.draw_rect(Rect2(0.0, t0 * 252.0, 1280.0, (t1 - t0) * 252.0 + 1.0), Color(0.02, 0.022, 0.030, 0.28 + t1 * 0.60))
		dock_bg.draw_line(Vector2(80.0, 12.0), Vector2(1200.0, 12.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.30), 1.0)
	)
	add_child(dock_bg)

	_roster_grid = GridContainer.new()
	_roster_grid.columns = 9
	_roster_grid.add_theme_constant_override("h_separation", 5)
	_roster_grid.add_theme_constant_override("v_separation", 5)
	add_child(_roster_grid)

	for warrior in GameState.mortal_roster:
		_spawn_card(warrior, true, true)
	_mortal_count = _cards.size()

	for god in GameState.bosses:
		_spawn_card(god, GameState.is_warrior_unlocked(god), GameState.gods_selectable())

	# Add a dedicated RANDOM champion card to every non-tournament mode (Arcade, 1v1, 3v3, God Rush, Survival, Training, Online!)
	if not GameState.is_tournament():
		_spawn_random_card()

	_layout_roster_grids()


func _spawn_random_card() -> void:
	var card := CARD_SCENE.instantiate() as WarriorCard
	_roster_grid.add_child(card)
	card.setup_random()
	card.visible = true
	card.card_hovered.connect(_on_card_mouse_hovered)
	card.card_clicked.connect(_on_card_mouse_clicked)
	_cards.append(card)
	_random_card = card


func _spawn_card(w: WarriorData, unlocked: bool, vis: bool) -> void:
	var card := CARD_SCENE.instantiate() as WarriorCard
	_roster_grid.add_child(card)
	card.setup(w, unlocked)
	card.visible = vis
	card.card_hovered.connect(_on_card_mouse_hovered)
	card.card_clicked.connect(_on_card_mouse_clicked)
	_cards.append(card)


func _on_card_mouse_hovered(card: WarriorCard) -> void:
	if _picking_stage or _starting or _controls_open:
		return
	var idx := _cards.find(card)
	if idx < 0 or not _is_card_navigable(idx):
		return
	if GameState.is_tournament():
		if _draft_phase == DraftPhase.DONE or _draft_transition_pause > 0.0:
			return
		if GameState.is_online() and _draft_turn != _online_local_slot():
			return
		if _cursor[_draft_turn] != idx:
			_move(_draft_turn, idx)
		return
	var slot := _online_local_slot() if GameState.is_online() else 0
	if not GameState.is_online():
		if GameState.is_training() and _locked[0]:
			slot = 1
		elif not GameState.is_single_pick_mode() and _locked[0] and not _locked[1]:
			slot = 1
	if not _locked[slot] and _cursor[slot] != idx:
		_move(slot, idx)


func _on_card_mouse_clicked(card: WarriorCard) -> void:
	if _picking_stage or _starting or _controls_open:
		return
	var idx := _cards.find(card)
	if idx < 0 or not _is_card_navigable(idx):
		return
	if GameState.is_tournament():
		if _draft_phase == DraftPhase.DONE or _draft_transition_pause > 0.0:
			return
		if GameState.is_online() and _draft_turn != _online_local_slot():
			return
		_cursor[_draft_turn] = idx
		if _draft_phase == DraftPhase.BAN:
			_apply_tournament_ban(_draft_turn, true)
		else:
			_lock(_draft_turn)
		return
	var slot := _online_local_slot() if GameState.is_online() else 0
	if not GameState.is_online():
		if GameState.is_training() and _locked[0]:
			slot = 1
		elif not GameState.is_single_pick_mode() and _locked[0] and not _locked[1]:
			slot = 1
	if not _locked[slot]:
		_cursor[slot] = idx
		_lock(slot)


func _layout_roster_grids() -> void:
	var vis_cards: Array[WarriorCard] = []
	for c in _cards:
		if c.visible:
			vis_cards.append(c)
	var total_vis := vis_cards.size()
	if total_vis <= 0:
		return
	var rows := 3 if total_vis > 18 else 2
	_grid_cols = int(ceil(float(total_vis) / float(rows)))
	if rows == 2:
		_grid_cols = maxi(7, _grid_cols)
	_roster_grid.columns = _grid_cols
	var h_sep := 6
	var v_sep := 5 if rows == 3 else 6
	_roster_grid.add_theme_constant_override("h_separation", h_sep)
	_roster_grid.add_theme_constant_override("v_separation", v_sep)
	var card_w := 112.0 if rows == 3 else (110.0 if _grid_cols <= 9 else 102.0)
	var card_h := 58.0 if rows == 3 else 82.0
	for c in vis_cards:
		c.custom_minimum_size = Vector2(card_w, card_h)
		c.pivot_offset = Vector2(card_w * 0.5, card_h * 0.5)
	var grid_w := float(_grid_cols) * card_w + float(_grid_cols - 1) * float(h_sep)
	var grid_h := float(rows) * card_h + float(rows - 1) * float(v_sep)
	var left_edge := (1280.0 - grid_w) * 0.5
	_roster_grid.offset_left = left_edge
	_roster_grid.offset_right = left_edge + grid_w
	_roster_grid.offset_top = 484.0 if rows == 3 else 494.0
	_roster_grid.offset_bottom = _roster_grid.offset_top + grid_h


# --- Clean Open Panoramic Map Selection (Refined from the version you liked!) ---

func _build_stage_overlay() -> void:
	for sid: StringName in GameState.STAGE_ORDER:
		var path: String = STAGE_PREVIEW_PATHS.get(sid, "")
		if path != "" and ResourceLoader.exists(path):
			_stage_textures[sid] = load(path) as Texture2D

	_stage_overlay = Control.new()
	_stage_overlay.visible = false
	_stage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_overlay.z_index = 20
	add_child(_stage_overlay)

	_stage_bg_cur = TextureRect.new()
	_stage_bg_cur.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_bg_cur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_bg_cur.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_stage_bg_cur.pivot_offset = Vector2(640.0, 360.0)
	_stage_bg_cur.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage_overlay.add_child(_stage_bg_cur)

	_stage_bg_next = TextureRect.new()
	_stage_bg_next.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_bg_next.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_bg_next.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_stage_bg_next.pivot_offset = Vector2(640.0, 360.0)
	_stage_bg_next.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage_bg_next.modulate.a = 0.0
	_stage_overlay.add_child(_stage_bg_next)

	# Feather-soft cinema top & bottom gradient ONLY (leaves 100% of upper panoramic art open!)
	var scrim := StageCinemaScrim.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_overlay.add_child(scrim)

	# Clean Top-Left RETURN Button (hidden in Tournament Mode since locked picks cannot be undone!)
	_stage_return_btn = _make_return_button()
	_stage_return_btn.pressed.connect(_exit_stage_select)
	_stage_overlay.add_child(_stage_return_btn)

	# Clean AAA Broadcast Top-Right Matchup Strip (P1 Thumb • Name  VS  Name • P2 Thumb)
	var mu_row := HBoxContainer.new()
	mu_row.offset_left = 540.0; mu_row.offset_right = 1228.0
	mu_row.offset_top = 24.0; mu_row.offset_bottom = 72.0
	mu_row.alignment = BoxContainer.ALIGNMENT_END
	mu_row.add_theme_constant_override("separation", 12)
	_stage_overlay.add_child(mu_row)

	_stage_p1_thumb = _make_stage_fighter_thumb(false)
	_stage_p1_name_lbl = Label.new()
	_stage_p1_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_stage_p1_name_lbl, SfxtUi.font_header(), 15, Color(1.0, 0.95, 0.82), 3, Vector2i(1, 2))

	_stage_vs_lbl = Label.new()
	_stage_vs_lbl.text = "VS"
	_stage_vs_lbl.custom_minimum_size = Vector2(36.0, 0.0)
	_stage_vs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_stage_vs_lbl, SfxtUi.font_display(), 22, SfxtUi.CHROME_HI, 4, Vector2i(2, 2))
	HudElements.apply_metallic_sheen(_stage_vs_lbl, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.4, 0.50, 0.0, 22.0, 4.0)

	_stage_p2_name_lbl = Label.new()
	_stage_p2_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_stage_p2_name_lbl, SfxtUi.font_header(), 15, Color(1.0, 0.86, 0.86), 3, Vector2i(1, 2))
	_stage_p2_thumb = _make_stage_fighter_thumb(true)

	mu_row.add_child(_stage_p1_thumb.get_parent().get_parent())
	mu_row.add_child(_stage_p1_name_lbl)
	mu_row.add_child(_stage_vs_lbl)
	mu_row.add_child(_stage_p2_name_lbl)
	mu_row.add_child(_stage_p2_thumb.get_parent().get_parent())

	# Clean Open Floating Stage Typography above Carousel (ZERO heavy box covering the map!)
	_stage_timer_widget = StageTimerMedallion.new()
	_stage_timer_widget.offset_left = 440.0; _stage_timer_widget.offset_right = 840.0
	_stage_timer_widget.offset_top = 86.0; _stage_timer_widget.offset_bottom = 204.0
	_stage_timer_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_timer_widget.visible = false
	_stage_overlay.add_child(_stage_timer_widget)

	_stage_counter_lbl = Label.new()
	_stage_counter_lbl.offset_left = 62.0; _stage_counter_lbl.offset_right = 420.0
	_stage_counter_lbl.offset_top = 368.0; _stage_counter_lbl.offset_bottom = 392.0
	SfxtUi.style_label(_stage_counter_lbl, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	_stage_overlay.add_child(_stage_counter_lbl)

	_stage_name_lbl = Label.new()
	_stage_name_lbl.offset_left = 60.0; _stage_name_lbl.offset_right = 1220.0
	_stage_name_lbl.offset_top = 390.0; _stage_name_lbl.offset_bottom = 464.0
	_stage_name_lbl.clip_text = true
	SfxtUi.style_label(_stage_name_lbl, SfxtUi.font_display(), 58, SfxtUi.BONE, 5, Vector2i(4, 5))
	_stage_overlay.add_child(_stage_name_lbl)

	_stage_meta_lbl = Label.new()
	_stage_meta_lbl.offset_left = 62.0; _stage_meta_lbl.offset_right = 980.0
	_stage_meta_lbl.offset_top = 464.0; _stage_meta_lbl.offset_bottom = 490.0
	SfxtUi.style_label(_stage_meta_lbl, SfxtUi.font_header(), 15, Color(0.92, 0.90, 0.86), 3, Vector2i(1, 2))
	_stage_overlay.add_child(_stage_meta_lbl)

	var turf_row := HBoxContainer.new()
	turf_row.offset_left = 62.0; turf_row.offset_right = 1040.0
	turf_row.offset_top = 494.0; turf_row.offset_bottom = 524.0
	turf_row.add_theme_constant_override("separation", 8)
	_stage_overlay.add_child(turf_row)

	_stage_turf_icon = TextureRect.new()
	_stage_turf_icon.texture = HOME_TURF_TEX
	_stage_turf_icon.custom_minimum_size = Vector2(22.0, 22.0)
	_stage_turf_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_turf_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage_turf_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	turf_row.add_child(_stage_turf_icon)

	_stage_turf_lbl = Label.new()
	SfxtUi.style_label(_stage_turf_lbl, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	turf_row.add_child(_stage_turf_lbl)

	# Clickable Left / Right Carousel Arrows
	_stage_arrows.clear()
	for dir in [-1, 1]:
		var arr := Label.new()
		arr.text = "‹" if dir < 0 else "›"
		arr.offset_left = 20.0 if dir < 0 else 1220.0
		arr.offset_right = 60.0 if dir < 0 else 1260.0
		arr.offset_top = 564.0; arr.offset_bottom = 656.0
		arr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		arr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		arr.mouse_filter = Control.MOUSE_FILTER_STOP
		arr.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		arr.z_index = 6
		SfxtUi.style_label(arr, SfxtUi.font_display(), 44, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
		arr.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if GameState.is_online() and not bool(GameState.get_net().get("is_host")):
					return
				var total := _stage_choices().size()
				_stage_index = (_stage_index + dir + total) % total
				AudioManager.play_sfx(&"ui_move")
				if GameState.is_online() and bool(GameState.get_net().get("is_host")):
					GameState.get_net().call("send_char_select_event", {"a": "stage_move", "idx": _stage_index})
				_update_stage_preview(false)
		)
		_stage_overlay.add_child(arr)
		_stage_arrows.append(arr)

	# Clean 5-Slot Perspective Stage Carousel along the bottom
	var slot_specs := [
		{"cx": 164.0, "cy": 612.0, "w": 196.0, "h": 92.0, "a": 0.50, "z": 1, "active": false},
		{"cx": 384.0, "cy": 612.0, "w": 212.0, "h": 98.0, "a": 0.80, "z": 2, "active": false},
		{"cx": 640.0, "cy": 604.0, "w": 272.0, "h": 116.0, "a": 1.00, "z": 5, "active": true},
		{"cx": 896.0, "cy": 612.0, "w": 212.0, "h": 98.0, "a": 0.80, "z": 2, "active": false},
		{"cx": 1116.0, "cy": 612.0, "w": 196.0, "h": 92.0, "a": 0.50, "z": 1, "active": false},
	]
	for s_idx in slot_specs.size():
		var sp: Dictionary = slot_specs[s_idx]
		var w_c: float = float(sp["w"])
		var h_c: float = float(sp["h"])
		var is_mid: bool = bool(sp["active"])
		var card := Panel.new()
		card.offset_left = float(sp["cx"]) - w_c * 0.5
		card.offset_right = float(sp["cx"]) + w_c * 0.5
		card.offset_top = float(sp["cy"]) - h_c * 0.5
		card.offset_bottom = float(sp["cy"]) + h_c * 0.5
		card.pivot_offset = Vector2(w_c * 0.5, h_c * 0.5)
		card.z_index = int(sp["z"])
		card.modulate.a = float(sp["a"])
		var sb := StyleBoxFlat.new()
		sb.bg_color = SfxtUi.INK
		sb.set_border_width_all(3 if is_mid else 1)
		sb.border_color = SfxtUi.GOLD_HI if is_mid else Color(1.0, 1.0, 1.0, 0.24)
		if is_mid:
			sb.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
			sb.shadow_size = 18
		card.add_theme_stylebox_override("panel", sb)
		var rel_offset := s_idx - 2
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if GameState.is_online() and not bool(GameState.get_net().get("is_host")):
					return
				if rel_offset == 0:
					_confirm_stage_pick()
				else:
					var total := _stage_choices().size()
					_stage_index = (_stage_index + rel_offset + total) % total
					AudioManager.play_sfx(&"ui_move")
					if GameState.is_online() and bool(GameState.get_net().get("is_host")):
						GameState.get_net().call("send_char_select_event", {"a": "stage_move", "idx": _stage_index})
					_update_stage_preview(false)
		)
		_stage_overlay.add_child(card)
		_carousel_cards.append(card)

		var img := TextureRect.new()
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		var pad := 3.0 if is_mid else 1.0
		img.offset_left = pad; img.offset_top = pad; img.offset_right = -pad; img.offset_bottom = -pad
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(img)
		_carousel_imgs.append(img)

		var strip := ColorRect.new()
		strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		strip.offset_left = pad; strip.offset_right = -pad
		strip.offset_top = -24.0 if is_mid else -19.0
		strip.offset_bottom = -pad
		strip.color = Color(0.02, 0.02, 0.03, 0.82)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(strip)

		var lbl := Label.new()
		lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lbl.offset_left = 6.0; lbl.offset_right = -6.0
		lbl.offset_top = -24.0 if is_mid else -20.0
		lbl.offset_bottom = -2.0
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		SfxtUi.style_label(lbl, SfxtUi.font_header() if is_mid else SfxtUi.font_meta(), 14 if is_mid else 11, SfxtUi.GOLD_HI if is_mid else SfxtUi.BONE, 2, Vector2i(1, 1))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(lbl)
		_carousel_lbls.append(lbl)

		var turf_tag := Label.new()
		turf_tag.offset_left = 8.0; turf_tag.offset_top = 6.0
		turf_tag.offset_right = 120.0; turf_tag.offset_bottom = 24.0
		turf_tag.text = "HOME TURF"
		turf_tag.visible = false
		SfxtUi.style_label(turf_tag, SfxtUi.font_header(), 11, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
		turf_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(turf_tag)
		_carousel_turfs.append(turf_tag)

		var rnd_glyph := Label.new()
		rnd_glyph.name = "RandomGlyph"
		rnd_glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
		rnd_glyph.offset_bottom = -20.0
		rnd_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rnd_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rnd_glyph.text = "?"
		rnd_glyph.visible = false
		SfxtUi.style_label(rnd_glyph, SfxtUi.font_impact(), 54 if is_mid else 38, SfxtUi.GOLD_HI, 5, Vector2i(2, 3))
		rnd_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(rnd_glyph)

	_stage_hint_lbl = Label.new()
	_stage_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_stage_hint_lbl.offset_top = -34.0; _stage_hint_lbl.offset_bottom = -8.0
	_stage_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_hint_lbl.text = "[←→] BROWSE STAGES   •   [ENTER / A] FIGHT   •   [ESC / B] BACK"
	SfxtUi.style_label(_stage_hint_lbl, SfxtUi.font_meta(), 13, Color(0.86, 0.84, 0.80), 3, Vector2i(1, 1))
	_stage_overlay.add_child(_stage_hint_lbl)


func _make_stage_fighter_thumb(flip_x: bool) -> TextureRect:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(46.0, 46.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = SfxtUi.INK
	sb.set_border_width_all(2)
	sb.border_color = SfxtUi.CRIMSON if flip_x else SfxtUi.GOLD
	frame.add_theme_stylebox_override("panel", sb)

	var clip := Control.new()
	clip.custom_minimum_size = Vector2(42.0, 42.0)
	clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip.clip_contents = true
	frame.add_child(clip)

	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_bottom = 8.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.flip_h = flip_x
	clip.add_child(tr)
	return tr


func _build_footer() -> void:
	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_top = -32.0; _hint_label.offset_bottom = -8.0
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SfxtUi.style_label(_hint_label, SfxtUi.font_meta(), 13, Color(0.84, 0.82, 0.78), 3, Vector2i(1, 1))
	add_child(_hint_label)

	_controls_btn = Button.new()
	_controls_btn.text = "CONTROLS  [F1]"
	_controls_btn.offset_left = 1044.0; _controls_btn.offset_right = 1236.0
	_controls_btn.offset_top = 20.0; _controls_btn.offset_bottom = 58.0
	_style_header_button(_controls_btn)
	_controls_btn.pressed.connect(_open_controls_menu)
	add_child(_controls_btn)


func _open_controls_menu() -> void:
	if _controls_open or _starting:
		return
	_controls_open = true
	_controls_btn.disabled = true
	if _vs_cpu_btn != null:
		_vs_cpu_btn.disabled = true
	AudioManager.play_sfx(&"ui_confirm")
	var cm := ControlsMenu.new()
	_controls_menu = cm
	add_child(cm)
	cm.closed.connect(func():
		_controls_menu = null
		_controls_open = false
		_controls_btn.disabled = false
		if _vs_cpu_btn != null:
			_vs_cpu_btn.disabled = false
	)


func _process(delta: float) -> void:
	_time += delta
	if background_tex != null:
		var bg_s := 1.03 + 0.014 * sin(_time * 0.42)
		background_tex.scale = Vector2(bg_s, bg_s)
	for i in 2:
		if i < _hero_busts.size():
			var bob := sin(_time * 1.45 + float(i) * 1.7) * 4.0
			_hero_busts[i].offset_top = -22.0 + bob
			_hero_busts[i].offset_bottom = 454.0 + bob
	if _picking_stage:
		var s := 1.05 + 0.022 * sin(_time * 0.30)
		_stage_bg_cur.scale = Vector2(s, s)
		_stage_bg_cur.position = Vector2(sin(_time * 0.20) * 14.0, cos(_time * 0.16) * 5.0)
		if _stage_bg_next.modulate.a > 0.001:
			_stage_bg_next.scale = Vector2(s, s)
			_stage_bg_next.position = _stage_bg_cur.position
		if not _starting and _stage_timer_enabled():
			_tick_stage_select_timer(delta)
	elif GameState.is_single_pick_mode():
		_arcade_cycle_timer += delta
		if _arcade_cycle_timer >= 2.2:
			_arcade_cycle_timer = 0.0
			var pool := GameState.bosses if GameState.is_god_rush() else GameState.roster
			_arcade_preview_idx = (_arcade_preview_idx + 1) % maxi(pool.size(), 1)
			_update_arcade_preview()
	elif GameState.is_tournament() and _draft_phase in [DraftPhase.BAN, DraftPhase.PICK_P1, DraftPhase.PICK_P2] and not _starting:
		_tick_tournament_timer(delta)
	elif GameState.is_online() and not GameState.is_tournament():
		_tick_online_pick_timer(delta)


# --- Input & Cheat Handling -------------------------------------------------

func _return_to_main_menu() -> void:
	if _starting:
		return
	if GameState.is_online():
		if GameState.is_tournament() or _picking_stage or bool(_locked[0]) or bool(_locked[1]) or not (_tag_draft[0] as Array).is_empty() or not (_tag_draft[1] as Array).is_empty():
			_open_leave_confirm_overlay()
			return
	_leave_char_select_confirmed()


func _leave_char_select_confirmed() -> void:
	AudioManager.stop_pick_voice()
	AudioManager.play_sfx(&"ui_back")
	if GameState.is_online():
		GameState.get_net().call("disconnect_session", true)
		GameState.start_online_lobby()
	else:
		GameState.go_to_main_menu()


func _open_leave_confirm_overlay() -> void:
	if _leave_confirm_overlay != null and is_instance_valid(_leave_confirm_overlay):
		return
	AudioManager.play_sfx(&"ui_move")
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.z_index = 45
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ov)
	_leave_confirm_overlay = ov

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.016, 0.024, 0.86)
	ov.add_child(dim)

	var box := Panel.new()
	box.offset_left = 380.0; box.offset_right = 900.0
	box.offset_top = 236.0; box.offset_bottom = 484.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.058, 0.075, 0.98)
	sb.set_border_width_all(2)
	sb.border_color = SfxtUi.CRIMSON_HI
	box.add_theme_stylebox_override("panel", sb)
	ov.add_child(box)

	var hdr := Label.new()
	hdr.offset_left = 24.0; hdr.offset_right = 496.0
	hdr.offset_top = 28.0; hdr.offset_bottom = 76.0
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.text = "LEAVE TOURNAMENT DRAFT?" if GameState.is_tournament() else "LEAVE ONLINE MATCH?"
	SfxtUi.style_label(hdr, SfxtUi.font_display(), 34, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
	box.add_child(hdr)

	var sub := Label.new()
	sub.offset_left = 30.0; sub.offset_right = 490.0
	sub.offset_top = 86.0; sub.offset_bottom = 126.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.text = "DISCONNECT & RETURN TO LOBBY?"
	SfxtUi.style_label(sub, SfxtUi.font_header(), 14, SfxtUi.BONE, 2, Vector2i(1, 1))
	box.add_child(sub)

	var stay_btn := Button.new()
	stay_btn.offset_left = 36.0; stay_btn.offset_right = 246.0
	stay_btn.offset_top = 166.0; stay_btn.offset_bottom = 216.0
	stay_btn.text = "STAY"
	UiStyle.style_button(stay_btn, 16)
	stay_btn.pressed.connect(func():
		AudioManager.play_sfx(&"ui_back")
		if _leave_confirm_overlay != null and is_instance_valid(_leave_confirm_overlay):
			_leave_confirm_overlay.queue_free()
			_leave_confirm_overlay = null
	)
	box.add_child(stay_btn)

	var leave_btn := Button.new()
	leave_btn.offset_left = 274.0; leave_btn.offset_right = 484.0
	leave_btn.offset_top = 166.0; leave_btn.offset_bottom = 216.0
	leave_btn.text = "LEAVE & DISCONNECT"
	UiStyle.style_button(leave_btn, 16)
	leave_btn.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
	leave_btn.pressed.connect(func():
		if _leave_confirm_overlay != null and is_instance_valid(_leave_confirm_overlay):
			_leave_confirm_overlay.queue_free()
			_leave_confirm_overlay = null
		_leave_char_select_confirmed()
	)
	box.add_child(leave_btn)


func _exit_stage_select() -> void:
	if _starting:
		return
	if GameState.is_online():
		if GameState.is_tournament() or not bool(GameState.get_net().get("is_host")):
			_open_leave_confirm_overlay()
			return
	elif GameState.is_tournament():
		return
	_picking_stage = false
	_locked = [false, false]
	if GameState.is_tournament():
		_draft_phase = DraftPhase.PICK_P1
		_draft_turn = 0
		_advance_cursor_past_banned(0)
	if GameState.is_tag_team():
		for side in 2:
			if not (_tag_draft[side] as Array).is_empty():
				(_tag_draft[side] as Array).pop_back()
	if GameState.is_online():
		GameState.get_net().call("send_char_select_event", {"a": "stage_back"})
	AudioManager.play_sfx(&"ui_back")
	_refresh(false)


func _is_escape_event(event: InputEvent) -> bool:
	if event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		return true
	if event is InputEventKey and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		return true
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK]:
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _controls_open:
		return
	if not (event.is_pressed() and not event.is_echo()):
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_F1:
		_open_controls_menu()
		get_viewport().set_input_as_handled()
		return
	if _starting and not _picking_stage:
		if _is_escape_event(event) and GameState.is_online() and not GameState.is_tournament():
			_skip_announcer = true
			_starting = false
			AudioManager.stop_pick_voice()
			var my_s := _online_local_slot()
			_locked[my_s] = false
			if GameState.is_tag_team() and not (_tag_draft[my_s] as Array).is_empty():
				(_tag_draft[my_s] as Array).pop_back()
			GameState.get_net().call("send_char_select_event", {"a": "unlock", "s": my_s})
			AudioManager.play_sfx(&"ui_back")
			_refresh(false)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey:
			var kc: int = event.keycode
			if not (kc in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]):
				_skip_announcer = true
				AudioManager.stop_pick_voice()
				if not GameState.is_single_pick_mode():
					_starting = false
					_open_stage_select()
				get_viewport().set_input_as_handled()
		return
	if _starting:
		return
	_feed_god_code(event)
	if _feed_dev_code(event):
		get_viewport().set_input_as_handled()
		return
	if _picking_stage:
		if _leave_confirm_overlay != null and is_instance_valid(_leave_confirm_overlay):
			if _is_escape_event(event):
				get_viewport().set_input_as_handled()
				_leave_confirm_overlay.queue_free()
				_leave_confirm_overlay = null
				AudioManager.play_sfx(&"ui_back")
			return
		if _is_escape_event(event):
			get_viewport().set_input_as_handled()
			_exit_stage_select()
			return
		_handle_stage_input(event)
		return
	if GameState.is_tournament():
		if _draft_phase == DraftPhase.DONE or _draft_transition_pause > 0.0:
			return
		var turn := _draft_turn
		if GameState.is_online():
			var my_slot := _online_local_slot()
			if _is_escape_event(event):
				get_viewport().set_input_as_handled()
				if _leave_confirm_overlay != null and is_instance_valid(_leave_confirm_overlay):
					_leave_confirm_overlay.queue_free()
					_leave_confirm_overlay = null
					AudioManager.play_sfx(&"ui_back")
				else:
					_open_leave_confirm_overlay()
				return
			if _leave_confirm_overlay != null and is_instance_valid(_leave_confirm_overlay):
				return
			if _draft_transition_pause > 0.0:
				return
			if turn != my_slot:
				return
			_handle_tournament_turn_input(my_slot, event, true)
			return
		# Offline Tournament: once rounds & bans are locked in and draft begins, Return/ESC is disabled!
		if _is_escape_event(event):
			get_viewport().set_input_as_handled()
			return
		if _draft_transition_pause > 0.0:
			return
		_handle_tournament_turn_input(turn, event, false)
		return
	if GameState.is_online():
		var my_slot := _online_local_slot()
		if _leave_confirm_overlay != null and is_instance_valid(_leave_confirm_overlay):
			if _is_escape_event(event):
				get_viewport().set_input_as_handled()
				_leave_confirm_overlay.queue_free()
				_leave_confirm_overlay = null
				AudioManager.play_sfx(&"ui_back")
			return
		if _is_escape_event(event):
			get_viewport().set_input_as_handled()
			if _locked[my_slot] or (GameState.is_tag_team() and not (_tag_draft[my_slot] as Array).is_empty()):
				_locked[my_slot] = false
				if GameState.is_tag_team() and not (_tag_draft[my_slot] as Array).is_empty():
					(_tag_draft[my_slot] as Array).pop_back()
				GameState.get_net().call("send_char_select_event", {"a": "unlock", "s": my_slot})
				AudioManager.play_sfx(&"ui_back")
				_refresh(false)
			else:
				_return_to_main_menu()
			return
		_handle_player_input(my_slot, event, true)
		return
	var no_picks: bool = (not bool(_locked[0])) and (not bool(_locked[1])) and (_tag_draft[0] as Array).is_empty() and (_tag_draft[1] as Array).is_empty()
	if _is_escape_event(event):
		get_viewport().set_input_as_handled()
		if no_picks:
			_return_to_main_menu()
			return
		# Undo last pick cleanly (in 3v3 ALWAYS pop the drafted slot when unlocking so a player can NEVER exceed 3!)
		if _locked[1]:
			_locked[1] = false
			if GameState.is_tag_team() and not (_tag_draft[1] as Array).is_empty():
				(_tag_draft[1] as Array).pop_back()
		elif not (_tag_draft[1] as Array).is_empty():
			(_tag_draft[1] as Array).pop_back()
		elif _locked[0]:
			_locked[0] = false
			if GameState.is_tag_team() and not (_tag_draft[0] as Array).is_empty():
				(_tag_draft[0] as Array).pop_back()
		elif not (_tag_draft[0] as Array).is_empty():
			(_tag_draft[0] as Array).pop_back()
		AudioManager.play_sfx(&"ui_back")
		_refresh(false)
		return
	if _can_use_cpu_toggle() and event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_TAB:
		_cycle_versus_cpu(-1 if (event as InputEventKey).shift_pressed else 1)
		get_viewport().set_input_as_handled()
		return
	if GameState.is_training() or GameState.is_versus_cpu():
		var active_slot := 1 if _locked[0] else 0
		_handle_player_input(active_slot, event, true)
		return
	_handle_player_input(0, event, GameState.is_single_pick_mode())
	if not GameState.is_single_pick_mode():
		_handle_player_input(1, event, false)


func _is_deselect_pressed(i: int, event: InputEvent, allow_ui_keys: bool) -> bool:
	var p_num := 1 if (GameState.is_online() or ((GameState.is_training() or GameState.is_versus_cpu()) and i == 1)) else (i + 1)
	var prefix := "p%d_" % p_num
	if event.is_action_pressed(prefix + "block") or event.is_action_pressed(prefix + "seize") or event.is_action_pressed(prefix + "ultimate"):
		return true
	if GameState.joy_event_matches_action(p_num, event, &"seize"):
		return true
	if allow_ui_keys and event.is_action_pressed(&"menu_back"):
		return true
	return false


func _handle_player_input(i: int, event: InputEvent, allow_ui_keys: bool) -> void:
	var p_num := 1 if (GameState.is_online() or ((GameState.is_training() or GameState.is_versus_cpu()) and i == 1)) else (i + 1)
	var prefix := "p%d_" % p_num
	if _locked[i]:
		if _is_deselect_pressed(i, event, allow_ui_keys):
			_locked[i] = false
			if GameState.is_tag_team() and not (_tag_draft[i] as Array).is_empty():
				(_tag_draft[i] as Array).pop_back()
			if GameState.is_online():
				GameState.get_net().call("send_char_select_event", {"a": "unlock", "s": i})
			AudioManager.play_sfx(&"ui_back")
			_refresh(false)
		return
	if GameState.is_tag_team() and not (_tag_draft[i] as Array).is_empty():
		if _is_deselect_pressed(i, event, allow_ui_keys):
			(_tag_draft[i] as Array).pop_back()
			if GameState.is_online():
				GameState.get_net().call("send_char_select_event", {"a": "unlock", "s": i})
			AudioManager.play_sfx(&"ui_back")
			_refresh(false)
			return
	if (GameState.is_training() or GameState.is_versus_cpu()) and i == 1 and _is_deselect_pressed(1, event, true):
		_locked[0] = false
		if GameState.is_tag_team() and not (_tag_draft[0] as Array).is_empty():
			(_tag_draft[0] as Array).pop_back()
		AudioManager.play_sfx(&"ui_back")
		_refresh(false)
		return
	if _pressed(event, prefix + "left", allow_ui_keys, &"ui_left") or GameState.joy_event_matches_action(p_num, event, &"left"):
		_move_step(i, -1)
	elif _pressed(event, prefix + "right", allow_ui_keys, &"ui_right") or GameState.joy_event_matches_action(p_num, event, &"right"):
		_move_step(i, 1)
	elif _pressed(event, prefix + "jump", allow_ui_keys, &"ui_up") or GameState.joy_event_matches_action(p_num, event, &"jump"):
		_move_step(i, -_grid_cols)
	elif _pressed(event, prefix + "crouch", allow_ui_keys, &"ui_down") or GameState.joy_event_matches_action(p_num, event, &"crouch"):
		_move_step(i, _grid_cols)
	elif event.is_action_pressed(prefix + "light") or event.is_action_pressed(prefix + "heavy") \
			or GameState.joy_event_matches_action(p_num, event, &"light") \
			or GameState.joy_event_matches_action(p_num, event, &"heavy") \
			or (allow_ui_keys and event.is_action_pressed(&"ui_accept")):
		_lock(i)


func _is_card_navigable(idx: int) -> bool:
	if idx < 0 or idx >= _cards.size():
		return false
	var c := _cards[idx]
	if c == null or not c.visible:
		return false
	if c.is_random:
		return true
	var w := c.warrior
	if w == null:
		return false
	if w.is_boss and not GameState.gods_selectable():
		return false
	if w.is_dev and not GameState.cheat_dev_active:
		return false
	return true


func _move_step(i: int, step: int) -> void:
	var total := _cards.size()
	if total <= 0:
		return
	var next_idx: int = (int(_cursor[i]) + step + total * 4) % total
	for _attempt in total:
		if _is_card_navigable(next_idx):
			_move(i, next_idx)
			return
		var s := 1 if step > 0 else -1
		next_idx = (next_idx + s + total) % total


func _feed_dev_code(event: InputEvent) -> bool:
	if GameState.is_tournament() or GameState.is_online():
		return false
	if not (event is InputEventKey) or not GameState.dev_selectable() or GameState.cheat_dev_active:
		return false
	var kc := (event as InputEventKey).keycode
	if kc < KEY_A or kc > KEY_Z:
		return false
	var ch := char(kc - KEY_A + ord("a"))
	var candidate := _dev_code_buffer + ch
	if DEV_CODE.begins_with(candidate): _dev_code_buffer = candidate
	elif DEV_CODE.begins_with(ch): _dev_code_buffer = ch
	else: _dev_code_buffer = ""; return false
	if _dev_code_buffer == DEV_CODE:
		GameState.cheat_dev_active = true
		_locked[0] = false; _locked[1] = false
		(_tag_draft[0] as Array).clear(); (_tag_draft[1] as Array).clear()
		for dev_w in GameState.dev_roster:
			_spawn_card(dev_w, true, true)
		if _random_card != null and is_instance_valid(_random_card):
			# Keep RANDOM cleanly at the last grid slot after Dev characters appear!
			var r_idx := _cards.find(_random_card)
			if r_idx >= 0:
				_cards.remove_at(r_idx)
				_cards.append(_random_card)
				_roster_grid.move_child(_random_card, _roster_grid.get_child_count() - 1)
				for side in 2:
					if _cursor[side] == r_idx:
						_cursor[side] = _cards.size() - 1
					elif _cursor[side] > r_idx:
						_cursor[side] -= 1
		_layout_roster_grids()
		AudioManager.play_sfx(&"special_ready", 2.5)
		_backdrop.trigger_lock_flash(0); _backdrop.trigger_lock_flash(1)
		_refresh(true)
		return true
	return _dev_code_buffer.length() >= 1


func _feed_god_code(event: InputEvent) -> void:
	if GameState.is_tournament() or GameState.is_online():
		return
	if not (event is InputEventKey):
		return
	var kev := event as InputEventKey
	if not kev.pressed or kev.echo:
		return
	var key := kev.keycode
	var digit := -1
	if key >= KEY_0 and key <= KEY_9: digit = key - KEY_0
	elif key >= KEY_KP_0 and key <= KEY_KP_9: digit = key - KEY_KP_0
	else: return
	_cheat_buffer = (_cheat_buffer + str(digit)).right(GOD_CODE.length())
	if _cheat_buffer == GOD_CODE and not GameState.cheat_gods_active:
		GameState.cheat_gods_active = true
		for card in _cards:
			if card.warrior != null and card.warrior.is_boss:
				card.visible = true
				card.setup(card.warrior, GameState.is_warrior_unlocked(card.warrior))
		_layout_roster_grids()
		AudioManager.play_sfx(&"special_ready")
		_refresh(false)


func _pressed(event: InputEvent, action: String, arcade: bool, ui_action: StringName) -> bool:
	return event.is_action_pressed(action) or (arcade and event.is_action_pressed(ui_action))


func _move(i: int, index: int) -> void:
	_cursor[i] = index
	if GameState.is_online() and i == _online_local_slot():
		GameState.get_net().call("send_char_select_event", {"a": "move", "s": i, "idx": index, "wid": _card_wid(index)})
	AudioManager.play_sfx(&"ui_move")
	_refresh(true, i)


func _lock(i: int) -> void:
	_apply_lock(i, true)


func _pick_random_card_index(side: int) -> int:
	var pool: Array[int] = []
	var fallback: Array[int] = []
	var drafted: Array = (_tag_draft[side] as Array) if GameState.is_tag_team() else []
	for idx in _cards.size():
		if not _is_card_navigable(idx):
			continue
		var c := _cards[idx]
		if c == null or c.is_random or c.warrior == null or not c.is_unlocked or c.is_banned:
			continue
		fallback.append(idx)
		if not (c.warrior in drafted):
			pool.append(idx)
	if not pool.is_empty():
		return pool[randi() % pool.size()]
	if not fallback.is_empty():
		return fallback[randi() % fallback.size()]
	return 0


func _apply_lock(i: int, send_net: bool) -> void:
	var card := _cards[_cursor[i]]
	if card != null and card.is_random:
		# Roll an eligible unlocked/non-banned champion (avoiding duplicate teammates in 3v3 Tag Team!)
		var rolled := _pick_random_card_index(i)
		_cursor[i] = rolled
		card = _cards[rolled]
	if card == null or card.warrior == null or (send_net and not card.is_unlocked) or card.is_banned:
		if send_net:
			get_viewport().set_input_as_handled()
		AudioManager.play_sfx(&"ui_back")
		if card != null:
			card.trigger_deny_shake()
		return
	if send_net:
		get_viewport().set_input_as_handled()
	if GameState.is_tournament():
		_locked[i] = true
		if send_net and GameState.is_online() and i == _online_local_slot():
			GameState.get_net().call("send_char_select_event", {"a": "lock", "s": i, "idx": _cursor[i], "wid": _card_wid(_cursor[i])})
		AudioManager.play_sfx(&"ui_confirm")
		AudioManager.play_pick_voice(card.warrior.id)
		_backdrop.trigger_lock_flash(i)
		_play_hero_lock_flex(i)
		if _draft_phase == DraftPhase.PICK_P1 and i == 0:
			_draft_phase = DraftPhase.PICK_P2
			_draft_turn = 1
			_t_draft_timer = TOURNAMENT_TURN_SEC
			_t_last_warn_sec = -1
			_draft_transition_pause = TOURNAMENT_STEP_PAUSE_SEC
			_advance_cursor_past_banned(1)
			_refresh(false)
			return
		elif _draft_phase == DraftPhase.PICK_P2 and i == 1:
			_draft_phase = DraftPhase.DONE
			_refresh(false)
			_skip_announcer = false
			_starting = true
			await get_tree().create_timer(0.32).timeout
			if not is_inside_tree() or _skip_announcer or (GameState.is_online() and not bool(GameState.get_net().get("peer_connected"))): return
			await AudioManager.wait_pick_voice_done()
			if not is_inside_tree() or _skip_announcer or (GameState.is_online() and not bool(GameState.get_net().get("peer_connected"))): return
			_starting = false
			_open_stage_select()
			return
	if GameState.is_tag_team():
		var draft: Array = _tag_draft[i]
		if draft.size() >= 3:
			_locked[i] = true
			return
		if card.warrior in draft:
			AudioManager.play_sfx(&"ui_back")
			card.trigger_deny_shake()
			return
		draft.append(card.warrior)
		if send_net and GameState.is_online() and i == _online_local_slot():
			GameState.get_net().call("send_char_select_event", {"a": "lock", "s": i, "idx": _cursor[i], "wid": _card_wid(_cursor[i])})
		AudioManager.play_sfx(&"ui_confirm")
		AudioManager.play_pick_voice(card.warrior.id)
		_backdrop.trigger_lock_flash(i)
		if draft.size() >= 3:
			_locked[i] = true
			_play_hero_lock_flex(i)
		_refresh(false)
		if _locked[0] and _locked[1]:
			_skip_announcer = false
			_starting = true
			await get_tree().create_timer(0.32).timeout
			if not is_inside_tree() or _skip_announcer or (GameState.is_online() and not bool(GameState.get_net().get("peer_connected"))): return
			await AudioManager.wait_pick_voice_done()
			if not is_inside_tree() or _skip_announcer or (GameState.is_online() and not bool(GameState.get_net().get("peer_connected"))): return
			_starting = false
			_open_stage_select()
		return

	_locked[i] = true
	if send_net and GameState.is_online() and i == _online_local_slot():
		GameState.get_net().call("send_char_select_event", {"a": "lock", "s": i, "idx": _cursor[i], "wid": _card_wid(_cursor[i])})
	AudioManager.play_sfx(&"ui_confirm")
	AudioManager.play_pick_voice(card.warrior.id)
	_backdrop.trigger_lock_flash(i)
	_play_hero_lock_flex(i)
	_refresh(false)
	if GameState.is_single_pick_mode():
		_skip_announcer = false
		_starting = true
		await get_tree().create_timer(0.32).timeout
		if not is_inside_tree(): return
		if not _skip_announcer:
			await AudioManager.wait_pick_voice_done()
			if not is_inside_tree(): return
		_starting = false
		warrior_selected.emit(1, _cards[_cursor[0]].warrior)
	elif _locked[0] and _locked[1]:
		_skip_announcer = false
		_starting = true
		await get_tree().create_timer(0.32).timeout
		if not is_inside_tree() or _skip_announcer or (GameState.is_online() and not bool(GameState.get_net().get("peer_connected"))): return
		await AudioManager.wait_pick_voice_done()
		if not is_inside_tree() or _skip_announcer or (GameState.is_online() and not bool(GameState.get_net().get("peer_connected"))): return
		_starting = false
		_open_stage_select()


func _stage_timer_enabled() -> bool:
	return GameState.is_tournament() or GameState.is_online()


func _tick_stage_select_timer(delta: float) -> void:
	_stage_timer -= delta
	var disp_sec := maxf(_stage_timer, 0.0)
	if _stage_timer_widget != null:
		_stage_timer_widget.set_timer(disp_sec, TOURNAMENT_TURN_SEC)
	var ceil_sec := int(ceil(disp_sec))
	if ceil_sec >= 1 and ceil_sec <= 5 and ceil_sec != _stage_last_warn_sec:
		_stage_last_warn_sec = ceil_sec
		AudioManager.play_sfx(&"ui_move", -2.0, 1.38)
	if _stage_timer <= 0.0:
		if GameState.is_online() and not bool(GameState.get_net().get("is_host")):
			return
		# Time expired without confirming a map -> automatically pick a random map!
		_confirm_stage_pick(true)


func _open_stage_select() -> void:
	_close_controls_menu_if_open()
	_picking_stage = true
	_stage_overlay.visible = true
	_stage_timer = TOURNAMENT_TURN_SEC
	_stage_last_warn_sec = -1
	var use_timer := _stage_timer_enabled()
	if _stage_timer_widget != null:
		_stage_timer_widget.visible = use_timer
		if use_timer:
			_stage_timer_widget.reset_and_set(TOURNAMENT_TURN_SEC)
	if _stage_return_btn != null:
		if GameState.is_online():
			var is_host_online := bool(GameState.get_net().get("is_host"))
			_stage_return_btn.visible = true
			if is_host_online and not GameState.is_tournament():
				_stage_return_btn.offset_right = 236.0
				_stage_return_btn.text = "‹  CHANGE FIGHTERS"
				_style_header_button(_stage_return_btn)
			else:
				_stage_return_btn.offset_right = 216.0
				_stage_return_btn.text = "‹  LEAVE MATCH"
				_style_header_button(_stage_return_btn, Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.70), SfxtUi.CRIMSON_HI)
		else:
			_stage_return_btn.visible = not GameState.is_tournament()
	var is_online_client := GameState.is_online() and not bool(GameState.get_net().get("is_host"))
	for arr_lbl in _stage_arrows:
		arr_lbl.visible = not is_online_client
	if _online_pick_timer_widget != null:
		_online_pick_timer_widget.visible = false
	if _stage_hint_lbl != null:
		if is_online_client:
			_stage_hint_lbl.text = "WAITING FOR HOST..."
		else:
			_stage_hint_lbl.text = ""
	_stage_overlay.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_stage_overlay, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_stage_preview(true)
	_refresh(false)


func _play_hero_lock_flex(i: int) -> void:
	var spr := _hero_sprites[i]
	if spr.sprite_frames != null:
		var flex_anim := &"victory" if spr.sprite_frames.has_animation(&"victory") else &"heavy"
		if spr.sprite_frames.has_animation(flex_anim):
			spr.play(flex_anim)
	var rdy := _hero_ready[i]
	rdy.visible = true
	rdy.scale = Vector2(1.4, 0.82)
	var tw := create_tween()
	tw.tween_property(rdy, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _confirm_stage_pick(force_random: bool = false) -> void:
	if _starting:
		return
	if GameState.is_online() and not bool(GameState.get_net().get("is_host")):
		return
	_close_controls_menu_if_open()
	_starting = true
	if _stage_timer_widget != null:
		_stage_timer_widget.visible = false
	AudioManager.stop_pick_voice()
	AudioManager.play_sfx(&"ui_confirm")
	if not is_inside_tree():
		return
	if GameState.is_online() and not bool(GameState.get_net().get("peer_connected")):
		_starting = false
		return
	var choices := _stage_choices()
	var chosen_stage: StringName = &"random" if force_random else choices[clampi(_stage_index, 0, choices.size() - 1)]
	if chosen_stage == &"random":
		chosen_stage = GameState.STAGE_ORDER[randi() % GameState.STAGE_ORDER.size()]
	GameState.set_versus_stage(chosen_stage)
	if GameState.is_online():
		var p1_w: WarriorData = (_tag_draft[0][0] as WarriorData) if GameState.is_tag_team() else _cards[_cursor[0]].warrior
		var p2_w: WarriorData = (_tag_draft[1][0] as WarriorData) if GameState.is_tag_team() else _cards[_cursor[1]].warrior
		var t1_ids: Array = []
		var t2_ids: Array = []
		if GameState.is_tag_team():
			for w in (_tag_draft[0] as Array): t1_ids.append(String((w as WarriorData).id))
			for w in (_tag_draft[1] as Array): t2_ids.append(String((w as WarriorData).id))
		GameState.get_net().call("send_launch_match", chosen_stage, p1_w.id, p2_w.id, t1_ids, t2_ids)
		GameState.launch_online_match(chosen_stage, p1_w.id, p2_w.id, t1_ids, t2_ids)
		return
	if GameState.is_tag_team():
		var t1: Array[WarriorData] = []
		var t2: Array[WarriorData] = []
		for w in (_tag_draft[0] as Array): t1.append(w as WarriorData)
		for w in (_tag_draft[1] as Array): t2.append(w as WarriorData)
		GameState.on_tag_teams_selected(t1, t2)
	else:
		warrior_selected.emit(1, _cards[_cursor[0]].warrior)
		warrior_selected.emit(2, _cards[_cursor[1]].warrior)


func _handle_stage_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"p1_block") or event.is_action_pressed(&"p2_block") or event.is_action_pressed(&"p1_seize") or event.is_action_pressed(&"p2_seize") or event.is_action_pressed(&"menu_back") or GameState.joy_event_matches_action(1, event, &"seize") or GameState.joy_event_matches_action(2, event, &"seize"):
		get_viewport().set_input_as_handled()
		if not GameState.is_tournament():
			_exit_stage_select()
		return
	if GameState.is_online() and not bool(GameState.get_net().get("is_host")):
		return
	var count: int = _stage_choices().size()
	var moved := false
	if event.is_action_pressed(&"p1_left") or event.is_action_pressed(&"p2_left") or event.is_action_pressed(&"ui_left"):
		_stage_index = (_stage_index - 1 + count) % count
		moved = true
	elif event.is_action_pressed(&"p1_right") or event.is_action_pressed(&"p2_right") or event.is_action_pressed(&"ui_right"):
		_stage_index = (_stage_index + 1) % count
		moved = true
	elif event.is_action_pressed(&"p1_jump") or event.is_action_pressed(&"p2_jump") or event.is_action_pressed(&"ui_up"):
		_stage_index = (_stage_index - STAGE_COLS + count) % count
		moved = true
	elif event.is_action_pressed(&"p1_crouch") or event.is_action_pressed(&"p2_crouch") or event.is_action_pressed(&"ui_down"):
		_stage_index = (_stage_index + STAGE_COLS) % count
		moved = true
	elif event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p2_light") \
			or event.is_action_pressed(&"p1_heavy") or event.is_action_pressed(&"p2_heavy") \
			or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_confirm_stage_pick()
		return
	if moved:
		if GameState.is_online():
			GameState.get_net().call("send_char_select_event", {"a": "stage_move", "idx": _stage_index})
		AudioManager.play_sfx(&"ui_move")
		_update_stage_preview(false)


# --- Visual Refresh ---------------------------------------------------------

func _refresh(animate_slide: bool = false, moved_player: int = -1) -> void:
	var single_pick := GameState.is_single_pick_mode()
	for index in _cards.size():
		var p1 := 0
		var p2 := 0
		if _cursor[0] == index: p1 = 2 if _locked[0] else 1
		if not single_pick and _cursor[1] == index: p2 = 2 if _locked[1] else 1
		_cards[index].set_cursor(p1, p2)

	var c1 := _cards[_cursor[0]]
	var p1_tag := "TEAM 1 (%d/3)" % (_tag_draft[0] as Array).size() if GameState.is_tag_team() else "PLAYER 1"
	if GameState.is_online():
		p1_tag = ("T1 (%d/3) • %s" % [(_tag_draft[0] as Array).size(), _side_display_name(0)]) if GameState.is_tag_team() else ("P1  •  %s" % _side_display_name(0))
	_update_hero_side(0, c1.warrior, c1.is_unlocked, p1_tag, animate_slide and (moved_player == -1 or moved_player == 0))
	if single_pick:
		_update_arcade_preview()
	else:
		var c2 := _cards[_cursor[1]]
		var p2_tag := "TRAINING DUMMY" if GameState.is_training() else ("TEAM 2 (%d/3)" % (_tag_draft[1] as Array).size() if GameState.is_tag_team() else "PLAYER 2")
		if GameState.is_online():
			p2_tag = ("T2 (%d/3) • %s" % [(_tag_draft[1] as Array).size(), _side_display_name(1)]) if GameState.is_tag_team() else ("P2  •  %s" % _side_display_name(1))
		_update_hero_side(1, c2.warrior, c2.is_unlocked, p2_tag, animate_slide and (moved_player == -1 or moved_player == 1))

	if GameState.is_tag_team():
		for side in 2:
			var draft: Array = _tag_draft[side]
			var thumbs: Array = _tag_slot_thumbs[side]
			var lbls: Array = _tag_slot_labels[side]
			for s in 3:
				if s < draft.size():
					(thumbs[s] as TextureRect).texture = (draft[s] as WarriorData).cutin_texture
					(lbls[s] as Label).visible = false
				else:
					(thumbs[s] as TextureRect).texture = null
					(lbls[s] as Label).visible = true

	_stage_overlay.visible = _picking_stage
	if _vs_cpu_btn != null:
		_vs_cpu_btn.visible = not _picking_stage
	var dual_kb := GameState.is_dual_keyboard_active()
	if GameState.is_tournament():
		_refresh_tournament_banner()
	if _picking_stage:
		_update_stage_preview()
	elif GameState.is_tournament():
		var active_p := _side_display_name(_draft_turn)
		if GameState.is_online() and _draft_turn != _online_local_slot():
			_hint_label.text = "WAITING FOR %s..." % active_p
		else:
			_hint_label.text = ""
	elif dual_kb and not GameState.is_online():
		_hint_label.text = "DUAL KEYBOARD ACTIVE"
	elif GameState.is_training():
		_hint_label.text = "SELECT DUMMY" if _locked[0] else "SELECT FIGHTER"
	elif GameState.is_tag_team():
		_hint_label.text = "DRAFT 3 FIGHTERS"
	else:
		_hint_label.text = ""


func _get_sprite_metrics(warrior: WarriorData) -> Dictionary:
	## Computes exact visible torso horizontal center & foot bottom from the idle frame texture
	## so EVERY champion stands at the exact same mathematical distance from VS and grounded on the floor!
	if warrior == null or warrior.sprite_frames == null or not warrior.sprite_frames.has_animation(&"idle"):
		return {"cx_off": 0.0, "scale": 3.05, "y": 296.0}
	if _sprite_cx_cache.has(warrior.id):
		return _sprite_cx_cache[warrior.id]
	var tex := warrior.sprite_frames.get_frame_texture(&"idle", 0)
	var out := {"cx_off": 0.0, "scale": 3.05, "y": 296.0}
	if tex != null:
		var img := tex.get_image()
		if img != null:
			var fw := img.get_width()
			var fh := img.get_height()
			var y_lo := int(float(fh) * 0.35)
			var y_hi := int(float(fh) * 0.88)
			var sum_x := 0.0
			var cnt := 0
			var max_y := 0
			for y in range(0, fh, 2):
				for x in range(0, fw, 2):
					if img.get_pixel(x, y).a > 0.25:
						if y > max_y:
							max_y = y
						if y >= y_lo and y <= y_hi:
							sum_x += float(x)
							cnt += 1
			var base_sc := (128.0 / maxf(float(fh), 1.0)) * 3.05
			if warrior.id == &"joan_of_arc":
				base_sc *= 0.86
			var body_cx := (sum_x / float(cnt)) if cnt > 0 else (float(fw) * 0.5)
			var cx_off := -(body_cx - float(fw) * 0.5) * base_sc
			# Glue actual pixel feet cleanly to floor y = 452.0!
			var foot_from_center := (float(max_y) - float(fh) * 0.5) * base_sc
			var target_y := 452.0 - foot_from_center
			out = {"cx_off": cx_off, "scale": base_sc, "y": target_y}
	_sprite_cx_cache[warrior.id] = out
	return out


func _update_hero_side(i: int, warrior: WarriorData, unlocked: bool, tag_text: String, slide_in: bool) -> void:
	var is_p2 := (i == 1)
	_backdrop.p1_accent = SfxtUi.GOLD
	_backdrop.p2_accent = SfxtUi.CRIMSON

	if warrior == null:
		# Hovering the RANDOM card: show mystery flank cleanly with no sprite/bust error!
		_hero_locks[i].visible = false
		_hero_ready[i].visible = false
		_hero_busts[i].visible = false
		_hero_sprites[i].visible = false
		_hero_flanks[i].set_data(
			tag_text,
			"RANDOM",
			"MYSTERY CHAMPION  •  PRESS TO ROLL",
			[0, 0, 0],
			SfxtUi.CRIMSON if is_p2 else SfxtUi.GOLD
		)
		return

	_hero_locks[i].visible = not unlocked
	_hero_ready[i].visible = _locked[i] and unlocked

	# Atmospheric cut-in portrait looming clearly ABOVE & behind each fighter's live sprite
	var bust := _hero_busts[i]
	if warrior.cutin_texture != null:
		bust.visible = true
		bust.texture = warrior.cutin_texture
		bust.modulate = Color(0.06, 0.05, 0.08, 0.30) if not unlocked else (Color(1.0, 0.90, 0.92, 0.26) if is_p2 else Color(1.0, 0.96, 0.90, 0.26))
		if slide_in:
			var old_ctw: Tween = _cutin_tweens[i]
			if old_ctw != null: old_ctw.kill()
			var base_l := 110.0 if not is_p2 else 10.0
			var shift := -36.0 if not is_p2 else 36.0
			bust.offset_left = base_l + shift
			bust.offset_right = base_l + 520.0 + shift
			var ctw := create_tween().set_parallel(true)
			ctw.tween_property(bust, "offset_left", base_l, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			ctw.tween_property(bust, "offset_right", base_l + 520.0, 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_cutin_tweens[i] = ctw
	else:
		bust.visible = false

	var spr := _hero_sprites[i]
	if warrior.sprite_frames != null:
		spr.visible = true
		if spr.sprite_frames != warrior.sprite_frames:
			spr.sprite_frames = warrior.sprite_frames
		var m := _get_sprite_metrics(warrior)
		var sc: float = float(m["scale"])
		var cx_off: float = float(m["cx_off"]) * (-1.0 if is_p2 else 1.0)
		var target_x := (468.0 if not is_p2 else 812.0) + cx_off
		spr.scale = Vector2(sc, sc)
		spr.position.y = float(m["y"])
		var anim := &"victory" if (_locked[i] and unlocked and spr.sprite_frames.has_animation(&"victory")) else &"idle"
		if spr.sprite_frames.has_animation(anim):
			if not unlocked:
				spr.play(&"idle"); spr.pause(); spr.frame = 0
			elif spr.animation != anim or not spr.is_playing():
				spr.play(anim)
		spr.modulate = Color(0.05, 0.04, 0.08, 0.90) if not unlocked else Color.WHITE
		if slide_in:
			var old_tw: Tween = _bust_tweens[i]
			if old_tw != null: old_tw.kill()
			spr.position.x = target_x + (-34.0 if not is_p2 else 34.0)
			var tw := create_tween()
			tw.tween_property(spr, "position:x", target_x, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_bust_tweens[i] = tw
		else:
			spr.position.x = target_x
	else:
		spr.visible = false

	if not unlocked:
		_hero_flanks[i].set_data(tag_text, "LOCKED GOD", GameState.god_unlock_hint(warrior.id).replace("\n", "  •  ").to_upper(), [0, 0, 0], SfxtUi.CRIMSON)
		return

	_hero_flanks[i].set_data(
		tag_text,
		warrior.display_name.to_upper(),
		"%s  •  %s" % [warrior.homeland.to_upper(), warrior.special_name.to_upper()],
		[warrior.damage_rating, warrior.reach_rating, warrior.speed_rating],
		SfxtUi.CRIMSON if is_p2 else SfxtUi.GOLD
	)


func _update_arcade_preview() -> void:
	var pool := GameState.bosses if GameState.is_god_rush() else GameState.roster
	var rival: WarriorData = pool[_arcade_preview_idx % maxi(pool.size(), 1)]
	_backdrop.p2_accent = SfxtUi.GOLD if GameState.is_god_rush() else SfxtUi.CRIMSON
	_hero_locks[1].visible = false
	_hero_ready[1].visible = false
	_hero_busts[1].visible = rival.cutin_texture != null
	_hero_busts[1].texture = rival.cutin_texture
	_hero_busts[1].modulate = Color(0.08, 0.06, 0.10, 0.28)
	var spr := _hero_sprites[1]
	if rival.sprite_frames != null:
		spr.visible = true
		spr.sprite_frames = rival.sprite_frames
		var rm := _get_sprite_metrics(rival)
		var rsc: float = float(rm["scale"])
		spr.scale = Vector2(rsc, rsc)
		spr.position = Vector2(812.0 - float(rm["cx_off"]), float(rm["y"]))
		if spr.sprite_frames.has_animation(&"idle"): spr.play(&"idle")
		spr.modulate = Color(0.07, 0.06, 0.11, 0.86)

	if GameState.is_god_rush():
		_hero_watermarks[1].text = "GOD RUSH"
		_hero_flanks[1].set_data("GOD RUSH GAUNTLET", "5 MYTHIC GODS", "ANUBIS • SUSANOO • POSEIDON • THOR • ZEUS", [5, 5, 4], SfxtUi.GOLD)
	elif GameState.is_survival():
		_hero_watermarks[1].text = "SURVIVAL"
		_hero_flanks[1].set_data("ENDLESS SURVIVAL", "ONE LIFE", "BEST STREAK: %d  •  +30%% HP HEAL PER WIN" % GameState.survival_best_streak, [4, 4, 4], SfxtUi.CRIMSON)
	else:
		_hero_watermarks[1].text = "ARCADE"
		_hero_flanks[1].set_data("ARCADE GAUNTLET", "8 CHALLENGERS", "5 MORTALS  •  2 GODS  •  FINAL BOSS ZEUS", [4, 4, 4], SfxtUi.CRIMSON)


func _update_stage_preview(immediate: bool = false) -> void:
	var choices := _stage_choices()
	var total: int = choices.size()
	_stage_index = clampi(_stage_index, 0, total - 1)
	var stage_id: StringName = choices[_stage_index]
	var is_random := (stage_id == &"random")
	var w1: WarriorData = _cards[_cursor[0]].warrior
	var w2: WarriorData = _cards[_cursor[1]].warrior
	if GameState.is_tag_team():
		var d0: Array = _tag_draft[0]
		var d1: Array = _tag_draft[1]
		if not d0.is_empty(): w1 = d0[0] as WarriorData
		if not d1.is_empty(): w2 = d1[0] as WarriorData

	_stage_p1_thumb.texture = w1.cutin_texture
	_stage_p2_thumb.texture = w2.cutin_texture
	var n1 := ("TEAM %s" % w1.display_name.to_upper()) if GameState.is_tag_team() else w1.display_name.to_upper()
	var n2 := ("TEAM %s" % w2.display_name.to_upper()) if GameState.is_tag_team() else w2.display_name.to_upper()
	SfxtUi.fit_text(_stage_p1_name_lbl, n1, 210.0, 15, 11)
	SfxtUi.fit_text(_stage_p2_name_lbl, n2, 210.0, 15, 11)

	if is_random:
		_stage_counter_lbl.text = "RANDOM"
		_stage_name_lbl.text = "RANDOM MAP"
		_stage_meta_lbl.text = ""
	else:
		_stage_counter_lbl.text = "STAGE   %02d / %02d" % [_stage_index, GameState.STAGE_ORDER.size()]
		_stage_name_lbl.text = GameState.stage_name(stage_id).to_upper()
		_stage_meta_lbl.text = String(STAGE_META.get(stage_id, ""))

	if not immediate:
		_stage_name_lbl.offset_left = 30.0
		_stage_name_lbl.modulate.a = 0.0
		var ntw := create_tween()
		ntw.tween_property(_stage_name_lbl, "offset_left", 54.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		ntw.parallel().tween_property(_stage_name_lbl, "modulate:a", 1.0, 0.14)

	var next_tex: Texture2D = _stage_textures.get(&"ancient_arena" if is_random else stage_id, null)
	_stage_bg_cur.modulate = Color(0.24, 0.22, 0.20, 1.0) if is_random else Color.WHITE
	if immediate or _stage_bg_cur.texture == null:
		_stage_bg_cur.texture = next_tex
		_stage_bg_next.modulate.a = 0.0
	else:
		if _stage_bg_tween != null: _stage_bg_tween.kill()
		_stage_bg_next.texture = next_tex
		_stage_bg_next.modulate = Color(0.24, 0.22, 0.20, 0.0) if is_random else Color(1.0, 1.0, 1.0, 0.0)
		_stage_bg_tween = create_tween()
		_stage_bg_tween.tween_property(_stage_bg_next, "modulate:a", 1.0, 0.22)
		_stage_bg_tween.tween_callback(func() -> void:
			_stage_bg_cur.texture = next_tex
			_stage_bg_cur.modulate = Color(0.24, 0.22, 0.20, 1.0) if is_random else Color.WHITE
			_stage_bg_next.modulate.a = 0.0
		)

	for slot in 5:
		var idx := (_stage_index + (slot - 2) + total) % total
		var sid: StringName = choices[idx]
		var slot_rnd := (sid == &"random")
		_carousel_imgs[slot].texture = null if slot_rnd else _stage_textures.get(sid, null)
		_carousel_lbls[slot].text = "RANDOM MAP" if slot_rnd else GameState.stage_name(sid).to_upper()
		var rg := _carousel_cards[slot].get_node_or_null("RandomGlyph") as Label
		if rg != null:
			rg.visible = slot_rnd
		var has_ht := (not slot_rnd) and (not GameState.is_tournament()) and ((not Balance.home_turf_for(sid, w1.id).is_empty()) or (not Balance.home_turf_for(sid, w2.id).is_empty()))
		_carousel_turfs[slot].visible = has_ht
		if slot == 2 and not immediate:
			_carousel_cards[2].scale = Vector2(0.92, 0.92)
			var ctw := create_tween()
			ctw.tween_property(_carousel_cards[2], "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if is_random or GameState.is_tournament():
		_stage_turf_icon.visible = false
		_stage_turf_lbl.text = ""
	else:
		var t1 := Balance.home_turf_for(stage_id, w1.id)
		var t2 := Balance.home_turf_for(stage_id, w2.id)
		var notes: Array[String] = []
		if not t1.is_empty():
			notes.append("P1 %s HOME TURF  (%s)" % [w1.display_name.to_upper(), String(t1.get("desc", "")).to_upper()])
		if not t2.is_empty():
			notes.append("P2 %s HOME TURF  (%s)" % [w2.display_name.to_upper(), String(t2.get("desc", "")).to_upper()])
		var has_any := not notes.is_empty()
		_stage_turf_icon.visible = has_any
		_stage_turf_lbl.text = "   |   ".join(notes) if has_any else ""
		_stage_turf_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI)


# --- Minimal Open Components (Zero Box Clutter!) ----------------------------

# --- Tournament Mode Draft (Alternating Bans -> P1 Pick -> P2 Pick) ---------

func _init_tournament_draft() -> void:
	_draft_phase = DraftPhase.BAN
	_draft_turn = 0
	_t_bans = [[], []]
	_t_draft_timer = TOURNAMENT_TURN_SEC
	_t_last_warn_sec = -1
	GameState.tournament_banned_ids.clear()

	# Open-air sculpted Tournament Draft Header + 20s Esports Ban/Pick Chrono Medallion at top-center
	_t_ban_banner = TournamentDraftHeader.new()
	_t_ban_banner.offset_left = 290.0; _t_ban_banner.offset_right = 990.0
	_t_ban_banner.offset_top = 8.0; _t_ban_banner.offset_bottom = 172.0
	_t_ban_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_t_ban_banner)

	_t_ban_phase_lbl = _t_ban_banner.phase_lbl
	_t_ban_turn_lbl = _t_ban_banner.turn_lbl

	# Compact Banned-Champion portrait slots beneath both flanks (y=364..426)
	var per_p := clampi(GameState.tournament_bans_per_player, 1, 4)
	for side in 2:
		var is_p2 := (side == 1)
		var row := HBoxContainer.new()
		row.offset_left = 44.0 if not is_p2 else 948.0
		row.offset_right = 332.0 if not is_p2 else 1236.0
		row.offset_top = 368.0; row.offset_bottom = 426.0
		row.alignment = BoxContainer.ALIGNMENT_END if is_p2 else BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 6)
		add_child(row)
		var thumbs: Array = []
		for _b in per_p:
			var slot_p := Panel.new()
			slot_p.custom_minimum_size = Vector2(64.0, 56.0)
			var ssb := StyleBoxFlat.new()
			ssb.bg_color = Color(0.055, 0.032, 0.038, 0.92)
			ssb.set_border_width_all(1)
			ssb.border_color = Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.65)
			slot_p.add_theme_stylebox_override("panel", ssb)
			var clip := Control.new()
			clip.set_anchors_preset(Control.PRESET_FULL_RECT)
			clip.offset_left = 2.0; clip.offset_top = 2.0; clip.offset_right = -2.0; clip.offset_bottom = -2.0
			clip.clip_contents = true
			slot_p.add_child(clip)
			var tr := TextureRect.new()
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.modulate = Color(0.45, 0.30, 0.34, 0.95)
			tr.flip_h = is_p2
			clip.add_child(tr)
			var bl := Label.new()
			bl.set_anchors_preset(Control.PRESET_FULL_RECT)
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			bl.text = "BAN"
			SfxtUi.style_label(bl, SfxtUi.font_header(), 10, Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, 0.72), 2, Vector2i(1, 1))
			slot_p.add_child(bl)
			row.add_child(slot_p)
			thumbs.append([tr, bl])
		_t_ban_thumbs[side] = thumbs
	_refresh_tournament_banner()


func _side_display_name(side: int) -> String:
	if GameState.is_online():
		var nm: Node = GameState.get_net()
		if nm != null:
			return String(nm.call("get_p1_username" if side == 0 else "get_p2_username"))
	return "PLAYER 1" if side == 0 else "PLAYER 2"


func _handle_tournament_turn_input(i: int, event: InputEvent, allow_ui_keys: bool) -> void:
	var p_num := 1 if GameState.is_online() else ((2 - i) if GameState.tournament_swap_controls else (i + 1))
	var prefix := "p%d_" % p_num
	var extra_confirm := false
	if event is InputEventKey:
		var kc := (event as InputEventKey).keycode
		if p_num == 1 and kc == KEY_SPACE:
			extra_confirm = true
		elif p_num == 2 and (kc == KEY_ENTER or kc == KEY_KP_ENTER):
			extra_confirm = true
	if _pressed(event, prefix + "left", allow_ui_keys, &"ui_left") or GameState.joy_event_matches_action(p_num, event, &"left"):
		_move_step(i, -1)
	elif _pressed(event, prefix + "right", allow_ui_keys, &"ui_right") or GameState.joy_event_matches_action(p_num, event, &"right"):
		_move_step(i, 1)
	elif _pressed(event, prefix + "jump", allow_ui_keys, &"ui_up") or GameState.joy_event_matches_action(p_num, event, &"jump"):
		_move_step(i, -_grid_cols)
	elif _pressed(event, prefix + "crouch", allow_ui_keys, &"ui_down") or GameState.joy_event_matches_action(p_num, event, &"crouch"):
		_move_step(i, _grid_cols)
	elif extra_confirm \
			or event.is_action_pressed(prefix + "light") or event.is_action_pressed(prefix + "heavy") \
			or GameState.joy_event_matches_action(p_num, event, &"light") \
			or GameState.joy_event_matches_action(p_num, event, &"heavy") \
			or (allow_ui_keys and event.is_action_pressed(&"ui_accept")):
		if _draft_phase == DraftPhase.BAN:
			_apply_tournament_ban(i, true)
		else:
			_lock(i)


func _tick_tournament_timer(delta: float) -> void:
	if _draft_transition_pause > 0.0:
		_draft_transition_pause = maxf(0.0, _draft_transition_pause - delta)
		if _t_ban_banner != null:
			_t_ban_banner.set_draft_timer(TOURNAMENT_TURN_SEC, TOURNAMENT_TURN_SEC, _draft_phase == DraftPhase.BAN)
		return
	_t_draft_timer -= delta
	var disp_sec := maxf(_t_draft_timer, 0.0)
	if _t_ban_banner != null:
		_t_ban_banner.set_draft_timer(disp_sec, TOURNAMENT_TURN_SEC, _draft_phase == DraftPhase.BAN)
	var ceil_sec := int(ceil(disp_sec))
	if ceil_sec >= 1 and ceil_sec <= 5 and ceil_sec != _t_last_warn_sec:
		_t_last_warn_sec = ceil_sec
		AudioManager.play_sfx(&"ui_move", -2.0, 1.38)
	var is_ban := (_draft_phase == DraftPhase.BAN)
	if GameState.is_online():
		if _draft_turn == _online_local_slot():
			if _t_draft_timer <= 0.0:
				if is_ban:
					_apply_tournament_ban_skip(_draft_turn, true)
				else:
					_apply_tournament_pick_timeout(_draft_turn, true)
		elif _t_draft_timer <= -TOURNAMENT_NET_GRACE_SEC:
			# Failsafe if remote peer stalls past grace window so the online draft never soft-locks.
			if is_ban:
				_apply_tournament_ban_skip(_draft_turn, false)
			else:
				_apply_tournament_pick_timeout(_draft_turn, false, true)
	elif _t_draft_timer <= 0.0:
		if is_ban:
			_apply_tournament_ban_skip(_draft_turn, false)
		else:
			_apply_tournament_pick_timeout(_draft_turn, false)


func _apply_tournament_pick_timeout(i: int, send_net: bool, deterministic_fallback: bool = false) -> void:
	if not (_draft_phase in [DraftPhase.PICK_P1, DraftPhase.PICK_P2]) or i != _draft_turn:
		return
	var pick_idx := -1
	if deterministic_fallback:
		for idx in _cards.size():
			var c := _cards[idx]
			if _is_card_navigable(idx) and c != null and not c.is_random and c.warrior != null and c.is_unlocked and not c.is_banned:
				pick_idx = idx
				break
	if pick_idx < 0:
		pick_idx = _pick_random_card_index(i)
	_cursor[i] = pick_idx
	_apply_lock(i, send_net)


func _advance_tournament_ban_turn(last_side: int) -> void:
	var per_p := clampi(GameState.tournament_bans_per_player, 1, 4)
	var total_done := (_t_bans[0] as Array).size() + (_t_bans[1] as Array).size()
	_t_draft_timer = TOURNAMENT_TURN_SEC
	_t_last_warn_sec = -1
	_draft_transition_pause = TOURNAMENT_STEP_PAUSE_SEC
	if total_done >= per_p * 2:
		_draft_phase = DraftPhase.PICK_P1
		_draft_turn = 0
		_advance_cursor_past_banned(0)
		_advance_cursor_past_banned(1)
		AudioManager.play_sfx(&"special_ready", -2.0)
	else:
		_draft_turn = 1 - last_side
		_advance_cursor_past_banned(_draft_turn)


func _apply_tournament_ban(i: int, send_net: bool) -> void:
	if _draft_phase != DraftPhase.BAN or i != _draft_turn:
		return
	var card := _cards[_cursor[i]]
	if card == null or not card.is_unlocked or card.is_banned:
		if send_net:
			get_viewport().set_input_as_handled()
		AudioManager.play_sfx(&"ui_back")
		if card != null:
			card.trigger_deny_shake()
		return
	var turn_no := (_t_bans[0] as Array).size() + (_t_bans[1] as Array).size()
	if send_net:
		get_viewport().set_input_as_handled()
		if GameState.is_online() and i == _online_local_slot():
			GameState.get_net().call("send_char_select_event", {"a": "t_ban", "s": i, "idx": _cursor[i], "wid": _card_wid(_cursor[i]), "turn": turn_no})

	card.set_banned(true)
	(_t_bans[i] as Array).append(card.warrior)
	GameState.tournament_banned_ids.append(card.warrior.id)
	AudioManager.play_sfx(&"hit_heavy", -1.0, 0.85)
	AudioManager.play_pick_voice(card.warrior.id)
	_backdrop.trigger_lock_flash(i)
	_advance_tournament_ban_turn(i)
	_refresh(false)


func _apply_tournament_ban_skip(i: int, send_net: bool) -> void:
	if _draft_phase != DraftPhase.BAN or i != _draft_turn:
		return
	var turn_no := (_t_bans[0] as Array).size() + (_t_bans[1] as Array).size()
	if send_net and GameState.is_online() and i == _online_local_slot():
		GameState.get_net().call("send_char_select_event", {"a": "t_ban_skip", "s": i, "turn": turn_no})
	# Forfeit this ban turn (no champion is banned, matching Mobile Legends draft pick timeout).
	(_t_bans[i] as Array).append(null)
	AudioManager.play_sfx(&"ui_back", 0.0, 0.85)
	_advance_tournament_ban_turn(i)
	_refresh(false)


func _advance_cursor_past_banned(side: int) -> void:
	var total := _cards.size()
	for step in total:
		var idx := (int(_cursor[side]) + step) % total
		if _is_card_navigable(idx) and not _cards[idx].is_banned:
			_cursor[side] = idx
			return


func _refresh_tournament_banner() -> void:
	if _t_ban_banner == null:
		return
	_t_ban_banner.visible = not _picking_stage
	var per_p := clampi(GameState.tournament_bans_per_player, 1, 4)
	var is_p1_turn := (_draft_turn == 0)
	var turn_name := _side_display_name(_draft_turn)
	var phase_txt := ""
	var turn_txt := ""
	var bans_done := (_t_bans[0] as Array).size() + (_t_bans[1] as Array).size()
	var picks_done := (1 if _locked[0] else 0) + (1 if _locked[1] else 0)

	match _draft_phase:
		DraftPhase.BAN:
			var ban_no := (_t_bans[_draft_turn] as Array).size() + 1
			phase_txt = "BAN PHASE   •   RACE TO %d" % GameState.tournament_rounds_to_win
			var core := "%s  —  BAN %d OF %d" % [turn_name, mini(ban_no, per_p), per_p]
			turn_txt = ("‹  " + core) if is_p1_turn else (core + "  ›")
		DraftPhase.PICK_P1:
			phase_txt = "PICK PHASE   •   RACE TO %d" % GameState.tournament_rounds_to_win
			turn_txt = "‹  %s  —  SELECT CHAMPION" % _side_display_name(0)
		DraftPhase.PICK_P2:
			phase_txt = "PICK PHASE   •   RACE TO %d" % GameState.tournament_rounds_to_win
			turn_txt = "%s  —  COUNTER-PICK  ›" % _side_display_name(1)
		_:
			phase_txt = "DRAFT COMPLETE   •   RACE TO %d" % GameState.tournament_rounds_to_win
			turn_txt = "SELECT BATTLEFIELD"

	var show_timer := _draft_phase in [DraftPhase.BAN, DraftPhase.PICK_P1, DraftPhase.PICK_P2]
	_t_ban_banner.update_state(phase_txt, turn_txt, _draft_turn, _draft_phase == DraftPhase.BAN, show_timer, per_p * 2, bans_done, picks_done)
	_t_ban_banner.set_draft_timer(maxf(_t_draft_timer, 0.0), TOURNAMENT_TURN_SEC, _draft_phase == DraftPhase.BAN)

	for side in 2:
		var list: Array = _t_bans[side]
		var thumbs: Array = _t_ban_thumbs[side]
		for k in thumbs.size():
			var tr: TextureRect = thumbs[k][0]
			var bl: Label = thumbs[k][1]
			if k < list.size():
				var banned_w: WarriorData = list[k] as WarriorData
				if banned_w != null:
					tr.texture = banned_w.cutin_texture
					bl.text = "X"
					bl.add_theme_font_size_override("font_size", 22)
					bl.add_theme_color_override("font_color", Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, 0.90))
				else:
					tr.texture = null
					bl.text = "NO BAN"
					bl.add_theme_font_size_override("font_size", 10)
					bl.add_theme_color_override("font_color", Color(0.68, 0.70, 0.76, 0.85))
			else:
				tr.texture = null
				bl.text = "BAN"
				bl.add_theme_font_size_override("font_size", 10)
				bl.add_theme_color_override("font_color", Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, 0.72))


class TournamentDraftHeader extends Control:
	## Sculpted AAA Esports Tournament Ban / Pick Header + Mobile Legends-style Octagonal 20s Chrono Medallion!
	var phase_lbl: Label
	var turn_lbl: Label
	var timer_lbl: Label
	var timer_sub_lbl: Label
	var _t := 0.0
	var _turn := 0
	var _is_ban := true
	var _show_timer := true
	var _total_bans := 4
	var _bans_done := 0
	var _picks_done := 0
	var _timer_ratio := 1.0
	var _timer_sec := 20.0
	var _last_disp_sec := -1
	var _last_sig := ""
	var _tw: Tween
	var _timer_tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		phase_lbl = Label.new()
		phase_lbl.offset_left = 0.0; phase_lbl.offset_right = 700.0
		phase_lbl.offset_top = 2.0; phase_lbl.offset_bottom = 22.0
		phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		SfxtUi.style_label(phase_lbl, SfxtUi.font_header(), 12, SfxtUi.BONE_DIM, 3, Vector2i(1, 2))
		add_child(phase_lbl)

		turn_lbl = Label.new()
		turn_lbl.offset_left = 0.0; turn_lbl.offset_right = 700.0
		turn_lbl.offset_top = 20.0; turn_lbl.offset_bottom = 60.0
		turn_lbl.pivot_offset = Vector2(350.0, 20.0)
		turn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		turn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(turn_lbl, SfxtUi.font_display(), 32, Color.WHITE, 6, Vector2i(3, 4))
		add_child(turn_lbl)

		timer_lbl = Label.new()
		timer_lbl.offset_left = 300.0; timer_lbl.offset_right = 400.0
		timer_lbl.offset_top = 86.0; timer_lbl.offset_bottom = 136.0
		timer_lbl.pivot_offset = Vector2(50.0, 25.0)
		timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		timer_lbl.text = "20"
		SfxtUi.style_label(timer_lbl, SfxtUi.font_display(), 36, Color.WHITE, 5, Vector2i(2, 3))
		add_child(timer_lbl)

		timer_sub_lbl = Label.new()
		timer_sub_lbl.offset_left = 180.0; timer_sub_lbl.offset_right = 520.0
		timer_sub_lbl.offset_top = 144.0; timer_sub_lbl.offset_bottom = 162.0
		timer_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer_sub_lbl.text = "TIME OUT = NO BAN"
		SfxtUi.style_label(timer_sub_lbl, SfxtUi.font_header(), 10, Color(0.88, 0.84, 0.76, 0.84), 2, Vector2i(1, 1))
		add_child(timer_sub_lbl)

	func set_draft_timer(secs_left: float, total_sec: float, is_ban_phase: bool) -> void:
		_timer_sec = clampf(secs_left, 0.0, total_sec)
		_timer_ratio = clampf(_timer_sec / maxf(total_sec, 0.001), 0.0, 1.0)
		_is_ban = is_ban_phase
		timer_lbl.visible = _show_timer
		timer_sub_lbl.visible = _show_timer
		if not _show_timer:
			return
		timer_sub_lbl.text = "TIME OUT = NO BAN" if _is_ban else "TIME OUT = RANDOM PICK"
		var disp := int(ceil(_timer_sec))
		var urgent := disp <= 5
		if disp != _last_disp_sec:
			_last_disp_sec = disp
			timer_lbl.text = "%02d" % disp
			if urgent:
				timer_lbl.material = null
				timer_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			elif _turn == 0:
				timer_lbl.add_theme_color_override("font_color", Color.WHITE)
				HudElements.apply_metallic_sheen(timer_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.65, 0.0, 36.0, 2.0)
			else:
				timer_lbl.add_theme_color_override("font_color", Color.WHITE)
				HudElements.apply_metallic_sheen(timer_lbl, Color(1.0, 0.96, 0.94), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.8, 0.65, 0.04, 36.0, 2.0)
			timer_sub_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if urgent else Color(0.88, 0.84, 0.76, 0.84))
			if urgent and disp > 0:
				if _timer_tw != null:
					_timer_tw.kill()
				timer_lbl.scale = Vector2(1.28, 1.28)
				_timer_tw = create_tween()
				_timer_tw.tween_property(timer_lbl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				timer_lbl.scale = Vector2.ONE
		queue_redraw()

	func update_state(p_txt: String, t_txt: String, turn: int, is_ban: bool, show_timer: bool, total_bans: int, bans_done: int, picks_done: int) -> void:
		_turn = turn
		_is_ban = is_ban
		_show_timer = show_timer
		_total_bans = maxi(total_bans, 2)
		_bans_done = bans_done
		_picks_done = picks_done
		timer_lbl.visible = _show_timer
		timer_sub_lbl.visible = _show_timer
		phase_lbl.text = p_txt
		SfxtUi.fit_text(turn_lbl, t_txt, 670.0, 34, 22)

		var is_p1 := (turn == 0)
		var kicker_col := (SfxtUi.CRIMSON_HI if is_ban else SfxtUi.GOLD_HI) if is_p1 else (SfxtUi.CRIMSON_HI if is_ban else Color(1.0, 0.62, 0.56))
		phase_lbl.add_theme_color_override("font_color", kicker_col)
		if is_p1:
			HudElements.apply_metallic_sheen(turn_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.62, 0.0, 34.0, 2.0)
		else:
			HudElements.apply_metallic_sheen(turn_lbl, Color(1.0, 0.96, 0.94), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 1.8, 0.62, 0.04, 34.0, 2.0)

		var sig := "%s|%s|%d" % [p_txt, t_txt, turn]
		if sig != _last_sig:
			_last_sig = sig
			_last_disp_sec = -1
			if _tw != null:
				_tw.kill()
			var shift := -18.0 if is_p1 else 18.0
			turn_lbl.position.x = shift
			turn_lbl.scale = Vector2(1.08, 0.94)
			_tw = create_tween().set_parallel(true)
			_tw.tween_property(turn_lbl, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_tw.tween_property(turn_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw_gem(center: Vector2, r: float, fill: Color, border: Color, bw: float = 1.4) -> void:
		var pts := PackedVector2Array([
			center + Vector2(0.0, -r),
			center + Vector2(r * 0.90, 0.0),
			center + Vector2(0.0, r),
			center + Vector2(-r * 0.90, 0.0),
		])
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, border, bw, true)

	func _oct_verts(center: Vector2, radius: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 8:
			var ang := -PI * 0.375 + float(k) * (TAU / 8.0)
			pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
		return pts

	func _oct_progress_path(center: Vector2, radius: float, ratio: float) -> PackedVector2Array:
		var v := _oct_verts(center, radius)
		var top_mid := (v[7] + v[0]) * 0.5
		var loop := PackedVector2Array([top_mid, v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], top_mid])
		var total_len := 0.0
		for i in range(loop.size() - 1):
			total_len += loop[i].distance_to(loop[i + 1])
		var target := clampf(ratio, 0.0, 1.0) * total_len
		var out := PackedVector2Array([loop[0]])
		var acc_len := 0.0
		for i in range(loop.size() - 1):
			var seg_len := loop[i].distance_to(loop[i + 1])
			if acc_len + seg_len >= target:
				var frac := (target - acc_len) / maxf(seg_len, 0.0001)
				out.append(loop[i].lerp(loop[i + 1], frac))
				break
			out.append(loop[i + 1])
			acc_len += seg_len
		return out

	func _draw() -> void:
		var cx := size.x * 0.5
		var ry := 70.0
		var acc := SfxtUi.GOLD_HI if _turn == 0 else SfxtUi.CRIMSON_HI
		var half_w := 250.0

		# Tapered forged hairline rail (fades seamlessly to 0 at edges — ZERO rectangular box!)
		draw_polygon(
			PackedVector2Array([
				Vector2(cx - half_w, ry - 0.8), Vector2(cx, ry - 1.2), Vector2(cx + half_w, ry - 0.8),
				Vector2(cx + half_w, ry + 0.8), Vector2(cx, ry + 1.2), Vector2(cx - half_w, ry + 0.8),
			]),
			PackedColorArray([
				Color(acc.r, acc.g, acc.b, 0.0), Color(acc.r, acc.g, acc.b, 0.72), Color(acc.r, acc.g, acc.b, 0.0),
				Color(acc.r, acc.g, acc.b, 0.0), Color(acc.r, acc.g, acc.b, 0.72), Color(acc.r, acc.g, acc.b, 0.0),
			])
		)

		# Directional shimmer sweep toward the active player's flank (Left for P1, Right for P2)
		var sw := fmod(_t * 0.9, 1.0)
		var dir_x := -1.0 if _turn == 0 else 1.0
		var sx := cx + dir_x * (sw * (half_w - 28.0))
		var sa := sin(sw * PI) * 0.85
		draw_line(Vector2(sx - 24.0, ry), Vector2(sx + 24.0, ry), Color(1.0, 0.98, 0.92, sa), 2.2, true)

		# Live Draft Timeline Diamond Pips centered along the rail: [Ban Pips]  •  [Pick Pips]
		var total_steps := _total_bans + 2
		var active_step := _bans_done if _is_ban else (_total_bans + _picks_done)
		var step_gap := 18.0 if total_steps <= 8 else 15.0
		var group_gap := 14.0
		var total_w := float(total_steps - 1) * step_gap + group_gap
		var x0 := cx - total_w * 0.5
		for k in total_steps:
			var px := x0 + float(k) * step_gap + (group_gap if k >= _total_bans else 0.0)
			var is_ban_pip := (k < _total_bans)
			var is_done := (k < active_step)
			var is_cur := (k == active_step)
			if is_cur:
				var pulse := 1.0 + 0.18 * sin(_t * 6.5)
				draw_circle(Vector2(px, ry), 9.0 * pulse, Color(acc.r, acc.g, acc.b, 0.28))
				_draw_gem(Vector2(px, ry), 5.6 * pulse, Color.WHITE.lerp(acc, 0.35), Color(0.04, 0.04, 0.06, 0.95), 1.6)
			elif is_done:
				var fill_c := SfxtUi.CRIMSON_HI if is_ban_pip else SfxtUi.GOLD_HI
				_draw_gem(Vector2(px, ry), 4.4, fill_c, Color(0.04, 0.04, 0.06, 0.95), 1.4)
			else:
				var rim_c := Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.52) if is_ban_pip else Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.55)
				_draw_gem(Vector2(px, ry), 3.8, Color(0.05, 0.055, 0.072, 0.86), rim_c, 1.3)

		# Sculpted Esports Octagonal Chrono Medallion + Radial Arc + Flanking Shrinking Tension Wings!
		if _show_timer:
			var tc := Vector2(cx, 111.0)
			var urgent := _timer_sec <= 5.0
			var col := SfxtUi.CRIMSON_HI if urgent else acc
			var pulse := (0.5 + 0.5 * sin(_t * 11.0)) if urgent else (0.5 + 0.5 * sin(_t * 3.5))

			# Layered outer octagonal danger/active halo (true octagonal silhouette — zero circle!)
			var halo_r := 39.0 + pulse * (5.5 if urgent else 2.0)
			draw_colored_polygon(_oct_verts(tc, halo_r), Color(col.r, col.g, col.b, (0.20 + 0.14 * pulse) if urgent else 0.11))

			# Flanking Mobile Legends-style symmetric shrinking tension wings (left & right of medallion)
			var wing_in := 37.0
			var wing_len := 124.0
			var cur_wing := wing_len * _timer_ratio
			for side_dir: float in [-1.0, 1.0]:
				var x_in := cx + side_dir * wing_in
				var x_out := cx + side_dir * (wing_in + wing_len)
				# Recessed dark wing track
				draw_polygon(
					PackedVector2Array([
						Vector2(x_in, tc.y - 4.0), Vector2(x_out, tc.y - 1.2),
						Vector2(x_out, tc.y + 1.2), Vector2(x_in, tc.y + 4.0),
					]),
					PackedColorArray([
						Color(0.05, 0.055, 0.075, 0.88), Color(0.05, 0.055, 0.075, 0.30),
						Color(0.05, 0.055, 0.075, 0.30), Color(0.05, 0.055, 0.075, 0.88),
					])
				)
				if cur_wing > 2.0:
					var x_tip := cx + side_dir * (wing_in + cur_wing)
					var glow_a := (0.38 + 0.28 * pulse) if urgent else 0.24
					draw_line(Vector2(x_in, tc.y), Vector2(x_tip, tc.y), Color(col.r, col.g, col.b, glow_a), 8.5, true)
					draw_polygon(
						PackedVector2Array([
							Vector2(x_in, tc.y - 3.0), Vector2(x_tip, tc.y - 1.1),
							Vector2(x_tip, tc.y + 1.1), Vector2(x_in, tc.y + 3.0),
						]),
						PackedColorArray([
							col, Color.WHITE.lerp(col, 0.35),
							Color.WHITE.lerp(col, 0.35), col,
						])
					)
					_draw_gem(Vector2(x_tip, tc.y), 3.4, Color.WHITE, col, 1.0)

			# Octagonal obsidian-ink medallion body + brushed outer chamfer rim
			var oct := _oct_verts(tc, 33.0)
			draw_colored_polygon(oct, Color(0.045, 0.048, 0.065, 0.96))
			var oct_rim := oct.duplicate()
			oct_rim.append(oct[0])
			draw_polyline(oct_rim, Color(col.r, col.g, col.b, 0.50), 1.6, true)

			# True octagonal recessed track + clockwise draining octagonal progress ring + diamond spark tip!
			var track_oct := _oct_verts(tc, 27.5)
			track_oct.append(track_oct[0])
			draw_polyline(track_oct, Color(0.14, 0.15, 0.20, 0.78), 3.6, true)
			if _timer_ratio > 0.005:
				var prog_pts := _oct_progress_path(tc, 27.5, _timer_ratio)
				if prog_pts.size() >= 2:
					draw_polyline(prog_pts, Color(col.r, col.g, col.b, 0.34), 8.0, true)
					draw_polyline(prog_pts, col, 3.6, true)
					var tip_pt := prog_pts[prog_pts.size() - 1]
					_draw_gem(tip_pt, 4.2, Color.WHITE, col, 1.2)


class OpenFighterFlank extends Control:
	var is_right := false
	var _accent := SfxtUi.GOLD
	var _ratings := [3, 3, 3]
	var _anim_t := 0.0
	var _tag_lbl: Label
	var _name_lbl: Label
	var _sub_lbl: Label

	func _init(right_side: bool) -> void:
		is_right = right_side
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var align := HORIZONTAL_ALIGNMENT_RIGHT if is_right else HORIZONTAL_ALIGNMENT_LEFT
		_tag_lbl = Label.new()
		_tag_lbl.offset_left = 0.0; _tag_lbl.offset_right = 288.0
		_tag_lbl.offset_top = 0.0; _tag_lbl.offset_bottom = 22.0
		_tag_lbl.horizontal_alignment = align
		SfxtUi.style_label(_tag_lbl, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
		add_child(_tag_lbl)

		_name_lbl = Label.new()
		_name_lbl.offset_left = 0.0; _name_lbl.offset_right = 288.0
		_name_lbl.offset_top = 22.0; _name_lbl.offset_bottom = 82.0
		_name_lbl.horizontal_alignment = align
		SfxtUi.style_label(_name_lbl, SfxtUi.font_display(), 48, SfxtUi.BONE, 4, Vector2i(3, 4))
		add_child(_name_lbl)

		_sub_lbl = Label.new()
		_sub_lbl.offset_left = 0.0; _sub_lbl.offset_right = 288.0
		_sub_lbl.offset_top = 90.0; _sub_lbl.offset_bottom = 116.0
		_sub_lbl.horizontal_alignment = align
		_sub_lbl.clip_text = true
		SfxtUi.style_label(_sub_lbl, SfxtUi.font_meta(), 13, Color(0.86, 0.84, 0.80), 3, Vector2i(1, 1))
		add_child(_sub_lbl)

	func set_data(tag: String, nm: String, sub: String, ratings: Array, acc: Color) -> void:
		_accent = acc
		_ratings = ratings
		_anim_t = 0.0
		_tag_lbl.text = tag
		_tag_lbl.add_theme_color_override("font_color", acc.lerp(Color.WHITE, 0.35))
		SfxtUi.fit_text(_name_lbl, nm, 286.0, 48, 22)
		SfxtUi.fit_text(_sub_lbl, sub, 286.0, 13, 10)
		queue_redraw()

	func _process(delta: float) -> void:
		if _anim_t < 1.0:
			_anim_t = minf(1.0, _anim_t + delta * 4.5)
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var p := ease(_anim_t, 0.25)
		# Animated chiseled editorial rule beneath fighter name
		if not is_right:
			draw_line(Vector2(0.0, 84.0), Vector2(w * 0.90 * p, 84.0), Color(_accent.r, _accent.g, _accent.b, 0.42), 1.4)
			draw_rect(Rect2(0.0, 82.0, 88.0 * p, 3.0), _accent)
		else:
			draw_line(Vector2(w - w * 0.90 * p, 84.0), Vector2(w, 84.0), Color(_accent.r, _accent.g, _accent.b, 0.42), 1.4)
			draw_rect(Rect2(w - 88.0 * p, 82.0, 88.0 * p, 3.0), _accent)

		# Angled beveled Tekken 8 / SFxT 5-segment forged stat bars (PWR / RCH / SPD)
		var labels := ["PWR", "RCH", "SPD"]
		var font := SfxtUi.font_header()
		for s_i in 3:
			var ry := 128.0 + float(s_i) * 25.0
			var rating := int(_ratings[s_i]) if s_i < _ratings.size() else 0
			var bar_w := 178.0
			if not is_right:
				draw_string(font, Vector2(0.0, ry + 10.0), labels[s_i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SfxtUi.BONE_DIM)
				SfxtUi.draw_segmented_stat_bar(self, Rect2(44.0, ry, bar_w, 10.0), rating, 5, _accent, false, 5.0)
			else:
				draw_string(font, Vector2(w - 34.0, ry + 10.0), labels[s_i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SfxtUi.BONE_DIM)
				SfxtUi.draw_segmented_stat_bar(self, Rect2(w - 44.0 - bar_w, ry, bar_w, 10.0), rating, 5, _accent, true, 5.0)


class SelectBackdrop extends Control:
	var p1_accent := SfxtUi.GOLD
	var p2_accent := SfxtUi.CRIMSON
	var _p1_cur := SfxtUi.GOLD
	var _p2_cur := SfxtUi.CRIMSON
	var p1_locked_pulse := 0.0
	var p2_locked_pulse := 0.0
	var _time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func trigger_lock_flash(player_idx: int) -> void:
		if player_idx == 0: p1_locked_pulse = 1.0
		else: p2_locked_pulse = 1.0

	func _process(delta: float) -> void:
		_time += delta
		_p1_cur = _p1_cur.lerp(p1_accent, clampf(delta * 7.0, 0.0, 1.0))
		_p2_cur = _p2_cur.lerp(p2_accent, clampf(delta * 7.0, 0.0, 1.0))
		p1_locked_pulse = maxf(0.0, p1_locked_pulse - delta * 2.5)
		p2_locked_pulse = maxf(0.0, p2_locked_pulse - delta * 2.5)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.032, 0.034, 0.050, 0.74))

		# Subtle chiaroscuro studio rim lighting on left & right flanks
		var p1_a := 0.16 + p1_locked_pulse * 0.24
		var p2_a := 0.16 + p2_locked_pulse * 0.24
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(540.0, 0.0), Vector2(360.0, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, p1_a), Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, 0.0),
				Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, 0.0), Color(_p1_cur.r, _p1_cur.g, _p1_cur.b, p1_a * 0.5),
			])
		)
		draw_polygon(
			PackedVector2Array([Vector2(w - 540.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(w - 360.0, h)]),
			PackedColorArray([
				Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, 0.0), Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, p2_a),
				Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, p2_a * 0.5), Color(_p2_cur.r, _p2_cur.g, _p2_cur.b, 0.0),
			])
		)

		# Single razor-sharp diagonal silver-gold hairline behind center VS
		draw_line(Vector2(w * 0.5 + 34.0, 96.0), Vector2(w * 0.5 - 34.0, 366.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.36), 1.6, true)

		# Subtle grounded contact shadow directly beneath each fighter's feet (no ring!)
		for fx in [468.0, 812.0]:
			draw_set_transform(Vector2(fx, 452.0), 0.0, Vector2(1.0, 0.16))
			draw_circle(Vector2.ZERO, 84.0, Color(0.0, 0.0, 0.0, 0.42))
			draw_circle(Vector2.ZERO, 48.0, Color(0.0, 0.0, 0.0, 0.48))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class StageTimerMedallion extends Control:
	## True-Octagonal 20s Map Selector Chrono Medallion + Flanking Shrinking Tension Wings!
	var timer_lbl: Label
	var sub_lbl: Label
	var _t := 0.0
	var _timer_sec := 20.0
	var _timer_ratio := 1.0
	var _last_disp_sec := -1
	var _tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		timer_lbl = Label.new()
		timer_lbl.offset_left = 150.0; timer_lbl.offset_right = 250.0
		timer_lbl.offset_top = 19.0; timer_lbl.offset_bottom = 69.0
		timer_lbl.pivot_offset = Vector2(50.0, 25.0)
		timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		timer_lbl.text = "20"
		SfxtUi.style_label(timer_lbl, SfxtUi.font_display(), 36, Color.WHITE, 5, Vector2i(2, 3))
		add_child(timer_lbl)

		sub_lbl = Label.new()
		sub_lbl.offset_left = 40.0; sub_lbl.offset_right = 360.0
		sub_lbl.offset_top = 82.0; sub_lbl.offset_bottom = 100.0
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.text = "MAP"
		SfxtUi.style_label(sub_lbl, SfxtUi.font_header(), 11, Color(0.92, 0.88, 0.78, 0.90), 3, Vector2i(1, 1))
		add_child(sub_lbl)

	func reset_and_set(total_sec: float) -> void:
		_last_disp_sec = -1
		set_timer(total_sec, total_sec)

	func set_timer(secs_left: float, total_sec: float) -> void:
		_timer_sec = clampf(secs_left, 0.0, total_sec)
		_timer_ratio = clampf(_timer_sec / maxf(total_sec, 0.001), 0.0, 1.0)
		var disp := int(ceil(_timer_sec))
		var urgent := disp <= 5
		if disp != _last_disp_sec:
			_last_disp_sec = disp
			timer_lbl.text = "%02d" % disp
			if urgent:
				timer_lbl.material = null
				timer_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
			else:
				timer_lbl.add_theme_color_override("font_color", Color.WHITE)
				HudElements.apply_metallic_sheen(timer_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.65, 0.0, 36.0, 2.0)
			sub_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if urgent else Color(0.92, 0.88, 0.78, 0.90))
			if urgent and disp > 0:
				if _tw != null:
					_tw.kill()
				timer_lbl.scale = Vector2(1.28, 1.28)
				_tw = create_tween()
				_tw.tween_property(timer_lbl, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				timer_lbl.scale = Vector2.ONE
		queue_redraw()

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _oct_verts(center: Vector2, radius: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 8:
			var ang := -PI * 0.375 + float(k) * (TAU / 8.0)
			pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
		return pts

	func _oct_progress_path(center: Vector2, radius: float, ratio: float) -> PackedVector2Array:
		var v := _oct_verts(center, radius)
		var top_mid := (v[7] + v[0]) * 0.5
		var loop := PackedVector2Array([top_mid, v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], top_mid])
		var total_len := 0.0
		for i in range(loop.size() - 1):
			total_len += loop[i].distance_to(loop[i + 1])
		var target := clampf(ratio, 0.0, 1.0) * total_len
		var out := PackedVector2Array([loop[0]])
		var acc_len := 0.0
		for i in range(loop.size() - 1):
			var seg_len := loop[i].distance_to(loop[i + 1])
			if acc_len + seg_len >= target:
				var frac := (target - acc_len) / maxf(seg_len, 0.0001)
				out.append(loop[i].lerp(loop[i + 1], frac))
				break
			out.append(loop[i + 1])
			acc_len += seg_len
		return out

	func _draw_gem(center: Vector2, r: float, fill: Color, border: Color, bw: float = 1.2) -> void:
		var pts := PackedVector2Array([
			center + Vector2(0.0, -r), center + Vector2(r * 0.90, 0.0),
			center + Vector2(0.0, r), center + Vector2(-r * 0.90, 0.0),
		])
		draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, border, bw, true)

	func _draw() -> void:
		var cx := size.x * 0.5
		var tc := Vector2(cx, 44.0)
		var urgent := _timer_sec <= 5.0
		var col := SfxtUi.CRIMSON_HI if urgent else SfxtUi.GOLD_HI
		var pulse := (0.5 + 0.5 * sin(_t * 11.0)) if urgent else (0.5 + 0.5 * sin(_t * 3.5))

		# Outer octagonal halo
		var halo_r := 40.0 + pulse * (5.5 if urgent else 2.0)
		draw_colored_polygon(_oct_verts(tc, halo_r), Color(col.r, col.g, col.b, (0.22 + 0.14 * pulse) if urgent else 0.12))

		# Flanking shrinking tension wings
		var wing_in := 37.0
		var wing_len := 118.0
		var cur_wing := wing_len * _timer_ratio
		for side_dir: float in [-1.0, 1.0]:
			var x_in := cx + side_dir * wing_in
			var x_out := cx + side_dir * (wing_in + wing_len)
			draw_polygon(
				PackedVector2Array([
					Vector2(x_in, tc.y - 4.0), Vector2(x_out, tc.y - 1.2),
					Vector2(x_out, tc.y + 1.2), Vector2(x_in, tc.y + 4.0),
				]),
				PackedColorArray([
					Color(0.05, 0.055, 0.075, 0.88), Color(0.05, 0.055, 0.075, 0.30),
					Color(0.05, 0.055, 0.075, 0.30), Color(0.05, 0.055, 0.075, 0.88),
				])
			)
			if cur_wing > 2.0:
				var x_tip := cx + side_dir * (wing_in + cur_wing)
				var glow_a := (0.38 + 0.28 * pulse) if urgent else 0.24
				draw_line(Vector2(x_in, tc.y), Vector2(x_tip, tc.y), Color(col.r, col.g, col.b, glow_a), 8.5, true)
				draw_polygon(
					PackedVector2Array([
						Vector2(x_in, tc.y - 3.0), Vector2(x_tip, tc.y - 1.1),
						Vector2(x_tip, tc.y + 1.1), Vector2(x_in, tc.y + 3.0),
					]),
					PackedColorArray([
						col, Color.WHITE.lerp(col, 0.35),
						Color.WHITE.lerp(col, 0.35), col,
					])
				)
				_draw_gem(Vector2(x_tip, tc.y), 3.4, Color.WHITE, col, 1.0)

		# Octagonal obsidian body + true octagonal perimeter progress ring
		var oct := _oct_verts(tc, 33.0)
		draw_colored_polygon(oct, Color(0.045, 0.048, 0.065, 0.96))
		var oct_rim := oct.duplicate()
		oct_rim.append(oct[0])
		draw_polyline(oct_rim, Color(col.r, col.g, col.b, 0.55), 1.6, true)

		var track_oct := _oct_verts(tc, 27.5)
		track_oct.append(track_oct[0])
		draw_polyline(track_oct, Color(0.14, 0.15, 0.20, 0.78), 3.6, true)
		if _timer_ratio > 0.005:
			var prog_pts := _oct_progress_path(tc, 27.5, _timer_ratio)
			if prog_pts.size() >= 2:
				draw_polyline(prog_pts, Color(col.r, col.g, col.b, 0.34), 8.0, true)
				draw_polyline(prog_pts, col, 3.6, true)
				_draw_gem(prog_pts[prog_pts.size() - 1], 4.2, Color.WHITE, col, 1.2)


class StageCinemaScrim extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, 116.0), Vector2(0.0, 116.0)]),
			PackedColorArray([
				Color(0.015, 0.016, 0.026, 0.68), Color(0.015, 0.016, 0.026, 0.68),
				Color(0.015, 0.016, 0.026, 0.0), Color(0.015, 0.016, 0.026, 0.0),
			])
		)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 290.0), Vector2(w, 290.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.015, 0.016, 0.026, 0.0), Color(0.015, 0.016, 0.026, 0.0),
				Color(0.015, 0.016, 0.026, 0.88), Color(0.015, 0.016, 0.026, 0.88),
			])
		)
		# Single clean vertical gold accent bar beside the floating Stage Nameplate
		draw_rect(Rect2(44.0, 376.0, 3.0, 144.0), SfxtUi.GOLD)

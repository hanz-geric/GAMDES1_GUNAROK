class_name Match
extends Node2D
## One best-of-three match. Drives the single deterministic 60 Hz simulation
## tick (Design Plan v3+ Section 13.3) with hitstop impact freeze & vibration,
## cinematic Ultimate focus-zoom cutscenes, Simultaneous Dual Ultimates
## ("ULTIMATE CLASH!"), cancel-on-hit melee vs persistent projectile Ultimates,
## multi-phase champion spectacles, beam clashes, and slow-motion K.O. finish.

const PROJECTILE_SCRIPT := preload("res://scenes/match/projectile.gd")
const TRAINING_LAB_SCRIPT := preload("res://scenes/match/training_lab_overlay.gd")
const TAG_WARRIOR_HP := 155.0

var stage: Stage
var sim_frame := 0
var hitstop_frames := 0
var cutin_frames := 0
var _cutin_owner: Fighter
var _dual_cutin_active := false
var ultimate_showdown_frames := 0
var _showdown_impact_cd := 0
var ko_slowmo_frames := 0
var _slowmo_tick := 0
var final_slowmo_frames := 0
var _final_slowmo_tick := 0
var final_slowmo_cooldown := 0
var _tag_teams: Array = [[], []]
var _tag_hp: Array = [[], []]
var _tag_rec_cap: Array = [[], []]
var _tag_slots: Array = [[], []]
var _tag_active := [0, 0]
var _tag_cd := [0, 0]
var _prev_tag_bits := [0, 0]
var _match_seed := 20260401
var is_rollback_resim := false
var _local_online_input: PlayerInput
var _cached_pause_menu: CanvasLayer = null
var _deferred_round_end_banner: Dictionary = {}
var _stage_id: StringName = &"ancient_arena"
var _training_regen_timer := [0, 0]
var _training_cpu_brain: CpuBrain
var _training_lab: Node2D = null
var _rec_bits1: PackedInt32Array = PackedInt32Array()
var _rec_bits2: PackedInt32Array = PackedInt32Array()
var _playback_bits1: PackedInt32Array = PackedInt32Array()
var _playback_bits2: PackedInt32Array = PackedInt32Array()
var _playback_idx := 0
var projectiles: Array[Projectile] = []

@onready var fighter1: Fighter = $Fighter1
@onready var fighter2: Fighter = $Fighter2
@onready var effects: Node2D = $Effects
@onready var camera_rig: CameraRig = $CameraRig
@onready var round_manager: RoundManager = $RoundManager
@onready var hud: Hud = $HUD


func _ready() -> void:
	_cached_pause_menu = get_tree().root.find_child("PauseMenu", true, false) as CanvasLayer
	GameState.match_started.connect(_on_match_started)


func _exit_tree() -> void:
	if GameState.match_started.is_connected(_on_match_started):
		GameState.match_started.disconnect(_on_match_started)
	var net_mgr: Node = GameState.get_net()
	if net_mgr != null:
		net_mgr.call("stop_match_rollback")


func _on_match_started(stage_id: StringName, p1: WarriorData, opponent: WarriorData) -> void:
	_stage_id = stage_id
	sim_frame = 0
	hitstop_frames = 0
	cutin_frames = 0
	_cutin_owner = null
	_dual_cutin_active = false
	ultimate_showdown_frames = 0
	_showdown_impact_cd = 0
	ko_slowmo_frames = 0
	_slowmo_tick = 0
	final_slowmo_frames = 0
	_final_slowmo_tick = 0
	final_slowmo_cooldown = 0
	_tag_teams = [[], []]
	_tag_hp = [[], []]
	_tag_rec_cap = [[], []]
	_tag_slots = [[], []]
	_tag_active = [0, 0]
	_tag_cd = [0, 0]
	_prev_tag_bits = [0, 0]
	is_rollback_resim = false
	_deferred_round_end_banner = {}
	_training_regen_timer = [0, 0]
	_training_cpu_brain = null
	_rec_bits1 = PackedInt32Array()
	_rec_bits2 = PackedInt32Array()
	_playback_idx = 0
	if GameState.replay_playback and GameState.has_replay():
		_playback_bits1 = (GameState.last_replay.get("bits1", PackedInt32Array()) as PackedInt32Array).duplicate()
		_playback_bits2 = (GameState.last_replay.get("bits2", PackedInt32Array()) as PackedInt32Array).duplicate()
	else:
		_playback_bits1 = PackedInt32Array()
		_playback_bits2 = PackedInt32Array()
	_clear_projectiles()
	_build_stage(stage_id)
	var tier: CpuTier = GameState.current_cpu_tier()
	var swap_local_t := (not GameState.is_online()) and GameState.is_tournament() and GameState.tournament_swap_controls
	fighter1.setup(1, p1, PlayerInput.new(2 if swap_local_t else 1), null, false)
	if GameState.is_cpu_opponent() or GameState.is_versus_cpu():
		var match_seed := hash("%s_%s_%d" % [p1.id, opponent.id, GameState.ladder_step])
		var cpu_t: CpuTier = tier
		fighter2.setup(2, opponent, CpuBrain.new(cpu_t, match_seed), null if GameState.is_versus_cpu() else cpu_t, p1 == opponent)
	elif GameState.is_training():
		var dummy_src := TrainingDummyInput.new()
		dummy_src.match_ref = self
		_training_cpu_brain = CpuBrain.new(tier, 2026)
		dummy_src.cpu_brain = _training_cpu_brain
		fighter2.setup(2, opponent, dummy_src, null, p1 == opponent)
		_training_cpu_brain.fighter = fighter2
	else:
		fighter2.setup(2, opponent, PlayerInput.new(1 if swap_local_t else 2), null, p1 == opponent)
	fighter1.opponent = fighter2
	fighter2.opponent = fighter1
	var centre := stage.arena_width * 0.5
	fighter1.spawn_position = Vector2(centre - Balance.SPAWN_OFFSET, Balance.FLOOR_Y)
	fighter2.spawn_position = Vector2(centre + Balance.SPAWN_OFFSET, Balance.FLOOR_Y)
	for fighter: Fighter in [fighter1, fighter2]:
		fighter.arena_width = stage.arena_width
		fighter.sim_pos = fighter.spawn_position
		fighter.global_position = fighter.spawn_position
		fighter.facing = 1 if fighter.player_index == 1 else -1
		fighter.effects_layer = effects
		fighter.set_home_turf(stage_id)
		fighter.sync_visuals()
	var net_mgr: Node = GameState.get_net()
	if GameState.replay_playback and GameState.has_replay():
		_match_seed = int(GameState.last_replay.get("seed", 20260401))
		_local_online_input = null
	elif net_mgr != null and bool(net_mgr.get("online_active")):
		_match_seed = int(net_mgr.get("match_seed"))
		_local_online_input = PlayerInput.new(1)
	else:
		_match_seed = int(hash("%s_%s_%s_%d" % [String(stage_id), String(p1.id), String(opponent.id), GameState.ladder_step]))
		_local_online_input = null
	fighter1.seed_sim_rng(_match_seed ^ 0x517CC1B7)
	fighter2.seed_sim_rng(_match_seed ^ 0x2F6E2B1)

	if GameState.is_tag_team():
		_init_tag_teams()
	elif GameState.is_survival() and GameState.survival_carry_hp > 0.0:
		fighter1.health = clampf(GameState.survival_carry_hp, 20.0, fighter1.max_health)
	elif GameState.is_training():
		fighter1.meter = Balance.METER_MAX
		fighter2.meter = Balance.METER_MAX
		if _training_lab == null:
			_training_lab = TRAINING_LAB_SCRIPT.new()
			add_child(_training_lab)
		_training_lab.call(&"setup", self)
		_training_lab.call(&"reset_display")

	_wire_signals()
	round_manager.team_hp_ratio_provider = Callable()
	if GameState.is_tag_team():
		hud.sync_tag_team(0, _tag_teams[0], _tag_hp[0], 0, TAG_WARRIOR_HP)
		hud.sync_tag_team(1, _tag_teams[1], _tag_hp[1], 0, TAG_WARRIOR_HP)
		round_manager.team_hp_ratio_provider = Callable(self, "_get_tag_team_hp_ratios")
	elif GameState.is_survival() and GameState.survival_carry_hp > 0.0:
		fighter1.health_changed.emit(fighter1, fighter1.health)
	elif GameState.is_training():
		fighter1.meter_changed.emit(fighter1, fighter1.meter)
		fighter2.meter_changed.emit(fighter2, fighter2.meter)
	camera_rig.follow(fighter1, fighter2, stage.arena_width)
	AudioManager.play_music(stage.music)
	round_manager.start_match(fighter1, fighter2)
	if GameState.is_online():
		GameState.get_net().call("start_match_rollback")


func _get_tag_team_hp_ratios() -> Array:
	var out: Array = [0.0, 0.0]
	for side in 2:
		var f: Fighter = fighter1 if side == 0 else fighter2
		var cur: int = _tag_active[side]
		var hp_list: Array = _tag_hp[side]
		var total := 0.0
		var max_total := maxf(1.0, float(hp_list.size()) * TAG_WARRIOR_HP)
		for idx in hp_list.size():
			total += maxf(f.health, 0.0) if idx == cur else maxf(float(hp_list[idx]), 0.0)
		out[side] = total / max_total
	return out


func _init_tag_teams() -> void:
	for side in 2:
		var src_team: Array = GameState.team_picks[side]
		var team_copy: Array = []
		var hp_list: Array = []
		var cap_list: Array = []
		var slot_list: Array = []
		for k in src_team.size():
			team_copy.append(src_team[k])
			hp_list.append(TAG_WARRIOR_HP)
			cap_list.append(TAG_WARRIOR_HP)
			slot_list.append({})
		_tag_teams[side] = team_copy
		_tag_hp[side] = hp_list
		_tag_rec_cap[side] = cap_list
		_tag_slots[side] = slot_list
		_tag_active[side] = 0
		_tag_cd[side] = 0
		var f: Fighter = fighter1 if side == 0 else fighter2
		f.max_health = TAG_WARRIOR_HP
		f.health = TAG_WARRIOR_HP


func _build_stage(stage_id: StringName) -> void:
	var path: String = GameState.STAGES[stage_id]["scene"]
	var scene: PackedScene = load(path)
	stage = scene.instantiate() as Stage
	stage.name = "Stage"
	add_child(stage)
	move_child(stage, 0)
	stage.configure(GameState.ladder_step if GameState.is_arcade() else 0)


func _wire_signals() -> void:
	hud.bind_fighters(fighter1, fighter2)
	for fighter: Fighter in [fighter1, fighter2]:
		fighter.health_changed.connect(hud._on_health_changed)
		fighter.meter_changed.connect(hud._on_meter_changed)
		fighter.guard_changed.connect(hud._on_guard_changed)
		fighter.punish_landed.connect(hud._on_punish_landed)
		fighter.simo_ammo_changed.connect(hud._on_simo_ammo_changed)
		fighter.wojtek_shells_changed.connect(hud._on_wojtek_shells_changed)
		fighter.cooldowns_changed.connect(hud._on_cooldowns_changed)
		fighter.hit_landed.connect(hud._on_hit_landed)
		fighter.parry_landed.connect(hud._on_parry_landed)
		fighter.seize_teched.connect(hud._on_seize_teched)
		fighter.burst_triggered.connect(hud._on_burst_triggered)
		fighter.sniper_shot_landed.connect(hud.show_sniper_callout)
		fighter.passive_triggered.connect(hud.show_passive_callout)
		fighter.guard_crushed.connect(hud.show_guard_crush_callout)
		fighter.wall_bounced.connect(_on_wall_bounced)
		fighter.rush_canceled.connect(_on_rush_canceled)
		fighter.move_executed.connect(hud.show_move_name)
		fighter.ultimate_triggered.connect(_on_ultimate_triggered)
		fighter.kei_finisher_triggered.connect(_on_kei_finisher_triggered)
		fighter.grapple_impact.connect(_on_grapple_impact)
		fighter.seize_started.connect(_on_seize_started)
		fighter.kharl_chain_shot.connect(_on_kharl_chain_shot)
		fighter.ultimate_interrupted.connect(_on_ultimate_interrupted)
		fighter.attack_active_started.connect(_on_attack_active_started)
		round_manager.round_started.connect(fighter._on_round_started)
	round_manager.round_started.connect(_on_round_started)
	round_manager.round_started.connect(hud._on_round_started)
	round_manager.round_timer.time_changed.connect(hud._on_time_changed)
	round_manager.round_ended.connect(_on_round_ended)
	round_manager.round_ended.connect(GameState.on_round_ended)
	round_manager.match_ended.connect(_on_match_ended_record)
	round_manager.match_ended.connect(GameState.on_match_ended)


func _on_match_ended_record(_winner: int, _perfect: bool, _winner_health: int) -> void:
	if fighter1 != null and fighter2 != null:
		GameState.last_match_stats = {
			"p1_dmg": roundi(fighter1.match_damage_dealt),
			"p2_dmg": roundi(fighter2.match_damage_dealt),
			"p1_combo": fighter1.match_max_combo,
			"p2_combo": fighter2.match_max_combo,
			"p1_parries": fighter1.match_parries,
			"p2_parries": fighter2.match_parries,
			"p1_gc": fighter1.match_guard_crushes,
			"p2_gc": fighter2.match_guard_crushes,
			"p1_ults": fighter1.match_ultimates,
			"p2_ults": fighter2.match_ultimates,
		}
	if not GameState.replay_playback and not GameState.is_training() and not GameState.is_tag_team() and _rec_bits1.size() > 30:
		GameState.save_replay({
			"mode": GameState.mode,
			"stage": _stage_id,
			"seed": _match_seed,
			"p1": fighter1.data.id if fighter1 != null and fighter1.data != null else &"leonidas",
			"p2": fighter2.data.id if fighter2 != null and fighter2.data != null else &"julius_caesar",
			"versus_p2_cpu": GameState.versus_p2_cpu,
			"versus_cpu_tier": GameState.versus_cpu_tier,
			"tournament_rounds_to_win": GameState.tournament_rounds_to_win,
			"bits1": _rec_bits1.duplicate(),
			"bits2": _rec_bits2.duplicate(),
		})


func _on_round_started(_round_no: int) -> void:
	_deferred_round_end_banner = {}
	hitstop_frames = 0
	cutin_frames = 0
	_cutin_owner = null
	_dual_cutin_active = false
	ultimate_showdown_frames = 0
	_showdown_impact_cd = 0
	ko_slowmo_frames = 0
	_slowmo_tick = 0
	final_slowmo_frames = 0
	_final_slowmo_tick = 0
	final_slowmo_cooldown = 0
	fighter1.sprite.speed_scale = 1.0
	fighter2.sprite.speed_scale = 1.0
	camera_rig.clear_focus()
	_clear_projectiles()
	if GameState.is_tag_team():
		for side in 2:
			_tag_cd[side] = 0
			for k in (_tag_hp[side] as Array).size():
				_tag_hp[side][k] = TAG_WARRIOR_HP
				if k < (_tag_rec_cap[side] as Array).size():
					_tag_rec_cap[side][k] = TAG_WARRIOR_HP
				if k < (_tag_slots[side] as Array).size():
					_tag_slots[side][k] = {}
			_tag_active[side] = 0
			var f: Fighter = fighter1 if side == 0 else fighter2
			var lead: WarriorData = _tag_teams[side][0]
			if f.data != lead:
				f.swap_warrior_mid_match(lead, TAG_WARRIOR_HP, TAG_WARRIOR_HP, _stage_id, side == 1 and lead == fighter1.data, true)
			else:
				f.max_health = TAG_WARRIOR_HP
				f.health = TAG_WARRIOR_HP
				f.health_changed.emit(f, f.health)
			hud.on_tag_switched(side, lead, _tag_teams[side], _tag_hp[side], 0, TAG_WARRIOR_HP, false)
	elif GameState.is_survival() and GameState.survival_carry_hp > 0.0:
		fighter1.health = clampf(GameState.survival_carry_hp, 20.0, fighter1.max_health)
		fighter1.health_changed.emit(fighter1, fighter1.health)


func _on_wall_bounced(_defender: Fighter, _attacker: Fighter) -> void:
	camera_rig.add_shake(0.58)
	camera_rig.punch_zoom(0.10)
	hud.show_wall_bounce_callout()


func _on_rush_canceled(fighter: Fighter) -> void:
	camera_rig.punch_zoom(0.06)
	hud.flash_screen(fighter.data.accent_color, 0.16)
	hud.show_rush_cancel_callout()


## If a fighter is struck mid-Ultimate, cancel all melee/rush Ultimate hits AND
## any not-yet-launched delayed waves; already-fired projectiles keep flying!
## During an Ultimate Showdown, NEITHER fighter's Ultimate is cancelled!
func _on_ultimate_interrupted(fighter: Fighter) -> void:
	if ultimate_showdown_frames > 0:
		return
	var canceled := false
	for p: Projectile in projectiles:
		if p.finished or p.owner_fighter != fighter:
			continue
		if p.cancel_on_owner_hit or p.delay_frames > 0:
			p.finished = true
			canceled = true
	if canceled:
		camera_rig.clear_focus()


func _has_threatening_ultimate_projectile(owner_f: Fighter, target_f: Fighter) -> bool:
	for p: Projectile in projectiles:
		if p.finished or not p.is_ultimate or p.owner_fighter != owner_f:
			continue
		if p.kind == Projectile.Kind.VISUAL_ONLY or p.hits_left <= 0:
			continue
		if p.delay_frames > 0 or p.kind == Projectile.Kind.SKY_STRIKE:
			return true
		var to_target_x := target_f.sim_pos.x - p.sim_pos.x
		if absf(to_target_x) <= p.box_size.x * 0.5 + 80.0:
			return true
		if signf(p.sim_vel.x) != 0.0 and signf(to_target_x) == signf(p.sim_vel.x):
			return true
	return false


func _on_ultimate_triggered(fighter: Fighter) -> void:
	if round_manager.phase != RoundManager.Phase.LIVE:
		return
	hitstop_frames = 0
	# Moody dark-ink Super-Art dim + crisp manga focus needles (no blinding neon pillars!)
	CombatVfx.spawn_super_backdrop(effects, fighter.sim_pos + Vector2(0, -100), fighter.data.accent_color, 1.25)
	CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -100), fighter.data.accent_color, 180.0, 0.30, 1.0, 8.0)

	# Simultaneous or Mid-Ultimate Clashing Showdown! Neither Ultimate cancels — BOTH unleash full power!
	# Only triggers when the opponent is actively clashing (in cut-in, STARTUP/ACTIVE of Ultimate,
	# or has an unspent Ultimate projectile still threatening this fighter — NEVER after their Ult finished!).
	var other_f := fighter2 if fighter == fighter1 else fighter1
	var other_active_ult := other_f != null \
		and other_f.state_machine.state == StateMachine.State.ATTACK \
		and other_f.attack_name == &"ultimate" \
		and (other_f.attack_phase == Fighter.Phase.STARTUP or other_f.attack_phase == Fighter.Phase.ACTIVE)
	var other_in_ult := other_active_ult or (other_f != null and _has_threatening_ultimate_projectile(other_f, fighter))
	var is_clash := (cutin_frames > 0 and _cutin_owner != null and _cutin_owner != fighter) or other_in_ult

	# V15: when this ultimate becomes a CLASH, its ignition sound is skipped: the clash sound and the two
	# clash voice lines already cover that moment, and stacking them is what made the clash a wall of overlapping noise.
	# Champion-specific pre-strike Ultimate ignition cinematics (grounded, crisp, zero neon clutter!)
	match fighter.data.id:
		&"simo_hayha":
			# Calm, mechanical: bolt racked, scope locked. He never raises his voice.
			_ignite_sfx(is_clash, &"sfx_simo_aim", -2.5)
			if fighter.opponent != null:
				var muzzle := fighter.sim_pos + Vector2(float(fighter.facing) * 86.0, -108.0)
				var target := fighter.opponent.sim_pos + Vector2(0, -108.0)
				CombatVfx.spawn_sniper_beam(effects, muzzle, target, Color(1.0, 0.22, 0.22), 0.72, 3.0)
				CombatVfx.spawn_sniper_reticle(effects, target, Color(1.0, 0.22, 0.22), 0.72)
		&"julius_caesar":
			# Royal brass call to arms as the Legion forms up.
			_ignite_sfx(is_clash, &"sfx_caesar_royal", -3.5)
		&"zeus":
			_ignite_sfx(is_clash, &"sfx_zeus_charge", -3.0)
			CombatVfx.spawn_lightning_arc(effects, fighter.sim_pos + Vector2(0, -145), fighter.sim_pos + Vector2(-40, -560), Color(1.0, 0.94, 0.42), 0.48, 7.0, 2)
		&"leonidas":
			_ignite_sfx(is_clash, &"sfx_ignite_leonidas", -3.0)
			# Subtle golden bronze aura pulse during ignition (individual spears launch AFTER cut-in!)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -102), Color(1.0, 0.80, 0.28), 165.0, 0.36, 0.35, 8.0)
		&"ragnar":
			_ignite_sfx(is_clash, &"sfx_ignite_ragnar", -3.0)
			CombatVfx.spawn_dust_puff(effects, fighter.sim_pos, fighter.facing, 12)
		&"musashi":
			_ignite_sfx(is_clash, &"sfx_ignite_musashi", -3.0)
		&"lapu_lapu":
			_ignite_sfx(is_clash, &"sfx_ignite_lapu_lapu", -3.0)
		&"crazy_horse":
			_ignite_sfx(is_clash, &"sfx_ignite_crazy_horse", -3.0)
		&"nai_khanom_tom":
			_ignite_sfx(is_clash, &"sfx_ignite_nai", -2.5)
		&"thor":
			_ignite_sfx(is_clash, &"sfx_ignite_thor", -2.5)
			CombatVfx.spawn_lightning_arc(effects, fighter.sim_pos + Vector2(0, -140), fighter.sim_pos + Vector2(-35, -560), Color(0.52, 0.88, 1.0), 0.46, 7.0, 2)
		&"susanoo":
			_ignite_sfx(is_clash, &"sfx_ignite_susanoo", -2.5)
			CombatVfx.spawn_slash_arc(effects, fighter.sim_pos + Vector2(0, -100), fighter.facing, Color(0.45, 0.84, 1.0), 135.0, -1.4, 1.4, 14.0, 0.28)
		&"anubis":
			_ignite_sfx(is_clash, &"sfx_ignite_anubis", -2.5)
			if fighter.opponent != null:
				_spawn_visual("res://assets/sprites/fx/anubis_scale_glyph_frames.tres", fighter.opponent.sim_pos + Vector2(0, -210), fighter.facing, 1.75, 34, true)
		&"wojtek":
			_ignite_sfx(is_clash, &"sfx_ignite_wojtek", -2.0)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -96), Color(0.96, 0.74, 0.24), 175.0, 0.34, 0.85, 9.0)
			CombatVfx.spawn_dust_puff(effects, fighter.sim_pos, fighter.facing, 14)
		&"magellan":
			_ignite_sfx(is_clash, &"sfx_ignite_magellan", -2.0)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -98), Color(1.0, 0.78, 0.24), 165.0, 0.34, 0.80, 8.0)
			CombatVfx.spawn_radial_burst(effects, fighter.sim_pos + Vector2(float(fighter.facing) * 34.0, -96.0), Color(1.0, 0.86, 0.38), 14, 380.0, 0.28)
		&"genghis_khan":
			_ignite_sfx(is_clash, &"sfx_ignite_genghis_khan", -2.0)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -96), Color(1.0, 0.44, 0.16), 178.0, 0.36, 0.88, 9.0)
			CombatVfx.spawn_dust_puff(effects, fighter.sim_pos, fighter.facing, 14)
		&"sun_tzu":
			_ignite_sfx(is_clash, &"sfx_ignite_sun_tzu", -2.5)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -100), Color(0.24, 0.92, 0.72), 170.0, 0.36, 0.85, 8.0)
			CombatVfx.spawn_slash_arc(effects, fighter.sim_pos + Vector2(0, -100), fighter.facing, Color(0.32, 0.96, 0.76), 130.0, -1.3, 1.3, 12.0, 0.28)
		&"jack_the_ripper":
			_ignite_sfx(is_clash, &"sfx_ignite_jack_the_ripper", -2.0)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -94), Color(0.95, 0.16, 0.28), 160.0, 0.32, 0.85, 8.0)
			CombatVfx.spawn_slash_arc(effects, fighter.sim_pos + Vector2(0, -98), fighter.facing, Color(0.95, 0.18, 0.30), 138.0, -1.5, 1.5, 16.0, 0.26)
		&"joan_of_arc":
			_ignite_sfx(is_clash, &"sfx_ignite_joan_of_arc", -2.5)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -104), Color(1.0, 0.90, 0.42), 182.0, 0.38, 0.90, 10.0)
			CombatVfx.spawn_radial_burst(effects, fighter.sim_pos + Vector2(0, -110), Color(1.0, 0.95, 0.62), 16, 420.0, 0.32)
		&"poseidon":
			_ignite_sfx(is_clash, &"sfx_ignite_poseidon", -2.0)
			CombatVfx.spawn_shockwave_ring(effects, fighter.sim_pos + Vector2(0, -100), Color(0.16, 0.88, 1.0), 185.0, 0.38, 0.92, 10.0)
			CombatVfx.spawn_lightning_arc(effects, fighter.sim_pos + Vector2(0, -140), fighter.sim_pos + Vector2(-28, -540), Color(0.24, 0.92, 1.0), 0.44, 7.0, 2)
		&"dev_king":
			_ignite_sfx(is_clash, &"sfx_ignite_dev_king", -2.0)
			CombatVfx.spawn_king_ring_shockwave(effects, fighter.sim_pos + Vector2(0, -104), fighter.facing, true)
			_spawn_attached_visual(fighter, "res://assets/sprites/fx/aura_dev_king_frames.tres", Vector2(0.0, -96.0), 1.65, 36, true, -1, true, 0, 8)
		&"dev_kharl":
			_ignite_sfx(is_clash, &"sfx_ignite_dev_kharl", -1.5)
			CombatVfx.spawn_kharl_topspin_arc(effects, fighter.sim_pos + Vector2(0, -104), fighter.facing, true)
			_spawn_attached_visual(fighter, "res://assets/sprites/fx/aura_dev_kharl_frames.tres", Vector2(0.0, -92.0), 1.62, 38, true, -1, true, 0, 8)
		&"dev_hans":
			_ignite_sfx(is_clash, &"sfx_ignite_dev_hans", -1.5)
			CombatVfx.spawn_hans_olympia_flex_burst(effects, fighter.sim_pos + Vector2(0, -104), fighter.facing, true)
			_spawn_attached_visual(fighter, "res://assets/sprites/fx/aura_dev_hans_frames.tres", Vector2(0.0, -96.0), 1.68, 38, true, -1, true, 0, 8)
		&"dev_jenny":
			_ignite_sfx(is_clash, &"sfx_ignite_dev_jenny", -1.5)
			CombatVfx.spawn_jenny_racket_arc(effects, fighter.sim_pos + Vector2(0, -104), fighter.facing, true)
			_spawn_attached_visual(fighter, "res://assets/sprites/fx/aura_dev_jenny_frames.tres", Vector2(0.0, -92.0), 1.64, 42, true, -1, true, 0, 8)

	if is_clash:
		_dual_cutin_active = true
		cutin_frames = Balance.CUTIN_FRAMES + 10
		ultimate_showdown_frames = 128
		_showdown_impact_cd = 0
		fighter1.clash_super_armor = true
		fighter2.clash_super_armor = true
		# Fair Clash Symmetry: if the first mover already entered ACTIVE before Counter-Ult, boost their active waves & trigger Overdrive too!
		if other_f != null and other_f.state_machine.state == StateMachine.State.ATTACK and other_f.attack_name == &"ultimate" and other_f.attack_phase == Fighter.Phase.ACTIVE:
			for p: Projectile in projectiles:
				if not p.finished and p.owner_fighter == other_f and p.is_ultimate:
					p.damage *= 1.24
			_spawn_overdrive_clash_bonus(other_f)
		camera_rig.clear_focus()
		camera_rig.add_shake(1.35)
		camera_rig.punch_zoom(0.32)
		hud.play_dual_ultimate_cutin(fighter1, fighter2)
		AudioManager.play_sfx(&"sfx_ult_clash", -1.0)
		_start_clash_voice_relay(fighter, other_f)
		var mid := (fighter1.sim_pos + fighter2.sim_pos) * 0.5 + Vector2(0, -110)
		CombatVfx.spawn_impact_frame(effects, mid, Color(1.0, 0.88, 0.34), 0.11)
		_showdown_impact_cd = 10
		CombatVfx.spawn_shockwave_ring(effects, mid, fighter1.data.accent_color, 340.0, 0.48, 1.0, 16.0)
		CombatVfx.spawn_shockwave_ring(effects, mid, fighter2.data.accent_color, 260.0, 0.42, 1.0, 12.0)
		CombatVfx.spawn_lightning_arc(effects, mid + Vector2(-130, -90), mid + Vector2(130, 90), Color(1.0, 0.96, 0.55), 0.48, 11.0, 4)
		CombatVfx.spawn_lightning_arc(effects, mid + Vector2(-130, 90), mid + Vector2(130, -90), Color(1.0, 0.42, 0.24), 0.46, 10.0, 4)
		CombatVfx.spawn_radial_burst(effects, mid, Color(1.0, 0.94, 0.46), 34, 700.0, 0.46)
		CombatVfx.spawn_ground_shatter(effects, Vector2(mid.x, Balance.FLOOR_Y), Color(1.0, 0.88, 0.42), 1.45)
		return

	_cutin_owner = fighter
	_dual_cutin_active = false
	cutin_frames = Balance.CUTIN_FRAMES
	# Cinematic camera zoom right onto the caster during the cut-in flash!
	camera_rig.focus_on(fighter, 0.85, 1.46)
	camera_rig.add_shake(0.68)
	hud.flash_screen(fighter.data.accent_color, 0.24)
	hud.play_ultimate_cutin(fighter)


## Longest the first clash shout may run before the second fighter answers (a longer one is faded out, not chopped).
const CLASH_VOICE_FIRST_MAX_S := 2.2
var _clash_voice_serial := 0


## Ultimate clash: BOTH fighters shout their clash line, but ONE AT A TIME.  The old code started the second
## fighter's line 0.72 s after the first one, which landed on top of it (and chopped the first fighter's ultimate
## shout mid-word).  Now: the shouts each fighter was already making fade out, the fighter whose ultimate triggered
## the clash shouts first, and the other fighter answers when that line is over (or after CLASH_VOICE_FIRST_MAX_S).
func _start_clash_voice_relay(first: Fighter, second: Fighter) -> void:
	_clash_voice_serial += 1
	var serial := _clash_voice_serial
	if first != null:
		first.stop_voice(0.06)
	if second != null:
		second.stop_voice(0.06)
	var first_len := first.play_clash_voice(-2.0)
	if second == null:
		return
	var wait_s := minf(first_len, CLASH_VOICE_FIRST_MAX_S)
	if wait_s > 0.0:
		wait_s += 0.06
	if wait_s > 0.0:
		await get_tree().create_timer(wait_s).timeout
	if serial != _clash_voice_serial or not is_instance_valid(second) \
			or round_manager.phase != RoundManager.Phase.LIVE:
		return
	if first_len > CLASH_VOICE_FIRST_MAX_S and is_instance_valid(first):
		first.stop_voice(0.25)
	second.play_clash_voice(-2.5)


func _ignite_sfx(skip: bool, key: StringName, volume_db: float) -> void:
	if not skip:
		AudioManager.play_sfx(key, volume_db)


func _on_round_ended(winner: int, reason: StringName) -> void:
	_clash_voice_serial += 1  # a pending clash answer must not start after the round is over
	hitstop_frames = 0
	cutin_frames = 0
	_cutin_owner = null
	_dual_cutin_active = false
	ultimate_showdown_frames = 0
	_showdown_impact_cd = 0
	_end_final_slowmo()
	camera_rig.clear_focus()
	var winner_f: Fighter = fighter1 if winner == 1 else (fighter2 if winner == 2 else null)
	# Post-K.O. immunity: disarm damage on all lingering projectiles, cancel ONLY the loser's pending waves,
	# and let the WINNER'S Ultimate waves & attack animations play out to their full cinematic duration!
	for p: Projectile in projectiles:
		if not p.finished:
			p.hits_left = 0
			p.kinetic_beat_damage = 0.0
			if p.delay_frames > 0 and p.owner_fighter != winner_f:
				p.finished = true
	for fighter: Fighter in [fighter1, fighter2]:
		fighter.clash_super_armor = false
		if fighter.kharl_chain_active:
			fighter._end_kharl_chain(false)
		if fighter.state_machine.state == StateMachine.State.SEIZE_THROW or fighter.state_machine.state == StateMachine.State.GRABBED:
			fighter.seize_frames = 0
			fighter._grab_visual_rot = 0.0
			fighter._grab_visual_offset = Vector2.ZERO
			fighter._grab_started_airborne = false
			fighter._air_grab_snatch_frames = 0
			if fighter.health > 0.0:
				fighter.sim_pos.y = minf(fighter.sim_pos.y, Balance.FLOOR_Y)
				fighter.grounded = (fighter.sim_pos.y >= Balance.FLOOR_Y - 2.0)
				fighter.sim_vel = Vector2.ZERO
				fighter.state_machine.force(StateMachine.State.IDLE if fighter.grounded else StateMachine.State.JUMP)
		if fighter != winner_f:
			fighter.hitbox.deactivate()
		# Safety net: guarantee any KO'd fighter ALWAYS enters KNOCKDOWN -> flat KO (never frozen standing upright!)
		if fighter.health <= 0.0 and not (fighter.state_machine.state in [StateMachine.State.KNOCKDOWN, StateMachine.State.KO]):
			var ko_away := 1.0 if (fighter.opponent == null or fighter.sim_pos.x >= fighter.opponent.sim_pos.x) else -1.0
			fighter._cancel_attack()
			fighter._clear_chord()
			fighter._clear_parry_hold()
			fighter._blockstun_frames = 0
			fighter.hurtbox.set_crouching(false)
			fighter._knock_down(ko_away)
		fighter.sprite.offset = Vector2.ZERO
		fighter.set_input_enabled(false)
	if reason == &"KO" or reason == &"DOUBLE KO":
		ko_slowmo_frames = 44
		_slowmo_tick = 0
		if not is_rollback_resim:
			camera_rig.punch_zoom(0.22)
			camera_rig.add_shake(0.98)
			var ko_target := fighter2 if fighter2.health <= 0.0 else fighter1
			CombatVfx.spawn_impact_frame(effects, ko_target.sim_pos + Vector2(0, -104), Color(0.95, 0.22, 0.16), 0.11)
	if is_rollback_resim:
		_deferred_round_end_banner = {"winner": winner, "reason": reason}
	elif hud != null:
		hud._on_round_ended(winner, reason)


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.is_training() or stage == null or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if kc == KEY_F1 and _training_lab != null:
			var next_hb := not bool(_training_lab.get(&"show_hitboxes"))
			_training_lab.set(&"show_hitboxes", next_hb)
			hud._show_callout("HITBOXES: %s" % ("ON" if next_hb else "OFF"), 0.55, Color(0.42, 0.96, 0.62))
			get_viewport().set_input_as_handled()
		elif kc == KEY_F2 and _training_lab != null:
			var next_fd := not bool(_training_lab.get(&"show_frame_data"))
			_training_lab.set(&"show_frame_data", next_fd)
			hud._show_callout("FRAME DATA: %s" % ("ON" if next_fd else "OFF"), 0.55, Color(1.0, 0.86, 0.36))
			get_viewport().set_input_as_handled()
		elif kc == KEY_F3 and _training_lab != null:
			var next_ih := not bool(_training_lab.get(&"show_input_history"))
			_training_lab.set(&"show_input_history", next_ih)
			hud._show_callout("INPUT HISTORY: %s" % ("ON" if next_ih else "OFF"), 0.55, Color(0.55, 0.90, 1.0))
			get_viewport().set_input_as_handled()
		elif kc == KEY_R:
			var left_held := Input.is_action_pressed(&"p1_left") or Input.is_key_pressed(KEY_LEFT)
			var right_held := Input.is_action_pressed(&"p1_right") or Input.is_key_pressed(KEY_RIGHT)
			training_reset_positions(-1 if left_held else (1 if right_held else 0))
			get_viewport().set_input_as_handled()


func training_reset_positions(anchor: int = 0) -> void:
	if stage == null or fighter1 == null or fighter2 == null:
		return
	_clear_projectiles()
	_end_final_slowmo()
	camera_rig.clear_focus()
	hitstop_frames = 0
	cutin_frames = 0
	_cutin_owner = null
	_dual_cutin_active = false
	ultimate_showdown_frames = 0
	_showdown_impact_cd = 0
	ko_slowmo_frames = 0
	_slowmo_tick = 0
	final_slowmo_cooldown = 0
	_training_regen_timer = [0, 0]
	var aw := stage.arena_width
	var p1_x := aw * 0.5 - Balance.SPAWN_OFFSET
	var p2_x := aw * 0.5 + Balance.SPAWN_OFFSET
	var tag := "CENTER RESET"
	if anchor < 0:
		p1_x = Balance.WALL_THICKNESS + 240.0
		p2_x = Balance.WALL_THICKNESS + 76.0
		tag = "LEFT CORNER RESET"
	elif anchor > 0:
		p1_x = aw - Balance.WALL_THICKNESS - 240.0
		p2_x = aw - Balance.WALL_THICKNESS - 76.0
		tag = "RIGHT CORNER RESET"
	var xs := [p1_x, p2_x]
	var fs: Array[Fighter] = [fighter1, fighter2]
	for idx in 2:
		var f := fs[idx]
		f.health = f.max_health
		f.meter = Balance.METER_MAX
		f.sim_pos = Vector2(float(xs[idx]), Balance.FLOOR_Y)
		f.sim_vel = Vector2.ZERO
		f.grounded = true
		f._reset_round_state()
		f.sprite.offset = Vector2.ZERO
		f.sprite.speed_scale = 1.0
		f.state_machine.force(StateMachine.State.IDLE)
		f.set_input_enabled(true)
		f.health_changed.emit(f, f.health)
		f.meter_changed.emit(f, f.meter)
		f.guard_changed.emit(f, f.guard_health, f.guard_max)
		f.cooldowns_changed.emit(f, f.skill_cooldowns.duplicate())
		f.sync_visuals()
		_resume_sprite_safely(f)
	fighter1._face_opponent()
	fighter2._face_opponent()
	if _training_lab != null:
		_training_lab.call(&"reset_display")
	hud._show_callout(tag, 0.50, Color(0.55, 0.94, 1.0))


func _physics_process(_delta: float) -> void:
	if stage == null:
		return
	if GameState.replay_playback:
		if _playback_idx < _playback_bits1.size():
			var rb1: int = _playback_bits1[_playback_idx]
			var rb2: int = _playback_bits2[_playback_idx]
			_playback_idx += 1
			step_simulation(rb1, rb2)
		else:
			GameState.stop_replay()
			GameState.screen_requested.emit(&"result")
		return
	if GameState.is_online():
		if round_manager.phase == RoundManager.Phase.MATCH_OVER:
			return
		var local_in: InputSource = null if (_cached_pause_menu != null and is_instance_valid(_cached_pause_menu) and _cached_pause_menu.visible) else _local_online_input
		GameState.get_net().call("tick_online_match", self, local_in)
		return
	var bits1 := fighter1.sample_input_bits()
	var bits2 := fighter2.sample_input_bits()
	if not GameState.is_training() and not GameState.is_tag_team() and _rec_bits1.size() < 36000:
		_rec_bits1.append(bits1)
		_rec_bits2.append(bits2)
	step_simulation(bits1, bits2)


func _resume_sprite_safely(f: Fighter) -> void:
	if not f.sprite.visible or f.sprite.sprite_frames == null:
		return
	var anim := f.sprite.animation
	if not f.sprite.sprite_frames.has_animation(anim):
		return
	# Never restart non-looping ko/victory/knockdown animations that already finished!
	var loops := f.sprite.sprite_frames.get_animation_loop(anim)
	var last_frame := f.sprite.sprite_frames.get_frame_count(anim) - 1
	if loops or f.sprite.frame < last_frame:
		f.sprite.play()


## Runs a single deterministic 60 Hz tick from two player input bit-fields.
func step_simulation(bits1: int, bits2: int) -> void:
	sim_frame += 1

	# Dramatic Ultimate Cut-In freeze (supports Simultaneous ULTIMATE CLASH!)
	if cutin_frames > 0:
		if not _dual_cutin_active and cutin_frames > 14:
			if _cutin_owner == fighter1 and (bits2 & InputSource.ULTIMATE) != 0 and fighter2.can_counter_ultimate():
				fighter2.trigger_counter_ultimate()
			elif _cutin_owner == fighter2 and (bits1 & InputSource.ULTIMATE) != 0 and fighter1.can_counter_ultimate():
				fighter1.trigger_counter_ultimate()
		cutin_frames -= 1
		fighter1.sprite.pause()
		fighter2.sprite.pause()
		if cutin_frames == 0:
			_cutin_owner = null
			_dual_cutin_active = false
			for f: Fighter in [fighter1, fighter2]:
				_resume_sprite_safely(f)
				f.sync_visuals()
		return

	# Impact hitstop freeze frames with crunchy defender vibration!
	# SF6 / Tekken 8 rule: ALWAYS capture player inputs DURING hitstop so cancels never drop!
	if hitstop_frames > 0:
		fighter1.capture_hitstop_input(bits1)
		fighter2.capture_hitstop_input(bits2)
		hitstop_frames -= 1
		fighter1.sprite.pause()
		fighter2.sprite.pause()
		var vib := 3.5 if (hitstop_frames % 2 == 0) else -3.5
		for f: Fighter in [fighter1, fighter2]:
			var s: StateMachine.State = f.state_machine.state
			if s == StateMachine.State.HITSTUN or s == StateMachine.State.BLOCK or s == StateMachine.State.CROUCH_BLOCK or s == StateMachine.State.PARRIED:
				f.sprite.offset.x = vib
			else:
				f.sprite.offset.x = 0.0
		if hitstop_frames == 0:
			for f: Fighter in [fighter1, fighter2]:
				f.sprite.offset = Vector2.ZERO
				_resume_sprite_safely(f)
		return

	# Dramatic Tekken-style slow-motion K.O. finish!
	if ko_slowmo_frames > 0:
		ko_slowmo_frames -= 1
		_slowmo_tick += 1
		if _slowmo_tick % 3 != 0:
			return

	# Tekken 7 / Tekken 8 Final-Hit Dramatic Slow-Mo!
	# Triggers when either fighter (P1, P2, or CPU) is 1 hit from K.O. and BOTH attack simultaneously!
	if final_slowmo_cooldown > 0:
		final_slowmo_cooldown -= 1
	if final_slowmo_frames > 0:
		final_slowmo_frames -= 1
		_final_slowmo_tick += 1
		var still_clashing := _is_attack_committed(fighter1) or _is_attack_committed(fighter2) \
			or _has_imminent_lethal_projectile(fighter1, fighter2) or _has_imminent_lethal_projectile(fighter2, fighter1)
		if final_slowmo_frames == 0 or not still_clashing:
			_end_final_slowmo()
		elif _final_slowmo_tick % 3 != 0:
			fighter1.capture_hitstop_input(bits1)
			fighter2.capture_hitstop_input(bits2)
			return

	if _showdown_impact_cd > 0:
		_showdown_impact_cd -= 1
	if ultimate_showdown_frames > 0:
		ultimate_showdown_frames -= 1
		if ultimate_showdown_frames == 0:
			fighter1.clash_super_armor = false
			fighter2.clash_super_armor = false

	round_manager.step_tick()
	fighter1.step_tick(bits1, sim_frame)
	fighter2.step_tick(bits2, sim_frame)
	_step_projectiles()
	_resolve_push_box()
	_limit_separation()
	if round_manager.phase == RoundManager.Phase.LIVE:
		if GameState.is_tag_team():
			_process_voluntary_tags(bits1, bits2)
		_check_final_hit_slowmo()
		_resolve_combat()
		_resolve_projectile_clashes()
		_resolve_projectile_hits()
		if GameState.is_tag_team():
			_sync_tag_hp_and_forced_switches()
		elif GameState.is_training():
			_step_training_regen()
		round_manager.check_ko()
	if GameState.is_training() and _training_lab != null:
		_training_lab.call(&"record_sim_tick", bits1)
	_update_z_order()
	fighter1.sync_visuals()
	fighter2.sync_visuals()


func _process_voluntary_tags(bits1: int, bits2: int) -> void:
	var bits_arr := [bits1, bits2]
	var fighters_arr: Array[Fighter] = [fighter1, fighter2]
	for side in 2:
		var cur_tag: int = int(bits_arr[side]) & InputSource.TAG
		var just_pressed: bool = (cur_tag != 0) and (int(_prev_tag_bits[side]) == 0)
		_prev_tag_bits[side] = cur_tag
		if _tag_cd[side] > 0:
			_tag_cd[side] -= 1
			continue
		var f: Fighter = fighters_arr[side]
		if f.can_voluntary_tag() and just_pressed:
			var next_idx := _find_next_alive_teammate(side)
			if next_idx >= 0:
				_perform_tag_switch(side, next_idx, false)


func _find_next_alive_teammate(side: int) -> int:
	var hp_list: Array = _tag_hp[side]
	var cur: int = _tag_active[side]
	for step in range(1, hp_list.size()):
		var idx := (cur + step) % hp_list.size()
		if float(hp_list[idx]) > 0.0:
			return idx
	return -1


func _sync_tag_hp_and_forced_switches() -> void:
	var fighters_arr: Array[Fighter] = [fighter1, fighter2]
	for side in 2:
		var f: Fighter = fighters_arr[side]
		var cur: int = _tag_active[side]
		_tag_hp[side][cur] = maxf(f.health, 0.0)
		# Bench recoverable grey-health regeneration + natural bench cooldown tick!
		var hp_list: Array = _tag_hp[side]
		var cap_list: Array = _tag_rec_cap[side]
		var slot_list: Array = _tag_slots[side]
		for k in hp_list.size():
			if k == cur:
				continue
			var bhp: float = float(hp_list[k])
			if bhp > 0.0 and k < cap_list.size():
				var cap: float = float(cap_list[k])
				if bhp < cap:
					hp_list[k] = minf(cap, bhp + 0.08)
			if k < slot_list.size() and slot_list[k] is Dictionary:
				var sl: Dictionary = slot_list[k]
				if sl.has("skill_cooldowns"):
					var scd: Dictionary = sl["skill_cooldowns"]
					for sk in scd:
						var v: int = int(scd[sk])
						if v > 0:
							scd[sk] = v - 1
		if not is_rollback_resim and hud != null:
			hud.update_tag_bench_hp(side, _tag_hp[side], cur, TAG_WARRIOR_HP)
		if f.health <= 0.0:
			var next_idx := _find_next_alive_teammate(side)
			if next_idx >= 0:
				_perform_tag_switch(side, next_idx, true)


func _perform_tag_switch(side: int, next_idx: int, forced_ko: bool) -> void:
	var f: Fighter = fighter1 if side == 0 else fighter2
	var other: Fighter = fighter2 if side == 0 else fighter1
	var old_idx: int = _tag_active[side]
	var is_active_tag_cancel := (not forced_ko) and f.state_machine.state == StateMachine.State.ATTACK and f.combo_hit_landed and f.meter >= 25.0
	if is_active_tag_cancel:
		f.meter = maxf(0.0, f.meter - 25.0)
		f.meter_changed.emit(f, f.meter)
	var out_hp := 0.0 if forced_ko else maxf(f.health, 1.0)
	_tag_hp[side][old_idx] = out_hp
	if old_idx < (_tag_rec_cap[side] as Array).size():
		_tag_rec_cap[side][old_idx] = 0.0 if forced_ko else minf(TAG_WARRIOR_HP, out_hp + (TAG_WARRIOR_HP - out_hp) * 0.40)
	if old_idx < (_tag_slots[side] as Array).size():
		_tag_slots[side][old_idx] = f.export_tag_slot()
	var shared_burst_cd := f.burst_cooldown_frames
	_tag_active[side] = next_idx
	_tag_cd[side] = 90 # 1.5s tag cooldown

	var incoming: WarriorData = _tag_teams[side][next_idx]
	var carry_hp: float = float(_tag_hp[side][next_idx])
	var alt_pal := (side == 1 and incoming == other.data)

	# Cancel any lingering/queued projectiles belonging to the outgoing/KO'd fighter
	# so the incoming teammate NEVER inherits the outgoing teammate's Ultimate, QTE chain, or passives!
	for p: Projectile in projectiles:
		if p.finished or p.owner_fighter != f:
			continue
		p.triggers_kharl_chain = false
		if p.delay_frames > 0 or p.follow_owner_on_delay or (forced_ko and p.is_ultimate) or p.is_rollback_synced():
			p.finished = true
	f.clash_super_armor = false
	if forced_ko:
		if _cutin_owner == f:
			_cutin_owner = null
			cutin_frames = 0
		if ultimate_showdown_frames > 0:
			ultimate_showdown_frames = 0
			fighter1.clash_super_armor = false
			fighter2.clash_super_armor = false
		camera_rig.clear_focus()

	if not is_rollback_resim:
		# Tekken Tag Tournament switch VFX & chime!
		var fx_pt := f.sim_pos + Vector2(0.0, -96.0)
		CombatVfx.spawn_shockwave_ring(effects, fx_pt, incoming.accent_color, 175.0, 0.30, 0.85, 10.0)
		CombatVfx.spawn_radial_burst(effects, fx_pt, incoming.accent_color, 16, 460.0, 0.28)
		CombatVfx.spawn_dust_puff(effects, f.sim_pos, f.facing, 14)
		AudioManager.play_sfx(&"sfx_tag_switch", 0.5)
		hud.flash_screen(incoming.accent_color, 0.16)
		camera_rig.punch_zoom(0.08)

	f.swap_warrior_mid_match(incoming, carry_hp, TAG_WARRIOR_HP, _stage_id, alt_pal)
	var in_slot: Dictionary = _tag_slots[side][next_idx] if next_idx < (_tag_slots[side] as Array).size() else {}
	f.import_tag_slot(in_slot, shared_burst_cd)
	if is_active_tag_cancel:
		f.sim_vel.x = float(f.facing) * 520.0
		if not is_rollback_resim:
			f.move_executed.emit(f, "ACTIVE TAG CANCEL!")
	if not is_rollback_resim:
		hud.on_tag_switched(side, incoming, _tag_teams[side], _tag_hp[side], next_idx, TAG_WARRIOR_HP, true)


func _step_training_regen() -> void:
	var fighters_arr: Array[Fighter] = [fighter1, fighter2]
	for i in 2:
		var f: Fighter = fighters_arr[i]
		# Keep Super Meter topped up for effortless Ultimate practice!
		if f.meter < Balance.METER_MAX and f.state_machine.state != StateMachine.State.ATTACK:
			f.meter = minf(Balance.METER_MAX, f.meter + 2.5)
			f.meter_changed.emit(f, f.meter)
		# Auto-regenerate HP smoothly 1.4s after combo ends (never let either fighter die!)
		if f.health <= 1.0:
			f.health = 1.0
		var in_hurt := f.state_machine.state == StateMachine.State.HITSTUN or f.state_machine.state == StateMachine.State.KNOCKDOWN
		if in_hurt:
			_training_regen_timer[i] = 85
		elif _training_regen_timer[i] > 0:
			_training_regen_timer[i] -= 1
		elif f.health < f.max_health:
			f.health = minf(f.max_health, f.health + 12.0)
			f.health_changed.emit(f, f.health)


func _is_attack_committed(f: Fighter) -> bool:
	return f.state_machine.state == StateMachine.State.ATTACK \
		and (f.attack_phase == Fighter.Phase.STARTUP or f.attack_phase == Fighter.Phase.ACTIVE)


func _is_one_hit_danger(defender: Fighter, attacker: Fighter) -> bool:
	if defender.health <= 0.0:
		return false
	if defender.health <= 38.0:
		return true
	if _is_attack_committed(attacker):
		var atk_data: Dictionary = Balance.ATTACKS.get(attacker.attack_name, {})
		var est_dmg := float(atk_data.get("base_damage", 12.0)) * attacker.data.damage_multiplier() * 1.15
		if est_dmg >= defender.health:
			return true
	return false


func _has_imminent_lethal_projectile(owner_f: Fighter, target_f: Fighter) -> bool:
	if target_f.health <= 0.0:
		return false
	for p: Projectile in projectiles:
		if p.finished or p.owner_fighter != owner_f or p.kind == Projectile.Kind.VISUAL_ONLY or p.hits_left <= 0 or p.delay_frames > 0:
			continue
		if p.damage * 1.15 >= target_f.health or target_f.health <= 38.0:
			if absf(p.sim_pos.x - target_f.sim_pos.x) <= 185.0:
				return true
	return false


func _check_final_hit_slowmo() -> void:
	if final_slowmo_frames > 0 or final_slowmo_cooldown > 0 or ko_slowmo_frames > 0 or cutin_frames > 0:
		return
	# Never engage dramatic slow-mo while either fighter is invulnerable / waking up (prevents ghost slow-mo whiffs!)
	if not fighter1.can_be_hit(true) or not fighter2.can_be_hit(true):
		return
	var f1_low := _is_one_hit_danger(fighter1, fighter2)
	var f2_low := _is_one_hit_danger(fighter2, fighter1)
	if not (f1_low or f2_low):
		return
	var f1_atk := _is_attack_committed(fighter1)
	var f2_atk := _is_attack_committed(fighter2)
	var dist := absf(fighter1.sim_pos.x - fighter2.sim_pos.x)
	var mutual_melee := f1_atk and f2_atk and dist <= 310.0
	var proj_clash := (f1_atk and _has_imminent_lethal_projectile(fighter2, fighter1)) \
		or (f2_atk and _has_imminent_lethal_projectile(fighter1, fighter2))
	if not (mutual_melee or proj_clash):
		return

	# Engage Tekken 7/8 Final-Hit Slow-Mo (synced across both fighters AND active projectiles!)
	final_slowmo_frames = 36
	_final_slowmo_tick = 0
	final_slowmo_cooldown = 170
	fighter1.sprite.speed_scale = 0.33
	fighter2.sprite.speed_scale = 0.33
	for p: Projectile in projectiles:
		if not p.finished:
			p.set_slowmo_scale(0.33)
	camera_rig.set_slowmo_zoom(0.22)
	var mid := (fighter1.sim_pos + fighter2.sim_pos) * 0.5 + Vector2(0.0, -104.0)
	CombatVfx.spawn_super_backdrop(effects, mid, Color(0.95, 0.24, 0.16), 0.72)
	CombatVfx.spawn_shockwave_ring(effects, mid, Color(1.0, 0.86, 0.36), 210.0, 0.42, 1.0, 7.0)
	hud.flash_screen(Color(1.0, 0.90, 0.52), 0.15)
	# runs while the round is still LIVE (before check_ko), so there is no round-end `reason` here
	AudioManager.play_sfx(&"sfx_tekken_slowmo", 0.5)


func _end_final_slowmo() -> void:
	final_slowmo_frames = 0
	_final_slowmo_tick = 0
	fighter1.sprite.speed_scale = 1.0
	fighter2.sprite.speed_scale = 1.0
	for p: Projectile in projectiles:
		if not p.finished:
			p.set_slowmo_scale(1.0)
	camera_rig.set_slowmo_zoom(0.0)


# --- AAA Champion Signature Skills & Multi-Phase Ultimate Spectacles -------

func _play_champion_power_sfx(id: StringName, is_ultimate: bool) -> void:
	var vol := 1.0 if is_ultimate else -3.5
	var pitch := 1.0
	match id:
		# Tiger appears -> full tiger roar + blaze (Ultimate); skill keeps the lighter roar.
		&"nai_khanom_tom":
			if is_ultimate and AudioManager.get_sfx_stream(&"sfx_tiger_summon") != null:
				AudioManager.play_sfx(&"sfx_tiger_summon", 2.0, pitch)
			else:
				AudioManager.play_sfx(&"sfx_tiger_roar", vol, pitch)
		&"crazy_horse": AudioManager.play_sfx(&"sfx_horse_gallop", vol, pitch)
		&"leonidas": AudioManager.play_sfx(&"sfx_phalanx_spears", vol, pitch)
		# Legion's March: hobnailed legion stomping in step (royal fanfare already sounded at ignition).
		&"julius_caesar":
			if AudioManager.get_sfx_stream(&"sfx_caesar_march") != null:
				AudioManager.play_sfx(&"sfx_caesar_march", 4.5 if is_ultimate else -3.5, pitch)
			else:
				AudioManager.play_sfx(&"sfx_phalanx_spears", vol, pitch)
		&"musashi": AudioManager.play_sfx(&"sfx_sword_storm", vol, pitch)
		&"lapu_lapu": AudioManager.play_sfx(&"sfx_tidal_wave", vol, pitch)
		&"ragnar": AudioManager.play_sfx(&"sfx_viking_warhorn", vol, pitch)
		# White Death: cold bolt-action shot + long echo.  No shouting.
		&"simo_hayha":
			if is_ultimate and AudioManager.get_sfx_stream(&"sfx_simo_shot") != null:
				AudioManager.play_sfx(&"sfx_simo_shot", 1.5, pitch)
			else:
				AudioManager.play_sfx(&"sfx_sniper_deadeye", vol, pitch)
		# Thunderbolt of Olympus: three skybolt cracks + rolling thunder.
		&"zeus":
			if is_ultimate and AudioManager.get_sfx_stream(&"sfx_zeus_storm") != null:
				AudioManager.play_sfx(&"sfx_zeus_storm", 2.0, pitch)
			else:
				AudioManager.play_sfx(&"sfx_zeus_thunder", vol, pitch)
		&"thor": AudioManager.play_sfx(&"sfx_thor_mjolnir", vol, pitch)
		&"susanoo": AudioManager.play_sfx(&"sfx_susanoo_tempest", vol, pitch)
		&"anubis": AudioManager.play_sfx(&"sfx_anubis_curse", vol, pitch)


## Smart range-adaptive projectile aim: hits both close-range AND full-screen opponents instead of slamming into the floor short!
func _aimed_air_vel(attacker: Fighter, origin: Vector2, speed: float, fallback_vy: float) -> Vector2:
	var dir := float(attacker.facing)
	if attacker.opponent != null:
		var tgt := attacker.opponent.sim_pos + Vector2(0.0, -84.0)
		var diff := tgt - origin
		if diff.x * dir > 30.0:
			var ang := clampf(atan2(diff.y, absf(diff.x)), deg_to_rad(-12.0), deg_to_rad(44.0))
			return Vector2(dir * cos(ang) * speed, sin(ang) * speed)
	return Vector2(dir * speed * 0.94, fallback_vy * 0.45)


func _on_attack_active_started(attacker: Fighter, move_name: StringName) -> void:
	var id := attacker.data.id
	var dir := float(attacker.facing)
	var is_kei_monster := (id == &"dev_kei" and attacker.kei_monster_frames > 0)
	var hand_pos := attacker.sim_pos + (Vector2(dir * 165.0, -138.0) if is_kei_monster else Vector2(dir * 58.0, -104.0))
	var floor_front := Vector2(attacker.sim_pos.x + dir * (165.0 if is_kei_monster else 74.0), Balance.FLOOR_Y)
	# CORPORAL WOJTEK SEPARATE CLAW-SWING & CRATE-SMASH FX (detached from bear sprite!)
	if id == &"wojtek" and move_name != &"ultimate" and not (move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]):
		var w_col := Color(1.0, 0.78, 0.28)
		match move_name:
			&"light_2":
				CombatVfx.spawn_slash_arc(effects, hand_pos + Vector2(dir * 12.0, -4.0), attacker.facing, w_col, 98.0, -1.2, 1.1, 14.0, 0.16)
			&"light_3":
				_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 26.0, -8.0), attacker.facing, 1.24, 14, false)
			&"heavy", &"heavy_1":
				_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 28.0, -6.0), attacker.facing, 1.42, 15, false)
			&"heavy_2":
				_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 32.0, -4.0), attacker.facing, 1.50, 15, false)
			&"heavy_3", &"back_heavy":
				CombatVfx.spawn_ground_shatter(effects, floor_front, w_col, 1.15)
				CombatVfx.spawn_shockwave_ring(effects, floor_front, w_col, 128.0, 0.22, 0.28, 8.0)
			&"forward_heavy", &"power_launcher":
				_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 22.0, -34.0), attacker.facing, 1.38, 14, false)
			&"jump_heavy":
				_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 22.0, 4.0), attacker.facing, 1.32, 14, false)
		return
	# KEI HUMAN & FULL-POWER MONSTER 3-HIT COMBO & NORMAL EXPLOSION FX!
	if id == &"dev_kei" and move_name != &"ultimate" and not (move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]):
		var is_hvy := move_name in [&"heavy", &"heavy_2", &"heavy_3", &"forward_heavy", &"back_heavy", &"crouch_heavy", &"jump_heavy", &"seize", &"seize_throw", &"power_launcher"]
		var is_finisher := move_name in [&"light_3", &"heavy_3", &"forward_heavy"]
		if is_kei_monster:
			var esc := 1.28 if is_finisher else (1.05 if is_hvy else 0.86)
			_spawn_visual("res://assets/sprites/fx/kei_monster_cleave_frames.tres", hand_pos + Vector2(dir * 16.0, 0), attacker.facing, esc * 1.15, 16 if is_hvy else 13, false, 0.80)
			_spawn_visual("res://assets/sprites/fx/kei_hit_sparks_frames.tres", hand_pos + Vector2(dir * 18.0, 0), attacker.facing, 1.15 if is_hvy else 0.92, 12, false, 0.80)
			CombatVfx.spawn_shockwave_ring(effects, hand_pos, Color(0.55, 0.03, 0.06), 210.0 if is_finisher else (165.0 if is_hvy else 125.0), 0.26, 1.0, 11.0 if is_hvy else 8.0)
			CombatVfx.spawn_lightning_arc(effects, hand_pos + Vector2(-dir * 35.0, -40.0), hand_pos + Vector2(dir * 115.0, 25.0), Color(0.72, 0.10, 0.14), 0.20, 6.0, 2)
			camera_rig.add_shake(0.68 if is_finisher else (0.48 if is_hvy else 0.30))
			AudioManager.play_sfx(&"sfx_kei_blast", -2.5 if is_hvy else -4.0, 0.80 if is_finisher else (0.86 if is_hvy else 0.96))
			if move_name == &"heavy_3":
				_play_kei_one_piece_impact()
			# Only launch/knockback on combo FINISHERS so Monster Kei can land full ground & air combos!
			if is_finisher:
				CombatVfx.spawn_ground_shatter(effects, floor_front, Color(0.55, 0.03, 0.06), 1.25)
				_spawn_visual("res://assets/sprites/fx/kei_ground_eruption_frames.tres", floor_front + Vector2(0, -24.0), attacker.facing, 1.25, 16, false, 0.74)
				_spawn_travel(attacker, "res://assets/sprites/fx/kei_barrage_fx_frames.tres",
					hand_pos, Vector2(dir * 980.0, 0.0), Vector2(150, 135), 16.0, move_name,
					{"scale": 1.25, "additive": false, "life_frames": 42, "launcher": true,
						"launch_vel": Vector2(dir * 250.0, -780.0), "tint": Color.WHITE,
						"trail_type": &"fire", "trail_color": Color(0.55, 0.03, 0.06), "impact_shatter": true})
		else:
			# Human Kei: crisp Black/White/Crimson hand-blast FX (readable enemy, balanced volume!)
			if is_finisher:
				_spawn_visual("res://assets/sprites/fx/kei_explosion_frames.tres", hand_pos + Vector2(dir * 20.0, 0), attacker.facing, 0.88 if is_hvy else 0.72, 14, false, 0.66)
				_spawn_visual("res://assets/sprites/fx/kei_ground_eruption_frames.tres", floor_front + Vector2(0, -20.0), attacker.facing, 0.88, 14, false, 0.74)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 20.0, 0), Color(0.55, 0.03, 0.06), 145.0, 0.24, 1.0, 9.0)
				CombatVfx.spawn_lightning_arc(effects, hand_pos, hand_pos + Vector2(dir * 95.0, -28.0), Color(0.72, 0.10, 0.14), 0.18, 5.5, 2)
				camera_rig.add_shake(0.38 if is_hvy else 0.24)
				AudioManager.play_sfx(&"sfx_kei_blast", -3.2 if is_hvy else -4.2, 0.94 if is_hvy else 1.08)
			elif is_hvy or move_name == &"light_2":
				_spawn_visual("res://assets/sprites/fx/kei_hit_sparks_frames.tres", hand_pos + Vector2(dir * 16.0, 0), attacker.facing, 0.82 if is_hvy else 0.68, 12, false, 0.68)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 16.0, 0), Color(0.55, 0.03, 0.06), 96.0, 0.18, 1.0, 6.0)
				AudioManager.play_sfx(&"sfx_kei_blast", -4.8, 1.14)
			else:
				_spawn_visual("res://assets/sprites/fx/kei_hit_sparks_frames.tres", hand_pos + Vector2(dir * 12.0, 0), attacker.facing, 0.62, 10, false, 0.66)
				AudioManager.play_sfx(&"sfx_kei_blast", -6.2, 1.24)
		return
	# Fire signature animal/power SFX on signature skills (full weight on ground/forward, lighter on back/air/low)
	if move_name == &"skill_ground" or move_name == &"skill_forward":
		_play_champion_power_sfx(id, false)
	elif move_name == &"skill_back" or move_name == &"skill_air" or move_name == &"skill_low":
		if id != &"simo_hayha" and id != &"zeus" and id != &"thor":
			_play_champion_power_sfx(id, false)

	# ==================== SIMO BOLT-ACTION RIFLE HEAVY & EVASIVE SNIPE ====================
	if id == &"simo_hayha" and attacker.simo_reload_frames > 0 and move_name in [&"heavy", &"forward_heavy", &"skill_ground", &"skill_forward", &"skill_air", &"skill_low"]:
		return
	if id == &"simo_hayha" and (move_name == &"heavy" or move_name == &"forward_heavy"):
		# Prevent point-blank double-dip stacking full reach-5 melee + rifle tracer!
		attacker.hitbox.damage *= 0.45
		var muzzle := attacker.sim_pos + Vector2(dir * 62.0, -98.0)
		_spawn_visual("res://assets/sprites/fx/simo_muzzle_flash_frames.tres", attacker.sim_pos + Vector2(dir * 86.0, -104.0), attacker.facing, 1.35, 10)
		_spawn_travel(attacker, "res://assets/sprites/fx/simo_tracer_frames.tres",
			muzzle, Vector2(dir * 960.0, 0.0), Vector2(118, 54), 6.5, move_name,
			{"scale": 1.28, "additive": true, "knockdown": move_name == &"forward_heavy",
				"hits_otg": move_name == &"forward_heavy",
				"hitstun": 13, "life_frames": 52, "meter_gain": 4.0,
				"trail_type": &"frost", "trail_color": Color(0.84, 0.96, 1.0)})
		attacker.sim_vel.x = -dir * 110.0
		AudioManager.play_sfx(&"rifle")
		return

	# ==================== WASD + H & F+H / G+H TACTICAL ARTS ====================
	if move_name == &"back_seize":
		CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, -attacker.facing, 12)
		if id == &"simo_hayha":
			# Simo Arctic Backflip: drops a blinding frost-smoke shockwave to shove close rushers back & claim sniper space!
			var cloud_pt := attacker.sim_pos + Vector2(dir * 52.0, -88.0)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 16, Color(0.84, 0.96, 1.0, 0.92))
			CombatVfx.spawn_shockwave_ring(effects, cloud_pt, Color(0.78, 0.95, 1.0), 160.0, 0.28, 0.85, 8.0)
			CombatVfx.spawn_radial_burst(effects, cloud_pt, Color(0.86, 0.97, 1.0), 14, 380.0, 0.26)
			if attacker.opponent != null and attacker.opponent.can_be_hit(true) \
					and not attacker.opponent.blocks_attack_height(&"mid") \
					and not attacker.opponent.is_in_parry_window(&"mid") \
					and absf(attacker.opponent.sim_pos.x - attacker.sim_pos.x) <= 178.0:
				var away := 1.0 if attacker.opponent.sim_pos.x >= attacker.sim_pos.x else -1.0
				attacker.opponent.sim_vel.x = away * 460.0
				if attacker.opponent.grounded:
					attacker.opponent.sim_vel.y = -180.0
					attacker.opponent.grounded = false
			AudioManager.play_sfx(&"whoosh_special", 1.15)
		elif id == &"zeus":
			CombatVfx.spawn_lightning_arc(effects, attacker.sim_pos + Vector2(0, -100), attacker.sim_pos + Vector2(dir * 130.0, -90), Color(1.0, 0.94, 0.35), 0.22, 6.0, 2)
		return

	if move_name == &"forward_seize" or move_name == &"feint_step" or move_name == &"power_launcher":
		var col := Color(1.0, 0.48, 0.18) if move_name == &"forward_seize" else attacker.data.accent_color
		CombatVfx.spawn_shockwave_ring(effects, hand_pos, col, 115.0, 0.24, 1.0, 8.0)
		CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 8)
		if move_name == &"power_launcher":
			CombatVfx.spawn_slash_arc(effects, hand_pos + Vector2(0, -18), attacker.facing, col, 112.0, 0.95, -1.45, 18.0, 0.22)
		return

	# ==================== SECRET DEV CHARACTER SIGNATURE SKILLS ====================
	if id == &"dev_hans" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		attacker.hitbox.deactivate()
		attacker.hans_pump_stacks = mini(5, attacker.hans_pump_stacks + 1)
		attacker.hans_pump_decay = 300
		attacker.hans_pose_invuln_frames = 86  # Untouchable for ~1.13s while holding his Olympia flex pose!
		attacker.hans_pose_hold_frames = 56    # Visibly holds the pose for nearly a full second!
		var pump_mult := 1.0 + 0.06 * float(attacker.hans_pump_stacks)
		var tx := clampf(attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 260.0), 90.0, stage.arena_width - 90.0)
		var ty := attacker.opponent.sim_pos.y - 96.0 if attacker.opponent != null else (Balance.FLOOR_Y - 96.0)
		# Instant Olympia Gold Spotlight + Twin Flex Shockwave Rings + Golden Aura BEHIND Hans, anchored flush to feet!
		var self_foot_y := minf(attacker.sim_pos.y, Balance.FLOOR_Y)
		var tgt_foot_y := minf(attacker.opponent.sim_pos.y, Balance.FLOOR_Y) if attacker.opponent != null else Balance.FLOOR_Y
		_spawn_visual("res://assets/sprites/fx/dev_hans_spotlight_beam_frames.tres", Vector2(attacker.sim_pos.x, self_foot_y - 253.0 * 1.25), 1, 1.25, 32, true, 0.24, 0, -1)
		_spawn_attached_visual(attacker, "res://assets/sprites/fx/aura_dev_hans_frames.tres", Vector2(0.0, -96.0), 1.52, 34, true, -1, true, 0, 8)
		CombatVfx.spawn_radial_burst(effects, attacker.sim_pos + Vector2(0, -118), Color(1.0, 0.90, 0.34), 14 + attacker.hans_pump_stacks * 2, 390.0, 0.24)
		CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0, -104), Color(1.0, 0.84, 0.24), 175.0, 0.24, 0.85, 10.0)
		CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0, -104), Color(1.0, 0.98, 0.72), 118.0, 0.20, 0.80, 6.5)
		CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x, Balance.FLOOR_Y), Color(1.0, 0.84, 0.24), 1.25)
		if move_name == &"skill_back":
			attacker.armor_active = true
			attacker.hans_armor_hits = 1
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres",
				attacker.sim_pos + Vector2(0, -104), Vector2.ZERO, Vector2(280, 220), 16.0 * pump_mult, move_name,
				{"scale": 1.85, "additive": true, "life_frames": 16, "wall_bounce": true, "knockdown": false,
					"tint": Color(1.0, 1.0, 1.0, 0.72), "trail_color": Color(1.0, 0.84, 0.24), "impact_shatter": true})
			_spawn_visual("res://assets/sprites/fx/dev_hans_olympia_pillar_frames.tres", Vector2(attacker.sim_pos.x, Balance.FLOOR_Y - 125.0 * 1.28), 1, 1.28, 17, true, 0.48, 0, -1)
			AudioManager.play_sfx(&"sfx_thor_mjolnir", -1.0, 1.12)
		elif move_name == &"skill_air":
			attacker.sim_vel = Vector2.ZERO
			_spawn_visual("res://assets/sprites/fx/dev_hans_spotlight_beam_frames.tres", Vector2(tx, tgt_foot_y - 253.0 * 1.25), 1, 1.25, 16, true, 0.25, 0, -1)
			_spawn_visual("res://assets/sprites/fx/dev_hans_olympia_pillar_frames.tres", Vector2(tx, Balance.FLOOR_Y - 125.0 * 1.32), 1, 1.32, 17, true, 0.50, 12, -1)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres",
				Vector2(tx, Balance.FLOOR_Y - 104.0), Vector2.ZERO, Vector2(210, 240), 18.0 * pump_mult, move_name,
				{"scale": 1.80, "additive": true, "delay_frames": 14, "life_frames": 16, "ground_bounce_air": true, "otg": true, "knockdown": true,
					"tint": Color(1.0, 1.0, 1.0, 0.72), "trail_color": Color(1.0, 0.84, 0.24), "impact_shatter": true})
			AudioManager.play_sfx(&"sfx_thor_mjolnir", -1.2, 1.08)
		elif move_name == &"skill_low":
			_spawn_visual("res://assets/sprites/fx/dev_hans_spotlight_beam_frames.tres", Vector2(tx, Balance.FLOOR_Y - 253.0 * 1.20), 1, 1.20, 14, true, 0.24, 0, -1)
			_spawn_visual("res://assets/sprites/fx/dev_hans_olympia_pillar_frames.tres", Vector2(tx, Balance.FLOOR_Y - 125.0 * 1.22), 1, 1.22, 16, true, 0.48, 10, -1)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres",
				Vector2(tx, Balance.FLOOR_Y - 38.0), Vector2.ZERO, Vector2(200, 120), 17.0 * pump_mult, move_name,
				{"scale": 1.70, "additive": true, "delay_frames": 12, "life_frames": 16, "height": &"low", "otg": true, "knockdown": true,
					"tint": Color(1.0, 1.0, 1.0, 0.72), "trail_color": Color(1.0, 0.84, 0.24), "impact_shatter": true})
			AudioManager.play_sfx(&"sfx_thor_mjolnir", -0.8, 0.94)
		else:
			var is_mm := (move_name == &"skill_forward")
			var sp_sc := 1.35 if is_mm else 1.25
			var pl_sc := 1.42 if is_mm else 1.28
			_spawn_visual("res://assets/sprites/fx/dev_hans_spotlight_beam_frames.tres", Vector2(tx, tgt_foot_y - 253.0 * sp_sc), 1, sp_sc, 16, true, 0.26, 0, -1)
			_spawn_visual("res://assets/sprites/fx/dev_hans_olympia_pillar_frames.tres", Vector2(tx, Balance.FLOOR_Y - 125.0 * pl_sc), 1, pl_sc, 17, true, 0.52, 12, -1)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres",
				Vector2(tx, ty), Vector2.ZERO, Vector2(215, 220) if is_mm else Vector2(190, 200),
				(24.0 if is_mm else 18.0) * pump_mult, move_name,
				{"scale": 1.85 if is_mm else 1.70, "additive": true, "delay_frames": 14, "life_frames": 16,
					"launcher": is_mm, "launch_vel": Vector2(dir * 120.0, -900.0), "guard_crush": is_mm, "knockdown": false, "hitstun": 26,
					"tint": Color(1.0, 1.0, 1.0, 0.72), "trail_color": Color(1.0, 0.84, 0.24), "impact_shatter": is_mm})
			AudioManager.play_sfx(&"sfx_thor_mjolnir", -1.2, 1.02 if is_mm else 1.16)
		return

	if id == &"dev_kharl" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		# Blazing KOF '98 Inferno topspin balls & tight paddle-whip arcs (no redundant melee hitbox, no cluttered stacking!)
		attacker.hitbox.deactivate()
		var spin_mult := 1.0 + 0.10 * float(attacker.kharl_topspin_stacks)
		if move_name == &"skill_ground":
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", Vector2(56.0, -104.0), 0.96, 12, false, 6, false, 0, 2)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres",
				hand_pos, Vector2(dir * 1040.0 * spin_mult, 0.0), Vector2(68, 54), 16.0, move_name,
				{"scale": 0.78, "additive": false, "life_frames": 68, "homing_strength": 5.5, "align_vel_rot": true, "tint": Color.WHITE,
					"trail_type": &"fire", "trail_color": Color(1.0, 0.42, 0.14)})
			AudioManager.play_sfx(&"hit_light", 1.5, 1.52)
		elif move_name == &"skill_forward":
			attacker.sim_vel.x = dir * 360.0
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", Vector2(64.0, -100.0), 1.12, 13, false, 6, false, 0, 2)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres",
				hand_pos, Vector2(dir * 1120.0 * spin_mult, 0.0), Vector2(74, 62), 11.0, move_name,
				{"scale": 0.84, "additive": false, "life_frames": 58, "homing_strength": 6.5, "align_vel_rot": true, "triggers_kharl_chain": true,
					"knockdown": false, "hitstun": 32, "tint": Color.WHITE,
					"trail_type": &"fire", "trail_color": Color(1.0, 0.44, 0.14)})
			AudioManager.play_sfx(&"hit_light", 1.8, 1.60)
		elif move_name == &"skill_back":
			attacker.sim_vel = Vector2(-dir * 460.0, -180.0)
			attacker.grounded = false
			attacker.evade_invuln_frames = maxi(attacker.evade_invuln_frames, 10)
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", Vector2(46.0, -112.0), 0.94, 12, false, 6, false, 0, 2)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres",
				hand_pos, Vector2(dir * 520.0, -560.0), Vector2(72, 66), 15.0, move_name,
				{"scale": 0.80, "additive": false, "gravity": 1240.0, "floor_bounces": 1, "align_vel_rot": true, "life_frames": 76,
					"launcher": true, "launch_vel": Vector2(dir * 90.0, -880.0), "tint": Color.WHITE,
					"trail_type": &"fire", "trail_color": Color(1.0, 0.48, 0.16)})
			AudioManager.play_sfx(&"hit_light", 1.2, 1.35)
		elif move_name == &"skill_air":
			var kvel := _aimed_air_vel(attacker, hand_pos, 1080.0 * spin_mult, 360.0)
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", Vector2(50.0, -78.0), 1.04, 12, false, 6, false, 0, 2)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres",
				hand_pos, kvel, Vector2(70, 60), 15.5, move_name,
				{"scale": 0.80, "additive": false, "floor_bounces": 1, "ground_bounce_air": true, "homing_strength": 4.8, "align_vel_rot": true, "life_frames": 74,
					"tint": Color.WHITE, "trail_type": &"fire", "trail_color": Color(1.0, 0.44, 0.14)})
			AudioManager.play_sfx(&"hit_light", 1.5, 1.48)
		elif move_name == &"skill_low":
			_spawn_visual("res://assets/sprites/fx/dev_kharl_court_shock_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 56.0, Balance.FLOOR_Y - 18.0), attacker.facing, 1.02, 14, false)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres",
				Vector2(attacker.sim_pos.x + dir * 48.0, Balance.FLOOR_Y - 26.0), Vector2(dir * 960.0 * spin_mult, 0.0),
				Vector2(72, 46), 14.5, move_name,
				{"scale": 0.76, "additive": false, "height": &"low", "otg": true, "knockdown": true, "align_vel_rot": true, "life_frames": 62,
					"tint": Color.WHITE, "trail_type": &"fire", "trail_color": Color(1.0, 0.38, 0.12)})
			AudioManager.play_sfx(&"hit_light", 1.5, 1.28)
		return

	if id == &"dev_jenny" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		attacker.hitbox.deactivate()
		var alt_r := clampf((Balance.FLOOR_Y - attacker.sim_pos.y) / 260.0, 0.0, 1.0)
		var alt_mult := 1.0 + alt_r * 0.45
		var alt_sc := 1.0 + alt_r * 0.25
		if move_name == &"skill_ground":
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_jenny_sonic_cone_frames.tres", Vector2(56.0, -104.0), 0.96, 12, false, 6, false, 0, 2)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_shuttlecock_frames.tres",
				hand_pos, Vector2(dir * 1140.0, 0.0), Vector2(88, 56), 16.5 * alt_mult, move_name,
				{"scale": 1.18 * alt_sc, "additive": false, "life_frames": 66, "pierces_projectiles": true, "homing_strength": 6.2, "align_vel_rot": true,
					"tint": Color.WHITE, "trail_type": &"frost", "trail_color": Color(0.22, 0.85, 1.0)})
			AudioManager.play_sfx(&"whoosh_special", 1.2, 1.42)
		elif move_name == &"skill_forward":
			attacker.sim_vel = Vector2(dir * 600.0, -310.0)
			attacker.grounded = false
			attacker.armor_active = true
			attacker.hans_armor_hits = maxi(attacker.hans_armor_hits, 1)
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_jenny_sonic_cone_frames.tres", Vector2(58.0, -96.0), 1.18, 14, false, 6, true, 0, 3)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres",
				Vector2(attacker.sim_pos.x + dir * 110.0, Balance.FLOOR_Y - 52.0), Vector2(dir * 320.0, 0.0),
				Vector2(150, 126), 19.0, move_name,
				{"scale": 1.38, "additive": false, "delay_frames": 6, "follow_owner_on_delay": true, "spawn_offset": Vector2(72.0, -68.0), "life_frames": 20, "guard_crush": true, "knockdown": true,
					"tint": Color.WHITE, "trail_type": &"frost", "trail_color": Color(0.22, 0.85, 1.0), "impact_shatter": true})
			AudioManager.play_sfx(&"whoosh_special", 1.5, 1.28)
		elif move_name == &"skill_back":
			attacker.sim_vel = Vector2(-dir * 480.0, -290.0)
			attacker.grounded = false
			attacker.evade_invuln_frames = maxi(attacker.evade_invuln_frames, 10)
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres", Vector2(44.0, -112.0), 0.86, 12, false, 6, false, 0, 2)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_shuttlecock_frames.tres",
				hand_pos + Vector2(dir * 24.0, -18.0), Vector2(dir * 28.0, 0.0), Vector2(88, 82), 15.0, move_name,
				{"scale": 1.16, "additive": false, "life_frames": 150, "hitstun": 26, "knockdown": false, "align_vel_rot": true,
					"tint": Color.WHITE, "trail_type": &"frost", "trail_color": Color(0.22, 0.85, 1.0)})
			AudioManager.play_sfx(&"whoosh_special", 0.5, 1.55)
		elif move_name == &"skill_air":
			var jvel := _aimed_air_vel(attacker, hand_pos, 1240.0, 340.0)
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_jenny_sonic_cone_frames.tres", Vector2(50.0, -76.0), 1.06, 12, false, 6, false, 0, 2)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_shuttlecock_frames.tres",
				hand_pos, jvel, Vector2(92, 66), 18.5 * alt_mult, move_name,
				{"scale": 1.24 * alt_sc, "additive": false, "align_vel_rot": true, "life_frames": 62, "homing_strength": 6.8,
					"ground_bounce_air": true, "knockdown": true, "tint": Color.WHITE, "trail_type": &"frost",
					"trail_color": Color(0.22, 0.85, 1.0), "impact_shatter": true})
			AudioManager.play_sfx(&"whoosh_special", 1.8, 1.48)
		elif move_name == &"skill_low":
			_spawn_visual("res://assets/sprites/fx/dev_jenny_court_grid_frames.tres", Vector2(attacker.sim_pos.x + dir * 74.0, Balance.FLOOR_Y - 26.0), attacker.facing, 1.18, 16, false)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres",
				attacker.sim_pos + Vector2(dir * 78.0, -76.0), Vector2(dir * 120.0, -180.0),
				Vector2(138, 148), 16.0, move_name,
				{"scale": 1.32, "additive": false, "life_frames": 18, "launcher": true, "otg": true,
					"launch_vel": Vector2(dir * 115.0, -960.0), "tint": Color.WHITE,
					"trail_type": &"frost", "trail_color": Color(0.22, 0.85, 1.0)})
			AudioManager.play_sfx(&"whoosh_special", 1.0, 1.50)
		return

	if id == &"dev_kei" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		var is_m := attacker.kei_monster_frames > 0
		var dmg := 25.0 if is_m else 18.0
		CombatVfx.spawn_shockwave_ring(effects, hand_pos, Color(0.55, 0.03, 0.06), 175.0 if is_m else 125.0, 0.24, 1.0, 10.0)
		CombatVfx.spawn_lightning_arc(effects, hand_pos, hand_pos + Vector2(dir * 135.0, -38.0), Color(0.72, 0.10, 0.14), 0.20, 6.0, 2)
		camera_rig.add_shake(0.55 if is_m else 0.34)
		AudioManager.play_sfx(&"sfx_kei_blast", -2.8 if is_m else -3.8, 0.86 if is_m else 1.0)
		if move_name == &"skill_ground":
			# LONG-RANGE CRIMSON NITRO SHOT: clean combo-starter hitstun (no wild knockback!) so you can dash in & combo!
			var shots := 2 if is_m else 1
			for s in shots:
				var vy := (float(s) - 0.5) * 90.0 if is_m else 0.0
				_spawn_travel(attacker, "res://assets/sprites/fx/kei_barrage_fx_frames.tres",
					hand_pos + Vector2(dir * 18.0, float(s) * -12.0), Vector2(dir * 1160.0, vy),
					Vector2(130, 118) * (1.20 if is_m else 1.0), dmg, move_name,
					{"scale": 1.22 if is_m else 0.96, "additive": false, "life_frames": 62, "homing_strength": 4.5, "launcher": false,
						"knockdown": false, "hitstun": 22, "tint": Color.WHITE,
						"trail_type": &"fire", "trail_color": Color(0.55, 0.03, 0.06), "impact_shatter": false})
		elif move_name == &"skill_low":
			# DEDICATED AIR-COMBO LAUNCHER: crisp vertical crimson pillars that pop foes straight up right in front of Kei!
			var pillars := 4 if is_m else 3
			CombatVfx.spawn_ground_shatter(effects, floor_front, Color(0.55, 0.03, 0.06), 1.35 if is_m else 1.0)
			for k in pillars:
				var px := clampf(attacker.sim_pos.x + dir * (105.0 + float(k) * 145.0), 80.0, stage.arena_width - 80.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/kei_ground_eruption_frames.tres",
					Vector2(px, Balance.FLOOR_Y - 42.0), Vector2.ZERO, Vector2(145, 195),
					dmg * 0.72, move_name,
					{"scale": 1.55 if is_m else 1.25, "additive": false, "delay_frames": k * 5, "life_frames": 20,
						"launcher": true, "launch_vel": Vector2(dir * 115.0, -850.0), "tint": Color.WHITE,
						"trail_type": &"fire", "trail_color": Color(0.55, 0.03, 0.06), "impact_shatter": true})
		elif move_name == &"skill_forward":
			# NITRO JET-BLITZ: explosive crimson rocket-lunge finisher with controlled knockback!
			attacker.sim_vel = Vector2(dir * (920.0 if is_m else 760.0), -170.0)
			attacker.grounded = false
			_spawn_visual("res://assets/sprites/fx/kei_explosion_frames.tres", attacker.sim_pos + Vector2(-dir * 40.0, -88.0), attacker.facing, 1.05 if is_m else 0.85, 14, false, 0.74)
			_spawn_travel(attacker, "res://assets/sprites/fx/kei_explosion_frames.tres",
				hand_pos + Vector2(dir * 26.0, 0), Vector2(dir * 940.0, 0.0), Vector2(165, 155) * (1.20 if is_m else 1.0),
				dmg, move_name,
				{"scale": 1.50 if is_m else 1.18, "additive": false, "life_frames": 26, "launcher": true, "knockdown": false,
					"launch_vel": Vector2(dir * 240.0, -760.0), "tint": Color.WHITE,
					"trail_type": &"fire", "trail_color": Color(0.55, 0.03, 0.06), "impact_shatter": true})
		elif move_name == &"skill_back":
			# BACKBLAST RECOIL SHOT: rockets Kei backward while firing a clean hitstun crimson orb!
			attacker.sim_vel = Vector2(-dir * (880.0 if is_m else 760.0), -340.0)
			attacker.grounded = false
			attacker.evade_invuln_frames = maxi(attacker.evade_invuln_frames, 10)
			_spawn_visual("res://assets/sprites/fx/kei_hit_sparks_frames.tres", hand_pos, attacker.facing, 1.15, 12, false, 0.76)
			_spawn_travel(attacker, "res://assets/sprites/fx/kei_barrage_fx_frames.tres",
				hand_pos, Vector2(dir * 1120.0, 0.0), Vector2(130, 118), dmg * 0.9, move_name,
				{"scale": 1.35 if is_m else 1.05, "additive": false, "life_frames": 56, "homing_strength": 4.5, "launcher": false,
					"knockdown": false, "hitstun": 20, "tint": Color.WHITE,
					"trail_type": &"fire", "trail_color": Color(0.55, 0.03, 0.06), "impact_shatter": false})
		elif move_name == &"skill_air":
			# METEOR NITRO DIVE: smart range-tracking crimson air fireball (extends air combos cleanly!)
			attacker.sim_vel.y = minf(attacker.sim_vel.y, -190.0)
			var k_air_vel := _aimed_air_vel(attacker, hand_pos, 1140.0 if is_m else 1040.0, 320.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/kei_barrage_fx_frames.tres",
				hand_pos, k_air_vel, Vector2(145, 145), dmg, move_name,
				{"scale": 1.35 if is_m else 1.08, "additive": false, "life_frames": 68, "homing_strength": 5.2, "launcher": false,
					"knockdown": false, "hitstun": 22, "tint": Color.WHITE,
					"trail_type": &"fire", "trail_color": Color(0.55, 0.03, 0.06), "impact_shatter": true})
		return

	if id == &"dev_king" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		if move_name == &"skill_ground":
			# 4-Hit Speed Jab Flurry: pure close-range glove strikes (no runaway projectile reach!)
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 240.0
			for i in 4:
				var sy := -108.0 + float(i % 2) * 18.0
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_king_glove_burst_frames.tres",
					attacker.sim_pos + Vector2(dir * 46.0, sy), Vector2(dir * 90.0, 0.0),
					Vector2(82, 84), 5.5, move_name,
					{"scale": 1.05, "additive": false, "follow_owner_on_delay": true, "spawn_offset": Vector2(46.0, sy),
						"delay_frames": i * 4, "life_frames": 6, "knockdown": false, "hitstun": 24,
						"tint": Color.WHITE, "trail_color": Color(0.90, 0.18, 0.18)})
			AudioManager.play_sfx(&"hit_heavy", 0.6, 1.24)
		elif move_name == &"skill_forward":
			# Rising Uppercut: true melee fist hitbox + owner-locked fire tornado rising WITH King!
			attacker.sim_vel = Vector2(dir * 520.0, -490.0)
			attacker.grounded = false
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_king_uppercut_fx_frames.tres",
				Vector2(28.0, -96.0), 1.38, 16, false, 5, true, 0, 4)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
			AudioManager.play_sfx(&"hit_heavy", 1.6, 1.15)
		elif move_name == &"skill_back":
			# Bob-Weave Slip Counter: backstep evade -> tight glove-range counter punch (no ghost 260px hitbox!)
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = -dir * 420.0
			attacker.evade_invuln_frames = maxi(attacker.evade_invuln_frames, 12)
			attacker._reduce_skill_cooldowns(30)
			attacker.add_meter(5.0)
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_king_slip_counter_fx_frames.tres",
				Vector2(18.0, -96.0), 1.24, 14, false, 5, true, 0, 4)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_king_slip_counter_fx_frames.tres",
				attacker.sim_pos + Vector2(dir * 48.0, -100.0), Vector2(dir * 120.0, 0.0),
				Vector2(86, 84), 17.5, move_name,
				{"scale": 1.18, "additive": false, "follow_owner_on_delay": true, "spawn_offset": Vector2(48.0, -100.0),
					"delay_frames": 7, "life_frames": 7, "knockdown": false, "hitstun": 28,
					"tint": Color.WHITE, "trail_color": Color(1.0, 0.80, 0.24)})
			AudioManager.play_sfx(&"whoosh_special", 1.2, 1.32)
		elif move_name == &"skill_air":
			# Diving Hammer Fist: true melee dive hitbox + owner-tracked impact burst!
			attacker.sim_vel = Vector2(dir * 260.0, 520.0)
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_king_hammer_impact_fx_frames.tres",
				Vector2(24.0, -68.0), 1.26, 14, false, 5, true, 0, 4)
			AudioManager.play_sfx(&"hit_heavy", 1.5, 1.02)
		elif move_name == &"skill_low":
			# Low Liver Blow: true melee low launcher hitbox + crisp impact burst at the glove!
			_spawn_visual("res://assets/sprites/fx/dev_king_hammer_impact_fx_frames.tres",
				attacker.sim_pos + Vector2(dir * 52.0, -56.0), attacker.facing, 1.15, 12, false)
			CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 10)
			AudioManager.play_sfx(&"hit_heavy", 1.8, 0.90)
		return

	# ==================== EXPANSION 6 CHAMPIONS: FULL 5-DIRECTIONAL SKILL KITS ====================
	if id == &"magellan" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		if move_name == &"skill_ground":
			# Flintlock Shot: crisp brass-gold flintlock shot (Batch 1/2 clean level)
			var muzzle := attacker.sim_pos + Vector2(dir * 54.0, -98.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/magellan_flintlock_gold_fx_frames.tres",
				muzzle, Vector2(dir * 1060.0, 0.0), Vector2(114, 58), 12.5, move_name,
				{"scale": 1.42, "additive": true, "life_frames": 46, "trail_type": &"fire", "trail_color": Color(1.0, 0.78, 0.26)})
			AudioManager.play_sfx(&"sfx_magellan_flintlock", -2.0, 1.0)
		elif move_name == &"skill_forward":
			# Rapier Blitz: blazing triple silver-gold fencing thrust streaks!
			_spawn_visual("res://assets/sprites/fx/magellan_rapier_blitz_fx_frames.tres", hand_pos + Vector2(dir * 36.0, 0.0), attacker.facing, 1.55, 16)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 10)
			AudioManager.play_sfx(&"whoosh_special", -2.0, 1.24)
		elif move_name == &"skill_back":
			# Back-Hop Pistol: crisp retreating flintlock peel shot!
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, -attacker.facing, 10)
			_spawn_travel(attacker, "res://assets/sprites/fx/magellan_flintlock_gold_fx_frames.tres",
				attacker.sim_pos + Vector2(dir * 46.0, -94.0), Vector2(dir * 980.0, 0.0), Vector2(110, 58), 11.5, move_name,
				{"scale": 1.42, "additive": true, "life_frames": 42, "trail_type": &"fire", "trail_color": Color(1.0, 0.78, 0.26)})
			AudioManager.play_sfx(&"sfx_magellan_flintlock", -2.5, 1.08)
		elif move_name == &"skill_air":
			# Crow's Nest Volley: hops back in mid-air firing a 2-shot aimed diagonal brass flintlock volley!
			attacker.sim_vel.y = minf(attacker.sim_vel.y, -190.0)
			attacker.sim_vel.x = -dir * 180.0
			var muzzle := attacker.sim_pos + Vector2(dir * 46.0, -86.0)
			var mvel := _aimed_air_vel(attacker, muzzle, 1120.0, 260.0)
			var mdeg := rad_to_deg(atan2(mvel.y, absf(mvel.x)))
			for b in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/magellan_flintlock_gold_fx_frames.tres",
					muzzle + Vector2(0.0, float(b) * 10.0), mvel, Vector2(110, 58), 6.8, move_name,
					{"scale": 1.38, "additive": true, "delay_frames": b * 5, "rotation_deg": mdeg, "life_frames": 48,
						"knockdown": false, "hitstun": 19, "trail_type": &"fire", "trail_color": Color(1.0, 0.78, 0.26)})
			AudioManager.play_sfx(&"sfx_magellan_flintlock", -2.0, 1.12)
		else:
			# Deck Sweep: sleek floor-skimming gilded rapier crescent sweep!
			_spawn_visual("res://assets/sprites/fx/magellan_deck_sweep_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 68.0, Balance.FLOOR_Y - 56.0), attacker.facing, 1.58, 16)
			CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 10)
			AudioManager.play_sfx(&"sfx_magellan_flintlock", -3.5, 0.92)
		return

	if id == &"genghis_khan" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		if move_name == &"skill_ground":
			# Steppe Bow Shot: clean Mongol war-bow arrow!
			_spawn_travel(attacker, "res://assets/sprites/fx/exp_genghis_arrows_frames.tres",
				hand_pos, Vector2(dir * 1060.0, 0.0), Vector2(112, 58), 12.5, move_name,
				{"scale": 1.48, "additive": true, "life_frames": 50, "trail_type": &"fire", "trail_color": Color(1.0, 0.56, 0.18)})
			AudioManager.play_sfx(&"sfx_genghis_bow", -2.0, 1.0)
		elif move_name == &"skill_forward":
			# Armored Saber Cleave: crisp crimson-bronze curved saber rush!
			_spawn_visual("res://assets/sprites/fx/genghis_saber_cleave_fx_frames.tres", hand_pos + Vector2(dir * 28.0, 0.0), attacker.facing, 1.52, 16)
			CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(1.0, 0.44, 0.18), 126.0, -1.55, 1.45, 20.0, 0.22)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 10)
			AudioManager.play_sfx(&"sfx_genghis_horde", -3.0, 1.12)
		elif move_name == &"skill_back":
			# Parthian Back-Hop Arrow: clean retreating bow shot!
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, -attacker.facing, 10)
			_spawn_travel(attacker, "res://assets/sprites/fx/exp_genghis_arrows_frames.tres",
				attacker.sim_pos + Vector2(dir * 42.0, -96.0), Vector2(dir * 980.0, 0.0), Vector2(110, 58), 11.5, move_name,
				{"scale": 1.42, "additive": true, "life_frames": 48, "trail_type": &"fire", "trail_color": Color(1.0, 0.56, 0.18)})
			AudioManager.play_sfx(&"sfx_genghis_bow", -2.5, 1.08)
		elif move_name == &"skill_air":
			# Hawk Arrow: clean angled Mongol bow shot!
			var muzzle := attacker.sim_pos + Vector2(dir * 52.0, -90.0)
			var avel := _aimed_air_vel(attacker, muzzle, 1080.0, 260.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/exp_genghis_arrows_frames.tres",
				muzzle, avel, Vector2(112, 60), 12.0, move_name,
				{"scale": 1.42, "additive": true, "rotation_deg": rad_to_deg(atan2(avel.y, absf(avel.x))), "life_frames": 52, "trail_type": &"fire", "trail_color": Color(1.0, 0.56, 0.18)})
			AudioManager.play_sfx(&"sfx_genghis_bow", -2.0, 1.14)
		else:
			# Low Saber Sweep: clean curved crimson-bronze low slash!
			_spawn_visual("res://assets/sprites/fx/genghis_saber_cleave_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 68.0, Balance.FLOOR_Y - 52.0), attacker.facing, 1.42, 16)
			CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 10)
			AudioManager.play_sfx(&"sfx_genghis_horde", -3.5, 1.24)
		return

	if id == &"sun_tzu" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		if move_name == &"skill_ground":
			# Jade Fan Gust: sleek emerald-jade war-fan wave that disperses enemy light projectiles!
			_spawn_travel(attacker, "res://assets/sprites/fx/suntzu_jade_fan_fx_frames.tres",
				hand_pos + Vector2(dir * 18.0, 0.0), Vector2(dir * 820.0, 0.0), Vector2(116, 120), 13.5, move_name,
				{"scale": 1.54, "additive": true, "life_frames": 56, "pierces_projectiles": true, "trail_type": &"slash", "trail_color": Color(0.28, 0.96, 0.66)})
			AudioManager.play_sfx(&"sfx_suntzu_fan", -2.0, 1.0)
		elif move_name == &"skill_forward":
			# Gliding Jian Thrust: crisp emerald-jade sword pierce + Guard-Crush ring!
			CombatVfx.spawn_spear_thrust(effects, hand_pos, attacker.facing, Color(0.28, 0.96, 0.66), 228.0, 0.22, 0.0, 1.24)
			CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 34.0, 0.0), Color(1.0, 0.68, 0.22), 128.0, 0.22, 1.0, 8.0)
			AudioManager.play_sfx(&"sfx_suntzu_fan", -2.0, 1.14)
		elif move_name == &"skill_back":
			# Empty Fort Counter: clean subtle jade-ink ripple!
			_spawn_visual("res://assets/sprites/fx/suntzu_jade_fan_fx_frames.tres", attacker.sim_pos + Vector2(dir * 18.0, -98.0), attacker.facing, 1.42, 20)
			AudioManager.play_sfx(&"sfx_suntzu_seal", -3.0, 1.12)
		elif move_name == &"skill_air":
			# Crane Fan Gale: brief hover firing an aimed diagonal emerald jade wind wave (pierces projectiles & hits overhead!)
			attacker.sim_vel.y = minf(attacker.sim_vel.y, -180.0)
			var muzzle := attacker.sim_pos + Vector2(dir * 34.0, -84.0)
			var svel := _aimed_air_vel(attacker, muzzle, 960.0, 260.0)
			var sdeg := rad_to_deg(atan2(svel.y, absf(svel.x)))
			_spawn_travel(attacker, "res://assets/sprites/fx/suntzu_jade_fan_fx_frames.tres",
				muzzle, svel, Vector2(114, 96), 13.0, move_name,
				{"height": &"overhead", "pierces_projectiles": true, "scale": 1.48, "additive": true, "rotation_deg": sdeg,
					"life_frames": 46, "trail_type": &"slash", "trail_color": Color(0.28, 0.96, 0.66)})
			AudioManager.play_sfx(&"sfx_suntzu_fan", -2.0, 1.08)
		else:
			# Low Jade Seal: tactical mid-range ground eruption that catches footsies into a launcher!
			var opp := fighter2 if attacker == fighter1 else fighter1
			var seal_dx := dir * 140.0
			if opp != null and signf(opp.sim_pos.x - attacker.sim_pos.x) == dir:
				seal_dx = dir * clampf(absf(opp.sim_pos.x - attacker.sim_pos.x), 92.0, 270.0)
			var sx := clampf(attacker.sim_pos.x + seal_dx, 72.0, stage.arena_width - 72.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/suntzu_jade_seal_fx_frames.tres",
				Vector2(sx, Balance.FLOOR_Y - 58.0), Vector2.ZERO, Vector2(154, 118), 14.5, move_name,
				{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(95.0, -940.0), "scale": 1.36, "additive": false, "life_frames": 22, "trail_type": &"slash", "trail_color": Color(0.28, 0.96, 0.66)})
			AudioManager.play_sfx(&"sfx_suntzu_seal", -2.0, 0.98)
		return

	if id == &"jack_the_ripper" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		if move_name == &"skill_ground":
			# Throwing Scalpel: sleek twin silver-crimson blades!
			AudioManager.play_sfx(&"sfx_jack_blade", -2.0, 1.08)
			for b in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/exp_jack_scalpels_frames.tres",
					hand_pos + Vector2(dir * 18.0, -8.0 + float(b) * 16.0), Vector2(dir * 880.0, 0.0), Vector2(104, 56), 6.2, move_name,
					{"scale": 1.38, "additive": true, "delay_frames": b * 5, "life_frames": 26, "knockdown": false, "hitstun": 17, "trail_type": &"slash", "trail_color": Color(0.95, 0.16, 0.22)})
		elif move_name == &"skill_forward":
			# Shadow-Blink Cross-Up: crisp crimson X-carve!
			_spawn_visual("res://assets/sprites/fx/jack_crimson_blade_fx_frames.tres", attacker.sim_pos + Vector2(dir * 26.0, -96.0), attacker.facing, 1.50, 16)
			CombatVfx.spawn_slash_arc(effects, attacker.sim_pos + Vector2(dir * 20.0, -96.0), attacker.facing, Color(0.95, 0.16, 0.22), 120.0, -1.5, 1.4, 18.0, 0.20)
			AudioManager.play_sfx(&"sfx_jack_mist", -2.0, 1.06)
		elif move_name == &"skill_back":
			# Phantom Mist Trap: vanishes backward leaving a 1.9s Whitechapel crimson fog & scalpel snare that pops up rushers!
			var tx := clampf(attacker.sim_pos.x + dir * 64.0, 72.0, stage.arena_width - 72.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/exp_jack_mist_frames.tres",
				Vector2(tx, Balance.FLOOR_Y - 76.0), Vector2.ZERO, Vector2(118, 118), 12.5, move_name,
				{"scale": 1.46, "additive": true, "life_frames": 115, "knockdown": false, "launcher": true,
					"launch_vel": Vector2(dir * 80.0, -820.0), "hitstun": 28,
					"trail_type": &"slash", "trail_color": Color(0.95, 0.16, 0.22)})
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, -attacker.facing, 10, Color(0.55, 0.12, 0.16, 0.80))
			AudioManager.play_sfx(&"sfx_jack_mist", -2.5, 1.15)
		elif move_name == &"skill_air":
			# Rooftop Plunge: crisp downward crimson cross-cut!
			_spawn_visual("res://assets/sprites/fx/jack_crimson_blade_fx_frames.tres", attacker.sim_pos + Vector2(dir * 26.0, -72.0), attacker.facing, 1.45, 16)
			CombatVfx.spawn_slash_arc(effects, attacker.sim_pos + Vector2(dir * 22.0, -78.0), attacker.facing, Color(0.95, 0.16, 0.22), 116.0, -1.75, 1.25, 18.0, 0.20)
			AudioManager.play_sfx(&"sfx_jack_blade", -2.0, 0.96)
		else:
			# Low Gutter Slide: blazing sliding low crimson blade carve that scoops & launches!
			attacker.sim_vel.x = dir * 640.0
			_spawn_travel(attacker, "res://assets/sprites/fx/jack_crimson_blade_fx_frames.tres",
				Vector2(attacker.sim_pos.x + dir * 56.0, Balance.FLOOR_Y - 44.0), Vector2(dir * 520.0, 0.0),
				Vector2(142, 76), 13.5, move_name,
				{"scale": 1.48, "additive": true, "life_frames": 14, "height": &"low", "otg": true,
					"launcher": true, "launch_vel": Vector2(dir * 95.0, -860.0), "hitstun": 36,
					"trail_type": &"slash", "trail_color": Color(0.95, 0.16, 0.22)})
			CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 12)
			AudioManager.play_sfx(&"sfx_jack_blade", -2.0, 0.92)
		return

	if id == &"wojtek" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		var w_col := Color(0.96, 0.74, 0.24)
		if move_name == &"skill_ground":
			if attacker.wojtek_shells > 0:
				# 100-lb Howitzer Lob: deactivate melee box so only the shell hits (no double/Bluetooth hit!)
				attacker.hitbox.deactivate()
				attacker.wojtek_shells -= 1
				attacker.wojtek_shells_changed.emit(attacker, attacker.wojtek_shells, Fighter.WOJTEK_MAX_SHELLS, attacker._wojtek_morale_frames > 0)
				AudioManager.play_sfx(&"whoosh_special", -1.5, 0.78)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 20.0, -14.0), w_col, 88.0, 0.18, 0.85, 6.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/wojtek_shell_proj_fx_frames.tres",
					hand_pos + Vector2(dir * 34.0, -22.0), Vector2(dir * 540.0, -370.0), Vector2(66, 54), 13.5, move_name,
					{"gravity": 1020.0, "scale": 0.92, "additive": false, "life_frames": 48, "otg": true,
						"align_vel_rot": true, "knockdown": false, "hitstun": 24, "impact_shatter": true,
						"detonate_fx": "res://assets/sprites/fx/wojtek_artillery_blast_fx_frames.tres",
						"detonate_scale": 1.62, "detonate_sfx": &"sfx_wojtek_artillery",
						"trail_type": &"fire", "trail_color": w_col})
			else:
				# Out of shells -> heavy Bear Shoulder Tackle + prompt to Resupply!
				attacker.sim_vel.x = dir * 480.0
				_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 30.0, -6.0), attacker.facing, 1.35, 14, false)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
				AudioManager.play_sfx(&"hit_blunt_heavy", -1.5, 0.88)
				attacker.move_executed.emit(attacker, "NO SHELLS! [↓+U+I]")
		elif move_name == &"skill_forward":
			# Ursine Maul Rush: armored grizzly rush tearing through projectiles with twin blazing claw arcs!
			_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 42.0, -8.0), attacker.facing, 1.72, 16, false)
			CombatVfx.spawn_slash_arc(effects, hand_pos + Vector2(dir * 20.0, -6.0), attacker.facing, Color(1.0, 0.72, 0.22), 144.0, -1.6, 1.5, 22.0, 0.24)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 16)
			AudioManager.play_sfx(&"hit_heavy", -1.5, 0.82)
			camera_rig.add_shake(0.28)
		elif move_name == &"skill_back":
			if attacker.wojtek_shells > 0:
				# Flak Shell Upper-Toss: deactivate melee box so only the anti-air shell hits!
				attacker.hitbox.deactivate()
				attacker.wojtek_shells -= 1
				attacker.wojtek_shells_changed.emit(attacker, attacker.wojtek_shells, Fighter.WOJTEK_MAX_SHELLS, attacker._wojtek_morale_frames > 0)
				AudioManager.play_sfx(&"whoosh_special", -1.5, 0.92)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, -attacker.facing, 10)
				_spawn_travel(attacker, "res://assets/sprites/fx/wojtek_shell_proj_fx_frames.tres",
					hand_pos + Vector2(dir * 26.0, -34.0), Vector2(dir * 430.0, -590.0), Vector2(66, 58), 12.5, move_name,
					{"gravity": 940.0, "scale": 0.88, "additive": false, "life_frames": 44,
						"align_vel_rot": true, "launcher": true, "launch_vel": Vector2(dir * 120.0, -820.0), "hitstun": 26,
						"detonate_fx": "res://assets/sprites/fx/wojtek_artillery_blast_fx_frames.tres",
						"detonate_scale": 1.48, "detonate_sfx": &"sfx_wojtek_artillery",
						"trail_type": &"fire", "trail_color": w_col})
			else:
				# Out of shells -> Rising Anti-Air Bear Claw!
				_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", hand_pos + Vector2(dir * 26.0, -38.0), attacker.facing, 1.45, 14, false)
				CombatVfx.spawn_slash_arc(effects, hand_pos + Vector2(dir * 18.0, -28.0), attacker.facing, w_col, 128.0, -2.0, 0.5, 18.0, 0.22)
				AudioManager.play_sfx(&"whoosh_special", -1.5, 1.05)
		elif move_name == &"skill_air":
			# Cannonball Barrage Drop: meteor bear slam with crater shockwave + claw burst (hits OTG)!
			_spawn_visual("res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres", attacker.sim_pos + Vector2(dir * 22.0, -64.0), attacker.facing, 1.65, 16, false)
			CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0.0, -58.0), w_col, 148.0, 0.26, 0.9, 9.0)
			CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x + dir * 24.0, Balance.FLOOR_Y), w_col, 1.20)
			AudioManager.play_sfx(&"knockdown", -1.0, 0.85)
			camera_rig.add_shake(0.32)
		else:
			# 22nd Supply Resupply: crate-drop shockwave right at Wojtek's feet + golden morale aura + +2 Shells!
			CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x + dir * 32.0, Balance.FLOOR_Y), w_col, 1.05)
			CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0.0, -86.0), w_col, 164.0, 0.30, 0.95, 10.0)
			CombatVfx.spawn_radial_burst(effects, attacker.sim_pos + Vector2(0.0, -90.0), Color(1.0, 0.88, 0.42), 16, 360.0, 0.26)
			AudioManager.play_sfx(&"parry_clang", -2.0, 0.82)
			camera_rig.add_shake(0.22)
		return

	if id == &"joan_of_arc" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		if move_name == &"skill_ground":
			# Radiant Blade Arc: sleek pure silver-steel & holy gold crescent (Batch 1/2 clean level!)
			CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(1.0, 0.90, 0.48), 118.0, -1.4, 1.3, 18.0, 0.20)
			_spawn_travel(attacker, "res://assets/sprites/fx/joan_radiant_blade_fx_frames.tres",
				hand_pos + Vector2(dir * 22.0, 0.0), Vector2(dir * 660.0, 0.0), Vector2(108, 116), 12.5, move_name,
				{"scale": 1.48, "additive": true, "life_frames": 40, "trail_type": &"slash", "trail_color": Color(1.0, 0.88, 0.42)})
			AudioManager.play_sfx(&"sfx_joan_radiance", -2.0, 1.0)
		elif move_name == &"skill_forward":
			# Armored Banner Charge: sleek pure silver-gold lance charge shock cone!
			_spawn_visual("res://assets/sprites/fx/joan_holy_lance_charge_fx_frames.tres", hand_pos + Vector2(dir * 36.0, 0.0), attacker.facing, 1.58, 16)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 10)
			AudioManager.play_sfx(&"sfx_joan_banner", -2.5, 1.08)
		elif move_name == &"skill_back":
			# Guard Riposte: crisp silver-gold crescent riposte!
			_spawn_visual("res://assets/sprites/fx/joan_sanctified_sweep_fx_frames.tres", attacker.sim_pos + Vector2(dir * 28.0, -88.0), attacker.facing, 1.48, 16)
			CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(dir * 24.0, -96.0), Color(1.0, 0.90, 0.48), 122.0, 0.22, 0.85, 8.0)
			AudioManager.play_sfx(&"sfx_joan_radiance", -2.5, 1.14)
		elif move_name == &"skill_air":
			# Divine Plunge: radiant silver-gold lance dive + holy ground radiance shockwave on impact!
			_spawn_visual("res://assets/sprites/fx/joan_holy_lance_charge_fx_frames.tres", attacker.sim_pos + Vector2(dir * 34.0, -70.0), attacker.facing, 1.52, 16)
			var jx := clampf(attacker.sim_pos.x + dir * 72.0, 72.0, stage.arena_width - 72.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/joan_sanctified_sweep_fx_frames.tres",
				Vector2(jx, Balance.FLOOR_Y - 62.0), Vector2.ZERO, Vector2(168, 118), 13.0, move_name,
				{"height": &"overhead", "delay_frames": 5, "knockdown": false, "launcher": true, "launch_vel": Vector2(dir * 95.0, -840.0),
					"scale": 1.54, "additive": true, "life_frames": 16, "impact_shatter": true,
					"trail_type": &"slash", "trail_color": Color(1.0, 0.90, 0.48)})
			AudioManager.play_sfx(&"sfx_joan_radiance", -2.0, 1.06)
		else:
			# Low Banner Sweep: sleek floor-skimming silver-gold crescent lance sweep!
			_spawn_visual("res://assets/sprites/fx/joan_sanctified_sweep_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 70.0, Balance.FLOOR_Y - 56.0), attacker.facing, 1.58, 16)
			CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 10)
			AudioManager.play_sfx(&"sfx_joan_banner", -3.0, 1.16)
		return

	if id == &"poseidon" and move_name in [&"skill_ground", &"skill_forward", &"skill_back", &"skill_air", &"skill_low"]:
		if move_name == &"skill_ground":
			# Trident Surge: clean deep-sapphire trident wave!
			_spawn_travel(attacker, "res://assets/sprites/fx/poseidon_trident_surge_fx_frames.tres",
				hand_pos + Vector2(dir * 24.0, 0.0), Vector2(dir * 740.0, 0.0), Vector2(118, 122), 14.5, move_name,
				{"scale": 1.56, "additive": true, "life_frames": 52, "trail_type": &"slash", "trail_color": Color(0.18, 0.86, 0.98)})
			AudioManager.play_sfx(&"sfx_poseidon_wave", -2.0, 1.0)
		elif move_name == &"skill_forward":
			# Armored Undertow Rush: crisp aquamarine trident lunge + Guard-Crush ring!
			_spawn_visual("res://assets/sprites/fx/poseidon_trident_surge_fx_frames.tres", hand_pos + Vector2(dir * 30.0, 0.0), attacker.facing, 1.58, 16)
			CombatVfx.spawn_spear_thrust(effects, hand_pos, attacker.facing, Color(0.18, 0.86, 0.98), 240.0, 0.24, 0.0, 1.32)
			CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 38.0, 0.0), Color(0.28, 0.92, 1.0), 142.0, 0.24, 1.0, 9.0)
			AudioManager.play_sfx(&"sfx_poseidon_wave", -2.0, 1.12)
		elif move_name == &"skill_back":
			# Whirlpool Retreat: clean 2.0s stationary spinning ocean whirlpool!
			var wx := clampf(attacker.sim_pos.x + dir * 94.0, 72.0, stage.arena_width - 72.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/exp_poseidon_whirlpool_frames.tres",
				Vector2(wx, Balance.FLOOR_Y - 68.0), Vector2.ZERO, Vector2(118, 118), 13.0, move_name,
				{"gravity": 0.0, "scale": 1.48, "spin_dps": 720.0, "additive": true, "life_frames": 120, "hitstun": 22, "trail_type": &"slash", "trail_color": Color(0.18, 0.86, 0.98)})
			AudioManager.play_sfx(&"sfx_poseidon_kraken", -3.0, 1.16)
		elif move_name == &"skill_air":
			# Maelstrom Drop: diving trident plunge unleashing an abyssal tidal splash shockwave at landing!
			_spawn_visual("res://assets/sprites/fx/poseidon_trident_surge_fx_frames.tres", attacker.sim_pos + Vector2(dir * 28.0, -72.0), attacker.facing, 1.55, 16)
			var px_d := clampf(attacker.sim_pos.x + dir * 74.0, 72.0, stage.arena_width - 72.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/exp_poseidon_whirlpool_frames.tres",
				Vector2(px_d, Balance.FLOOR_Y - 68.0), Vector2.ZERO, Vector2(178, 126), 14.0, move_name,
				{"height": &"overhead", "delay_frames": 5, "knockdown": false, "launcher": true, "launch_vel": Vector2(dir * 100.0, -880.0),
					"scale": 1.56, "spin_dps": 720.0, "additive": true, "life_frames": 18, "impact_shatter": true,
					"trail_type": &"slash", "trail_color": Color(0.18, 0.86, 0.98)})
			AudioManager.play_sfx(&"sfx_poseidon_wave", -2.0, 0.92)
		else:
			# Kraken Eruption: clean floor-anchored abyssal tentacle launcher!
			var px := clampf(attacker.sim_pos.x + dir * 112.0, 72.0, stage.arena_width - 72.0)
			CombatVfx.spawn_ground_shatter(effects, Vector2(px, Balance.FLOOR_Y), Color(0.18, 0.86, 0.98), 1.15)
			_spawn_travel(attacker, "res://assets/sprites/fx/exp_poseidon_kraken_frames.tres",
				Vector2(px, Balance.FLOOR_Y - 94.0), Vector2.ZERO, Vector2(148, 132), 15.0, move_name,
				{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(115.0, -960.0), "scale": 1.52, "additive": false, "life_frames": 22, "trail_type": &"slash", "trail_color": Color(0.18, 0.86, 0.98)})
			AudioManager.play_sfx(&"sfx_poseidon_kraken", -2.0, 1.0)
		return

	# ==================== FORWARD SKILLS (Forward + F+G: Blitz / Breaker / Vault!) ====================
	if move_name == &"skill_forward":
		match id:
			&"zeus":
				# Lightning Blink-Strike: flashes forward in golden electricity with sky spark!
				CombatVfx.spawn_lightning_arc(effects, attacker.sim_pos + Vector2(-dir * 120.0, -96), hand_pos + Vector2(dir * 60, 0), Color(1.0, 0.94, 0.35), 0.26, 9.0, 3)
				_spawn_visual("res://assets/sprites/fx/zeus_lightning_burst_frames.tres", hand_pos, attacker.facing, 1.85, 20)
				AudioManager.play_sfx(&"thunder", -2.0)
			&"simo_hayha":
				# ARCTIC PIERCER: braced sniper slide firing an armor-piercing Guard-Crush frost-gold round that pierces projectiles!
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 14, Color(0.88, 0.96, 1.0, 0.9))
				var muzzle := attacker.sim_pos + Vector2(dir * 62.0, -96.0)
				_spawn_visual("res://assets/sprites/fx/simo_muzzle_flash_frames.tres", attacker.sim_pos + Vector2(dir * 86.0, -98.0), attacker.facing, 1.65, 12)
				CombatVfx.spawn_sniper_beam(effects, muzzle, muzzle + Vector2(dir * 620.0, 0), Color(1.0, 0.86, 0.42), 0.22, 9.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/simo_arctic_piercer_fx_frames.tres",
					muzzle, Vector2(dir * 1380.0, 0.0), Vector2(138, 60), 13.0, &"skill_forward",
					{"scale": 1.48, "additive": true, "pierces_projectiles": true, "guard_crush": true, "hits_otg": true, "life_frames": 56, "meter_gain": 7.0, "hitstun": 24, "trail_type": &"frost", "trail_color": Color(1.0, 0.86, 0.42)})
				AudioManager.play_sfx(&"rifle")
			&"crazy_horse":
				# Spirit Cross-Up Dash: ochre-gold prairie wind vortex cross-up!
				_spawn_visual("res://assets/sprites/fx/crazyhorse_gale_dash_fx_frames.tres", attacker.sim_pos + Vector2(dir * 28, -96), attacker.facing, 1.62, 18)
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0, -96), Color(0.98, 0.82, 0.36), 140.0, 0.22, 0.85, 8.0)
			&"nai_khanom_tom":
				# Armored Flying Knee: 1-hit Armor + Wall-Bounce fiery knee surge!
				_spawn_visual("res://assets/sprites/fx/tom_knee_flame_fx_frames.tres", hand_pos + Vector2(dir * 24.0, -4.0), attacker.facing, 1.58, 16)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 26.0, 0.0), Color(1.0, 0.64, 0.18), 148.0, 0.24, 1.0, 10.0)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
			&"leonidas":
				# Armored Phalanx Ram: blazing golden shield-dome charge rush!
				_spawn_visual("res://assets/sprites/fx/leonidas_shield_counter_fx_frames.tres", hand_pos + Vector2(dir * 22.0, 0.0), attacker.facing, 1.55, 16)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 28.0, 0.0), Color(1.0, 0.80, 0.24), 155.0, 0.24, 1.0, 10.0)
				CombatVfx.spawn_ground_shatter(effects, attacker.sim_pos, Color(1.0, 0.75, 0.22), 1.05)
			&"julius_caesar":
				# Imperial Thrust: blazing crimson-gold dash-pierce with Guard-Crush shockwave!
				_spawn_visual("res://assets/sprites/fx/caesar_testudo_shield_fx_frames.tres", hand_pos + Vector2(dir * 24.0, 0.0), attacker.facing, 1.45, 16)
				CombatVfx.spawn_spear_thrust(effects, hand_pos, attacker.facing, Color(1.0, 0.38, 0.16), 245.0, 0.26, 0.0, 1.35)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 42.0, 0.0), Color(1.0, 0.62, 0.18), 155.0, 0.26, 1.0, 10.0)
			&"ragnar":
				# Armored Berserker Lariat: charging twin-axe whirlwind rush!
				_spawn_visual("res://assets/sprites/fx/ragnar_axe_spin_frames.tres", hand_pos + Vector2(dir * 32.0, -4.0), attacker.facing, 1.45, 16)
				CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(1.0, 0.48, 0.18), 136.0, -1.7, 1.6, 24.0, 0.24)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 14)
			&"lapu_lapu":
				# Tidal Double-Arc Rush: 2-hit advancing twin kampilan flurry!
				_spawn_visual("res://assets/sprites/fx/lapulapu_tidal_fang_fx_frames.tres", hand_pos + Vector2(dir * 28.0, 0.0), attacker.facing, 1.55, 18)
				CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(0.28, 0.98, 0.92), 124.0, -1.45, 1.35, 20.0, 0.24)
				_spawn_travel(attacker, "res://assets/sprites/fx/lapulapu_tidal_fang_fx_frames.tres",
					hand_pos + Vector2(dir * 24.0, 0.0), Vector2(dir * 420.0, 0.0), Vector2(104, 118), 6.0, &"skill_forward",
					{"scale": 1.35, "additive": true, "delay_frames": 6, "life_frames": 14, "knockdown": false, "hitstun": 18, "trail_type": &"slash", "trail_color": Color(0.28, 0.98, 0.92)})
			&"musashi":
				CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(0.86, 0.94, 1.0), 132.0, -1.5, 1.4, 22.0, 0.24)
				_spawn_visual("res://assets/sprites/fx/musashi_slash_frames.tres", hand_pos + Vector2(dir * 45, 0), attacker.facing, 1.7, 18)
				_spawn_visual("res://assets/sprites/fx/musashi_water_counter_fx_frames.tres", hand_pos + Vector2(dir * 38, -4), attacker.facing, 1.35, 14)
			&"thor":
				# Armored Storm Charge: 1-Hit Super Armor electric-blue Mjolnir surge + Guard-Crush!
				CombatVfx.spawn_lightning_arc(effects, attacker.sim_pos + Vector2(-dir * 80, -100), hand_pos + Vector2(dir * 65, 0), Color(0.28, 0.86, 1.0), 0.26, 9.0, 3)
				_spawn_visual("res://assets/sprites/fx/thor_ragnarok_tempest_fx_frames.tres", hand_pos + Vector2(dir * 28.0, 0.0), attacker.facing, 1.62, 18)
				AudioManager.play_sfx(&"thunder", -2.0)
			&"susanoo":
				# Advancing Storm Slash: surging storm-cyan dragon slash + Wall-Bounce!
				CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(0.30, 0.84, 1.0), 134.0, -1.45, 1.35, 22.0, 0.24)
				_spawn_visual("res://assets/sprites/fx/susanoo_orochi_tempest_fx_frames.tres", hand_pos + Vector2(dir * 32.0, 0.0), attacker.facing, 1.60, 16)
			&"anubis":
				# Advancing Duat Claw: spectral amethyst-gold Guard-Crush soul-claw surge!
				CombatVfx.spawn_shockwave_ring(effects, hand_pos, Color(0.78, 0.36, 1.0), 145.0, 0.24, 1.0, 10.0)
				_spawn_visual("res://assets/sprites/fx/anubis_duat_judgment_fx_frames.tres", hand_pos + Vector2(dir * 32.0, -12.0), attacker.facing, 1.52, 18)
			_:
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 30, 0), attacker.data.accent_color, 145.0, 0.26, 1.0, 10.0)
				CombatVfx.spawn_radial_burst(effects, hand_pos + Vector2(dir * 30, 0), attacker.data.accent_color, 16, 440.0, 0.26)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 10)
		return

	# ==================== BACK SKILLS (Back + F+G: Evasive Disengage / Counter!) ====================
	if move_name == &"skill_back":
		CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, -attacker.facing, 12)
		match id:
			&"simo_hayha":
				# SUOMI KP/-31 SMG HIP-FIRE SLIDE: 0 rifle ammo cost! Low snowy back-slide spraying 5 rapid close-range SMG bursts!
				attacker.sim_vel = Vector2(-dir * 720.0, 0.0)
				attacker.evade_invuln_frames = maxi(attacker.evade_invuln_frames, 12)
				var hip_muzzle := attacker.sim_pos + Vector2(dir * 46.0, -68.0)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 16, Color(0.86, 0.96, 1.0, 0.92))
				CombatVfx.spawn_radial_burst(effects, hip_muzzle, Color(1.0, 0.88, 0.42), 12, 340.0, 0.20)
				for b in 5:
					var spread_y := -18.0 + float(b) * 9.0
					_spawn_travel(attacker, "res://assets/sprites/fx/simo_smg_burst_frames.tres",
						hip_muzzle + Vector2(0.0, spread_y * 0.45), Vector2(dir * 980.0, spread_y * 4.5), Vector2(114, 58), 2.6, &"skill_back",
						{"scale": 1.32, "additive": true, "delay_frames": b * 2, "life_frames": 15, "knockdown": false, "hitstun": 17,
							"meter_gain": 1.6, "trail_type": &"frost", "trail_color": Color(1.0, 0.88, 0.42)})
				AudioManager.play_sfx(&"hit_light", 1.2, 1.88)
				AudioManager.play_sfx(&"whoosh_punch", 0.5, 1.72)
			&"zeus":
				# Storm-Blink Retreat + Ground Lightning Bolt!
				CombatVfx.spawn_lightning_arc(effects, attacker.sim_pos + Vector2(dir * 80, -100), attacker.sim_pos + Vector2(0, -100), Color(1.0, 0.94, 0.35), 0.24, 7.0, 2)
				_spawn_travel(attacker, "res://assets/sprites/fx/zeus_bolt_flight_frames.tres",
					hand_pos, Vector2(dir * 960.0, 0.0), Vector2(96, 54), 12.5, &"skill_back",
					{"scale": 1.65, "additive": true, "life_frames": 74, "trail_type": &"lightning", "trail_color": Color(1.0, 0.94, 0.35)})
			&"leonidas":
				_spawn_visual("res://assets/sprites/fx/leonidas_shield_counter_fx_frames.tres", attacker.sim_pos + Vector2(dir * 26.0, -98.0), attacker.facing, 1.48, 20)
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(dir * 26.0, -98.0), Color(1.0, 0.78, 0.22), 118.0, 0.26, 0.85, 8.0)
				AudioManager.play_sfx(&"shield_block", 0.96, 1.05)
			&"musashi":
				_spawn_visual("res://assets/sprites/fx/musashi_water_counter_fx_frames.tres", attacker.sim_pos + Vector2(dir * 18.0, -98.0), attacker.facing, 1.42, 20)
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(dir * 18.0, -98.0), Color(0.84, 0.92, 1.0), 108.0, 0.26, 0.80, 6.0)
			&"julius_caesar":
				_spawn_visual("res://assets/sprites/fx/caesar_testudo_shield_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 32.0, Balance.FLOOR_Y - 82.0), attacker.facing, 1.25, 14)
				_spawn_travel(attacker, "res://assets/sprites/fx/caesar_legionary_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 24.0, Balance.FLOOR_Y - 76.0),
					Vector2(dir * 520.0, 0.0), Vector2(96, 132), 12.0, &"skill_back",
					{"hits_otg": true, "pierces_projectiles": true, "additive": false, "scale": 1.55, "life_frames": 75, "trail_type": &"dust"})
			&"ragnar":
				_spawn_travel(attacker, "res://assets/sprites/fx/ragnar_axe_spin_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 92.0, Balance.FLOOR_Y - 56.0), Vector2(dir * 38.0, 0.0), Vector2(92, 92), 13.0, &"skill_back",
					{"gravity": 0.0, "scale": 1.22, "spin_dps": 1440.0, "additive": false, "life_frames": 132, "hitstun": 20, "trail_type": &"frost", "trail_color": Color(0.76, 0.92, 1.0)})
				CombatVfx.spawn_dust_puff(effects, Vector2(attacker.sim_pos.x + dir * 92.0, Balance.FLOOR_Y), attacker.facing, 10)
			&"lapu_lapu":
				# Backflip Slash: acrobatic i-frame backflip + retreating tidal crescent!
				_spawn_visual("res://assets/sprites/fx/lapulapu_kampilan_wave_fx_frames.tres", hand_pos + Vector2(dir * 24.0, 0.0), attacker.facing, 1.52, 16)
				_spawn_travel(attacker, "res://assets/sprites/fx/lapulapu_kampilan_wave_fx_frames.tres",
					hand_pos, Vector2(dir * 520.0, 0.0), Vector2(104, 116), 11.5, &"skill_back",
					{"scale": 1.45, "additive": true, "life_frames": 34, "trail_type": &"slash", "trail_color": Color(0.28, 0.98, 0.92)})
			&"crazy_horse":
				# Prairie Cyclone: evasive wind vault unleashing a projectile-piercing spirit cyclone that lifts rushers!
				_spawn_travel(attacker, "res://assets/sprites/fx/crazyhorse_gale_dash_fx_frames.tres",
					hand_pos + Vector2(dir * 20.0, 0.0), Vector2(dir * 640.0, 0.0), Vector2(116, 118), 12.0, &"skill_back",
					{"scale": 1.52, "additive": true, "pierces_projectiles": true, "life_frames": 42,
						"knockdown": false, "launcher": true, "launch_vel": Vector2(dir * 95.0, -820.0),
						"trail_type": &"dust", "trail_color": Color(0.98, 0.84, 0.42)})
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0, -90.0), Color(0.98, 0.84, 0.42), 130.0, 0.24, 0.85, 8.0)
			&"nai_khanom_tom":
				# Spinning Back-Elbow Retreat: blazing golden-amber spinning elbow burst while peeling back!
				_spawn_visual("res://assets/sprites/fx/tom_slip_counter_fx_frames.tres", hand_pos + Vector2(dir * 28.0, 0.0), attacker.facing, 1.58, 16)
				CombatVfx.spawn_slash_arc(effects, hand_pos + Vector2(dir * 16.0, 0.0), attacker.facing, Color(1.0, 0.72, 0.20), 132.0, 1.35, -1.45, 22.0, 0.22)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 24.0, 0.0), Color(1.0, 0.74, 0.22), 138.0, 0.22, 0.90, 8.0)
			&"thor":
				_spawn_travel(attacker, "res://assets/sprites/fx/thor_hammer_spin_frames.tres",
					hand_pos, Vector2(dir * 720.0, 0.0), Vector2(88, 88), 13.5, &"skill_back",
					{"scale": 1.6, "additive": false, "life_frames": 74, "trail_type": &"lightning", "trail_color": Color(0.35, 0.90, 1.0)})
			&"susanoo":
				_spawn_travel(attacker, "res://assets/sprites/fx/susanoo_sword_wave_frames.tres",
					hand_pos, Vector2(dir * 740.0, 0.0), Vector2(100, 122), 13.0, &"skill_back",
					{"scale": 1.65, "additive": true, "life_frames": 60, "trail_type": &"slash", "trail_color": Color(0.30, 0.84, 1.0)})
			&"anubis":
				# Scale Glyph Trap: plants a lingering 2.2s stationary Golden Scale Trap on the floor!
				var ax_t := clampf(attacker.sim_pos.x + dir * 96.0, 72.0, stage.arena_width - 72.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/anubis_scale_glyph_frames.tres",
					Vector2(ax_t, Balance.FLOOR_Y - 82.0), Vector2.ZERO, Vector2(118, 124), 13.5, &"skill_back",
					{"scale": 1.58, "additive": true, "life_frames": 132, "hitstun": 24, "trail_type": &"fire", "trail_color": Color(0.84, 0.44, 1.0)})
			_:
				CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, attacker.data.accent_color, 110.0, 1.25, -1.35, 18.0, 0.22)
				CombatVfx.spawn_shockwave_ring(effects, hand_pos, attacker.data.accent_color, 130.0, 0.24, 1.0, 8.0)
		return

	# ==================== GROUND SKILLS (F+G) ====================
	if move_name == &"skill_ground":
		match id:
			&"zeus":
				CombatVfx.spawn_lightning_arc(effects, attacker.sim_pos + Vector2(dir * 20, -115), hand_pos + Vector2(dir * 60, 0), Color(1.0, 0.94, 0.35), 0.24, 7.0, 3)
				for b in 2:
					_spawn_travel(attacker, "res://assets/sprites/fx/zeus_bolt_flight_frames.tres",
						hand_pos + Vector2(0, -12.0 + float(b) * 24.0), Vector2(dir * (940.0 + float(b) * 90.0), 0.0),
						Vector2(94, 54), 9.0, &"skill_ground",
						{"scale": 1.65, "additive": true, "delay_frames": b * 6, "life_frames": 80, "trail_type": &"lightning", "trail_color": Color(1.0, 0.94, 0.35)})
			&"ragnar":
				_spawn_visual("res://assets/sprites/fx/ragnar_berserker_fang_fx_frames.tres", hand_pos + Vector2(dir * 26.0, -8.0), attacker.facing, 1.55, 16)
				CombatVfx.spawn_slash_arc(effects, hand_pos + Vector2(dir * 16.0, -14.0), attacker.facing, Color(1.0, 0.56, 0.18), 122.0, -1.9, 0.95, 22.0, 0.24)
				CombatVfx.spawn_ground_shatter(effects, floor_front, Color(1.0, 0.62, 0.24), 1.05)
			&"simo_hayha":
				var muzzle := attacker.sim_pos + Vector2(dir * 64.0, -100.0)
				_spawn_visual("res://assets/sprites/fx/simo_muzzle_flash_frames.tres", attacker.sim_pos + Vector2(dir * 96.0, -108.0), attacker.facing, 1.55, 12)
				CombatVfx.spawn_sniper_beam(effects, muzzle, muzzle + Vector2(dir * 540.0, 0), Color(0.84, 0.96, 1.0), 0.20, 7.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/simo_tracer_frames.tres",
					muzzle, Vector2(dir * 1220.0, 0.0), Vector2(130, 58), 11.5, &"skill_ground",
					{"scale": 1.48, "additive": true, "hits_otg": true, "life_frames": 54, "meter_gain": 6.0, "trail_type": &"frost", "trail_color": Color(0.82, 0.96, 1.0)})
				AudioManager.play_sfx(&"rifle")
			&"musashi":
				_spawn_visual("res://assets/sprites/fx/musashi_ink_cross_fx_frames.tres", hand_pos + Vector2(dir * 28.0, 0.0), attacker.facing, 1.48, 16)
				CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(0.84, 0.94, 1.0), 112.0, -1.4, 1.2, 18.0, 0.22)
				_spawn_travel(attacker, "res://assets/sprites/fx/musashi_slash_frames.tres",
					hand_pos + Vector2(dir * 24.0, 0.0), Vector2(dir * 520.0, 0.0), Vector2(102, 118), 6.5, &"skill_ground",
					{"scale": 1.42, "additive": true, "delay_frames": 6, "life_frames": 14, "knockdown": false, "hitstun": 18, "trail_type": &"slash", "trail_color": Color(0.84, 0.94, 1.0)})
			&"lapu_lapu":
				# Kampilan Wave: fast coastal crescent wave that slices through light projectiles!
				CombatVfx.spawn_slash_arc(effects, hand_pos, attacker.facing, Color(0.28, 0.98, 0.92), 110.0, -1.35, 1.25, 18.0, 0.22)
				_spawn_travel(attacker, "res://assets/sprites/fx/lapulapu_kampilan_wave_fx_frames.tres",
					hand_pos + Vector2(dir * 16.0, 0.0), Vector2(dir * 780.0, 0.0), Vector2(108, 118), 12.5, &"skill_ground",
					{"scale": 1.55, "pierces_projectiles": true, "additive": true, "life_frames": 44, "trail_type": &"slash", "trail_color": Color(0.3, 0.98, 0.92)})
			&"nai_khanom_tom":
				# Tiger Elbow Rush: explosive 2-hit Muay Boran fiery elbow blitz!
				_spawn_visual("res://assets/sprites/fx/tom_tiger_elbow_fx_frames.tres", hand_pos + Vector2(dir * 22.0, -4.0), attacker.facing, 1.55, 16)
				for b in 2:
					_spawn_travel(attacker, "res://assets/sprites/fx/tom_tiger_elbow_fx_frames.tres",
						hand_pos + Vector2(dir * (16.0 + float(b) * 14.0), -6.0 + float(b) * 10.0), Vector2(dir * 320.0, 0.0), Vector2(96, 108), 5.8, &"skill_ground",
						{"scale": 1.32, "additive": true, "delay_frames": b * 5, "life_frames": 12, "knockdown": false, "hitstun": 18, "trail_type": &"fire", "trail_color": Color(1.0, 0.62, 0.16)})
			&"leonidas":
				_spawn_visual("res://assets/sprites/fx/leonidas_single_spear_frames.tres", hand_pos + Vector2(dir * 48.0, 0.0), attacker.facing, 1.55, 15)
				CombatVfx.spawn_spear_thrust(effects, hand_pos, attacker.facing, Color(1.0, 0.78, 0.22), 225.0, 0.26)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 10)
			&"julius_caesar":
				_spawn_visual("res://assets/sprites/fx/caesar_gladius_flurry_fx_frames.tres", hand_pos + Vector2(dir * 26.0, 0.0), attacker.facing, 1.52, 18)
				for b in 2:
					_spawn_travel(attacker, "res://assets/sprites/fx/caesar_gladius_flurry_fx_frames.tres",
						hand_pos + Vector2(dir * (18.0 + float(b) * 14.0), -6.0 + float(b) * 12.0), Vector2(dir * 340.0, 0.0), Vector2(96, 108), 5.5, &"skill_ground",
						{"scale": 1.32, "additive": true, "delay_frames": b * 6, "life_frames": 12, "knockdown": false, "hitstun": 17, "trail_type": &"slash", "trail_color": Color(1.0, 0.72, 0.24)})
			&"thor":
				# Mjolnir Storm Throw!
				_spawn_travel(attacker, "res://assets/sprites/fx/thor_hammer_spin_frames.tres",
					hand_pos, Vector2(dir * 780.0, 0.0), Vector2(92, 92), 15.0, &"skill_ground",
					{"scale": 1.7, "additive": false, "life_frames": 76, "trail_type": &"lightning", "trail_color": Color(0.35, 0.90, 1.0)})
			&"susanoo":
				# Kusanagi Storm Sword Wave!
				_spawn_travel(attacker, "res://assets/sprites/fx/susanoo_sword_wave_frames.tres",
					hand_pos, Vector2(dir * 760.0, 0.0), Vector2(106, 130), 15.0, &"skill_ground",
					{"scale": 1.75, "additive": true, "life_frames": 68, "trail_type": &"slash", "trail_color": Color(0.30, 0.84, 1.0)})
			&"anubis":
				# Spirit Hand of Duat (God Boss Combo Extender — lifts target cleanly for follow-ups!)
				_spawn_travel(attacker, "res://assets/sprites/fx/anubis_spirit_hand_frames.tres",
					hand_pos, Vector2(dir * 660.0, 0.0), Vector2(112, 118), 14.5, &"skill_ground",
					{"scale": 1.7, "additive": true, "life_frames": 68, "knockdown": false, "launcher": true, "launch_vel": Vector2(90.0, -840.0), "trail_type": &"fire", "trail_color": Color(0.78, 0.36, 1.0)})
			&"crazy_horse":
				# Plains Gale Club: crisp mid-range prairie wind club gust!
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 10)
				_spawn_travel(attacker, "res://assets/sprites/fx/crazyhorse_gale_dash_fx_frames.tres",
					hand_pos + Vector2(dir * 20.0, 0.0), Vector2(dir * 620.0, 0.0), Vector2(114, 114), 13.0, &"skill_ground",
					{"scale": 1.52, "additive": true, "life_frames": 32, "trail_type": &"dust", "trail_color": Color(0.98, 0.84, 0.42)})
			_:
				CombatVfx.spawn_shockwave_ring(effects, hand_pos + Vector2(dir * 25, 0), attacker.data.accent_color, 140.0, 0.26, 1.0, 10.0)
				CombatVfx.spawn_radial_burst(effects, hand_pos + Vector2(dir * 25, 0), attacker.data.accent_color, 16, 420.0, 0.26)
				CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 9)
		return

	# ==================== AIR SKILLS (W+F+G) ====================
	if move_name == &"skill_air":
		match id:
			&"zeus":
				# Olympus Thunder Dive: brief hover hurling an aimed diagonal Golden Thunderbolt straight at the foe!
				attacker.sim_vel.y = minf(attacker.sim_vel.y, -190.0)
				var z_muz := attacker.sim_pos + Vector2(dir * 38.0, -90.0)
				var z_vel := _aimed_air_vel(attacker, z_muz, 1220.0, 260.0)
				var z_deg := rad_to_deg(atan2(z_vel.y, absf(z_vel.x)))
				_spawn_travel(attacker, "res://assets/sprites/fx/zeus_bolt_flight_frames.tres",
					z_muz, z_vel, Vector2(114, 62), 14.0, &"skill_air",
					{"height": &"overhead", "hits_otg": true, "scale": 1.65, "additive": true, "rotation_deg": z_deg,
						"life_frames": 56, "trail_type": &"lightning", "trail_color": Color(1.0, 0.94, 0.35)})
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0, -84), Color(1.0, 0.94, 0.38), 142.0, 0.24, 1.0, 9.0)
				AudioManager.play_sfx(&"thunder", -2.0)
			&"thor":
				# Mjolnir Meteor Slam: armored downward hammer crash detonating a huge Bifrost electric quake!
				var tx_a := clampf(attacker.sim_pos.x + dir * 68.0, 72.0, stage.arena_width - 72.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/thor_ragnarok_tempest_fx_frames.tres",
					Vector2(tx_a, Balance.FLOOR_Y - 82.0), Vector2.ZERO, Vector2(196, 136), 15.0, &"skill_air",
					{"height": &"overhead", "hits_otg": true, "delay_frames": 4, "knockdown": false, "launcher": true,
						"launch_vel": Vector2(dir * 115.0, -940.0), "scale": 1.68, "additive": true, "life_frames": 20,
						"impact_shatter": true, "trail_type": &"lightning", "trail_color": Color(0.28, 0.86, 1.0)})
				AudioManager.play_sfx(&"thunder", -2.0)
			&"susanoo":
				# Tempest Air Wave: brief hover slicing an aimed diagonal storm-cyan Kusanagi wave downward!
				attacker.sim_vel.y = minf(attacker.sim_vel.y, -180.0)
				var su_muz := attacker.sim_pos + Vector2(dir * 36.0, -84.0)
				var su_vel := _aimed_air_vel(attacker, su_muz, 980.0, 260.0)
				var su_deg := rad_to_deg(atan2(su_vel.y, absf(su_vel.x)))
				_spawn_travel(attacker, "res://assets/sprites/fx/susanoo_sword_wave_frames.tres",
					su_muz, su_vel, Vector2(114, 108), 14.0, &"skill_air",
					{"height": &"overhead", "scale": 1.60, "additive": true, "rotation_deg": su_deg,
						"life_frames": 50, "trail_type": &"slash", "trail_color": Color(0.30, 0.84, 1.0)})
			&"anubis":
				# Duat Judgment Drop: brief hover unleashing an aimed diagonal amethyst Spirit Hand downward!
				attacker.sim_vel.y = minf(attacker.sim_vel.y, -180.0)
				var an_muz := attacker.sim_pos + Vector2(dir * 36.0, -82.0)
				var an_vel := _aimed_air_vel(attacker, an_muz, 920.0, 260.0)
				var an_deg := rad_to_deg(atan2(an_vel.y, absf(an_vel.x)))
				_spawn_travel(attacker, "res://assets/sprites/fx/anubis_spirit_hand_frames.tres",
					an_muz, an_vel, Vector2(118, 108), 14.0, &"skill_air",
					{"height": &"overhead", "hits_otg": true, "knockdown": false, "launcher": true, "launch_vel": Vector2(dir * 90.0, -860.0),
						"scale": 1.56, "additive": true, "rotation_deg": an_deg, "life_frames": 52,
						"trail_type": &"fire", "trail_color": Color(0.78, 0.36, 1.0)})
			&"simo_hayha":
				var muzzle := attacker.sim_pos + Vector2(dir * 75.0, -90.0)
				# Recoil hover control + smart-aimed high-velocity sniper round that hits close OR full-screen!
				attacker.sim_vel.y = minf(attacker.sim_vel.y, -220.0)
				attacker.sim_vel.x = -dir * 220.0
				var s_vel := _aimed_air_vel(attacker, muzzle, 1340.0, 260.0)
				var s_deg := rad_to_deg(atan2(s_vel.y, absf(s_vel.x)))
				_spawn_visual("res://assets/sprites/fx/simo_muzzle_flash_frames.tres", muzzle, attacker.facing, 1.4, 11)
				_spawn_travel(attacker, "res://assets/sprites/fx/simo_tracer_frames.tres",
					muzzle, s_vel, Vector2(118, 52), 10.5, &"skill_air",
					{"scale": 1.42, "additive": true, "rotation_deg": s_deg, "life_frames": 68, "meter_gain": 6.0, "trail_type": &"frost", "trail_color": Color(0.82, 0.96, 1.0)})
				AudioManager.play_sfx(&"rifle")
			&"ragnar":
				# REVAMPED Valkyrie Meteor Slam: armored homing meteor dive crashing straight into a wide overhead frost-quake launcher!
				var opp_r := fighter2 if attacker == fighter1 else fighter1
				var slam_x := attacker.sim_pos.x + dir * 72.0
				if opp_r != null and absf(opp_r.sim_pos.x - attacker.sim_pos.x) <= 240.0:
					slam_x = lerpf(slam_x, opp_r.sim_pos.x, 0.55)
				slam_x = clampf(slam_x, 76.0, stage.arena_width - 76.0)
				CombatVfx.spawn_slash_arc(effects, attacker.sim_pos + Vector2(dir * 24, -76), attacker.facing, Color(0.80, 0.94, 1.0), 138.0, -1.88, 1.12, 24.0, 0.24, 0.90, 8.0)
				CombatVfx.spawn_ground_shatter(effects, Vector2(slam_x, Balance.FLOOR_Y), Color(0.76, 0.94, 1.0), 1.32)
				_spawn_travel(attacker, "res://assets/sprites/fx/ragnar_tundra_quake_fx_frames.tres",
					Vector2(slam_x, Balance.FLOOR_Y - 100.0),
					Vector2.ZERO, Vector2(214, 144), 15.0, &"skill_air",
					{"height": &"overhead", "hits_otg": true, "delay_frames": 3, "knockdown": false, "launcher": true,
						"launch_vel": Vector2(dir * 115.0, -940.0), "scale": 1.66, "additive": false, "life_frames": 22,
						"impact_shatter": true, "trail_type": &"frost", "trail_color": Color(0.78, 0.94, 1.0)})
				AudioManager.play_sfx(&"knockdown", -1.5, 0.88)
				camera_rig.add_shake(0.32)
			&"julius_caesar":
				# Aquila Dive: golden plunging gladius crash + ground-bounce shockwave!
				_spawn_visual("res://assets/sprites/fx/caesar_gladius_flurry_fx_frames.tres", attacker.sim_pos + Vector2(dir * 28, -74), attacker.facing, 1.52, 16)
				var cx_a := clampf(attacker.sim_pos.x + dir * 70.0, 72.0, stage.arena_width - 72.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/caesar_testudo_shield_fx_frames.tres",
					Vector2(cx_a, Balance.FLOOR_Y - 66.0), Vector2.ZERO, Vector2(168, 118), 13.0, &"skill_air",
					{"height": &"overhead", "delay_frames": 5, "knockdown": false, "launcher": true,
						"launch_vel": Vector2(dir * 95.0, -860.0), "scale": 1.48, "additive": true, "life_frames": 16,
						"impact_shatter": true, "trail_type": &"slash", "trail_color": Color(1.0, 0.78, 0.24)})
			&"musashi":
				_spawn_visual("res://assets/sprites/fx/musashi_ink_cross_fx_frames.tres", attacker.sim_pos + Vector2(dir * 28, -76), attacker.facing, 1.45, 16)
				CombatVfx.spawn_slash_arc(effects, attacker.sim_pos + Vector2(dir * 24, -80), attacker.facing, Color(0.84, 0.94, 1.0), 120.0, -1.75, 1.15, 20.0, 0.22, 0.85, 8.0)
			&"crazy_horse":
				# Hawk Dive: steep downward tomahawk spike triggering Ground-Bounce!
				_spawn_visual("res://assets/sprites/fx/crazyhorse_warhawk_fx_frames.tres", attacker.sim_pos + Vector2(dir * 34, -76), attacker.facing, 1.62, 18)
				CombatVfx.spawn_slash_arc(effects, attacker.sim_pos + Vector2(dir * 26, -84), attacker.facing, Color(0.98, 0.84, 0.44), 120.0, -1.85, 1.15, 20.0, 0.22, 0.88, 10.0)
			&"lapu_lapu":
				# Diving Cross-Up: angled coastal dive across blocking foes!
				_spawn_visual("res://assets/sprites/fx/lapulapu_tidal_fang_fx_frames.tres", attacker.sim_pos + Vector2(dir * 32, -74), attacker.facing, 1.55, 16)
				CombatVfx.spawn_slash_arc(effects, attacker.sim_pos + Vector2(dir * 24, -80), attacker.facing, Color(0.28, 0.98, 0.92), 120.0, -1.75, 1.25, 20.0, 0.22, 0.85, 8.0)
			&"nai_khanom_tom":
				# Axe Heel Drop: fiery downward Muay Boran overhead slam!
				_spawn_visual("res://assets/sprites/fx/tom_tiger_elbow_fx_frames.tres", attacker.sim_pos + Vector2(dir * 28, -72), attacker.facing, 1.58, 16)
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(dir * 24, -70), Color(1.0, 0.62, 0.16), 132.0, 0.24, 0.9, 9.0)
			&"leonidas":
				_spawn_visual("res://assets/sprites/fx/leonidas_meteor_spear_fx_frames.tres", attacker.sim_pos + Vector2(dir * 46, -54), attacker.facing, 1.65, 18)
				CombatVfx.spawn_spear_thrust(effects, attacker.sim_pos + Vector2(dir * 24, -84), attacker.facing, Color(1.0, 0.78, 0.22), 215.0, 0.24, 36.0, 1.30)
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(dir * 34, -64), Color(1.0, 0.76, 0.22), 132.0, 0.24, 0.90, 9.0)
			_:
				CombatVfx.spawn_slash_arc(effects, attacker.sim_pos + Vector2(dir * 28, -82), attacker.facing, attacker.data.accent_color, 114.0, -1.65, 1.25, 18.0, 0.22, 0.82, 10.0)
				CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(dir * 20, -80), attacker.data.accent_color, 130.0, 0.25, 1.0, 8.0)
		return

	# ==================== LOW SKILLS (S+F+G — Roster & God Boss Combo-Extender Launchers!) ====================
	if move_name == &"skill_low":
		match id:
			&"zeus":
				CombatVfx.spawn_ground_shatter(effects, floor_front, Color(1.0, 0.92, 0.35), 1.05)
				_spawn_travel(attacker, "res://assets/sprites/fx/zeus_ground_electricity_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 56.0, Balance.FLOOR_Y - 38.0),
					Vector2(dir * 580.0, 0.0), Vector2(118, 76), 14.0, &"skill_low",
					{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(110.0, -960.0), "scale": 1.75, "additive": true, "life_frames": 62, "trail_type": &"lightning", "trail_color": Color(1.0, 0.94, 0.35)})
				AudioManager.play_sfx(&"thunder", -4.0)
			&"julius_caesar":
				_spawn_travel(attacker, "res://assets/sprites/fx/caesar_legionary_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 32.0, Balance.FLOOR_Y - 76.0),
					Vector2(dir * 560.0, 0.0), Vector2(96, 128), 13.0, &"skill_low",
					{"height": &"low", "hits_otg": true, "pierces_projectiles": true, "knockdown": false, "launcher": true, "launch_vel": Vector2(110.0, -900.0), "additive": false, "scale": 1.55, "life_frames": 68, "trail_type": &"dust"})
			&"ragnar":
				# REVAMPED Tundra Quake: telegraphed Nordic frost-pillar summoned directly UNDERNEATH the enemy (anti-zoning launcher!)
				var target_x := attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 180.0)
				var quake_x := clampf(target_x, 76.0, stage.arena_width - 76.0)
				CombatVfx.spawn_ground_shatter(effects, Vector2(quake_x, Balance.FLOOR_Y), Color(0.76, 0.94, 1.0), 1.15)
				CombatVfx.spawn_shockwave_ring(effects, Vector2(quake_x, Balance.FLOOR_Y - 12.0), Color(0.62, 0.92, 1.0), 148.0, 0.24, 0.34, 8.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/ragnar_tundra_quake_fx_frames.tres",
					Vector2(quake_x, Balance.FLOOR_Y - 102.0),
					Vector2.ZERO, Vector2(156, 148), 14.5, &"skill_low",
					{"height": &"low", "delay_frames": 12, "knockdown": false, "launcher": true, "launch_vel": Vector2(dir * 95.0, -930.0), "scale": 1.52, "additive": false, "life_frames": 22, "trail_type": &"frost", "trail_color": Color(0.78, 0.94, 1.0)})
			&"simo_hayha":
				var muzzle := Vector2(attacker.sim_pos.x + dir * 54.0, Balance.FLOOR_Y - 36.0)
				_spawn_visual("res://assets/sprites/fx/simo_muzzle_flash_frames.tres", Vector2(attacker.sim_pos.x + dir * 72.0, Balance.FLOOR_Y - 36.0), attacker.facing, 1.38, 11)
				_spawn_travel(attacker, "res://assets/sprites/fx/simo_tracer_frames.tres",
					muzzle, Vector2(dir * 1120.0, 0.0), Vector2(130, 60), 10.5, &"skill_low",
					{"height": &"low", "hits_otg": true, "knockdown": false, "launcher": true, "launch_vel": Vector2(135.0, -800.0), "scale": 1.40, "additive": true, "life_frames": 48, "meter_gain": 6.0, "trail_type": &"frost", "trail_color": Color(0.82, 0.96, 1.0)})
				AudioManager.play_sfx(&"rifle")
			&"musashi":
				_spawn_visual("res://assets/sprites/fx/musashi_ink_cross_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 52.0, Balance.FLOOR_Y - 46.0), attacker.facing, 1.38, 15)
				CombatVfx.spawn_slash_arc(effects, Vector2(attacker.sim_pos.x + dir * 44.0, Balance.FLOOR_Y - 34.0), attacker.facing, Color(0.84, 0.94, 1.0), 124.0, -1.35, 1.38, 19.0, 0.22, 0.28, 2.0)
				CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 9)
			&"lapu_lapu":
				# Low Reef Sweep: coastal low wave launcher into air juggles!
				_spawn_travel(attacker, "res://assets/sprites/fx/lapulapu_kampilan_wave_fx_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 72.0, Balance.FLOOR_Y - 62.0),
					Vector2(dir * 280.0, 0.0), Vector2(128, 92), 13.0, &"skill_low",
					{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(115.0, -920.0), "scale": 1.45, "additive": true, "life_frames": 24, "trail_type": &"slash", "trail_color": Color(0.3, 0.98, 0.92)})
			&"nai_khanom_tom":
				# Low Shin Sweep: blazing low Muay Boran roundhouse sweep launcher!
				_spawn_visual("res://assets/sprites/fx/tom_slip_counter_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 68.0, Balance.FLOOR_Y - 56.0), attacker.facing, 1.48, 16)
				CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 10)
			&"thor":
				# Thunder Quake: stationary electric-blue floor thunder eruption launcher!
				var thx := clampf(attacker.sim_pos.x + dir * 108.0, 72.0, stage.arena_width - 72.0)
				CombatVfx.spawn_ground_shatter(effects, Vector2(thx, Balance.FLOOR_Y), Color(0.28, 0.86, 1.0), 1.25)
				_spawn_travel(attacker, "res://assets/sprites/fx/thor_ragnarok_tempest_fx_frames.tres",
					Vector2(thx, Balance.FLOOR_Y - 82.0), Vector2.ZERO, Vector2(164, 124), 15.0, &"skill_low",
					{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(125.0, -980.0), "scale": 1.58, "additive": true, "life_frames": 24, "trail_type": &"lightning", "trail_color": Color(0.28, 0.86, 1.0)})
				AudioManager.play_sfx(&"thunder", -3.0)
			&"susanoo":
				# Low Sea-Serpent Wave lifting foes cleanly into Kusanagi air-juggles!
				_spawn_travel(attacker, "res://assets/sprites/fx/susanoo_serpent_wave_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 60.0, Balance.FLOOR_Y - 46.0),
					Vector2(dir * 660.0, 0.0), Vector2(128, 84), 14.5, &"skill_low",
					{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(120.0, -940.0), "scale": 1.75, "additive": true, "life_frames": 66, "trail_type": &"slash", "trail_color": Color(0.28, 0.82, 1.0)})
			&"anubis":
				# Sands of Duat Lift: stationary amethyst-gold underworld soul-flame eruption!
				var anx := clampf(attacker.sim_pos.x + dir * 108.0, 72.0, stage.arena_width - 72.0)
				CombatVfx.spawn_ground_shatter(effects, Vector2(anx, Balance.FLOOR_Y), Color(0.78, 0.36, 1.0), 1.15)
				_spawn_travel(attacker, "res://assets/sprites/fx/anubis_duat_judgment_fx_frames.tres",
					Vector2(anx, Balance.FLOOR_Y - 96.0), Vector2.ZERO, Vector2(150, 134), 14.5, &"skill_low",
					{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(95.0, -940.0), "scale": 1.52, "additive": false, "life_frames": 24, "trail_type": &"fire", "trail_color": Color(0.78, 0.36, 1.0)})
			&"crazy_horse":
				# Earth-Shaker Uppercut: stationary floor-anchored prairie wind launcher!
				var ch_x := clampf(attacker.sim_pos.x + dir * 92.0, 72.0, stage.arena_width - 72.0)
				CombatVfx.spawn_ground_shatter(effects, Vector2(ch_x, Balance.FLOOR_Y), Color(0.96, 0.84, 0.44), 1.05)
				_spawn_travel(attacker, "res://assets/sprites/fx/crazyhorse_gale_dash_fx_frames.tres",
					Vector2(ch_x, Balance.FLOOR_Y - 76.0),
					Vector2.ZERO, Vector2(146, 118), 13.5, &"skill_low",
					{"height": &"low", "knockdown": false, "launcher": true, "launch_vel": Vector2(115.0, -930.0), "scale": 1.48, "additive": true, "life_frames": 22, "trail_type": &"dust", "trail_color": Color(0.96, 0.86, 0.48)})
			&"leonidas":
				_spawn_visual("res://assets/sprites/fx/leonidas_ankle_sweep_fx_frames.tres", Vector2(attacker.sim_pos.x + dir * 68.0, Balance.FLOOR_Y - 56.0), attacker.facing, 1.62, 16)
				CombatVfx.spawn_spear_thrust(effects, Vector2(attacker.sim_pos.x + dir * 24.0, Balance.FLOOR_Y - 36.0), attacker.facing, Color(1.0, 0.78, 0.22), 215.0, 0.22, 6.0, 1.20)
				CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 12)
			_:
				CombatVfx.spawn_slash_arc(effects, Vector2(attacker.sim_pos.x + dir * 42.0, Balance.FLOOR_Y - 34.0), attacker.facing, attacker.data.accent_color, 114.0, -1.32, 1.32, 17.0, 0.22, 0.28, 2.0)
				CombatVfx.spawn_dust_puff(effects, floor_front, attacker.facing, 10)
		return

	if move_name != &"ultimate":
		return

	# ==================== MULTI-PHASE AAA CHAMPION ULTIMATES (T) ====================
	camera_rig.add_shake(0.82)
	camera_rig.punch_zoom(0.16)
	_play_champion_power_sfx(id, true)
	match id:
		&"zeus":
			# THUNDERBOLT OF OLYMPUS (Mythic God): Levitates in pure gold lightning -> 3 Golden Olympian Storm Strikes!
			attacker.hitbox.deactivate()
			attacker.sim_vel.y = -240.0
			attacker.grounded = false
			var z_col := Color(1.0, 0.90, 0.28)
			var tx := attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 260.0)
			var pts := [
				clampf(tx, 95.0, stage.arena_width - 95.0),
				clampf(tx + dir * 74.0, 95.0, stage.arena_width - 95.0),
				clampf(tx - dir * 48.0, 95.0, stage.arena_width - 95.0),
			]
			for i in 3:
				var is_fin := (i == 2)
				_spawn_travel(attacker, "res://assets/sprites/fx/zeus_olympus_storm_fx_frames.tres",
					Vector2(pts[i], Balance.FLOOR_Y - 124.0), Vector2.ZERO, Vector2(180, 230),
					24.0 if is_fin else 16.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 2.25 if is_fin else 1.88, "delay_frames": 5 + i * 9, "life_frames": 24,
						"knockdown": is_fin, "hitstun": 30, "trail_type": &"lightning", "trail_color": z_col,
						"impact_shatter": is_fin})
			_spawn_visual("res://assets/sprites/fx/zeus_olympus_storm_fx_frames.tres",
				attacker.sim_pos + Vector2(0, -112), attacker.facing, 1.85, 22)

		&"simo_hayha":
			# WHITE DEATH (Projectile Type):
			# Starts at dir * 32 so point-blank AND full-screen opponents NEVER get skipped!
			attacker.hitbox.deactivate()
			var muzzle := attacker.sim_pos + Vector2(dir * 32.0, -108.0)
			var end_pt := Vector2(stage.arena_width if dir > 0.0 else 0.0, muzzle.y)
			_spawn_visual("res://assets/sprites/fx/simo_muzzle_flash_frames.tres", attacker.sim_pos + Vector2(dir * 96.0, -108.0), attacker.facing, 2.4, 20)
			CombatVfx.spawn_sniper_beam(effects, muzzle, end_pt, Color(0.84, 0.95, 1.0), 0.48, 22.0)
			for i in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/simo_tracer_frames.tres",
					muzzle, Vector2(dir * 1850.0, 0.0), Vector2(240, 110), 25.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true, "scale": 2.2,
						"delay_frames": i * 4, "life_frames": 60, "knockdown": i == 1, "hitstun": 28,
						"trail_type": &"frost", "trail_color": Color(0.82, 0.96, 1.0), "impact_shatter": i == 1})

		&"julius_caesar":
			# LEGION'S MARCH (Projectile/Summon Type):
			# 6-soldier 2-rank Roman Legion Stampede sweeping cleanly from point-blank across full screen!
			attacker.hitbox.deactivate()
			for wave in 6:
				var y_off := -76.0 - float(wave % 2) * 18.0
				_spawn_travel(attacker, "res://assets/sprites/fx/caesar_legionary_frames.tres",
					Vector2(attacker.sim_pos.x - dir * (24.0 + float(wave) * 32.0), Balance.FLOOR_Y + y_off),
					Vector2(dir * 650.0, 0.0), Vector2(108, 156), 9.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false, "scale": 1.68,
						"delay_frames": wave * 5, "life_frames": 140, "knockdown": wave == 5, "hitstun": 28,
						"trail_type": &"dust", "trail_color": Color(1.0, 0.84, 0.35), "impact_shatter": wave == 5, "launch_pillar": wave == 5})

		&"musashi":
			# TWO HEAVENS STRIKE (Melee/Rush Type — tracks Musashi's moving blade cleanly!):
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 640.0
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
			for i in 5:
				var is_finisher := (i == 4)
				var sy := -104.0 + float(i % 2) * 24.0 - 12.0
				var col := Color(0.95, 0.28, 0.32) if is_finisher else Color(0.84, 0.94, 1.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/musashi_slash_frames.tres",
					attacker.sim_pos + Vector2(dir * 38.0, sy), Vector2(dir * 260.0, 0.0), Vector2(185, 175), 10.0 if not is_finisher else 16.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(44.0, sy),
						"scale": 2.45 if is_finisher else 1.95, "rotation_deg": float(i % 2) * 28.0 - 14.0,
						"delay_frames": i * 4 + (3 if is_finisher else 0), "life_frames": 22,
						"knockdown": is_finisher, "hitstun": 28, "tint": col, "trail_color": col,
						"launch_slash": true, "launch_pillar": is_finisher, "impact_shatter": is_finisher})

		&"leonidas":
			# PHALANX CHARGE (One-By-One 16-Bit Pixel-Art Golden Spartan Spears + Ember Trails & Launch Bursts!):
			# Every single pixel-art golden spear bursts into existence ONE BY ONE (every 3 frames):
			# Spears 1-5 rocket straight ahead during his sprint; Spears 6-9 rain diagonally down on his meteor slam!
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 610.0
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
			var spear_specs: Array[Dictionary] = [
				{"off": Vector2(12.0, -148.0),  "ang": 0.0,  "vx": 860.0, "vy": 0.0,   "dmg": 5.5, "sc": 2.05},
				{"off": Vector2(26.0, -82.0),   "ang": -2.0, "vx": 880.0, "vy": 0.0,   "dmg": 5.5, "sc": 2.15},
				{"off": Vector2(8.0,  -124.0),  "ang": 2.0,  "vx": 900.0, "vy": 0.0,   "dmg": 5.5, "sc": 2.20},
				{"off": Vector2(22.0, -68.0),   "ang": -4.0, "vx": 920.0, "vy": 0.0,   "dmg": 5.5, "sc": 2.15},
				{"off": Vector2(18.0, -104.0),  "ang": 0.0,  "vx": 940.0, "vy": 0.0,   "dmg": 6.0, "sc": 2.35},
				{"off": Vector2(0.0,  -176.0),  "ang": 24.0, "vx": 740.0, "vy": 330.0, "dmg": 6.5, "sc": 2.40},
				{"off": Vector2(16.0, -158.0),  "ang": 28.0, "vx": 720.0, "vy": 380.0, "dmg": 6.5, "sc": 2.50},
				{"off": Vector2(4.0,  -188.0),  "ang": 32.0, "vx": 700.0, "vy": 430.0, "dmg": 7.0, "sc": 2.65},
				{"off": Vector2(24.0, -166.0),  "ang": 34.0, "vx": 740.0, "vy": 490.0, "dmg": 11.0, "sc": 3.15},
			]
			for i in spear_specs.size():
				var sp: Dictionary = spear_specs[i]
				var is_finisher := (i == spear_specs.size() - 1)
				var off_v: Vector2 = sp["off"]
				var col_s := Color(1.0, 0.88, 0.36) if is_finisher else Color(1.0, 0.78, 0.24)
				_spawn_travel(attacker, "res://assets/sprites/fx/leonidas_single_spear_frames.tres",
					attacker.sim_pos + Vector2(dir * off_v.x, off_v.y),
					Vector2(dir * float(sp["vx"]), float(sp["vy"])),
					Vector2(175, 100) if not is_finisher else Vector2(230, 175),
					float(sp["dmg"]), &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": false,
						"follow_owner_on_delay": true, "spawn_offset": off_v,
						"scale": float(sp["sc"]), "rotation_deg": float(sp["ang"]),
						"delay_frames": 1 + i * 3, "life_frames": 24,
						"knockdown": is_finisher, "hitstun": 30 if is_finisher else 26,
						"tint": Color.WHITE,
						"trail_type": &"fire", "trail_color": col_s,
						"launch_phalanx": true, "launch_pillar": is_finisher,
						"impact_shatter": is_finisher})

		&"ragnar":
			# VALHALLA'S CALL (Brutal 3-Hit Berserker Combo Ultimate -> SKY-LAUNCH COMBO EXTENDER!):
			# Balanced base damage (11 + 12 + 19 = 42) so the free W air-juggle combo follow-up is rewarding & fair!
			attacker.hitbox.deactivate()
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
			# Strike 1: Charging battle-axe cleave
			_spawn_travel(attacker, "res://assets/sprites/fx/hit_spark_heavy_frames.tres",
				attacker.sim_pos + Vector2(dir * 34.0, -102.0),
				Vector2(dir * 460.0, 0.0), Vector2(185, 160), 11.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": true,
					"follow_owner_on_delay": true, "spawn_offset": Vector2(36.0, -102.0),
					"scale": 1.85, "delay_frames": 2, "life_frames": 18,
					"knockdown": false, "hitstun": 34, "tint": Color(0.98, 0.72, 0.30),
					"trail_type": &"dust", "trail_color": Color(0.95, 0.64, 0.26), "launch_slash": true})
			# Strike 2: Mid-leap rising axe rip
			_spawn_travel(attacker, "res://assets/sprites/fx/hit_spark_heavy_frames.tres",
				attacker.sim_pos + Vector2(dir * 42.0, -112.0),
				Vector2(dir * 480.0, 0.0), Vector2(205, 175), 12.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": true,
					"follow_owner_on_delay": true, "spawn_offset": Vector2(44.0, -112.0),
					"scale": 2.05, "delay_frames": 9, "life_frames": 18,
					"knockdown": false, "hitstun": 36, "tint": Color(1.0, 0.56, 0.22),
					"trail_type": &"dust", "trail_color": Color(0.98, 0.56, 0.22), "launch_slash": true})
			# Strike 3: Colossal Valhalla Sky-Breaker Slam -> floor-locked so it ALWAYS hits standing, air, OR lying-down foes & launches sky-high!
			_spawn_travel(attacker, "res://assets/sprites/fx/thor_shockwave_frames.tres",
				Vector2(attacker.sim_pos.x + dir * 36.0, Balance.FLOOR_Y - 90.0),
				Vector2(dir * 340.0, 0.0), Vector2(300, 220), 19.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": true,
					"follow_owner_on_delay": true, "floor_locked": true, "spawn_offset": Vector2(36.0, -90.0),
					"scale": 2.45, "delay_frames": 16, "life_frames": 26,
					"knockdown": false, "launcher": true, "launch_vel": Vector2(130.0, -1180.0),
					"hitstun": 48, "hitstop": 12,
					"trail_type": &"dust", "trail_color": Color(0.96, 0.64, 0.24), "launch_slash": true, "impact_shatter": true})

		&"lapu_lapu":
			# KAMPILAN STORM (2-Stage Typhoon Leap + Cyclone Lunge — tracks Lapu-Lapu cleanly!):
			attacker.hitbox.deactivate()
			for i in 4:
				var is_stage2 := (i >= 2)
				var is_finisher := (i == 3)
				var sy := (-104.0 if is_stage2 else -96.0) + float(i % 2) * 16.0 - 8.0
				_spawn_travel(attacker, "res://assets/sprites/fx/lapulapu_arc_frames.tres",
					attacker.sim_pos + Vector2(dir * 32.0, sy),
					Vector2(dir * (760.0 + float(i) * 55.0), 0.0), Vector2(150, 158), 12.0 if not is_finisher else 18.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(34.0, sy),
						"scale": 2.45 if is_finisher else (2.15 if is_stage2 else 1.95), "rotation_deg": float(i) * 14.0 - 16.0,
						"delay_frames": i * 6 + (3 if is_stage2 else 0), "life_frames": 86, "knockdown": is_finisher, "hitstun": 28,
						"trail_type": &"slash", "trail_color": Color(0.28, 0.94, 0.88),
						"launch_slash": true, "launch_pillar": is_finisher, "impact_shatter": is_finisher})

		&"thor":
			# RAGNAROK MJOLNIR TEMPEST (Mythic God — Strictly Electric Blue! Zero Zeus Bolt reuse!):
			attacker.hitbox.deactivate()
			var t_col := Color(0.24, 0.84, 1.0)
			for i in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/thor_hammer_spin_frames.tres",
					attacker.sim_pos + Vector2(dir * 32.0, -112.0 + float(i) * 24.0), Vector2(dir * (820.0 + float(i) * 80.0), 0.0),
					Vector2(128, 128), 13.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(34.0, -112.0 + float(i) * 24.0),
						"scale": 1.65, "delay_frames": i * 6, "life_frames": 74, "knockdown": false, "hitstun": 28,
						"trail_type": &"lightning", "trail_color": t_col})
			var tx_t := clampf(attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 240.0), 95.0, stage.arena_width - 95.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/thor_bifrost_pillar_fx_frames.tres",
				Vector2(tx_t, Balance.FLOOR_Y - 122.0), Vector2.ZERO, Vector2(180, 220), 15.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
					"scale": 1.95, "delay_frames": 12, "life_frames": 24, "knockdown": false, "hitstun": 28,
					"trail_type": &"lightning", "trail_color": t_col})
			_spawn_travel(attacker, "res://assets/sprites/fx/thor_ragnarok_tempest_fx_frames.tres",
				Vector2(tx_t, Balance.FLOOR_Y - 108.0), Vector2.ZERO, Vector2(215, 195), 24.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
					"scale": 2.25, "delay_frames": 20, "life_frames": 26, "knockdown": true, "hitstun": 30,
					"trail_type": &"lightning", "trail_color": t_col, "impact_shatter": true})

		&"susanoo":
			# OROCHI TEMPEST (Mythic God — 5 Surging Storm-Dragon Waves!):
			attacker.hitbox.deactivate()
			var su_col := Color(0.30, 0.84, 1.0)
			for i in 3:
				var sy := -76.0 - float(i % 2) * 32.0
				_spawn_travel(attacker, "res://assets/sprites/fx/susanoo_serpent_wave_frames.tres",
					attacker.sim_pos + Vector2(dir * 34.0, sy),
					Vector2(dir * (780.0 + float(i) * 65.0), 0.0), Vector2(150, 138), 10.5, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(34.0, sy),
						"scale": 1.85, "delay_frames": i * 6, "life_frames": 76, "knockdown": false, "hitstun": 28,
						"trail_type": &"slash", "trail_color": su_col})
			for j in 2:
				var is_end := (j == 1)
				_spawn_travel(attacker, "res://assets/sprites/fx/susanoo_orochi_tempest_fx_frames.tres",
					attacker.sim_pos + Vector2(dir * 38.0, -104.0),
					Vector2(dir * 880.0, 0.0), Vector2(175, 170), 14.0 if not is_end else 22.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(38.0, -104.0),
						"scale": 2.20 if is_end else 1.88, "delay_frames": 18 + j * 7, "life_frames": 68,
						"knockdown": is_end, "hitstun": 30, "trail_type": &"slash", "trail_color": su_col,
						"impact_shatter": is_end})

		&"anubis":
			# JUDGMENT OF DUAT (Mythic God — Scales of Ma'at + Spectral Hands + Underworld Ankh Soul Pillar!):
			attacker.hitbox.deactivate()
			var an_col := Color(0.76, 0.36, 0.98)
			var tx_a := clampf(attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 240.0), 95.0, stage.arena_width - 95.0)
			_spawn_visual("res://assets/sprites/fx/anubis_scale_glyph_frames.tres",
				Vector2(tx_a, Balance.FLOOR_Y - 210.0), attacker.facing, 1.95, 40, true)
			for i in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/anubis_spirit_hand_frames.tres",
					attacker.sim_pos + Vector2(dir * 34.0, -96.0 + float(i) * 18.0),
					Vector2(dir * (740.0 + float(i) * 70.0), 0.0), Vector2(152, 148), 16.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(34.0, -96.0 + float(i) * 18.0),
						"scale": 1.85, "delay_frames": 4 + i * 7, "life_frames": 74, "knockdown": false, "hitstun": 28,
						"trail_type": &"fire", "trail_color": an_col})
			_spawn_travel(attacker, "res://assets/sprites/fx/anubis_duat_judgment_fx_frames.tres",
				Vector2(tx_a, Balance.FLOOR_Y - 122.0), Vector2.ZERO, Vector2(195, 220), 32.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
					"scale": 2.15, "delay_frames": 18, "life_frames": 28, "knockdown": true, "hitstun": 30,
					"trail_type": &"fire", "trail_color": an_col, "impact_shatter": true})

		&"crazy_horse":
			# WARRIOR'S CHARGE (Plains Spirit Mustang Sprint -> Soaring War-Club Uppercut -> Meteor Slam!):
			# Crisp full-saturation pixel-art Mustang surging ahead of Crazy Horse's moving body!
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 680.0
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
			for i in 3:
				var is_finisher := (i == 2)
				var sy := -98.0 if i == 0 else (-118.0 if i == 1 else -92.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/crazyhorse_spirit_charge_frames.tres",
					attacker.sim_pos + Vector2(dir * 72.0, sy),
					Vector2(dir * (620.0 if not is_finisher else 480.0), 0.0), Vector2(195, 175),
					16.0 if not is_finisher else 24.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": false,
						"follow_owner_on_delay": true, "floor_locked": is_finisher, "spawn_offset": Vector2(74.0, sy),
						"scale": 2.65 if is_finisher else 2.20, "delay_frames": i * 6 + (2 if is_finisher else 0),
						"life_frames": 38, "knockdown": is_finisher, "hitstun": 30,
						"tint": Color.WHITE,
						"trail_type": &"dust", "trail_color": Color(0.96, 0.88, 0.62),
						"impact_shatter": is_finisher})

		&"magellan":
			# ARMADA GALLEON CANNONS: 4-Cannonball Blazing Naval Broadside Salvo + Molten Finisher!
			attacker.hitbox.deactivate()
			var m_col := Color(1.0, 0.76, 0.24)
			var m_origin := attacker.sim_pos + Vector2(dir * 52.0, -96.0)
			CombatVfx.spawn_shockwave_ring(effects, m_origin, m_col, 165.0, 0.26, 1.0, 10.0)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, -attacker.facing, 14)
			AudioManager.play_sfx(&"sfx_magellan_cannon", -1.5, 0.96)
			for i in 4:
				var is_fin := (i == 3)
				var sy := -74.0 - float(i % 2) * 34.0
				_spawn_travel(attacker, "res://assets/sprites/fx/magellan_ult_cannon_fx_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 48.0, Balance.FLOOR_Y + sy),
					Vector2(dir * (1020.0 + float(i) * 80.0), 0.0),
					Vector2(165 if is_fin else 138, 128 if is_fin else 96),
					19.0 if is_fin else 10.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 2.05 if is_fin else 1.65, "delay_frames": i * 6, "life_frames": 66,
						"knockdown": is_fin, "hitstun": 28, "trail_type": &"fire", "trail_color": m_col,
						"impact_shatter": is_fin})
		&"genghis_khan":
			# STEPPE HORDE SPIRIT CAVALRY: Thundering Crimson-Gold Mongol Cavalry Charge + Heavy Saber Finale!
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 560.0
			var g_col := Color(1.0, 0.48, 0.18)
			CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x, Balance.FLOOR_Y), g_col, 1.35)
			AudioManager.play_sfx(&"sfx_genghis_horde", -1.5, 0.96)
			for i in 3:
				_spawn_travel(attacker, "res://assets/sprites/fx/genghis_horde_charge_fx_frames.tres",
					Vector2(attacker.sim_pos.x + dir * 32.0, Balance.FLOOR_Y - 82.0),
					Vector2(dir * (860.0 + float(i) * 70.0), 0.0),
					Vector2(165, 134), 10.5, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 1.82, "delay_frames": i * 7, "life_frames": 68, "knockdown": false, "hitstun": 28,
						"trail_type": &"fire", "trail_color": g_col})
			_spawn_travel(attacker, "res://assets/sprites/fx/genghis_saber_cleave_fx_frames.tres",
				attacker.sim_pos + Vector2(dir * 42.0, -102.0), Vector2(dir * 960.0, 0.0),
				Vector2(185, 165), 19.5, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
					"follow_owner_on_delay": true, "spawn_offset": Vector2(46.0, -102.0),
					"scale": 2.10, "delay_frames": 22, "life_frames": 56, "knockdown": true, "hitstun": 30,
					"trail_type": &"fire", "trail_color": g_col, "impact_shatter": true})
		&"sun_tzu":
			# ART OF WAR: NINE STROKES: Rapid 5-Beat Jade Calligraphy Lattice Blitz + 9-Stroke Starburst Finisher!
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 740.0
			var s_col := Color(0.28, 0.96, 0.66)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12)
			AudioManager.play_sfx(&"sfx_suntzu_seal", -1.5, 0.98)
			for i in 5:
				var is_fin := (i == 4)
				var sy := -102.0 + float(i % 2) * 24.0 - 12.0
				_spawn_travel(attacker, "res://assets/sprites/fx/suntzu_ult_strokes_fx_frames.tres",
					attacker.sim_pos + Vector2(dir * 44.0, sy), Vector2(dir * 380.0, 0.0),
					Vector2(198, 176), 17.0 if is_fin else 8.5, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": not is_fin, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(48.0, sy),
						"scale": 2.20 if is_fin else 1.76, "rotation_deg": float(i % 2) * 24.0 - 12.0,
						"delay_frames": i * 4 + (3 if is_fin else 0), "life_frames": 26,
						"knockdown": is_fin, "hitstun": 28, "trail_type": &"slash", "trail_color": s_col,
						"impact_shatter": is_fin})
		&"jack_the_ripper":
			# WHITECHAPEL CRIMSON FOG: 6-Hit Blistering Shadow-Fog & Silver-Crimson X-Slash Blitz!
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 680.0
			var j_col := Color(0.95, 0.16, 0.24)
			CombatVfx.spawn_dust_puff(effects, attacker.sim_pos, attacker.facing, 12, Color(0.45, 0.08, 0.12, 0.85))
			AudioManager.play_sfx(&"sfx_jack_mist", -1.5, 0.96)
			for i in 6:
				var is_fin := (i == 5)
				var sy := -100.0 + float(i % 2) * 26.0 - 13.0
				_spawn_travel(attacker, "res://assets/sprites/fx/jack_ult_fog_slash_fx_frames.tres",
					attacker.sim_pos + Vector2(dir * 42.0, sy), Vector2(dir * 280.0, 0.0),
					Vector2(185, 170), 16.0 if is_fin else 7.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(46.0, sy),
						"scale": 2.18 if is_fin else 1.72, "rotation_deg": float(i % 2) * 28.0 - 14.0,
						"delay_frames": i * 4 + (3 if is_fin else 0), "life_frames": 22,
						"knockdown": is_fin, "hitstun": 28, "trail_type": &"slash", "trail_color": j_col,
						"impact_shatter": is_fin})
		&"wojtek":
			# MONTE CASSINO BARRAGE: Armored Ammo-Crate Smash -> Polish Salute -> 4 Sky-Raining Detonating Howitzer Shells!
			attacker.hitbox.deactivate()
			# Short planted step-in so Wojtek NEVER slides past his own target zone during the Polish Salute!
			attacker.sim_vel.x = dir * 135.0
			attacker.wojtek_shells = Fighter.WOJTEK_MAX_SHELLS
			attacker._wojtek_morale_frames = 360
			attacker.wojtek_shells_changed.emit(attacker, attacker.wojtek_shells, Fighter.WOJTEK_MAX_SHELLS, true)
			var w_col := Color(0.96, 0.74, 0.24)
			CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x, Balance.FLOOR_Y), w_col, 1.55)
			CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(dir * 42.0, -86.0), w_col, 180.0, 0.28, 0.9, 10.0)
			AudioManager.play_sfx(&"knockdown", 0.5, 0.76)
			camera_rig.add_shake(0.55)
			camera_rig.punch_zoom(0.14)
			# Phase 1: Armored Ammo-Crate Smash opener
			_spawn_travel(attacker, "res://assets/sprites/fx/wojtek_maul_claw_fx_frames.tres",
				attacker.sim_pos + Vector2(dir * 66.0, -86.0), Vector2(dir * 240.0, 0.0),
				Vector2(126, 110), 9.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
					"follow_owner_on_delay": true, "spawn_offset": Vector2(66.0, -86.0),
					"scale": 1.95, "delay_frames": 2, "life_frames": 18, "otg": true,
					"knockdown": false, "hitstun": 34, "impact_shatter": true,
					"trail_type": &"fire", "trail_color": w_col})
			# Phase 2 & 3: Corporal Salute -> 4 huge brass WWII shells dropping accurately ON the opponent (strictly ahead of Wojtek!)
			var opp_x := attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 240.0)
			var ahead_dist := maxf(115.0, (opp_x - attacker.sim_pos.x) * dir + 22.0)
			var base_tx := clampf(attacker.sim_pos.x + dir * ahead_dist, 105.0, stage.arena_width - 105.0)
			var offsets := [0.0, 48.0, -24.0, 18.0]
			# Exact ballistic compensation: fall 560px at vy=1600 -> t=0.35s, vx=240 -> dx=84px so shells hit sx dead-center!
			for i in 4:
				var is_fin := (i == 3)
				var sx := clampf(base_tx + dir * float(offsets[i]), 92.0, stage.arena_width - 92.0)
				_spawn_travel(attacker, "res://assets/sprites/fx/wojtek_shell_proj_fx_frames.tres",
					Vector2(sx - dir * 84.0, Balance.FLOOR_Y - 560.0), Vector2(dir * 240.0, 1600.0),
					Vector2(195 if is_fin else 168, 195 if is_fin else 168),
					14.5 if is_fin else (9.5 if i == 2 else 8.5), &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"scale": 1.32 if is_fin else 1.08, "delay_frames": 8 + i * 7, "life_frames": 48,
						"align_vel_rot": true, "otg": true, "knockdown": is_fin, "hitstun": 34,
						"detonate_fx": "res://assets/sprites/fx/wojtek_artillery_blast_fx_frames.tres",
						"detonate_scale": 2.45 if is_fin else 1.92, "detonate_sfx": &"sfx_wojtek_artillery",
						"trail_type": &"fire", "trail_color": w_col, "impact_shatter": true})
		&"joan_of_arc":
			# CRUSADE OF ORLEANS CHARGE: Grounded Armored Holy Knight Lance Charge + Radiant Blade Finale (ZERO sky-pillars!)
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 680.0
			var jo_col := Color(1.0, 0.88, 0.42)
			CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x, Balance.FLOOR_Y), jo_col, 1.35)
			AudioManager.play_sfx(&"sfx_joan_banner", -1.5, 0.98)
			for i in 3:
				_spawn_travel(attacker, "res://assets/sprites/fx/joan_holy_lance_charge_fx_frames.tres",
					attacker.sim_pos + Vector2(dir * 40.0, -98.0), Vector2(dir * (760.0 + float(i) * 80.0), 0.0),
					Vector2(165, 134), 10.5, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(44.0, -98.0),
						"scale": 1.82, "delay_frames": i * 6, "life_frames": 54, "knockdown": false, "hitstun": 28,
						"trail_type": &"slash", "trail_color": jo_col})
			_spawn_travel(attacker, "res://assets/sprites/fx/joan_radiant_blade_fx_frames.tres",
				attacker.sim_pos + Vector2(dir * 46.0, -104.0), Vector2(dir * 920.0, 0.0),
				Vector2(185, 170), 19.5, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
					"follow_owner_on_delay": true, "spawn_offset": Vector2(52.0, -104.0),
					"scale": 2.15, "delay_frames": 19, "life_frames": 54, "knockdown": true, "hitstun": 30,
					"trail_type": &"slash", "trail_color": jo_col, "impact_shatter": true})
		&"poseidon":
			# ABYSSAL MAELSTROM (MYTHIC GOD): Crushing Deep-Ocean Trident Surge + Towering Abyssal Maelstrom Vortex Finale!
			attacker.hitbox.deactivate()
			var p_col := Color(0.18, 0.86, 0.98)
			CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x, Balance.FLOOR_Y), p_col, 1.50)
			AudioManager.play_sfx(&"sfx_poseidon_kraken", -1.5, 0.96)
			for i in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/poseidon_trident_surge_fx_frames.tres",
					attacker.sim_pos + Vector2(dir * 44.0, -94.0), Vector2(dir * (840.0 + float(i) * 90.0), 0.0),
					Vector2(175, 148), 12.5, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 1.88, "delay_frames": i * 7, "life_frames": 68, "knockdown": false, "hitstun": 28,
						"trail_type": &"slash", "trail_color": p_col})
			var tx_p := clampf(attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 280.0), 95.0, stage.arena_width - 95.0)
			for j in 2:
				var is_fin := (j == 1)
				_spawn_travel(attacker, "res://assets/sprites/fx/poseidon_ult_maelstrom_fx_frames.tres",
					Vector2(clampf(tx_p + dir * float(j) * 48.0, 95.0, stage.arena_width - 95.0), Balance.FLOOR_Y - 120.0),
					Vector2.ZERO, Vector2(190, 210), 20.5 if is_fin else 12.5, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 2.15 if is_fin else 1.85, "delay_frames": 15 + j * 10, "life_frames": 26,
						"knockdown": is_fin, "hitstun": 30, "trail_type": &"slash", "trail_color": p_col,
						"impact_shatter": is_fin})
		&"dev_king":
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 640.0
			CombatVfx.spawn_king_ring_shockwave(effects, attacker.sim_pos + Vector2(0, -104), attacker.facing, true)
			AudioManager.play_sfx(&"parry_clang", 2.0, 1.18)
			for i in 10:
				var is_end := (i == 9)
				var sy := -112.0 + float(i % 3) * 16.0
				var fx_res := "res://assets/sprites/fx/dev_king_haymaker_wave_frames.tres" if is_end else ("res://assets/sprites/fx/dev_king_slip_counter_fx_frames.tres" if (i % 2 == 1) else "res://assets/sprites/fx/dev_king_glove_burst_frames.tres")
				if is_end:
					# Fire tornado erupts cleanly on Punch 10 where King actually lands the uppercut (not Frame 0!)
					_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_king_uppercut_fx_frames.tres",
						Vector2(56.0, -108.0), 1.65, 22, false, 6, false, i * 3, 5)
				_spawn_travel(attacker, fx_res,
					attacker.sim_pos + Vector2(dir * 48.0, sy), Vector2(dir * (220.0 if is_end else 120.0), 0.0),
					Vector2(96, 102) if not is_end else Vector2(132, 136),
					6.0 if not is_end else 24.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": false,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(48.0, sy),
						"scale": 1.22 if not is_end else 1.55, "delay_frames": i * 3, "life_frames": 10 if is_end else 6,
						"wall_bounce": is_end, "knockdown": is_end, "hitstun": 28, "tint": Color.WHITE,
						"trail_type": &"fire", "trail_color": Color(0.90, 0.18, 0.18), "impact_shatter": is_end})

		&"dev_kharl":
			attacker.hitbox.deactivate()
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/aura_dev_kharl_frames.tres", Vector2(0.0, -92.0), 1.65, 44, true, -1, true, 0, 8)
			# Frame 4: Dual-Paddle X-Cross Inferno Ignition Flash!
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", Vector2(8.0, -104.0), 0.86, 12, false, 7, false, 4, 2)
			for i in 12:
				var is_end := (i == 11)
				var sy := -124.0 + float(i % 4) * 18.0
				var d_f := 6 + i * 3
				if is_end:
					_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres",
						Vector2(62.0, -102.0), 1.32, 14, false, 7, false, d_f, 3)
				elif (i % 3 == 0):
					_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres",
						Vector2(48.0, sy), 0.94, 11, false, 6, false, d_f, 2)
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres",
					attacker.sim_pos + Vector2(dir * 52.0, sy), Vector2(dir * (1120.0 + float(i) * 34.0), 0.0),
					Vector2(76, 62) if not is_end else Vector2(142, 118),
					5.5 if not is_end else 22.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(52.0, sy),
						"scale": 0.84 if not is_end else 1.24, "delay_frames": d_f, "life_frames": 68, "align_vel_rot": true,
						"wall_bounce": is_end, "knockdown": is_end, "hitstun": 28, "tint": Color.WHITE,
						"trail_type": &"fire", "trail_color": Color(1.0, 0.44, 0.14), "impact_shatter": is_end})

		&"dev_jenny":
			attacker.hitbox.deactivate()
			attacker.sim_vel = Vector2(-dir * 120.0, -560.0)
			attacker.grounded = false
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/aura_dev_jenny_frames.tres", Vector2(0.0, -92.0), 1.68, 44, true, -1, true, 0, 8)
			var tx := clampf(attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 260.0), 110.0, stage.arena_width - 110.0)
			for i in 6:
				var off_x := (float(i) - 2.5) * 58.0
				var start_s := Vector2(clampf(tx + off_x - dir * 180.0, 60.0, stage.arena_width - 60.0), Balance.FLOOR_Y - 460.0)
				if (i % 2 == 0):
					_spawn_attached_visual(attacker, "res://assets/sprites/fx/dev_jenny_sonic_cone_frames.tres", Vector2(46.0, -84.0), 1.05, 12, false, 6, false, 4 + i * 4, 2)
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_shuttlecock_frames.tres",
					start_s, Vector2(dir * 520.0, 1260.0), Vector2(100, 92), 9.5, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false, "homing_strength": 6.5, "align_vel_rot": true,
						"scale": 1.32, "delay_frames": 4 + i * 4, "life_frames": 38,
						"knockdown": false, "hitstun": 26, "tint": Color.WHITE,
						"trail_type": &"frost", "trail_color": Color(0.22, 0.85, 1.0), "impact_shatter": false})
			_spawn_visual("res://assets/sprites/fx/dev_jenny_court_grid_frames.tres", Vector2(tx, Balance.FLOOR_Y - 30.0), attacker.facing, 1.85, 22, false, 1.0, 28, 5)
			_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres",
				Vector2(tx, Balance.FLOOR_Y - 76.0), Vector2.ZERO, Vector2(260, 220), 26.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
					"scale": 2.15, "delay_frames": 30, "life_frames": 24, "knockdown": true,
					"tint": Color.WHITE, "trail_type": &"frost", "trail_color": Color(0.22, 0.85, 1.0), "impact_shatter": true})

		&"dev_hans":
			attacker.hitbox.deactivate()
			_spawn_attached_visual(attacker, "res://assets/sprites/fx/aura_dev_hans_frames.tres", Vector2(0.0, -96.0), 1.78, 138, true, -1, true, 0, 12)
			attacker.hans_pump_stacks = 5
			attacker.hans_pump_decay = 300
			attacker.hans_pose_invuln_frames = 156  # Completely untouchable during his 2.4s 5-Pose Olympia Routine!
			attacker.hans_pose_hold_frames = 136    # Holds dramatic poses visibly before & during every energy burst!
			var tx := clampf(attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 260.0), 100.0, stage.arena_width - 100.0)
			# Dramatic Olympia spotlight BEHIND Hans anchored flush to his feet (zero floor bleed, crystal-clear fighters!)
			var hans_spot_sc := 1.38
			_spawn_visual("res://assets/sprites/fx/dev_hans_spotlight_beam_frames.tres",
				Vector2(attacker.sim_pos.x, Balance.FLOOR_Y - 253.0 * hans_spot_sc), 1, hans_spot_sc, 138, true, 0.26, 0, -1)
			CombatVfx.spawn_shockwave_ring(effects, attacker.sim_pos + Vector2(0, -104), Color(1.0, 0.86, 0.26), 240.0, 0.30, 0.85, 13.0)
			CombatVfx.spawn_ground_shatter(effects, Vector2(attacker.sim_pos.x, Balance.FLOOR_Y), Color(1.0, 0.84, 0.24), 1.55)
			CombatVfx.spawn_radial_burst(effects, attacker.sim_pos + Vector2(0, -118), Color(1.0, 0.92, 0.38), 18, 420.0, 0.26)
			for i in 5:
				var is_end := (i == 4)
				var px := clampf(tx + (float(i % 3) - 1.0) * 35.0, 95.0, stage.arena_width - 95.0) if not is_end else tx
				var dly := 24 + i * 22  # Pose FIRST (24f), then each pose fires ONE staggered spotlight + pillar!
				var u_spot_sc := 1.45 if is_end else 1.25
				var u_pil_sc := 1.55 if is_end else 1.30
				_spawn_visual("res://assets/sprites/fx/dev_hans_spotlight_beam_frames.tres",
					Vector2(px, Balance.FLOOR_Y - 253.0 * u_spot_sc), 1, u_spot_sc, 24 if is_end else 20, true, 0.26 if is_end else 0.20, maxi(0, dly - 12), -1)
				_spawn_visual("res://assets/sprites/fx/dev_hans_olympia_pillar_frames.tres",
					Vector2(px, Balance.FLOOR_Y - 125.0 * u_pil_sc), 1, u_pil_sc, 18, true, 0.54 if is_end else 0.40, dly, -1)
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres",
					Vector2(px, Balance.FLOOR_Y - 104.0), Vector2.ZERO,
					Vector2(400, 290) if is_end else Vector2(230, 225),
					32.0 if is_end else 14.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 2.15 if is_end else 1.65, "delay_frames": dly, "life_frames": 17,
						"guard_crush": is_end, "knockdown": is_end, "hitstun": 30, "tint": Color(1.0, 1.0, 1.0, 0.72 if is_end else 0.54),
						"trail_color": Color(1.0, 0.84, 0.24), "impact_shatter": true})

		&"dev_kei":
			attacker.hitbox.deactivate()
			_play_kei_one_piece_impact()
			_spawn_visual("res://assets/sprites/fx/kei_ground_eruption_frames.tres", attacker.sim_pos + Vector2(0, -28.0), attacker.facing, 2.35, 24, false)
			if ultimate_showdown_frames > 0:
				# Ultimate Clash: unleashes a relentless barrage of Hell Flame Crescent Slashing Waves!
				var slash_tilts := [-14.0, 12.0, -10.0, 14.0, -8.0, 0.0]
				for i in 6:
					var is_end := (i == 5)
					# Cleaves are now nearly Monster-Kei sized (visual + hitbox), centred high enough to span floor-to-above-head.
					_spawn_travel(attacker, "res://assets/sprites/fx/kei_monster_cleave_frames.tres",
						attacker.sim_pos + Vector2(dir * (55.0 + float(i) * 34.0), -150.0 + float(i % 2) * 18.0 - 9.0),
						Vector2(dir * (1080.0 + float(i) * 40.0), 0.0), Vector2(380, 320) if not is_end else Vector2(440, 380), 15.0 if not is_end else 26.0, &"ultimate",
						{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
							"rotation_deg": slash_tilts[i],
							"scale": 4.3 if not is_end else 5.2, "delay_frames": i * 4, "life_frames": 62,
							"knockdown": is_end, "launcher": is_end, "launch_vel": Vector2(dir * 340.0, -880.0),
							"tint": Color.WHITE, "trail_type": &"slash", "trail_color": Color(0.55, 0.03, 0.06),
							"impact_shatter": true})

		_:
			# NAI KHANOM TOM (Ten Champions Flurry — advancing Muay Boran blitz -> Blazing Golden Tiger Roar!):
			# Keeps Nai's sprite silhouette clean on quick flurry punches, then unleashes the roaring Tiger cleanly ahead!
			attacker.hitbox.deactivate()
			attacker.sim_vel.x = dir * 540.0
			for i in 7:
				var is_finisher := (i == 6)
				var is_tiger := (i == 3 or is_finisher)
				var y_var := -108.0 if is_tiger else (-116.0 + float(i % 3) * 20.0)
				var col := Color.WHITE if is_tiger else Color(0.98, 0.84, 0.30)
				var fx_res := "res://assets/sprites/fx/naikhanomtom_tiger_aura_frames.tres" if is_tiger else "res://assets/sprites/fx/hit_spark_light_frames.tres"
				_spawn_travel(attacker, fx_res,
					attacker.sim_pos + Vector2(dir * (70.0 if is_tiger else 52.0), y_var),
					Vector2(dir * (480.0 if is_tiger else 390.0), 0.0), Vector2(175, 165) if is_finisher else Vector2(158, 152),
					6.5 if not is_finisher else 16.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": true, "additive": not is_tiger,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(72.0 if is_tiger else 54.0, y_var),
						"scale": (2.65 if is_finisher else 2.15) if is_tiger else 1.18,
						"delay_frames": i * 3, "life_frames": 38 if is_tiger else 16,
						"knockdown": is_finisher, "hitstun": 26, "tint": col,
						"trail_type": &"dust", "trail_color": Color(1.0, 0.68, 0.24),
						"impact_shatter": is_finisher})

	# OVERDRIVE SHOWDOWN ENHANCEMENT! During an Ultimate Clash, BOTH fighters unleash
	# an AWAKENED, massively stronger version of their Ultimate with bonus waves & anime Impact Frames!
	if ultimate_showdown_frames > 0:
		_spawn_overdrive_clash_bonus(attacker)


func _spawn_overdrive_clash_bonus(attacker: Fighter) -> void:
	var id := attacker.data.id
	var dir := float(attacker.facing)
	var col := attacker.data.accent_color
	var origin := attacker.sim_pos + Vector2(dir * 52.0, -106.0)
	camera_rig.add_shake(1.15)
	camera_rig.punch_zoom(0.22)
	CombatVfx.spawn_shockwave_ring(effects, origin, Color(1.0, 0.92, 0.44), 310.0, 0.44, 1.0, 14.0)
	CombatVfx.spawn_lightning_arc(effects, origin + Vector2(-95, -80), origin + Vector2(95, 80), col, 0.40, 10.0, 4)
	CombatVfx.spawn_radial_burst(effects, origin, Color(1.0, 0.94, 0.52), 28, 660.0, 0.42)
	if _showdown_impact_cd <= 0:
		CombatVfx.spawn_impact_frame(effects, origin, col, 0.09)
		_showdown_impact_cd = 10

	match id:
		&"zeus":
			var tx := attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 260.0)
			_spawn_sky_strike(attacker, "res://assets/sprites/fx/zeus_sky_bolt_frames.tres",
				"res://assets/sprites/fx/zeus_ground_electricity_frames.tres", clampf(tx + dir * 120.0, 95.0, stage.arena_width - 95.0), 16.0, 18, false)
			_spawn_sky_strike(attacker, "res://assets/sprites/fx/zeus_sky_bolt_frames.tres",
				"res://assets/sprites/fx/zeus_ground_electricity_frames.tres", clampf(tx, 95.0, stage.arena_width - 95.0), 20.0, 26, true)
		&"simo_hayha":
			var muzzle := attacker.sim_pos + Vector2(dir * 32.0, -108.0)
			var end_pt := Vector2(stage.arena_width if dir > 0.0 else 0.0, muzzle.y)
			CombatVfx.spawn_sniper_beam(effects, muzzle, end_pt, Color(1.0, 0.94, 0.52), 0.62, 34.0)
			_spawn_travel(attacker, "res://assets/sprites/fx/simo_tracer_frames.tres",
				muzzle, Vector2(dir * 2100.0, 0.0), Vector2(300, 145), 18.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true, "scale": 2.9,
					"delay_frames": 9, "life_frames": 60, "knockdown": true, "hitstun": 32,
					"trail_type": &"frost", "trail_color": Color(1.0, 0.94, 0.56), "impact_shatter": true})
		&"julius_caesar":
			for k in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/caesar_legionary_frames.tres",
					Vector2(attacker.sim_pos.x - dir * (20.0 + float(k) * 40.0), Balance.FLOOR_Y - 82.0),
					Vector2(dir * 780.0, 0.0), Vector2(138, 178), 11.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false, "scale": 2.05,
						"delay_frames": 22 + k * 5, "life_frames": 135, "knockdown": k == 1, "hitstun": 30,
						"trail_type": &"dust", "trail_color": Color(1.0, 0.88, 0.38), "impact_shatter": true})
		&"musashi":
			for k in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/musashi_slash_frames.tres",
					attacker.sim_pos + Vector2(dir * 42.0, -104.0), Vector2(dir * 380.0, 0.0), Vector2(245, 215), 14.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(46.0, -104.0),
						"scale": 2.95, "rotation_deg": -24.0 if k == 0 else 24.0,
						"delay_frames": 18 + k * 5, "life_frames": 24, "knockdown": k == 1, "hitstun": 32,
						"tint": Color(1.0, 0.30, 0.32), "trail_color": Color(1.0, 0.32, 0.34), "launch_slash": true, "impact_shatter": true})
		&"ragnar":
			_spawn_travel(attacker, "res://assets/sprites/fx/thor_shockwave_frames.tres",
				Vector2(attacker.sim_pos.x + dir * 48.0, Balance.FLOOR_Y - 96.0),
				Vector2(dir * 520.0, 0.0), Vector2(340, 250), 16.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
					"follow_owner_on_delay": true, "floor_locked": true, "spawn_offset": Vector2(48.0, -96.0),
					"scale": 3.0, "delay_frames": 22, "life_frames": 30,
					"knockdown": false, "launcher": true, "launch_vel": Vector2(145.0, -1240.0),
					"hitstun": 50, "hitstop": 12, "trail_type": &"fire", "trail_color": Color(1.0, 0.62, 0.20),
					"launch_slash": true, "impact_shatter": true})
		&"leonidas":
			# Awakened One-By-One 16-Bit Golden Spear Storm during Overdrive Clash!
			var od_offs: Array[Vector2] = [
				Vector2(14.0, -148.0), Vector2(24.0, -86.0), Vector2(8.0, -124.0),
				Vector2(20.0, -162.0), Vector2(26.0, -104.0),
			]
			var od_angs: Array[float] = [0.0, -3.0, 4.0, 22.0, 0.0]
			for k in od_offs.size():
				var is_end := (k == od_offs.size() - 1)
				_spawn_travel(attacker, "res://assets/sprites/fx/leonidas_single_spear_frames.tres",
					attacker.sim_pos + Vector2(dir * od_offs[k].x, od_offs[k].y),
					Vector2(dir * 920.0, 260.0 if od_angs[k] > 10.0 else 0.0),
					Vector2(215, 155), 6.0 if not is_end else 10.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"follow_owner_on_delay": true, "spawn_offset": od_offs[k],
						"scale": 3.05 if is_end else 2.45, "rotation_deg": od_angs[k],
						"delay_frames": 27 + k * 3, "life_frames": 24,
						"knockdown": is_end, "hitstun": 30, "tint": Color.WHITE,
						"trail_type": &"fire", "trail_color": Color(1.0, 0.84, 0.30),
						"launch_phalanx": true, "launch_pillar": is_end,
						"impact_shatter": is_end})
		&"lapu_lapu":
			for k in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/lapulapu_arc_frames.tres",
					attacker.sim_pos + Vector2(dir * 38.0, -102.0), Vector2(dir * 940.0, 0.0), Vector2(210, 195), 13.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(38.0, -102.0),
						"scale": 2.85, "delay_frames": 21 + k * 5, "life_frames": 84, "knockdown": k == 1, "hitstun": 30,
						"trail_type": &"slash", "trail_color": Color(0.32, 0.98, 0.92), "launch_slash": true, "impact_shatter": true})
		&"thor":
			var tx := attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 240.0)
			_spawn_sky_strike(attacker, "res://assets/sprites/fx/thor_bifrost_pillar_fx_frames.tres",
				"res://assets/sprites/fx/thor_shockwave_frames.tres", clampf(tx, 95.0, stage.arena_width - 95.0), 18.0, 22, true)
		&"susanoo":
			_spawn_travel(attacker, "res://assets/sprites/fx/susanoo_sword_wave_frames.tres",
				attacker.sim_pos + Vector2(dir * 40.0, -106.0), Vector2(dir * 980.0, 0.0), Vector2(225, 210), 17.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
					"follow_owner_on_delay": true, "spawn_offset": Vector2(40.0, -106.0),
					"scale": 3.0, "delay_frames": 27, "life_frames": 80, "knockdown": true, "hitstun": 32,
					"trail_type": &"slash", "trail_color": Color(0.45, 0.88, 1.0), "launch_slash": true, "impact_shatter": true})
		&"anubis":
			_spawn_travel(attacker, "res://assets/sprites/fx/anubis_spirit_hand_frames.tres",
				attacker.sim_pos + Vector2(dir * 38.0, -100.0), Vector2(dir * 860.0, 0.0), Vector2(215, 200), 18.0, &"ultimate",
				{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
					"follow_owner_on_delay": true, "spawn_offset": Vector2(38.0, -100.0),
					"scale": 2.9, "delay_frames": 22, "life_frames": 86, "knockdown": true, "hitstun": 32,
					"trail_type": &"fire", "trail_color": Color(0.84, 0.42, 1.0), "impact_shatter": true})
		&"crazy_horse":
			for k in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/crazyhorse_spirit_charge_frames.tres",
					attacker.sim_pos + Vector2(dir * 72.0, -102.0), Vector2(dir * 720.0, 0.0), Vector2(230, 200), 14.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(72.0, -102.0),
						"scale": 2.85, "delay_frames": 18 + k * 5, "life_frames": 38, "knockdown": k == 1, "hitstun": 32,
						"tint": Color.WHITE, "trail_type": &"dust", "trail_color": Color(0.98, 0.88, 0.56),
						"impact_shatter": true})
		&"magellan", &"genghis_khan", &"sun_tzu", &"jack_the_ripper", &"joan_of_arc", &"poseidon", &"wojtek":
			var efx := "res://assets/sprites/fx/wojtek_artillery_blast_fx_frames.tres" if id == &"wojtek" else ("res://assets/sprites/fx/exp_poseidon_wave_frames.tres" if id == &"poseidon" else ("res://assets/sprites/fx/exp_magellan_broadside_frames.tres" if id == &"magellan" else ("res://assets/sprites/fx/exp_genghis_arrows_frames.tres" if id == &"genghis_khan" else ("res://assets/sprites/fx/exp_joan_radiance_frames.tres" if id == &"joan_of_arc" else ("res://assets/sprites/fx/exp_suntzu_jade_frames.tres" if id == &"sun_tzu" else "res://assets/sprites/fx/exp_jack_mist_frames.tres")))))
			for k in 2:
				_spawn_travel(attacker, efx,
					attacker.sim_pos + Vector2(dir * (68.0 + float(k) * 44.0), -104.0), Vector2(dir * 860.0, 0.0), Vector2(220, 190), 16.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 2.70, "delay_frames": 14 + k * 6, "life_frames": 54, "knockdown": k == 1, "hitstun": 30,
						"tint": col, "trail_type": &"fire", "trail_color": col, "impact_shatter": true})
		&"dev_kei":
			for k in 3:
				_spawn_travel(attacker, "res://assets/sprites/fx/kei_explosion_frames.tres",
					attacker.sim_pos + Vector2(dir * (80.0 + float(k) * 75.0), -108.0), Vector2(dir * 780.0, 0.0), Vector2(260, 240), 18.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"scale": 3.4, "delay_frames": 10 + k * 5, "life_frames": 38, "knockdown": k == 2, "hitstun": 34,
						"launcher": true, "launch_vel": Vector2(dir * 420.0, -1040.0),
						"tint": Color.WHITE, "trail_type": &"fire", "trail_color": Color(1.0, 0.44, 0.08),
						"impact_shatter": true})
			_spawn_visual("res://assets/sprites/fx/kei_ground_eruption_frames.tres", attacker.sim_pos + Vector2(dir * 120.0, -36.0), attacker.facing, 2.6, 26, false)
		&"dev_king":
			for k in 3:
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_king_haymaker_wave_frames.tres",
					attacker.sim_pos + Vector2(dir * (65.0 + float(k) * 45.0), -106.0), Vector2(dir * 820.0, 0.0), Vector2(230, 200), 14.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"scale": 1.95 if k == 2 else 1.55, "delay_frames": 8 + k * 5, "life_frames": 36, "knockdown": k == 2, "hitstun": 32,
						"tint": Color.WHITE, "trail_type": &"fire", "trail_color": Color(0.95, 0.16, 0.20), "impact_shatter": true})
		&"dev_kharl":
			for k in 4:
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres",
					attacker.sim_pos + Vector2(dir * 65.0, -112.0 + float(k) * 14.0), Vector2(dir * (1020.0 + float(k) * 55.0), 0.0), Vector2(118, 96), 11.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false, "align_vel_rot": true,
						"scale": 1.15 if k == 3 else 0.92, "delay_frames": 6 + k * 4, "life_frames": 44, "knockdown": k == 3, "hitstun": 30,
						"tint": Color.WHITE, "trail_type": &"fire", "trail_color": Color(1.0, 0.44, 0.14), "impact_shatter": true})
		&"dev_jenny":
			for k in 3:
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres",
					attacker.sim_pos + Vector2(dir * 70.0, -108.0), Vector2(dir * 860.0, 0.0), Vector2(215, 195), 13.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"scale": 1.75 if k == 2 else 1.35, "delay_frames": 6 + k * 5, "life_frames": 36, "knockdown": k == 2, "hitstun": 30,
						"tint": Color.WHITE, "trail_type": &"frost", "trail_color": Color(0.22, 0.88, 1.0), "impact_shatter": true})
		&"dev_hans":
			var htx := clampf(attacker.opponent.sim_pos.x if attacker.opponent != null else (attacker.sim_pos.x + dir * 240.0), 95.0, stage.arena_width - 95.0)
			for k in 2:
				_spawn_visual("res://assets/sprites/fx/dev_hans_spotlight_beam_frames.tres", Vector2(htx, Balance.FLOOR_Y - 253.0 * 1.35), 1, 1.35, 20, true, 0.24, k * 10, -1)
				_spawn_travel(attacker, "res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres",
					Vector2(htx, Balance.FLOOR_Y - 104.0), Vector2.ZERO, Vector2(280, 240), 18.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": true,
						"scale": 1.75, "delay_frames": 10 + k * 10, "life_frames": 17, "knockdown": k == 1, "hitstun": 32,
						"tint": Color(1.0, 1.0, 1.0, 0.62), "trail_color": Color(1.0, 0.84, 0.24), "impact_shatter": true})
		_:
			for k in 2:
				_spawn_travel(attacker, "res://assets/sprites/fx/naikhanomtom_tiger_aura_frames.tres",
					attacker.sim_pos + Vector2(dir * 70.0, -104.0), Vector2(dir * 540.0, 0.0), Vector2(220, 195), 12.0, &"ultimate",
					{"is_ultimate": true, "cancel_on_owner_hit": false, "additive": false,
						"follow_owner_on_delay": true, "spawn_offset": Vector2(70.0, -104.0),
						"scale": 2.75, "delay_frames": 20 + k * 4, "life_frames": 36, "knockdown": k == 1, "hitstun": 30,
						"tint": Color.WHITE, "trail_type": &"dust", "trail_color": Color(1.0, 0.62, 0.24),
						"impact_shatter": true})


func _spawn_travel(attacker: Fighter, fx_path: String, pos: Vector2, vel: Vector2, size: Vector2, dmg: float, move_id: StringName, opts: Dictionary) -> void:
	# Prevent point-blank Melee + Projectile double-dip damage spikes on projectile-spawning skills!
	if attacker != null and Balance.SKILL_COOLDOWNS.has(move_id) and not bool(opts.get("is_ultimate", false)):
		if attacker.hitbox.active and attacker._melee_proj_scaled_serial != attacker.attack_serial:
			attacker._melee_proj_scaled_serial = attacker.attack_serial
			attacker.hitbox.damage *= 0.52
	var final_size := size
	var final_dmg := dmg
	var final_opts := opts
	if bool(opts.get("is_ultimate", false)) and ultimate_showdown_frames > 0:
		# Overdrive Showdown amplifies EVERY Ultimate projectile's scale, reach & raw power!
		final_size = size * 1.22
		final_dmg = dmg * 1.24
		final_opts = opts.duplicate()
		final_opts["scale"] = float(opts.get("scale", 1.75)) * 1.24
		final_opts["impact_shatter"] = true
	# Monster Form (King Crimson) damage boost: skills AND the Ultimate Clash cleaves hit harder too.
	if attacker != null and attacker.data != null and attacker.data.id == &"dev_kei" and attacker.kei_monster_frames > 0:
		final_dmg *= Fighter.KEI_MONSTER_DAMAGE_MULT
	var p := PROJECTILE_SCRIPT.new() as Projectile
	p.setup_travel(attacker, fx_path, pos, vel, final_size, final_dmg, move_id, final_opts)
	effects.add_child(p)
	projectiles.append(p)


func _spawn_sky_strike(attacker: Fighter, bolt_path: String, tele_path: String, target_x: float, dmg: float, delay: int, does_knockdown: bool = true) -> void:
	var final_dmg := dmg * (1.24 if ultimate_showdown_frames > 0 else 1.0)
	var p := PROJECTILE_SCRIPT.new() as Projectile
	p.setup_sky_strike(attacker, bolt_path, tele_path, target_x, final_dmg, delay, &"ultimate", does_knockdown)
	if ultimate_showdown_frames > 0:
		p.box_size *= 1.24
	effects.add_child(p)
	projectiles.append(p)


func _on_seize_started(attacker: Fighter, defender: Fighter) -> void:
	if attacker == null or defender == null or attacker.data == null:
		return
	var g_move: StringName = attacker.active_grab_move
	if g_move == &"seize" or g_move == &"":
		return
	_spawn_champion_grapple_signature(attacker, defender, g_move)


func _spawn_kinetic_visual(fx_path: String, pos: Vector2, dir: int, scale_val: float, life: int, additive: bool, mode: StringName, opts: Dictionary = {}) -> void:
	var p := PROJECTILE_SCRIPT.new() as Projectile
	p.setup_kinetic_visual(fx_path, pos, dir, scale_val, life, additive, mode, opts)
	effects.add_child(p)
	projectiles.append(p)


func _spawn_champion_grapple_signature(attacker: Fighter, defender: Fighter, g_move: StringName) -> void:
	var cid: StringName = attacker.data.id
	var spec: Dictionary = GrappleCatalog.get_kinetic(cid, g_move)
	if spec.is_empty():
		return
	var mode: StringName = spec.get("mode", &"charge_dash")
	var fx_path: String = String(spec.get("fx", ""))
	if mode == &"pure_impact":
		var p_col: Color = spec.get("color", Color(1.0, 0.85, 0.35))
		var p_zm: float = float(spec.get("zoom", 0.07))
		var p_vfx: String = String(spec.get("vfx", "impact_ring"))
		if p_zm > 0.0:
			camera_rig.punch_zoom(p_zm)
		if p_vfx == "floor_crack":
			CombatVfx.spawn_ground_shatter(effects, Vector2(defender.sim_pos.x, Balance.FLOOR_Y), p_col, 1.05)
			CombatVfx.spawn_shockwave_ring(effects, Vector2(defender.sim_pos.x, Balance.FLOOR_Y), p_col, 118.0, 0.22, 0.28, 7.0)
		elif p_vfx == "slash_flash":
			CombatVfx.spawn_slash_arc(effects, defender.sim_pos + Vector2(0.0, -96.0), attacker.facing, p_col, 108.0, -1.35, 1.25, 12.0, 0.18)
		elif p_vfx == "dash_dust":
			CombatVfx.spawn_dust_puff(effects, Vector2(attacker.sim_pos.x, Balance.FLOOR_Y), attacker.facing, 6)
			CombatVfx.spawn_shockwave_ring(effects, defender.sim_pos + Vector2(0.0, -94.0), p_col, 92.0, 0.18, 0.65, 6.0)
		else:
			CombatVfx.spawn_shockwave_ring(effects, defender.sim_pos + Vector2(0.0, -94.0), p_col, 96.0, 0.20, 0.55, 6.0)
		return
	if fx_path == "":
		return
	var additive: bool = bool(spec.get("add", true))
	var sc: float = float(spec.get("scale", 1.85))
	var col: Color = spec.get("color", Color(1.0, 0.85, 0.35))
	var zm: float = float(spec.get("zoom", 0.08))
	var dir: int = attacker.facing
	var fdir: float = float(dir)
	var atk_pos: Vector2 = attacker.sim_pos
	var def_pos: Vector2 = defender.sim_pos
	var mid_pos: Vector2 = (atk_pos + def_pos) * 0.5
	var floor_y: float = Balance.FLOOR_Y
	var is_air: bool = (g_move == &"grab_air")
	var base_y: float = (def_pos.y - 92.0) if is_air else (floor_y - 98.0)
	var g_info: Dictionary = Balance.ATTACKS.get(g_move, {})
	var g_bonus: float = 1.15 if cid in Balance.TRUE_GRAPPLERS else 1.0
	var total_grab_dmg: float = float(g_info.get("base_damage", 20.0)) * g_bonus
	var hit_beat_dmg: float = total_grab_dmg * 0.40

	if zm > 0.0:
		camera_rig.punch_zoom(zm)

	match mode:
		&"pincer_converge":
			var imp: int = int(spec.get("impact", 11))
			var l_start := Vector2(def_pos.x - 210.0, base_y)
			var l_tgt := Vector2(def_pos.x - 26.0, base_y)
			var r_start := Vector2(def_pos.x + 210.0, base_y)
			var r_tgt := Vector2(def_pos.x + 26.0, base_y)
			_spawn_kinetic_visual(fx_path, l_start, 1, sc, 26, additive, &"pincer_converge", {
				"center": l_start, "target": l_tgt, "vel": Vector2(140.0, 0.0), "impact_tick": imp, "color": col, "delay": 2,
				"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg * (0.52 if mode == &"pincer_converge" else 1.0),
			})
			_spawn_kinetic_visual(fx_path, r_start, -1, sc, 26, additive, &"pincer_converge", {
				"center": r_start, "target": r_tgt, "vel": Vector2(-140.0, 0.0), "impact_tick": imp, "color": col, "delay": 2,
				"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg * (0.52 if mode == &"pincer_converge" else 1.0),
			})
		&"charge_dash":
			var imp: int = int(spec.get("impact", 11))
			var c_start := Vector2(def_pos.x - fdir * 195.0, base_y)
			var c_tgt := Vector2(def_pos.x + fdir * 18.0, base_y)
			_spawn_kinetic_visual(fx_path, c_start, dir, sc, 26, additive, &"charge_dash", {
				"center": c_start, "target": c_tgt, "vel": Vector2(fdir * 210.0, 0.0), "impact_tick": imp, "color": col, "delay": 2,
				"spin_dps": float(spec.get("spin_dps", 0.0)),
				"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg,
			})
		&"sky_drop":
			var cnt: int = int(spec.get("count", 1))
			var rot_d: float = float(spec.get("rot_deg", 0.0))
			var sp_dps: float = float(spec.get("spin_dps", 0.0))
			var alp: float = float(spec.get("alpha", 1.0))
			for k in cnt:
				var ox: float = (float(k) - float(cnt - 1) * 0.5) * 52.0
				var tgt_y: float = (def_pos.y - 68.0) if is_air else (floor_y - 88.0)
				_spawn_kinetic_visual(fx_path, Vector2(def_pos.x + ox, tgt_y - 240.0), dir, sc, 26, additive, &"sky_drop", {
					"vel": Vector2(0.0, 520.0), "gravity": 3200.0, "target": Vector2(def_pos.x + ox, tgt_y),
					"color": col, "delay": 1 + k * 2, "rot_deg": rot_d, "spin_dps": sp_dps, "alpha": alp,
					"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg / float(maxi(1, cnt)),
				})
		&"floor_erupt":
			var cnt: int = int(spec.get("count", 1))
			var rot_d: float = float(spec.get("rot_deg", 0.0))
			var on_atk: bool = bool(spec.get("on_attacker", false))
			var anchor_x: float = atk_pos.x if on_atk else def_pos.x
			for k in cnt:
				var ox: float = float(k) * fdir * 78.0
				var tgt_y: float = (def_pos.y - 80.0) if is_air else (floor_y - 96.0)
				_spawn_kinetic_visual(fx_path, Vector2(anchor_x + ox, tgt_y + 64.0), dir, sc, 26, additive, &"floor_erupt", {
					"center": Vector2(anchor_x + ox, tgt_y), "target": Vector2(anchor_x + ox, tgt_y),
					"color": col, "delay": 3 + k * 5, "rot_deg": rot_d,
					"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg / float(maxi(1, cnt)),
				})
		&"orbit_swirl":
			var orb_r: Vector2 = spec.get("orbit_r", Vector2(84.0, 30.0))
			var sp_dps: float = float(spec.get("spin_dps", 0.0))
			var ctr := Vector2(def_pos.x, base_y)
			_spawn_kinetic_visual(fx_path, ctr + Vector2(orb_r.x, 0.0), dir, sc, 26, additive, &"orbit_swirl", {
				"center": ctr, "orbit_r": orb_r, "orbit_angle": 0.0, "orbit_speed": 11.5,
				"spin_dps": sp_dps, "color": col, "delay": 2,
				"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg,
			})
		&"boomerang":
			var sp_dps: float = float(spec.get("spin_dps", 820.0))
			_spawn_kinetic_visual(fx_path, Vector2(atk_pos.x + fdir * 20.0, base_y - 14.0), dir, sc, 26, additive, &"boomerang", {
				"vel": Vector2(fdir * 760.0, -70.0), "accel": Vector2(-fdir * 2600.0, 180.0),
				"target": Vector2(def_pos.x, base_y), "spin_dps": sp_dps, "impact_tick": 14, "color": col, "delay": 2,
				"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg,
			})
		&"beam_strike":
			var spd: float = float(spec.get("speed", 360.0))
			_spawn_kinetic_visual(fx_path, Vector2(mid_pos.x, base_y), dir, sc, 22, additive, &"beam_strike", {
				"vel": Vector2(fdir * spd, 0.0), "target": Vector2(def_pos.x, base_y), "color": col, "delay": 4,
				"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg,
			})
			if spec.has("fx2"):
				_spawn_kinetic_visual(String(spec["fx2"]), Vector2(def_pos.x, base_y), dir, sc * 0.95, 16, true, &"beam_strike", {
					"vel": Vector2(fdir * 480.0, 0.0), "target": Vector2(def_pos.x + fdir * 40.0, base_y), "color": col, "delay": 9,
				})
		&"blink_ghost":
			for g in 3:
				var t_frac := float(g) / 2.0
				var gx := lerpf(atk_pos.x, def_pos.x + fdir * 52.0, t_frac)
				var gy := base_y - sin(t_frac * PI) * 34.0
				_spawn_kinetic_visual(fx_path, Vector2(gx, gy), dir, sc * (0.88 + t_frac * 0.12), 14, additive, &"blink_ghost", {
					"vel": Vector2(fdir * 90.0, 0.0), "alpha": 0.78 - t_frac * 0.18, "color": col, "delay": 1 + g * 3,
					"attacker": attacker, "defender": defender, "beat_dmg": hit_beat_dmg if g == 2 else 0.0,
				})
			if spec.has("fx2"):
				var fx2_add: bool = bool(spec.get("fx2_add", true))
				var b_start := Vector2(def_pos.x + fdir * 165.0, base_y)
				var b_tgt := Vector2(def_pos.x, base_y)
				_spawn_kinetic_visual(String(spec["fx2"]), b_start, -dir, sc, 22, fx2_add, &"charge_dash", {
					"center": b_start, "target": b_tgt, "vel": Vector2(-fdir * 160.0, 0.0), "impact_tick": 9, "color": col, "delay": 6,
				})


func _on_grapple_impact(attacker: Fighter, _defender: Fighter, kind: StringName, pos: Vector2, color: Color) -> void:
	# Strictly match attacker's native accent color — zero generic blue luminescent glow!
	var native_col: Color = attacker.data.accent_color if (attacker != null and attacker.data != null) else color
	var atk_dir: int = attacker.facing if attacker != null else 1
	if attacker != null and attacker.data != null and attacker.data.id == &"dev_kharl":
		if kind == &"slam":
			_spawn_visual("res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", pos, atk_dir, 1.08, 12, false)
			_spawn_visual("res://assets/sprites/fx/dev_kharl_court_shock_fx_frames.tres", Vector2(pos.x, Balance.FLOOR_Y - 18.0), atk_dir, 1.04, 13, false)
		elif kind == &"ballistic":
			_spawn_visual("res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", pos, atk_dir, 0.96, 12, false)
		else:
			_spawn_visual("res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", pos, atk_dir, 0.86, 11, false)
	elif attacker != null and attacker.data != null and attacker.data.id == &"dev_jenny":
		if kind == &"slam":
			_spawn_visual("res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres", pos, atk_dir, 1.12, 13, false)
			_spawn_visual("res://assets/sprites/fx/dev_jenny_court_grid_frames.tres", Vector2(pos.x, Balance.FLOOR_Y - 24.0), atk_dir, 1.08, 14, false)
		else:
			_spawn_visual("res://assets/sprites/fx/dev_jenny_sonic_cone_frames.tres", pos, atk_dir, 0.92, 11, false)
	if kind == &"slam":
		CombatVfx.spawn_ground_shatter(effects, Vector2(pos.x, Balance.FLOOR_Y), native_col, 1.15)
		CombatVfx.spawn_shockwave_ring(effects, Vector2(pos.x, Balance.FLOOR_Y), native_col, 145.0, 0.24, 0.28, 8.0)
		CombatVfx.spawn_dust_puff(effects, Vector2(pos.x, Balance.FLOOR_Y), atk_dir, 6)
		camera_rig.add_shake(0.54)
		camera_rig.punch_zoom(0.09)
		hitstop_frames = maxi(hitstop_frames, 4)
	else:
		CombatVfx.spawn_shockwave_ring(effects, pos, native_col, 96.0, 0.18, 0.65, 6.0)
		CombatVfx.spawn_slash_arc(effects, pos, atk_dir, native_col, 76.0, -1.1, 1.1, 9.0, 0.14)
		camera_rig.add_shake(0.24)


func _spawn_visual(fx_path: String, pos: Vector2, dir: int, scale_val: float, life: int, additive: bool = true, alpha: float = 1.0, delay_frames: int = 0, z_idx: int = 6) -> void:
	var p := PROJECTILE_SCRIPT.new() as Projectile
	p.setup_visual(fx_path, pos, dir, scale_val, life, additive)
	p.z_index = z_idx
	p.visual_base_alpha = alpha
	if delay_frames > 0:
		p.delay_frames = delay_frames
		p.visible = false
	if alpha < 1.0:
		p.modulate.a = alpha
	effects.add_child(p)
	projectiles.append(p)


func _spawn_attached_visual(owner: Fighter, fx_path: String, offset: Vector2, scale_val: float, life: int, additive: bool = true, z_idx: int = 6, follow_live: bool = true, delay_frames: int = 0, fade_tail: int = 0) -> void:
	var p := PROJECTILE_SCRIPT.new() as Projectile
	var dir := owner.facing if owner != null else 1
	var start_pos := (owner.sim_pos + Vector2(float(dir) * offset.x, offset.y)) if owner != null else offset
	p.setup_visual(fx_path, start_pos, dir, scale_val, life, additive)
	p.owner_fighter = owner
	p.spawn_offset = offset
	p.follow_owner = follow_live
	p.follow_owner_on_delay = true
	p.z_index = z_idx
	p.visual_fade_tail = fade_tail
	p.visual_base_alpha = 1.0
	if delay_frames > 0:
		p.delay_frames = delay_frames
		p.visible = false
	effects.add_child(p)
	projectiles.append(p)


func _step_projectiles() -> void:
	var i := projectiles.size() - 1
	while i >= 0:
		var p := projectiles[i]
		p.step_tick(stage.arena_width, sim_frame)
		if p.finished:
			projectiles.remove_at(i)
			p.queue_free()
		i -= 1


## Dramatic Beam/Wave Clash when opposing projectiles collide mid-arena!
func _resolve_projectile_clashes() -> void:
	var count := projectiles.size()
	for i in count:
		var a := projectiles[i]
		if not a.is_active_combat() or a.kind != Projectile.Kind.TRAVEL:
			continue
		for j in range(i + 1, count):
			var b := projectiles[j]
			if not b.is_active_combat() or b.kind != Projectile.Kind.TRAVEL:
				continue
			if a.owner_fighter == b.owner_fighter:
				continue
			if a.get_rect().intersects(b.get_rect()):
				var both_ult := a.is_ultimate and b.is_ultimate
				if both_ult and (a.clash_fx_cooldown > 0 or b.clash_fx_cooldown > 0):
					continue
				var mid := (a.sim_pos + b.sim_pos) * 0.5
				var col_a := a.owner_fighter.data.accent_color if a.owner_fighter != null else Color(0.4, 0.8, 1.0)
				var col_b := b.owner_fighter.data.accent_color if b.owner_fighter != null else Color(1.0, 0.6, 0.2)
				CombatVfx.spawn_shockwave_ring(effects, mid, col_a, 290.0 if both_ult else 205.0, 0.46 if both_ult else 0.36, 1.0, 16.0 if both_ult else 12.0)
				CombatVfx.spawn_shockwave_ring(effects, mid, col_b, 220.0 if both_ult else 155.0, 0.40 if both_ult else 0.30, 1.0, 12.0 if both_ult else 9.0)
				CombatVfx.spawn_lightning_arc(effects, mid + Vector2(-95, -72), mid + Vector2(95, 72), Color(1.0, 0.96, 0.55), 0.42, 10.0 if both_ult else 8.0, 4)
				CombatVfx.spawn_lightning_arc(effects, mid + Vector2(-95, 72), mid + Vector2(95, -72), col_a.lerp(col_b, 0.5), 0.40, 9.0, 3)
				CombatVfx.spawn_radial_burst(effects, mid, Color(1.0, 0.94, 0.48), 28 if both_ult else 20, 620.0 if both_ult else 500.0, 0.42 if both_ult else 0.32)
				if both_ult:
					# Overdrive Ultimate Showdown! Full B&W anime Impact Frame behind fighters & pixel-art FX!
					CombatVfx.spawn_impact_frame(effects, mid, Color(1.0, 0.90, 0.38), 0.095)
					_showdown_impact_cd = 10
					CombatVfx.spawn_ground_shatter(effects, Vector2(mid.x, Balance.FLOOR_Y), Color(1.0, 0.92, 0.45), 1.45)
					camera_rig.punch_zoom(0.28)
					hud.flash_screen(Color(1.0, 0.97, 0.72), 0.22)
					a.clash_fx_cooldown = 14
					b.clash_fx_cooldown = 14
					ultimate_showdown_frames = maxi(ultimate_showdown_frames, 72)
					fighter1.clash_super_armor = true
					fighter2.clash_super_armor = true
					hitstop_frames = maxi(hitstop_frames, 9)
				else:
					hud.flash_screen(Color(1.0, 0.96, 0.65), 0.16)
				camera_rig.add_shake(1.05 if both_ult else 0.62)
				AudioManager.play_sfx(&"hit_special", 1.0)
				if both_ult:
					continue
				if a.is_ultimate and not b.is_ultimate:
					b.finished = true
				elif b.is_ultimate and not a.is_ultimate:
					a.finished = true
					break
				elif a.pierces_projectiles and not b.pierces_projectiles:
					b.finished = true
				elif b.pierces_projectiles and not a.pierces_projectiles:
					a.finished = true
					break
				else:
					a.finished = true
					b.finished = true
					hitstop_frames = maxi(hitstop_frames, 7)
					break


func _resolve_projectile_hits() -> void:
	for p in projectiles:
		if p.finished or p.owner_fighter == null:
			continue
		var target := fighter2 if p.owner_fighter == fighter1 else fighter1
		var res := p.check_hit(target)
		if res == &"":
			continue
		if final_slowmo_frames > 0:
			_end_final_slowmo()
		var blocked := res == &"block"
		if not p.is_ultimate and target.proj_invuln_frames > 0:
			# Forward-dash projectile graze or anti-zoning slip-through!
			if not is_rollback_resim and effects != null:
				CombatVfx.spawn_shockwave_ring(effects, target.sim_pos + Vector2(0.0, -92.0), Color(0.55, 0.92, 1.0), 92.0, 0.16, 0.75, 5.0)
			continue
		if not p.is_ultimate and target.can_destroy_projectile():
			# Melee anti-zoning charge shatters incoming non-Ultimate projectile cleanly!
			p.finished = true
			hitstop_frames = maxi(hitstop_frames, 4)
			if not is_rollback_resim:
				CombatVfx.spawn_radial_burst(effects, p.sim_pos, Color(1.0, 0.92, 0.55), 12, 360.0, 0.22)
				AudioManager.play_sfx(&"parry_clang", -2.0, 1.18)
			continue
		if not blocked and not p.is_ultimate and target.can_reflect_projectile():
			var is_suntzu_reflect := (target.data != null and target.data.id == &"sun_tzu")
			target.trigger_shield_reflect(p)
			if is_suntzu_reflect:
				_spawn_visual("res://assets/sprites/fx/suntzu_jade_fan_fx_frames.tres", target.sim_pos + Vector2(float(target.facing) * 32.0, -98.0), target.facing, 1.68, 16)
			else:
				_spawn_visual("res://assets/sprites/fx/leonidas_shield_counter_fx_frames.tres", target.sim_pos + Vector2(float(target.facing) * 32.0, -98.0), target.facing, 1.65, 16)
			hitstop_frames = maxi(hitstop_frames, 8)
			camera_rig.add_shake(0.32)
			continue
		if res == &"parry":
			var phs: int = target.receive_projectile_parry(p.owner_fighter, p)
			p.register_contact()
			hitstop_frames = maxi(hitstop_frames, phs)
			if not is_rollback_resim:
				camera_rig.add_shake(0.24)
			continue
		var hs := target.receive_projectile_hit(p.owner_fighter, p, blocked, sim_frame)
		p.register_contact()
		if p.triggers_kharl_chain and not blocked and target.health > 0.0 \
				and p.owner_fighter != null and p.owner_fighter.data != null and p.owner_fighter.data.id == &"dev_kharl" \
				and p.owner_fighter.state_machine.state != StateMachine.State.PARRIED \
				and target.state_machine.state == StateMachine.State.HITSTUN:
			p.owner_fighter.start_kharl_chain(target)
			_on_kharl_chain_shot(p.owner_fighter, 1)
		hitstop_frames = maxi(hitstop_frames, hs)
		if p.owner_fighter.data != null and p.owner_fighter.data.id == &"dev_kei":
			var km := p.owner_fighter.kei_monster_frames > 0
			var imp_pt := target.sim_pos + Vector2(0, -104)
			_spawn_visual("res://assets/sprites/fx/kei_explosion_frames.tres", imp_pt, p.owner_fighter.facing, 3.15 if km else 2.35, 26, false)
			_spawn_visual("res://assets/sprites/fx/kei_ground_eruption_frames.tres", Vector2(target.sim_pos.x, Balance.FLOOR_Y - 36.0), p.owner_fighter.facing, 2.25 if km else 1.55, 22, false)
			CombatVfx.spawn_shockwave_ring(effects, imp_pt, Color(1.0, 0.44, 0.06), 280.0 if km else 200.0, 0.34, 1.0, 16.0)
			CombatVfx.spawn_ground_shatter(effects, Vector2(target.sim_pos.x, Balance.FLOOR_Y), Color(1.0, 0.48, 0.08), 1.65 if km else 1.15)
			CombatVfx.spawn_lightning_arc(effects, imp_pt + Vector2(-80, -60), imp_pt + Vector2(80, 60), Color(1.0, 0.94, 0.72), 0.24, 9.0, 3)
			AudioManager.play_sfx(&"sfx_kei_blast", 2.8 if km else 2.0, 0.82 if km else 0.94)
			camera_rig.add_shake(0.95 if km else 0.58)
		elif p.owner_fighter.data != null and p.owner_fighter.data.id in [&"dev_king", &"dev_kharl", &"dev_jenny", &"dev_hans"]:
			var did := p.owner_fighter.data.id
			var imp_pt := target.sim_pos + Vector2(0, -102)
			var pcol := p.owner_fighter.data.accent_color
			CombatVfx.spawn_shockwave_ring(effects, imp_pt, pcol, 185.0 if p.is_ultimate else 128.0, 0.24, 1.0, 10.0)
			CombatVfx.spawn_radial_burst(effects, imp_pt, pcol, 16 if p.is_ultimate else 10, 420.0, 0.22)
			if did == &"dev_king":
				_spawn_visual("res://assets/sprites/fx/dev_king_glove_burst_frames.tres", imp_pt, p.owner_fighter.facing, 1.55 if p.is_ultimate else 1.15, 14, false)
			elif did == &"dev_kharl":
				if p.is_ultimate or p.knockdown or p.launcher:
					_spawn_visual("res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", imp_pt, p.owner_fighter.facing, 1.32 if p.is_ultimate else 0.96, 13, false)
					if p.is_ultimate or p.move_name == &"skill_low":
						_spawn_visual("res://assets/sprites/fx/dev_kharl_court_shock_fx_frames.tres", Vector2(target.sim_pos.x, Balance.FLOOR_Y - 18.0), p.owner_fighter.facing, 1.15 if p.is_ultimate else 0.92, 13, false)
				else:
					_spawn_visual("res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", imp_pt, p.owner_fighter.facing, 0.88, 11, false)
			elif did == &"dev_jenny":
				_spawn_visual("res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres", imp_pt, p.owner_fighter.facing, 1.48 if p.is_ultimate else 1.12, 14, false)
				if p.is_ultimate or p.move_name == &"skill_low":
					_spawn_visual("res://assets/sprites/fx/dev_jenny_court_grid_frames.tres", Vector2(target.sim_pos.x, Balance.FLOOR_Y - 26.0), p.owner_fighter.facing, 1.25 if p.is_ultimate else 0.96, 15, false)
			elif did == &"dev_hans":
				_spawn_visual("res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres", imp_pt, p.owner_fighter.facing, 1.50 if p.is_ultimate else 1.25, 15, true, 0.58 if p.is_ultimate else 0.72)
				CombatVfx.spawn_ground_shatter(effects, Vector2(target.sim_pos.x, Balance.FLOOR_Y), pcol, 1.25 if p.is_ultimate else 0.85)
			if p.is_ultimate or p.knockdown or p.launcher:
				CombatVfx.spawn_impact_frame(effects, imp_pt, pcol, 0.065)
			camera_rig.add_shake(0.68 if p.is_ultimate else 0.40)
		camera_rig.add_shake((1.05 if ultimate_showdown_frames > 0 else 0.72) if p.is_ultimate else 0.32)
		if p.is_ultimate and not blocked:
			camera_rig.punch_zoom(0.18 if ultimate_showdown_frames > 0 else 0.14)
			var hit_pt := target.sim_pos + Vector2(0, -104)
			if ultimate_showdown_frames > 0:
				CombatVfx.spawn_shockwave_ring(effects, hit_pt, p.trail_color, 210.0, 0.32, 1.0, 12.0)
				CombatVfx.spawn_radial_burst(effects, hit_pt, Color(1.0, 0.94, 0.50), 20, 560.0, 0.32)
				if _showdown_impact_cd <= 0 or p.knockdown or p.launcher:
					CombatVfx.spawn_impact_frame(effects, hit_pt, p.trail_color, 0.085)
					_showdown_impact_cd = 10
			elif p.knockdown or p.launcher:
				CombatVfx.spawn_shockwave_ring(effects, hit_pt, p.trail_color, 195.0, 0.30, 1.0, 11.0)
				CombatVfx.spawn_radial_burst(effects, hit_pt, p.trail_color, 18, 520.0, 0.30)
				CombatVfx.spawn_impact_frame(effects, hit_pt, p.trail_color, 0.085)


func _clear_projectiles() -> void:
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()


func _update_z_order() -> void:
	var p1_priority := _visual_priority(fighter1)
	var p2_priority := _visual_priority(fighter2)
	if p1_priority >= p2_priority:
		fighter1.z_index = 2
		fighter2.z_index = 1
	else:
		fighter1.z_index = 1
		fighter2.z_index = 2


func _visual_priority(f: Fighter) -> int:
	match f.state_machine.state:
		StateMachine.State.SEIZE_THROW, StateMachine.State.PARRY:
			return 4
		StateMachine.State.ATTACK:
			return 3
		StateMachine.State.IDLE, StateMachine.State.WALK, StateMachine.State.DASH, StateMachine.State.JUMP, StateMachine.State.CROUCH:
			return 2
		StateMachine.State.BLOCK, StateMachine.State.CROUCH_BLOCK:
			return 1
		_:
			return 0


func _resolve_combat() -> void:
	var res1 := fighter1.evaluate_hitbox_against(fighter2)
	var res2 := fighter2.evaluate_hitbox_against(fighter1)
	if res1 == &"" and res2 == &"":
		return
	if res1 == &"grab" and res2 == &"grab":
		fighter1.consume_hitbox_hit()
		fighter2.consume_hitbox_hit()
		Fighter.resolve_seize_tech(fighter1, fighter2)
		hitstop_frames = maxi(hitstop_frames, 5)
		camera_rig.add_shake(0.25)
		return
	if res1 == &"grab" and res2 != &"":
		if fighter1.armor_active and fighter1.hitbox.is_grab and fighter2.hitbox.attack_name != &"ultimate":
			res2 = &""
		else:
			res1 = &""
	elif res2 == &"grab" and res1 != &"":
		if fighter2.armor_active and fighter2.hitbox.is_grab and fighter1.hitbox.attack_name != &"ultimate":
			res1 = &""
		else:
			res2 = &""

	if res1 != &"":
		fighter1.consume_hitbox_hit()
	if res2 != &"":
		fighter2.consume_hitbox_hit()

	# Symmetrical Trade Snapshot: capture counter-vulnerability before either hit mutates the other fighter!
	var f2_pre_counter := 1 if fighter2.is_counter_vulnerable() else 0
	var f1_pre_counter := 1 if fighter1.is_counter_vulnerable() else 0
	_apply_combat_outcome(fighter1, fighter2, res1, f2_pre_counter)
	_apply_combat_outcome(fighter2, fighter1, res2, f1_pre_counter)


func _apply_combat_outcome(attacker: Fighter, defender: Fighter, outcome: StringName, pre_counter_override: int = -1) -> void:
	if outcome != &"" and final_slowmo_frames > 0:
		_end_final_slowmo()
	match outcome:
		&"grab":
			attacker.start_seize_lock(defender)
			var gcol: Color = attacker.data.accent_color if attacker.data != null else Color(1.0, 0.85, 0.35)
			var gmid := (attacker.sim_pos + defender.sim_pos) * 0.5 + Vector2(0.0, -96.0)
			if not is_rollback_resim:
				_on_grapple_impact(attacker, defender, &"clinch", gmid, gcol)
				camera_rig.add_shake(0.28)
				camera_rig.punch_zoom(0.07)
			hitstop_frames = maxi(hitstop_frames, 5)
		&"parry":
			defender.receive_parry_success(attacker)
			attacker.receive_parry_stagger(defender)
			hitstop_frames = maxi(hitstop_frames, Balance.HITSTOP_PARRY)
			if not is_rollback_resim:
				camera_rig.add_shake(0.48)
				camera_rig.punch_zoom(0.12)
				CombatVfx.spawn_impact_frame(effects, defender.sim_pos + Vector2(float(defender.facing) * 38.0, -104.0), Color(0.98, 0.84, 0.30), 0.065)
		&"block":
			var hs := defender.receive_strike(attacker, true, sim_frame, pre_counter_override)
			hitstop_frames = maxi(hitstop_frames, hs)
			if not is_rollback_resim:
				camera_rig.add_shake(0.18)
		&"hit":
			var was_counter := (pre_counter_override == 1) if pre_counter_override >= 0 else defender.is_counter_vulnerable()
			var hs := defender.receive_strike(attacker, false, sim_frame, pre_counter_override)
			hitstop_frames = maxi(hitstop_frames, hs)
			var shake := 0.26
			if not is_rollback_resim:
				if attacker.hitbox.attack_name == &"ultimate":
					shake = 0.85
					camera_rig.punch_zoom(0.14)
					CombatVfx.spawn_impact_frame(effects, defender.sim_pos + Vector2(0, -104), attacker.data.accent_color, 0.085)
				elif was_counter:
					shake = 0.60
					camera_rig.punch_zoom(0.11)
					CombatVfx.spawn_impact_frame(effects, defender.sim_pos + Vector2(0, -104), Color(0.95, 0.24, 0.16), 0.065)
				elif attacker.hitbox.knockdown or attacker.hitbox.launcher:
					shake = 0.50
					camera_rig.punch_zoom(0.07)
				camera_rig.add_shake(shake)
			if attacker.data != null and attacker.data.id == &"dev_kei":
				var km := attacker.kei_monster_frames > 0
				_spawn_visual("res://assets/sprites/fx/kei_explosion_frames.tres", defender.sim_pos + Vector2(0, -102), attacker.facing, 2.55 if km else 1.55, 22, false)
				_spawn_visual("res://assets/sprites/fx/kei_hit_sparks_frames.tres", defender.sim_pos + Vector2(0, -96), attacker.facing, 1.85 if km else 1.45, 16, false)
				CombatVfx.spawn_shockwave_ring(effects, defender.sim_pos + Vector2(0, -100), Color(1.0, 0.46, 0.08), 210.0 if km else 135.0, 0.28, 1.0, 12.0)
				CombatVfx.spawn_ground_shatter(effects, Vector2(defender.sim_pos.x, Balance.FLOOR_Y), Color(1.0, 0.48, 0.08), 1.35 if km else 0.85)
				if km:
					camera_rig.add_shake(0.62)
			elif attacker.data != null and attacker.data.id == &"dev_king":
				var imp := defender.sim_pos + Vector2(0, -102)
				var big := attacker.hitbox.knockdown or attacker.hitbox.launcher or attacker.attack_name in [&"heavy", &"heavy_2", &"heavy_3", &"forward_heavy"]
				_spawn_visual("res://assets/sprites/fx/dev_king_glove_burst_frames.tres", imp, attacker.facing, 1.45 if big else 1.05, 14, false)
				CombatVfx.spawn_king_ring_shockwave(effects, imp, attacker.facing, big)
				if big:
					CombatVfx.spawn_ground_shatter(effects, Vector2(defender.sim_pos.x, Balance.FLOOR_Y), Color(1.0, 0.78, 0.20), 1.08)
					CombatVfx.spawn_impact_frame(effects, imp, Color(0.96, 0.22, 0.20), 0.055)
					camera_rig.punch_zoom(0.08)
					AudioManager.play_sfx(&"hit_heavy", 2.0, 0.94)
				camera_rig.add_shake(0.68 if big else 0.34)
			elif attacker.data != null and attacker.data.id == &"dev_kharl":
				var imp := defender.sim_pos + Vector2(0, -102)
				var big := attacker.hitbox.knockdown or attacker.hitbox.launcher or attacker.attack_name in [&"heavy", &"heavy_2", &"heavy_3", &"forward_heavy"]
				CombatVfx.spawn_kharl_topspin_arc(effects, imp, attacker.facing, big)
				if big:
					_spawn_visual("res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", imp, attacker.facing, 0.96, 12, false)
					CombatVfx.spawn_impact_frame(effects, imp, Color(1.0, 0.44, 0.14), 0.050)
					camera_rig.punch_zoom(0.07)
				camera_rig.add_shake(0.58 if big else 0.30)
			elif attacker.data != null and attacker.data.id == &"dev_jenny":
				var imp := defender.sim_pos + Vector2(0, -102)
				var big := (not attacker.grounded) or attacker.hitbox.knockdown or attacker.hitbox.launcher
				CombatVfx.spawn_jenny_racket_arc(effects, imp, attacker.facing, big)
				_spawn_visual("res://assets/sprites/fx/dev_jenny_feather_burst_frames.tres", imp, attacker.facing, 1.15 if big else 0.86, 13, false)
				if big:
					_spawn_visual("res://assets/sprites/fx/dev_jenny_court_grid_frames.tres", Vector2(defender.sim_pos.x, Balance.FLOOR_Y - 24.0), attacker.facing, 1.04, 14, false)
					CombatVfx.spawn_impact_frame(effects, imp, Color(0.22, 0.88, 1.0), 0.050)
				if big:
					camera_rig.punch_zoom(0.07)
				camera_rig.add_shake(0.58 if big else 0.30)
			elif attacker.data != null and attacker.data.id == &"dev_hans":
				var imp := defender.sim_pos + Vector2(0, -102)
				var big := attacker.hitbox.knockdown or attacker.hitbox.launcher or attacker.attack_name in [&"heavy", &"heavy_2", &"heavy_3"]
				_spawn_visual("res://assets/sprites/fx/dev_hans_flex_shockwave_frames.tres", imp, attacker.facing, 1.38 if big else 1.00, 15, true)
				CombatVfx.spawn_shockwave_ring(effects, imp, Color(1.0, 0.84, 0.24), 175.0 if big else 115.0, 0.24, 1.0, 11.0)
				CombatVfx.spawn_ground_shatter(effects, Vector2(defender.sim_pos.x, Balance.FLOOR_Y), Color(1.0, 0.84, 0.24), 1.15 if big else 0.72)
				if big:
					CombatVfx.spawn_impact_frame(effects, imp, Color(1.0, 0.86, 0.28), 0.06)
				if big:
					camera_rig.punch_zoom(0.09)
					AudioManager.play_sfx(&"sfx_thor_mjolnir", -1.0, 0.95)
				camera_rig.add_shake(0.72 if big else 0.40)


func _resolve_push_box() -> void:
	if fighter1.state_machine.state == StateMachine.State.SEIZE_THROW \
			or fighter2.state_machine.state == StateMachine.State.SEIZE_THROW:
		return
	# Allow crisp Shadow-Step (F+H), Wall-Kick Vault, and Forward Corner Tech-Roll pass-through!
	if fighter1.is_phasing_through() or fighter2.is_phasing_through():
		return
	var dx := fighter2.sim_pos.x - fighter1.sim_pos.x
	var dy := absf(fighter2.sim_pos.y - fighter1.sim_pos.y)
	var min_gap := Balance.BODY_HALF_WIDTH * 2.0
	var airborne_clear := (not fighter1.grounded or not fighter2.grounded) and dy > 42.0
	if absf(dx) >= min_gap or dy > 64.0 or airborne_clear:
		return
	var direction := 1.0 if dx > 0.0 else -1.0
	if is_zero_approx(dx):
		direction = float(fighter1.facing)
	var push := (min_gap - absf(dx)) * 0.5
	var moved1 := fighter1.nudge(-direction * push)
	var moved2 := fighter2.nudge(direction * push)
	var leftover := push * 2.0 - absf(moved1) - absf(moved2)
	if leftover > 0.01:
		if absf(moved1) < push:
			fighter2.nudge(direction * leftover)
		else:
			fighter1.nudge(-direction * leftover)


func _limit_separation() -> void:
	var dx := fighter2.sim_pos.x - fighter1.sim_pos.x
	var excess := absf(dx) - Balance.MAX_SEPARATION
	if excess <= 0.0:
		return
	var direction := 1.0 if dx > 0.0 else -1.0
	fighter1.nudge(direction * excess * 0.5)
	fighter2.nudge(-direction * excess * 0.5)


func set_rollback_resim(active: bool) -> void:
	is_rollback_resim = active
	if fighter1 != null:
		fighter1.suppress_rollback_fx = active
	if fighter2 != null:
		fighter2.suppress_rollback_fx = active


func export_state() -> Dictionary:
	var proj_states: Array = []
	for p: Projectile in projectiles:
		if p != null and is_instance_valid(p) and not p.finished and p.is_rollback_synced():
			proj_states.append(p.export_state())
	var cutin_owner_idx := 0
	if _cutin_owner == fighter1:
		cutin_owner_idx = 1
	elif _cutin_owner == fighter2:
		cutin_owner_idx = 2
	return {
		"sim_frame": sim_frame,
		"hitstop_frames": hitstop_frames,
		"cutin_frames": cutin_frames,
		"cutin_owner_idx": cutin_owner_idx,
		"dual_cutin_active": _dual_cutin_active,
		"ultimate_showdown_frames": ultimate_showdown_frames,
		"showdown_impact_cd": _showdown_impact_cd,
		"ko_slowmo_frames": ko_slowmo_frames,
		"slowmo_tick": _slowmo_tick,
		"final_slowmo_frames": final_slowmo_frames,
		"final_slowmo_tick": _final_slowmo_tick,
		"final_slowmo_cooldown": final_slowmo_cooldown,
		"prev_tag_bits": _prev_tag_bits.duplicate(),
		"tag_hp": [(_tag_hp[0] as Array).duplicate(), (_tag_hp[1] as Array).duplicate()],
		"tag_rec_cap": [(_tag_rec_cap[0] as Array).duplicate(), (_tag_rec_cap[1] as Array).duplicate()],
		"tag_slots": _tag_slots.duplicate(true),
		"tag_active": _tag_active.duplicate(),
		"tag_cd": _tag_cd.duplicate(),
		"projectiles": proj_states,
		"round_manager": round_manager.export_state(),
		"fighter1": fighter1.export_state(),
		"fighter2": fighter2.export_state(),
	}


func import_state(data: Dictionary) -> void:
	sim_frame = data["sim_frame"]
	hitstop_frames = data["hitstop_frames"]
	cutin_frames = data["cutin_frames"]
	var owner_idx := int(data.get("cutin_owner_idx", 0))
	_cutin_owner = fighter1 if owner_idx == 1 else (fighter2 if owner_idx == 2 else null)
	_dual_cutin_active = bool(data.get("dual_cutin_active", false))
	ultimate_showdown_frames = int(data.get("ultimate_showdown_frames", 0))
	_showdown_impact_cd = int(data.get("showdown_impact_cd", 0))
	ko_slowmo_frames = data["ko_slowmo_frames"]
	_slowmo_tick = int(data.get("slowmo_tick", 0))
	final_slowmo_frames = int(data.get("final_slowmo_frames", 0))
	_final_slowmo_tick = int(data.get("final_slowmo_tick", 0))
	final_slowmo_cooldown = int(data.get("final_slowmo_cooldown", 0))
	if data.has("prev_tag_bits"):
		_prev_tag_bits = (data["prev_tag_bits"] as Array).duplicate()
	if data.has("tag_active") and GameState.is_tag_team():
		var saved_active: Array = data["tag_active"]
		var saved_hp: Array = data["tag_hp"]
		var saved_cd: Array = data["tag_cd"]
		for side in 2:
			var want_idx := int(saved_active[side])
			if want_idx != int(_tag_active[side]) and side < _tag_teams.size() and want_idx < (_tag_teams[side] as Array).size():
				var f: Fighter = fighter1 if side == 0 else fighter2
				var other: Fighter = fighter2 if side == 0 else fighter1
				var w_data: WarriorData = _tag_teams[side][want_idx]
				var alt_pal := (side == 1 and w_data == other.data)
				f.swap_warrior_mid_match(w_data, float(saved_hp[side][want_idx]), TAG_WARRIOR_HP, _stage_id, alt_pal)
			_tag_active[side] = want_idx
			_tag_hp[side] = (saved_hp[side] as Array).duplicate()
			_tag_cd[side] = int(saved_cd[side])
		if data.has("tag_rec_cap"):
			var saved_cap: Array = data["tag_rec_cap"]
			for side in 2:
				if side < saved_cap.size():
					_tag_rec_cap[side] = (saved_cap[side] as Array).duplicate()
		if data.has("tag_slots"):
			_tag_slots = (data["tag_slots"] as Array).duplicate(true)
	# Restore active combat & kinetic-damage projectiles cleanly (preserve only purely cosmetic particles)
	var kept_visuals: Array[Projectile] = []
	for p: Projectile in projectiles:
		if p == null or not is_instance_valid(p):
			continue
		if not p.is_rollback_synced() and not p.finished:
			kept_visuals.append(p)
		else:
			p.queue_free()
	projectiles = kept_visuals
	var proj_states: Array = data.get("projectiles", [])
	for pd_var in proj_states:
		var pd: Dictionary = pd_var
		var p_node: Projectile = PROJECTILE_SCRIPT.new()
		effects.add_child(p_node)
		var o_idx := int(pd.get("owner_idx", 1))
		var o_fighter: Fighter = fighter1 if o_idx == 1 else (fighter2 if o_idx == 2 else null)
		p_node.import_state(pd, o_fighter, fighter1, fighter2)
		projectiles.append(p_node)
	round_manager.import_state(data["round_manager"])
	fighter1.import_state(data["fighter1"])
	fighter2.import_state(data["fighter2"])
	if round_manager.phase != RoundManager.Phase.ROUND_END:
		_deferred_round_end_banner = {}
	if not is_rollback_resim:
		sync_hud_after_rollback()


func sync_hud_after_rollback() -> void:
	var spd := 0.34 if final_slowmo_frames > 0 else 1.0
	if fighter1 != null and fighter1.sprite != null:
		fighter1.sprite.speed_scale = spd
		if hitstop_frames <= 0:
			fighter1.sprite.offset = Vector2.ZERO
		if hitstop_frames <= 0 and cutin_frames <= 0:
			_resume_sprite_safely(fighter1)
	if fighter2 != null and fighter2.sprite != null:
		fighter2.sprite.speed_scale = spd
		if hitstop_frames <= 0:
			fighter2.sprite.offset = Vector2.ZERO
		if hitstop_frames <= 0 and cutin_frames <= 0:
			_resume_sprite_safely(fighter2)
	if camera_rig != null:
		camera_rig.set_slowmo_zoom(0.22 if final_slowmo_frames > 0 else 0.0)
	if hud == null:
		return
	hud._on_health_changed(fighter1, fighter1.health)
	hud._on_health_changed(fighter2, fighter2.health)
	hud._on_meter_changed(fighter1, fighter1.meter)
	hud._on_meter_changed(fighter2, fighter2.meter)
	hud._on_guard_changed(fighter1, fighter1.guard_health, fighter1.guard_max)
	hud._on_guard_changed(fighter2, fighter2.guard_health, fighter2.guard_max)
	hud._on_cooldowns_changed(fighter1, fighter1.skill_cooldowns.duplicate())
	hud._on_cooldowns_changed(fighter2, fighter2.skill_cooldowns.duplicate())
	if GameState.is_tag_team():
		for side in 2:
			var cur_i: int = _tag_active[side]
			if side < _tag_teams.size() and cur_i < (_tag_teams[side] as Array).size():
				hud.on_tag_switched(side, _tag_teams[side][cur_i], _tag_teams[side], _tag_hp[side], cur_i, TAG_WARRIOR_HP, false)
	hud.sync_from_round_manager(round_manager)
	if not _deferred_round_end_banner.is_empty():
		if round_manager.phase == RoundManager.Phase.ROUND_END:
			hud._on_round_ended(int(_deferred_round_end_banner.get("winner", 0)), StringName(_deferred_round_end_banner.get("reason", &"")))
		_deferred_round_end_banner = {}


class TrainingDummyInput extends InputSource:
	var cpu_brain: CpuBrain
	var match_ref: Node = null
	var _block_latch_frames := 0

	func _directional_block_bits() -> int:
		if fighter == null:
			return 0
		var away_bit := InputSource.LEFT if fighter.facing > 0 else InputSource.RIGHT
		var opp := fighter.opponent
		if opp != null and opp.state_machine.state == StateMachine.State.ATTACK:
			var h := opp.hitbox.height
			if h == &"low" or opp.attack_name in [&"crouch_light", &"crouch_heavy", &"crouch_seize", &"skill_low"]:
				return away_bit | InputSource.DOWN
		if match_ref != null and opp != null:
			for p in match_ref.get("projectiles"):
				if p != null and is_instance_valid(p) and not p.finished and p.owner_fighter == opp and p.height == &"low" and p.hits_left > 0:
					return away_bit | InputSource.DOWN
		return away_bit

	func sample_bits() -> int:
		match GameState.training_dummy_mode:
			1: # BLOCK ALL (directional auto high/low guard!)
				_block_latch_frames = 0
				return _directional_block_bits()
			2: # BLOCK AFTER 1ST HIT (true-combo verifier!)
				if fighter != null and (fighter.combo_taken >= 1 or fighter._blockstun_frames > 0):
					_block_latch_frames = 26
					return _directional_block_bits()
				if _block_latch_frames > 0:
					_block_latch_frames -= 1
					return _directional_block_bits()
				return 0
			3: # AUTO JUMP
				_block_latch_frames = 0
				return InputSource.UP if fighter != null and fighter.grounded else 0
			4: # AUTO THROW TECH
				_block_latch_frames = 0
				if fighter != null and fighter.state_machine.state == StateMachine.State.GRABBED:
					return InputSource.SEIZE
				return 0
			5: # CPU FIGHT
				_block_latch_frames = 0
				return cpu_brain.sample_bits() if cpu_brain != null else 0
			_: # STAND
				_block_latch_frames = 0
				return 0


# =========================================================================
# SECRET DEV CHARACTER CALLBACKS (Kei 2nd-Press Mega-Explosion & Kharl QTE Chain)
# =========================================================================

func _play_kei_one_piece_impact() -> void:
	var sf := load("res://assets/sprites/fx/kei_impact_frames.tres") as SpriteFrames
	if sf == null:
		return
	var cl := CanvasLayer.new()
	cl.layer = 120
	add_child(cl)
	var vp := get_viewport().get_visible_rect().size
	var anim := AnimatedSprite2D.new()
	anim.sprite_frames = sf
	anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anim.position = vp * 0.5
	anim.scale = Vector2(vp.x / 640.0, vp.y / 360.0)
	cl.add_child(anim)
	anim.play(&"default")
	anim.animation_finished.connect(func(): if is_instance_valid(cl): cl.queue_free())
	get_tree().create_timer(0.32).timeout.connect(func(): if is_instance_valid(cl): cl.queue_free())


func _on_kei_finisher_triggered(attacker: Fighter) -> void:
	if round_manager.phase != RoundManager.Phase.LIVE:
		return
	cutin_frames = 0
	_cutin_owner = null
	_dual_cutin_active = false
	var is_clash := ultimate_showdown_frames > 0
	var blast_dmg := 92.0 if is_clash else 68.0
	# Instant 2nd-press Haki Nuke detonation (NO roar on 2nd press!)
	_play_kei_one_piece_impact()
	camera_rig.add_shake(2.10 if is_clash else 1.65)
	camera_rig.punch_zoom(0.38)
	hud.flash_screen(Color(0.55, 0.03, 0.06), 0.32)
	AudioManager.play_priority_sfx(&"sfx_kei_mega_boom", 1.2, 0.86 if is_clash else 0.94)
	AudioManager.play_sfx(&"sfx_ult_clash", 2.6, 0.86)
	hitstop_frames = maxi(hitstop_frames, 14)

	# GUARANTEED FULL-ARENA EXPLOSION DAMAGE across the entire stage!
	if attacker.opponent != null and attacker.opponent.health > 0.0:
		attacker.opponent.receive_kei_arena_nuke(attacker, blast_dmg, sim_frame)

	# ARENA-SPANNING EXPLOSION CHAIN from wall to wall!
	var aw := stage.arena_width if stage != null else 1280.0
	var mid_x := clampf(attacker.sim_pos.x, 220.0, aw - 220.0)
	var center := Vector2(mid_x, Balance.FLOOR_Y - 140.0)
	CombatVfx.spawn_shockwave_ring(effects, center, Color(0.55, 0.03, 0.06), 580.0 if is_clash else 460.0, 0.55, 1.0, 22.0)
	CombatVfx.spawn_radial_burst(effects, center, Color(0.55, 0.03, 0.06), 42, 920.0, 0.50)
	CombatVfx.spawn_ground_shatter(effects, Vector2(mid_x, Balance.FLOOR_Y), Color(0.55, 0.03, 0.06), 2.1)
	# Colossal central nuclear mushroom detonation
	_spawn_visual("res://assets/sprites/fx/kei_nuke_frames.tres", Vector2(mid_x, Balance.FLOOR_Y - 220.0), attacker.facing, 3.2 if is_clash else 2.6, 42, false)
	# 5 massive explosions + 3 ground-eruption pillars spanning the ENTIRE arena width!
	for idx in 5:
		var rx := lerpf(140.0, aw - 140.0, float(idx) / 4.0)
		_spawn_visual("res://assets/sprites/fx/kei_explosion_frames.tres", Vector2(rx, Balance.FLOOR_Y - 125.0), attacker.facing, 3.4 if is_clash else 2.75, 30 + idx * 3, false)
		if idx % 2 == 0:
			_spawn_visual("res://assets/sprites/fx/kei_ground_eruption_frames.tres", Vector2(rx, Balance.FLOOR_Y - 40.0), attacker.facing, 2.8 if is_clash else 2.25, 32, false)


func _on_kharl_chain_shot(attacker: Fighter, hits: int) -> void:
	if attacker == null or attacker.opponent == null:
		return
	var defender: Fighter = attacker.opponent
	var dir := 1.0 if defender.sim_pos.x >= attacker.sim_pos.x else -1.0
	var start_pos := attacker.sim_pos + Vector2(dir * 52.0, -102.0)
	var target_pos := defender.sim_pos + Vector2(-dir * 14.0, -104.0)
	var is_perf: bool = attacker.kharl_last_perfect
	# Clean KOF '98 Inferno Topspin Whip on Kharl's paddle
	CombatVfx.spawn_kharl_topspin_arc(effects, start_pos, int(dir), is_perf)
	_spawn_visual("res://assets/sprites/fx/dev_kharl_topspin_whip_fx_frames.tres", start_pos, int(dir), 1.04 if is_perf else 0.84, 11, false)
	# Blockable + Guard-Breakable resolution with heavy PERFECT! bonus damage
	var res: Dictionary = defender.receive_kharl_rally_hit(attacker, hits, is_perf)
	var was_blocked: bool = bool(res.get("blocked", false))
	var was_guard_broken: bool = bool(res.get("guard_broken", false))
	if was_guard_broken:
		_spawn_visual("res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", target_pos, int(dir), 1.24, 13, false)
		_spawn_visual("res://assets/sprites/fx/dev_kharl_court_shock_fx_frames.tres", Vector2(defender.sim_pos.x, Balance.FLOOR_Y - 18.0), int(dir), 1.12, 13, false)
		CombatVfx.spawn_impact_frame(effects, target_pos, Color(1.0, 0.44, 0.14), 0.075)
		hitstop_frames = maxi(hitstop_frames, 9)
		camera_rig.punch_zoom(0.10)
		camera_rig.add_shake(0.68)
	elif was_blocked:
		CombatVfx.spawn_shockwave_ring(effects, target_pos, Color(1.0, 0.62, 0.20) if is_perf else Color(0.88, 0.92, 1.0), 108.0 if is_perf else 78.0, 0.16, 0.85, 6.0)
		camera_rig.add_shake(0.24 if is_perf else 0.14)
	elif is_perf:
		_spawn_visual("res://assets/sprites/fx/dev_kharl_impact_burst_fx_frames.tres", target_pos, int(dir), 1.04, 12, false)
		AudioManager.play_sfx(&"hit_heavy", 1.4, minf(1.90, 1.32 + float(hits) * 0.04))
		camera_rig.punch_zoom(0.06)
		camera_rig.add_shake(0.42)
	else:
		CombatVfx.spawn_kharl_topspin_arc(effects, target_pos, int(dir), false)
		AudioManager.play_sfx(&"hit_light", 1.8, minf(1.95, 1.35 + float(hits) * 0.05))
		camera_rig.add_shake(0.22)
	if defender.health <= 0.0:
		attacker._end_kharl_chain(false)

class_name Fighter
extends Node2D
## One fighter. Reused for Player 1, Player 2, every CPU rival and Zeus.
## Deterministic 60 Hz simulation (Design Plan v3+ Section 13.3):
## - Fixed 60 Hz frame counters, pure box math, per-tick input bit-fields.
## - Hit-confirm chain combo cancels (Tier 1 -> 2 -> 3 -> 4), combo scaling.
## - Anti-spam heat + landing recovery + Counter-Hit punish system.
## - Ultimate cut-in trigger + startup invulnerability.
## - Visuals (sprite shader, ground shadow, sparks) and audio only react to events.

signal health_changed(fighter: Fighter, value: float)
signal meter_changed(fighter: Fighter, value: float)
signal guard_changed(fighter: Fighter, value: float, max_value: float)
signal punish_landed(attacker: Fighter, defender: Fighter, kind: StringName)
signal simo_ammo_changed(fighter: Fighter, ammo: int, max_ammo: int, reloading: bool)
signal wojtek_shells_changed(fighter: Fighter, shells: int, max_shells: int, morale: bool)
signal cooldowns_changed(fighter: Fighter, cooldowns: Dictionary)
signal hit_landed(attacker: Fighter, defender: Fighter, damage: float, blocked: bool, move_name: StringName, is_counter: bool, combo_count: int)
signal parry_landed(defender: Fighter, attacker: Fighter)
signal parry_failed(fighter: Fighter)
signal seize_started(attacker: Fighter, defender: Fighter)
signal grapple_impact(attacker: Fighter, defender: Fighter, kind: StringName, pos: Vector2, color: Color)
signal seize_teched(attacker: Fighter, defender: Fighter)
signal burst_triggered(defender: Fighter, attacker: Fighter)
signal sniper_shot_landed(label: String)
signal passive_triggered(fighter: Fighter, label: String, color: Color)
signal guard_crushed()
signal wall_bounced(defender: Fighter, attacker: Fighter)
signal rush_canceled(fighter: Fighter)
signal move_executed(fighter: Fighter, label: String)
signal ultimate_triggered(fighter: Fighter)
signal ultimate_interrupted(fighter: Fighter)
signal attack_active_started(fighter: Fighter, move_name: StringName)

enum Phase { NONE, STARTUP, ACTIVE, RECOVERY }

## Kei's Monster Form (King Crimson) damage boost: melee, skills/projectiles AND Ultimate Clash cleaves.
const KEI_MONSTER_DAMAGE_MULT := 1.5
const ART_ID_MAP := {
	&"leonidas": "leonidas",
	&"julius_caesar": "caesar",
	&"ragnar": "ragnar",
	&"musashi": "musashi",
	&"lapu_lapu": "lapulapu",
	&"simo_hayha": "simo",
	&"nai_khanom_tom": "naikhanomtom",
	&"zeus": "zeus",
	&"thor": "thor",
	&"susanoo": "susanoo",
	&"anubis": "anubis",
	&"crazy_horse": "crazyhorse",
}

const P1_COLOR := Color(0.35, 0.75, 1.0)
const P2_COLOR := Color(1.0, 0.55, 0.2)
const BLOCKSTUN_LIGHT := 11
const BLOCKSTUN_HEAVY := 16
const BLOCKSTUN_SKILL := 17
const BLOCKSTUN_ULTIMATE := 22
const SKY_LAUNCH_VEL := Vector2(105.0, -1180.0)
const ANTI_AIR_LAUNCH_VEL := Vector2(115.0, -980.0)
const _HEAVY_GRAPPLERS := [&"ragnar", &"thor", &"poseidon", &"dev_hans", &"wojtek"]
const _GRAPPLER_REACH_BONUS := 1.08
const _GRAPPLER_THROW_METER_BONUS := 4.0
const AIR_JUGGLE_POP := Vector2(105.0, -640.0)
const AIR_ATTACKER_LIFT := Vector2(138.0, -605.0)
const WALL_BOUNCE_VEL := Vector2(265.0, -780.0)
const RUSH_CANCEL_COST := Balance.RUSH_CANCEL_COST
const JUST_GUARD_WINDOW_FRAMES := 6
const JUGGLE_GRAVITY_SCALE := 0.62
const HIT_SPARK_SCENE := preload("res://scenes/effects/hit_spark.tscn")
const SPRITE_SHADER := preload("res://scenes/fighter/fighter_sprite.gdshader")
const LIGHT_FAMILY := [&"light", &"light_2", &"light_3", &"forward_light", &"back_light", &"crouch_light", &"jump_light"]
const HEAVY_FAMILY := [&"heavy", &"heavy_2", &"heavy_3", &"forward_heavy", &"back_heavy", &"crouch_heavy", &"jump_heavy"]
const CHAMPION_VOICE_PITCH := {
	&"zeus": 0.84,
	&"anubis": 0.82,
	&"poseidon": 0.84,
	&"thor": 0.86,
	&"wojtek": 0.88,
	&"ragnar": 0.90,
	&"genghis_khan": 0.90,
	&"leonidas": 0.93,
	&"susanoo": 0.95,
	&"simo_hayha": 0.97,
	&"julius_caesar": 0.98,
	&"magellan": 0.98,
	&"musashi": 1.00,
	&"sun_tzu": 1.00,
	&"crazy_horse": 1.02,
	&"lapu_lapu": 1.03,
	&"jack_the_ripper": 1.04,
	&"nai_khanom_tom": 1.05,
	&"joan_of_arc": 1.24,
}
const SILENT_CHAMPIONS := []  # no ultimate / clash voice line (his grunts, hurt and KO are his own V7 clips)
const OWN_GRUNT_CHAMPIONS := [&"anubis", &"wojtek"]  # grunts / hurt / KO come from the champion's own clips, not the shared ones
const BLADE_CHAMPIONS := [&"musashi", &"julius_caesar", &"lapu_lapu", &"susanoo", &"magellan", &"genghis_khan", &"sun_tzu", &"jack_the_ripper"]
const HEAVY_WEAPON_CHAMPIONS := [&"leonidas", &"ragnar", &"thor", &"anubis", &"crazy_horse", &"joan_of_arc", &"poseidon"]
const SHIELD_CHAMPIONS := [&"leonidas", &"lapu_lapu", &"ragnar", &"julius_caesar", &"joan_of_arc"]

const SOUNDS := {
	&"whoosh_punch": preload("res://assets/audio/sfx/whoosh_punch.wav"),
	&"whoosh_kick": preload("res://assets/audio/sfx/whoosh_kick.wav"),
	&"whoosh_special": preload("res://assets/audio/sfx/whoosh_special.wav"),
	&"hit_light": preload("res://assets/audio/sfx/hit_light.wav"),
	&"hit_heavy": preload("res://assets/audio/sfx/hit_heavy.wav"),
	&"hit_special": preload("res://assets/audio/sfx/hit_special.wav"),
	&"block": preload("res://assets/audio/sfx/block.wav"),
	&"jump": preload("res://assets/audio/sfx/jump.wav"),
	&"knockdown": preload("res://assets/audio/sfx/knockdown.wav"),
	&"thunder": preload("res://assets/audio/sfx/thunder.wav"),
	&"rifle": preload("res://assets/audio/sfx/rifle.wav"),
	&"parry_success": preload("res://assets/audio/sfx/special_ready.wav"),
}

# --- Configuration & scene references --------------------------------------
var player_index := 1
var data: WarriorData
var cpu_tier: CpuTier
var input_source: InputSource
var opponent: Fighter
var effects_layer: Node2D
var spawn_position := Vector2.ZERO
var arena_width := Balance.ARENA_WIDTH
var sim_rng := RandomNumberGenerator.new()
var suppress_rollback_fx := false

# --- Plain simulation state (Section 13.3) ---------------------------------
var sim_pos := Vector2.ZERO
var sim_vel := Vector2.ZERO
var grounded := true
var max_health := 100.0
var health := 100.0
var meter := 0.0
var facing := 1
var input_enabled := false

var attack_name: StringName = &""
var attack_phase: Phase = Phase.NONE
var attack_serial := 0
var _phase_frames := 0
var _attack_elapsed_frames := 0
var _recent_move_dir := 0
var _recent_dir_frames := 0
var _recent_down_frames := 0
var _startup_frames := 1
var _active_frames := 1
var _recovery_frames := 1
var _stun_frames := 0
var _blockstun_frames := 0
var _dash_carry_vx := 0.0
var seize_frames := 0
var active_grab_move: StringName = &"seize"
var _seize_total_frames := 22
var _seize_beat_dmg_dealt := 0.0
var _grab_anim_override: StringName = &"seize_throw"
var _grab_visual_rot := 0.0
var _grab_visual_offset := Vector2.ZERO
var _grab_phase_frames := 0
var _last_grab_anim: StringName = &""
var _grab_started_airborne := false
var _air_grab_snatch_frames := 0
const AIR_GRAB_SNATCH_FRAMES := 5
const OTG_MAX_HITS := 2
const OTG_DAMAGE_SCALE := 0.65
const THROW_FOLLOWUP_DAMAGE_SCALE := 0.80
var otg_hits_taken := 0
var _throw_started_combo := false
const SIMO_MAX_AMMO := 5
# Note: skill_back (Suomi KP/-31 SMG hip-fire slide) costs 0 Mosin rifle rounds!
const SIMO_RIFLE_MOVES := [&"heavy", &"forward_heavy", &"skill_ground", &"skill_forward", &"skill_air", &"skill_low"]
var simo_ammo := 5
var simo_reload_frames := 0
var air_juggle_hits := 0
var _last_combo_move: StringName = &""
var _same_move_streak := 0

# Combo cancel & combo counter state
var combo_cancel_ready := false
var combo_hit_landed := false
var combo_cancel_frames := 0
var combo_taken := 0
var wall_bounce_used := false
var ground_bounce_used := false
var guard_max: float = Balance.GUARD_MAX
var guard_health: float = Balance.GUARD_MAX
var _guard_regen_delay := 0
var throw_invuln_frames := 0
var parry_cooldown_frames := 0

# Skill cooldowns & anti-spam punish heat
var skill_cooldowns := {
	&"skill_ground": 0,
	&"skill_forward": 0,
	&"skill_back": 0,
	&"skill_air": 0,
	&"skill_low": 0,
}
var move_cooldowns := {}
var spam_heat := {} # move_name -> {"count": int, "decay": int}
var is_spam_unsafe := false
var _last_used_move: StringName = &""
var _prev_spam_move: StringName = &""
var _prev_spam_entry: Dictionary = {}

# Double-tap dash, input buffer & anti-corner-pinning state
var dash_frames := 0
var dash_dir := 0
var dash_cooldown_frames := 0
var last_tap_dir := 0
var last_tap_frames := 0
var buffered_attack: StringName = &""
var buffer_frames := 0
var buffered_dash_dir := 0
var buffered_dash_frames := 0
var buffered_jump_frames := 0
var _rush_dash_active := false
var _quick_rise_active := false
var _back_roll_active := false
var _forward_roll_active := false
var armor_active := false
var clash_super_armor := false
# Secret Dev Character runtime states:
var kei_monster_frames := 0       # Kei 10-second (600f) Fiery Monster transformation timer
var kei_monster_smoke_cd := 0
var _kei_glint_cd := 0
var kei_finisher_lockout := 0
var kei_transform_frames := 0
var _kei_finisher_attack := false  # true while Kei is in the short, planted 2nd-press nuke state
var _kei_aura_fx: AnimatedSprite2D = null
var hans_pump_stacks := 0         # Hans Peak Pump passive (0..5 stacks)
var hans_pump_decay := 0
var hans_armor_hits := 0
var _counter_stance_frames := 0
var _counter_stance_kind: StringName = &""
var hans_pose_invuln_frames := 0
var hans_pose_hold_frames := 0
var _kei_second_wind_used := false
var kharl_topspin_stacks := 0     # Kharl Topspin Momentum passive (0..3)
var kharl_chain_active := false   # Kharl Unlimited Rally QTE Chain state
var kharl_chain_hits := 0
var kharl_chain_prompt: StringName = &""
var kharl_chain_timer := 0
var kharl_chain_max_timer := 39
var kharl_chain_grace := 0
var kharl_chain_ring: Node2D
var _kharl_rally_ball: AnimatedSprite2D
var _kharl_ball_phase := 0
var _kharl_ball_t := 0.0
var _kharl_ball_speed := 0.14
var _kharl_swing_frames := 0
var _kharl_space_was_down := false
var kharl_last_perfect := false
var _kharl_feedback_text := ""
var _kharl_feedback_frames := 0
var kharl_chain_label: Label
var chain_locked := false         # True on opponent while locked in Kharl's Unlimited Rally Chain!
signal kei_finisher_triggered(fighter: Fighter)
signal kharl_chain_shot(attacker: Fighter, hits: int)
var evade_invuln_frames := 0
var wakeup_invuln_frames := 0
var corner_hits_taken := 0
var burst_cooldown_frames := 0
var proj_invuln_frames := 0
var _dash_graze_cd := 0
var air_jumps_left := 1
var _air_normals_used := 0
var _passive_hits := 0
var _passive_skill_serial := -1
var _melee_proj_scaled_serial := -1
var _riposte_frames := 0
var _berserker_active := false
var _tempest_frames := 0
var _wojtek_morale_frames := 0
var _wojtek_ration_cd := 0
var wojtek_shells := 2
const WOJTEK_MAX_SHELLS := 3
var _passive_callout_cd := 0
var _landing_squash := 0.0
var _attack_punch := 0.0
var _kd_landed := false
var _kd_landed_frames := 0
var _ko_from_knockdown := false
var _jab_chain_used := false

# Input edge & chord buffer state
var prev_input_bits := 0
var chord_pending_bit := 0
var chord_timer := 0
var chord_crouching := false
var chord_up := false
var chord_airborne := false
var chord_move_dir := 0

# Parry & block lockout state (Section 9, Open Decision 12)
var parry_window_frames := 0
var _holding_back := false
var _holding_down_back := false
var _down_tap_frames := 0
var block_hold_frames := 0
var block_lockout_frames := 0
var parry_active_hold := false
var parry_succeeded_this_hold := false

# Match tiebreak & telemetry stats (frame number instead of wall clock)
var match_damage_dealt := 0.0
var last_hit_frame := -1
var match_max_combo := 0
var match_parries := 0
var match_guard_crushes := 0
var match_ultimates := 0
var _did_first_attack := false

var _damage_multiplier := 1.0
var _timing_scale := 1.0
var _windup_scale := 1.0
var home_turf_buff: Dictionary = {}
var _sprite_mat: ShaderMaterial
var _sprite_flash := 0.0
var _aura: FighterAura
var _trail_tick := 0
var _voice_serial := 0
var _light_voice_count := 0
var _heavy_voice_count := 0
var _last_attack_voice_ms := -100000
var _last_hurt_voice_ms := -100000
var _hit_audio: AudioStreamPlayer2D
var _voice_audio: AudioStreamPlayer2D
var _voice_fade_tween: Tween

var hitbox := Hitbox.new()
var hurtbox := Hurtbox.new()

@onready var state_machine: StateMachine = $StateMachine
@onready var rig: PlaceholderRig = $PlaceholderRig
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var tag_label: Label = $TagLabel
@onready var audio: AudioStreamPlayer2D = $AudioStreamPlayer2D


func setup(index: int, warrior: WarriorData, source: InputSource, tier: CpuTier, alt_palette: bool) -> void:
	player_index = index
	data = warrior
	cpu_tier = tier
	sim_rng.seed = int(hash("gunarok_fighter_%d_%s" % [index, String(warrior.id) if warrior != null else "none"]))
	if _hit_audio == null:
		_hit_audio = AudioStreamPlayer2D.new()
		_hit_audio.name = "HitAudio"
		add_child(_hit_audio)
	if _voice_audio == null:
		_voice_audio = AudioStreamPlayer2D.new()
		_voice_audio.name = "VoiceAudio"
		add_child(_voice_audio)
	if input_source != null:
		input_source.queue_free()
	input_source = source
	input_source.name = "InputSource"
	input_source.fighter = self
	add_child(input_source)

	max_health = float(warrior.max_health)
	var kit: Dictionary = Balance.CHAMPION_KITS.get(warrior.id, {})
	_damage_multiplier = warrior.damage_multiplier() * float(kit.get("damage_bonus", 1.0))
	_timing_scale = warrior.timing_scale() * float(kit.get("timing_bonus", 1.0))
	_windup_scale = 1.0
	if tier != null:
		max_health = float(tier.health)
		_damage_multiplier *= tier.damage_multiplier
		_windup_scale = tier.windup_scale

	var color := P1_COLOR if index == 1 else P2_COLOR
	rig.setup(warrior, alt_palette, color.darkened(0.55))
	if warrior.sprite_frames != null:
		sprite.sprite_frames = warrior.sprite_frames
		sprite.visible = true
		rig.visible = false
		_sprite_mat = ShaderMaterial.new()
		_sprite_mat.shader = SPRITE_SHADER
		_sprite_mat.set_shader_parameter(&"alt_palette", alt_palette)
		_sprite_mat.set_shader_parameter(&"alt_tint", Vector3(warrior.alt_primary_color.r, warrior.alt_primary_color.g, warrior.alt_primary_color.b))
		sprite.material = _sprite_mat
	else:
		sprite.visible = false
		sprite.material = null
		_sprite_mat = null
		rig.visible = true
	tag_label.text = "CPU" if source is CpuBrain else ("P%d" % index)
	tag_label.add_theme_color_override("font_color", color)
	_setup_aura(warrior)
	facing = 1 if index == 1 else -1
	health = max_health
	meter = 0.0
	hurtbox.heavy_bear_mode = (warrior != null and warrior.id == &"wojtek")
	match_damage_dealt = 0.0
	last_hit_frame = -1
	match_max_combo = 0
	match_parries = 0
	match_guard_crushes = 0
	match_ultimates = 0
	_did_first_attack = false
	_refresh_guard_max(true)
	_reset_round_state()
	sync_visuals()


## Connected to RoundManager.round_started: health & cooldowns reset, meter
## carries across rounds so Ultimates shine during the match, fighters reset
## face-to-face at spawn.
func _on_round_started(round_no: int) -> void:
	health = max_health
	sim_pos = spawn_position
	global_position = sim_pos
	sim_vel = Vector2.ZERO
	grounded = true
	facing = 1 if player_index == 1 else -1
	input_enabled = false
	_reset_round_state()
	state_machine.force(StateMachine.State.IDLE)
	input_source.reset_for_round(round_no)
	health_changed.emit(self, health)
	meter_changed.emit(self, meter)
	cooldowns_changed.emit(self, skill_cooldowns.duplicate())
	sync_visuals()


func _reset_round_state() -> void:
	_cancel_attack()
	hurtbox.set_crouching(false)
	_stun_frames = 0
	_blockstun_frames = 0
	_dash_carry_vx = 0.0
	seize_frames = 0
	_grab_started_airborne = false
	_air_grab_snatch_frames = 0
	otg_hits_taken = 0
	_throw_started_combo = false
	combo_taken = 0
	wall_bounce_used = false
	ground_bounce_used = false
	throw_invuln_frames = 0
	parry_cooldown_frames = 0
	_guard_regen_delay = 0
	_refresh_guard_max(true)
	simo_ammo = SIMO_MAX_AMMO
	simo_reload_frames = 0
	if data != null and data.id == &"simo_hayha":
		simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, false)
	for k in skill_cooldowns:
		skill_cooldowns[k] = 0
	move_cooldowns.clear()
	spam_heat.clear()
	is_spam_unsafe = false
	_last_used_move = &""
	dash_frames = 0
	dash_dir = 0
	dash_cooldown_frames = 0
	last_tap_dir = 0
	last_tap_frames = 0
	buffered_attack = &""
	buffer_frames = 0
	buffered_dash_dir = 0
	buffered_dash_frames = 0
	buffered_jump_frames = 0
	_rush_dash_active = false
	_quick_rise_active = false
	_back_roll_active = false
	_forward_roll_active = false
	armor_active = false
	clash_super_armor = false
	_end_kei_monster()
	hans_pump_stacks = 0
	hans_pump_decay = 0
	hans_armor_hits = 0
	_counter_stance_frames = 0
	_counter_stance_kind = &""
	hans_pose_invuln_frames = 0
	hans_pose_hold_frames = 0
	_kei_second_wind_used = false
	kharl_topspin_stacks = 0
	_end_kharl_chain(false)
	chain_locked = false
	evade_invuln_frames = 0
	wakeup_invuln_frames = 0
	corner_hits_taken = 0
	burst_cooldown_frames = 0
	proj_invuln_frames = 0
	_dash_graze_cd = 0
	air_jumps_left = 1
	_air_normals_used = 0
	_passive_hits = 0
	_passive_skill_serial = -1
	_melee_proj_scaled_serial = -1
	_riposte_frames = 0
	_berserker_active = false
	_tempest_frames = 0
	_wojtek_morale_frames = 0
	_wojtek_ration_cd = 0
	wojtek_shells = 2
	if data != null and data.id == &"wojtek":
		wojtek_shells_changed.emit(self, wojtek_shells, WOJTEK_MAX_SHELLS, false)
	_passive_callout_cd = 0
	_landing_squash = 0.0
	_attack_punch = 0.0
	_kd_landed = false
	_kd_landed_frames = 0
	_ko_from_knockdown = false
	_jab_chain_used = false
	prev_input_bits = 0
	_recent_move_dir = 0
	_recent_dir_frames = 0
	_recent_down_frames = 0
	_attack_elapsed_frames = 0
	_clear_chord()
	_clear_parry_hold()
	block_lockout_frames = 0


func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled
	if not enabled:
		_clear_chord()
		_clear_parry_hold()


func play_victory() -> void:
	if health > 0.0:
		_cancel_attack()
		_clear_chord()
		_clear_parry_hold()
		state_machine.force(StateMachine.State.VICTORY)
		# No voice here: the round-win pose is silent. The champion's victory line plays
		# on the Victory screen (match won) and on the Defeat screen (the champ who beat you).


func can_voluntary_tag() -> bool:
	if not input_enabled or health <= 0.0 or not grounded or chain_locked or kharl_chain_active:
		return false
	var s := state_machine.state
	if s == StateMachine.State.IDLE or s == StateMachine.State.WALK or s == StateMachine.State.CROUCH:
		return true
	# Active Tag-Cancel: spend 25% Super Meter on hit-confirm to tag-switch mid-combo!
	return s == StateMachine.State.ATTACK and combo_hit_landed and meter >= 25.0


func export_tag_slot() -> Dictionary:
	return {
		"skill_cooldowns": skill_cooldowns.duplicate(),
		"simo_ammo": simo_ammo,
		"wojtek_shells": wojtek_shells,
		"guard_health": guard_health,
	}


func import_tag_slot(slot: Dictionary, shared_burst_cd: int) -> void:
	burst_cooldown_frames = shared_burst_cd
	if slot.is_empty():
		return
	if slot.has("skill_cooldowns"):
		var cds: Dictionary = slot["skill_cooldowns"]
		for k in skill_cooldowns:
			skill_cooldowns[k] = int(cds.get(k, 0))
		cooldowns_changed.emit(self, skill_cooldowns.duplicate())
	if data != null and data.id == &"simo_hayha":
		simo_ammo = clampi(int(slot.get("simo_ammo", SIMO_MAX_AMMO)), 0, SIMO_MAX_AMMO)
		simo_reload_frames = 0
		simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, false)
	if data != null and data.id == &"wojtek":
		wojtek_shells = clampi(int(slot.get("wojtek_shells", 2)), 0, WOJTEK_MAX_SHELLS)
		wojtek_shells_changed.emit(self, wojtek_shells, WOJTEK_MAX_SHELLS, false)
	guard_health = clampf(float(slot.get("guard_health", guard_max)), guard_max * 0.35, guard_max)
	guard_changed.emit(self, guard_health, guard_max)


func swap_warrior_mid_match(new_warrior: WarriorData, carry_hp: float, new_max_hp: float, stage_id: StringName, alt_palette: bool, is_round_reset: bool = false) -> void:
	data = new_warrior
	max_health = new_max_hp
	health = clampf(carry_hp, 1.0, new_max_hp)
	var kit: Dictionary = Balance.CHAMPION_KITS.get(new_warrior.id, {})
	_damage_multiplier = new_warrior.damage_multiplier() * float(kit.get("damage_bonus", 1.0))
	_timing_scale = new_warrior.timing_scale() * float(kit.get("timing_bonus", 1.0))
	if cpu_tier != null:
		_damage_multiplier *= cpu_tier.damage_multiplier
	var color := P1_COLOR if player_index == 1 else P2_COLOR
	rig.setup(new_warrior, alt_palette, color.darkened(0.55))
	if new_warrior.sprite_frames != null:
		sprite.sprite_frames = new_warrior.sprite_frames
		sprite.visible = true
		rig.visible = false
		_sprite_mat = ShaderMaterial.new()
		_sprite_mat.shader = SPRITE_SHADER
		_sprite_mat.set_shader_parameter(&"alt_palette", alt_palette)
		_sprite_mat.set_shader_parameter(&"alt_tint", Vector3(new_warrior.alt_primary_color.r, new_warrior.alt_primary_color.g, new_warrior.alt_primary_color.b))
		sprite.material = _sprite_mat
		if sprite.sprite_frames.has_animation(&"idle"):
			sprite.play(&"idle")
	else:
		sprite.visible = false
		sprite.material = null
		_sprite_mat = null
		rig.visible = true
	_setup_aura(new_warrior)
	hurtbox.heavy_bear_mode = (new_warrior != null and new_warrior.id == &"wojtek")
	_reset_round_state()
	if is_round_reset:
		wakeup_invuln_frames = 0
		sim_vel = Vector2.ZERO
	else:
		wakeup_invuln_frames = 22
		sim_vel = Vector2(float(facing) * 240.0, 0.0)
	grounded = true
	sim_pos.y = Balance.FLOOR_Y
	state_machine.force(StateMachine.State.IDLE)
	set_home_turf(stage_id)
	_refresh_guard_max(true)
	health_changed.emit(self, health)
	cooldowns_changed.emit(self, skill_cooldowns.duplicate())
	sync_visuals()
	if not is_round_reset:
		_play_attack_voice(true)


# --- Queries ---------------------------------------------------------------

func can_be_hit(allow_otg: bool = false) -> bool:
	var s := state_machine.state
	# Keep KO floor lock intact: never allow hits/OTG on a KO'd fighter.
	if health <= 0.0 or s == StateMachine.State.KO:
		return false
	if wakeup_invuln_frames > 0 or (evade_invuln_frames > 0 or hans_pose_invuln_frames > 0):
		return false
	# Kei is fully untouchable from the moment he ignites until the Monster swap has FINISHED, so a hit can
	# never knock him out of the transformation (previously only the first 6 frames were protected, which let
	# opponents interrupt the animation while the swap still went through).
	if kei_transform_frames > 0 and data != null and data.id == &"dev_kei":
		return false
	# Ultimate caster is invulnerable during cut-in & first 6 startup frames,
	# then CAN be hit/interrupted mid-Ult (unless it's an already-launched projectile!).
	if s == StateMachine.State.ATTACK and attack_name == &"ultimate" and attack_phase == Phase.STARTUP and _phase_frames < 6:
		return false
	# Brief backdash evade frames (Tekken / SF backdash feel; Simo's Arctic Snow-Step gets +3f!).
	var bd_invuln := Balance.BACKDASH_INVULN_FRAMES + (3 if data != null and data.id == &"simo_hayha" else 0)
	if s == StateMachine.State.DASH and dash_dir == -facing \
			and dash_frames > Balance.DASH_FRAMES - bd_invuln:
		return false
	if s == StateMachine.State.KNOCKDOWN:
		# Mid-air before touching the floor: still juggleable by normal combo follow-ups!
		if not _kd_landed and not grounded:
			return health > 0.0
		if otg_hits_taken >= OTG_MAX_HITS:
			return false
		return allow_otg and health > 0.0
	return s != StateMachine.State.GETUP \
		and s != StateMachine.State.KO \
		and s != StateMachine.State.GRABBED \
		and s != StateMachine.State.SEIZE_THROW


## True when Shadow-Stepping, Wall-Kick Vaulting, or Forward Corner Tech-Rolling
## so the fighter smoothly passes through a corner oppressor instead of getting wall-trapped!
func is_phasing_through() -> bool:
	if _forward_roll_active and state_machine.state == StateMachine.State.GETUP:
		return true
	if (evade_invuln_frames > 0 or hans_pose_invuln_frames > 0) and state_machine.state == StateMachine.State.ATTACK \
			and attack_name in [&"feint_step", &"back_seize", &"skill_back"]:
		# Nai Khanom Tom's Tiger Phantom Lunge (skill_back) should NOT phase past an opponent already right in front in a combo!
		if data != null and data.id == &"nai_khanom_tom" and attack_name == &"skill_back" and opponent != null \
				and opponent.state_machine.state in [StateMachine.State.HITSTUN, StateMachine.State.PARRIED, StateMachine.State.KNOCKDOWN] \
				and absf(opponent.sim_pos.x - sim_pos.x) <= 130.0:
			return false
		return true
	return false


func can_destroy_projectile() -> bool:
	if state_machine.state != StateMachine.State.ATTACK or data == null:
		return false
	if attack_phase == Phase.RECOVERY:
		return false
	return attack_name == &"skill_forward" and data.id in [&"leonidas", &"musashi", &"ragnar", &"nai_khanom_tom", &"joan_of_arc", &"wojtek"]


func can_burst_escape() -> bool:
	if not input_enabled or burst_cooldown_frames > 0 or opponent == null:
		return false
	# A burst forces the opponent into hitstun, so it must not cancel Ultimates or Kei's transformation.
	if opponent.kei_transform_frames > 0 and opponent.data != null and opponent.data.id == &"dev_kei":
		return false
	if opponent.state_machine.state == StateMachine.State.ATTACK and opponent.attack_name == &"ultimate":
		return false
	var s := state_machine.state
	if s == StateMachine.State.KO or s == StateMachine.State.KNOCKDOWN or s == StateMachine.State.GRABBED or s == StateMachine.State.SEIZE_THROW:
		return false
	if meter < Balance.BURST_METER_COST:
		return false
	# In hitstun, require at least 3 hits taken so early confirms never get instantly negated;
	# while blocking, Burst acts as a 50-meter Guard Reversal ONLY during real blockstun & close range!
	if absf(opponent.sim_pos.x - sim_pos.x) > 270.0:
		return false
	if s == StateMachine.State.HITSTUN:
		return combo_taken >= 3
	return (s == StateMachine.State.BLOCK or s == StateMachine.State.CROUCH_BLOCK) and _blockstun_frames > 0


func _trigger_burst_escape() -> void:
	meter = maxf(meter - Balance.BURST_METER_COST, 0.0)
	meter_changed.emit(self, meter)
	corner_hits_taken = 0
	burst_cooldown_frames = 600 # 10.0 s cooldown (tactical SF6/GG burst pace — no burst spam!)
	wakeup_invuln_frames = 15
	_cancel_attack()
	_clear_chord()
	_clear_parry_hold()
	_stun_frames = 0
	_blockstun_frames = 0
	combo_taken = 0
	hurtbox.set_crouching(false)
	state_machine.force(StateMachine.State.IDLE if grounded else StateMachine.State.JUMP)
	# Blast opponent away cleanly + push self comfortably out of the corner!
	var away_opp := 1.0 if opponent.sim_pos.x >= sim_pos.x else -1.0
	opponent._cancel_attack()
	opponent.sim_vel = Vector2(away_opp * (Balance.BURST_PUSHBACK * 1.15), -210.0)
	opponent.grounded = false
	opponent._stun_frames = 20
	opponent.state_machine.force(StateMachine.State.HITSTUN)
	if is_cornered():
		nudge(away_opp * 54.0)
	if effects_layer != null:
		CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -96), Color(1.0, 0.92, 0.35), 200.0, 0.32, 1.0, 12.0)
		CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(0, -96), Color(1.0, 0.94, 0.45), 16, 480.0, 0.30)
	_flash_visual(Color(1.0, 0.94, 0.45))
	_play_hit(&"parry_clang", 1.0, 0.5)
	_play_attack_voice(false)
	burst_triggered.emit(self, opponent)


## Allows simultaneous Dual Ultimates / Counter-Ultimates during an active cut-in!
func can_counter_ultimate() -> bool:
	var kei_free_ult := (data != null and data.id == &"dev_kei" and kei_monster_frames > 0 and kei_finisher_lockout <= 0)
	if not input_enabled or (meter < Balance.ULTIMATE_COST and not kei_free_ult):
		return false
	var s := state_machine.state
	if s == StateMachine.State.ATTACK and attack_name == &"ultimate":
		return false
	return s != StateMachine.State.KO \
		and s != StateMachine.State.KNOCKDOWN \
		and s != StateMachine.State.GRABBED \
		and s != StateMachine.State.SEIZE_THROW


func trigger_counter_ultimate() -> void:
	_clear_chord()
	_clear_parry_hold()
	_face_opponent()
	_start_attack(&"ultimate")


func set_home_turf(stage_id: StringName) -> void:
	if data == null or GameState.is_tournament():
		home_turf_buff = {}
		_refresh_guard_max(true)
		return
	# CPU Bosses in Arcade Mode never receive Home-Turf buffs (only player-controlled bosses get them!).
	if data.is_boss and (input_source is CpuBrain or (GameState.is_arcade() and player_index == 2)):
		home_turf_buff = {}
		_refresh_guard_max(true)
		return
	home_turf_buff = Balance.home_turf_for(stage_id, data.id)
	_refresh_guard_max(true)


func _refresh_guard_max(refill: bool = false) -> void:
	var leonidas_mult := 1.40 if (data != null and data.id == &"leonidas") else 1.0
	var turf_mult := float(home_turf_buff.get("guard_mult", 1.0))
	guard_max = Balance.GUARD_MAX * leonidas_mult * turf_mult
	if refill:
		guard_health = guard_max
	else:
		guard_health = minf(guard_health, guard_max)
	guard_changed.emit(self, guard_health, guard_max)


func is_in_rage() -> bool:
	var thresh := float(home_turf_buff.get("rage_threshold", 0.25))
	return health > 0.0 and health <= max_health * thresh


func is_counter_vulnerable() -> bool:
	var s := state_machine.state
	if s == StateMachine.State.PARRY_FAIL or s == StateMachine.State.PARRIED:
		return true
	if s == StateMachine.State.ATTACK:
		if attack_phase == Phase.STARTUP:
			return true
		if attack_phase == Phase.RECOVERY and is_spam_unsafe:
			return true
	return false


func is_blocking() -> bool:
	var s := state_machine.state
	return (s == StateMachine.State.BLOCK or s == StateMachine.State.CROUCH_BLOCK) \
		and grounded and block_lockout_frames <= 0


## Authentic AAA High / Low / Overhead guard rules:
## - Low attacks MUST be blocked crouching (CROUCH_BLOCK).
## - Overhead / jumping attacks MUST be blocked standing (BLOCK).
## - Mid / High attacks are blocked by either stance.
func _can_directional_guard() -> bool:
	if not grounded or block_lockout_frames > 0:
		return false
	var s := state_machine.state
	if s == StateMachine.State.BLOCK or s == StateMachine.State.CROUCH_BLOCK:
		return true
	if _holding_back and s in [StateMachine.State.IDLE, StateMachine.State.WALK, StateMachine.State.CROUCH]:
		return true
	return false


func blocks_attack_height(attack_height: StringName) -> bool:
	if not _can_directional_guard():
		return false
	var is_crouch_guard := (state_machine.state == StateMachine.State.CROUCH_BLOCK) or _holding_down_back
	if attack_height == &"low":
		return is_crouch_guard
	if attack_height == &"overhead":
		return not is_crouch_guard
	return true


func is_in_parry_window(attack_height: StringName = &"mid") -> bool:
	return _can_directional_guard() and parry_window_frames > 0 and blocks_attack_height(attack_height)


func is_crouching() -> bool:
	var s := state_machine.state
	if s == StateMachine.State.CROUCH or s == StateMachine.State.CROUCH_BLOCK:
		return true
	if s == StateMachine.State.ATTACK and (attack_name == &"crouch_light" or attack_name == &"crouch_heavy" or attack_name == &"skill_low"):
		return true
	return false


func is_airborne() -> bool:
	return state_machine.state == StateMachine.State.JUMP or not grounded


func is_attacking() -> bool:
	return state_machine.state == StateMachine.State.ATTACK


func is_cornered() -> bool:
	return sim_pos.x <= _min_x() + 6.0 or sim_pos.x >= _max_x() - 6.0


func is_skill_ready(skill_name: StringName) -> bool:
	return int(skill_cooldowns.get(skill_name, 0)) <= 0


func is_move_ready(move_name: StringName) -> bool:
	return int(move_cooldowns.get(move_name, 0)) <= 0


func attack_length(attack: StringName) -> float:
	var info: Dictionary = Balance.ATTACKS[attack]
	# Grabs use realistic hand/clinch reach (independent of weapon reach_rating so spears/rifles never Bluetooth-grab!)
	if info.get("is_grab", false):
		var grab_len := 38.0
		match attack:
			&"seize":
				grab_len = 38.0
			&"grab_back":
				grab_len = 44.0
			&"grab_ground", &"grab_low":
				grab_len = 48.0
			&"grab_forward":
				grab_len = 54.0
			&"grab_air":
				grab_len = 64.0
		if data != null and data.id in _HEAVY_GRAPPLERS and attack != &"seize":
			grab_len *= _GRAPPLER_REACH_BONUS
		return grab_len
	var scale_value: float = info["reach_scale"]
	var kit: Dictionary = Balance.CHAMPION_KITS.get(data.id, {})
	var base_reach := data.reach_length() + float(kit.get("reach_bonus", 0.0))
	# Simo Hayha's reach_rating=5 is for his Mosin-Nagant rifle shots; close-quarters melee strikes use short rifle-butt reach!
	if data != null and data.id == &"simo_hayha" and not (attack in SIMO_RIFLE_MOVES) and attack != &"ultimate":
		base_reach = 78.0
	var length := base_reach * scale_value
	if attack == &"skill_back":
		length = maxf(length, 96.0 * scale_value)
	if attack == &"ultimate":
		length += data.special_reach_bonus
	return length


func attack_range(attack: StringName) -> float:
	return Balance.BODY_HALF_WIDTH + Balance.HURTBOX_STAND_SIZE.x * 0.5 + attack_length(attack)


func nudge(amount: float) -> float:
	var before := sim_pos.x
	sim_pos.x = clampf(before + amount, _min_x(), _max_x())
	return sim_pos.x - before


func attack_progress() -> float:
	if attack_name == &"":
		return 0.0
	match attack_phase:
		Phase.STARTUP:
			return 0.30 * clampf(float(_phase_frames) / float(maxi(1, _startup_frames)), 0.0, 1.0)
		Phase.ACTIVE:
			return 0.30 + 0.36 * clampf(float(_phase_frames) / float(maxi(1, _active_frames)), 0.0, 1.0)
		Phase.RECOVERY:
			return 0.66 + 0.34 * clampf(float(_phase_frames) / float(maxi(1, _recovery_frames)), 0.0, 1.0)
	return 0.0


# --- Single 60 Hz simulation tick (driven by Match) ------------------------

func sample_input_bits() -> int:
	if input_source == null:
		return 0
	return input_source.sample_bits()


## Street Fighter 6 / Tekken 8 Hitstop Input Buffering:
## Captures button presses, 2-button chord upgrades (F+G / F+H / G+H), directional memory,
## Super-Jump Chase (W), and Rush Dash Cancels (fwd, fwd) DURING impact hitstop freeze frames
## so NO combo input or chord is EVER dropped!
func capture_hitstop_input(bits: int) -> void:
	if data == null or not input_enabled:
		prev_input_bits = bits
		return
	var pressed := bits & ~prev_input_bits
	prev_input_bits = bits
	var live_mdir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	if live_mdir != 0:
		_recent_move_dir = live_mdir
		_recent_dir_frames = 10
	if (bits & InputSource.DOWN) != 0:
		_recent_down_frames = 10
	if pressed == 0:
		return
	_buffer_input_snapshot(bits, pressed)


func _buffer_input_snapshot(bits: int, pressed: int) -> void:
	var live_mdir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	var buf_atk := _peek_buffered_attack(bits, pressed)
	if buf_atk != &"":
		# Seamless 2-button chord upgrade if the 2nd button lands 1-3 frames after the 1st (even during hitstop!):
		if buffer_frames > 0 and ((buffered_attack in LIGHT_FAMILY and (pressed & InputSource.HEAVY) != 0) or (buffered_attack in HEAVY_FAMILY and (pressed & InputSource.LIGHT) != 0)):
			var b_air := (not grounded) or ((bits & InputSource.UP) != 0) or (buffered_attack in [&"jump_light", &"jump_heavy"])
			var b_low := ((bits & InputSource.DOWN) != 0) or (_recent_down_frames > 0) or (buffered_attack in [&"crouch_light", &"crouch_heavy"])
			var b_dir := live_mdir if live_mdir != 0 else _recent_move_dir
			if b_dir == 0:
				if buffered_attack in [&"back_light", &"back_heavy"]:
					b_dir = -facing
				elif buffered_attack in [&"forward_light", &"forward_heavy"]:
					b_dir = facing
			buf_atk = _chord_skill_name(b_air, b_low, b_dir)
		elif buffer_frames > 0 and ((buffered_attack in LIGHT_FAMILY and (pressed & InputSource.SEIZE) != 0) or (buffered_attack in [&"seize", &"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"grab_air", &"forward_seize", &"back_seize", &"crouch_seize", &"jump_seize"] and (pressed & InputSource.LIGHT) != 0)):
			var bg_air := (not grounded) or ((bits & InputSource.UP) != 0) or (buffered_attack in [&"jump_light", &"jump_seize"])
			var bg_low := ((bits & InputSource.DOWN) != 0) or (_recent_down_frames > 0) or (buffered_attack in [&"crouch_light", &"crouch_seize"])
			var bg_dir := live_mdir if live_mdir != 0 else _recent_move_dir
			if bg_dir == 0:
				if buffered_attack in [&"back_light", &"back_seize"]:
					bg_dir = -facing
				elif buffered_attack in [&"forward_light", &"forward_seize"]:
					bg_dir = facing
			buf_atk = _chord_grab_name(bg_air, bg_low, bg_dir)
		elif buffer_frames > 0 and grounded and ((buffered_attack in HEAVY_FAMILY and (pressed & InputSource.SEIZE) != 0) or (buffered_attack in [&"seize", &"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"forward_seize", &"back_seize", &"crouch_seize"] and (pressed & InputSource.HEAVY) != 0)):
			buf_atk = &"power_launcher"
		buffered_attack = buf_atk
		buffer_frames = Balance.INPUT_BUFFER_FRAMES
	if (pressed & InputSource.UP) != 0:
		buffered_jump_frames = Balance.INPUT_BUFFER_FRAMES
	var tap_dir := int((pressed & InputSource.RIGHT) != 0) - int((pressed & InputSource.LEFT) != 0)
	if tap_dir != 0:
		if tap_dir == last_tap_dir and last_tap_frames > 0:
			buffered_dash_dir = tap_dir
			buffered_dash_frames = Balance.INPUT_BUFFER_FRAMES
			last_tap_dir = 0
			last_tap_frames = 0
		else:
			last_tap_dir = tap_dir
			last_tap_frames = Balance.DASH_TAP_WINDOW_FRAMES


## Immediately consumes any buffered attack / dash / jump on the exact frame a fighter
## exits hitstun, blockstun, getup, landing lag, or attack recovery (zero 1-frame dead tick!).
func _consume_buffered_action_on_free(bits: int) -> bool:
	if not input_enabled:
		return false
	if grounded:
		_face_opponent()
		if buffered_attack != &"" and _can_use(buffered_attack):
			var atk := buffered_attack
			buffered_attack = &""
			buffer_frames = 0
			_clear_parry_hold()
			if Balance.ATTACKS[atk].get("air_only", false):
				var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
				sim_vel.y = Balance.JUMP_VELOCITY * (0.72 if atk == &"skill_air" else 0.62)
				sim_vel.x = float(move_dir) * Balance.JUMP_FORWARD_SPEED
				grounded = false
			_start_attack(atk)
			return true
		if buffered_dash_dir != 0 and dash_cooldown_frames <= 0:
			var ddir := buffered_dash_dir
			buffered_dash_dir = 0
			buffered_dash_frames = 0
			_start_dash(ddir)
			return true
		if buffered_jump_frames > 0 and chord_pending_bit == 0:
			buffered_jump_frames = 0
			_clear_chord()
			_clear_parry_hold()
			var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
			var corner_vault := is_cornered() and move_dir != 0 and move_dir == facing
			sim_vel.y = Balance.JUMP_VELOCITY * (1.06 if corner_vault else 1.0)
			sim_vel.x = float(move_dir) * Balance.JUMP_FORWARD_SPEED * (1.28 if corner_vault else 1.0)
			grounded = false
			hurtbox.set_crouching(false)
			state_machine.change(StateMachine.State.JUMP)
			if effects_layer != null:
				CombatVfx.spawn_dust_puff(effects_layer, sim_pos, move_dir if corner_vault else 0, 9 if corner_vault else 7)
			_play(&"jump", 1.08 if corner_vault else 1.0)
			return true
	elif buffered_attack != &"":
		var mapped_buf := buffered_attack
		if mapped_buf in LIGHT_FAMILY and mapped_buf != &"jump_light":
			mapped_buf = &"jump_light"
		elif mapped_buf in HEAVY_FAMILY and mapped_buf != &"jump_heavy":
			mapped_buf = &"jump_heavy"
		elif Balance.SKILL_COOLDOWNS.has(mapped_buf) and mapped_buf != &"skill_air":
			mapped_buf = &"skill_air"
		elif mapped_buf in [&"seize", &"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"forward_seize", &"back_seize", &"crouch_seize"]:
			mapped_buf = &"grab_air"
		elif mapped_buf in [&"grab_ground", &"grab_forward", &"grab_back", &"grab_low"]:
			mapped_buf = &"grab_air"
		if mapped_buf in [&"jump_light", &"jump_heavy", &"jump_seize", &"skill_air", &"grab_air"] and _can_use(mapped_buf):
			buffered_attack = &""
			buffer_frames = 0
			_start_attack(mapped_buf)
			return true
	return false


func step_tick(bits: int, sim_frame: int) -> void:
	_step_dev_states()
	# Auto-release rally lock if KO'd or if Kharl is no longer actively rallying
	if chain_locked and (health <= 0.0 or opponent == null or not opponent.kharl_chain_active):
		chain_locked = false
	if chain_locked:
		# Locked in Kharl's Rally: CANNOT walk, dash, jump, or attack —
		# but real gravity, air-juggle physics, hitstun/guard-break, and grounded Hold-Back blocking stay active!
		if block_lockout_frames > 0:
			block_lockout_frames -= 1
		state_machine.step_tick()
		var cl_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
		_holding_back = (cl_dir == -facing)
		_holding_down_back = _holding_back and ((bits & InputSource.DOWN) != 0)
		match state_machine.state:
			StateMachine.State.HITSTUN, StateMachine.State.PARRIED:
				if grounded:
					_apply_friction()
				_stun_frames -= 1
				if _stun_frames <= 0 and grounded:
					hurtbox.set_crouching(false)
					if _holding_back and block_lockout_frames <= 0:
						state_machine.change(StateMachine.State.CROUCH_BLOCK if _holding_down_back else StateMachine.State.BLOCK)
					else:
						state_machine.change(StateMachine.State.IDLE)
			StateMachine.State.KNOCKDOWN:
				_process_knockdown(0, 0)
			StateMachine.State.KO:
				_apply_friction()
			_:
				if grounded:
					_apply_friction()
					if _blockstun_frames > 0:
						_blockstun_frames -= 1
					if _blockstun_frames > 0 or (_holding_back and block_lockout_frames <= 0):
						hurtbox.set_crouching(_holding_down_back)
						state_machine.change(StateMachine.State.CROUCH_BLOCK if _holding_down_back else StateMachine.State.BLOCK)
					else:
						hurtbox.set_crouching(false)
						state_machine.change(StateMachine.State.IDLE)
				else:
					hurtbox.set_crouching(false)
		_integrate_kinematics()
		prev_input_bits = bits
		return
	if kharl_chain_active:
		if health <= 0.0:
			_end_kharl_chain(false)
		else:
			_step_kharl_chain_input(bits)
			prev_input_bits = bits
			sim_vel.x = 0.0
			_integrate_kinematics()
			return
	if data == null:
		return

	# Tick skill cooldowns.
	var cd_changed := false
	for k in skill_cooldowns:
		var cur: int = skill_cooldowns[k]
		if cur > 0:
			skill_cooldowns[k] = cur - 1
			cd_changed = true
	if cd_changed:
		cooldowns_changed.emit(self, skill_cooldowns.duplicate())

	# Tick brief per-move cooldowns.
	var expired_moves: Array[StringName] = []
	for m in move_cooldowns:
		var mcd: int = int(move_cooldowns[m]) - 1
		if mcd <= 0:
			expired_moves.append(m)
		else:
			move_cooldowns[m] = mcd
	for m in expired_moves:
		move_cooldowns.erase(m)

	# Decay anti-spam heat over 3 seconds.
	var expired_heat: Array[StringName] = []
	for h_move in spam_heat:
		var entry: Dictionary = spam_heat[h_move]
		var dec: int = int(entry["decay"]) - 1
		if dec <= 0:
			expired_heat.append(h_move)
		else:
			entry["decay"] = dec
	for h_move in expired_heat:
		spam_heat.erase(h_move)

	if dash_cooldown_frames > 0:
		dash_cooldown_frames -= 1
	if last_tap_frames > 0:
		last_tap_frames -= 1
		if last_tap_frames <= 0:
			last_tap_dir = 0
	if block_lockout_frames > 0:
		block_lockout_frames -= 1
	if throw_invuln_frames > 0:
		throw_invuln_frames -= 1
	if parry_cooldown_frames > 0:
		parry_cooldown_frames -= 1
	if _blockstun_frames <= 0:
		if _guard_regen_delay > 0:
			_guard_regen_delay -= 1
		elif guard_health < guard_max:
			guard_health = minf(guard_max, guard_health + Balance.GUARD_REGEN_PER_TICK)
			guard_changed.emit(self, guard_health, guard_max)
	if wakeup_invuln_frames > 0:
		wakeup_invuln_frames -= 1
	if evade_invuln_frames > 0:
		evade_invuln_frames -= 1
	if _counter_stance_frames > 0:
		_counter_stance_frames -= 1
		if _counter_stance_frames == 0:
			_counter_stance_kind = &""
	if burst_cooldown_frames > 0:
		burst_cooldown_frames -= 1
	if proj_invuln_frames > 0:
		proj_invuln_frames -= 1
	if _dash_graze_cd > 0:
		_dash_graze_cd -= 1
	if _riposte_frames > 0:
		_riposte_frames -= 1
	if _tempest_frames > 0:
		_tempest_frames -= 1
	if _wojtek_morale_frames > 0:
		_wojtek_morale_frames -= 1
		if _wojtek_morale_frames == 0 and data != null and data.id == &"wojtek":
			wojtek_shells_changed.emit(self, wojtek_shells, WOJTEK_MAX_SHELLS, false)
	if _wojtek_ration_cd > 0:
		_wojtek_ration_cd -= 1
	if _passive_callout_cd > 0:
		_passive_callout_cd -= 1
	# Zeus Passive ("OLYMPUS SOVEREIGN"): steady neutral Super Meter generation while poised!
	if data.id == &"zeus" and input_enabled and grounded \
			and (state_machine.state == StateMachine.State.IDLE or state_machine.state == StateMachine.State.WALK):
		if meter < Balance.METER_MAX:
			add_meter(0.022)
	# Ragnar Passive ("BERSERKER BLOOD"): ignites below 50% HP (+15% damage, +25% meter gain); clears if healed back above 50%!
	if data.id == &"ragnar":
		if health > 0.0 and health <= max_health * 0.50 and not _berserker_active:
			_berserker_active = true
			_emit_passive("BERSERKER BLOOD!", Color(1.0, 0.36, 0.20))
			if effects_layer != null:
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -96), Color(1.0, 0.34, 0.18), 145.0, 0.28, 1.0, 9.0)
		elif _berserker_active and health > max_health * 0.50:
			_berserker_active = false
	if not is_cornered():
		corner_hits_taken = 0
	if buffer_frames > 0:
		buffer_frames -= 1
		if buffer_frames <= 0:
			buffered_attack = &""
	if buffered_dash_frames > 0:
		buffered_dash_frames -= 1
		if buffered_dash_frames <= 0:
			buffered_dash_dir = 0
	if buffered_jump_frames > 0:
		buffered_jump_frames -= 1

	state_machine.step_tick()

	var pressed := bits & ~prev_input_bits
	var live_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	var tap_dir_tick := int((pressed & InputSource.RIGHT) != 0) - int((pressed & InputSource.LEFT) != 0)
	_holding_back = (live_dir == -facing)
	_holding_down_back = _holding_back and ((bits & InputSource.DOWN) != 0)
	# Timed-Back Just-Guard Parry window (7f on fresh Back press with cooldown so mashing Back can't stay permanently active!)
	if tap_dir_tick == -facing and grounded and block_lockout_frames <= 0 and parry_cooldown_frames <= 0:
		parry_window_frames = 7
		parry_cooldown_frames = Balance.PARRY_COOLDOWN_FRAMES
	elif not _holding_back and state_machine.state != StateMachine.State.BLOCK and state_machine.state != StateMachine.State.CROUCH_BLOCK:
		parry_window_frames = 0
	if parry_window_frames > 0 and tap_dir_tick != -facing:
		parry_window_frames -= 1

	# Anti-Corner-Pinning Burst / Guard Reversal (U+I+O = all 3 attack buttons together!)
	var three_btn_held := ((bits & InputSource.LIGHT) != 0 and (bits & InputSource.HEAVY) != 0 and (bits & InputSource.SEIZE) != 0)
	var any_atk_pressed := ((pressed & (InputSource.LIGHT | InputSource.HEAVY | InputSource.SEIZE)) != 0)
	var burst_input := three_btn_held and any_atk_pressed
	if burst_input and can_burst_escape():
		_trigger_burst_escape()
		prev_input_bits = bits
		return

	# AAA 10-frame directional memory so A+U+I, D+U+I, and S+U+I NEVER drop your direction!
	var _live_mdir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	if _live_mdir != 0:
		_recent_move_dir = _live_mdir
		_recent_dir_frames = 10
	elif _recent_dir_frames > 0:
		_recent_dir_frames -= 1
		if _recent_dir_frames <= 0:
			_recent_move_dir = 0
	if (bits & InputSource.DOWN) != 0:
		_recent_down_frames = 10
	elif _recent_down_frames > 0:
		_recent_down_frames -= 1

	# SF6 / Tekken 13-frame Input Buffer across ALL non-free states (including landing lag & late knockdown!)
	var in_bufferable_state := state_machine.state == StateMachine.State.HITSTUN \
		or state_machine.state == StateMachine.State.GETUP \
		or state_machine.state == StateMachine.State.PARRY \
		or state_machine.state == StateMachine.State.PARRY_FAIL \
		or state_machine.state == StateMachine.State.PARRIED \
		or (state_machine.state == StateMachine.State.KNOCKDOWN and _kd_landed) \
		or _blockstun_frames > 0 \
		or (state_machine.state == StateMachine.State.SEIZE_THROW and seize_frames <= 12) \
		or (state_machine.state == StateMachine.State.ATTACK and (attack_phase == Phase.ACTIVE or attack_phase == Phase.RECOVERY))
	if input_enabled and in_bufferable_state and pressed != 0:
		_buffer_input_snapshot(bits, pressed)

	# Clear legacy parry_active_hold cleanly on Hold-Back guard (no parry_fail penalty when releasing Back!)
	if parry_active_hold:
		if not input_enabled or not grounded or not _holding_back:
			_clear_parry_hold()
		else:
			block_hold_frames += 1

	# Simo Häyhä 5-Round Mosin Magazine tick + Manual Tactical Reload (Double-Tap S / Down, Down)!
	if _down_tap_frames > 0:
		_down_tap_frames -= 1
	if data.id == &"simo_hayha":
		if simo_reload_frames > 0:
			simo_reload_frames -= 1
			if simo_reload_frames == 0:
				simo_ammo = SIMO_MAX_AMMO
				_flash_visual(Color(0.84, 0.96, 1.0))
				_play_hit(&"parry_success", 1.48, -2.5)
				simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, false)
		elif input_enabled and grounded and _blockstun_frames <= 0 and simo_ammo < SIMO_MAX_AMMO and state_machine.state in [
			StateMachine.State.IDLE, StateMachine.State.WALK, StateMachine.State.CROUCH,
			StateMachine.State.BLOCK, StateMachine.State.CROUCH_BLOCK
		]:
			if (pressed & InputSource.DOWN) != 0:
				if _down_tap_frames > 0:
					_down_tap_frames = 0
					_clear_parry_hold()
					simo_start_reload(28)
				else:
					_down_tap_frames = 14

	# Universal K.O. lock: a fighter at 0 HP can NEVER stand up in IDLE/HITSTUN/PARRIED/BLOCK/GETUP!
	if health <= 0.0 and state_machine.state != StateMachine.State.KNOCKDOWN and state_machine.state != StateMachine.State.KO:
		chain_locked = false
		_cancel_attack()
		_clear_chord()
		_clear_parry_hold()
		_blockstun_frames = 0
		hurtbox.set_crouching(false)
		var ko_away := 1.0 if (opponent == null or sim_pos.x >= opponent.sim_pos.x) else -1.0
		_knock_down(ko_away)

	match state_machine.state:
		StateMachine.State.ATTACK:
			_process_attack(bits, pressed)
		StateMachine.State.DASH:
			_process_dash(bits, pressed)
		StateMachine.State.SEIZE_THROW:
			_process_seize_throw(bits, sim_frame)
		StateMachine.State.GRABBED:
			_process_grabbed(pressed)
		StateMachine.State.PARRY, StateMachine.State.PARRY_FAIL, StateMachine.State.PARRIED:
			_process_timed_recovery(bits)
		StateMachine.State.HITSTUN:
			if _try_hitstun_escape(bits, pressed):
				_integrate_kinematics()
				prev_input_bits = bits
				return
			_process_timed_recovery(bits)
		StateMachine.State.KNOCKDOWN:
			_process_knockdown(bits, pressed)
		StateMachine.State.GETUP:
			_process_getup(bits)
		StateMachine.State.KO, StateMachine.State.VICTORY:
			_apply_friction()
		StateMachine.State.JUMP:
			_process_jump(bits, pressed)
		_:
			_process_free(bits, pressed)

	var was_airborne := not grounded
	_integrate_kinematics()

	# Crisp landing dust puff, micro-squash & dive-impact shockwave!
	# Rewarding SF/Tekken rule: landing after a HIT-CONFIRMED aerial attack has ZERO landing lag!
	if was_airborne and grounded:
		_landing_squash = 1.0
		if effects_layer != null:
			CombatVfx.spawn_dust_puff(effects_layer, sim_pos, 0, 8)
		if state_machine.state == StateMachine.State.ATTACK:
			var info: Dictionary = Balance.ATTACKS.get(attack_name, {})
			var is_protected_air_move := attack_name in [&"skill_air", &"grab_air", &"jump_seize"]
			if is_protected_air_move and attack_phase != Phase.RECOVERY:
				# Let air skills, air grabs & jump_seize dives finish their startup/active frames cleanly instead of aborting on landing!
				sim_vel.x *= 0.45
				if effects_layer != null and attack_name in [&"skill_air", &"jump_seize"] and attack_phase == Phase.ACTIVE:
					CombatVfx.spawn_ground_shatter(effects_layer, sim_pos, data.accent_color, 0.78)
				if data != null and data.id == &"wojtek" and attack_name == &"skill_air" and attack_phase == Phase.ACTIVE:
					# Cannonball Drop snaps smoothly to brief landing recovery (or instant cancel on hit!) once touching floor.
					if combo_hit_landed:
						_cancel_attack()
						hurtbox.set_crouching(false)
						state_machine.force(StateMachine.State.IDLE)
					else:
						attack_phase = Phase.RECOVERY
						_phase_frames = 0
						_recovery_frames = mini(_recovery_frames, 7)
						armor_active = false
						hitbox.deactivate()
			else:
				var lag: int = int(info.get("landing_lag", 0))
				if bool(info.get("air_only", false)):
					lag = maxi(lag, 4)
				if lag > 0:
					if effects_layer != null and (attack_name == &"skill_air" or attack_name == &"jump_heavy" or attack_name == &"jump_seize"):
						CombatVfx.spawn_ground_shatter(effects_layer, sim_pos, data.accent_color, 0.78)
						CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos, data.accent_color, 120.0, 0.26, 0.26, 7.5)
					var hit_confirmed := combo_hit_landed
					_cancel_attack()
					if hit_confirmed:
						hurtbox.set_crouching(false)
						sim_vel.x *= 0.35
						state_machine.force(StateMachine.State.IDLE)
					else:
						hurtbox.set_crouching(true)
						sim_vel.x *= 0.25
						_stun_frames = lag
						state_machine.force(StateMachine.State.PARRY_FAIL)

	prev_input_bits = bits


func _integrate_kinematics() -> void:
	# Universal Grab Gravity Suspension: disable raw gravity on BOTH attacker & defender
	# for the full duration of SEIZE_THROW / GRABBED while scripted arcs drive positions.
	if state_machine.state == StateMachine.State.SEIZE_THROW or state_machine.state == StateMachine.State.GRABBED:
		sim_vel.y = 0.0
		sim_pos.x = clampf(sim_pos.x, _min_x(), _max_x())
		return
	if not grounded:
		# Synchronized silky air-combo gravity: BOTH the juggled target AND an airborne attacker
		# chaining mid-air strikes share the same 0.62 float curve so they stay locked in sync!
		var in_air_combo_atk := state_machine.state == StateMachine.State.ATTACK \
			and not (attack_name in [&"jump_seize", &"grab_air"]) \
			and opponent != null and not opponent.grounded and opponent.state_machine.state == StateMachine.State.HITSTUN
		var in_air_skill_windup := state_machine.state == StateMachine.State.ATTACK and attack_name == &"skill_air" and attack_phase == Phase.STARTUP and not (data != null and data.id == &"ragnar")
		# Air grab startup & whiff recovery keep normal 1.0x gravity; only the 4 active catch frames soften to 0.3x!
		var in_air_grab_active := state_machine.state == StateMachine.State.ATTACK and (hitbox.is_grab or attack_name == &"grab_air") and attack_phase == Phase.ACTIVE and _phase_frames <= 4
		var juggle_grav := 0.48 if chain_locked else clampf(JUGGLE_GRAVITY_SCALE + float(maxi(0, air_juggle_hits - 2)) * 0.07, JUGGLE_GRAVITY_SCALE, 1.0)
		var grav_mult := 0.30 if in_air_grab_active else (0.28 if in_air_skill_windup else (juggle_grav if (state_machine.state == StateMachine.State.HITSTUN or in_air_combo_atk) else 1.0))
		if data != null and data.id == &"dev_jenny" and state_machine.state != StateMachine.State.HITSTUN and not in_air_grab_active:
			grav_mult *= 0.85
		sim_vel.y += Balance.GRAVITY * grav_mult * Balance.DT
	sim_pos += sim_vel * Balance.DT
	if sim_pos.y >= Balance.FLOOR_Y:
		sim_pos.y = Balance.FLOOR_Y
		sim_vel.y = 0.0
		grounded = true
		air_jumps_left = 2 if (data != null and data.id == &"dev_jenny") else 1
		_air_normals_used = 0
	else:
		grounded = false
	sim_pos.x = clampf(sim_pos.x, _min_x(), _max_x())


func _is_block_state() -> bool:
	var s := state_machine.state
	return s == StateMachine.State.BLOCK or s == StateMachine.State.CROUCH_BLOCK


func _process_free(bits: int, pressed: int) -> void:
	air_juggle_hits = 0
	_last_combo_move = &""
	_same_move_streak = 0
	combo_taken = 0
	_throw_started_combo = false
	otg_hits_taken = 0
	wall_bounce_used = false
	ground_bounce_used = false
	if not grounded:
		_blockstun_frames = 0
		_clear_parry_hold()
		state_machine.change(StateMachine.State.JUMP)
		return
	if not input_enabled:
		_blockstun_frames = 0
		_apply_friction()
		hurtbox.set_crouching(false)
		state_machine.change(StateMachine.State.IDLE)
		_face_opponent()
		return

	_face_opponent()
	var crouching := (bits & InputSource.DOWN) != 0

	# Authentic fighting-game Blockstun with SF6 / 3rd Strike Just-Guard Parry window on fresh tap!
	if _blockstun_frames > 0:
		_blockstun_frames -= 1
		# Clear double-tap dash during blockstun so tapping Back to Just-Guard never accidentally backdashes!
		last_tap_dir = 0
		last_tap_frames = 0
		var jg_tap := int((pressed & InputSource.RIGHT) != 0) - int((pressed & InputSource.LEFT) != 0)
		if jg_tap == -facing and _blockstun_frames <= JUST_GUARD_WINDOW_FRAMES:
			parry_window_frames = 7
		if _blockstun_frames > 0:
			_apply_friction()
			hurtbox.set_crouching(crouching)
			state_machine.change(StateMachine.State.CROUCH_BLOCK if crouching else StateMachine.State.BLOCK)
			return
		# Blockstun just finished on this exact frame -> grant 5f throw-invuln grace & fall straight through for 0-frame punish!
		throw_invuln_frames = maxi(throw_invuln_frames, Balance.THROW_INVULN_FRAMES)

	var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	var up_held := (bits & InputSource.UP) != 0


	var attack := _resolve_attack_input(bits, pressed, false)
	if attack == &"" and buffered_attack != &"" and _can_use(buffered_attack):
		attack = buffered_attack
		buffered_attack = &""
		buffer_frames = 0
	if attack != &"" and _can_use(attack):
		_clear_parry_hold()
		if Balance.ATTACKS[attack].get("air_only", false) and grounded:
			sim_vel.y = Balance.JUMP_VELOCITY * (0.72 if attack == &"skill_air" else 0.62)
			sim_vel.x = float(move_dir) * Balance.JUMP_FORWARD_SPEED
			grounded = false
		_start_attack(attack)
		return

	if buffered_dash_dir != 0 and dash_cooldown_frames <= 0:
		var ddir := buffered_dash_dir
		buffered_dash_dir = 0
		buffered_dash_frames = 0
		_start_dash(ddir)
		return

	if (up_held or buffered_jump_frames > 0) and chord_pending_bit == 0:
		buffered_jump_frames = 0
		_clear_chord()
		_clear_parry_hold()
		# Corner Vault Boost: jumping forward out of the wall clears corner bullies effortlessly!
		var corner_vault := is_cornered() and move_dir != 0 and move_dir == facing
		sim_vel.y = Balance.JUMP_VELOCITY * (1.06 if corner_vault else 1.0)
		sim_vel.x = float(move_dir) * Balance.JUMP_FORWARD_SPEED * (1.28 if corner_vault else 1.0)
		grounded = false
		hurtbox.set_crouching(false)
		state_machine.change(StateMachine.State.JUMP)
		if effects_layer != null:
			CombatVfx.spawn_dust_puff(effects_layer, sim_pos, move_dir if corner_vault else 0, 9 if corner_vault else 7)
		_play(&"jump", 1.08 if corner_vault else 1.0)
		return

	hurtbox.set_crouching(crouching)
	# Holding Down-Back enters clean Crouch-Block stance; standing Back walks back and auto-blocks hits!
	if _holding_down_back and block_lockout_frames <= 0:
		sim_vel.x = 0.0
		state_machine.change(StateMachine.State.CROUCH_BLOCK)
		return

	if crouching:
		sim_vel.x = 0.0
		state_machine.change(StateMachine.State.CROUCH)
		return

	var tap_dir := int((pressed & InputSource.RIGHT) != 0) - int((pressed & InputSource.LEFT) != 0)
	if tap_dir != 0:
		if tap_dir == last_tap_dir and last_tap_frames > 0 and dash_cooldown_frames <= 0:
			_start_dash(tap_dir)
			return
		last_tap_dir = tap_dir
		last_tap_frames = Balance.DASH_TAP_WINDOW_FRAMES

	var speed := data.walk_speed()
	if data.id == &"crazy_horse":
		speed *= 1.10 # Unbroken Wind passive: +10% movement speed!
	elif data.id == &"jack_the_ripper":
		speed *= 1.08 # Glass Cannon agility (+8% speed)
	speed *= float(home_turf_buff.get("speed_mult", 1.0))
	if move_dir != 0 and move_dir != facing:
		speed *= Balance.BACKWALK_SCALE
	sim_vel.x = float(move_dir) * speed
	state_machine.change(StateMachine.State.WALK if move_dir != 0 else StateMachine.State.IDLE)


func _start_dash(dir: int, is_rush_cancel: bool = false) -> void:
	dash_dir = dir
	_rush_dash_active = is_rush_cancel
	dash_frames = Balance.DASH_FRAMES + (2 if is_rush_cancel else 0)
	var cd_extra := 4 if is_rush_cancel else (maxi(3, Balance.DASH_COOLDOWN_FRAMES - 3) if data.id == &"lapu_lapu" else Balance.DASH_COOLDOWN_FRAMES)
	dash_cooldown_frames = Balance.DASH_FRAMES + cd_extra
	last_tap_dir = 0
	last_tap_frames = 0
	var base_speed := Balance.DASH_FORWARD_SPEED if dir == facing else Balance.DASH_BACK_SPEED
	if dir == facing and _dash_graze_cd <= 0:
		# Universal SF6/Tekken anti-zoning tool: forward dash grants 8f projectile graze on a 1.2s CD!
		proj_invuln_frames = maxi(proj_invuln_frames, 8)
		_dash_graze_cd = 72
	var speed := base_speed * (1.20 if is_rush_cancel else 1.0)
	if data.id == &"crazy_horse":
		speed *= 1.10 # Unbroken Wind passive
	elif data.id == &"jack_the_ripper":
		speed *= 1.08 # Glass Cannon agility
	elif data.id == &"simo_hayha" and dir != facing:
		speed *= 1.22 # Arctic Snow-Step backdash creates sniper space!
	speed *= float(home_turf_buff.get("speed_mult", 1.0)) * float(home_turf_buff.get("dash_mult", 1.0))
	sim_vel.x = float(dir) * speed
	hurtbox.set_crouching(false)
	state_machine.force(StateMachine.State.DASH)
	if effects_layer != null:
		var dust_col := Color(0.84, 0.95, 1.0, 0.90) if (data.id == &"simo_hayha" and dir != facing) else Color(0.85, 0.80, 0.72, 0.85)
		CombatVfx.spawn_dust_puff(effects_layer, sim_pos, dir, 12 if data.id == &"simo_hayha" and dir != facing else 10, dust_col)
		if is_rush_cancel:
			var rush_col := Color(0.32, 0.96, 1.0) if player_index == 1 else Color(1.0, 0.65, 0.25)
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -92), rush_col, 155.0, 0.26, 0.72, 10.0)
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(0, -92), rush_col, 14, 420.0, 0.24)
		elif data.id == &"zeus":
			CombatVfx.spawn_lightning_arc(effects_layer, sim_pos + Vector2(0, -85), sim_pos + Vector2(-float(dir) * 90.0, -70), Color(1.0, 0.94, 0.4), 0.18, 4.5, 1)
	_play(&"parry_clang" if is_rush_cancel else &"dash_whoosh", 1.12 if is_rush_cancel else 1.0)


func _process_dash(bits: int, pressed: int) -> void:
	combo_taken = 0
	_throw_started_combo = false
	otg_hits_taken = 0
	wall_bounce_used = false
	ground_bounce_used = false
	if not input_enabled or not grounded:
		dash_frames = 0
		_rush_dash_active = false
		state_machine.change(StateMachine.State.IDLE if grounded else StateMachine.State.JUMP)
		return
	_face_opponent()
	var attack := _resolve_attack_input(bits, pressed, false)
	if attack == &"" and buffered_attack != &"" and _can_use(buffered_attack):
		attack = buffered_attack
		buffered_attack = &""
		buffer_frames = 0
	if attack != &"" and _can_use(attack):
		# Carry forward dash momentum smoothly into dash-normals (SF6 Drive Rush / Tekken dash-jab kinetic feel!)
		var carry_ratio := 0.72 if _rush_dash_active else 0.58
		_dash_carry_vx = sim_vel.x * carry_ratio if dash_dir == facing else 0.0
		dash_frames = 0
		_rush_dash_active = false
		if Balance.ATTACKS[attack].get("air_only", false):
			sim_vel.y = Balance.JUMP_VELOCITY * (0.72 if attack == &"skill_air" else 0.62)
			grounded = false
		_start_attack(attack)
		return
	if ((bits & InputSource.UP) != 0 or buffered_jump_frames > 0) and chord_pending_bit == 0:
		buffered_jump_frames = 0
		dash_frames = 0
		_rush_dash_active = false
		sim_vel.y = Balance.JUMP_VELOCITY
		sim_vel.x = float(dash_dir) * Balance.JUMP_FORWARD_SPEED * 1.15
		grounded = false
		state_machine.change(StateMachine.State.JUMP)
		_play(&"jump")
		return
	if _holding_back and dash_dir == facing and dash_frames <= Balance.DASH_FRAMES - 3 and block_lockout_frames <= 0:
		dash_frames = 0
		_rush_dash_active = false
		sim_vel.x = 0.0
		var crouching := (bits & InputSource.DOWN) != 0
		hurtbox.set_crouching(crouching)
		state_machine.change(StateMachine.State.CROUCH_BLOCK if crouching else StateMachine.State.BLOCK)
		return
	# Tekken Dash Crouch-Cancel (press S mid-dash to brake on a dime into crouch / wave-dash!)
	if (bits & InputSource.DOWN) != 0 and dash_frames <= Balance.DASH_FRAMES - 2:
		dash_frames = 0
		_rush_dash_active = false
		sim_vel.x *= 0.25
		hurtbox.set_crouching(true)
		state_machine.change(StateMachine.State.CROUCH)
		return

	var base_speed := Balance.DASH_FORWARD_SPEED if dash_dir == facing else Balance.DASH_BACK_SPEED
	var dash_mult := 1.20 if _rush_dash_active else 1.0
	if data.id == &"crazy_horse":
		dash_mult *= 1.10
	elif data.id == &"jack_the_ripper":
		dash_mult *= 1.08
	elif data.id == &"simo_hayha" and dash_dir != facing:
		dash_mult *= 1.22
	dash_mult *= float(home_turf_buff.get("speed_mult", 1.0)) * float(home_turf_buff.get("dash_mult", 1.0))
	sim_vel.x = float(dash_dir) * base_speed * dash_mult
	dash_frames -= 1
	if dash_frames <= 0:
		_rush_dash_active = false
		sim_vel.x *= 0.35
		state_machine.change(StateMachine.State.IDLE)


func _process_jump(bits: int, pressed: int) -> void:
	combo_taken = 0
	_throw_started_combo = false
	otg_hits_taken = 0
	if input_enabled:
		var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
		# Crisp mid-air Double Jump (including buffered Jump from air-throw recovery!)
		if ((pressed & InputSource.UP) != 0 or buffered_jump_frames > 0) and air_jumps_left > 0 and state_machine.frames_in_state >= 1:
			buffered_jump_frames = 0
			air_jumps_left -= 1
			sim_vel.y = Balance.DOUBLE_JUMP_VELOCITY
			if move_dir != 0:
				sim_vel.x = float(move_dir) * Balance.JUMP_FORWARD_SPEED * 1.12
			_face_opponent()
			if effects_layer != null:
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -10), Color(0.92, 0.94, 1.0), 68.0, 0.20, 0.30, 6.0)
				CombatVfx.spawn_dust_puff(effects_layer, sim_pos, 0, 5)
			_play(&"jump", 1.18)
			return
		if move_dir != 0:
			sim_vel.x = clampf(sim_vel.x + float(move_dir) * Balance.AIR_DRIFT_ACCEL * Balance.DT, -Balance.AIR_MAX_SPEED, Balance.AIR_MAX_SPEED)
		# Responsive Fast-Fall (hold Down while descending to snap cleanly to the floor!)
		if (bits & InputSource.DOWN) != 0 and sim_vel.y > 120.0:
			sim_vel.y += Balance.GRAVITY * 0.65 * Balance.DT
		var air_attack := _resolve_attack_input(bits, pressed, true)
		if air_attack == &"" and buffered_attack != &"":
			var mapped_buf := buffered_attack
			if mapped_buf in LIGHT_FAMILY and mapped_buf != &"jump_light":
				mapped_buf = &"jump_light"
			elif mapped_buf in HEAVY_FAMILY and mapped_buf != &"jump_heavy":
				mapped_buf = &"jump_heavy"
			elif Balance.SKILL_COOLDOWNS.has(mapped_buf) and mapped_buf != &"skill_air":
				mapped_buf = &"skill_air"
			elif mapped_buf in [&"seize", &"forward_seize", &"back_seize", &"crouch_seize"]:
				mapped_buf = &"jump_seize"
			elif mapped_buf in [&"grab_ground", &"grab_forward", &"grab_back", &"grab_low"]:
				mapped_buf = &"grab_air"
			if mapped_buf in [&"jump_light", &"jump_heavy", &"jump_seize", &"skill_air", &"grab_air"] and _can_use(mapped_buf):
				air_attack = mapped_buf
				buffered_attack = &""
				buffer_frames = 0
		if air_attack != &"" and _can_use(air_attack):
			_start_attack(air_attack)
			return
	if grounded and state_machine.frames_in_state > Balance.JUMP_LAND_GRACE_FRAMES:
		sim_vel.x = 0.0
		_clear_chord()
		state_machine.change(StateMachine.State.IDLE)
		_face_opponent()


func _process_timed_recovery(bits: int) -> void:
	if grounded:
		_apply_friction()
	_stun_frames -= 1
	if _stun_frames <= 0:
		hurtbox.set_crouching(false)
		state_machine.change(StateMachine.State.IDLE if grounded else StateMachine.State.JUMP)
		if grounded:
			combo_taken = 0
			_throw_started_combo = false
			otg_hits_taken = 0
			wall_bounce_used = false
			ground_bounce_used = false
			throw_invuln_frames = maxi(throw_invuln_frames, Balance.THROW_INVULN_FRAMES)
			_face_opponent()
		_consume_buffered_action_on_free(bits)


func _process_knockdown(bits: int, pressed: int) -> void:
	if grounded:
		if not _kd_landed:
			_kd_landed = true
			_kd_landed_frames = 0
			_landing_squash = 0.75
			if effects_layer != null:
				CombatVfx.spawn_dust_puff(effects_layer, sim_pos, 0, 10)
				CombatVfx.spawn_ground_shatter(effects_layer, Vector2(sim_pos.x, Balance.FLOOR_Y), data.accent_color, 0.72)
			_play(&"knockdown", 0.92)
		_kd_landed_frames += 1
		_apply_friction()
	if grounded and _kd_landed:
		if health <= 0.0:
			if _kd_landed_frames >= 6:
				_ko_from_knockdown = true
				state_machine.force(StateMachine.State.KO)
		elif otg_hits_taken >= OTG_MAX_HITS:
			_trigger_otg_safe_wakeup()
		else:
			# Tekken Quick-Rise, Back-Roll, AND Corner Forward Tech-Roll Side-Switch!
			var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
			var quick_tap := input_enabled and _kd_landed_frames >= 4 and (
				(pressed & (InputSource.UP | InputSource.LIGHT | InputSource.HEAVY | InputSource.SEIZE)) != 0
				or buffered_jump_frames > 0
			)
			var wants_forward_roll := input_enabled and move_dir != 0 and move_dir == facing and is_cornered()
			var wants_back_roll := input_enabled and move_dir != 0 and move_dir == -facing and not is_cornered()
			if quick_tap or (wants_forward_roll and _kd_landed_frames >= 6):
				buffered_jump_frames = 0
				_quick_rise_active = true
				_forward_roll_active = wants_forward_roll
				_back_roll_active = wants_back_roll and not wants_forward_roll
				if _forward_roll_active:
					sim_vel.x = float(facing) * 640.0
				elif _back_roll_active:
					sim_vel.x = -float(facing) * 420.0
				if effects_layer != null:
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, facing if _forward_roll_active else (-facing if _back_roll_active else 0), 9)
				_play(&"whoosh_punch", 1.18)
				state_machine.change(StateMachine.State.GETUP)
			elif state_machine.frames_in_state >= Balance.KNOCKDOWN_FRAMES:
				_quick_rise_active = false
				_forward_roll_active = wants_forward_roll
				_back_roll_active = wants_back_roll
				if _forward_roll_active:
					sim_vel.x = float(facing) * 620.0
				elif _back_roll_active:
					sim_vel.x = -float(facing) * 380.0
				state_machine.change(StateMachine.State.GETUP)


func _trigger_otg_safe_wakeup() -> void:
	# Anti-Infinite OTG Cap Protection: immediate safe wakeup roll with brief wakeup invulnerability!
	_cancel_attack()
	_clear_chord()
	_clear_parry_hold()
	hurtbox.set_crouching(false)
	sim_pos.y = Balance.FLOOR_Y
	grounded = true
	_quick_rise_active = true
	_forward_roll_active = is_cornered()
	_back_roll_active = not _forward_roll_active
	sim_vel = Vector2((float(facing) * 560.0) if _forward_roll_active else (-float(facing) * 420.0), 0.0)
	wakeup_invuln_frames = maxi(wakeup_invuln_frames, 12)
	combo_taken = 0
	_throw_started_combo = false
	wall_bounce_used = false
	state_machine.force(StateMachine.State.GETUP)
	_flash_visual(Color(0.86, 0.94, 1.0))
	if effects_layer != null:
		CombatVfx.spawn_dust_puff(effects_layer, sim_pos, facing if _forward_roll_active else -facing, 10)
	_play(&"whoosh_punch", 1.22)


func _process_getup(bits: int) -> void:
	combo_taken = 0
	_throw_started_combo = false
	wall_bounce_used = false
	ground_bounce_used = false
	corner_hits_taken = 0
	if _forward_roll_active and state_machine.frames_in_state < 12:
		sim_vel.x = float(facing) * 620.0
	elif _back_roll_active and state_machine.frames_in_state < 10:
		sim_vel.x = -float(facing) * 380.0
	else:
		_apply_friction()
	var target_frames := 9 if _quick_rise_active else Balance.GETUP_FRAMES
	if state_machine.frames_in_state >= target_frames:
		_quick_rise_active = false
		_back_roll_active = false
		_forward_roll_active = false
		otg_hits_taken = 0
		wakeup_invuln_frames = maxi(wakeup_invuln_frames, Balance.WAKEUP_INVULN_FRAMES)
		throw_invuln_frames = maxi(throw_invuln_frames, Balance.THROW_INVULN_FRAMES)
		state_machine.change(StateMachine.State.IDLE)
		_face_opponent()
		_consume_buffered_action_on_free(bits)


func simo_consume_ammo(count: int = 1) -> bool:
	if data == null or data.id != &"simo_hayha":
		return true
	if simo_reload_frames > 0:
		return false
	if simo_ammo < count:
		# Empty chamber dry-fire click ONLY — pressing I/skills never auto-reloads! Use S+P to reload!
		_play_hit(&"parry_clang", 1.85, -4.0)
		move_executed.emit(self, "EMPTY! [S,S]")
		simo_ammo_changed.emit(self, 0, SIMO_MAX_AMMO, false)
		return false
	simo_ammo = maxi(0, simo_ammo - count)
	simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, false)
	return true


func simo_start_reload(frames: int = 34) -> void:
	if data == null or data.id != &"simo_hayha" or simo_reload_frames > 0:
		return
	simo_reload_frames = frames
	_stun_frames = maxi(_stun_frames, frames)
	_cancel_attack()
	_clear_chord()
	sim_vel.x *= 0.20
	state_machine.force(StateMachine.State.PARRY_FAIL)
	_flash_visual(Color(0.84, 0.96, 1.0))
	if effects_layer != null:
		CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 28.0, -94.0), Color(0.98, 0.84, 0.36), 88.0, 0.20, 0.85, 6.0)
		CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(float(facing) * 28.0, -94.0), Color(0.98, 0.88, 0.45), 8, 220.0, 0.18)
	_play_hit(&"parry_clang", 1.42, -2.0)
	move_executed.emit(self, "RELOADING!")
	simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, true)


func simo_add_ammo(amount: int) -> void:
	if data == null or data.id != &"simo_hayha":
		return
	simo_ammo = mini(SIMO_MAX_AMMO, simo_ammo + amount)
	simo_reload_frames = 0
	simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, false)


func _simo_cancel_reload() -> void:
	if simo_reload_frames > 0:
		simo_reload_frames = 0
		if data != null and data.id == &"simo_hayha":
			simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, false)


func _try_hitstun_escape(bits: int, pressed: int) -> bool:
	if not input_enabled or health <= 0.0:
		return false
	# AIR-TECH RECOVERY (Free skill escape after 4+ air juggle hits: press Jump or Block near end of stun!)
	# (Burst Escape routes cleanly through can_burst_escape() -> _trigger_burst_escape() at tick start!)
	var tech_tap := int((pressed & InputSource.RIGHT) != 0) - int((pressed & InputSource.LEFT) != 0)
	if (not grounded) and air_juggle_hits >= Balance.AIR_TECH_MIN_HITS and _stun_frames <= 14 \
			and ((pressed & InputSource.UP) != 0 or tech_tap == -facing):
		var tech_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
		if tech_dir == 0:
			tech_dir = -facing
		_stun_frames = 0
		air_juggle_hits = 0
		_last_combo_move = &""
		_same_move_streak = 0
		evade_invuln_frames = maxi(evade_invuln_frames, 12)
		sim_vel = Vector2(float(tech_dir) * 380.0, -360.0)
		state_machine.force(StateMachine.State.JUMP)
		_flash_visual(Color(0.45, 0.92, 1.0))
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -90), Color(0.45, 0.92, 1.0), 130.0, 0.22, 0.9, 8.0)
		_play_hit(&"whoosh_special", 1.35, 0.6)
		return true
	return false


func _champion_grapple_fx_kind(cid: StringName) -> StringName:
	match cid:
		&"zeus":
			return &"lightning"
		&"thor":
			return &"blue_lightning"
		&"susanoo", &"poseidon", &"sun_tzu", &"lapu_lapu", &"dev_jenny":
			return &"vortex"
		&"jack_the_ripper", &"dev_kei", &"genghis_khan", &"dev_king", &"nai_khanom_tom":
			return &"crimson"
		&"anubis", &"dev_hans":
			return &"soul"
		&"joan_of_arc", &"julius_caesar", &"leonidas":
			return &"holy"
		_:
			return &"ballistic"


func _spawn_champion_grapple_flavor(cid: StringName, pos: Vector2, acc_col: Color) -> void:
	var fxk := _champion_grapple_fx_kind(cid)
	grapple_impact.emit(self, opponent, fxk, pos, acc_col)
	if effects_layer == null:
		return
	match cid:
		&"zeus":
			CombatVfx.spawn_lightning_arc(effects_layer, Vector2(pos.x, 45.0), pos, acc_col, 0.24, 10.0, 3)
			_play_hit(&"thunder", 1.12, -2.0)
		&"thor":
			CombatVfx.spawn_lightning_arc(effects_layer, Vector2(pos.x, 45.0), pos, Color(0.28, 0.86, 1.0), 0.26, 11.0, 3)
			_play_hit(&"thunder", 1.12, -2.0)
		&"magellan", &"simo_hayha":
			_play_hit(&"rifle", 1.06, -1.0)
		&"ragnar", &"genghis_khan", &"crazy_horse", &"dev_hans", &"leonidas", &"julius_caesar", &"wojtek":
			CombatVfx.spawn_ground_shatter(effects_layer, Vector2(pos.x, Balance.FLOOR_Y), acc_col, 1.55)


func _is_grab_combo_extender(cid: StringName, g_move: StringName) -> bool:
	match cid:
		&"musashi", &"lapu_lapu", &"susanoo", &"jack_the_ripper", &"dev_jenny", &"nai_khanom_tom", &"dev_kharl":
			return g_move == &"grab_air"
		&"leonidas", &"julius_caesar", &"crazy_horse", &"genghis_khan", &"dev_king", &"dev_kei", &"joan_of_arc", &"zeus":
			return g_move == &"grab_forward"
		&"ragnar", &"thor", &"poseidon", &"dev_hans", &"wojtek":
			return g_move == &"grab_low"
		&"sun_tzu", &"anubis", &"magellan", &"simo_hayha":
			return g_move == &"grab_back"
	return false


func _process_seize_throw(bits: int, sim_frame: int) -> void:
	sim_vel = Vector2.ZERO
	if opponent == null or opponent.state_machine.state != StateMachine.State.GRABBED:
		_grab_anim_override = &"seize_throw"
		_grab_visual_rot = 0.0
		_grab_visual_offset = Vector2.ZERO
		_grab_phase_frames = 0
		_last_grab_anim = &""
		_grab_started_airborne = false
		_air_grab_snatch_frames = 0
		if opponent != null:
			opponent._grab_visual_rot = 0.0
			opponent._grab_visual_offset = Vector2.ZERO
		state_machine.change(StateMachine.State.JUMP if not grounded else StateMachine.State.IDLE)
		return
	var cid: StringName = data.id if data != null else &""
	var g_move: StringName = active_grab_move if Balance.ATTACKS.has(active_grab_move) else &"seize"
	var acc_col: Color = data.accent_color if data != null else Color(1.0, 0.85, 0.35)
	var is_fwd := (g_move == &"grab_forward")
	var is_back := (g_move == &"grab_back")
	var is_low := (g_move == &"grab_low")
	var is_air := (g_move == &"grab_air") or _grab_started_airborne
	var fdir := float(facing)

	# Air-Grab 5-Frame Mid-Air Catch Suspension: freeze BOTH fighters cleanly on snatch before driving the slam/release!
	if _grab_started_airborne and _air_grab_snatch_frames > 0:
		_air_grab_snatch_frames -= 1
		sim_vel = Vector2.ZERO
		opponent.sim_vel = Vector2.ZERO
		grounded = false
		opponent.grounded = false
		_grab_anim_override = &"seize"
		var snatch_x := clampf(sim_pos.x + fdir * (Balance.BODY_HALF_WIDTH * 1.65), _min_x(), _max_x())
		opponent.sim_pos = Vector2(snatch_x, sim_pos.y - 8.0)
		var jitter := (1.0 if (_air_grab_snatch_frames % 2) == 0 else -1.0) * 3.0
		opponent._grab_visual_offset = Vector2(jitter, -2.0)
		return

	# Ground grabs keep the attacker firmly anchored to the floor while driving the defender along their arc.
	if not is_air:
		sim_pos.y = Balance.FLOOR_Y
		grounded = true
	var tot := maxi(1, _seize_total_frames)
	var t := 1.0 - clampf(float(seize_frames) / float(tot), 0.0, 1.0)
	var st := t * t * (3.0 - 2.0 * t)
	var close_x := clampf(sim_pos.x + fdir * (Balance.BODY_HALF_WIDTH * 1.65), _min_x(), _max_x())
	var front_x := clampf(sim_pos.x + fdir * (Balance.BODY_HALF_WIDTH * 2.15 + 8.0), _min_x(), _max_x())
	var back_x := clampf(sim_pos.x - fdir * (Balance.BODY_HALF_WIDTH * 2.20 + 18.0), _min_x(), _max_x())
	_grab_visual_rot = 0.0
	_grab_visual_offset = Vector2.ZERO
	opponent._grab_visual_rot = 0.0
	opponent._grab_visual_offset = Vector2.ZERO

	# 1. UNIVERSAL THROW (O): Fast 16f basic shoulder shove (techable)
	if g_move == &"seize":
		_grab_anim_override = &"seize" if t < 0.45 else &"seize_throw"
		opponent.sim_pos = Vector2(lerpf(close_x, front_x + fdir * 24.0, st), Balance.FLOOR_Y - sin(st * PI) * 28.0)
		if seize_frames == 4:
			grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -90), Color(0.95, 0.95, 1.0))
			_play_hit(&"hit_light", 1.05, 0.2)

	# 2-5. ALL 92 PER-CHAMPION DIRECTIONAL COMMAND GRABS (23 Champions x 4 Directions via GrappleCatalog!)
	elif is_fwd or is_back or is_low or is_air:
		var dinfo: Dictionary = GrappleCatalog.get_grab(cid, g_move)
		var anims_arr: Array = dinfo.get("anims", [&"forward_light", &"heavy", &"forward_heavy"])
		var dstyle: StringName = dinfo.get("style", &"ram_carry")
		var dhits: Array = dinfo.get("hits", [0.50, 0.10])
		var dsfx: StringName = dinfo.get("sfx", &"hit_heavy")
		var dfx: StringName = dinfo.get("fx", &"slam")
		var dcol: Color = dinfo.get("color", acc_col)
		var open_anim: StringName = &"seize" if (sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"seize")) else anims_arr[0]
		_grab_anim_override = open_anim if t < 0.28 else (anims_arr[1] if t < 0.68 else anims_arr[2])

		# Execute this champion's unique directional choreography style!
		match dstyle:
			&"ram_carry":
				if t < 0.66:
					sim_pos.x = clampf(sim_pos.x + fdir * 9.0, _min_x(), _max_x())
					front_x = clampf(sim_pos.x + fdir * (Balance.BODY_HALF_WIDTH * 2.05 + 4.0), _min_x(), _max_x())
					if (seize_frames % 4) == 0 and effects_layer != null:
						CombatVfx.spawn_dust_puff(effects_layer, sim_pos, facing, 9)
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - (26.0 if t < 0.72 else 0.0))
			&"blink_slash":
				if seize_frames == int(tot * 0.66):
					sim_pos.x = clampf(opponent.sim_pos.x + fdir * 64.0, _min_x(), _max_x())
					facing = -facing
					_flash_visual(dcol)
				opponent.sim_pos = Vector2(opponent.sim_pos.x, Balance.FLOOR_Y)
			&"orbit_toss":
				var op_x := (lerpf(close_x, back_x, st) if is_back else front_x) + sin(t * PI * 4.0) * 38.0
				opponent.sim_pos = Vector2(clampf(op_x, _min_x(), _max_x()), Balance.FLOOR_Y - sin(st * PI) * 136.0)
			&"leaping_slam":
				var lp_j := sin(clampf((t - 0.18) / 0.72, 0.0, 1.0) * PI)
				sim_pos.y = Balance.FLOOR_Y - lp_j * 82.0
				grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - lp_j * 136.0)
			&"multi_strike":
				opponent.sim_pos = Vector2(close_x, Balance.FLOOR_Y - (maxf(0.0, (t - 0.70) / 0.30) * 58.0))
			&"vault_switch":
				var vp := clampf((t - 0.14) / 0.60, 0.0, 1.0)
				if t >= 0.14 and t < 0.74:
					sim_pos.x = clampf(sim_pos.x + fdir * 7.6, _min_x(), _max_x())
				sim_pos.y = Balance.FLOOR_Y - sin(vp * PI) * 108.0
				grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
			&"drag_whip":
				if t < 0.44:
					sim_pos.x = clampf(sim_pos.x - fdir * 5.2, _min_x(), _max_x())
				elif t < 0.76:
					sim_pos.x = clampf(sim_pos.x + fdir * 6.8, _min_x(), _max_x())
				opponent.sim_pos = Vector2(clampf(lerpf(front_x, back_x, st) if is_back else (sim_pos.x + fdir * 54.0), _min_x(), _max_x()), Balance.FLOOR_Y - sin(st * PI) * 68.0)
			&"choke_drop":
				opponent.sim_pos = Vector2(clampf(lerpf(close_x, back_x, st) if is_back else front_x, _min_x(), _max_x()), Balance.FLOOR_Y - (106.0 if t < 0.76 else lerpf(106.0, 0.0, clampf((t - 0.76) / 0.20, 0.0, 1.0))))
			&"sky_spike":
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - sin(clampf(t / 0.84, 0.0, 1.0) * PI) * 154.0)
			&"recoil_blast":
				if t >= 0.42 and t < 0.72:
					sim_pos.x = clampf(sim_pos.x - fdir * 3.8, _min_x(), _max_x())
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y)
			&"geyser_erupt":
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - (0.0 if t < 0.60 else ((t - 0.60) / 0.40) * 128.0))
			&"pivot_stun":
				var pp := clampf((t - 0.12) / 0.68, 0.0, 1.0)
				opponent.sim_pos = Vector2(clampf(lerpf(close_x, back_x, pp), _min_x(), _max_x()), Balance.FLOOR_Y - sin(pp * PI) * 116.0)
			&"overhead_press":
				var oy := lerpf(Balance.FLOOR_Y - 24.0, Balance.FLOOR_Y - 154.0, clampf(t / 0.36, 0.0, 1.0)) if t < 0.70 else lerpf(Balance.FLOOR_Y - 154.0, Balance.FLOOR_Y, clampf((t - 0.70) / 0.24, 0.0, 1.0))
				opponent.sim_pos = Vector2(clampf(lerpf(front_x, back_x, st) if is_back else (sim_pos.x + fdir * 16.0), _min_x(), _max_x()), oy)
			&"air_dive":
				if _is_grab_combo_extender(cid, g_move):
					sim_pos.y = minf(sim_pos.y, Balance.FLOOR_Y - 140.0)
					grounded = false
					opponent.sim_pos = Vector2(front_x, sim_pos.y - 10.0)
				else:
					var dt := clampf((t - 0.14) / 0.76, 0.0, 1.0)
					var sy := minf(sim_pos.y, Balance.FLOOR_Y - 154.0)
					sim_pos.y = lerpf(sy, Balance.FLOOR_Y, dt * dt)
					grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
					opponent.sim_pos = Vector2(front_x, minf(sim_pos.y, Balance.FLOOR_Y))
			&"air_flurry":
				# Continues mid-air hangtime during rapid aerial flurry!
				sim_pos.y = minf(sim_pos.y, Balance.FLOOR_Y - 135.0)
				grounded = false
				opponent.sim_pos = Vector2(front_x, sim_pos.y - 12.0)
			&"air_toss":
				# Continues mid-air hangtime & pops opponent higher for air-combo extension!
				sim_pos.y = minf(sim_pos.y, Balance.FLOOR_Y - 130.0)
				grounded = false
				opponent.sim_pos = Vector2(front_x, sim_pos.y - sin(st * PI) * 48.0)

		# Fire champion's unique directional hit beats, VFX & SFX!
		for h_idx in dhits.size():
			var hf: int = maxi(2, int(float(tot) * float(dhits[h_idx])))
			if seize_frames == hf:
				var is_final_beat := (h_idx == dhits.size() - 1)
				opponent._flash_visual(dcol)
				opponent._grab_visual_offset = Vector2(fdir * 10.0, -6.0)
				# Corporal Wojtek Forward Grab (Artillery Shell-Shot): spends 1 loaded Brass Shell for an empowered blast!
				if is_final_beat and cid == &"wojtek" and g_move == &"grab_forward" and wojtek_shells > 0:
					wojtek_shells -= 1
					wojtek_shells_changed.emit(self, wojtek_shells, WOJTEK_MAX_SHELLS, _wojtek_morale_frames > 0)
					opponent.health = maxf(1.0, opponent.health - 4.0)
					opponent.health_changed.emit(opponent, opponent.health)
					if effects_layer != null:
						CombatVfx.spawn_shockwave_ring(effects_layer, opponent.sim_pos + Vector2(0, -80), Color(1.0, 0.78, 0.24), 165.0, 0.26, 0.95, 10.0)
				grapple_impact.emit(self, opponent, dfx if is_final_beat else &"clinch", opponent.sim_pos + Vector2(0, -76), dcol)
				_play_hit(dsfx, 1.02 + float(h_idx) * 0.08, 1.1 if is_final_beat else 0.4)

	# 6. NEUTRAL COMMAND GRAB (U+O): ALL 23 UNIQUE 1-OF-1 CHAMPION SIGNATURE GRABS!
	else:
		match cid:
			&"leonidas":
				_grab_anim_override = &"seize" if t < 0.28 else (&"heavy" if t < 0.62 else &"forward_heavy")
				opponent.sim_pos = Vector2(lerpf(close_x, front_x + fdir * 22.0, maxf(0.0, (t - 0.55) / 0.45)), Balance.FLOOR_Y)
				if seize_frames == int(tot * 0.60):
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -90), acc_col)
					_play_hit(&"shield_block", 1.15, 0.5)
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -94), acc_col)
					_play_hit(&"hit_heavy", 0.88, 1.5)
			&"julius_caesar":
				_grab_anim_override = &"light" if t < 0.34 else (&"forward_light" if t < 0.66 else &"back_heavy")
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - (sin(maxf(0.0, (t - 0.62) / 0.38) * PI) * 90.0))
				if seize_frames in [int(tot * 0.72), int(tot * 0.44)]:
					opponent._flash_visual(acc_col)
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -90), acc_col)
					_play_hit(&"hit_light", 1.10, 0.5)
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -80), acc_col)
			&"ragnar":
				_grab_anim_override = &"crouch_light" if t < 0.26 else (&"seize_throw" if t < 0.68 else &"crouch_heavy")
				if not is_fwd and t >= 0.28 and t < 0.66:
					sim_pos.x = clampf(sim_pos.x + fdir * 3.8, _min_x(), _max_x())
				var ry := lerpf(Balance.FLOOR_Y - 24.0, Balance.FLOOR_Y - 152.0, clampf(t / 0.32, 0.0, 1.0)) if t < 0.68 else lerpf(Balance.FLOOR_Y - 152.0, Balance.FLOOR_Y, clampf((t - 0.68) / 0.24, 0.0, 1.0))
				opponent.sim_pos = Vector2(clampf(sim_pos.x + fdir * 18.0, _min_x(), _max_x()), ry)
				if seize_frames == 2:
					grapple_impact.emit(self, opponent, &"slam", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 10.0), acc_col)
					_spawn_champion_grapple_flavor(cid, Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 36.0), acc_col)
					_play_hit(&"knockdown", 0.84, 1.6)
			&"musashi":
				_grab_anim_override = &"crouch_light" if t < 0.34 else (&"back_light" if t < 0.64 else &"back_heavy")
				var mp := clampf((t - 0.24) / 0.46, 0.0, 1.0)
				opponent.sim_pos = Vector2(clampf(lerpf(front_x, back_x, mp), _min_x(), _max_x()), Balance.FLOOR_Y - sin(mp * PI) * 66.0)
				if seize_frames == int(tot * 0.40) and effects_layer != null:
					CombatVfx.spawn_slash_arc(effects_layer, opponent.sim_pos + Vector2(0, -90), -facing, acc_col, 132.0, -1.4, 1.3, 18.0, 0.20)
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -90), acc_col)
					_play_hit(&"hit_heavy", 1.22, 0.6)
			&"lapu_lapu":
				_grab_anim_override = &"crouch_light" if t < 0.30 else (&"jump_heavy" if t < 0.66 else &"skill_air")
				var lp := sin(clampf((t - 0.20) / 0.72, 0.0, 1.0) * PI)
				if not is_air:
					sim_pos.y = Balance.FLOOR_Y - lp * 88.0
					grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - lp * 138.0)
				if seize_frames == 4:
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -82), acc_col)
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -82), acc_col)
			&"crazy_horse":
				_grab_anim_override = &"forward_light" if t < 0.34 else (&"back_heavy" if t < 0.66 else &"crouch_heavy")
				if not is_fwd and t < 0.38:
					sim_pos.x = clampf(sim_pos.x + fdir * 7.5, _min_x(), _max_x())
				var cp := sin(clampf((t - 0.34) / 0.56, 0.0, 1.0) * PI)
				if not is_air:
					sim_pos.y = Balance.FLOOR_Y - cp * 58.0
					grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
				opponent.sim_pos = Vector2(clampf(sim_pos.x + fdir * 54.0, _min_x(), _max_x()), Balance.FLOOR_Y - cp * 124.0)
				if seize_frames == 2:
					grapple_impact.emit(self, opponent, &"slam", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 10.0), acc_col)
					_spawn_champion_grapple_flavor(cid, Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 40.0), acc_col)
			&"simo_hayha":
				_grab_anim_override = &"light" if t < 0.38 else (&"back_light" if t < 0.66 else &"forward_heavy")
				if not is_fwd and t >= 0.40 and t < 0.66:
					sim_pos.x = clampf(sim_pos.x - fdir * 3.0, _min_x(), _max_x())
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y)
				if seize_frames == int(tot * 0.68):
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -96), Color(0.84, 0.96, 1.0))
					_play_hit(&"hit_heavy", 1.18, 0.4)
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -86), Color(0.84, 0.96, 1.0))
			&"nai_khanom_tom":
				_grab_anim_override = &"light" if t < 0.26 else (&"heavy" if t < 0.52 else (&"jump_heavy" if t < 0.78 else &"crouch_heavy"))
				if not is_air:
					sim_pos.y = Balance.FLOOR_Y - (52.0 * sin(clampf((t - 0.52) / 0.28, 0.0, 1.0) * PI) if (t >= 0.52 and t < 0.80) else 0.0)
					grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
				opponent.sim_pos = Vector2(close_x, Balance.FLOOR_Y - (22.0 if (t >= 0.56 and t < 0.82) else 0.0))
				if seize_frames in [int(tot * 0.76), int(tot * 0.52), int(tot * 0.28)]:
					opponent._flash_visual(acc_col)
					opponent._grab_visual_offset = Vector2(fdir * 10.0, -6.0)
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -92), acc_col)
					_play_hit(&"hit_blunt_heavy", 1.12, 0.6)
				elif seize_frames == 2:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -88), acc_col)
			&"zeus":
				_grab_anim_override = &"skill_ground" if t < 0.74 else &"heavy"
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - (108.0 if t < 0.82 else 0.0))
				if seize_frames in [int(tot * 0.76), int(tot * 0.50), int(tot * 0.24)]:
					opponent._flash_visual(acc_col)
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -76), acc_col)
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -76), acc_col)
				elif seize_frames == 2:
					grapple_impact.emit(self, opponent, &"slam", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 10.0), acc_col)
			&"thor":
				_grab_anim_override = &"seize_throw" if t < 0.44 else (&"jump_heavy" if t < 0.76 else &"crouch_heavy")
				var tp := sin(clampf((t - 0.42) / 0.44, 0.0, 1.0) * PI)
				if not is_air:
					sim_pos.y = Balance.FLOOR_Y - tp * 74.0
					grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
				var ty := Balance.FLOOR_Y - (142.0 if t < 0.55 else lerpf(142.0, 0.0, clampf((t - 0.55) / 0.35, 0.0, 1.0)))
				opponent.sim_pos = Vector2(front_x, ty)
				if seize_frames == 2:
					grapple_impact.emit(self, opponent, &"blue_lightning", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 28.0), Color(0.28, 0.86, 1.0))
					_spawn_champion_grapple_flavor(cid, Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 36.0), Color(0.28, 0.86, 1.0))
			&"susanoo":
				_grab_anim_override = &"skill_ground" if t < 0.64 else &"back_heavy"
				var ox := front_x + sin(t * PI * 4.0) * 44.0
				opponent.sim_pos = Vector2(clampf(ox, _min_x(), _max_x()), Balance.FLOOR_Y - st * 138.0)
				if seize_frames == int(tot * 0.52):
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -64), acc_col)
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -64), acc_col)
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -64), acc_col)
			&"anubis":
				_grab_anim_override = &"skill_ground" if t < 0.72 else &"forward_heavy"
				if not is_fwd and t < 0.35:
					sim_pos.x = clampf(sim_pos.x - fdir * 2.5, _min_x(), _max_x())
				opponent.sim_pos = Vector2(front_x + fdir * 18.0, Balance.FLOOR_Y - (84.0 if t < 0.80 else 0.0))
				if seize_frames in [int(tot * 0.72), int(tot * 0.48), int(tot * 0.24)]:
					_flash_visual(Color(0.42, 1.0, 0.65))
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -76), Color(0.84, 0.44, 1.0))
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -76), acc_col)
			&"magellan":
				_grab_anim_override = &"seize_throw" if t < 0.32 else (&"light" if t < 0.56 else &"skill_ground")
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y)
				if seize_frames in [int(tot * 0.44), 3]:
					opponent._grab_visual_offset = Vector2(fdir * 14.0, -4.0)
					grapple_impact.emit(self, opponent, &"slam" if seize_frames == 3 else &"clinch", opponent.sim_pos + Vector2(0, -90), acc_col)
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -90), acc_col)
			&"genghis_khan":
				_grab_anim_override = &"seize" if t < 0.32 else (&"back_heavy" if t < 0.66 else &"forward_heavy")
				if not is_fwd and t < 0.45:
					sim_pos.x = clampf(sim_pos.x - fdir * 5.0, _min_x(), _max_x())
				elif not is_fwd and t < 0.78:
					sim_pos.x = clampf(sim_pos.x + fdir * 7.0, _min_x(), _max_x())
				opponent.sim_pos = Vector2(clampf(sim_pos.x + fdir * 54.0, _min_x(), _max_x()), Balance.FLOOR_Y - sin(st * PI) * 58.0)
				if seize_frames == 2:
					grapple_impact.emit(self, opponent, &"slam", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 10.0), acc_col)
					_spawn_champion_grapple_flavor(cid, Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 40.0), acc_col)
			&"sun_tzu":
				_grab_anim_override = &"back_light" if t < 0.36 else (&"seize_throw" if t < 0.72 else &"skill_ground")
				var sp := clampf((t - 0.14) / 0.62, 0.0, 1.0)
				opponent.sim_pos = Vector2(clampf(lerpf(front_x, back_x, sp), _min_x(), _max_x()), Balance.FLOOR_Y - sin(sp * PI) * 102.0)
				if seize_frames == 4:
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -86), acc_col)
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -86), acc_col)
			&"jack_the_ripper":
				_grab_anim_override = &"crouch_light" if t < 0.34 else (&"heavy" if (seize_frames % 6) < 3 else &"forward_light")
				if seize_frames == int(tot * 0.66):
					grapple_impact.emit(self, opponent, &"clinch", sim_pos + Vector2(0, -90), Color(0.95, 0.16, 0.28))
					sim_pos.x = clampf(opponent.sim_pos.x + fdir * 66.0, _min_x(), _max_x())
					facing = -facing
					_flash_visual(Color(0.95, 0.16, 0.28))
					_play_hit(&"whoosh_special", 1.45, 0.5)
				if seize_frames in [int(tot * 0.54), int(tot * 0.34), 3] and effects_layer != null:
					CombatVfx.spawn_slash_arc(effects_layer, opponent.sim_pos + Vector2(0, -88), facing, Color(0.95, 0.16, 0.28), 140.0, -1.5, 1.5, 22.0, 0.20)
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -88), Color(0.95, 0.16, 0.28))
					_play_hit(&"hit_heavy", 1.28, 0.6)
			&"joan_of_arc":
				_grab_anim_override = &"seize_throw" if t < 0.32 else (&"skill_ground" if t < 0.72 else &"back_heavy")
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - (sin(st * PI) * 88.0))
				if seize_frames in [int(tot * 0.66), int(tot * 0.38)]:
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -84), Color(1.0, 0.90, 0.38))
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -84), acc_col)
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -84), Color(1.0, 0.90, 0.38))
			&"wojtek":
				# 22nd Company Bear Hug: 3-tick spine-crushing bear-hug squeeze (seize) -> twin-paw sky toss (power_launcher)!
				_grab_anim_override = &"seize" if t < 0.72 else &"power_launcher"
				var squeeze_y := 54.0 + (sin(t * PI * 3.0) * 14.0 if t < 0.72 else ((t - 0.72) / 0.28) * 68.0)
				opponent.sim_pos = Vector2(close_x, Balance.FLOOR_Y - squeeze_y)
				if t < 0.72:
					_grab_visual_offset = Vector2(fdir * sin(t * PI * 3.0) * 5.0, -absf(sin(t * PI * 3.0)) * 4.0)
				if seize_frames in [int(tot * 0.75), int(tot * 0.50), int(tot * 0.25)]:
					opponent._grab_visual_offset = Vector2(fdir * 8.0, -4.0)
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -82), Color(0.96, 0.74, 0.24))
					_play_hit(&"hit_blunt_heavy", 0.96, 0.8)
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -76), Color(0.96, 0.74, 0.24))
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -76), acc_col)
			&"poseidon":
				_grab_anim_override = &"seize" if t < 0.32 else (&"crouch_heavy" if t < 0.66 else &"skill_low")
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - (0.0 if t < 0.66 else ((t - 0.66) / 0.34) * 116.0))
				if seize_frames == int(tot * 0.50):
					grapple_impact.emit(self, opponent, &"slam", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 12.0), Color(0.16, 0.88, 1.0))
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -48), Color(0.16, 0.88, 1.0))
					_spawn_champion_grapple_flavor(cid, opponent.sim_pos + Vector2(0, -48), acc_col)
			&"dev_king":
				_grab_anim_override = &"light" if t < 0.26 else (&"forward_light" if t < 0.52 else (&"crouch_light" if t < 0.72 else &"back_heavy"))
				opponent.sim_pos = Vector2(close_x, Balance.FLOOR_Y - (maxf(0.0, (t - 0.72) / 0.28) * 76.0))
				if seize_frames in [int(tot * 0.76), int(tot * 0.52)]:
					opponent._grab_visual_offset = Vector2(fdir * 10.0, -4.0)
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -86), acc_col)
					_play_hit(&"hit_blunt_heavy", 1.15, 0.6)
				elif seize_frames == 3:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -104), acc_col)
					_play_hit(&"hit_heavy", 1.04, 1.2)
			&"dev_kharl":
				_grab_anim_override = &"grab_ground"
				opponent.sim_pos = Vector2(lerpf(close_x, front_x + fdir * 18.0, st), Balance.FLOOR_Y - (sin(clampf(t / 0.86, 0.0, 1.0) * PI) * 96.0))
				if seize_frames == int(tot * 0.52):
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -100), Color(1.0, 0.44, 0.14))
					_play_hit(&"hit_light", 1.32, 0.6)
				elif seize_frames == 4:
					grapple_impact.emit(self, opponent, &"slam", opponent.sim_pos + Vector2(0, -102), Color(1.0, 0.44, 0.14))
					_play_hit(&"hit_heavy", 1.38, 1.1)
			&"dev_jenny":
				_grab_anim_override = &"grab_ground"
				var jp := clampf((t - 0.18) / 0.58, 0.0, 1.0)
				if not is_fwd and t >= 0.18 and t < 0.76:
					sim_pos.x = clampf(sim_pos.x + fdir * 7.8, _min_x(), _max_x())
				if not is_air:
					sim_pos.y = Balance.FLOOR_Y - sin(jp * PI) * 115.0
					grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
				if seize_frames == int(tot * 0.24):
					facing = -facing
					grapple_impact.emit(self, opponent, &"clinch", opponent.sim_pos + Vector2(0, -92), acc_col)
					_play_hit(&"whoosh_special", 1.38, 0.6)
			&"dev_hans":
				_grab_anim_override = &"seize_throw" if t < 0.36 else (&"skill_ground" if t < 0.72 else &"crouch_heavy")
				var hy := lerpf(Balance.FLOOR_Y - 30.0, Balance.FLOOR_Y - 164.0, clampf(t / 0.34, 0.0, 1.0)) if t < 0.72 else lerpf(Balance.FLOOR_Y - 164.0, Balance.FLOOR_Y, clampf((t - 0.72) / 0.22, 0.0, 1.0))
				opponent.sim_pos = Vector2(clampf(sim_pos.x + fdir * 10.0, _min_x(), _max_x()), hy)
				if seize_frames == int(tot * 0.48):
					grapple_impact.emit(self, opponent, &"clinch", sim_pos + Vector2(0, -104), Color(1.0, 0.88, 0.26))
					_play_hit(&"parry_success", 1.15, 0.4)
				elif seize_frames == 2:
					grapple_impact.emit(self, opponent, &"slam", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 10.0), Color(1.0, 0.88, 0.26))
					_spawn_champion_grapple_flavor(cid, Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 36.0), acc_col)
			_:
				# 23. DEV KEI (VOID COLLAR SLAM): choke lift -> violent dark-crimson floor smash!
				_grab_anim_override = &"seize_throw" if t < 0.62 else &"crouch_heavy"
				opponent.sim_pos = Vector2(front_x, Balance.FLOOR_Y - (104.0 if t < 0.70 else lerpf(104.0, 0.0, clampf((t - 0.70) / 0.24, 0.0, 1.0))))
				if seize_frames == 2:
					grapple_impact.emit(self, opponent, &"slam", Vector2(opponent.sim_pos.x, Balance.FLOOR_Y - 10.0), acc_col)


	# Universal Dedicated Grab Animation Hook: if this champion has a bespoke grab_ground / grab_forward /
	# grab_back / grab_low / grab_air animation in SpriteFrames, play it start-to-finish instead of splicing normals!
	if g_move in [&"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"grab_air"] \
			and sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(g_move):
		_grab_anim_override = g_move

	if _grab_anim_override != _last_grab_anim:
		_last_grab_anim = _grab_anim_override
		_grab_phase_frames = 0
	else:
		_grab_phase_frames += 1

	# Ground grabs stay firmly anchored to the floor (defender still travels along their scripted lift/slam arc!)
	if not is_air:
		sim_pos.y = Balance.FLOOR_Y
		grounded = true
	sim_vel = Vector2.ZERO
	opponent.sim_vel = Vector2.ZERO
	opponent.grounded = (opponent.sim_pos.y >= Balance.FLOOR_Y - 2.0)

	# Smooth grabbed-enemy dynamic sway & recoil tilt so grabbed foes never look frozen/stiff!
	var grab_sway := sin(t * PI * 2.0) * 5.0
	opponent._grab_visual_offset = opponent._grab_visual_offset.lerp(Vector2(grab_sway, -sin(t * PI) * 8.0), 0.30)
	opponent._grab_visual_rot = lerpf(opponent._grab_visual_rot, -fdir * sin(t * PI) * 16.0, 0.25)
	_grab_visual_offset = _grab_visual_offset.lerp(Vector2(fdir * sin(t * PI) * 6.0, 0.0), 0.30)
	_grab_visual_rot = lerpf(_grab_visual_rot, fdir * sin(t * PI) * 5.0, 0.25)

	seize_frames -= 1
	if seize_frames <= 0:
		_grab_anim_override = &"seize_throw"
		_grab_visual_rot = 0.0
		_grab_visual_offset = Vector2.ZERO
		_grab_phase_frames = 0
		_last_grab_anim = &""
		_grab_started_airborne = false
		_air_grab_snatch_frames = 0
		sim_pos.y = minf(sim_pos.y, Balance.FLOOR_Y)
		grounded = (sim_pos.y >= Balance.FLOOR_Y - 2.0)
		opponent._grab_visual_rot = 0.0
		opponent._grab_visual_offset = Vector2.ZERO
		var info: Dictionary = Balance.ATTACKS[g_move]
		var grappler_bonus := 1.15 if cid in Balance.TRUE_GRAPPLERS else 1.0
		var hans_pump_bonus := (1.0 + float(hans_pump_stacks) * 0.06) if (cid == &"dev_hans" and g_move != &"seize") else 1.0
		var dmg: float = maxf(2.0, float(info["base_damage"]) * _damage_multiplier * grappler_bonus * hans_pump_bonus - _seize_beat_dmg_dealt)
		var mgain: float = float(info["meter_gain"]) + (_GRAPPLER_THROW_METER_BONUS if (cid in _HEAVY_GRAPPLERS and g_move != &"seize") else 0.0)
		if cid == &"dev_hans" and g_move != &"seize":
			hans_pump_stacks = mini(5, hans_pump_stacks + 1)
			hans_pump_decay = 300
		if cid == &"ragnar":
			heal_hp(4.0, "BERSERKER BLOOD!")
		var away := 1.0 if opponent.sim_pos.x >= sim_pos.x else -1.0
		opponent.receive_seize_throw_damage(self, dmg, mgain, sim_frame)
		# Apply GrappleCatalog directional bonus tags (ammo_1, steal_10, heal_6, meter_12) on ALL directional grabs!
		if g_move != &"seize" and g_move != &"grab_ground":
			var gb: StringName = GrappleCatalog.get_grab(cid, g_move).get("bonus", &"")
			if gb == &"ammo_1":
				simo_add_ammo(1)
			elif gb == &"steal_10":
				var st10 := minf(opponent.meter, 10.0)
				opponent.meter = maxf(0.0, opponent.meter - st10)
				opponent.meter_changed.emit(opponent, opponent.meter)
				add_meter(st10 + 4.0)
			elif gb == &"heal_6":
				heal_hp(6.0, "SOUL DRAIN!")
			elif gb == &"meter_12":
				add_meter(12.0)
			elif is_air:
				add_meter(8.0)
		if opponent.health > 0.0:
			var is_ext := _is_grab_combo_extender(cid, g_move)
			var _did_combo_setup := false
			if g_move == &"seize":
				# Universal throw (O): crisp techable hard-knockdown oki tool (reserves combo-juggle launches for directional command grabs!)
				opponent._knock_down(away)
				_did_combo_setup = false
			elif is_low:
				if is_ext:
					# Heavy Grappler Signature Combo Extender: tight front Earthshaker Ground-Bounce Launch!
					opponent.sim_vel = Vector2(away * 95.0, -720.0)
					opponent.grounded = false
					opponent._stun_frames = 68
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
				else:
					# Low slam throw: crisp predictable ground-bounce arc within follow-up reach!
					opponent.sim_vel = Vector2(away * 125.0, -580.0)
					opponent.grounded = false
					opponent._stun_frames = 56
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
			elif is_back:
				# Guarantee side-switch sticks cleanly on the new side (never snaps back!)
				_face_opponent()
				var new_away := 1.0 if opponent.sim_pos.x >= sim_pos.x else -1.0
				if is_ext:
					# Tactical Trickster Signature Combo Extender: tight Side-Switch Crumple Stun!
					opponent.sim_pos.y = Balance.FLOOR_Y
					opponent.sim_vel = Vector2(new_away * 64.0, 0.0)
					opponent.grounded = true
					opponent._stun_frames = 48
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
				else:
					# Controlled Corner-Escape Side-Switch pop within follow-up poke/dash distance!
					opponent.sim_vel = Vector2(new_away * 130.0, -560.0)
					opponent.grounded = false
					opponent._stun_frames = 54
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
			elif is_air:
				if is_ext:
					# Air-Combo Specialist Signature Extender: tight front juggle pop + matched attacker air-hop!
					sim_pos.y = minf(sim_pos.y, Balance.FLOOR_Y - 96.0)
					opponent.sim_pos.x = clampf(sim_pos.x + fdir * 86.0, opponent._min_x(), opponent._max_x())
					opponent.sim_pos.y = minf(sim_pos.y - 18.0, Balance.FLOOR_Y - 138.0)
					sim_vel = Vector2(float(facing) * 140.0, -560.0)
					grounded = false
					air_jumps_left = maxi(1, air_jumps_left)
					opponent.sim_vel = Vector2(away * 92.0, -640.0)
					opponent.grounded = false
					opponent.air_juggle_hits = maxi(0, opponent.air_juggle_hits - 1)
					opponent._stun_frames = 58
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
				else:
					# Meteor Sky-Drive Slam: crisp predictable floor ground-bounce for smooth post-grab follow-up!
					sim_pos.y = Balance.FLOOR_Y
					grounded = true
					sim_vel = Vector2.ZERO
					opponent.sim_pos.y = Balance.FLOOR_Y
					opponent.sim_vel = Vector2(away * 125.0, -600.0)
					opponent.grounded = false
					opponent._stun_frames = 58
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					if effects_layer != null:
						CombatVfx.spawn_ground_shatter(effects_layer, Vector2(opponent.sim_pos.x, Balance.FLOOR_Y), acc_col, 1.15)
					_did_combo_setup = true
			elif is_fwd:
				if is_ext or opponent.sim_pos.x <= opponent._min_x() + 190.0 or opponent.sim_pos.x >= opponent._max_x() - 190.0:
					# Rushdown/Vanguard Signature Extender (or Corner Wall-Bounce): crisp front bounce for combo!
					opponent.sim_vel = Vector2(-away * Balance.WALL_BOUNCE_VEL.x * 0.52, -680.0)
					opponent.grounded = false
					opponent._stun_frames = 64
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
				else:
					# Controlled forward slam bounce within dash/poke follow-up distance!
					opponent.sim_vel = Vector2(away * 135.0, -580.0)
					opponent.grounded = false
					opponent._stun_frames = 56
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
			elif g_move == &"grab_ground":
				if cid in [&"ragnar", &"julius_caesar", &"lapu_lapu", &"crazy_horse", &"susanoo", &"poseidon", &"dev_king", &"dev_kharl", &"dev_jenny"]:
					opponent.sim_vel = Vector2(away * 96.0, -720.0)
					opponent.grounded = false
					opponent._stun_frames = 68
					opponent.state_machine.force(StateMachine.State.HITSTUN)
					_did_combo_setup = true
				else:
					match cid:
						&"leonidas", &"magellan", &"simo_hayha":
							# Controlled push-bounce within realistic dash/poke follow-up distance!
							opponent.sim_vel = Vector2(away * 145.0, -540.0)
							opponent.grounded = false
							opponent._stun_frames = 52
							opponent.state_machine.force(StateMachine.State.HITSTUN)
							_did_combo_setup = true
							if cid == &"simo_hayha":
								add_meter(12.0)
								simo_add_ammo(2)
						&"anubis":
							var stolen := minf(opponent.meter, 15.0)
							opponent.meter = maxf(0.0, opponent.meter - stolen)
							opponent.meter_changed.emit(opponent, opponent.meter)
							add_meter(stolen + 6.0)
							heal_hp(8.0, "SOUL DRAIN!")
							opponent.sim_pos.y = Balance.FLOOR_Y
							opponent.grounded = true
							opponent.sim_vel = Vector2(away * 56.0, 0.0)
							opponent._stun_frames = 48
							opponent.state_machine.force(StateMachine.State.HITSTUN)
							_did_combo_setup = true
						&"joan_of_arc":
							add_meter(15.0)
							opponent.sim_pos.y = Balance.FLOOR_Y
							opponent.grounded = true
							opponent.sim_vel = Vector2(away * 56.0, 0.0)
							opponent._stun_frames = 48
							opponent.state_machine.force(StateMachine.State.HITSTUN)
							_did_combo_setup = true
						&"wojtek":
							# 22nd Company Bear Hug: pops foe up + loads +1 Brass Shell + ignites 6s High Morale!
							wojtek_shells = mini(WOJTEK_MAX_SHELLS, wojtek_shells + 1)
							_wojtek_morale_frames = 360
							wojtek_shells_changed.emit(self, wojtek_shells, WOJTEK_MAX_SHELLS, true)
							_flash_visual(Color(0.96, 0.74, 0.24))
							_emit_passive("+1 SHELL • HIGH MORALE!", Color(0.96, 0.74, 0.24))
							opponent.sim_vel = Vector2(away * 115.0, -560.0)
							opponent.grounded = false
							opponent._stun_frames = 54
							opponent.state_machine.force(StateMachine.State.HITSTUN)
							_did_combo_setup = true
						&"dev_hans":
							opponent.sim_pos.y = Balance.FLOOR_Y
							opponent.grounded = true
							opponent.sim_vel = Vector2(away * 56.0, 0.0)
							opponent._stun_frames = 48
							opponent.state_machine.force(StateMachine.State.HITSTUN)
							_did_combo_setup = true
						&"musashi", &"sun_tzu":
							opponent.sim_pos.y = Balance.FLOOR_Y
							opponent.grounded = true
							opponent.sim_vel = Vector2(away * 56.0, 0.0)
							opponent._stun_frames = 48
							opponent.state_machine.force(StateMachine.State.HITSTUN)
							_did_combo_setup = true
						_:
							# Ground-bounce slam for remaining champions (Zeus, Thor, Genghis, Nai, Jack, Kei)
							opponent.sim_vel = Vector2(away * 120.0, -600.0)
							opponent.grounded = false
							opponent._stun_frames = 58
							opponent.state_machine.force(StateMachine.State.HITSTUN)
							_did_combo_setup = true
			if _did_combo_setup:
				opponent.air_juggle_hits = maxi(opponent.air_juggle_hits, 1)
		state_machine.change(StateMachine.State.JUMP if not grounded else StateMachine.State.IDLE)
		_face_opponent()
		_consume_buffered_action_on_free(bits)


func _process_grabbed(pressed: int) -> void:
	sim_vel = Vector2.ZERO
	if opponent == null or opponent.state_machine.state != StateMachine.State.SEIZE_THROW:
		state_machine.change(StateMachine.State.IDLE)
		return
	if input_enabled and (pressed & InputSource.SEIZE) != 0 \
			and opponent.active_grab_move == &"seize" \
			and state_machine.frames_in_state <= Balance.SEIZE_TECH_WINDOW_FRAMES:
		resolve_seize_tech(opponent, self)


# --- Zero-Delay Frame-1 Input & Directional Normal Resolver ----------------

func _resolve_attack_input(bits: int, pressed: int, airborne: bool) -> StringName:
	var light_just := (pressed & InputSource.LIGHT) != 0
	var heavy_just := (pressed & InputSource.HEAVY) != 0
	var seize_just := (pressed & InputSource.SEIZE) != 0
	var light_held := (bits & InputSource.LIGHT) != 0
	var heavy_held := (bits & InputSource.HEAVY) != 0
	var seize_held := (bits & InputSource.SEIZE) != 0
	var ult_just := (pressed & InputSource.ULTIMATE) != 0
	var down_held := (bits & InputSource.DOWN) != 0
	var up_held := (bits & InputSource.UP) != 0
	var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	var eff_dir := move_dir if move_dir != 0 else _recent_move_dir
	# Live horizontal/up input ALWAYS takes priority over stale _recent_down_frames!
	var eff_down := down_held or (_recent_down_frames > 0 and move_dir == 0 and not up_held)

	if not airborne and ult_just and _can_use(&"ultimate"):
		_clear_chord()
		return &"ultimate"

	# Forgiving AAA dual-button chords: fire immediately whether pressed on the exact same tick OR held+pressed!
	if (light_just and heavy_held) or (heavy_just and light_held):
		_clear_chord()
		var cand_sk := _chord_skill_name(airborne or up_held, eff_down, eff_dir)
		if not is_skill_ready(cand_sk):
			if down_held and airborne and sim_pos.y >= Balance.FLOOR_Y - 105.0 and is_skill_ready(&"skill_low"):
				buffered_attack = &"skill_low"
				buffer_frames = Balance.INPUT_BUFFER_FRAMES
				return &""
			var live_sk := _chord_skill_name(airborne or up_held, down_held, move_dir)
			if is_skill_ready(live_sk):
				cand_sk = live_sk
		return cand_sk
	if (light_just and seize_held) or (seize_just and light_held):
		_clear_chord()
		var cand_gr := _chord_grab_name(airborne or up_held, eff_down, eff_dir)
		if not is_move_ready(cand_gr):
			var live_gr := _chord_grab_name(airborne or up_held, down_held, move_dir)
			if is_move_ready(live_gr):
				cand_gr = live_gr
		return cand_gr
	if ((heavy_just and seize_held) or (seize_just and heavy_held)) and not airborne:
		_clear_chord()
		return &"power_launcher"

	# ZERO-DELAY Frame-1 normals! Pressing a 2nd chord button within the first 6 startup frames
	# seamlessly upgrades the startup into F+G Skill / F+H Shadow Step / G+H Sky Launcher!
	if seize_just:
		return _directional_normal(InputSource.SEIZE, airborne, up_held, down_held, move_dir)
	if heavy_just:
		return _directional_normal(InputSource.HEAVY, airborne, up_held, down_held, move_dir)
	if light_just:
		return _directional_normal(InputSource.LIGHT, airborne, up_held, down_held, move_dir)
	return &""


func _directional_normal(button_bit: int, airborne: bool, up_held: bool, down_held: bool, move_dir: int) -> StringName:
	if button_bit == InputSource.SEIZE:
		# Pressing Grab (O) in ANY direction always executes a real grab (seize reach -> throw), never a normal attack!
		if airborne or up_held:
			return &"grab_air"
		if down_held:
			return &"grab_low" if is_move_ready(&"grab_low") else &"seize"
		if move_dir != 0 and move_dir == facing:
			return &"grab_forward" if is_move_ready(&"grab_forward") else &"seize"
		if move_dir != 0 and move_dir == -facing:
			return &"grab_back" if is_move_ready(&"grab_back") else &"seize"
		return &"seize"
	var is_light := button_bit == InputSource.LIGHT
	if airborne or up_held:
		return &"jump_light" if is_light else &"jump_heavy"
	if down_held:
		return &"crouch_light" if is_light else &"crouch_heavy"
	if move_dir != 0 and move_dir == facing:
		return &"forward_light" if is_light else &"forward_heavy"
	if move_dir != 0 and move_dir == -facing:
		return &"back_light" if is_light else &"back_heavy"
	return &"light" if is_light else &"heavy"


func _chord_skill_name(airborne: bool, crouching: bool, move_dir: int = 0) -> StringName:
	if airborne:
		return &"skill_air"
	if crouching:
		return &"skill_low"
	if move_dir != 0 and move_dir == facing:
		return &"skill_forward"
	if move_dir != 0 and move_dir == -facing:
		return &"skill_back"
	return &"skill_ground"


func _chord_grab_name(airborne: bool, crouching: bool, move_dir: int = 0) -> StringName:
	if airborne:
		return &"grab_air"
	if crouching:
		return &"grab_low"
	if move_dir != 0 and move_dir == facing:
		return &"grab_forward"
	if move_dir != 0 and move_dir == -facing:
		return &"grab_back"
	return &"grab_ground"

func _peek_buffered_attack(bits: int, pressed: int) -> StringName:
	var down_held := (bits & InputSource.DOWN) != 0
	var up_held := (bits & InputSource.UP) != 0
	var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
	if (pressed & InputSource.ULTIMATE) != 0 and _can_use(&"ultimate"):
		return &"ultimate"
	var l := (pressed & InputSource.LIGHT) != 0
	var h := (pressed & InputSource.HEAVY) != 0
	var s := (pressed & InputSource.SEIZE) != 0
	var lh := (bits & InputSource.LIGHT) != 0
	var hh := (bits & InputSource.HEAVY) != 0
	var sh := (bits & InputSource.SEIZE) != 0
	var eff_dir := move_dir if move_dir != 0 else _recent_move_dir
	var eff_down := down_held or (_recent_down_frames > 0 and move_dir == 0 and not up_held)
	if (l and hh) or (h and lh):
		var cand_sk := _chord_skill_name(up_held or not grounded, eff_down, eff_dir)
		if not is_skill_ready(cand_sk):
			if down_held and not grounded and sim_pos.y >= Balance.FLOOR_Y - 105.0 and is_skill_ready(&"skill_low"):
				return &"skill_low"
			var live_sk := _chord_skill_name(up_held or not grounded, down_held, move_dir)
			if is_skill_ready(live_sk):
				cand_sk = live_sk
		return cand_sk
	if (l and sh) or (s and lh):
		var cand_gr := _chord_grab_name(up_held or not grounded, eff_down, eff_dir)
		if not is_move_ready(cand_gr):
			var live_gr := _chord_grab_name(up_held or not grounded, down_held, move_dir)
			if is_move_ready(live_gr):
				cand_gr = live_gr
		return cand_gr
	if (h and sh) or (s and hh):
		return &"power_launcher"
	if s:
		return _directional_normal(InputSource.SEIZE, not grounded, up_held, down_held, move_dir)
	if l:
		return _directional_normal(InputSource.LIGHT, not grounded, up_held, down_held, move_dir)
	if h:
		return _directional_normal(InputSource.HEAVY, not grounded, up_held, down_held, move_dir)
	return &""


func _clear_chord() -> void:
	chord_pending_bit = 0
	chord_timer = 0
	chord_crouching = false
	chord_up = false
	chord_airborne = false
	chord_move_dir = 0


func _clear_parry_hold() -> void:
	parry_active_hold = false
	parry_succeeded_this_hold = false
	parry_window_frames = 0
	_holding_back = false
	_holding_down_back = false
	_down_tap_frames = 0
	block_hold_frames = 0


func _trigger_parry_fail() -> void:
	block_lockout_frames = Balance.PARRY_LOCKOUT_FRAMES
	_stun_frames = Balance.PARRY_FAIL_ANIM_FRAMES
	sim_vel.x = 0.0
	hurtbox.set_crouching(false)
	state_machine.force(StateMachine.State.PARRY_FAIL)
	parry_failed.emit(self)
	_play(&"whoosh_punch")


# --- Attacks, Combo Cancels & Anti-Spam Heat -------------------------------

func _can_use(attack: StringName) -> bool:
	if not Balance.ATTACKS.has(attack):
		return false
	if data != null and data.id == &"simo_hayha" and attack in SIMO_RIFLE_MOVES:
		if simo_reload_frames > 0 or simo_ammo <= 0:
			return false
	if attack == &"ultimate":
		return (meter >= Balance.ULTIMATE_COST or (data != null and data.id == &"dev_kei" and kei_monster_frames > 0 and kei_finisher_lockout <= 0))
	if Balance.SKILL_COOLDOWNS.has(attack):
		return is_skill_ready(attack)
	if not is_move_ready(attack):
		return false
	if not grounded and attack in [&"jump_light", &"jump_heavy"] and _air_normals_used >= 2 and not combo_hit_landed:
		return false
	return true


func on_hit_confirmed(was_blocked: bool = false) -> void:
	combo_cancel_ready = true
	if not was_blocked:
		combo_hit_landed = true
	combo_cancel_frames = Balance.COMBO_CANCEL_EXTRA_FRAMES


func _start_attack(attack: StringName) -> void:
	if data != null and data.id == &"simo_hayha" and attack in SIMO_RIFLE_MOVES:
		if simo_reload_frames > 0:
			return
		if not simo_consume_ammo(1):
			return
	var info: Dictionary = Balance.ATTACKS[attack]
	# Acting out of wakeup immediately drops remaining wakeup grace so standing attacks never ghost through opponent skills!
	wakeup_invuln_frames = 0
	if Balance.SKILL_COOLDOWNS.has(attack) or attack in [&"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"grab_air"]:
		# Clear stale directional memory so the previous skill's direction NEVER hijacks the next chained skill!
		_recent_move_dir = 0
		_recent_dir_frames = 0
		_recent_down_frames = 0
	if attack in [&"jump_light", &"jump_heavy"]:
		_air_normals_used += 1
	attack_name = attack
	attack_phase = Phase.STARTUP
	_phase_frames = 0
	_attack_elapsed_frames = 0
	attack_serial += 1
	combo_cancel_ready = false
	combo_hit_landed = false
	combo_cancel_frames = 0
	is_spam_unsafe = false

	_startup_frames = Balance.scale_frames(info["startup"], _timing_scale * _windup_scale)
	_active_frames = Balance.scale_frames(info["active"], _timing_scale)
	_recovery_frames = Balance.scale_frames(info["recovery"], _timing_scale)
	if data != null:
		if data.id == &"julius_caesar" and attack == &"skill_forward":
			_startup_frames = maxi(4, _startup_frames - 2)
			proj_invuln_frames = maxi(proj_invuln_frames, 12)
		elif data.id == &"lapu_lapu" and attack == &"skill_forward":
			proj_invuln_frames = maxi(proj_invuln_frames, 11)
		elif data.id == &"nai_khanom_tom" and attack == &"skill_back":
			proj_invuln_frames = maxi(proj_invuln_frames, 16)
		elif data.id == &"jack_the_ripper" and attack == &"skill_forward":
			proj_invuln_frames = maxi(proj_invuln_frames, 12)
			_recovery_frames += 5 # Risk/reward glass cannon: Shadow-Blink is punishable on block/whiff!
		elif data.id == &"sun_tzu" and attack == &"skill_forward":
			proj_invuln_frames = maxi(proj_invuln_frames, 11)

	# Smart SF/Tekken Anti-Spam Heat:
	# Mixing into ANY different move cools prior heat so real footsies & 2-hit jabs NEVER feel sluggish!
	# Only 3-4+ consecutive repeats of the exact same move build punishable recovery heat.
	var spam_dmg_mult := 1.0
	var spam_cd_mult := 1.0
	if _last_used_move != &"" and _last_used_move != attack:
		var cool_erase: Array[StringName] = []
		for hm in spam_heat:
			if hm == attack:
				continue
			var he: Dictionary = spam_heat[hm]
			var nc: int = int(he["count"]) - 1
			if nc <= 0:
				cool_erase.append(hm)
			else:
				he["count"] = nc
		for hm in cool_erase:
			spam_heat.erase(hm)
	_last_used_move = attack
	_prev_spam_move = attack
	_prev_spam_entry = (spam_heat[attack] as Dictionary).duplicate() if spam_heat.has(attack) else {}
	if info.get("category", &"normal") == &"normal":
		var prev_count: int = int(_prev_spam_entry.get("count", 0))
		var count := prev_count + 1
		spam_heat[attack] = {"count": count, "decay": Balance.SPAM_MEMORY_FRAMES}
		if count == 3:
			spam_dmg_mult = 0.85
			_recovery_frames += 5
			spam_cd_mult = 1.35
		elif count >= 4:
			spam_dmg_mult = 0.62
			_recovery_frames += 12
			spam_cd_mult = 1.85
			is_spam_unsafe = true

	var base_cd: int = int(info.get("move_cooldown", 0))
	if base_cd > 0:
		var scaled_cd := roundi(float(base_cd) * spam_cd_mult)
		move_cooldowns[attack] = maxi(int(move_cooldowns.get(attack, 0)), scaled_cd)

	# Simo Häyhä Bolt-Action Rifle Balance + Sniper Evasion Kit:
	# - G & Fwd+G share a real bolt-action cycle (so he can't machine-gun rifle shots)
	# - Back+H (Arctic Backflip) & F+H (Frost Decoy Roll) are nimble invulnerable spacing tools!
	if data.id == &"simo_hayha":
		if attack in [&"light", &"light_2", &"light_3", &"forward_light", &"crouch_light"]:
			# Kill 2-frame melee jab spam: Simo is a long-range zoner, not a rushdown brawler!
			_startup_frames = maxi(_startup_frames + 3, 7)
			_recovery_frames += 4
		elif attack == &"back_light":
			_startup_frames = maxi(_startup_frames + 1, 6)
			_recovery_frames += 2
		elif attack in SIMO_RIFLE_MOVES:
			if attack == &"heavy" or attack == &"forward_heavy":
				var bolt_cd := 78 if attack == &"forward_heavy" else 66
				move_cooldowns[&"heavy"] = maxi(int(move_cooldowns.get(&"heavy", 0)), bolt_cd)
				move_cooldowns[&"forward_heavy"] = maxi(int(move_cooldowns.get(&"forward_heavy", 0)), bolt_cd)
				_startup_frames += 5
				_recovery_frames += 10
			else:
				move_cooldowns[&"heavy"] = maxi(int(move_cooldowns.get(&"heavy", 0)), 48)
				move_cooldowns[&"forward_heavy"] = maxi(int(move_cooldowns.get(&"forward_heavy", 0)), 48)
		elif attack == &"back_seize":
			move_cooldowns[&"back_seize"] = maxi(int(move_cooldowns.get(&"back_seize", 0)), 34)
	if data != null and data.id == &"dev_hans" and Balance.SKILL_COOLDOWNS.has(attack):
		# Hans holds his Olympia muscle-flex poses visibly (~1.2s total) without sliding!
		_recovery_frames = maxi(_recovery_frames, 56)
		sim_vel.x = 0.0

	# Always face opponent cleanly when initiating an attack (fixes mid-air cross-ups & turnaround combos!)
	_face_opponent()

	if grounded:
		# Preserve forward dash momentum smoothly into dash-normals instead of dead-stopping!
		sim_vel.x = _dash_carry_vx
	_dash_carry_vx = 0.0
	var kit: Dictionary = Balance.CHAMPION_KITS.get(data.id, {})
	var is_heavy_grappler_cmd := (data != null and data.id in _HEAVY_GRAPPLERS and attack in [&"grab_ground", &"grab_forward", &"grab_low", &"grab_back"])
	var is_part3a_armor_skill := (data != null and attack == &"skill_forward" and data.id in [&"leonidas", &"ragnar", &"nai_khanom_tom", &"genghis_khan", &"joan_of_arc", &"poseidon", &"thor", &"wojtek", &"dev_jenny"]) or (data != null and data.id == &"wojtek" and _wojtek_morale_frames > 0 and attack == &"skill_ground") or (data != null and attack == &"skill_air" and data.id in [&"ragnar", &"thor"])
	armor_active = ((attack == &"forward_heavy" or attack == &"skill_forward") and bool(kit.get("forward_heavy_armor", false))) or is_part3a_armor_skill or is_heavy_grappler_cmd or (attack == &"grab_forward" and data != null and data.id in Balance.TRUE_GRAPPLERS)
	hans_armor_hits = (2 if (data != null and data.id == &"dev_hans" and is_heavy_grappler_cmd and hans_pump_stacks >= 3) else (1 if armor_active else 0))
	_counter_stance_frames = 0
	_counter_stance_kind = &""
	evade_invuln_frames = maxi(evade_invuln_frames, int(info.get("evade_invuln", 0)))
	var _was_grounded_before_skill := grounded
	if data != null and attack == &"skill_back":
		if data.id == &"leonidas":
			_counter_stance_frames = 20
			_counter_stance_kind = &"leonidas_shield"
			evade_invuln_frames = 0 # Must stay hittable during stance so incoming strikes/projectiles trigger Shield Counter!
			_startup_frames = 3
			_active_frames = 17
			_recovery_frames = 12
			sim_vel.x = 0.0
		elif data.id == &"musashi":
			_counter_stance_frames = 16
			_counter_stance_kind = &"musashi_water"
			evade_invuln_frames = 0 # Must stay hittable during stance so melee strikes trigger Water Counter-Cut!
			_startup_frames = 2
			_active_frames = 20
			_recovery_frames = 10
			sim_vel.x = 0.0
			_flash_visual(Color(0.84, 0.92, 1.0))
			move_executed.emit(self, "WATER STANCE!")
		elif data.id == &"nai_khanom_tom":
			# Tiger Phantom Lunge: 14f invulnerable Muay Boran forward slip-dash through projectiles into a Crumple Elbow!
			evade_invuln_frames = maxi(evade_invuln_frames, 14)
			_startup_frames = 7
			_active_frames = 9
			_recovery_frames = 10
			sim_vel.x = float(facing) * 920.0
			move_executed.emit(self, "TIGER PHANTOM LUNGE!")
		elif data.id == &"lapu_lapu":
			evade_invuln_frames = maxi(evade_invuln_frames, 14)
			if grounded:
				sim_vel = Vector2(-float(facing) * 460.0, -340.0)
				grounded = false
		elif data.id == &"crazy_horse":
			evade_invuln_frames = maxi(evade_invuln_frames, 14)
			if grounded:
				sim_vel = Vector2(-float(facing) * 520.0, -320.0)
				grounded = false
		elif data.id == &"sun_tzu":
			_counter_stance_frames = 20
			_counter_stance_kind = &"suntzu_fort"
			evade_invuln_frames = 0
			_startup_frames = 2
			_active_frames = 24
			_recovery_frames = 10
			sim_vel.x = 0.0
			_flash_visual(Color(0.32, 0.96, 0.68))
			move_executed.emit(self, "EMPTY FORT!")
		elif data.id == &"magellan":
			evade_invuln_frames = maxi(evade_invuln_frames, 12)
			sim_vel = Vector2(-float(facing) * 440.0, -240.0 if grounded else sim_vel.y)
			grounded = false
		elif data.id == &"genghis_khan":
			evade_invuln_frames = maxi(evade_invuln_frames, 12)
			sim_vel = Vector2(-float(facing) * 460.0, -260.0 if grounded else sim_vel.y)
			grounded = false
		elif data.id == &"jack_the_ripper":
			evade_invuln_frames = maxi(evade_invuln_frames, 14)
			sim_vel.x = -float(facing) * 560.0
		elif data.id == &"joan_of_arc":
			evade_invuln_frames = maxi(evade_invuln_frames, 10)
			sim_vel.x = -float(facing) * 320.0
			move_executed.emit(self, "GUARD RIPOSTE!")
		elif data.id == &"poseidon":
			evade_invuln_frames = maxi(evade_invuln_frames, 10)
			sim_vel.x = -float(facing) * 380.0
		elif data.id == &"wojtek":
			sim_vel.x = -float(facing) * 240.0
			_startup_frames = mini(_startup_frames, 6)
			_active_frames = 6
			_recovery_frames = 10
			move_executed.emit(self, "FLAK SHELL TOSS!" if wojtek_shells > 0 else "BEAR ANTI-AIR!")
	if data != null and data.id == &"wojtek" and attack == &"skill_ground":
		# Crisp Howitzer Lob pacing (no sluggish post-toss pause!)
		_startup_frames = mini(_startup_frames, 8)
		_active_frames = 6
		_recovery_frames = 11
	elif data != null and data.id == &"wojtek" and attack == &"skill_low":
		# 22nd Supply Resupply: crisp vodka swig + Polish Salute (+2 Brass Shells + 6s High Morale + +10 HP on ACTIVE!),
		# with early recovery cancel so Wojtek NEVER feels frozen (and no invisible low-launcher hitbox)!
		sim_vel.x = 0.0
		_startup_frames = 6
		_active_frames = 18
		_recovery_frames = 12
	elif data != null and data.id == &"wojtek" and attack == &"ultimate":
		# Crisp Polish Salute across Monte Cassino Barrage without a 1.5s frozen lock!
		sim_vel.x = 0.0
		_active_frames = 22
		_recovery_frames = 14
	elif data != null and data.id == &"wojtek" and attack == &"skill_air":
		# Cannonball Drop: snappy windup & plummet with brisk recovery!
		_startup_frames = 5
		_active_frames = 9
		_recovery_frames = 9
		if not grounded:
			sim_vel = Vector2(float(facing) * 60.0, -35.0)
	if data != null and data.id in [&"crazy_horse", &"jack_the_ripper", &"zeus"] and attack == &"skill_forward":
		evade_invuln_frames = maxi(evade_invuln_frames, 12 if data.id == &"jack_the_ripper" else (10 if data.id != &"zeus" else 8))
	if data != null and data.id == &"jack_the_ripper" and attack == &"skill_low":
		# Low Gutter Slide: fast low-profile gap-closer that ducks/phases under projectiles into a launcher!
		evade_invuln_frames = maxi(evade_invuln_frames, 10)
		_startup_frames = 6
		_active_frames = 10
		_recovery_frames = 11
		sim_vel.x = float(facing) * 860.0
		move_executed.emit(self, "GUTTER SLIDE!")
	# Simo Sniper Evasions: Frost Decoy Roll (F+H) & Arctic Backflip (Back+H) gain extra evade frames & crisp space!
	if data.id == &"simo_hayha" and attack == &"feint_step":
		evade_invuln_frames = maxi(evade_invuln_frames, 14)
		sim_vel.x = float(facing) * 640.0
		if effects_layer != null:
			CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 12, Color(0.84, 0.96, 1.0, 0.92))
	elif data.id == &"simo_hayha" and attack == &"back_light":
		sim_vel.x = -float(facing) * 165.0
	# Corner Wall-Kick Vault: pressing Back+H or Back+F+G while pinned against the wall
	# kicks OFF the wall forward & up over the opponent instead of bouncing into the wall!
	if is_cornered() and _was_grounded_before_skill and (attack == &"back_seize" or (attack == &"skill_back" and _counter_stance_frames <= 0 and data.id != &"nai_khanom_tom")):
		evade_invuln_frames = maxi(evade_invuln_frames, 14 if data.id == &"simo_hayha" else 12)
		sim_vel = Vector2(float(facing) * (490.0 if data.id == &"simo_hayha" else 440.0), -700.0 if data.id == &"simo_hayha" else -680.0)
		grounded = false
		if effects_layer != null:
			CombatVfx.spawn_dust_puff(effects_layer, sim_pos, facing, 10)
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(-float(facing) * 18.0, -84.0), data.accent_color, 95.0, 0.22, 0.5, 6.0)
	elif data.id == &"simo_hayha" and attack == &"back_seize" and grounded:
		evade_invuln_frames = maxi(evade_invuln_frames, 14)
		sim_vel = Vector2(-float(facing) * 620.0, -360.0)
		grounded = false
		if effects_layer != null:
			CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 14, Color(0.84, 0.96, 1.0, 0.92))
	else:
		var hop: float = float(info.get("hop_vel", 0.0))
		if attack == &"skill_forward" and kit.has("skill_forward_hop"):
			hop = float(kit["skill_forward_hop"])
		elif attack == &"skill_back" and kit.has("skill_back_hop"):
			hop = float(kit["skill_back_hop"])
		if hop < 0.0 and grounded:
			sim_vel.y = hop
			grounded = false
			if effects_layer != null:
				CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 9)
	var dive: float = float(info.get("dive_speed", 0.0))
	if attack == &"skill_air" and kit.has("skill_air_dive"):
		dive = float(kit["skill_air_dive"])
	if attack in [&"skill_air", &"grab_air"]:
		# Guarantee W+U+I / W+U+O NEVER skips the jump or casts stuck on the ground!
		if grounded or sim_pos.y >= Balance.FLOOR_Y - 14.0:
			sim_pos.y = minf(sim_pos.y, Balance.FLOOR_Y - 22.0)
			grounded = false
			if data != null and data.id in [&"ragnar", &"thor"] and attack == &"skill_air":
				# Valkyrie / Mjolnir Meteor Leap: snappy armored forward-homing arc that slams straight down on ACTIVE!
				_startup_frames = maxi(_startup_frames, 9)
				var leap_vx := float(facing) * 320.0
				if opponent != null:
					var ldx := opponent.sim_pos.x - sim_pos.x
					if absf(ldx) <= 400.0:
						leap_vx = clampf(ldx * 2.5, -440.0, 440.0)
				sim_vel = Vector2(leap_vx, -560.0)
			else:
				sim_vel.y = minf(sim_vel.y, Balance.JUMP_VELOCITY * 0.72)
				if attack == &"skill_air" and opponent != null and opponent.state_machine.state in [StateMachine.State.HITSTUN, StateMachine.State.PARRIED, StateMachine.State.KNOCKDOWN]:
					var sdx := opponent.sim_pos.x - sim_pos.x
					if absf(sdx) <= 320.0:
						sim_vel.x = clampf(sdx * 2.8, -420.0, 420.0)
		elif data != null and data.id in [&"ragnar", &"thor"] and attack == &"skill_air":
			_startup_frames = maxi(_startup_frames, 8)
			sim_vel.y = minf(sim_vel.y, -260.0)
			var air_vx := float(facing) * 280.0
			if opponent != null and absf(opponent.sim_pos.x - sim_pos.x) <= 360.0:
				air_vx = clampf((opponent.sim_pos.x - sim_pos.x) * 2.4, -400.0, 400.0)
			sim_vel.x = air_vx
		else:
			# Preserve upward jump arc while preventing downward plummet during windup!
			sim_vel.y = minf(sim_vel.y, 90.0)
		if dive < 0.0:
			sim_vel.y = minf(sim_vel.y, dive)
			sim_vel.x = -float(facing) * 240.0
	elif dive > 0.0 and not grounded:
		sim_vel.y = maxf(sim_vel.y, minf(dive * 0.45, 220.0))
	elif dive < 0.0 and not grounded:
		sim_vel.y = minf(sim_vel.y, dive)
		sim_vel.x = -float(facing) * 280.0

	var low_stance := attack == &"crouch_light" or attack == &"crouch_heavy" or attack == &"skill_low"
	hurtbox.set_crouching(low_stance and grounded)
	state_machine.force(StateMachine.State.ATTACK)

	var base_dmg: float = info["base_damage"]
	var rage_mult := 1.12 if is_in_rage() else 1.0
	var is_kei_monster := (data != null and data.id == &"dev_kei" and kei_monster_frames > 0)
	var final_dmg := base_dmg if info.get("flat_damage", false) else (base_dmg * _damage_multiplier * spam_dmg_mult * rage_mult)
	if is_kei_monster:
		final_dmg *= KEI_MONSTER_DAMAGE_MULT
	var final_reach := attack_length(attack) + (115.0 if is_kei_monster else 0.0)
	var final_height: StringName = info["height"]
	var final_knockdown: bool = bool(info.get("knockdown", false))
	var final_launcher: bool = bool(info.get("launcher", false)) or is_kei_monster
	if data != null:
		if data.id == &"ragnar" and attack == &"skill_ground":
			final_height = &"overhead" # Skjold Axe Cleave: Overhead Guard-Crush
		elif data.id == &"leonidas" and attack == &"skill_low":
			final_height = &"low"
			final_knockdown = false
			final_launcher = true # Ankle Sweep: Low Combo-Starter Launcher!
		elif data.id in [&"julius_caesar", &"ragnar", &"musashi"] and attack == &"skill_low":
			final_height = &"low"
			final_knockdown = false
			final_launcher = true # Low Knock-Up Launcher
		elif data.id in [&"leonidas", &"musashi"] and attack == &"skill_air":
			final_knockdown = true # Hard Knockdown dive
		elif data.id in [&"julius_caesar", &"ragnar", &"crazy_horse"] and attack == &"skill_air":
			final_knockdown = false # Triggers Ground-Bounce on impact
		elif data.id in [&"lapu_lapu", &"crazy_horse", &"nai_khanom_tom"] and attack == &"skill_low":
			final_height = &"low"
			final_knockdown = false
			final_launcher = true # Low Knock-Up Launcher
		elif data.id == &"nai_khanom_tom" and attack == &"skill_air":
			final_height = &"overhead"
			final_knockdown = true # Axe Heel Drop: Overhead Hard Knockdown
		elif data.id == &"lapu_lapu" and attack == &"skill_air":
			final_knockdown = true # Diving Cross-Up Hard Knockdown
		elif data.id in [&"magellan", &"genghis_khan", &"sun_tzu", &"jack_the_ripper", &"joan_of_arc", &"poseidon", &"dev_king"] and attack == &"skill_low":
			final_height = &"low"
			final_knockdown = false
			final_launcher = true # Low Knock-Up Launcher
		elif data.id in [&"magellan", &"jack_the_ripper"] and attack == &"skill_air":
			final_knockdown = true # Hard Knockdown plunge
		elif data.id == &"dev_king" and attack == &"skill_forward":
			final_launcher = true # Rising Uppercut melee launcher!
			final_knockdown = false
		elif data.id in [&"sun_tzu", &"joan_of_arc", &"poseidon", &"wojtek", &"dev_king"] and attack == &"skill_air":
			final_knockdown = false # Ground-Bounce on impact
		elif data.id == &"wojtek" and attack == &"back_heavy":
			final_height = &"overhead" # Ammo-Crate Smash overhead!
			final_knockdown = true
		elif data.id == &"wojtek" and attack == &"forward_heavy":
			final_launcher = true # Double-Paw Uppercut launcher!
	var final_hitstop: int = maxi(int(info.get("hitstop", Balance.HITSTOP_LIGHT)), Balance.HITSTOP_HEAVY) if is_kei_monster else int(info.get("hitstop", Balance.HITSTOP_LIGHT))
	hitbox.prepare(
		attack,
		final_height,
		facing,
		final_reach,
		final_dmg,
		info.get("parriable", true),
		info.get("is_grab", false),
		final_knockdown,
		final_launcher,
		info.get("hitstun", 0),
		final_hitstop,
		info.get("meter_gain", 0.0),
		info.get("chip_ratio", Balance.CHIP_RATIO)
	)
	hitbox.monster_hand_mode = is_kei_monster
	if info.get("is_command_grab", false) and effects_layer != null:
		var gcol := Color(1.0, 0.52, 0.16) if attack == &"grab_forward" else (data.accent_color if data != null else Color(1.0, 0.84, 0.28))
		CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 32.0, -96.0), gcol, 118.0, 0.20, 0.9, 8.0)
		_flash_visual(gcol)

	if attack == &"ultimate" and data != null and data.id == &"dev_kei" and kei_monster_frames > 0:
		# Kei Second-Press Ultimate: unleash Cataclysmic Mega-Explosion Finisher & revert to human!
		_end_kei_monster()
		# The nuke is arena-wide, so Kei must NOT charge the opponent or sit in a long ultimate recovery:
		# stay planted (no lunge / no carried dash), shorten the lock, and be untouchable for all of it,
		# so he can never be punished after exploding.
		_kei_finisher_attack = true
		_startup_frames = 10
		_active_frames = 4
		_recovery_frames = 6
		sim_vel.x = 0.0
		evade_invuln_frames = maxi(evade_invuln_frames, 24)
		_play(&"whoosh_special")
		_play_voice(&"voice_ult_god", 0.0, 1.0)
		kei_finisher_triggered.emit(self)
		return
	if attack == &"ultimate":
		match_ultimates += 1
		meter = maxf(meter - Balance.ULTIMATE_COST, 0.0)
		if data != null and data.is_dev:
			# ALL Dev Champions (King, Kharl, Jenny, Hans, Kei) are UNHITTABLE during Ultimate activation!
			evade_invuln_frames = maxi(evade_invuln_frames, _startup_frames + _active_frames + 16)
		if data != null and data.id == &"dev_hans":
			# Hans stays planted in his Olympia spotlight — never moves forward toward enemy!
			sim_vel.x = 0.0
			_startup_frames = 22
			_active_frames = 12
			_recovery_frames = 112
			evade_invuln_frames = maxi(evade_invuln_frames, 156)
		if data != null and data.id == &"dev_kei":
			_start_kei_monster()
			evade_invuln_frames = maxi(evade_invuln_frames, 42)
		meter_changed.emit(self, meter)
		if data != null and data.id == &"dev_jenny":
			AudioManager.play_sfx(&"whoosh_special", 0.0, 1.62)
			AudioManager.play_sfx(&"parry_clang", -2.5, 1.75)
			_play_champion_voice(&"ult", 0.0, -2.0)
		elif data == null or data.id != &"dev_kei":
			_play(&"whoosh_special")
			var ult_vol := 1.5 if (data != null and data.id == &"wojtek") else -3.0
			if not _play_champion_voice(&"ult", 0.0, ult_vol) and not (data != null and data.id in SILENT_CHAMPIONS):
				if not _play_standin_voice(&"ult", -2.0):
					_play_voice(&"voice_ult_god" if data.is_boss else &"voice_ult_mortal", 0.0, -2.0)
		ultimate_triggered.emit(self)
	elif Balance.SKILL_COOLDOWNS.has(attack):
		var cd_mult := float(home_turf_buff.get("cd_mult", 1.0))
		var skill_base_cd := float(Balance.SKILL_COOLDOWNS[attack])
		if data.id == &"simo_hayha" and attack != &"skill_back":
			skill_base_cd += 75.0 # +1.25s tactical bolt-action reload pacing on Simo's long-range skills
		skill_cooldowns[attack] = maxi(18, roundi(skill_base_cd * cd_mult))
		if data.id == &"simo_hayha":
			# Shared 66f (1.1s) bolt-action cycle across Simo's other skills so he can't wall-spam projectiles!
			for sk in skill_cooldowns:
				if sk != attack:
					skill_cooldowns[sk] = maxi(int(skill_cooldowns[sk]), 66)
		cooldowns_changed.emit(self, skill_cooldowns.duplicate())
		_play(&"whoosh_special")
		_play_attack_voice(true)
	elif attack in LIGHT_FAMILY:
		_play(_swing_sound_for(false))
		if _voice_serial % 2 == 0:
			_play_attack_voice(false)
		else:
			_voice_serial += 1
	else:
		_play(_swing_sound_for(true))
		_play_attack_voice(true)
	var bespoke_emitted := (data != null and (
		(attack == &"skill_back" and data.id in [&"musashi", &"nai_khanom_tom", &"sun_tzu", &"joan_of_arc", &"wojtek"])
		or (attack == &"skill_low" and data.id == &"jack_the_ripper")
	))
	if not bespoke_emitted:
		var label := _move_display_name(attack)
		if label != "":
			move_executed.emit(self, label)


func _move_display_name(atk: StringName) -> String:
	match atk:
		&"forward_light":
			if data.id == &"lapu_lapu": return "KAMPILAN THRUST!"
			if data.id == &"leonidas": return "SPARTAN POKE!"
			if data.id == &"musashi": return "NITEN JAB!"
			if data.id == &"simo_hayha": return "BAYONET LUNGE!"
			if data.id == &"dev_king": return "STEP-IN JAB!"
			return "ADVANCING STRIKE!"
		&"back_light":
			if data.id == &"lapu_lapu": return "KALASAG CHECK!"
			if data.id == &"leonidas": return "SHIELD CHECK!"
			if data.id == &"simo_hayha": return "BAYONET KICK!"
			if data.id == &"dev_king": return "CHECK HOOK!"
			return "BACKSTEP CHECK!"
		&"forward_heavy":
			match data.id:
				&"lapu_lapu": return "KALASAG CLEAVE!"
				&"leonidas": return "PHALANX DRIVE!"
				&"musashi": return "CROSS CUT!"
				&"simo_hayha": return "BOLT SNIPE!"
				&"zeus": return "THUNDER SMASH!"
				&"thor": return "MJOLNIR CRUSH!"
				&"magellan": return "RAPIER LUNGE!"
				&"genghis_khan": return "HORDE CLEAVE!"
				&"sun_tzu": return "JIAN THRUST!"
				&"jack_the_ripper": return "CRIMSON CARVE!"
				&"joan_of_arc": return "LANCE CHARGE!"
				&"wojtek": return "DOUBLE-PAW UPPERCUT!"
				&"poseidon": return "TRIDENT IMPALE!"
				&"dev_king": return "CRIMSON HAYMAKER!"
				_: return "HEAVY LUNGE!"
		&"back_heavy":
			if data.id == &"lapu_lapu": return "RISING TIDE!"
			if data.id == &"leonidas": return "SKY SPEAR!"
			if data.id == &"musashi": return "SWALLOW ANTI-AIR!"
			if data.id == &"simo_hayha": return "ANTI-AIR SHOT!"
			if data.id == &"wojtek": return "AMMO-CRATE SMASH!"
			if data.id == &"dev_king": return "CHIN-BREAKER UPPERCUT!"
			return "ANTI-AIR!"
		&"jump_heavy":
			if data.id == &"lapu_lapu": return "TYPHOON CRASH!"
			return "AIR CRASH!"
		&"forward_seize":
			if data.id == &"dev_king": return "CRIMSON BREAKER!"
			if data.id == &"dev_jenny": return "ACE BREAKER!"
			return "KALASAG BREAKER!" if data.id == &"lapu_lapu" else "GUARD BREAKER!"
		&"back_seize":
			if data.id == &"dev_king": return "PEEK-A-BOO STEP!"
			if data.id == &"dev_jenny": return "FEATHER STEP!"
			return "ARCTIC BACKFLIP!" if data.id == &"simo_hayha" else "EVADE STEP!"
		&"crouch_seize":
			if data.id == &"dev_jenny": return "COURT SWEEP!"
			return "TIDAL SWEEP!" if data.id == &"lapu_lapu" else "LOW SWEEP!"
		&"jump_seize":
			return "AIR SLAM!"
		&"feint_step":
			if data.id == &"dev_king": return "RHYTHM FEINT!"
			if data.id == &"dev_jenny": return "DROP FEINT!"
			return "FROST DECOY ROLL!" if data.id == &"simo_hayha" else "SHADOW STEP!"
		&"power_launcher":
			return "SKY LAUNCHER!"
		&"skill_forward":
			match data.id:
				&"zeus": return "LIGHTNING BLINK!"
				&"thor": return "BIFROST HAMMER!"
				&"susanoo": return "TEMPEST FLASH!"
				&"anubis": return "DUAT PHANTOM!"
				&"simo_hayha": return "SNOW-STEP VAULT!"
				&"leonidas": return "PHALANX RAM!"
				&"lapu_lapu": return "KALASAG CHARGE!"
				&"musashi": return "FLASH IAIDO!"
				&"ragnar": return "BERSERKER LARIAT!"
				&"julius_caesar": return "IMPERIAL THRUST!"
				&"crazy_horse": return "SPIRIT CROSS-UP!"
				&"nai_khanom_tom": return "TIGER RUSH!"
				&"magellan": return "CARAVEL RUSH!"
				&"genghis_khan": return "STEPPE STAMPEDE!"
				&"sun_tzu": return "STRATAGEM BLITZ!"
				&"jack_the_ripper": return "SHADOW BLINK!"
				&"joan_of_arc": return "ORLEANS CHARGE!"
				&"wojtek": return "URSINE MAUL RUSH!"
				&"poseidon": return "TIDAL CHARGE!"
				&"dev_kei": return "CRIMSON RUSH!"
				&"dev_king": return "RISING UPPERCUT!"
				&"dev_kharl": return "RALLY DRIVE!"
				&"dev_jenny": return "FEATHER DASH CUT!"
				_: return "ADVANCING SKILL!"
		&"skill_back":
			match data.id:
				&"simo_hayha": return "WHITE DEATH DISENGAGE!"
				&"zeus": return "STORM BLINK!"
				&"thor": return "STORM HAMMER!"
				&"susanoo": return "GALE RETREAT!"
				&"anubis": return "UNDERWORLD PHASE!"
				&"julius_caesar": return "REARGUARD LEGION!"
				&"ragnar": return "SPINNING AXE TRAP!"
				&"lapu_lapu": return "KALASAG COUNTER!"
				&"crazy_horse": return "PRAIRIE CYCLONE!"
				&"magellan": return "FLINTLOCK BACK-HOP!"
				&"genghis_khan": return "PARTHIAN SHOT!"
				&"jack_the_ripper": return "PHANTOM MIST TRAP!"
				&"poseidon": return "RIPTIDE RETREAT!"
				&"dev_king": return "BOB-WEAVE SLIP COUNTER!"
				&"dev_kharl": return "FADEAWAY LOB!"
				&"dev_jenny": return "BACK-COURT CLEAR!"
				_: return "EVASIVE COUNTER!"
		&"skill_ground":
			match data.id:
				&"lapu_lapu": return "MACTAN WAVE!"
				&"magellan": return "ARMADA BROADSIDE!"
				&"genghis_khan": return "KHAN'S VOLLEY!"
				&"sun_tzu": return "JADE FAN WAVE!"
				&"jack_the_ripper": return "SCALPEL FLURRY!"
				&"joan_of_arc": return "RADIANT BANNER!"
				&"wojtek": return "HOWITZER LOB!" if wojtek_shells > 0 else "BEAR SHOULDER!"
				&"poseidon": return "CRUSHING SURGE!"
				&"dev_king": return "4-HIT SPEED JAB FLURRY!"
				&"dev_kharl": return "TOPSPIN SERVE!"
				&"dev_jenny": return "SHUTTLECOCK DRIVE!"
				_: return "SIGNATURE SKILL!"
		&"skill_air":
			match data.id:
				&"ragnar": return "VALKYRIE METEOR SLAM!"
				&"zeus": return "OLYMPUS THUNDER DIVE!"
				&"thor": return "MJOLNIR METEOR SLAM!"
				&"susanoo": return "TEMPEST AIR WAVE!"
				&"anubis": return "DUAT JUDGMENT DROP!"
				&"julius_caesar": return "AQUILA DIVE!"
				&"lapu_lapu": return "TYPHOON LEAP!"
				&"magellan": return "CROW'S NEST VOLLEY!"
				&"genghis_khan": return "HAWK DIVE!"
				&"sun_tzu": return "CRANE FAN GALE!"
				&"jack_the_ripper": return "ROOFTOP RIPPER!"
				&"joan_of_arc": return "DIVINE PLUNGE!"
				&"wojtek": return "CANNONBALL DROP!"
				&"poseidon": return "MAELSTROM DROP!"
				&"dev_king": return "DIVING HAMMER FIST!"
				&"dev_kharl": return "METEOR SPIKE!"
				&"dev_jenny": return "HIGH-ALTITUDE SMASH!"
				_: return "AERIAL SKILL!"
		&"skill_low":
			match data.id:
				&"lapu_lapu": return "TIDAL SLASH!"
				&"magellan": return "DECK SWEEP!"
				&"genghis_khan": return "STEPPE REAP!"
				&"sun_tzu": return "HIDDEN SNARE!"
				&"joan_of_arc": return "CONSECRATED SWEEP!"
				&"wojtek": return "22ND RESUPPLY!"
				&"poseidon": return "ABYSSAL GEYSER!"
				&"dev_king": return "LOW LIVER BLOW!"
				&"dev_kharl": return "BACKSPIN CHOP!"
				&"dev_jenny": return "NET-DROP FLICK!"
				_: return "LOW SKILL!"
	return ""


func _process_attack(bits: int, pressed: int) -> void:
	_attack_elapsed_frames += 1
	# Air grab startup & whiff recovery keep normal gravity (no mid-air freeze!); only gentle horizontal tracking on active catch frames!
	if attack_name == &"grab_air" and not grounded and attack_phase == Phase.ACTIVE and _phase_frames <= 4:
		if opponent != null and opponent.health > 0.0:
			var adx := opponent.sim_pos.x - sim_pos.x
			var ady := opponent.sim_pos.y - sim_pos.y
			if absf(adx) <= 260.0 and absf(ady) <= 200.0:
				var desired_vx := signf(adx) * minf(absf(adx) * 5.2, 360.0)
				sim_vel.x = lerpf(sim_vel.x, desired_vx, 0.36)
	if data != null and data.id == &"simo_hayha" and attack_name == &"skill_back" and attack_phase != Phase.RECOVERY:
		sim_vel.x = -float(facing) * 690.0
		if (_attack_elapsed_frames % 3) == 0 and effects_layer != null:
			CombatVfx.spawn_dust_puff(effects_layer, sim_pos, facing, 5, Color(0.86, 0.96, 1.0, 0.85))
	# 1. Forgiving 10-frame (166ms) Startup + Early-Active chord upgrade into U+I Skill, U+O Shadow Step, or I+O Sky Launcher!
	# Preserves directional intent from live keys, 10f direction memory, AND the started normal (back_light -> skill_back, crouch_light -> skill_low)!
	var in_chord_upgrade_window := (attack_phase == Phase.STARTUP or (attack_phase == Phase.ACTIVE and not hitbox.has_hit and not combo_cancel_ready)) \
		and _attack_elapsed_frames <= Balance.SKILL_CANCEL_WINDOW_FRAMES
	if input_enabled and in_chord_upgrade_window:
		var in_light := attack_name in LIGHT_FAMILY
		var in_heavy := attack_name in HEAVY_FAMILY
		var in_seize := attack_name in [&"seize", &"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"grab_air", &"forward_seize", &"back_seize", &"crouch_seize", &"jump_seize"]
		var cancel_to_skill := (in_light and ((pressed & InputSource.HEAVY) != 0 or (bits & InputSource.HEAVY) != 0)) \
			or (in_heavy and ((pressed & InputSource.LIGHT) != 0 or (bits & InputSource.LIGHT) != 0))
		var cancel_to_fh := (in_light and ((pressed & InputSource.SEIZE) != 0 or (bits & InputSource.SEIZE) != 0)) \
			or (in_seize and ((pressed & InputSource.LIGHT) != 0 or (bits & InputSource.LIGHT) != 0))
		var cancel_to_gh := grounded and ((in_heavy and (pressed & InputSource.SEIZE) != 0) \
			or (in_seize and (pressed & InputSource.HEAVY) != 0))

		var upgrade_move: StringName = &""
		if cancel_to_skill:
			var is_air := (not grounded) or ((bits & InputSource.UP) != 0) or (attack_name in [&"jump_light", &"jump_heavy"])
			var is_low := ((bits & InputSource.DOWN) != 0) or (_recent_down_frames > 0) or (attack_name in [&"crouch_light", &"crouch_heavy"])
			var move_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
			if move_dir == 0:
				move_dir = _recent_move_dir
			if move_dir == 0:
				if attack_name in [&"back_light", &"back_heavy"]:
					move_dir = -facing
				elif attack_name in [&"forward_light", &"forward_heavy"]:
					move_dir = facing
			var target_skill := _chord_skill_name(is_air, is_low, move_dir)
			if is_skill_ready(target_skill):
				upgrade_move = target_skill
		elif cancel_to_fh:
			var g_air := (not grounded) or ((bits & InputSource.UP) != 0) or (attack_name in [&"jump_light", &"jump_seize"])
			var g_low := ((bits & InputSource.DOWN) != 0) or (_recent_down_frames > 0) or (attack_name in [&"crouch_light", &"crouch_seize"])
			var g_dir := int((bits & InputSource.RIGHT) != 0) - int((bits & InputSource.LEFT) != 0)
			if g_dir == 0:
				g_dir = _recent_move_dir
			if g_dir == 0:
				if attack_name in [&"back_light", &"back_seize"]:
					g_dir = -facing
				elif attack_name in [&"forward_light", &"forward_seize"]:
					g_dir = facing
			var target_grab := _chord_grab_name(g_air, g_low, g_dir)
			if is_move_ready(target_grab):
				upgrade_move = target_grab
		elif cancel_to_gh and is_move_ready(&"power_launcher"):
			upgrade_move = &"power_launcher"

		if upgrade_move != &"":
			move_cooldowns.erase(attack_name)
			if data != null and data.id == &"simo_hayha" and attack_name in SIMO_RIFLE_MOVES:
				# Refund the cancelled rifle normal's round & shared bolt CD so chord-upgrading doesn't double-spend ammo!
				simo_ammo = mini(SIMO_MAX_AMMO, simo_ammo + 1)
				simo_ammo_changed.emit(self, simo_ammo, SIMO_MAX_AMMO, false)
				move_cooldowns.erase(&"heavy")
				move_cooldowns.erase(&"forward_heavy")
			if _prev_spam_entry.is_empty():
				spam_heat.erase(_prev_spam_move)
			else:
				spam_heat[_prev_spam_move] = _prev_spam_entry.duplicate()
			if upgrade_move == &"skill_air" and grounded:
				sim_vel.y = Balance.JUMP_VELOCITY * 0.72
				grounded = false
			_start_attack(upgrade_move)
			return

	# 2. Fluid Street Fighter 6 / Tekken 8 Hit-Confirm Chain, Target-Combo, Super-Jump & Rush Cancel!
	# Checks BOTH live presses AND buffered inputs (including presses captured during hitstop!).
	# Never cancel out of Phase.ACTIVE on frame 0 before Match._resolve_combat() evaluates this attack's own hitbox!
	var active_cancel_ok := (attack_phase == Phase.ACTIVE and (hitbox.has_hit or _phase_frames >= 1))
	if input_enabled and combo_cancel_ready and (active_cancel_ok or (attack_phase == Phase.RECOVERY and combo_cancel_frames > 0)):
		var cur_info: Dictionary = Balance.ATTACKS[attack_name]
		# (A) Smart Homing Super-Jump Chase (W) after ANY Launcher, Skill-Lift, or Sky-Launch Ultimate!
		# Automatically matches horizontal distance & launch height so your air-chase intercepts cleanly!
		var opp_launched := opponent != null and not opponent.grounded and opponent.state_machine.state == StateMachine.State.HITSTUN
		if grounded and combo_hit_landed and ((bits & InputSource.UP) != 0 or buffered_jump_frames > 0) \
				and (bool(cur_info.get("launcher", false)) or opp_launched):
			buffered_jump_frames = 0
			buffered_attack = &""
			buffer_frames = 0
			_cancel_attack()
			_face_opponent()
			var chase_vx := float(facing) * 310.0
			var chase_vy := Balance.JUMP_VELOCITY * 1.04
			if opponent != null:
				var dx_opp := opponent.sim_pos.x - sim_pos.x
				chase_vx = clampf(dx_opp * 3.1, -460.0, 460.0)
				if opponent.sim_vel.y < -1050.0:
					chase_vy = Balance.JUMP_VELOCITY * 1.12
				elif opponent.sim_vel.y > -780.0:
					chase_vy = Balance.JUMP_VELOCITY * 0.94
			sim_vel = Vector2(chase_vx, chase_vy)
			grounded = false
			hurtbox.set_crouching(false)
			state_machine.force(StateMachine.State.JUMP)
			if effects_layer != null:
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos, data.accent_color, 115.0, 0.22, 0.28, 7.5)
				CombatVfx.spawn_dust_puff(effects_layer, sim_pos, facing, 9)
			_play(&"jump", 1.14)
			return

		# (A2) Silky DBFZ / Guilty Gear Air-Jump Cancel (press W after hitting Air F/G to extend air-juggle!)
		if not grounded and combo_hit_landed and air_jumps_left > 0 \
				and ((pressed & InputSource.UP) != 0 or buffered_jump_frames > 0) \
				and attack_name in [&"jump_light", &"jump_heavy"]:
			air_jumps_left -= 1
			_air_normals_used = 0
			buffered_jump_frames = 0
			buffered_attack = &""
			buffer_frames = 0
			_cancel_attack()
			_face_opponent()
			var aj_vx := float(facing) * 260.0
			if opponent != null:
				aj_vx = clampf((opponent.sim_pos.x - sim_pos.x) * 2.8, -380.0, 380.0)
			sim_vel = Vector2(aj_vx, -680.0)
			state_machine.force(StateMachine.State.JUMP)
			if effects_layer != null:
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -10), data.accent_color, 74.0, 0.18, 0.30, 5.5)
			_play(&"jump", 1.22)
			return

		# (B) SF6-Style Rush Dash-Cancel (Forward, Forward on HIT for 25 meter -> explosive combo extension!)
		if grounded and combo_hit_landed and bool(cur_info.get("rush_cancelable", false)) \
				and meter >= RUSH_CANCEL_COST and buffered_dash_dir == facing and buffered_dash_frames > 0:
			buffered_dash_dir = 0
			buffered_dash_frames = 0
			buffered_attack = &""
			buffer_frames = 0
			meter = maxf(meter - RUSH_CANCEL_COST, 0.0)
			meter_changed.emit(self, meter)
			_cancel_attack()
			_face_opponent()
			_start_dash(facing, true)
			rush_canceled.emit(self)
			return

		# (C) 5-Tier Street Fighter + Tekken Combo Cancel Tree (Light -> Light -> Linker -> Finisher/Launcher -> Skill -> Ult!)
		var cur_tier: int = int(cur_info.get("cancel_tier", 0))
		if cur_tier > 0:
			var next_move := _resolve_attack_input(bits, pressed, not grounded)
			var used_buffer := false
			if next_move == &"" and buffered_attack != &"":
				next_move = buffered_attack
				used_buffer = true
			if next_move != &"" and _can_use(next_move):
				# User-friendly 3-Hit Target Combo Chains (works even while holding Forward!) + Magic-Series L->H links:
				var is_target_chain := false
				if next_move in [&"light", &"forward_light"] and attack_name in [&"light", &"crouch_light", &"forward_light"]:
					next_move = &"light_2"
					is_target_chain = true
				elif next_move in [&"light", &"forward_light"] and attack_name == &"light_2":
					next_move = &"light_3"
					is_target_chain = true
				elif next_move == &"heavy" and attack_name == &"heavy":
					next_move = &"heavy_2"
					is_target_chain = true
				elif next_move == &"heavy" and attack_name == &"heavy_2":
					next_move = &"heavy_3"
					is_target_chain = true
				var next_tier: int = int(Balance.ATTACKS[next_move].get("cancel_tier", 0))
				var next_is_grab: bool = bool(Balance.ATTACKS[next_move].get("is_grab", false))
				var allow_jab_chain := (cur_tier == 1 and next_tier == 1 and not _jab_chain_used)
				# Magic-Series L->H progression: lets light_3 / forward_light / feint_step chain smoothly into heavy on hit!
				var allow_light_to_heavy := (combo_hit_landed and next_move == &"heavy" and attack_name in [&"light_3", &"forward_light", &"feint_step"])
				# Hit-confirmed normals can cancel cleanly into universal seize or directional command grabs (never on block!).
				var allow_grab_cancel := (next_is_grab and combo_hit_landed and attack_name != next_move and (cur_tier <= 3 or (not grounded and next_move == &"grab_air")))
				# Allow chaining into a DIFFERENT ready directional skill on hit (cooldown-bounded so combos flow smoothly!)
				var allow_skill_chain := (cur_tier == 4 and next_tier == 4 and combo_hit_landed \
					and next_move != attack_name and Balance.SKILL_COOLDOWNS.has(attack_name) and Balance.SKILL_COOLDOWNS.has(next_move))
				if (next_tier > cur_tier and not next_is_grab) or allow_jab_chain or is_target_chain or allow_light_to_heavy or allow_grab_cancel or allow_skill_chain:
					if allow_jab_chain and not is_target_chain:
						_jab_chain_used = true
					if used_buffer:
						buffered_attack = &""
						buffer_frames = 0
					_face_opponent()
					if Balance.ATTACKS[next_move].get("air_only", false) and grounded:
						sim_vel.y = Balance.JUMP_VELOCITY * 0.66
						grounded = false
					_start_attack(next_move)
					return

	if not Balance.ATTACKS.has(attack_name):
		state_machine.force(StateMachine.State.IDLE)
		return
	_phase_frames += 1
	var info: Dictionary = Balance.ATTACKS[attack_name]
	match attack_phase:
		Phase.STARTUP:
			# Readable orange flash telegraph on Guard-Crush breakers (SF6/Tekken reactable counter-play!)
			if _phase_frames == 3 and (bool(info.get("guard_crush", false)) or _is_part3a_guard_crush(self, attack_name)):
				_flash_visual(Color(1.0, 0.56, 0.16))
				if effects_layer != null:
					CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 32.0, -104.0), Color(1.0, 0.56, 0.16), 92.0, 0.20, 1.0, 7.0)
			var lunge: float = float(info.get("lunge_speed", 0.0))
			var kit: Dictionary = Balance.CHAMPION_KITS.get(data.id, {})
			if attack_name == &"skill_ground" and kit.has("skill_ground_lunge"):
				lunge = float(kit["skill_ground_lunge"])
			elif attack_name == &"skill_forward" and kit.has("skill_forward_lunge"):
				lunge = float(kit["skill_forward_lunge"])
			if data != null and data.id == &"simo_hayha":
				if attack_name == &"skill_ground":
					lunge = 0.0
				elif attack_name == &"skill_forward":
					lunge = 360.0
			if data != null and data.id in [&"leonidas", &"julius_caesar", &"ragnar", &"musashi", &"lapu_lapu", &"crazy_horse", &"nai_khanom_tom", &"magellan", &"genghis_khan", &"sun_tzu", &"jack_the_ripper", &"joan_of_arc", &"poseidon", &"zeus", &"thor", &"susanoo", &"anubis", &"wojtek"]:
				if attack_name == &"skill_ground":
					lunge = 35.0 # Crisp grounded signature skill (clearly distinct from D+U+I forward rush!)
				elif attack_name == &"skill_forward":
					lunge = 920.0 if data.id == &"musashi" else (880.0 if data.id in [&"jack_the_ripper", &"nai_khanom_tom"] else (820.0 if data.id == &"sun_tzu" else (800.0 if data.id in [&"leonidas", &"crazy_horse", &"zeus"] else (760.0 if data.id == &"joan_of_arc" else (750.0 if data.id == &"julius_caesar" else (540.0 if data.id == &"wojtek" else (690.0 if data.id in [&"ragnar", &"lapu_lapu", &"genghis_khan", &"poseidon", &"thor", &"susanoo"] else 660.0)))))))
				elif data.id == &"nai_khanom_tom" and attack_name == &"skill_back":
					lunge = 1040.0 # Tiger Phantom Lunge anti-zoning gap-closer!
					# Brake cleanly at strike distance so Nai never overshoots past a hitstunned/close opponent!
					if opponent != null and absf(opponent.sim_pos.x - sim_pos.x) <= 96.0 \
							and signf(opponent.sim_pos.x - sim_pos.x) == float(facing):
						lunge = 140.0
				elif data.id == &"jack_the_ripper" and attack_name == &"skill_low":
					lunge = 860.0 # Low Gutter Slide blazing ground slide!
				elif attack_name == &"skill_low" and kit.has("skill_low_lunge"):
					lunge = float(kit["skill_low_lunge"])
			if attack_name == &"skill_back" and kit.has("skill_back_lunge") and (data == null or data.id != &"nai_khanom_tom"):
				lunge = float(kit["skill_back_lunge"])
			elif attack_name == &"skill_low" and kit.has("skill_low_lunge") and (data == null or data.id != &"jack_the_ripper"):
				lunge = float(kit["skill_low_lunge"])
			if _counter_stance_frames > 0 or _kei_finisher_attack or (data != null and data.id == &"dev_hans" and attack_name == &"ultimate"):
				lunge = 0.0
			# Smart Combo Step-In & Anti-Overshoot Braking during Skill/Attack Startup:
			# 1. Never run underneath & past a launched/airborne opponent on advancing lunges!
			# 2. Step cleanly into strike distance when chaining skills on a pushed-back hitstunned opponent!
			var is_crossup_blink := (data != null and data.id in [&"crazy_horse", &"jack_the_ripper"] and attack_name == &"skill_forward")
			if opponent != null and not is_crossup_blink and not _kei_finisher_attack:
				var opp_dx := opponent.sim_pos.x - sim_pos.x
				var opp_ahead := signf(opp_dx) == float(facing)
				var opp_dist := absf(opp_dx)
				var opp_comboed := opponent.state_machine.state in [StateMachine.State.HITSTUN, StateMachine.State.PARRIED, StateMachine.State.KNOCKDOWN]
				var is_adv_skill := attack_name in [&"skill_ground", &"skill_forward", &"skill_low"] or (data != null and data.id == &"nai_khanom_tom" and attack_name == &"skill_back")
				var is_combo_normal := attack_name in [&"light_2", &"light_3", &"heavy", &"heavy_2", &"heavy_3", &"back_heavy", &"crouch_heavy"]
				if opp_comboed and is_adv_skill and opp_ahead and opp_dist > 96.0 and opp_dist <= 255.0 and data != null and data.id != &"simo_hayha" and data.id != &"dev_hans":
					lunge = maxf(lunge, clampf((opp_dist - 68.0) * 5.2, 260.0, 580.0))
				elif opp_comboed and is_combo_normal and opp_ahead and opp_dist > 88.0 and opp_dist <= 215.0 and data != null and data.id != &"simo_hayha":
					# Gentle combo-link micro step-in prevents pushback from making 2nd/3rd combo hits whiff!
					lunge = maxf(lunge, clampf((opp_dist - 76.0) * 3.8, 120.0, 310.0))
				if lunge > 0.0 and opp_ahead:
					# Hard anti-overshoot brake: fast advancing skills NEVER slide underneath/past an airborne or close target!
					var stop_dist := 74.0
					if opp_dist <= stop_dist:
						lunge = 0.0
					elif opp_dist <= 135.0:
						lunge = minf(lunge, maxf(0.0, (opp_dist - stop_dist) / Balance.DT))
			if not is_zero_approx(lunge):
				# Never override our forward Corner Wall-Kick Vault velocity with backward lunge!
				if not (lunge < 0.0 and not grounded and signf(sim_vel.x) == float(facing)):
					sim_vel.x = float(facing) * lunge
			elif grounded:
				_apply_friction()
			if _phase_frames >= _startup_frames:
				attack_phase = Phase.ACTIVE
				_phase_frames = 0
				var close_opp := opponent != null and absf(opponent.sim_pos.x - sim_pos.x) <= 175.0
				if attack_name != &"back_seize" and (attack_name != &"skill_back" or close_opp or (data != null and data.id == &"nai_khanom_tom")):
					_face_opponent()
				hitbox.facing = facing
				var is_wojtek_resupply := (data != null and data.id == &"wojtek" and attack_name == &"skill_low")
				if is_wojtek_resupply:
					# Grant Resupply shells/morale/heal on ACTIVE (fairly interruptible during startup) with no low-launcher hitbox!
					wojtek_shells = mini(WOJTEK_MAX_SHELLS, wojtek_shells + 2)
					_wojtek_morale_frames = 360
					wojtek_shells_changed.emit(self, wojtek_shells, WOJTEK_MAX_SHELLS, true)
					_flash_visual(Color(0.96, 0.74, 0.24))
					if _wojtek_ration_cd <= 0:
						_wojtek_ration_cd = 600
						heal_hp(10.0, "RESUPPLY! +2 SHELLS +10 HP")
					else:
						add_meter(6.0)
						_emit_passive("RESUPPLY! +2 SHELLS", Color(0.96, 0.74, 0.24))
				elif _counter_stance_frames <= 0:
					hitbox.activate()
				# Dive-style W+U+I skills immediately plunge downward onto target on ACTIVE so they never whiff over grounded foes!
				if attack_name == &"skill_air" and not grounded and data != null \
						and not (data.id in [&"simo_hayha", &"magellan", &"genghis_khan", &"sun_tzu", &"zeus", &"susanoo", &"anubis", &"dev_jenny", &"dev_kharl", &"dev_kei", &"dev_hans"]):
					var d_kit: Dictionary = Balance.CHAMPION_KITS.get(data.id, {})
					var dive_v := float(d_kit.get("skill_air_dive", 560.0))
					if data.id in [&"ragnar", &"thor"]:
						dive_v = 780.0
					if dive_v > 0.0:
						sim_vel.y = maxf(sim_vel.y, dive_v)
						if opponent != null:
							var ddx := opponent.sim_pos.x - sim_pos.x
							if absf(ddx) <= 340.0:
								sim_vel.x = clampf(ddx * 2.6, -420.0, 420.0)
				_attack_punch = 1.0 if (attack_name in HEAVY_FAMILY or attack_name == &"ultimate" or Balance.SKILL_COOLDOWNS.has(attack_name) or attack_name == &"forward_seize" or attack_name == &"power_launcher") else 0.55
				_spawn_attack_vfx()
				attack_active_started.emit(self, attack_name)
				if data != null and data.id in [&"crazy_horse", &"jack_the_ripper"] and attack_name == &"skill_forward" and opponent != null:
					# Spirit Cross-Up Dash: phases cleanly behind the opponent (or tight in front if cornered!) so it NEVER whiffs into walls!
					var dist_x := absf(opponent.sim_pos.x - sim_pos.x)
					var max_blink := 540.0 if data.id == &"jack_the_ripper" else 340.0
					if dist_x <= max_blink:
						var old_dir := float(facing)
						var behind_x := clampf(opponent.sim_pos.x + old_dir * 84.0, _min_x(), _max_x())
						if absf(behind_x - opponent.sim_pos.x) < 28.0:
							sim_pos.x = clampf(opponent.sim_pos.x - old_dir * 72.0, _min_x(), _max_x())
						else:
							sim_pos.x = behind_x
						_face_opponent()
						hitbox.facing = facing
						sim_vel.x = float(facing) * 260.0
						move_executed.emit(self, "CROSS-UP!")
				if attack_name == &"skill_air" and not grounded:
					if data != null and data.id == &"ragnar":
						sim_vel = Vector2(float(facing) * 180.0, 860.0)
					elif data != null and data.id == &"wojtek":
						# Cannonball Drop: 1.5x bear plummet after 4f apex stall!
						sim_vel = Vector2(float(facing) * 280.0, 960.0)
					elif data != null and data.id == &"lapu_lapu":
						# Diving Cross-Up: fast angled leap across the opponent!
						sim_vel = Vector2(float(facing) * 380.0, 380.0)
					else:
						var akit: Dictionary = Balance.CHAMPION_KITS.get(data.id, {})
						var adive: float = float(akit.get("skill_air_dive", info.get("dive_speed", 0.0)))
						if adive > 0.0:
							sim_vel.y = maxf(sim_vel.y, minf(adive * 0.68, 360.0))
				if attack_name == &"ultimate":
					if data.weapon == &"thunderbolt":
						_play(&"thunder")
					elif data.weapon == &"rifle":
						_play(&"rifle")
		Phase.ACTIVE:
			if data != null and data.id == &"musashi" and attack_name == &"skill_back" and _phase_frames == 14 and not hitbox.active:
				_counter_stance_frames = 0
				_counter_stance_kind = &""
				sim_vel.x = float(facing) * 380.0
				hitbox.length = maxf(hitbox.length, 168.0)
				hitbox.activate()
				if effects_layer != null:
					CombatVfx.spawn_slash_arc(effects_layer, sim_pos + Vector2(float(facing) * 48.0, -98.0), facing, Color(0.88, 0.95, 1.0), 152.0, -1.45, 1.4, 22.0, 0.22)
				_play_hit(&"hit_slash_heavy", 1.16, 0.5)
			elif data != null and data.id == &"sun_tzu" and attack_name == &"skill_back" and _phase_frames == 18 and not hitbox.active:
				_counter_stance_frames = 0
				_counter_stance_kind = &""
				sim_vel.x = float(facing) * 320.0
				hitbox.length = maxf(hitbox.length, 186.0)
				hitbox.facing = facing
				hitbox.activate()
				if effects_layer != null:
					CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 44.0, -96.0), Color(0.28, 0.96, 0.66), 152.0, 0.22, 1.0, 8.0)
				_play_hit(&"hit_light", 1.18, 0.5)
			elif data != null and data.id == &"leonidas" and attack_name == &"skill_back" and _phase_frames == 14 and not hitbox.active:
				_counter_stance_frames = 0
				_counter_stance_kind = &""
				sim_vel.x = float(facing) * 240.0
				hitbox.length = maxf(hitbox.length, 165.0)
				hitbox.facing = facing
				hitbox.activate()
				if effects_layer != null:
					CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 42.0, -96.0), Color(1.0, 0.78, 0.22), 140.0, 0.22, 1.0, 8.0)
				_play_hit(&"shield_block", 1.12, 0.5)

			if attack_name == &"ultimate":
				_step_ultimate_choreography()
			else:
				# Prevent fast advancing skills from carrying residual momentum past a close/airborne target during ACTIVE!
				if opponent != null and Balance.SKILL_COOLDOWNS.has(attack_name) \
						and not (data != null and data.id in [&"crazy_horse", &"jack_the_ripper"] and attack_name == &"skill_forward"):
					var act_dx := opponent.sim_pos.x - sim_pos.x
					if signf(act_dx) == float(facing) and sim_vel.x * float(facing) > 120.0:
						var act_dist := absf(act_dx)
						if act_dist <= 58.0:
							sim_vel.x = 0.0
						elif act_dist <= 78.0:
							sim_vel.x = float(facing) * 120.0
				if grounded:
					_apply_friction()
			if _phase_frames >= _active_frames:
				attack_phase = Phase.RECOVERY
				_phase_frames = 0
				armor_active = false
				hitbox.deactivate()
		Phase.RECOVERY:
			if combo_cancel_frames > 0:
				combo_cancel_frames -= 1
			if grounded:
				_apply_friction()
			# Smooth Resupply exit: once Wojtek finishes his vodka swig + salute (ACTIVE done),
			# ANY movement/jump/block/attack input cancels cleanly out of recovery with zero dead-input pause!
			var early_resupply_cancel := (data != null and data.id == &"wojtek" and attack_name == &"skill_low" \
				and input_enabled and (pressed != 0 or (bits & (InputSource.LEFT | InputSource.RIGHT | InputSource.UP)) != 0 \
				or buffered_attack != &"" or buffered_dash_dir != 0 or buffered_jump_frames > 0))
			if early_resupply_cancel or _phase_frames >= _recovery_frames:
				_cancel_attack()
				hurtbox.set_crouching(false)
				state_machine.change(StateMachine.State.IDLE if grounded else StateMachine.State.JUMP)
				if grounded:
					_face_opponent()
				if early_resupply_cancel and grounded:
					_process_free(bits, pressed)
				else:
					_consume_buffered_action_on_free(bits)


## Dynamic multi-beat movement choreography during every champion's Ultimate
## so NO champion stands stiffly in place while unleashing their Super!
func _step_ultimate_choreography() -> void:
	if _kei_finisher_attack:
		# Kei's nuke has no movement: stay put (the old fallthrough ran Nai's forward blitz + hop).
		if grounded:
			_apply_friction()
		return
	var dir := float(facing)
	var f := _phase_frames
	match data.id:
		&"dev_hans":
			# Hans stays planted in his Olympia spotlight — never slides toward the opponent!
			sim_vel.x = 0.0
			if grounded:
				_apply_friction()
		&"zeus":
			# Soars into the sky, hovers crackling with lightning while bolts rain down, then meteor-slams!
			if f == 1:
				sim_vel = Vector2(-dir * 120.0, -560.0)
				grounded = false
			elif f >= 4 and f <= 16:
				sim_vel.y = -Balance.GRAVITY * Balance.DT # mid-air god hover!
				sim_vel.x = move_toward(sim_vel.x, 0.0, 1200.0 * Balance.DT)
			elif f == 17:
				sim_vel = Vector2(dir * 260.0, 760.0)
		&"simo_hayha":
			# Tactical arctic backflip to create maximum sniper range -> braced recoil slide!
			if f == 1:
				sim_vel = Vector2(-dir * 620.0, -340.0)
				grounded = false
				if effects_layer != null:
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 12)
			elif f == 12:
				sim_vel.x = -dir * 340.0
			elif grounded:
				_apply_friction()
		&"julius_caesar":
			# Advancing imperial command -> forward leap surge -> finishing gladius lunge!
			if f <= 7:
				sim_vel.x = dir * 340.0
			elif f == 9:
				sim_vel = Vector2(dir * 420.0, -290.0)
				grounded = false
			elif f == 17:
				sim_vel.x = dir * 420.0
			elif grounded:
				_apply_friction()
		&"leonidas":
			# Blistering 2-stage armored Spartan charge -> leaping spear slam!
			if f <= 10:
				sim_vel.x = dir * 680.0
			elif f == 11:
				sim_vel = Vector2(dir * 460.0, -420.0)
				grounded = false
			elif f == 18:
				sim_vel = Vector2(dir * 300.0, 720.0)
		&"musashi":
			# Anime shadow flash-dash THROUGH the opponent -> crisscrossing blade cuts!
			if f <= 6:
				sim_vel.x = dir * 880.0
			elif f == 9:
				sim_vel.x = -dir * 460.0
			elif f == 14:
				sim_vel.x = dir * 560.0
			elif grounded:
				_apply_friction()
		&"ragnar":
			# Grounded 2-stage Viking Berserker Charge -> high forward vault -> brutal axe-first meteor slam!
			if f <= 5:
				sim_vel.x = dir * 520.0
			elif f == 6:
				sim_vel = Vector2(dir * 380.0, -520.0)
				grounded = false
			elif f == 15:
				sim_vel = Vector2(dir * 200.0, 920.0)
			elif grounded:
				_apply_friction()
		&"lapu_lapu":
			# Whirling advancing typhoon leap & second cyclone lunge!
			if f == 1:
				sim_vel = Vector2(dir * 540.0, -300.0)
				grounded = false
			elif f == 12:
				sim_vel.x = dir * 580.0
			elif grounded:
				_apply_friction()
		&"thor":
			# Mighty Thunder-God leap skyward hurling Mjolnir -> meteor hammer slam!
			if f == 1:
				sim_vel = Vector2(dir * 380.0, -560.0)
				grounded = false
			elif f == 15:
				sim_vel = Vector2(dir * 320.0, 820.0)
		&"susanoo":
			# Blistering storm-flash dash -> whirling gale ascent -> finishing tempest cleave!
			if f <= 7:
				sim_vel.x = dir * 760.0
			elif f == 9:
				sim_vel = Vector2(dir * 340.0, -440.0)
				grounded = false
			elif f == 18:
				sim_vel = Vector2(dir * 420.0, 620.0)
		&"anubis":
			# Eerie Underworld levitation channeling Scales of Ma'at -> phantom phase lunge!
			if f == 1:
				sim_vel = Vector2(-dir * 160.0, -480.0)
				grounded = false
			elif f >= 4 and f <= 14:
				sim_vel.y = -Balance.GRAVITY * Balance.DT # spectral hover!
				sim_vel.x = move_toward(sim_vel.x, 0.0, 1200.0 * Balance.DT)
			elif f == 15:
				sim_vel = Vector2(dir * 580.0, 480.0)
		&"magellan":
			if f == 1:
				sim_vel.x = -dir * 320.0
			elif f == 10:
				sim_vel.x = dir * 560.0
			elif grounded:
				_apply_friction()
		&"genghis_khan":
			if f <= 8:
				sim_vel.x = dir * 680.0
			elif f == 10:
				sim_vel = Vector2(dir * 420.0, -380.0)
				grounded = false
			elif grounded:
				_apply_friction()
		&"sun_tzu":
			if f <= 5:
				sim_vel.x = dir * 420.0
			elif f == 10:
				sim_vel.x = -dir * 260.0
			elif f == 15:
				sim_vel.x = dir * 580.0
			elif grounded:
				_apply_friction()
		&"jack_the_ripper":
			if f <= 5:
				sim_vel.x = dir * 880.0
			elif f == 8:
				sim_vel.x = -dir * 520.0
			elif f == 13:
				sim_vel.x = dir * 740.0
			elif grounded:
				_apply_friction()
		&"joan_of_arc":
			if f <= 7:
				sim_vel.x = dir * 560.0
			elif f == 9:
				sim_vel = Vector2(dir * 380.0, -440.0)
				grounded = false
			elif f == 16:
				sim_vel = Vector2(dir * 320.0, 740.0)
		&"wojtek":
			# Monte Cassino Barrage: short planted step-in -> crisp Polish Salute (matches ballistic shell drop!)
			if f <= 4:
				sim_vel.x = dir * 160.0
			elif grounded:
				_apply_friction()
		&"poseidon":
			if f == 1:
				sim_vel = Vector2(dir * 340.0, -480.0)
				grounded = false
			elif f == 13:
				sim_vel = Vector2(dir * 420.0, 820.0)
		&"dev_king":
			# Knockout Dempsey Barrage: blistering bob-and-weave forward flurry -> launching uppercut!
			if f == 1 or f == 6 or f == 11:
				sim_vel.x = dir * 640.0
			elif f == 16:
				sim_vel = Vector2(dir * 420.0, -340.0)
				grounded = false
			elif grounded:
				_apply_friction()
		&"dev_kharl":
			# Dual-Paddle Inferno Barrage: planted spare-paddle draw (f1-6) -> rhythmic volley footwork (f7-18) -> Match-Point X-Smash lunge (f19)!
			if f <= 6:
				sim_vel.x = 0.0
				if grounded:
					_apply_friction()
			elif f == 7 or f == 11 or f == 15:
				sim_vel.x = dir * 150.0
			elif f == 19:
				sim_vel.x = dir * 380.0
			elif grounded:
				_apply_friction()
		&"dev_jenny":
			# Skyfall Shuttle Storm: skyward feather-hop (f1-5) -> high-altitude hover during 6-shot barrage (f6-17) -> Grand Slam dive smash (f18+)!
			if f == 1:
				sim_vel = Vector2(-dir * 120.0, -560.0)
				grounded = false
			elif f >= 6 and f <= 17:
				sim_vel.y = -Balance.GRAVITY * 0.85 * Balance.DT
				sim_vel.x = move_toward(sim_vel.x, 0.0, 1400.0 * Balance.DT)
			elif f == 18:
				sim_vel = Vector2(dir * 520.0, 740.0)
			elif grounded:
				_apply_friction()
		&"crazy_horse":
			# Warrior's Charge: blazing low Plains sprint burst -> soaring war-club uppercut -> meteor slam!
			if f <= 8:
				sim_vel.x = dir * 740.0
			elif f == 9:
				sim_vel = Vector2(dir * 420.0, -540.0)
				grounded = false
			elif f == 17:
				sim_vel = Vector2(dir * 260.0, 860.0)
			elif grounded:
				_apply_friction()
		_:
			# Nai Khanom Tom: relentless 3-beat advancing blitz -> soaring Flying Tiger-Knee!
			if f == 1 or f == 7 or f == 13:
				sim_vel.x = dir * 560.0
			elif f == 18:
				sim_vel = Vector2(dir * 380.0, -520.0)
				grounded = false
			elif grounded:
				_apply_friction()


func _cancel_attack() -> void:
	_kei_finisher_attack = false
	attack_name = &""
	attack_phase = Phase.NONE
	_phase_frames = 0
	combo_cancel_ready = false
	combo_hit_landed = false
	combo_cancel_frames = 0
	_jab_chain_used = false
	is_spam_unsafe = false
	armor_active = false
	clash_super_armor = false
	hans_armor_hits = 0
	hans_pose_invuln_frames = 0
	hans_pose_hold_frames = 0
	hitbox.deactivate()


# --- Symmetrical Hit / Parry / Seize Resolution (called by Match) ----------

func _move_allows_otg(move_name: StringName, move_height: StringName, _attack_rect: Rect2) -> bool:
	if hitbox.is_grab:
		return false
	if move_height == &"low":
		return true
	return move_name in [&"crouch_light", &"crouch_heavy", &"crouch_seize", &"skill_low", &"skill_ground", &"skill_neutral", &"skill_forward", &"skill_back", &"skill_air", &"ultimate"]


func evaluate_hitbox_against(defender: Fighter) -> StringName:
	if not hitbox.active or hitbox.has_hit:
		return &""
	var attack_rect := hitbox.get_rect(sim_pos)
	var can_otg := _move_allows_otg(hitbox.attack_name, hitbox.height, attack_rect)
	if defender == null or not defender.can_be_hit(can_otg):
		return &""
	# Monster Kei's giant claw box covers floor-to-above-head, so the high/low height gates don't apply to it.
	var def_in_combo := defender.state_machine.state in [StateMachine.State.HITSTUN, StateMachine.State.PARRIED, StateMachine.State.KNOCKDOWN]
	if not hitbox.monster_hand_mode:
		if hitbox.height == &"high" and defender.is_crouching():
			return &""
		# Low strikes/skills only get hopped by genuine jumps (28px+ off floor) and NEVER whiff on comboed foes!
		if hitbox.height == &"low" and defender.is_airborne() and defender.sim_pos.y < Balance.FLOOR_Y - 28.0 and not def_in_combo:
			return &""
		var grab_air_cap := 58.0 if def_in_combo else 22.0
		if hitbox.height == &"grab" and hitbox.attack_name != &"grab_air" and defender.is_airborne() and defender.sim_pos.y < Balance.FLOOR_Y - grab_air_cap:
			return &""
	var defend_rect := defender.hurtbox.get_rect(defender.sim_pos)
	# Combo-juggle & close-skill hit forgiveness so skills and grab follow-ups connect reliably when visually overlapping!
	if def_in_combo:
		if hitbox.is_grab:
			attack_rect = Rect2(
				attack_rect.position.x - 8.0,
				attack_rect.position.y - 12.0,
				attack_rect.size.x + 16.0,
				attack_rect.size.y + 18.0
			)
		elif Balance.SKILL_COOLDOWNS.has(hitbox.attack_name) or hitbox.attack_name == &"ultimate":
			attack_rect = Rect2(
				attack_rect.position.x - 12.0,
				attack_rect.position.y - 36.0,
				attack_rect.size.x + 24.0,
				attack_rect.size.y + 44.0
			)
		else:
			# Tight sprite-accurate juggle forgiveness (no more Bluetooth hits!)
			attack_rect = Rect2(
				attack_rect.position.x - 8.0,
				attack_rect.position.y - 18.0,
				attack_rect.size.x + 16.0,
				attack_rect.size.y + 24.0
			)
	elif not hitbox.is_grab and Balance.SKILL_COOLDOWNS.has(hitbox.attack_name):
		attack_rect = Rect2(
			attack_rect.position.x,
			attack_rect.position.y - 6.0,
			attack_rect.size.x,
			attack_rect.size.y + 12.0
		)
	if not attack_rect.intersects(defend_rect):
		return &""
	if hitbox.is_grab:
		if defender._blockstun_frames > 0 or defender.throw_invuln_frames > 0:
			return &""
		return &"grab"
	if hitbox.parriable and defender.is_in_parry_window(hitbox.height):
		return &"parry"
	if defender.blocks_attack_height(hitbox.height):
		return &"block"
	return &"hit"


func consume_hitbox_hit() -> void:
	hitbox.has_hit = true


func receive_parry_stagger(defender: Fighter) -> void:
	var away := 1.0 if sim_pos.x >= defender.sim_pos.x else -1.0
	_cancel_attack()
	_clear_chord()
	_clear_parry_hold()
	hurtbox.set_crouching(false)
	_stun_frames = Balance.PARRY_STAGGER_FRAMES
	sim_vel.x = away * Balance.PARRY_PUSHBACK
	state_machine.force(StateMachine.State.PARRIED)
	_flash_visual(Color(1.0, 0.88, 0.3))


func receive_parry_success(attacker: Fighter) -> void:
	match_parries += 1
	parry_succeeded_this_hold = true
	parry_window_frames = 0
	parry_cooldown_frames = 0
	guard_health = minf(guard_max, guard_health + 18.0)
	guard_changed.emit(self, guard_health, guard_max)
	last_tap_dir = 0
	last_tap_frames = 0
	buffered_dash_dir = 0
	buffered_dash_frames = 0
	block_lockout_frames = 0
	_stun_frames = Balance.PARRY_SUCCESS_ANIM_FRAMES
	sim_vel.x = 0.0
	state_machine.force(StateMachine.State.PARRY)
	var parry_meter := Balance.METER_GAIN_PARRY * (1.40 if data.id == &"leonidas" else 1.0)
	add_meter(parry_meter)
	if data.id == &"leonidas":
		_riposte_frames = 96
	_flash_visual(Color(1.0, 0.9, 0.3))
	_spawn_spark(attacker, attacker.hitbox.attack_name, false, true)
	if effects_layer != null:
		var parry_pt := sim_pos + Vector2(float(facing) * 42.0, -105.0)
		CombatVfx.spawn_impact_frame(effects_layer, parry_pt, Color(1.0, 0.88, 0.30), 0.065)
		CombatVfx.spawn_shockwave_ring(effects_layer, parry_pt, Color(1.0, 0.92, 0.3), 135.0, 0.28, 1.0, 9.0)
		CombatVfx.spawn_radial_burst(effects_layer, parry_pt, Color(1.0, 0.92, 0.35), 14, 380.0, 0.30)
	_play_hit(&"parry_clang", 1.0, 0.5)
	_play_attack_voice(false)
	parry_landed.emit(self, attacker)


## Crisp Projectile Just-Guard: 0 chip, +8% meter, guard refill, and minimal recovery (never teleports/staggers a full-screen zoner).
func receive_projectile_parry(attacker: Fighter, proj: Projectile) -> int:
	match_parries += 1
	parry_succeeded_this_hold = true
	parry_window_frames = 0
	parry_cooldown_frames = 0
	guard_health = minf(guard_max, guard_health + 12.0)
	guard_changed.emit(self, guard_health, guard_max)
	_blockstun_frames = 0
	_stun_frames = 4
	sim_vel.x = -float(facing) * 75.0
	state_machine.force(StateMachine.State.PARRY)
	add_meter(8.0 * (1.40 if data.id == &"leonidas" else 1.0))
	if data.id in [&"leonidas", &"joan_of_arc"]:
		_riposte_frames = 96
	_flash_visual(Color(0.55, 0.95, 1.0))
	_spawn_spark(attacker, proj.move_name, false, true)
	if effects_layer != null:
		var parry_pt := sim_pos + Vector2(float(facing) * 38.0, -104.0)
		CombatVfx.spawn_shockwave_ring(effects_layer, parry_pt, Color(0.55, 0.95, 1.0), 115.0, 0.22, 1.0, 8.0)
	_play_hit(&"parry_clang", 1.18, 0.0)
	parry_landed.emit(self, attacker)
	return 5


func start_seize_lock(defender: Fighter) -> void:
	active_grab_move = attack_name if attack_name != &"" else &"seize"
	var was_air_grab := (active_grab_move == &"grab_air" or active_grab_move == &"jump_seize" or not grounded or sim_pos.y < Balance.FLOOR_Y - 12.0)
	if active_grab_move != &"seize":
		var gcd := int(Balance.ATTACKS.get(active_grab_move, {}).get("move_cooldown", 80))
		move_cooldowns[active_grab_move] = maxi(int(move_cooldowns.get(active_grab_move, 0)), gcd)
		for other_g in [&"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"grab_air"]:
			if other_g != active_grab_move:
				move_cooldowns[other_g] = maxi(int(move_cooldowns.get(other_g, 0)), 42)
	_cancel_attack()
	_clear_chord()
	_clear_parry_hold()
	_seize_total_frames = 26 if active_grab_move != &"seize" else 16
	seize_frames = _seize_total_frames
	_seize_beat_dmg_dealt = 0.0
	_grab_anim_override = &"seize_throw"
	_grab_visual_rot = 0.0
	_grab_visual_offset = Vector2.ZERO
	_grab_started_airborne = was_air_grab
	_air_grab_snatch_frames = AIR_GRAB_SNATCH_FRAMES if was_air_grab else 0
	sim_vel = Vector2.ZERO
	if was_air_grab:
		# Mid-air grab connect: suspend BOTH fighters in mid-air cleanly for 5 snatch frames before scripted slam/release!
		sim_pos.y = minf(sim_pos.y, Balance.FLOOR_Y - 96.0)
		grounded = false
	else:
		# Ground grab connect: anchor attacker firmly to the floor while driving defender along scripted throw arc!
		sim_pos.y = Balance.FLOOR_Y
		grounded = true
	state_machine.force(StateMachine.State.SEIZE_THROW)
	defender.enter_grabbed(self)
	if was_air_grab:
		defender.sim_pos = Vector2(clampf(sim_pos.x + float(facing) * 68.0, defender._min_x(), defender._max_x()), sim_pos.y - 8.0)
		defender.grounded = false
		defender.sim_vel = Vector2.ZERO
	_play_hit(&"seize_grab")
	_play_attack_voice(true)
	var grab_callout := ""
	if active_grab_move == &"grab_ground":
		if data != null and Balance.CHAMPION_GRABS.has(data.id):
			grab_callout = String(Balance.CHAMPION_GRABS[data.id][0]) + "!"
		else:
			grab_callout = "SIGNATURE GRAB!"
	elif active_grab_move != &"seize":
		var dinfo: Dictionary = GrappleCatalog.get_grab(data.id if data != null else &"", active_grab_move)
		if not dinfo.is_empty():
			grab_callout = String(dinfo["name"]) + "!"
	if grab_callout != "":
		move_executed.emit(self, grab_callout)
	seize_started.emit(self, defender)


func enter_grabbed(attacker: Fighter) -> void:
	_cancel_attack()
	_clear_chord()
	_clear_parry_hold()
	_simo_cancel_reload()
	if kharl_chain_active:
		_end_kharl_chain(false)
	hurtbox.set_crouching(false)
	sim_vel = Vector2.ZERO
	facing = -attacker.facing
	state_machine.force(StateMachine.State.GRABBED)


static func resolve_seize_tech(attacker: Fighter, defender: Fighter) -> void:
	var away_def := 1.0 if defender.sim_pos.x >= attacker.sim_pos.x else -1.0
	attacker._cancel_attack()
	defender._cancel_attack()
	attacker._clear_chord()
	defender._clear_chord()
	attacker._clear_parry_hold()
	defender._clear_parry_hold()
	attacker.seize_frames = 0
	attacker._grab_started_airborne = false
	attacker._air_grab_snatch_frames = 0
	attacker._grab_visual_rot = 0.0
	attacker._grab_visual_offset = Vector2.ZERO
	defender._grab_visual_rot = 0.0
	defender._grab_visual_offset = Vector2.ZERO
	attacker._stun_frames = Balance.SEIZE_TECH_RECOVERY_FRAMES
	defender._stun_frames = Balance.SEIZE_TECH_RECOVERY_FRAMES
	attacker.throw_invuln_frames = maxi(attacker.throw_invuln_frames, 8)
	defender.throw_invuln_frames = maxi(defender.throw_invuln_frames, 8)
	attacker.evade_invuln_frames = maxi(attacker.evade_invuln_frames, 8)
	defender.evade_invuln_frames = maxi(defender.evade_invuln_frames, 8)
	attacker.sim_vel = Vector2(-away_def * Balance.SEIZE_TECH_PUSHBACK, 0.0)
	defender.sim_vel = Vector2(away_def * Balance.SEIZE_TECH_PUSHBACK, 0.0)
	attacker.state_machine.force(StateMachine.State.PARRY)
	defender.state_machine.force(StateMachine.State.PARRY)
	attacker._flash_visual(Color(0.6, 0.9, 1.0))
	defender._flash_visual(Color(0.6, 0.9, 1.0))
	defender._spawn_spark(attacker, &"seize", true, false)
	defender._play(&"block")
	attacker.seize_teched.emit(attacker, defender)


func receive_seize_beat_damage(attacker: Fighter, damage: float, sim_frame: int) -> void:
	combo_taken = maxi(combo_taken + 1, 1)
	health = maxf(health - damage, 1.0)
	attacker._seize_beat_dmg_dealt += damage
	attacker.register_hit_dealt(damage, 0.0, sim_frame)
	add_meter(damage * Balance.METER_PER_DAMAGE_TAKEN)
	_spawn_spark(attacker, &"light", false, false)
	_flash_visual(Color(1.0, 0.92, 0.72))
	_play_hit(&"hit_heavy", 1.04, 0.3)
	health_changed.emit(self, health)
	hit_landed.emit(attacker, self, damage, false, &"seize", false, combo_taken)


func receive_seize_throw_damage(attacker: Fighter, damage: float, meter_gain: float, sim_frame: int) -> void:
	var away := 1.0 if sim_pos.x >= attacker.sim_pos.x else -1.0
	combo_taken = maxi(combo_taken + 1, 1)
	_throw_started_combo = true
	health = maxf(health - damage, 0.0)
	attacker.register_hit_dealt(damage, meter_gain, sim_frame)
	add_meter(damage * Balance.METER_PER_DAMAGE_TAKEN)
	_spawn_spark(attacker, &"seize", false, false)
	_flash_visual()
	_knock_down(away)
	_play_hit(&"hit_blunt_heavy", 0.94, 0.5)
	_play_hurt_voice(true)
	health_changed.emit(self, health)
	hit_landed.emit(attacker, self, damage, false, attacker.active_grab_move, false, combo_taken)


func receive_kei_arena_nuke(attacker: Fighter, damage: float, sim_frame: int) -> void:
	if kei_transform_frames > 0 and data != null and data.id == &"dev_kei":
		return  # mid-transformation Kei can't be touched, not even by an arena-wide nuke
	var away := 1.0 if sim_pos.x >= attacker.sim_pos.x else -1.0
	var is_blocking := blocks_attack_height(&"mid")
	var final_dmg := damage * (0.40 if is_blocking else 1.0)
	_cancel_attack()
	_clear_chord()
	_clear_parry_hold()
	_simo_cancel_reload()
	if kharl_chain_active:
		_end_kharl_chain(false)
	hurtbox.set_crouching(false)
	ultimate_interrupted.emit(self)
	health = maxf(health - final_dmg, 0.0)
	attacker.register_hit_dealt(final_dmg, 0.0, sim_frame)
	add_meter(final_dmg * Balance.METER_PER_DAMAGE_TAKEN)
	_spawn_spark(attacker, &"ultimate", false, true)
	_flash_visual()
	_knock_down(away)
	if health > 0.0:
		sim_vel = Vector2(away * 560.0, -1060.0)
		grounded = false
	_play_hit(&"hit_blunt_heavy", 0.82, 2.5)
	_play_hurt_voice(true)
	health_changed.emit(self, health)
	hit_landed.emit(attacker, self, final_dmg, false, &"ultimate", true, 1)


func _reduce_skill_cooldowns(frames: int) -> void:
	var changed := false
	for k in skill_cooldowns:
		var cur: int = int(skill_cooldowns[k])
		if cur > 0:
			skill_cooldowns[k] = maxi(0, cur - frames)
			changed = true
	if changed:
		cooldowns_changed.emit(self, skill_cooldowns.duplicate())


func _is_part3a_guard_crush(atk: Fighter, move: StringName) -> bool:
	if atk == null or atk.data == null:
		return false
	return (atk.data.id in [&"julius_caesar", &"sun_tzu", &"poseidon", &"thor", &"anubis"] and move == &"skill_forward") or (atk.data.id == &"ragnar" and move == &"skill_ground")


func _is_part3a_wall_bounce(atk: Fighter, move: StringName) -> bool:
	if atk == null or atk.data == null:
		return false
	return move == &"skill_forward" and atk.data.id in [&"leonidas", &"musashi", &"nai_khanom_tom", &"genghis_khan", &"joan_of_arc", &"zeus", &"susanoo", &"wojtek", &"dev_king"]


func _is_part3a_ground_bounce(atk: Fighter, move: StringName) -> bool:
	if atk == null or atk.data == null:
		return false
	return move == &"skill_air" and atk.data.id in [&"julius_caesar", &"ragnar", &"crazy_horse", &"sun_tzu", &"joan_of_arc", &"poseidon", &"zeus", &"thor", &"susanoo", &"wojtek", &"dev_king"]


func can_reflect_projectile() -> bool:
	return _counter_stance_frames > 0 and (_counter_stance_kind == &"leonidas_shield" or _counter_stance_kind == &"suntzu_fort") and health > 0.0


func trigger_shield_reflect(proj: Projectile) -> void:
	var kind := _counter_stance_kind
	_counter_stance_frames = 0
	_counter_stance_kind = &""
	_cancel_attack()
	state_machine.force(StateMachine.State.IDLE)
	evade_invuln_frames = maxi(evade_invuln_frames, 16)
	_riposte_frames = 120
	if kind == &"suntzu_fort":
		add_meter(15.0)
		_reduce_skill_cooldowns(45)
		_flash_visual(Color(0.32, 0.96, 0.68))
		move_executed.emit(self, "EMPTY FORT REDIRECT!")
		AudioManager.play_sfx(&"parry_clang", 2.0, 1.18)
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(0.28, 0.96, 0.66), 192.0, 0.26, 1.0, 10.0)
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(0.48, 1.0, 0.78), 16, 480.0, 0.24)
	else:
		add_meter(14.0)
		heal_hp(4.0, "SPARTAN PHALANX!")
		_flash_visual(Color(1.0, 0.82, 0.26))
		move_executed.emit(self, "SHIELD REFLECT!")
		AudioManager.play_sfx(&"parry_clang", 2.0, 1.08)
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(1.0, 0.78, 0.22), 190.0, 0.26, 1.0, 11.0)
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(1.0, 0.86, 0.34), 16, 480.0, 0.24)
	if proj != null:
		proj.owner_fighter = self
		proj.triggers_kharl_chain = false
		proj.reverse_visual(facing)
		var spd := maxf(absf(proj.sim_vel.x), 880.0 if kind == &"suntzu_fort" else 840.0)
		proj.sim_vel = Vector2(float(facing) * spd, -proj.sim_vel.y * 0.45)
		proj.sim_pos.x += float(facing) * 40.0
		proj.life_frames = maxi(proj.life_frames, 74)
		proj.hits_left = maxi(proj.hits_left, 1)
		proj.hit_cooldown = 0
		proj.damage = maxf(proj.damage * 1.25, 13.0 if kind == &"suntzu_fort" else 12.0)
		proj.trail_color = Color(0.28, 0.96, 0.66) if kind == &"suntzu_fort" else Color(1.0, 0.78, 0.24)
		if kind == &"suntzu_fort":
			proj.pierces_projectiles = true


func _try_trigger_counter_stance(attacker: Fighter, is_projectile: bool) -> bool:
	if _counter_stance_frames <= 0 or health <= 0.0:
		return false
	if _counter_stance_kind == &"tom_slip" and is_projectile and (attacker == null or absf(attacker.sim_pos.x - sim_pos.x) > 360.0):
		return false
	var kind := _counter_stance_kind
	_counter_stance_frames = 0
	_counter_stance_kind = &""
	_cancel_attack()
	state_machine.force(StateMachine.State.IDLE)
	evade_invuln_frames = maxi(evade_invuln_frames, 18)
	var away := 1.0 if (attacker != null and attacker.sim_pos.x >= sim_pos.x) else -1.0
	if kind == &"leonidas_shield":
		add_meter(14.0)
		_riposte_frames = 120
		heal_hp(4.0, "SPARTAN PHALANX!")
		_flash_visual(Color(1.0, 0.80, 0.24))
		move_executed.emit(self, "SHIELD COUNTER!")
		AudioManager.play_sfx(&"parry_clang", 2.0, 1.06)
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(1.0, 0.76, 0.22), 185.0, 0.26, 1.0, 11.0)
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(1.0, 0.82, 0.30), 16, 460.0, 0.24)
		if attacker != null and (not is_projectile or absf(attacker.sim_pos.x - sim_pos.x) <= 260.0) and attacker.can_be_hit(false):
			attacker.health = maxf(1.0, attacker.health - 11.0)
			attacker.health_changed.emit(attacker, attacker.health)
			attacker._cancel_attack()
			attacker.hurtbox.set_crouching(false)
			attacker.ultimate_interrupted.emit(attacker)
			attacker._stun_frames = 28
			attacker.state_machine.force(StateMachine.State.PARRIED)
			attacker.sim_vel.x = away * 320.0
			attacker._flash_visual(Color(1.0, 0.78, 0.24))
		return true
	elif kind == &"musashi_water":
		add_meter(16.0)
		_reduce_skill_cooldowns(45)
		_flash_visual(Color(0.86, 0.94, 1.0))
		move_executed.emit(self, "WATER COUNTER!")
		AudioManager.play_sfx(&"parry_clang", 2.0, 1.24)
		_play_hit(&"hit_slash_heavy", 1.18, 1.0)
		if effects_layer != null:
			CombatVfx.spawn_slash_arc(effects_layer, sim_pos + Vector2(float(facing) * 44.0, -100.0), facing, Color(0.88, 0.95, 1.0), 156.0, -1.5, 1.45, 22.0, 0.24)
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 36.0, -100.0), Color(0.82, 0.92, 1.0), 175.0, 0.24, 1.0, 9.0)
		if attacker != null and (not is_projectile or absf(attacker.sim_pos.x - sim_pos.x) <= 220.0) and attacker.can_be_hit(false):
			# Blink cleanly into point-blank iaido range so Water Counter-Cut NEVER whiffs against spears/long weapons!
			sim_pos.x = clampf(attacker.sim_pos.x - away * 78.0, _min_x(), _max_x())
			_face_opponent()
			attacker.health = maxf(1.0, attacker.health - 14.0)
			attacker.health_changed.emit(attacker, attacker.health)
			attacker._cancel_attack()
			attacker.hurtbox.set_crouching(false)
			attacker.ultimate_interrupted.emit(attacker)
			attacker._stun_frames = 34
			attacker.state_machine.force(StateMachine.State.PARRIED)
			attacker.sim_vel.x = away * 70.0
			attacker._flash_visual(Color(0.86, 0.94, 1.0))
			move_executed.emit(self, "CRUMPLE STUN!")
		return true
	elif kind == &"suntzu_fort":
		add_meter(15.0)
		_riposte_frames = 120
		_reduce_skill_cooldowns(45)
		_flash_visual(Color(0.32, 0.96, 0.68))
		move_executed.emit(self, "EMPTY FORT COUNTER!")
		AudioManager.play_sfx(&"parry_clang", 2.0, 1.18)
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(0.28, 0.96, 0.66), 185.0, 0.24, 1.0, 10.0)
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(float(facing) * 34.0, -98.0), Color(0.48, 1.0, 0.78), 16, 460.0, 0.24)
		if attacker != null and (not is_projectile or absf(attacker.sim_pos.x - sim_pos.x) <= 280.0) and attacker.can_be_hit(false):
			if not is_projectile and absf(attacker.sim_pos.x - sim_pos.x) > 84.0:
				# Tactical glide step-in so Empty Fort melee counter always leaves Sun Tzu in clean punish range!
				sim_pos.x = clampf(attacker.sim_pos.x - away * 82.0, _min_x(), _max_x())
				_face_opponent()
			attacker.health = maxf(1.0, attacker.health - 14.0)
			attacker.health_changed.emit(attacker, attacker.health)
			attacker._cancel_attack()
			attacker.hurtbox.set_crouching(false)
			attacker.ultimate_interrupted.emit(attacker)
			attacker._stun_frames = 36
			attacker.state_machine.force(StateMachine.State.PARRIED)
			attacker.sim_vel.x = away * 65.0
			attacker._flash_visual(Color(0.32, 0.96, 0.68))
			move_executed.emit(self, "CRUMPLE STUN!")
		return true
	return false


func _apply_guard_damage(attacker: Fighter, move_name: StringName, is_breaker: bool, is_ult: bool) -> bool:
	var gdmg: float = Balance.GUARD_DMG_LIGHT
	if is_breaker:
		gdmg = Balance.GUARD_DMG_BREAKER
	elif is_ult:
		gdmg = Balance.GUARD_DMG_ULTIMATE
	elif Balance.SKILL_COOLDOWNS.has(move_name):
		gdmg = Balance.GUARD_DMG_SKILL
	elif move_name in HEAVY_FAMILY or move_name in [&"forward_seize", &"crouch_seize", &"jump_seize", &"power_launcher"]:
		gdmg = Balance.GUARD_DMG_HEAVY
	if attacker != null and attacker.data != null and attacker.data.id in [&"thor", &"poseidon"] \
			and (move_name in HEAVY_FAMILY or Balance.SKILL_COOLDOWNS.has(move_name)):
		gdmg *= 1.18
	guard_health = maxf(0.0, guard_health - gdmg)
	_guard_regen_delay = Balance.GUARD_REGEN_DELAY_FRAMES
	if guard_health <= 0.0:
		guard_health = guard_max * 0.65
		guard_changed.emit(self, guard_health, guard_max)
		if attacker != null:
			attacker.match_guard_crushes += 1
		return true
	guard_changed.emit(self, guard_health, guard_max)
	return false


## Returns hitstop frames to apply for crunchy impact feel.
func receive_strike(attacker: Fighter, blocked: bool, sim_frame: int, pre_counter_override: int = -1) -> int:
	var move_name := attacker.hitbox.attack_name
	var raw_damage := attacker.hitbox.damage
	var away := 1.0 if sim_pos.x >= attacker.sim_pos.x else -1.0
	# Only count true Off-The-Ground hits (lying on/near floor), NOT mid-air juggles right after a knockdown hit!
	var was_otg := (not blocked) and (state_machine.state == StateMachine.State.KNOCKDOWN) and (grounded or _kd_landed)
	var was_recovery_punish := (not blocked) and (not was_otg) and state_machine.state == StateMachine.State.ATTACK and attack_phase == Phase.RECOVERY and not is_spam_unsafe
	var was_parried_punish := (not blocked) and (state_machine.state == StateMachine.State.PARRIED)
	var is_counter := (not blocked) and (not was_otg) and (pre_counter_override == 1 if pre_counter_override >= 0 else is_counter_vulnerable())
	var combo_num := 0
	var damage := raw_damage
	var hitstop := attacker.hitbox.hitstop_frames
	if not blocked and move_name != &"ultimate" and not attacker.hitbox.is_grab and _try_trigger_counter_stance(attacker, false):
		return 8
	# KING BOSS PASSIVE — PHANTOM SLIP COUNTER: 32% chance while being comboed (2+ hits) to slip-dodge & blast back!
	if not blocked and move_name != &"ultimate" and not was_otg and grounded and data != null and data.id == &"dev_king" and combo_taken >= 2 and health > 0.0 and sim_rng.randf() < 0.32:
		evade_invuln_frames = maxi(evade_invuln_frames, 16)
		sim_pos.x = clampf(sim_pos.x - away * 44.0, _min_x(), _max_x())
		sim_vel = Vector2(-away * 220.0, 0.0)
		_stun_frames = 0
		state_machine.force(StateMachine.State.IDLE)
		_flash_visual(Color(1.0, 0.22, 0.24))
		_emit_passive("PHANTOM SLIP!", Color(1.0, 0.24, 0.26))
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -104), Color(0.95, 0.18, 0.22), 185.0, 0.24, 1.0, 12.0)
			CombatVfx.spawn_radial_burst(effects_layer, attacker.sim_pos + Vector2(0, -104), Color(1.0, 0.28, 0.22), 18, 460.0, 0.22)
		# Instant counter-punch shockwave staggers the attacker wide open!
		attacker._cancel_attack()
		attacker.hurtbox.set_crouching(false)
		var slip_dmg := minf(10.0, maxf(0.0, attacker.health - 1.0))
		attacker.health = maxf(1.0, attacker.health - 10.0)
		register_hit_dealt(slip_dmg, 0.0, sim_frame)
		attacker.health_changed.emit(attacker, attacker.health)
		attacker._stun_frames = 26
		attacker.state_machine.force(StateMachine.State.HITSTUN)
		attacker.sim_vel.x = -away * 340.0
		AudioManager.play_sfx(&"parry_clang", 2.0, 1.25)
		return 6

	if blocked:
		var chip_mult := attacker.hitbox.chip_ratio
		if attacker.data.id in [&"thor", &"poseidon"] and (move_name in HEAVY_FAMILY or Balance.SKILL_COOLDOWNS.has(move_name)):
			chip_mult *= 1.18 # Stormforged passive: crushing guard chip!
		if data.id == &"leonidas":
			chip_mult *= 0.65 # Spartan Phalanx passive: -35% chip damage taken & Riposte ready!
			_riposte_frames = 96
		elif data.id == &"joan_of_arc":
			chip_mult *= 0.75 # Orleans Banner passive: -25% chip damage taken!
			_riposte_frames = 96
		var guard_mult := float(home_turf_buff.get("guard_mult", 1.0))
		if guard_mult > 1.0:
			chip_mult /= guard_mult
		damage = raw_damage * chip_mult
		attacker.register_chip_dealt(damage, sim_frame)
		attacker.on_hit_confirmed(true) # Enable genuine AAA blockstrings (Light -> Heavy -> Skill on block!)
		attacker.add_meter(Balance.METER_GAIN_BLOCKED_ATTACKER)
		add_meter(Balance.METER_GAIN_BLOCKED_DEFENDER * (1.40 if data.id == &"leonidas" else 1.0) * guard_mult)
		hitstop = maxi(3, hitstop - 1)
	else:
		combo_taken += 1
		combo_num = combo_taken
		if attacker != null:
			attacker.match_max_combo = maxi(attacker.match_max_combo, combo_num)
		if was_recovery_punish:
			punish_landed.emit(attacker, self, &"punish")
		var scale_mult := Balance.combo_scale(combo_num)
		if attacker != null and attacker.data != null and attacker.data.id == &"jack_the_ripper":
			scale_mult = maxf(scale_mult, 0.44)
		if _throw_started_combo:
			scale_mult *= THROW_FOLLOWUP_DAMAGE_SCALE
		if was_otg:
			otg_hits_taken += 1
			scale_mult *= OTG_DAMAGE_SCALE
		if attacker.data != null and attacker.data.id == &"dev_king" and combo_num >= 3:
			scale_mult = maxf(scale_mult, 0.42)
		if is_counter:
			scale_mult *= Balance.COUNTER_DAMAGE_MULT
			hitstop = maxi(hitstop, Balance.HITSTOP_COUNTER)
		var passive_mult := attacker.apply_offensive_passive_mult(move_name, is_counter or was_parried_punish, combo_num, false)
		damage = raw_damage * scale_mult * passive_mult
		attacker.register_hit_dealt(damage, attacker.hitbox.meter_gain, sim_frame)
		attacker.on_hit_confirmed(false)
		attacker.on_passive_hit_landed(move_name, damage, combo_num, false)
		add_meter(damage * Balance.METER_PER_DAMAGE_TAKEN)

	var will_clash_armor := (not blocked) and clash_super_armor and state_machine.state == StateMachine.State.ATTACK and attack_name == &"ultimate"
	var will_heavy_armor := (not blocked) and (not will_clash_armor) and armor_active and move_name != &"ultimate" and not attacker.hitbox.is_grab
	if will_clash_armor:
		damage *= 0.78
	elif will_heavy_armor:
		damage *= 0.55

	health = maxf(health - damage, 0.0)
	_spawn_spark(attacker, move_name, blocked, false, is_counter)
	_flash_visual(Color(1.0, 0.45, 0.2) if is_counter else Color.WHITE)

	var atk_info: Dictionary = Balance.ATTACKS.get(move_name, {})
	if blocked and health > 0.0:
		var is_breaker := bool(atk_info.get("guard_crush", false)) or _is_part3a_guard_crush(attacker, move_name)
		if _apply_guard_damage(attacker, move_name, is_breaker, move_name == &"ultimate"):
			# Guard Gauge shattered! Leaves turtling defender wide open in 38f crumple!
			_cancel_attack()
			_clear_chord()
			_clear_parry_hold()
			_blockstun_frames = 0
			hurtbox.set_crouching(false)
			_stun_frames = 38
			sim_vel.x = away * 80.0
			hitstop = maxi(hitstop, 10)
			state_machine.force(StateMachine.State.PARRIED)
			_flash_visual(Color(1.0, 0.45, 0.15))
			if effects_layer != null:
				CombatVfx.spawn_impact_frame(effects_layer, sim_pos + Vector2(0, -104), Color(0.95, 0.32, 0.16), 0.065)
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -104), Color(1.0, 0.55, 0.22), 165.0, 0.26, 1.0, 9.0)
				CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(0, -104), Color(1.0, 0.65, 0.28), 16, 460.0, 0.26)
			_play_hit(&"hit_guard_crush", 0.96, 1.0)
			_play_hurt_voice(true)
			if attacker.data.id == &"thor":
				attacker.heal_hp(5.0, "STORMFORGED!")
			guard_crushed.emit()
		else:
			var blk_state := StateMachine.State.CROUCH_BLOCK if _holding_down_back else StateMachine.State.BLOCK
			state_machine.force(blk_state)
			hurtbox.set_crouching(_holding_down_back)
			last_tap_dir = 0
			last_tap_frames = 0
			_play_hit(&"shield_block" if data.id in SHIELD_CHAMPIONS else &"block", 1.0, -1.0)
			var blk_push := 340.0 if (attacker.data.id == &"leonidas" and move_name == &"skill_ground") else Balance.BLOCK_PUSHBACK
			sim_vel.x = away * blk_push
			var bstun: int = BLOCKSTUN_LIGHT
			if move_name == &"ultimate":
				bstun = BLOCKSTUN_ULTIMATE
			elif Balance.SKILL_COOLDOWNS.has(move_name):
				bstun = BLOCKSTUN_SKILL
			elif move_name in HEAVY_FAMILY or move_name in [&"forward_seize", &"crouch_seize", &"jump_seize", &"power_launcher"]:
				bstun = BLOCKSTUN_HEAVY
			_blockstun_frames = maxi(_blockstun_frames, bstun)
	elif will_clash_armor and health > 0.0:
		# Ultimate Showdown Super Armor: BOTH Ultimates clash head-on without cancelling each other!
		_flash_visual(Color(1.0, 0.90, 0.42))
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -104), Color(1.0, 0.88, 0.36), 145.0, 0.24, 1.0, 9.0)
		_play(&"hit_special", 1.08)
	elif will_heavy_armor and health > 0.0:
		# Heavy Grappler / Berserker Armor: absorbs hit cleanly without interrupting the command grab!
		if data != null and data.id == &"dev_hans" and hans_armor_hits > 1:
			hans_armor_hits -= 1
		else:
			armor_active = false
			hans_armor_hits = 0
		_flash_visual(Color(1.0, 0.88, 0.34))
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -100), Color(1.0, 0.88, 0.34), 112.0, 0.22, 1.0, 8.0)
		_play_hit(&"shield_block", 0.92, 0.4)
		move_executed.emit(self, "ARMOR!")
	else:
		var was_ult := (state_machine.state == StateMachine.State.ATTACK and attack_name == &"ultimate")
		_cancel_attack()
		_clear_chord()
		_clear_parry_hold()
		_simo_cancel_reload()
		if kharl_chain_active:
			_end_kharl_chain(false)
		hurtbox.set_crouching(false)
		ultimate_interrupted.emit(self)
		if was_ult and effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -105), Color(1.0, 0.32, 0.25), 140.0, 0.26, 1.0, 9.0)
		if is_counter and effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -105), Color(1.0, 0.45, 0.15), 130.0, 0.26, 1.0, 9.0)
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(0, -105), Color(1.0, 0.55, 0.2), 14, 420.0, 0.30)
			if move_name in HEAVY_FAMILY or Balance.SKILL_COOLDOWNS.has(move_name) or move_name == &"power_launcher":
				CombatVfx.spawn_impact_frame(effects_layer, sim_pos + Vector2(0, -105), Color(1.0, 0.45, 0.18), 0.065)
				hitstop = maxi(hitstop, 8)
		# Hype Combo & K.O. Anime Impact Frames!
		# Fires on long combos (hits 5, 8, 11, 14+), big 4+ hit combo enders/spikes, and K.O. finishing blows!
		if effects_layer != null:
			var impact_pt := sim_pos + Vector2(0, -104)
			var is_combo_milestone := (combo_num >= 5 and (combo_num == 5 or combo_num == 8 or combo_num == 11 or combo_num >= 14))
			var is_combo_ender := (combo_num >= 4 and (attacker.hitbox.knockdown or attacker.hitbox.launcher or move_name in HEAVY_FAMILY or Balance.SKILL_COOLDOWNS.has(move_name)))
			if health <= 0.0:
				CombatVfx.spawn_impact_frame(effects_layer, impact_pt, attacker.data.accent_color, 0.095)
				hitstop = maxi(hitstop, 12)
			elif is_combo_milestone:
				CombatVfx.spawn_impact_frame(effects_layer, impact_pt, attacker.data.accent_color, 0.070)
				CombatVfx.spawn_shockwave_ring(effects_layer, impact_pt, attacker.data.accent_color, 170.0, 0.26, 1.0, 10.0)
				hitstop = maxi(hitstop, 9)
			elif is_combo_ender and (attacker.hitbox.knockdown or attacker.hitbox.launcher):
				CombatVfx.spawn_impact_frame(effects_layer, impact_pt, attacker.data.accent_color, 0.075)
				hitstop = maxi(hitstop, 9)
		var near_wall := sim_pos.x <= _min_x() + 95.0 or sim_pos.x >= _max_x() - 95.0
		var do_wall_bounce := health > 0.0 and not was_otg and near_wall and not wall_bounce_used \
			and (bool(atk_info.get("wall_bounce", false)) or _is_part3a_wall_bounce(attacker, move_name)) and combo_num < 6
		if was_otg:
			if health <= 0.0:
				_ko_from_knockdown = true
				state_machine.force(StateMachine.State.KO)
				sim_vel = Vector2(away * 140.0, 0.0)
			elif otg_hits_taken >= OTG_MAX_HITS:
				# Reached 2-hit OTG cap: immediate safe wakeup roll with invulnerability!
				_trigger_otg_safe_wakeup()
			else:
				# OTG Hit #1: crisp responsive ground-pop / low bounce!
				if attacker.hitbox.knockdown and not attacker.hitbox.launcher:
					_kd_landed = false
					_kd_landed_frames = 0
					state_machine.force(StateMachine.State.KNOCKDOWN)
					sim_vel = Vector2(away * 140.0, -340.0)
					grounded = false
				else:
					_stun_frames = 24
					sim_vel = Vector2(away * 135.0, -520.0 if attacker.hitbox.launcher else -380.0)
					grounded = false
					state_machine.force(StateMachine.State.HITSTUN)
			_play_hit(_hit_sound_for(attacker, not (move_name in LIGHT_FAMILY), false), 1.06, 0.4)
			_play_hurt_voice(false)
		elif do_wall_bounce:
			# Tekken-style WALL BOUNCE (1 per combo!): pops defender off the corner wall for a hype follow-up!
			wall_bounce_used = true
			var wall_dir := -1.0 if sim_pos.x <= _min_x() + 95.0 else 1.0
			_stun_frames = 44
			sim_vel = Vector2(-wall_dir * WALL_BOUNCE_VEL.x, WALL_BOUNCE_VEL.y)
			grounded = false
			hitstop = maxi(hitstop, 9)
			state_machine.force(StateMachine.State.HITSTUN)
			if effects_layer != null:
				var wall_pt := Vector2(_min_x() if wall_dir < 0.0 else _max_x(), sim_pos.y - 104.0)
				CombatVfx.spawn_impact_frame(effects_layer, wall_pt, Color(0.98, 0.68, 0.22), 0.065)
				CombatVfx.spawn_shockwave_ring(effects_layer, wall_pt, Color(1.0, 0.72, 0.25), 160.0, 0.24, 0.45, 9.0)
				CombatVfx.spawn_radial_burst(effects_layer, wall_pt, Color(1.0, 0.85, 0.35), 16, 440.0, 0.26)
			_play_hit(&"wall_bounce", 0.96, 0.8)
			_play_hurt_voice(true)
			if attacker.data.id == &"thor":
				attacker.heal_hp(5.0, "STORMFORGED!")
			wall_bounced.emit(self, attacker)
		elif health > 0.0 and not ground_bounce_used and _is_part3a_ground_bounce(attacker, move_name):
			ground_bounce_used = true
			_stun_frames = 42
			sim_vel = Vector2(away * 140.0, -760.0)
			grounded = false
			hitstop = maxi(hitstop, 9)
			state_machine.force(StateMachine.State.HITSTUN)
			if effects_layer != null:
				CombatVfx.spawn_ground_shatter(effects_layer, Vector2(sim_pos.x, Balance.FLOOR_Y), attacker.data.accent_color, 1.15)
				CombatVfx.spawn_shockwave_ring(effects_layer, Vector2(sim_pos.x, Balance.FLOOR_Y - 16.0), attacker.data.accent_color, 145.0, 0.24, 0.35, 9.0)
			_play_hit(&"knockdown", 0.92, 0.9)
			_play_hurt_voice(true)
			attacker.move_executed.emit(attacker, "GROUND BOUNCE!")
		elif health > 0.0 and ((attacker.data.id == &"musashi" and move_name == &"skill_ground" and is_counter) or (attacker.data.id == &"nai_khanom_tom" and move_name == &"skill_back")):
			_stun_frames = 34
			sim_vel = Vector2(away * 65.0, 0.0)
			hitstop = maxi(hitstop, 10)
			state_machine.force(StateMachine.State.PARRIED)
			_flash_visual(Color(0.86, 0.94, 1.0))
			_play_hit(&"hit_slash_heavy", 1.14, 0.9)
			_play_hurt_voice(true)
			attacker.move_executed.emit(attacker, "CRUMPLE STUN!")
		elif health <= 0.0 or attacker.hitbox.knockdown:
			var is_air_spike := (not grounded) and health > 0.0 and (move_name == &"jump_seize" or move_name == &"skill_air")
			_knock_down(away, is_air_spike)
			_play_hit(&"hit_special" if move_name == &"ultimate" else _hit_sound_for(attacker, true, is_counter), 1.0, 0.8)
			_play_hurt_voice(true)
		elif attacker.hitbox.launcher:
			# Anti-air / G+H Sky Launcher sends the opponent SOARING high into the air for true anime air-juggles!
			var is_super_launch := bool(atk_info.get("super_launch", false))
			var launch_v: Vector2 = SKY_LAUNCH_VEL if is_super_launch else ANTI_AIR_LAUNCH_VEL
			_stun_frames = maxi(48 if is_super_launch else 36, attacker.hitbox.hitstun_frames + (Balance.COUNTER_EXTRA_HITSTUN if is_counter else 0))
			sim_vel = Vector2(away * launch_v.x, launch_v.y)
			grounded = false
			state_machine.force(StateMachine.State.HITSTUN)
			if effects_layer != null:
				if is_super_launch:
					CombatVfx.spawn_impact_frame(effects_layer, sim_pos + Vector2(0, -96), attacker.data.accent_color, 0.065)
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -80), attacker.data.accent_color, 150.0 if is_super_launch else 120.0, 0.26, 0.30, 8.0)
				CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(0, -100), attacker.data.accent_color, 14, 420.0, 0.26)
			_play_hit(_hit_sound_for(attacker, true, is_counter), 1.12 if is_super_launch else 1.0, 0.4)
			_play_hurt_voice(true)
		elif not grounded and health > 0.0:
			# Balanced Air-Juggle Physics: keeps mixed air routes synced & reliable; only punishes 3+ same-move spam!
			air_juggle_hits += 1
			if move_name == _last_combo_move:
				_same_move_streak += 1
			else:
				_last_combo_move = move_name
				_same_move_streak = 0
			var spam_drop := (_same_move_streak >= 2)
			var same_pen := 0.62 if spam_drop else 1.0
			var decay := clampf(1.0 - float(maxi(air_juggle_hits - 3, 0)) * 0.09, 0.55, 1.0)
			var air_stun_floor := maxi(14, (20 if spam_drop else 34) - maxi(0, air_juggle_hits - 3) * 5)
			var raw_air_stun := attacker.hitbox.hitstun_frames + (Balance.COUNTER_EXTRA_HITSTUN if is_counter else 0) - maxi(0, air_juggle_hits - 3) * 4
			_stun_frames = maxi(air_stun_floor, raw_air_stun)
			state_machine.force(StateMachine.State.HITSTUN)
			sim_vel = Vector2(away * AIR_JUGGLE_POP.x * (1.45 if spam_drop else 1.0), AIR_JUGGLE_POP.y * decay * same_pen)
			if not attacker.grounded:
				attacker.sim_vel = Vector2(float(attacker.facing) * AIR_ATTACKER_LIFT.x, AIR_ATTACKER_LIFT.y * decay)
			var pitch := clampf(1.0 + float(maxi(combo_num - 1, 0)) * 0.08, 1.0, 1.45)
			var is_h := not (move_name in LIGHT_FAMILY)
			_play_hit(_hit_sound_for(attacker, is_h, is_counter), pitch)
			_play_hurt_voice(is_h or is_counter)
		else:
			var musashi_extra := 4 if (attacker.data.id == &"musashi" and (is_counter or was_parried_punish)) else 0
			var hitstun_decay := maxi(0, combo_num - 3) * 2
			_stun_frames = maxi(12, attacker.hitbox.hitstun_frames + (Balance.COUNTER_EXTRA_HITSTUN if is_counter else 0) + musashi_extra - hitstun_decay)
			state_machine.force(StateMachine.State.HITSTUN)
			# Simo's Back+F Bayonet Push-Kick shoves brawlers far away to keep sniper range!
			var push_mult := 2.15 if (attacker.data.id == &"simo_hayha" and move_name == &"back_light") else (0.72 if combo_num <= 2 else 1.05)
			sim_vel.x = away * Balance.HIT_PUSHBACK * push_mult
			if combo_num >= 8 and health > 0.0 and not is_cornered():
				_knock_down(away)
			var pitch := clampf(1.0 + float(maxi(combo_num - 1, 0)) * 0.07, 1.0, 1.4)
			var is_h := not (move_name in LIGHT_FAMILY)
			_play_hit(_hit_sound_for(attacker, is_h, is_counter), pitch)
			_play_hurt_voice(is_h or is_counter)

	if is_cornered():
		# Keep corner block pushback honest while letting grounded corner combos connect cleanly!
		var recoil := (Balance.BLOCK_PUSHBACK * 0.85) if blocked else (Balance.HIT_PUSHBACK * 0.22)
		attacker.sim_vel.x = -away * recoil
		if not blocked:
			corner_hits_taken += 1
			if combo_num >= 7 and health > 0.0 and state_machine.state == StateMachine.State.HITSTUN:
				_knock_down(-away)
	health_changed.emit(self, health)
	hit_landed.emit(attacker, self, damage, blocked, move_name, is_counter, combo_num)
	return hitstop


## Called by Match when a Projectile or Ultimate FX strikes this fighter.
func receive_projectile_hit(attacker: Fighter, proj: Projectile, blocked: bool, sim_frame: int) -> int:
	var away := 1.0 if sim_pos.x >= proj.sim_pos.x else -1.0
	var was_otg := (not blocked) and (state_machine.state == StateMachine.State.KNOCKDOWN) and (grounded or _kd_landed)
	var combo_num := 0
	var base_dmg := proj.damage
	var sniper_label := ""
	# Simo Häyhä ("The White Death") sniper distance scaling: deadly at long range!
	if attacker != null and attacker.data.id == &"simo_hayha":
		var shot_dist: float = absf(attacker.sim_pos.x - sim_pos.x)
		var dist_mult: float = Balance.simo_distance_multiplier(shot_dist)
		base_dmg *= dist_mult
		if not blocked:
			if shot_dist >= 640.0:
				sniper_label = "DEADEYE! +28%"
			elif shot_dist >= 420.0:
				sniper_label = "LONG SHOT! +15%"
	var damage := base_dmg
	var hitstop := proj.hitstop_frames
	if not blocked and not proj.is_ultimate and _try_trigger_counter_stance(attacker, true):
		return 6
	var is_simo_basic := attacker != null and attacker.data.id == &"simo_hayha" and (proj.move_name == &"heavy" or proj.move_name == &"forward_heavy" or proj.move_name == &"back_seize")

	if blocked:
		var p_chip := proj.chip_ratio
		if attacker != null and attacker.data.id == &"simo_hayha" and not proj.is_ultimate:
			p_chip *= 0.65
		if attacker != null and attacker.data.id in [&"thor", &"poseidon"] and Balance.SKILL_COOLDOWNS.has(proj.move_name):
			p_chip *= 1.18
		if data.id == &"leonidas":
			p_chip *= 0.65
			_riposte_frames = 96
		elif data.id == &"joan_of_arc":
			p_chip *= 0.75
			_riposte_frames = 96
		var p_guard_mult := float(home_turf_buff.get("guard_mult", 1.0))
		if p_guard_mult > 1.0:
			p_chip /= p_guard_mult
		damage = base_dmg * p_chip
		attacker.register_chip_dealt(damage, sim_frame)
		var same_active_move := attacker != null \
			and attacker.state_machine.state == StateMachine.State.ATTACK \
			and attacker.attack_name == proj.move_name \
			and attacker.attack_phase != Phase.STARTUP
		if not is_simo_basic and same_active_move:
			attacker.on_hit_confirmed(true)
		attacker.add_meter(Balance.METER_GAIN_BLOCKED_ATTACKER)
		add_meter(Balance.METER_GAIN_BLOCKED_DEFENDER * (1.40 if data.id == &"leonidas" else 1.0) * p_guard_mult)
		hitstop = maxi(2, hitstop - 2)
	else:
		combo_taken += 1
		combo_num = combo_taken
		if attacker != null:
			attacker.match_max_combo = maxi(attacker.match_max_combo, combo_num)
		var is_proj_counter := (not proj.is_ultimate) and (not was_otg) and (is_counter_vulnerable() or state_machine.state == StateMachine.State.PARRIED)
		var scale_mult := 1.0 if proj.is_ultimate else Balance.combo_scale(combo_num)
		if not proj.is_ultimate and attacker != null and attacker.data != null and attacker.data.id == &"jack_the_ripper":
			scale_mult = maxf(scale_mult, 0.44)
		if _throw_started_combo and not proj.is_ultimate:
			scale_mult *= THROW_FOLLOWUP_DAMAGE_SCALE
		if was_otg:
			otg_hits_taken += 1
			scale_mult *= OTG_DAMAGE_SCALE
		var passive_mult := attacker.apply_offensive_passive_mult(proj.move_name, is_proj_counter, combo_num, proj.is_ultimate) if attacker != null else 1.0
		damage = base_dmg * scale_mult * passive_mult
		attacker.register_hit_dealt(damage, proj.meter_gain, sim_frame)
		var same_active_move_hit := attacker != null \
			and attacker.state_machine.state == StateMachine.State.ATTACK \
			and attacker.attack_name == proj.move_name \
			and attacker.attack_phase != Phase.STARTUP
		if not is_simo_basic and same_active_move_hit:
			attacker.on_hit_confirmed(false)
		if attacker != null:
			attacker.on_passive_hit_landed(proj.move_name, damage, combo_num, proj.is_ultimate)
		add_meter(damage * Balance.METER_PER_DAMAGE_TAKEN)
		if sniper_label != "":
			sniper_shot_landed.emit(sniper_label)
			hitstop = maxi(hitstop, 7)
			if effects_layer != null:
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -104), Color(0.75, 0.96, 1.0), 145.0, 0.28, 1.0, 10.0)

	var will_proj_clash_armor := (not blocked) and clash_super_armor and state_machine.state == StateMachine.State.ATTACK and attack_name == &"ultimate"
	var will_proj_heavy_armor := (not blocked) and (not will_proj_clash_armor) and armor_active and not proj.is_ultimate
	if will_proj_clash_armor:
		damage *= 0.78
	elif will_proj_heavy_armor:
		damage *= 0.55

	health = maxf(health - damage, 0.0)
	_spawn_spark(attacker, proj.move_name, blocked, false, proj.is_ultimate or sniper_label != "")
	_flash_visual(Color(0.78, 0.96, 1.0) if sniper_label != "" else (Color(1.0, 0.9, 0.35) if proj.is_ultimate else Color.WHITE))

	if blocked and health > 0.0:
		var simo_close_piercer := (attacker != null and attacker.data.id == &"simo_hayha" and proj.move_name == &"skill_forward" and absf(attacker.sim_pos.x - sim_pos.x) <= 460.0)
		var proj_is_breaker := (proj.guard_crush and not (attacker != null and attacker.data.id == &"simo_hayha" and proj.move_name == &"skill_forward")) or simo_close_piercer
		if _apply_guard_damage(attacker, proj.move_name, proj_is_breaker, proj.is_ultimate):
			_cancel_attack()
			_clear_chord()
			_clear_parry_hold()
			_blockstun_frames = 0
			hurtbox.set_crouching(false)
			_stun_frames = 34
			sim_vel.x = away * 120.0
			hitstop = maxi(hitstop, 9)
			state_machine.force(StateMachine.State.PARRIED)
			_flash_visual(Color(1.0, 0.78, 0.30))
			_play_hit(&"hit_guard_crush", 1.02, 1.0)
			if attacker != null and attacker.data != null and attacker.data.id == &"thor":
				attacker.heal_hp(5.0, "STORMFORGED!")
			guard_crushed.emit()
		else:
			var blk_state := StateMachine.State.CROUCH_BLOCK if _holding_down_back else StateMachine.State.BLOCK
			state_machine.force(blk_state)
			hurtbox.set_crouching(_holding_down_back)
			last_tap_dir = 0
			last_tap_frames = 0
			_play_hit(&"shield_block" if data.id in SHIELD_CHAMPIONS else &"block", 1.0, -1.0)
			sim_vel.x = away * Balance.BLOCK_PUSHBACK * 0.85
			var p_bstun := BLOCKSTUN_ULTIMATE if proj.is_ultimate else (BLOCKSTUN_LIGHT if is_simo_basic else BLOCKSTUN_SKILL)
			_blockstun_frames = maxi(_blockstun_frames, p_bstun)
	elif will_proj_clash_armor and health > 0.0:
		# Ultimate Showdown Super Armor: push through opposing Ultimate waves without interruption!
		_flash_visual(Color(1.0, 0.90, 0.42))
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -104), Color(1.0, 0.88, 0.36), 145.0, 0.24, 1.0, 9.0)
		_play_hit(&"hit_special", 1.08)
	elif will_proj_heavy_armor and health > 0.0:
		# Heavy Grappler Armor: power through 1 non-ultimate projectile during command-grab startup!
		if data != null and data.id == &"dev_hans" and hans_armor_hits > 1:
			hans_armor_hits -= 1
		else:
			armor_active = false
			hans_armor_hits = 0
		_flash_visual(Color(1.0, 0.88, 0.34))
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -100), Color(1.0, 0.88, 0.34), 112.0, 0.22, 1.0, 8.0)
		_play_hit(&"shield_block", 0.92, 0.4)
		move_executed.emit(self, "ARMOR!")
	else:
		var was_ult := (state_machine.state == StateMachine.State.ATTACK and attack_name == &"ultimate")
		_cancel_attack()
		_clear_chord()
		_clear_parry_hold()
		_simo_cancel_reload()
		if kharl_chain_active:
			_end_kharl_chain(false)
		hurtbox.set_crouching(false)
		ultimate_interrupted.emit(self)
		if was_ult and effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -105), Color(1.0, 0.32, 0.25), 140.0, 0.26, 1.0, 9.0)
		var is_last_hit := proj.hits_left <= 1
		if effects_layer != null:
			var p_impact_pt := sim_pos + Vector2(0, -104)
			var p_col := attacker.data.accent_color if attacker != null else proj.trail_color
			var is_proj_milestone := (combo_num >= 5 and (combo_num == 5 or combo_num == 8 or combo_num == 11 or combo_num >= 14))
			var is_proj_ender := (combo_num >= 4 and ((proj.knockdown and is_last_hit) or proj.launcher))
			if health <= 0.0:
				CombatVfx.spawn_impact_frame(effects_layer, p_impact_pt, p_col, 0.095)
				hitstop = maxi(hitstop, 12)
			elif sniper_label.begins_with("DEADEYE"):
				CombatVfx.spawn_impact_frame(effects_layer, p_impact_pt, Color(0.75, 0.96, 1.0), 0.070)
				hitstop = maxi(hitstop, 9)
			elif is_proj_milestone or is_proj_ender:
				CombatVfx.spawn_impact_frame(effects_layer, p_impact_pt, p_col, 0.072)
				CombatVfx.spawn_shockwave_ring(effects_layer, p_impact_pt, p_col, 175.0, 0.26, 1.0, 10.0)
				hitstop = maxi(hitstop, 9)
		if was_otg:
			if health <= 0.0:
				_ko_from_knockdown = true
				state_machine.force(StateMachine.State.KO)
				sim_vel = Vector2(away * 140.0, 0.0)
			elif otg_hits_taken >= OTG_MAX_HITS:
				_trigger_otg_safe_wakeup()
			else:
				if proj.knockdown and not proj.launcher and is_last_hit:
					_kd_landed = false
					_kd_landed_frames = 0
					state_machine.force(StateMachine.State.KNOCKDOWN)
					sim_vel = Vector2(away * 140.0, -340.0)
					grounded = false
				else:
					_stun_frames = 24
					sim_vel = Vector2(away * 135.0, -520.0 if proj.launcher else -380.0)
					grounded = false
					state_machine.force(StateMachine.State.HITSTUN)
			_play_hit(&"hit_special" if proj.is_ultimate else _hit_sound_for(attacker, not is_simo_basic, false), 1.06, 0.4)
			_play_hurt_voice(false)
		elif health > 0.0 and proj.wall_bounce and not wall_bounce_used and (sim_pos.x <= _min_x() + 110.0 or sim_pos.x >= _max_x() - 110.0):
			wall_bounce_used = true
			var wall_dir := -1.0 if sim_pos.x <= _min_x() + 110.0 else 1.0
			_stun_frames = 44
			sim_vel = Vector2(-wall_dir * WALL_BOUNCE_VEL.x, WALL_BOUNCE_VEL.y)
			grounded = false
			hitstop = maxi(hitstop, 9)
			state_machine.force(StateMachine.State.HITSTUN)
			_play_hit(&"wall_bounce", 0.96, 0.8)
			_play_hurt_voice(true)
			if attacker != null and attacker.data != null and attacker.data.id == &"thor":
				attacker.heal_hp(5.0, "STORMFORGED!")
			wall_bounced.emit(self, attacker)
		elif health > 0.0 and not ground_bounce_used and proj.ground_bounce_air and not grounded:
			ground_bounce_used = true
			_stun_frames = 40
			sim_vel = Vector2(away * 135.0, -740.0)
			grounded = false
			hitstop = maxi(hitstop, 8)
			state_machine.force(StateMachine.State.HITSTUN)
			if effects_layer != null:
				CombatVfx.spawn_ground_shatter(effects_layer, Vector2(sim_pos.x, Balance.FLOOR_Y), proj.trail_color, 1.05)
			_play_hit(&"knockdown", 0.94, 0.8)
			_play_hurt_voice(true)
		elif health <= 0.0 or (proj.knockdown and is_last_hit):
			_knock_down(away)
			_play_hit(&"hit_special" if proj.is_ultimate else _hit_sound_for(attacker, true, false), 1.0, 0.6)
			_play_hurt_voice(true)
		elif proj.launcher and health > 0.0:
			# Combo-Extender Sky-Launch Skill / Ultimate! Pops enemy cleanly into mid-air juggle tumble!
			_stun_frames = maxi(42 if proj.is_ultimate else 36, proj.hitstun_frames)
			sim_vel = Vector2(away * absf(proj.launch_vel.x), proj.launch_vel.y)
			grounded = false
			state_machine.force(StateMachine.State.HITSTUN)
			if effects_layer != null:
				CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -84), proj.trail_color, 140.0, 0.24, 0.30, 8.0)
			_play_hit(&"hit_special" if proj.is_ultimate else _hit_sound_for(attacker, true, false), 1.12, 0.4)
			_play_hurt_voice(true)
		else:
			var base_p_stun := maxi(26 if not grounded else 18, proj.hitstun_frames)
			# Preserve longer active Crumple / Launch stun when multi-hit skill projectiles land mid-combo!
			var in_combo_stun := state_machine.state in [StateMachine.State.HITSTUN, StateMachine.State.PARRIED]
			_stun_frames = maxi(_stun_frames, base_p_stun) if in_combo_stun else base_p_stun
			state_machine.force(StateMachine.State.HITSTUN)
			sim_vel.x = away * Balance.HIT_PUSHBACK * (0.38 if not grounded else 0.55)
			if not grounded:
				air_juggle_hits += 1
				sim_vel.y = minf(sim_vel.y, -460.0)
			var pitch := clampf(1.0 + float(maxi(combo_num - 1, 0)) * 0.08, 1.0, 1.45)
			_play_hit(&"hit_special" if proj.is_ultimate else _hit_sound_for(attacker, not is_simo_basic, false), pitch)
			_play_hurt_voice(proj.is_ultimate or not is_simo_basic)

	health_changed.emit(self, health)
	hit_landed.emit(attacker, self, damage, blocked, proj.move_name, false, combo_num)
	return hitstop


func register_hit_dealt(damage: float, meter_gain: float, sim_frame: int) -> void:
	match_damage_dealt += damage
	last_hit_frame = sim_frame
	if meter_gain > 0.0:
		var combo_hit_idx := maxi(1, opponent.combo_taken) if opponent != null else 1
		add_meter(meter_gain * Balance.combo_meter_scale(combo_hit_idx))


func register_chip_dealt(damage: float, sim_frame: int) -> void:
	match_damage_dealt += damage
	last_hit_frame = sim_frame


func add_meter(amount: float) -> void:
	if data != null and data.id == &"dev_kei" and kei_monster_frames > 0:
		return
	var mult := Balance.METER_GAIN_GLOBAL_SCALE if amount > 0.0 else 1.0
	if data != null and data.id == &"ragnar" and _berserker_active and amount > 0.0:
		mult *= 1.25
	if amount > 0.0:
		mult *= float(home_turf_buff.get("meter_mult", 1.0))
	meter = minf(meter + amount * mult, Balance.METER_MAX)
	meter_changed.emit(self, meter)


func _emit_passive(label: String, col: Color) -> void:
	if _passive_callout_cd > 0:
		return
	_passive_callout_cd = 36
	passive_triggered.emit(self, label, col)


func heal_hp(amount: float, label: String = "") -> void:
	if health <= 0.0 or amount <= 0.0:
		return
	var next_hp := minf(max_health, health + amount)
	if next_hp > health:
		health = next_hp
		health_changed.emit(self, health)
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -96), Color(0.55, 0.95, 0.65), 105.0, 0.22, 0.6, 6.0)
	if label != "":
		_emit_passive(label, Color(0.62, 0.98, 0.72))


func apply_offensive_passive_mult(move_name: StringName, is_precision: bool, combo_num: int, is_ult: bool) -> float:
	if data == null:
		return 1.0
	var mult := 1.0
	match data.id:
		&"ragnar":
			if _berserker_active:
				mult *= 1.15
		&"leonidas":
			if _riposte_frames > 0:
				_riposte_frames = 0
				mult *= 1.18
				_emit_passive("PHALANX RIPOSTE!", Color(1.0, 0.82, 0.30))
		&"musashi":
			if is_precision:
				mult *= 1.20
				add_meter(8.0)
				_reduce_skill_cooldowns(45)
				_emit_passive("VOID PRECISION!", Color(0.76, 0.94, 1.0))
		&"lapu_lapu":
			if (not grounded) or move_name in [&"back_heavy", &"power_launcher", &"skill_air"]:
				mult *= 1.18
				_emit_passive("MACTAN STRIKE!", Color(0.32, 0.98, 0.90))
		&"nai_khanom_tom":
			if combo_num >= 4:
				mult *= 1.12
				_emit_passive("EIGHT LIMBS!", Color(1.0, 0.62, 0.24))
		&"crazy_horse":
			if move_name in [&"forward_light", &"forward_heavy", &"feint_step", &"skill_forward"]:
				mult *= 1.14
				_emit_passive("WIND CHARGE!", Color(0.98, 0.78, 0.36))
		&"sun_tzu":
			if is_precision or _riposte_frames > 0:
				_riposte_frames = 0
				mult *= 1.18
				_emit_passive("ART OF WAR!", Color(0.32, 0.96, 0.68))
			elif Balance.SKILL_COOLDOWNS.has(move_name) or is_ult:
				mult *= 1.10
		&"joan_of_arc":
			if _riposte_frames > 0 or move_name == &"skill_back":
				_riposte_frames = 0
				mult *= 1.16
				_emit_passive("HOLY RIPOSTE!", Color(1.0, 0.90, 0.45))
			elif Balance.SKILL_COOLDOWNS.has(move_name) or is_ult:
				mult *= 1.08
		&"wojtek":
			if _wojtek_morale_frames > 0:
				mult *= 1.12
				if is_ult or Balance.SKILL_COOLDOWNS.has(move_name):
					_emit_passive("HIGH MORALE! +12%", Color(0.96, 0.74, 0.24))
		&"julius_caesar":
			if _riposte_frames > 0 or (_passive_hits == 3):
				_riposte_frames = 0
				mult *= 1.14
				_emit_passive("IMPERIAL STRIKE!", Color(0.92, 0.62, 1.0))
		&"anubis":
			if is_ult or Balance.SKILL_COOLDOWNS.has(move_name):
				mult *= 1.12
		&"zeus":
			if is_ult or Balance.SKILL_COOLDOWNS.has(move_name):
				mult *= 1.14
				if is_ult:
					_emit_passive("OLYMPUS WRATH!", Color(1.0, 0.94, 0.36))
		&"susanoo":
			if _tempest_frames > 0 and not Balance.SKILL_COOLDOWNS.has(move_name):
				_tempest_frames = 0
				mult *= 1.12
				_emit_passive("TEMPEST FLOW!", Color(0.38, 0.86, 1.0))
		&"magellan":
			if opponent != null and absf(opponent.sim_pos.x - sim_pos.x) >= 180.0:
				mult *= 1.14
		&"genghis_khan":
			if combo_num >= 3 or move_name in [&"forward_light", &"forward_heavy", &"skill_forward", &"skill_ground"]:
				mult *= 1.10
		&"jack_the_ripper":
			if combo_num >= 3:
				mult *= 1.14
		&"poseidon":
			if is_ult or move_name in HEAVY_FAMILY or Balance.SKILL_COOLDOWNS.has(move_name):
				mult *= 1.14
		&"dev_king":
			if combo_num >= 3:
				mult *= 1.08
				_emit_passive("RHYTHM FLOW!", Color(0.95, 0.22, 0.22))
		&"dev_kei":
			mult *= 1.15
			if combo_num == 1 and Balance.SKILL_COOLDOWNS.has(move_name):
				_emit_passive("CRIMSON OVERDRIVE!", Color(0.88, 0.12, 0.16))
		&"dev_hans":
			if hans_pump_stacks > 0:
				mult *= (1.0 + float(hans_pump_stacks) * 0.06)
		&"dev_jenny":
			if not grounded:
				var alt_r := clampf((Balance.FLOOR_Y - sim_pos.y) / 260.0, 0.0, 1.0)
				var bonus := 0.15 + alt_r * 0.30
				mult *= (1.0 + bonus)
				_emit_passive("ALTITUDE ACE +%d%%!" % int(round(bonus * 100.0)), Color(0.22, 0.88, 1.0))
	mult *= float(home_turf_buff.get("damage_mult", 1.0))
	if is_ult or move_name in HEAVY_FAMILY or Balance.SKILL_COOLDOWNS.has(move_name):
		mult *= float(home_turf_buff.get("heavy_damage_mult", 1.0))
	return mult


func on_passive_hit_landed(move_name: StringName, dealt_damage: float, _combo_num: int, is_ult: bool) -> void:
	if data == null:
		return
	match data.id:
		&"julius_caesar":
			_passive_hits += 1
			if _passive_hits >= 4:
				_passive_hits = 0
				add_meter(8.0)
				for sk in skill_cooldowns:
					skill_cooldowns[sk] = maxi(0, int(skill_cooldowns[sk]) - 60)
				cooldowns_changed.emit(self, skill_cooldowns.duplicate())
				_emit_passive("IMPERIAL COMMAND!", Color(0.92, 0.62, 1.0))
			if move_name in [&"skill_back", &"skill_low"] and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				add_meter(6.0)
				_riposte_frames = 120
				_reduce_skill_cooldowns(48)
				_emit_passive("LEGION ASSIST!", Color(1.0, 0.82, 0.34))
		&"lapu_lapu":
			if (not grounded) or move_name == &"skill_air":
				add_meter(5.0)
				_reduce_skill_cooldowns(24)
				_emit_passive("MACTAN DEFIANCE!", Color(0.28, 0.98, 0.92))
		&"crazy_horse":
			if move_name == &"skill_forward" and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				add_meter(6.0)
				_reduce_skill_cooldowns(36)
				_emit_passive("UNBROKEN WIND!", Color(0.98, 0.84, 0.42))
		&"nai_khanom_tom":
			if move_name == &"skill_back" and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				heal_hp(4.0, "EIGHT LIMBS FLOW!")
				_reduce_skill_cooldowns(30)
			if _combo_num >= 4:
				add_meter(4.0)
				_emit_passive("EIGHT LIMBS FLOW!", Color(1.0, 0.68, 0.22))
		&"susanoo":
			if Balance.SKILL_COOLDOWNS.has(move_name) and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				for sk in skill_cooldowns:
					if sk != move_name:
						skill_cooldowns[sk] = maxi(0, int(skill_cooldowns[sk]) - 45)
				cooldowns_changed.emit(self, skill_cooldowns.duplicate())
				_tempest_frames = 90
		&"anubis":
			if (is_ult or Balance.SKILL_COOLDOWNS.has(move_name)) and (_passive_skill_serial != attack_serial or is_ult):
				_passive_skill_serial = attack_serial
				var drain := clampf(dealt_damage * 0.16, 1.0, 14.0)
				heal_hp(drain, "SOUL SIPHON!")
		&"magellan":
			if move_name == &"skill_back" and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				add_meter(6.0)
				_reduce_skill_cooldowns(36)
				_emit_passive("ARMADA SALVO!", Color(1.0, 0.80, 0.28))
		&"jack_the_ripper":
			if move_name == &"skill_forward" and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				_reduce_skill_cooldowns(36)
				_emit_passive("WHITECHAPEL MIST!", Color(0.95, 0.20, 0.24))
		&"sun_tzu":
			if Balance.SKILL_COOLDOWNS.has(move_name) and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				add_meter(7.0)
				for sk in skill_cooldowns:
					if sk != move_name:
						skill_cooldowns[sk] = maxi(0, int(skill_cooldowns[sk]) - 45)
				cooldowns_changed.emit(self, skill_cooldowns.duplicate())
		&"joan_of_arc":
			if (Balance.SKILL_COOLDOWNS.has(move_name) or is_ult) and _passive_skill_serial != attack_serial:
				_passive_skill_serial = attack_serial
				heal_hp(3.0, "ORLEANS BANNER!")
				if move_name == &"skill_back":
					add_meter(8.0)
					_riposte_frames = 120
		&"genghis_khan":
			if _combo_num >= 3 or move_name in [&"forward_light", &"forward_heavy", &"skill_forward", &"skill_ground"]:
				add_meter(3.0)
		&"dev_kei":
			if Balance.SKILL_COOLDOWNS.has(move_name) or is_ult:
				heal_hp(3.5, "CRIMSON SIPHON!")
		&"dev_kharl":
			if Balance.SKILL_COOLDOWNS.has(move_name) or is_ult:
				kharl_topspin_stacks = mini(3, kharl_topspin_stacks + 1)
				add_meter(2.0)
				_emit_passive("TOPSPIN x%d!" % kharl_topspin_stacks, Color(1.0, 0.50, 0.14))
		&"dev_king":
			if _combo_num >= 3 and state_machine != null and state_machine.state == StateMachine.State.ATTACK:
				state_machine.frames_in_state += 1


func _knock_down(away: float, air_spike: bool = false) -> void:
	_kd_landed = false
	_kd_landed_frames = 0
	_ko_from_knockdown = false
	state_machine.force(StateMachine.State.KNOCKDOWN)
	var launch_x := away * (225.0 if health <= 0.0 else Balance.KNOCKDOWN_LAUNCH.x)
	# Corner wall-bounce: if knocked down pinned on the wall, bounce slightly inward instead of sticking!
	if is_cornered():
		var wall_dir := -1.0 if sim_pos.x <= _min_x() + 10.0 else 1.0
		launch_x = -wall_dir * Balance.CORNER_WALL_BOUNCE_X
	# Air-combo spike finisher (Air H / W+F+G) slams juggled foes violently into the floor!
	var launch_y: float = 640.0 if air_spike else (-180.0 if health <= 0.0 else Balance.KNOCKDOWN_LAUNCH.y)
	sim_vel = Vector2(launch_x, launch_y)
	grounded = false
	if effects_layer != null:
		CombatVfx.spawn_dust_puff(effects_layer, sim_pos, int(signf(launch_x)), 8)
	_play(&"knockdown")


func _apply_friction() -> void:
	sim_vel.x = move_toward(sim_vel.x, 0.0, Balance.GROUND_FRICTION * Balance.DT)


func _face_opponent() -> void:
	if opponent == null:
		return
	var dx := opponent.sim_pos.x - sim_pos.x
	if absf(dx) > 4.0:
		facing = 1 if dx > 0.0 else -1


func _min_x() -> float:
	return Balance.WALL_THICKNESS + Balance.BODY_HALF_WIDTH


func _max_x() -> float:
	return arena_width - Balance.WALL_THICKNESS - Balance.BODY_HALF_WIDTH


func seed_sim_rng(seed_val: int) -> void:
	sim_rng.seed = seed_val


# --- Plain state export/import (Section 13.3 netcode & rollback readiness) -

func export_state() -> Dictionary:
	return {
		"sim_pos": sim_pos,
		"sim_vel": sim_vel,
		"grounded": grounded,
		"max_health": max_health,
		"health": health,
		"meter": meter,
		"facing": facing,
		"input_enabled": input_enabled,
		"sim_rng_seed": sim_rng.seed,
		"sim_rng_state": sim_rng.state,
		"attack_name": attack_name,
		"attack_phase": int(attack_phase),
		"attack_serial": attack_serial,
		"phase_frames": _phase_frames,
		"attack_elapsed_frames": _attack_elapsed_frames,
		"recent_move_dir": _recent_move_dir,
		"recent_dir_frames": _recent_dir_frames,
		"recent_down_frames": _recent_down_frames,
		"startup_frames": _startup_frames,
		"active_frames": _active_frames,
		"recovery_frames": _recovery_frames,
		"stun_frames": _stun_frames,
		"blockstun_frames": _blockstun_frames,
		"dash_carry_vx": _dash_carry_vx,
		"seize_frames": seize_frames,
		"active_grab_move": active_grab_move,
		"seize_total_frames": _seize_total_frames,
		"seize_beat_dmg_dealt": _seize_beat_dmg_dealt,
		"grab_anim_override": _grab_anim_override,
		"grab_phase_frames": _grab_phase_frames,
		"grab_started_airborne": _grab_started_airborne,
		"air_grab_snatch_frames": _air_grab_snatch_frames,
		"otg_hits_taken": otg_hits_taken,
		"throw_started_combo": _throw_started_combo,
		"simo_ammo": simo_ammo,
		"simo_reload_frames": simo_reload_frames,
		"air_juggle_hits": air_juggle_hits,
		"last_combo_move": _last_combo_move,
		"same_move_streak": _same_move_streak,
		"jab_chain_used": _jab_chain_used,
		"combo_cancel_ready": combo_cancel_ready,
		"combo_hit_landed": combo_hit_landed,
		"combo_cancel_frames": combo_cancel_frames,
		"combo_taken": combo_taken,
		"wall_bounce_used": wall_bounce_used,
		"ground_bounce_used": ground_bounce_used,
		"guard_max": guard_max,
		"guard_health": guard_health,
		"guard_regen_delay": _guard_regen_delay,
		"throw_invuln_frames": throw_invuln_frames,
		"parry_cooldown_frames": parry_cooldown_frames,
		"match_max_combo": match_max_combo,
		"match_parries": match_parries,
		"match_guard_crushes": match_guard_crushes,
		"match_ultimates": match_ultimates,
		"armor_active": armor_active,
		"clash_super_armor": clash_super_armor,
		"kei_monster_frames": kei_monster_frames,
		"kei_transform_frames": kei_transform_frames,
		"kei_finisher_lockout": kei_finisher_lockout,
		"kei_finisher_attack": _kei_finisher_attack,
		"kei_second_wind_used": _kei_second_wind_used,
		"hans_pump_stacks": hans_pump_stacks,
		"hans_pump_decay": hans_pump_decay,
		"hans_armor_hits": hans_armor_hits,
		"counter_stance_frames": _counter_stance_frames,
		"counter_stance_kind": _counter_stance_kind,
		"hans_pose_invuln_frames": hans_pose_invuln_frames,
		"hans_pose_hold_frames": hans_pose_hold_frames,
		"kharl_topspin_stacks": kharl_topspin_stacks,
		"kharl_chain_active": kharl_chain_active,
		"kharl_chain_hits": kharl_chain_hits,
		"kharl_chain_prompt": kharl_chain_prompt,
		"kharl_chain_timer": kharl_chain_timer,
		"kharl_chain_max_timer": kharl_chain_max_timer,
		"kharl_chain_grace": kharl_chain_grace,
		"kharl_last_perfect": kharl_last_perfect,
		"kharl_swing_frames": _kharl_swing_frames,
		"chain_locked": chain_locked,
		"evade_invuln_frames": evade_invuln_frames,
		"wakeup_invuln_frames": wakeup_invuln_frames,
		"corner_hits_taken": corner_hits_taken,
		"burst_cooldown_frames": burst_cooldown_frames,
		"proj_invuln_frames": proj_invuln_frames,
		"dash_graze_cd": _dash_graze_cd,
		"air_jumps_left": air_jumps_left,
		"air_normals_used": _air_normals_used,
		"passive_hits": _passive_hits,
		"passive_skill_serial": _passive_skill_serial,
		"melee_proj_scaled_serial": _melee_proj_scaled_serial,
		"riposte_frames": _riposte_frames,
		"berserker_active": _berserker_active,
		"tempest_frames": _tempest_frames,
		"wojtek_morale_frames": _wojtek_morale_frames,
		"wojtek_ration_cd": _wojtek_ration_cd,
		"wojtek_shells": wojtek_shells,
		"passive_callout_cd": _passive_callout_cd,
		"kd_landed": _kd_landed,
		"kd_landed_frames": _kd_landed_frames,
		"ko_from_knockdown": _ko_from_knockdown,
		"quick_rise_active": _quick_rise_active,
		"back_roll_active": _back_roll_active,
		"forward_roll_active": _forward_roll_active,
		"rush_dash_active": _rush_dash_active,
		"buffered_attack": buffered_attack,
		"buffer_frames": buffer_frames,
		"buffered_dash_dir": buffered_dash_dir,
		"buffered_dash_frames": buffered_dash_frames,
		"buffered_jump_frames": buffered_jump_frames,
		"skill_cooldowns": skill_cooldowns.duplicate(),
		"move_cooldowns": move_cooldowns.duplicate(),
		"spam_heat": spam_heat.duplicate(true),
		"is_spam_unsafe": is_spam_unsafe,
		"last_used_move": _last_used_move,
		"prev_spam_move": _prev_spam_move,
		"prev_spam_entry": _prev_spam_entry.duplicate(true),
		"dash_frames": dash_frames,
		"dash_dir": dash_dir,
		"dash_cooldown_frames": dash_cooldown_frames,
		"last_tap_dir": last_tap_dir,
		"last_tap_frames": last_tap_frames,
		"prev_input_bits": prev_input_bits,
		"chord_pending_bit": chord_pending_bit,
		"chord_timer": chord_timer,
		"chord_crouching": chord_crouching,
		"chord_up": chord_up,
		"chord_airborne": chord_airborne,
		"chord_move_dir": chord_move_dir,
		"parry_window_frames": parry_window_frames,
		"holding_back": _holding_back,
		"holding_down_back": _holding_down_back,
		"down_tap_frames": _down_tap_frames,
		"block_hold_frames": block_hold_frames,
		"block_lockout_frames": block_lockout_frames,
		"parry_active_hold": parry_active_hold,
		"parry_succeeded_this_hold": parry_succeeded_this_hold,
		"match_damage_dealt": match_damage_dealt,
		"last_hit_frame": last_hit_frame,
		"state_machine": state_machine.export_state(),
		"hitbox": hitbox.export_state(),
		"hurtbox": hurtbox.export_state(),
	}


func import_state(state_data: Dictionary) -> void:
	sim_pos = state_data["sim_pos"]
	sim_vel = state_data["sim_vel"]
	grounded = state_data["grounded"]
	max_health = float(state_data.get("max_health", max_health))
	health = state_data["health"]
	meter = state_data["meter"]
	facing = state_data["facing"]
	input_enabled = state_data["input_enabled"]
	if state_data.has("sim_rng_seed"):
		sim_rng.seed = int(state_data["sim_rng_seed"])
	if state_data.has("sim_rng_state"):
		sim_rng.state = int(state_data["sim_rng_state"])
	attack_name = state_data["attack_name"]
	attack_phase = int(state_data["attack_phase"]) as Phase
	attack_serial = state_data["attack_serial"]
	_phase_frames = state_data["phase_frames"]
	_attack_elapsed_frames = int(state_data.get("attack_elapsed_frames", 0))
	_recent_move_dir = int(state_data.get("recent_move_dir", 0))
	_recent_dir_frames = int(state_data.get("recent_dir_frames", 0))
	_recent_down_frames = int(state_data.get("recent_down_frames", 0))
	_startup_frames = state_data["startup_frames"]
	_active_frames = state_data["active_frames"]
	_recovery_frames = state_data["recovery_frames"]
	_stun_frames = state_data["stun_frames"]
	_blockstun_frames = int(state_data.get("blockstun_frames", 0))
	_dash_carry_vx = float(state_data.get("dash_carry_vx", 0.0))
	seize_frames = state_data["seize_frames"]
	active_grab_move = state_data.get("active_grab_move", &"seize")
	_seize_total_frames = int(state_data.get("seize_total_frames", 22))
	_seize_beat_dmg_dealt = float(state_data.get("seize_beat_dmg_dealt", 0.0))
	_grab_anim_override = state_data.get("grab_anim_override", &"seize_throw")
	_grab_phase_frames = int(state_data.get("grab_phase_frames", 0))
	_grab_started_airborne = bool(state_data.get("grab_started_airborne", false))
	_air_grab_snatch_frames = int(state_data.get("air_grab_snatch_frames", 0))
	otg_hits_taken = int(state_data.get("otg_hits_taken", 0))
	_throw_started_combo = bool(state_data.get("throw_started_combo", false))
	simo_ammo = int(state_data.get("simo_ammo", SIMO_MAX_AMMO))
	simo_reload_frames = int(state_data.get("simo_reload_frames", 0))
	air_juggle_hits = int(state_data.get("air_juggle_hits", 0))
	_last_combo_move = state_data.get("last_combo_move", &"")
	_same_move_streak = int(state_data.get("same_move_streak", 0))
	_jab_chain_used = bool(state_data.get("jab_chain_used", false))
	combo_cancel_ready = state_data["combo_cancel_ready"]
	combo_hit_landed = bool(state_data.get("combo_hit_landed", false))
	combo_cancel_frames = state_data["combo_cancel_frames"]
	combo_taken = state_data["combo_taken"]
	wall_bounce_used = bool(state_data.get("wall_bounce_used", false))
	ground_bounce_used = bool(state_data.get("ground_bounce_used", false))
	guard_max = float(state_data.get("guard_max", Balance.GUARD_MAX))
	guard_health = float(state_data.get("guard_health", guard_max))
	_guard_regen_delay = int(state_data.get("guard_regen_delay", 0))
	throw_invuln_frames = int(state_data.get("throw_invuln_frames", 0))
	parry_cooldown_frames = int(state_data.get("parry_cooldown_frames", 0))
	match_max_combo = int(state_data.get("match_max_combo", 0))
	match_parries = int(state_data.get("match_parries", 0))
	match_guard_crushes = int(state_data.get("match_guard_crushes", 0))
	match_ultimates = int(state_data.get("match_ultimates", 0))
	armor_active = bool(state_data.get("armor_active", false))
	clash_super_armor = bool(state_data.get("clash_super_armor", false))
	kei_monster_frames = int(state_data.get("kei_monster_frames", 0))
	kei_transform_frames = int(state_data.get("kei_transform_frames", 0))
	kei_finisher_lockout = int(state_data.get("kei_finisher_lockout", 0))
	_kei_finisher_attack = bool(state_data.get("kei_finisher_attack", false))
	_kei_second_wind_used = bool(state_data.get("kei_second_wind_used", false))
	hans_pump_stacks = int(state_data.get("hans_pump_stacks", 0))
	hans_pump_decay = int(state_data.get("hans_pump_decay", 0))
	hans_armor_hits = int(state_data.get("hans_armor_hits", 0))
	_counter_stance_frames = int(state_data.get("counter_stance_frames", 0))
	_counter_stance_kind = state_data.get("counter_stance_kind", &"")
	hans_pose_invuln_frames = int(state_data.get("hans_pose_invuln_frames", 0))
	hans_pose_hold_frames = int(state_data.get("hans_pose_hold_frames", 0))
	kharl_topspin_stacks = int(state_data.get("kharl_topspin_stacks", 0))
	kharl_chain_active = bool(state_data.get("kharl_chain_active", false))
	kharl_chain_hits = int(state_data.get("kharl_chain_hits", 0))
	kharl_chain_prompt = state_data.get("kharl_chain_prompt", &"")
	kharl_chain_timer = int(state_data.get("kharl_chain_timer", 0))
	kharl_chain_max_timer = int(state_data.get("kharl_chain_max_timer", 39))
	kharl_chain_grace = int(state_data.get("kharl_chain_grace", 0))
	kharl_last_perfect = bool(state_data.get("kharl_last_perfect", false))
	_kharl_swing_frames = int(state_data.get("kharl_swing_frames", 0))
	chain_locked = bool(state_data.get("chain_locked", false))
	evade_invuln_frames = int(state_data.get("evade_invuln_frames", 0))
	wakeup_invuln_frames = int(state_data.get("wakeup_invuln_frames", 0))
	corner_hits_taken = int(state_data.get("corner_hits_taken", 0))
	burst_cooldown_frames = int(state_data.get("burst_cooldown_frames", 0))
	proj_invuln_frames = int(state_data.get("proj_invuln_frames", 0))
	_dash_graze_cd = int(state_data.get("dash_graze_cd", 0))
	air_jumps_left = int(state_data.get("air_jumps_left", 1))
	_air_normals_used = int(state_data.get("air_normals_used", 0))
	_passive_hits = int(state_data.get("passive_hits", 0))
	_passive_skill_serial = int(state_data.get("passive_skill_serial", -1))
	_melee_proj_scaled_serial = int(state_data.get("melee_proj_scaled_serial", -1))
	_riposte_frames = int(state_data.get("riposte_frames", 0))
	_berserker_active = bool(state_data.get("berserker_active", false))
	_tempest_frames = int(state_data.get("tempest_frames", 0))
	_wojtek_morale_frames = int(state_data.get("wojtek_morale_frames", 0))
	_wojtek_ration_cd = int(state_data.get("wojtek_ration_cd", 0))
	wojtek_shells = int(state_data.get("wojtek_shells", 2))
	_passive_callout_cd = int(state_data.get("passive_callout_cd", 0))
	_kd_landed = bool(state_data.get("kd_landed", false))
	_kd_landed_frames = int(state_data.get("kd_landed_frames", 0))
	_ko_from_knockdown = bool(state_data.get("ko_from_knockdown", false))
	_quick_rise_active = bool(state_data.get("quick_rise_active", false))
	_back_roll_active = bool(state_data.get("back_roll_active", false))
	_forward_roll_active = bool(state_data.get("forward_roll_active", false))
	_rush_dash_active = bool(state_data.get("rush_dash_active", false))
	buffered_attack = state_data.get("buffered_attack", &"")
	buffer_frames = int(state_data.get("buffer_frames", 0))
	buffered_dash_dir = int(state_data.get("buffered_dash_dir", 0))
	buffered_dash_frames = int(state_data.get("buffered_dash_frames", 0))
	buffered_jump_frames = int(state_data.get("buffered_jump_frames", 0))
	skill_cooldowns = (state_data["skill_cooldowns"] as Dictionary).duplicate()
	move_cooldowns = (state_data["move_cooldowns"] as Dictionary).duplicate()
	spam_heat = (state_data["spam_heat"] as Dictionary).duplicate(true)
	is_spam_unsafe = state_data["is_spam_unsafe"]
	_last_used_move = state_data.get("last_used_move", &"")
	_prev_spam_move = state_data.get("prev_spam_move", &"")
	_prev_spam_entry = (state_data.get("prev_spam_entry", {}) as Dictionary).duplicate(true)
	dash_frames = state_data["dash_frames"]
	dash_dir = state_data["dash_dir"]
	dash_cooldown_frames = state_data["dash_cooldown_frames"]
	last_tap_dir = state_data["last_tap_dir"]
	last_tap_frames = state_data["last_tap_frames"]
	prev_input_bits = state_data["prev_input_bits"]
	chord_pending_bit = state_data["chord_pending_bit"]
	chord_timer = state_data["chord_timer"]
	chord_crouching = state_data["chord_crouching"]
	chord_up = state_data["chord_up"]
	chord_airborne = state_data["chord_airborne"]
	chord_move_dir = state_data["chord_move_dir"]
	parry_window_frames = state_data["parry_window_frames"]
	_holding_back = bool(state_data.get("holding_back", false))
	_holding_down_back = bool(state_data.get("holding_down_back", false))
	_down_tap_frames = int(state_data.get("down_tap_frames", 0))
	block_hold_frames = state_data["block_hold_frames"]
	block_lockout_frames = state_data["block_lockout_frames"]
	parry_active_hold = state_data["parry_active_hold"]
	parry_succeeded_this_hold = state_data["parry_succeeded_this_hold"]
	match_damage_dealt = state_data["match_damage_dealt"]
	last_hit_frame = state_data["last_hit_frame"]
	state_machine.import_state(state_data["state_machine"])
	hitbox.import_state(state_data["hitbox"])
	hurtbox.import_state(state_data["hurtbox"])
	if data != null and data.id == &"dev_kei":
		var want_monster := (kei_monster_frames > 0 and kei_transform_frames <= 0)
		var target_scale := Vector2(1.42, 1.42) if want_monster else Vector2.ONE
		if scale != target_scale:
			scale = target_scale
		if sprite != null:
			if want_monster:
				var m_frames := load("res://assets/sprites/champions/dev_kei/dev_kei_monster_frames.tres") as SpriteFrames
				if m_frames != null and sprite.sprite_frames != m_frames:
					sprite.sprite_frames = m_frames
					sprite.play(&"idle")
			elif data.sprite_frames != null and sprite.sprite_frames != data.sprite_frames:
				sprite.sprite_frames = data.sprite_frames
				sprite.play(&"idle")
			if not want_monster:
				sprite.position.y = -120.0
	if kharl_chain_active or kharl_chain_label != null:
		_update_kharl_prompt_ui()
	sync_visuals()


# --- Visuals & Audio (react only; never change fight state) ----------------

func _is_lying_flat() -> bool:
	if not grounded:
		return false
	if state_machine.state == StateMachine.State.KO:
		return true
	return state_machine.state == StateMachine.State.KNOCKDOWN and _kd_landed


func _draw() -> void:
	# Soft ground contact shadow under the fighter (widens into full body shadow when lying flat on floor!).
	var altitude := maxf(0.0, Balance.FLOOR_Y - sim_pos.y)
	var shadow_scale := clampf(1.0 - altitude / 420.0, 0.4, 1.0)
	var lying := _is_lying_flat()
	var rx := (88.0 if lying else 52.0) * shadow_scale
	var ry := (14.0 if lying else 12.0) * shadow_scale
	var y_off := altitude + (16.0 if lying else 0.0)
	var alpha := (0.44 if lying else 0.36) * shadow_scale
	draw_set_transform(Vector2(0.0, y_off), 0.0, Vector2(1.0, ry / maxf(rx, 1.0)))
	draw_circle(Vector2.ZERO, rx, Color(0.02, 0.02, 0.05, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _spawn_attack_vfx() -> void:
	if effects_layer == null or data == null:
		return
	var dir := float(facing)
	var accent := data.accent_color
	var weapon := data.weapon
	var center := sim_pos + Vector2(dir * 52.0, -104.0)
	var is_heavy := attack_name in HEAVY_FAMILY
	var is_low := attack_name == &"crouch_light" or attack_name == &"crouch_heavy" or attack_name == &"crouch_seize" or attack_name == &"skill_low"
	if is_low:
		center = sim_pos + Vector2(dir * 54.0, -36.0)
	var floor_front := Vector2(sim_pos.x + dir * 78.0, Balance.FLOOR_Y)

	# Shared movement/evade VFX (same across weapons)
	if attack_name == &"feint_step":
		CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 10)
		CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0.0, -90.0), accent, 88.0, 0.20, 0.55, 7.0)
		return
	if attack_name == &"back_seize" or attack_name == &"skill_back":
		CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 10)
		CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(dir * 20.0, -90.0), accent, 102.0, 0.22, 0.55, 8.0)
		if weapon == &"spear":
			CombatVfx.spawn_spear_thrust(effects_layer, center + Vector2(-dir * 12.0, -4.0), facing, accent, 132.0, 0.17, 0.0, 0.85)
		elif weapon != &"rifle":
			CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 12.0, 0.0), facing, accent, 78.0, -1.05, 1.05, 13.0, 0.16, 0.42)
		return

	# ==================== WEAPON-ACCURATE SWING & THRUST VFX ====================
	match weapon:
		&"spear", &"banner_lance", &"golden_trident":
			# Leonidas Spartan Dory: razor-sharp linear piercing thrusts & angled Mach-collar lances!
			var spear_origin := sim_pos + Vector2(dir * 28.0, -106.0)
			if is_low:
				spear_origin = sim_pos + Vector2(dir * 26.0, -42.0)
			match attack_name:
				&"light":
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin, facing, accent, 148.0, 0.15, 0.0, 0.82)
				&"forward_light":
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin + Vector2(dir * 8.0, 0.0), facing, accent.lightened(0.15), 178.0, 0.17, 0.0, 0.96)
					CombatVfx.spawn_radial_burst(effects_layer, spear_origin + Vector2(dir * 155.0, 0.0), accent.lightened(0.3), 6, 260.0, 0.15)
				&"back_light":
					var shield_col := Color(1.0, 0.80, 0.25)
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 18.0, 0.0), shield_col, 92.0, 0.20, 0.52, 9.0)
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin + Vector2(0.0, -6.0), facing, shield_col.lightened(0.2), 125.0, 0.15, -14.0, 0.78)
				&"jump_light":
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin + Vector2(0.0, 8.0), facing, accent, 152.0, 0.16, 26.0, 0.86)
				&"crouch_light":
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin, facing, accent, 146.0, 0.15, 6.0, 0.80)
				&"heavy":
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 6)
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin, facing, accent, 198.0, 0.20, 0.0, 1.18)
				&"forward_heavy":
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 9)
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 22.0, 0.0), Color(1.0, 0.80, 0.25), 108.0, 0.22, 0.62, 9.0)
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin + Vector2(dir * 10.0, 0.0), facing, accent, 222.0, 0.22, 0.0, 1.32)
				&"back_heavy":
					# Rising Spartan anti-air spear skewer!
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin + Vector2(0.0, -10.0), facing, accent, 196.0, 0.21, -42.0, 1.18)
					CombatVfx.spawn_radial_burst(effects_layer, spear_origin + Vector2(dir * 126.0, -118.0), Color(1.0, 0.94, 0.55), 7, 250.0, 0.18)
				&"jump_heavy":
					# Diving meteor spear impale!
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin + Vector2(0.0, 6.0), facing, accent, 194.0, 0.21, 34.0, 1.22)
				&"crouch_heavy", &"crouch_seize":
					# Sweeping low bronze-butt spear trip + floor dust!
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin, facing, accent, 186.0, 0.19, 8.0, 1.08)
					CombatVfx.spawn_dust_puff(effects_layer, floor_front, facing, 8)
				&"forward_seize":
					var crush_col := Color(1.0, 0.56, 0.18)
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 26.0, 0.0), crush_col, 124.0, 0.24, 0.72, 11.0)
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin, facing, crush_col, 192.0, 0.20, 0.0, 1.22)
				&"power_launcher":
					CombatVfx.spawn_spear_thrust(effects_layer, spear_origin + Vector2(0.0, -8.0), facing, accent, 210.0, 0.23, -52.0, 1.28)
					CombatVfx.spawn_energy_pillar(effects_layer, sim_pos + Vector2(dir * 56.0, 0.0), accent, 56.0, 0.25)

		&"axe", &"hammer", &"war_club":
			# Heavy Cleavers (Ragnar Axe, Thor Mjolnir, Crazy Horse War Club):
			# Wide overhead-to-floor weight-driven arcs with grounded dust & shatter impact!
			var swing_pivot := sim_pos + Vector2(dir * 26.0, -108.0)
			if is_low:
				swing_pivot = sim_pos + Vector2(dir * 30.0, -34.0)
			match attack_name:
				&"light":
					# Short, snappy horizontal forehand chop
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 16.0, -4.0), facing, accent, 86.0, -1.25, 1.05, 14.0, 0.14, 0.42, 6.0)
				&"forward_light":
					# Aggressive lunging diagonal cross-chop
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 22.0, -6.0), facing, accent, 98.0, -1.42, 1.05, 16.0, 0.16, 0.58, 12.0)
					CombatVfx.spawn_radial_burst(effects_layer, center + Vector2(dir * 68.0, 0.0), accent.lightened(0.25), 6, 240.0, 0.15)
				&"back_light":
					# Tight reverse backhand check
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 14.0, -4.0), facing, accent, 82.0, 1.10, -1.15, 14.0, 0.15, 0.46, -8.0)
				&"jump_light":
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 14.0, 14.0), facing, accent, 88.0, -1.10, 1.25, 14.0, 0.16, 0.72, 10.0)
				&"crouch_light":
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 18.0, 4.0), facing, accent, 86.0, -1.25, 1.25, 13.0, 0.15, 0.28, 4.0)
				&"heavy":
					# Full high-arc overhead axe/hammer cleave!
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 6)
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 14.0, -10.0), facing, accent, 118.0, -1.92, 0.95, 22.0, 0.21, 0.88, 6.0)
				&"forward_heavy":
					# Brutal charging overhead ground-splitting cleave!
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 9)
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 20.0, -14.0), facing, accent, 130.0, -2.02, 1.02, 25.0, 0.23, 0.92, 8.0)
					CombatVfx.spawn_ground_shatter(effects_layer, floor_front, accent, 0.62, 0.30)
				&"back_heavy":
					# Crushing rising anti-air upward heave!
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 16.0, -24.0), facing, accent, 116.0, 1.22, -1.68, 22.0, 0.21, 0.88, -6.0)
				&"jump_heavy":
					# Two-handed meteor overhead crash!
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 16.0, 12.0), facing, accent, 118.0, -1.95, 1.15, 23.0, 0.22, 0.92, 10.0)
				&"crouch_heavy", &"crouch_seize":
					# Heavy low earth-scraping sweep!
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 20.0, 4.0), facing, accent, 114.0, -1.38, 1.38, 20.0, 0.20, 0.28, 3.0)
					CombatVfx.spawn_dust_puff(effects_layer, floor_front, facing, 9)
					CombatVfx.spawn_ground_shatter(effects_layer, floor_front, accent, 0.50, 0.26)
				&"forward_seize":
					var crush_col := Color(1.0, 0.56, 0.18)
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 24.0, 0.0), crush_col, 128.0, 0.24, 0.78, 12.0)
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 18.0, -8.0), facing, accent, 118.0, -1.85, 1.05, 22.0, 0.21, 0.86, 6.0)
				&"power_launcher":
					CombatVfx.spawn_slash_arc(effects_layer, swing_pivot + Vector2(dir * 14.0, -30.0), facing, accent, 126.0, 1.28, -1.78, 24.0, 0.24, 0.90, -6.0)
					CombatVfx.spawn_energy_pillar(effects_layer, sim_pos + Vector2(dir * 56.0, 0.0), accent, 62.0, 0.26)

		&"rifle":
			# Simo Hayha Mosin-Nagant: crisp frost-steel bayonet thrusts on CQC (heavy/forward_heavy fire real bullets in match.gd!)
			var rifle_origin := sim_pos + Vector2(dir * 34.0, -104.0)
			if is_low:
				rifle_origin = sim_pos + Vector2(dir * 34.0, -40.0)
			match attack_name:
				&"light":
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin, facing, accent, 118.0, 0.14, 0.0, 0.65)
				&"forward_light":
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin + Vector2(dir * 6.0, 0.0), facing, accent, 144.0, 0.16, 0.0, 0.78)
				&"back_light":
					# Rifle-butt / bayonet shove wave!
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 18.0, 0.0), accent, 86.0, 0.18, 0.62, 8.0)
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin, facing, accent, 112.0, 0.14, -8.0, 0.72)
				&"jump_light":
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin + Vector2(0.0, 8.0), facing, accent, 126.0, 0.15, 24.0, 0.70)
				&"crouch_light", &"crouch_heavy", &"crouch_seize":
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin, facing, accent, 134.0, 0.16, 6.0, 0.74)
					if is_heavy or attack_name == &"crouch_seize":
						CombatVfx.spawn_dust_puff(effects_layer, floor_front, facing, 7)
				&"back_heavy":
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin + Vector2(0.0, -8.0), facing, accent, 148.0, 0.18, -38.0, 0.85)
				&"jump_heavy":
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin + Vector2(0.0, 8.0), facing, accent, 148.0, 0.18, 32.0, 0.88)
				&"forward_seize":
					var crush_col := Color(1.0, 0.56, 0.18)
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 22.0, 0.0), crush_col, 114.0, 0.22, 0.72, 10.0)
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin, facing, crush_col, 146.0, 0.18, 0.0, 0.90)
				&"power_launcher":
					CombatVfx.spawn_spear_thrust(effects_layer, rifle_origin + Vector2(0.0, -8.0), facing, accent, 162.0, 0.20, -48.0, 0.92)
					CombatVfx.spawn_energy_pillar(effects_layer, sim_pos + Vector2(dir * 52.0, 0.0), accent, 52.0, 0.24)

		&"fists", &"unarmed":
			# Nai Khanom Tom Muay Thai: tight kinetic punches, knee/elbow arcs & shockwave impact!
			match attack_name:
				&"light":
					CombatVfx.spawn_spear_thrust(effects_layer, center + Vector2(-dir * 12.0, -6.0), facing, accent, 102.0, 0.13, 0.0, 0.72)
				&"forward_light":
					CombatVfx.spawn_spear_thrust(effects_layer, center + Vector2(-dir * 8.0, -4.0), facing, accent.lightened(0.2), 124.0, 0.15, 0.0, 0.88)
					CombatVfx.spawn_radial_burst(effects_layer, center + Vector2(dir * 62.0, 0.0), accent.lightened(0.25), 6, 240.0, 0.15)
				&"back_light":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 8.0, -4.0), facing, accent, 68.0, 1.05, -1.05, 12.0, 0.14, 0.55)
				&"jump_light":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 10.0, 12.0), facing, accent, 74.0, -0.75, 1.15, 12.0, 0.15, 0.65)
				&"crouch_light":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 12.0, 4.0), facing, accent, 74.0, -1.15, 1.20, 11.0, 0.14, 0.28)
				&"heavy":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 10.0, -2.0), facing, accent, 94.0, -1.40, 1.15, 16.0, 0.18, 0.45, 6.0)
				&"forward_heavy":
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 8)
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 16.0, -4.0), facing, accent, 106.0, -1.50, 1.20, 18.0, 0.20, 0.55, 8.0)
				&"back_heavy":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 10.0, -28.0), facing, accent, 96.0, 1.10, -1.60, 17.0, 0.20, 0.82)
				&"jump_heavy":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 14.0, 14.0), facing, accent, 98.0, -1.55, 1.18, 17.0, 0.20, 0.82)
				&"crouch_heavy", &"crouch_seize":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 14.0, 4.0), facing, accent, 96.0, -1.35, 1.35, 15.0, 0.19, 0.26)
					CombatVfx.spawn_dust_puff(effects_layer, floor_front, facing, 8)
				&"forward_seize":
					var crush_col := Color(1.0, 0.56, 0.18)
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 24.0, 0.0), crush_col, 124.0, 0.24, 0.80, 12.0)
					CombatVfx.spawn_spear_thrust(effects_layer, center + Vector2(-dir * 8.0, 0.0), facing, crush_col, 134.0, 0.18, 0.0, 1.10)
				&"power_launcher":
					CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 12.0, -34.0), facing, accent, 106.0, 1.18, -1.68, 19.0, 0.23, 0.86)
					CombatVfx.spawn_energy_pillar(effects_layer, sim_pos + Vector2(dir * 52.0, 0.0), accent, 58.0, 0.25)

		_:
			# Swords & Bladed Weapons (Caesar Gladius, Lapu-Lapu Kampilan, Musashi Dual Katana,
			# Susanoo Kusanagi, Anubis Staff-Blade, Zeus Thunderbolt):
			# True elliptical horizontal chest slices, piercing blade lunges, diagonal overhead cleaves,
			# flat floor-skimming sweeps, and rising anti-air sky-slices!
			var blade_pivot := sim_pos + Vector2(dir * 26.0, -104.0)
			if is_low:
				blade_pivot = sim_pos + Vector2(dir * 28.0, -34.0)
			match attack_name:
				&"light":
					# Razor-fast horizontal chest slice across the 3D swing plane!
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 18.0, -4.0), facing, accent, 92.0, -1.32, 1.24, 13.0, 0.14, 0.36, 4.0)
				&"forward_light":
					# Crisp piercing sword lunge / gladius stab!
					CombatVfx.spawn_spear_thrust(effects_layer, blade_pivot + Vector2(dir * 6.0, -2.0), facing, accent, 152.0, 0.16, 0.0, 0.86)
					CombatVfx.spawn_radial_burst(effects_layer, blade_pivot + Vector2(dir * 136.0, -2.0), accent.lightened(0.25), 6, 240.0, 0.15)
				&"back_light":
					if data.id == &"lapu_lapu":
						var shield_col := Color(0.32, 0.96, 0.92)
						CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 18.0, 0.0), shield_col, 92.0, 0.20, 0.58, 9.0)
						CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 14.0, -4.0), facing, shield_col.lightened(0.2), 86.0, 1.20, -1.20, 13.0, 0.15, 0.42, -6.0)
					else:
						# Fast reverse backhand draw-cut!
						CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 14.0, -4.0), facing, accent, 86.0, 1.25, -1.25, 13.0, 0.15, 0.38, -8.0)
				&"jump_light":
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 16.0, 14.0), facing, accent, 90.0, -1.15, 1.22, 13.0, 0.15, 0.62, 12.0)
				&"crouch_light":
					# Flat ankle-height horizontal blade cut!
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 18.0, 4.0), facing, accent, 90.0, -1.30, 1.28, 12.0, 0.14, 0.26, 3.0)
				&"heavy":
					# Wide diagonal overhead-to-hip sword cleave!
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 5)
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 16.0, -8.0), facing, accent, 114.0, -1.78, 1.05, 19.0, 0.20, 0.78, 8.0)
				&"forward_heavy":
					# Charging full-extension signature sword cleave + trailing steel wake!
					CombatVfx.spawn_dust_puff(effects_layer, sim_pos, -facing, 8)
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 20.0, -10.0), facing, accent, 126.0, -1.88, 1.10, 21.0, 0.22, 0.80, 10.0)
					if data.id == &"lapu_lapu":
						CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 26.0, 0.0), accent, 110.0, 0.22, 0.68, 9.0)
				&"back_heavy":
					# Steep rising anti-air upward draw-slice reaching into the sky!
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 16.0, -28.0), facing, accent, 114.0, 1.20, -1.68, 19.0, 0.21, 0.86, -8.0)
				&"jump_heavy":
					# Crashing aerial diagonal sword slash!
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 18.0, 14.0), facing, accent, 114.0, -1.75, 1.18, 19.0, 0.21, 0.84, 12.0)
				&"crouch_heavy", &"crouch_seize":
					# Wide razor-flat floor-skimming blade sweep + sparks!
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 20.0, 4.0), facing, accent, 112.0, -1.42, 1.42, 17.0, 0.20, 0.26, 2.0)
					CombatVfx.spawn_dust_puff(effects_layer, floor_front, facing, 8)
				&"forward_seize":
					var crush_col := Color(1.0, 0.56, 0.18)
					CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 24.0, 0.0), crush_col, 126.0, 0.24, 0.74, 11.0)
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 18.0, -6.0), facing, accent, 112.0, -1.65, 1.15, 19.0, 0.20, 0.72, 8.0)
				&"power_launcher":
					# Sky-piercing rising juggle uppercut blade!
					CombatVfx.spawn_slash_arc(effects_layer, blade_pivot + Vector2(dir * 14.0, -34.0), facing, accent, 122.0, 1.26, -1.75, 21.0, 0.23, 0.88, -8.0)
					CombatVfx.spawn_energy_pillar(effects_layer, sim_pos + Vector2(dir * 54.0, 0.0), accent, 58.0, 0.25)

	# Champion-specific signature elemental accents layered cleanly on top!
	match data.id:
		&"zeus":
			if is_heavy or attack_name == &"forward_light":
				var tip := center + Vector2(dir * 96.0, -42.0 if attack_name == &"back_heavy" else (30.0 if is_low else -8.0))
				CombatVfx.spawn_lightning_arc(effects_layer, sim_pos + Vector2(dir * 26.0, -112.0), tip, Color(1.0, 0.94, 0.38), 0.22, 6.0, 2)
				CombatVfx.spawn_radial_burst(effects_layer, tip, Color(1.0, 0.95, 0.55), 8, 260.0, 0.22)
		&"musashi":
			if is_heavy:
				# Twin Niten Ichi-ryu crossed X-slice (second katana sweeps counter-diagonal)!
				CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 6.0, 4.0), facing, Color(0.92, 0.97, 1.0), 104.0, 1.38, -1.42, 13.0, 0.18, 0.58, -14.0)
		&"lapu_lapu":
			if is_heavy or attack_name in [&"forward_light", &"back_light", &"forward_seize"]:
				CombatVfx.spawn_radial_burst(effects_layer, center + Vector2(dir * 42.0, 0.0), Color(0.35, 0.98, 0.94), 8, 290.0, 0.18)
		&"nai_khanom_tom":
			if is_heavy:
				CombatVfx.spawn_shockwave_ring(effects_layer, center + Vector2(dir * 28.0, 0.0), Color(1.0, 0.82, 0.28), 78.0, 0.18, 1.0, 6.0)
		&"thor":
			if is_heavy or attack_name == &"forward_light":
				var tip := center + Vector2(dir * 94.0, -30.0 if attack_name == &"back_heavy" else 12.0)
				CombatVfx.spawn_lightning_arc(effects_layer, sim_pos + Vector2(dir * 22.0, -110.0), tip, Color(0.35, 0.88, 1.0), 0.22, 6.5, 2)
				if is_heavy:
					CombatVfx.spawn_shockwave_ring(effects_layer, tip, Color(0.35, 0.88, 1.0), 92.0, 0.22, 1.0, 7.0)
		&"susanoo":
			if is_heavy:
				CombatVfx.spawn_slash_arc(effects_layer, center + Vector2(dir * 4.0, 6.0), facing, Color(0.68, 0.42, 1.0), 112.0, 1.35, -1.35, 14.0, 0.19, 0.62, -10.0)
		&"anubis":
			if is_heavy:
				CombatVfx.spawn_radial_burst(effects_layer, center + Vector2(dir * 45.0, 0.0), Color(0.96, 0.78, 0.28), 10, 320.0, 0.22)
		&"dev_king":
			if is_heavy or Balance.SKILL_COOLDOWNS.has(attack_name) or attack_name in [&"forward_light", &"forward_seize", &"power_launcher", &"ultimate"]:
				var is_big_king := attack_name in [&"forward_heavy", &"heavy_3", &"skill_forward", &"skill_air", &"power_launcher", &"ultimate"]
				CombatVfx.spawn_king_ring_shockwave(effects_layer, center + Vector2(dir * 26.0, 0.0), facing, is_big_king)
		&"dev_jenny":
			if is_heavy or Balance.SKILL_COOLDOWNS.has(attack_name) or attack_name in [&"forward_light", &"jump_light", &"forward_seize", &"power_launcher", &"ultimate"]:
				var is_big_jenny := (not grounded) or attack_name in [&"forward_heavy", &"heavy_3", &"jump_heavy", &"skill_forward", &"skill_air", &"power_launcher", &"ultimate"]
				CombatVfx.spawn_jenny_racket_arc(effects_layer, center + Vector2(dir * 24.0, 0.0), facing, is_big_jenny)


func _spawn_spark(attacker: Fighter, move_name: StringName, blocked: bool, is_parry: bool, big_override: bool = false) -> void:
	var spark := HIT_SPARK_SCENE.instantiate() as HitSpark
	var height := 105.0
	if move_name == &"light" or move_name == &"back_light":
		height = 140.0
	elif move_name == &"back_heavy":
		height = 155.0
	elif move_name == &"crouch_light" or move_name == &"crouch_heavy" or move_name == &"skill_low":
		height = 48.0
	if is_crouching():
		height = minf(height, 80.0)
	var accent := Color(1.0, 0.88, 0.25) if is_parry else attacker.data.accent_color
	var is_big := big_override or move_name == &"ultimate" or move_name == &"forward_heavy" or is_parry
	spark.setup(blocked, is_big, accent, is_parry)
	var parent: Node = effects_layer if effects_layer != null else get_parent()
	parent.add_child(spark)
	var contact_x := sim_pos.x + (attacker.sim_pos.x - sim_pos.x) * 0.35
	spark.global_position = Vector2(contact_x, sim_pos.y - height)


func _swing_sound_for(is_heavy: bool) -> StringName:
	if data != null:
		if data.id == &"thor":
			return &"whoosh_hammer"
		if data.id in BLADE_CHAMPIONS:
			return &"whoosh_blade"
		if data.id in HEAVY_WEAPON_CHAMPIONS:
			return &"whoosh_heavy_weapon"
	return &"whoosh_kick" if is_heavy else &"whoosh_punch"


func _hit_sound_for(attacker: Fighter, is_heavy: bool, is_counter: bool) -> StringName:
	if is_counter:
		return &"hit_counter"
	if attacker != null and attacker.data != null:
		var aid := attacker.data.id
		if aid in BLADE_CHAMPIONS:
			return &"hit_slash_heavy" if is_heavy else &"hit_slash_light"
		if aid == &"ragnar":
			return &"hit_slash_heavy" if is_heavy else &"hit_slash_light"
		if aid in HEAVY_WEAPON_CHAMPIONS:
			return &"hit_blunt_heavy" if is_heavy else &"hit_light"
	return &"hit_heavy" if is_heavy else &"hit_light"


func _resolve_sound(key: StringName) -> AudioStream:
	var dyn := AudioManager.get_sfx_stream(key)
	if dyn != null:
		return dyn
	return SOUNDS.get(key, null) as AudioStream


func _play(key: StringName, pitch: float = 1.0) -> void:
	var stream := _resolve_sound(key)
	if stream == null:
		return
	audio.stream = stream
	audio.pitch_scale = pitch
	audio.play()


func _play_hit(key: StringName, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	var stream := _resolve_sound(key)
	if stream == null:
		return
	var target := _hit_audio if _hit_audio != null else audio
	target.stream = stream
	target.pitch_scale = pitch
	target.volume_db = vol_db
	target.play()


func _play_voice(key: StringName, jitter: float = 0.0, vol_db: float = -2.0) -> void:
	var stream := _resolve_sound(key)
	if stream == null:
		return
	# Per-champion clips ("v_<id>_<kind>") are already cast with their own voice actor,
	# so they play at natural pitch; the old shared clips are still pitch-shifted per champion.
	var is_champ_clip := String(key).begins_with("v_")
	var base_pitch := 1.0
	if not is_champ_clip and data != null:
		base_pitch = float(CHAMPION_VOICE_PITCH.get(data.id, 1.0))
	var target := _voice_audio if _voice_audio != null else audio
	if _voice_fade_tween != null and _voice_fade_tween.is_valid():
		_voice_fade_tween.kill()  # a pending fade-out must never stop the NEW line
	target.stream = stream
	target.pitch_scale = clampf(base_pitch + (jitter * 0.5 if is_champ_clip else jitter), 0.65, 1.32)
	target.volume_db = vol_db
	target.play()


## Plays this fighter's own voice clip of the given kind.  Returns true if the fighter has a
## dedicated voice set (even when this particular kind is deliberately silent, e.g. Simo's light hits).
func _play_champion_voice(kind: StringName, jitter: float = 0.0, vol_db: float = -2.0) -> bool:
	if data == null or not AudioManager.has_champion_voice(data.id):
		return false
	var key := AudioManager.champion_voice_key(data.id, kind)
	if AudioManager.get_sfx_stream(key) != null:
		_play_voice(key, jitter, vol_db)
	return true


## Plays this fighter's own old-scream clip (Leonidas) for the given kind at natural pitch, trimmed to the shared
## scream's level.  Returns false when the fighter has none, so the caller falls back to the shared scream.
func _play_standin_voice(kind: StringName, vol_db: float) -> bool:
	if data == null:
		return false
	var key := AudioManager.standin_own_clip_key(data.id, kind)
	if key == &"":
		return false
	_play_voice(key, 0.0, vol_db + AudioManager.standin_gain_db(data.id, kind))
	return true


## Plays this champion's dedicated Ultimate Clash Overdrive voice line (replacing any normal ult line) and returns
## how long it lasts in seconds, 0.0 when this champion is silent.  match.gd uses the length to let the two fighters'
## clash lines play ONE AFTER THE OTHER instead of on top of each other.
func play_clash_voice(vol_db: float = -2.0) -> float:
	if data == null:
		return 0.0
	if data.id == &"wojtek":
		vol_db = maxf(vol_db, 1.5)
	if _play_standin_voice(&"clash", vol_db - 1.0) or _play_standin_voice(&"pick", vol_db - 1.0):
		return voice_line_seconds()
	var key: StringName = &""
	if AudioManager.has_champion_voice(data.id):
		var clash_key := AudioManager.champion_voice_key(data.id, &"clash")
		var pick_key := AudioManager.champion_voice_key(data.id, &"pick")
		if AudioManager.get_sfx_stream(clash_key) != null:
			key = clash_key
		elif AudioManager.get_sfx_stream(pick_key) != null:
			key = pick_key
		else:
			return 0.0
	else:
		key = &"voice_ult_god" if data.is_boss else &"voice_ult_mortal"
		vol_db -= 1.0
	_play_voice(key, 0.0, vol_db)
	return voice_line_seconds()


## Seconds the voice line that is playing right now lasts (0.0 when nothing is playing).
func voice_line_seconds() -> float:
	if _voice_audio == null or _voice_audio.stream == null or not _voice_audio.playing:
		return 0.0
	return _voice_audio.stream.get_length() / maxf(_voice_audio.pitch_scale, 0.1)


## Fades this fighter's current voice line out (fade_s = 0 stops it at once).  Used when a clash starts, so the
## shout the fighter was already making fades away instead of being chopped or sounding under the new one.
func stop_voice(fade_s: float = 0.0) -> void:
	if _voice_audio == null or not _voice_audio.playing:
		return
	if _voice_fade_tween != null and _voice_fade_tween.is_valid():
		_voice_fade_tween.kill()
	if fade_s <= 0.0:
		_voice_audio.stop()
		return
	_voice_fade_tween = create_tween()
	_voice_fade_tween.tween_property(_voice_audio, "volume_db", -40.0, fade_s)
	_voice_fade_tween.tween_callback(_voice_audio.stop)


func _play_attack_voice(is_heavy: bool) -> void:
	# Basic attacks never speak: only non-verbal grunts, and only now and then.
	# (Spoken lines live on character select, ultimate, ultimate clash, and the Victory / Defeat screens.)
	if data != null and data.id == &"simo_hayha":
		return  # deadpan sniper stays silent
	var own_grunts := data != null and data.id in OWN_GRUNT_CHAMPIONS
	# The shared heavy-attack grunt (the one that sounded like "ow") is removed: heavy swings are silent,
	# except for champions that use their own V7 grunt clips (Anubis).
	if is_heavy and not own_grunts:
		return
	var now := Time.get_ticks_msec()
	if is_heavy:
		_heavy_voice_count += 1
		if _heavy_voice_count % 2 == 0 or now - _last_attack_voice_ms < 1200:
			return
	else:
		_light_voice_count += 1
		if _light_voice_count % 4 != 0 or now - _last_attack_voice_ms < 1800:
			return
	_last_attack_voice_ms = now
	_voice_serial += 1
	var alt := (_voice_serial % 2 == 0)
	var jitter := 0.03 if (_voice_serial % 3 == 0) else (-0.02 if (_voice_serial % 3 == 1) else 0.0)
	var vol := -2.5 if is_heavy else -5.5
	if own_grunts:
		var kind := (&"heavy1" if alt else &"heavy2") if is_heavy else (&"light1" if alt else &"light2")
		_play_champion_voice(kind, jitter, vol + (1.5 if is_heavy else 1.0))
		return
	if data != null and data.id == &"dev_jenny":
		AudioManager.play_sfx(&"whoosh_special", -3.0, 1.65)
	else:
		_play_voice(&"voice_grunt_light_1" if alt else &"voice_grunt_light_2", jitter, vol)


func _play_hurt_voice(is_heavy: bool) -> void:
	_voice_serial += 1
	var own_grunts := data != null and data.id in OWN_GRUNT_CHAMPIONS
	if health <= 0.0:
		# KO = non-verbal scream only (spoken lines live on select / ultimate / result screens).
		if not (own_grunts and _play_champion_voice(&"ko", 0.0, 0.5)):
			if data != null and data.id == &"dev_jenny":
				AudioManager.play_sfx(&"whoosh_special", 0.0, 1.38)
			else:
				_play_voice(&"voice_ko", 0.0, 0.5)
		return
	# Light hits are silent: the light "ow" played on every hit and got annoying.  Only heavy hits make a pain sound.
	if not is_heavy and not own_grunts:
		return
	# Pain = non-verbal hurt sounds, one per window so combos do not spam.
	var now := Time.get_ticks_msec()
	if now - _last_hurt_voice_ms < (900 if is_heavy else 1800):
		return
	_last_hurt_voice_ms = now
	var jitter := 0.04 if (_voice_serial % 2 == 0) else -0.04
	if own_grunts or (data != null and data.id == &"simo_hayha"):
		if _play_champion_voice(&"hurt_heavy" if is_heavy else &"hurt_light", jitter, -2.0 if is_heavy else -3.5):
			return
	if not is_heavy:
		return
	if data != null and data.id == &"dev_jenny":
		AudioManager.play_sfx(&"hit_light", -1.5, 1.45)
	else:
		_play_voice(&"voice_hurt_heavy", jitter, -1.5)


func _setup_aura(_warrior: WarriorData) -> void:
	if _aura != null:
		_aura.queue_free()
		_aura = null
	_aura = FighterAura.new()
	_aura.name = "FighterAura"
	add_child(_aura)
	move_child(_aura, 0)


func _spawn_afterimage() -> void:
	if not sprite.visible or sprite.sprite_frames == null or effects_layer == null:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.flip_h = sprite.flip_h
	ghost.scale = sprite.scale
	ghost.global_position = global_position + sprite.position
	ghost.z_index = 0
	var c := data.accent_color
	ghost.modulate = Color(c.r, c.g, c.b, 0.55)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ghost.material = mat
	effects_layer.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ghost.queue_free)


func _flash_visual(color: Color = Color.WHITE) -> void:
	rig.flash(color)
	_sprite_flash = 0.85
	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter(&"flash_color", Vector3(color.r, color.g, color.b))
		_sprite_mat.set_shader_parameter(&"flash_amount", _sprite_flash)


func _process(delta: float) -> void:
	if _sprite_flash > 0.0:
		_sprite_flash = maxf(_sprite_flash - delta * 6.5, 0.0)
		if _sprite_mat != null:
			_sprite_mat.set_shader_parameter(&"flash_amount", _sprite_flash)
	if _landing_squash > 0.0:
		_landing_squash = maxf(_landing_squash - delta * 9.5, 0.0)
	if _attack_punch > 0.0:
		_attack_punch = maxf(_attack_punch - delta * 11.0, 0.0)

	# Crisp AAA squash-and-stretch with feet mathematically glued to y = 0.0
	# (+22px floor settle when lying flat in KO/Knockdown so fallen bodies rest solidly in the sand!).
	var fh := _get_sprite_frame_height()
	var base_scale := (256.0 / fh) if fh >= 240.0 else 2.0
	if data != null and data.id == &"joan_of_arc":
		base_scale *= 0.86
	elif data != null and data.id == &"wojtek":
		base_scale *= 0.90
	if hurtbox != null:
		hurtbox.heavy_bear_mode = (data != null and data.id == &"wojtek")
	var punch_fx := 0.0 if (data != null and data.id == &"dev_hans" and hans_pose_invuln_frames > 0) else _attack_punch
	var sx := base_scale * (1.0 + _landing_squash * 0.08 + punch_fx * 0.07)
	var sy := base_scale * (1.0 - _landing_squash * 0.07 - punch_fx * 0.035)
	var floor_settle := 22.0 if _is_lying_flat() else 0.0
	sprite.scale = Vector2(sx, sy)
	var half_foot_y := (fh * 0.5) - (8.0 if fh >= 240.0 else 4.0)
	sprite.position.y = -half_foot_y * sy + floor_settle




func _get_sprite_frame_height() -> float:
	if sprite != null and sprite.sprite_frames != null:
		var a := sprite.animation
		if not sprite.sprite_frames.has_animation(a):
			a = &"idle"
		if sprite.sprite_frames.has_animation(a) and sprite.sprite_frames.get_frame_count(a) > 0:
			var tex := sprite.sprite_frames.get_frame_texture(a, 0)
			if tex != null:
				return float(tex.get_height())
	return 128.0

func _select_attack_frame(fc: int) -> int:
	if fc <= 1:
		return 0
	if data != null and data.id == &"dev_hans":
		if attack_name == &"ultimate" and fc >= 5:
			var elapsed := _phase_frames
			if attack_phase == Phase.ACTIVE:
				elapsed += _startup_frames
			elif attack_phase == Phase.RECOVERY:
				elapsed += _startup_frames + _active_frames
			var total := maxi(1, _startup_frames + _active_frames + _recovery_frames)
			return clampi(int(floor(float(elapsed) / float(total) * float(fc))), 0, fc - 1)
		elif Balance.SKILL_COOLDOWNS.has(attack_name) and fc >= 4:
			var flex_peak := mini(fc - 2, maxi(1, int(floor(float(fc) * 0.6))))
			if attack_phase == Phase.STARTUP:
				var st := clampf(float(_phase_frames) / float(maxi(1, _startup_frames)), 0.0, 0.999)
				return clampi(int(floor(st * float(flex_peak))), 0, flex_peak)
			elif attack_phase == Phase.ACTIVE:
				return flex_peak
			elif attack_phase == Phase.RECOVERY:
				var rt := clampf(float(_phase_frames) / float(maxi(1, _recovery_frames)), 0.0, 0.999)
				# Hold the peak flex pose for 75% of recovery so the pose is clearly readable!
				return flex_peak if rt < 0.75 else (fc - 1)
	# True fighting-game keyframe curve:
	# Startup -> anticipation wind-up frames
	# Active  -> instant snap to peak strike/extension frames!
	# Recovery -> smooth follow-through & stance return (never rushing 4 frames in 33ms!)
	var peak_start := 1
	var peak_end := 1
	if fc == 3:
		peak_start = 1; peak_end = 1
	elif fc == 4:
		peak_start = 1; peak_end = 2
	elif fc == 5:
		peak_start = 2; peak_end = 3
	elif fc == 6:
		# 6-frame Heavy/Skill swings: frames 0-1 windup, frames 2-4 full cleave & follow-through impact, frame 5 return!
		peak_start = 2; peak_end = 4
	else:
		# 8–10 frame Ultimates: 0..2 ignition, 3..fc-3 blazing flurry, last 2 heroic finish!
		peak_start = maxi(2, int(floor(float(fc) * 0.28)))
		peak_end = mini(fc - 2, int(floor(float(fc) * 0.78)))

	match attack_phase:
		Phase.STARTUP:
			var t := clampf(float(_phase_frames) / float(maxi(1, _startup_frames)), 0.0, 0.999)
			return clampi(int(floor(t * float(peak_start))), 0, maxi(0, peak_start - 1))
		Phase.ACTIVE:
			var t := clampf(float(_phase_frames) / float(maxi(1, _active_frames)), 0.0, 0.999)
			var span := maxi(1, peak_end - peak_start + 1)
			return clampi(peak_start + int(floor(t * float(span))), peak_start, peak_end)
		Phase.RECOVERY:
			var rec_start := mini(fc - 1, peak_end + 1)
			var span := maxi(1, fc - rec_start)
			var t := clampf(float(_phase_frames) / float(maxi(1, _recovery_frames)), 0.0, 0.999)
			return clampi(rec_start + int(floor(t * float(span))), rec_start, fc - 1)
	return 0


func sync_visuals() -> void:
	global_position = sim_pos
	queue_redraw()
	rig.scale.x = float(facing)
	sprite.flip_h = facing < 0
	var pose := _pose_name()
	var progress := attack_progress()
	if pose == &"getup":
		progress = clampf(float(state_machine.frames_in_state) / float(Balance.GETUP_FRAMES), 0.0, 1.0)
	elif pose == &"seize_throw":
		progress = clampf(float(state_machine.frames_in_state) / float(Balance.SEIZE_THROW_FRAMES), 0.0, 1.0)
	rig.set_pose(pose, progress, (meter >= Balance.ULTIMATE_COST or (data != null and data.id == &"dev_kei" and kei_monster_frames > 0)), block_lockout_frames > 0)

	if sprite.visible and sprite.sprite_frames != null:
		if kharl_chain_active:
			if _kharl_swing_frames > 0:
				_kharl_swing_frames -= 1
				var sw := &"skill_forward" if (kharl_chain_hits % 2 == 1) else &"skill_ground"
				if sprite.sprite_frames.has_animation(sw):
					sprite.animation = sw
					sprite.pause()
					sprite.frame = 1 if _kharl_swing_frames > 6 else 2
			else:
				if sprite.sprite_frames.has_animation(&"heavy"):
					sprite.animation = &"heavy"
					sprite.pause()
					sprite.frame = 0
			return
		var anim := _resolve_sprite_anim(pose)
		if anim != &"":
			var fc := sprite.sprite_frames.get_frame_count(anim)
			if state_machine.state == StateMachine.State.ATTACK and fc >= 2:
				if sprite.animation != anim:
					sprite.animation = anim
				sprite.pause()
				sprite.frame = _select_attack_frame(fc)
			elif state_machine.state == StateMachine.State.SEIZE_THROW and fc >= 2:
				if sprite.animation != anim:
					sprite.animation = anim
				sprite.pause()
				sprite.frame = clampi(int(_grab_phase_frames / 3), 0, fc - 1)
			elif state_machine.state == StateMachine.State.HITSTUN and not grounded and fc >= 2:
				# Sky Launcher / Air-Juggle tumble: enemy lays horizontally back while flying in mid-air!
				if sprite.animation != anim:
					sprite.animation = anim
				sprite.pause()
				if sim_vel.y < -220.0:
					sprite.frame = mini(1, fc - 1)
				else:
					sprite.frame = mini(2, fc - 1)
			elif state_machine.state == StateMachine.State.KNOCKDOWN and fc >= 2:
				# Altitude-locked knockdown: holds airborne frames while flying, snaps IMMEDIATELY to lying-flat frame on floor contact!
				if sprite.animation != anim:
					sprite.animation = anim
				sprite.pause()
				if not grounded:
					if sim_vel.y < -80.0:
						sprite.frame = 0
					elif sim_vel.y < 140.0:
						sprite.frame = mini(1, fc - 1)
					else:
						sprite.frame = mini(2, fc - 1)
				else:
					sprite.frame = fc - 1
			elif state_machine.state == StateMachine.State.KO and fc >= 2:
				# Ground-locked K.O.: stays cleanly flat on the arena floor without standing back up or floating!
				if sprite.animation != anim:
					sprite.animation = anim
				sprite.pause()
				if _ko_from_knockdown or grounded:
					sprite.frame = fc - 1
				else:
					sprite.frame = mini(1, fc - 1)
			else:
				sprite.speed_scale = _compute_sprite_speed_scale(anim)
				if sprite.animation != anim:
					sprite.play(anim)
				elif sprite.sprite_frames.get_animation_loop(anim) and not sprite.is_playing():
					sprite.play(anim)

	# Restrained FighterAura & subtle rim highlight (never washes out pixel art in neon!)
	var is_ult := state_machine.state == StateMachine.State.ATTACK and attack_name == &"ultimate"
	var ult_ready := (meter >= Balance.ULTIMATE_COST or (data != null and data.id == &"dev_kei" and kei_monster_frames > 0))
	var rage := is_in_rage()
	var aura_lvl := 0.0
	var aura_col := data.accent_color
	if is_ult:
		aura_lvl = 0.92 if clash_super_armor else 0.55
		aura_col = Color(1.0, 0.88, 0.36).lerp(data.accent_color, 0.45) if clash_super_armor else data.accent_color
	elif rage:
		aura_lvl = 0.45
		aura_col = Color(0.95, 0.28, 0.16)
	elif ult_ready:
		aura_lvl = 0.24
		aura_col = Color(0.92, 0.74, 0.28)
	# Kei custom AAA volatile glints (ZERO circular ring!):
	# - Human Kei (100% Ultimate ready, NOT in Monster Form): intense black-accent ignition glints
	# - Monster Kei (ONLY AFTER transformation swap finishes, ready for 2nd-press Nuke): intense fiery living-flame flares!
	var is_kei := (data != null and data.id == &"dev_kei")
	var kei_monster_ready := (is_kei and kei_monster_frames > 0 and kei_transform_frames <= 0)
	var kei_human_ready := (is_kei and kei_monster_frames <= 0 and ult_ready)
	if kei_monster_ready or kei_human_ready or (is_kei and kei_monster_frames > 0):
		aura_lvl = 0.0
	# No bulky flame ring on Monster Kei — clean all-black body with Conqueror's Haki red/black lightning only!
	if kei_monster_ready or kei_human_ready:
		_kei_glint_cd -= 1
		if _kei_glint_cd <= 0:
			_kei_glint_cd = randi_range(5, 10) if kei_monster_ready else randi_range(8, 14)
			var fx_res := "res://assets/sprites/fx/kei_monster_flare_pop_frames.tres" if kei_monster_ready else "res://assets/sprites/fx/kei_crackle_pop_frames.tres"
			var psf := load(fx_res) as SpriteFrames
			if psf != null:
				var burst_count := 1
				for _b in burst_count:
					var pop := AnimatedSprite2D.new()
					pop.sprite_frames = psf
					pop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					pop.z_index = 6 if randf() < 0.78 else -1
					var rx := randf_range(-84.0, 84.0) if kei_monster_ready else randf_range(-56.0, 56.0)
					var ry := randf_range(-220.0, -22.0) if kei_monster_ready else randf_range(-168.0, -20.0)
					pop.position = Vector2(rx, ry)
					var sc := randf_range(0.55, 0.92) if kei_monster_ready else randf_range(0.42, 0.72)
					pop.scale = Vector2(sc * 0.55, sc * 0.55)
					pop.rotation = randf_range(0.0, TAU)
					add_child(pop)
					pop.play(&"default")
					# Punchy AAA impact scale-snap + thermal upward drift!
					var tw := pop.create_tween()
					tw.set_parallel(true)
					tw.tween_property(pop, "scale", Vector2(sc * 1.18, sc * 1.18), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					var drift := Vector2(randf_range(-16.0, 16.0), -randf_range(22.0, 50.0)) if kei_monster_ready else Vector2(randf_range(-14.0, 14.0), randf_range(-20.0, 8.0))
					tw.tween_property(pop, "position", pop.position + drift, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					pop.animation_finished.connect(pop.queue_free)
					get_tree().create_timer(0.24).timeout.connect(func() -> void:
						if is_instance_valid(pop):
							pop.queue_free()
					)
	if _aura != null:
		_aura.set_aura(aura_lvl, aura_col)
	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter(&"aura_intensity", aura_lvl * 0.48)
		_sprite_mat.set_shader_parameter(&"aura_color", Vector3(aura_col.r, aura_col.g, aura_col.b))

	# Subtle cyan shimmer during wakeup invulnerability so anti-pinning safety is readable!
	if wakeup_invuln_frames > 0:
		sprite.modulate = Color(0.75, 0.95, 1.0, 0.78 if wakeup_invuln_frames % 4 < 2 else 1.0)
	else:
		sprite.modulate = Color.WHITE

	# Crisp AAA kinetic anticipation/lunge & grounded weapon-swing torque (ZERO goofy spinning!)
	var lunge_x := 0.0
	var swing_rot := 0.0
	if state_machine.state == StateMachine.State.ATTACK:
		var is_back_move := attack_name in [&"back_light", &"back_heavy", &"back_seize", &"skill_back"]
		var is_uppercut := attack_name in [&"back_heavy", &"power_launcher"]
		var is_big_move := attack_name in HEAVY_FAMILY or Balance.SKILL_COOLDOWNS.has(attack_name) or attack_name == &"forward_seize" or attack_name == &"power_launcher" or attack_name == &"ultimate"
		match attack_phase:
			Phase.STARTUP:
				var st := clampf(float(_phase_frames) / float(maxi(1, _startup_frames)), 0.0, 1.0)
				lunge_x = -float(facing) * (8.0 if is_big_move else 4.5) * st
				swing_rot = -float(facing) * (4.5 if is_big_move else 2.2) * st
			Phase.ACTIVE:
				if is_uppercut:
					lunge_x = float(facing) * 10.0
					swing_rot = -float(facing) * 5.5
				elif is_back_move:
					lunge_x = -float(facing) * 8.0
					swing_rot = -float(facing) * 2.5
				else:
					lunge_x = float(facing) * (18.0 if is_big_move else 10.0)
					swing_rot = float(facing) * (5.2 if is_big_move else 2.6)
			Phase.RECOVERY:
				var rt := 1.0 - clampf(float(_phase_frames) / float(maxi(1, _recovery_frames)), 0.0, 1.0)
				lunge_x = float(facing) * (11.0 if is_big_move else 5.0) * rt
				swing_rot = float(facing) * (3.0 if is_big_move else 1.4) * rt
	if state_machine.state == StateMachine.State.ATTACK and data != null and data.id == &"simo_hayha" and attack_name == &"skill_back":
		lunge_x = -float(facing) * 8.0
		swing_rot = 0.0
	if state_machine.state == StateMachine.State.SEIZE_THROW or state_machine.state == StateMachine.State.GRABBED:
		lunge_x += _grab_visual_offset.x
		swing_rot = _grab_visual_rot
	sprite.position.x = lunge_x
	sprite.rotation_degrees = swing_rot

	# Ghost afterimage trails on Dash, Evasive Shadow-Vaults, Heavy Lunges, Combo Arts, Skills & Ultimates!
	var is_evade_vault := state_machine.state == StateMachine.State.ATTACK and (
		attack_name in [&"back_seize", &"skill_back", &"feint_step"]
		or (attack_name == &"ultimate" and data.id == &"simo_hayha" and not grounded)
	)
	var wants_trail := state_machine.state == StateMachine.State.DASH \
		or is_evade_vault \
		or (state_machine.state == StateMachine.State.ATTACK and (
			attack_name == &"ultimate"
			or Balance.SKILL_COOLDOWNS.has(attack_name)
			or attack_name in [&"forward_seize", &"power_launcher", &"forward_heavy", &"back_heavy"]
		))
	if wants_trail:
		_trail_tick += 1
		var cadence := 2 if is_evade_vault else 3
		if _trail_tick % cadence == 0:
			_spawn_afterimage()
	else:
		_trail_tick = 0


func _resolve_sprite_anim(pose: StringName) -> StringName:
	if sprite.sprite_frames.has_animation(pose):
		return pose
	if state_machine.state == StateMachine.State.DASH and sprite.sprite_frames.has_animation(&"walk"):
		return &"walk"
	if state_machine.state == StateMachine.State.ATTACK and Balance.ATTACKS.has(attack_name):
		var fallback: StringName = Balance.ATTACKS[attack_name].get("anim", &"light")
		if sprite.sprite_frames.has_animation(fallback):
			return fallback
		if fallback == &"light_2" or fallback == &"light_3":
			if sprite.sprite_frames.has_animation(&"light"):
				return &"light"
		if fallback == &"heavy_2" or fallback == &"heavy_3":
			if sprite.sprite_frames.has_animation(&"heavy"):
				return &"heavy"
	if sprite.sprite_frames.has_animation(&"idle"):
		return &"idle"
	return &""


func _compute_sprite_speed_scale(anim: StringName) -> float:
	if state_machine.state == StateMachine.State.DASH:
		return 1.8
	if state_machine.state == StateMachine.State.SEIZE_THROW \
			and anim in [&"grab_ground", &"grab_forward", &"grab_back", &"grab_low", &"grab_air"]:
		var g_fc := sprite.sprite_frames.get_frame_count(anim)
		var g_fps := sprite.sprite_frames.get_animation_speed(anim)
		if g_fc > 0 and g_fps > 0.0:
			var g_nat := float(g_fc) / g_fps
			var g_des := float(maxi(1, _seize_total_frames)) * Balance.DT
			return clampf(g_nat / g_des, 0.4, 3.0)
		return 1.0
	if state_machine.state != StateMachine.State.ATTACK:
		return 1.0
	var frame_count := sprite.sprite_frames.get_frame_count(anim)
	var base_fps := sprite.sprite_frames.get_animation_speed(anim)
	var total_sim_frames := maxi(1, _startup_frames + _active_frames + _recovery_frames)
	if frame_count <= 0 or base_fps <= 0.0:
		return 1.0
	var natural_duration := float(frame_count) / base_fps
	var desired_duration := float(total_sim_frames) * Balance.DT
	return clampf(natural_duration / desired_duration, 0.25, 4.0)


func _pose_name() -> StringName:
	match state_machine.state:
		StateMachine.State.WALK:
			return &"walk"
		StateMachine.State.DASH:
			if dash_dir == facing and sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"dash"):
				return &"dash"
			return &"walk"
		StateMachine.State.CROUCH:
			return &"crouch"
		StateMachine.State.JUMP:
			return &"jump"
		StateMachine.State.BLOCK:
			return &"block"
		StateMachine.State.CROUCH_BLOCK:
			return &"crouch_block"
		StateMachine.State.PARRY:
			return &"parry"
		StateMachine.State.PARRY_FAIL:
			return &"crouch" if hurtbox.crouching else &"parry_fail"
		StateMachine.State.PARRIED:
			return &"parried"
		StateMachine.State.ATTACK:
			if data != null and data.id == &"simo_hayha" and attack_name == &"skill_back":
				return &"crouch_light"
			return attack_name
		StateMachine.State.SEIZE_THROW:
			return _grab_anim_override if _grab_anim_override != &"" else &"seize_throw"
		StateMachine.State.GRABBED:
			return &"grabbed"
		StateMachine.State.HITSTUN:
			if not grounded:
				if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"air_hurt"):
					return &"air_hurt"
				return &"knockdown"
			return &"hitstun"
		StateMachine.State.KNOCKDOWN:
			if (not grounded) and (not _kd_landed) and sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"air_hurt"):
				return &"air_hurt"
			return &"knockdown"
		StateMachine.State.GETUP:
			return &"getup"
		StateMachine.State.KO:
			return &"ko"
		StateMachine.State.VICTORY:
			return &"victory"
	return &"idle"


# =========================================================================
# SECRET DEV CHARACTER MECHANICS (King, Kharl, Jenny, Hans, Kei)
# =========================================================================

func _start_kei_monster() -> void:
	kei_monster_frames = 600
	meter = Balance.METER_MAX
	meter_changed.emit(self, meter)  # 10 full seconds at 60 Hz!
	kei_transform_frames = 18  # crisp 0.30s swap right as cut-in clears!
	kei_monster_smoke_cd = 0
	kei_finisher_lockout = 24  # buffer so transforming never double-fires finisher
	# T=0.00s: Attack on Titan Lightning cracks IMMEDIATELY on pressing 0!
	AudioManager.play_priority_sfx(&"sfx_kei_transform_lightning", 2.0, 1.0)
	# T=0.35s: Attack Titan Roar erupts right on top of the lightning and echoes ~1.5s past the cut-in!
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(self) and kei_monster_frames > 0:
			AudioManager.play_priority_sfx(&"sfx_kei_monster_roar", 3.0, 1.0)
	)
	if sprite != null:
		if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"transform"):
			sprite.play(&"transform")
		sprite.modulate = Color.WHITE
	if effects_layer != null:
		_spawn_kei_fx_once("res://assets/sprites/fx/kei_ground_eruption_frames.tres", &"default", sim_pos + Vector2(0, -10), 1.85, false)
		_spawn_kei_fx_once("res://assets/sprites/fx/kei_explosion_frames.tres", &"default", sim_pos + Vector2(0, -96), 2.1, false)
		CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -100), Color(0.55, 0.03, 0.06), 240.0, 0.36, 1.0, 14.0)
		CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(0, -100), Color(0.55, 0.03, 0.06), 24, 580.0, 0.34)


func _finish_kei_transform_swap() -> void:
	scale = Vector2(1.42, 1.42)
	AudioManager.play_priority_sfx(&"sfx_kei_blast", -3.0, 0.82)
	if sprite != null:
		var m_frames := load("res://assets/sprites/champions/dev_kei/dev_kei_monster_frames.tres") as SpriteFrames
		if m_frames != null:
			sprite.sprite_frames = m_frames
			sprite.play(&"idle")
		sprite.modulate = Color.WHITE


func _spawn_kei_fx_once(res_path: String, anim: StringName, world_pos: Vector2, sc: float, additive: bool = false, life_s: float = 0.42) -> void:
	if effects_layer == null:
		return
	var sf := load(res_path) as SpriteFrames
	if sf == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = sf
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = world_pos
	fx.scale = Vector2(float(facing) * sc, sc)
	fx.z_index = 25
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		fx.material = mat
	effects_layer.add_child(fx)
	var play_anim := anim if sf.has_animation(anim) else &"default"
	fx.play(play_anim)
	fx.animation_finished.connect(func(): if is_instance_valid(fx): fx.queue_free())
	get_tree().create_timer(life_s).timeout.connect(func(): if is_instance_valid(fx): fx.queue_free())


func _end_kei_monster() -> void:
	var was_monster := kei_monster_frames > 0
	if kei_monster_frames > 0:
		kei_monster_frames = 0
	kei_transform_frames = 0
	if was_monster and data != null and data.id == &"dev_kei":
		meter = 0.0
		meter_changed.emit(self, 0.0)
	kei_finisher_lockout = 0
	scale = Vector2.ONE
	if sprite != null:
		sprite.position.y = -120.0
	if _kei_aura_fx != null and is_instance_valid(_kei_aura_fx):
		_kei_aura_fx.queue_free()
		_kei_aura_fx = null
	if sprite != null:
		if data != null and data.sprite_frames != null:
			sprite.sprite_frames = data.sprite_frames
			if was_monster and data.sprite_frames.has_animation(&"detransform"):
				sprite.play(&"detransform")
			else:
				sprite.play(&"idle")
		sprite.modulate = Color.WHITE


func _step_dev_states() -> void:
	if data == null:
		return
	# Kei 10-second Explosion Monster transformation + continuous crackling aura & smoke sparks
	if kei_finisher_lockout > 0:
		kei_finisher_lockout -= 1
	if kei_transform_frames > 0:
		kei_transform_frames -= 1
		if kei_transform_frames <= 0 and kei_monster_frames > 0:
			_finish_kei_transform_swap()
	if kei_monster_frames > 0 and (state_machine == null or state_machine.state != StateMachine.State.VICTORY):
		kei_monster_frames -= 1
		# Drive Kei's Ultimate bar as a smooth live 10s countdown timer during Monster Form!
		var timer_meter := (float(kei_monster_frames) / 600.0) * Balance.METER_MAX
		if absf(meter - timer_meter) >= 0.15 or kei_monster_frames == 599:
			meter = timer_meter
			meter_changed.emit(self, meter)
		if kei_monster_frames <= 0:
			_end_kei_monster()
	# Kei explosive dash & jump jet-burst FX
	if data.id == &"dev_kei" and effects_layer != null and state_machine != null:
		if state_machine.state == StateMachine.State.JUMP and state_machine.frames_in_state == 1:
			_spawn_kei_fx_once("res://assets/sprites/fx/kei_hit_sparks_frames.tres", &"dash_puff", sim_pos + Vector2(0, -24), 1.05, false)
		elif state_machine.state == StateMachine.State.DASH and dash_dir == facing and (state_machine.frames_in_state == 1 or state_machine.frames_in_state == 5):
			_spawn_kei_fx_once("res://assets/sprites/fx/kei_hit_sparks_frames.tres", &"default", sim_pos + Vector2(-float(facing) * 40.0, -68.0), 0.95, false, 0.28)
	# KEI OP PASSIVE — CRIMSON SECOND WIND: at <35% HP once per round, erupts Crimson Aura & +45% Ultimate meter!
	if data != null and data.id == &"dev_kei" and not _kei_second_wind_used and health > 0.0 and health <= max_health * 0.35:
		_kei_second_wind_used = true
		add_meter(45.0)
		evade_invuln_frames = maxi(evade_invuln_frames, 18)
		_emit_passive("CRIMSON AWAKENING! +45% METER", Color(0.95, 0.12, 0.16))
		if effects_layer != null:
			CombatVfx.spawn_shockwave_ring(effects_layer, sim_pos + Vector2(0, -104), Color(0.75, 0.06, 0.10), 230.0, 0.30, 1.0, 14.0)
			CombatVfx.spawn_lightning_arc(effects_layer, sim_pos + Vector2(-70, -160), sim_pos + Vector2(70, -40), Color(0.92, 0.14, 0.18), 0.26, 7.0, 3)
		AudioManager.play_sfx(&"sfx_kei_blast", -2.5, 0.90)
	# Keep Hans planted in his spotlight during his Olympia Ultimate!
	if data != null and data.id == &"dev_hans" and state_machine != null and state_machine.state == StateMachine.State.ATTACK and attack_name == &"ultimate":
		sim_vel.x = 0.0
	# Hans Untouchable Posing invulnerability + Olympia Gold shimmer!
	if hans_pose_invuln_frames > 0:
		hans_pose_invuln_frames -= 1
		if effects_layer != null and (hans_pose_invuln_frames % 6 == 0):
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(randf_range(-24.0, 24.0), randf_range(-132.0, -70.0)), Color(1.0, 0.88, 0.30), 5, 190.0, 0.16)
	if hans_pose_hold_frames > 0:
		hans_pose_hold_frames -= 1
	# Hans Peak Pump decay & golden bicep-glint particles!
	if hans_pump_stacks > 0:
		hans_pump_decay -= 1
		if effects_layer != null and (hans_pump_decay % maxi(8, 22 - hans_pump_stacks * 3) == 0):
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(randf_range(-28.0, 28.0), randf_range(-138.0, -72.0)), Color(1.0, 0.84, 0.24), 4 + hans_pump_stacks, 180.0, 0.16)
		if hans_pump_decay <= 0:
			hans_pump_stacks = 0
	# Jenny Featherweight Footwork: cyan feather-particle movement trails!
	if data.id == &"dev_jenny" and effects_layer != null:
		if (not grounded or state_machine.state == StateMachine.State.DASH) and (state_machine.frames_in_state % 5 == 1):
			CombatVfx.spawn_radial_burst(effects_layer, sim_pos + Vector2(-float(facing) * 18.0, -68.0), Color(0.22, 0.85, 1.0), 4, 140.0, 0.18)


class KharlQteRing extends Node2D:
	## Geometry Dash-Style Rhythm Beat Bar for Kharl's Sure-Hit Spacebar Rally
	var progress: float = 0.0   # 0.0 (left/outgoing) -> 1.0 (right/ball reaches paddle)
	var hits: int = 1
	var feedback_text: String = ""
	var feedback_alpha: float = 0.0
	var last_perfect: bool = false
	func _draw() -> void:
		var bar_w := 196.0
		var bar_h := 22.0
		var x0 := -bar_w * 0.5
		var y0 := -bar_h * 0.5
		# 1) Dark obsidian pixel-bordered rhythm track with royal-blue trim
		draw_rect(Rect2(x0 - 3.0, y0 - 3.0, bar_w + 6.0, bar_h + 6.0), Color(0.05, 0.07, 0.14, 0.94))
		draw_rect(Rect2(x0, y0, bar_w, bar_h), Color(0.09, 0.12, 0.22, 0.96))
		# 2) GOOD timing window (0.56 .. 0.98) in fiery amber
		var gx0 := x0 + bar_w * 0.56
		var gw := bar_w * (0.98 - 0.56)
		draw_rect(Rect2(gx0, y0 + 2.0, gw, bar_h - 4.0), Color(1.0, 0.48, 0.12, 0.55))
		# 3) PERFECT sweet-spot zone (0.72 .. 0.88) in bright cyan-gold
		var px0 := x0 + bar_w * 0.72
		var pw := bar_w * (0.88 - 0.72)
		draw_rect(Rect2(px0, y0 + 1.0, pw, bar_h - 2.0), Color(0.24, 0.92, 1.0, 0.92))
		draw_rect(Rect2(px0 + 2.0, y0 + 3.0, pw - 4.0, bar_h - 6.0), Color(1.0, 0.96, 0.52, 0.95))
		# 4) Crisp pixel border
		draw_rect(Rect2(x0, y0, bar_w, bar_h), Color(0.28, 0.62, 1.0, 0.95), false, 2.0)
		# 5) Moving Geometry Dash beat cursor synced 1:1 with the returning ball
		var p := clampf(progress, 0.0, 1.0)
		var cx := x0 + bar_w * p
		var in_perf := (p >= 0.72 and p <= 0.88)
		var in_good := (p >= 0.56 and p <= 0.98)
		var cur_col := Color(1.0, 0.98, 0.45) if in_perf else (Color(1.0, 0.56, 0.14) if in_good else Color(0.92, 0.95, 1.0))
		# Vertical beat needle + glowing ping-pong orb head
		draw_rect(Rect2(cx - 3.0, y0 - 5.0, 6.0, bar_h + 10.0), Color(0.04, 0.04, 0.08, 0.95))
		draw_rect(Rect2(cx - 2.0, y0 - 4.0, 4.0, bar_h + 8.0), cur_col)
		draw_circle(Vector2(cx, 0.0), 6.5 if in_perf else 5.0, cur_col)
		draw_arc(Vector2(cx, 0.0), 6.5 if in_perf else 5.0, 0.0, TAU, 16, Color(0.05, 0.05, 0.10, 1.0), 1.8, false)
		# 6) Subtle flash border when landing PERFECT/GOOD
		if feedback_alpha > 0.02:
			var fcol := Color(0.28, 0.96, 1.0, feedback_alpha) if last_perfect else Color(1.0, 0.78, 0.24, feedback_alpha)
			draw_rect(Rect2(x0 - 4.0, y0 - 4.0, bar_w + 8.0, bar_h + 8.0), fcol, false, 3.0)


func start_kharl_chain(target: Fighter) -> void:
	if target == null or target.health <= 0.0:
		return
	_cancel_attack()
	state_machine.force(StateMachine.State.IDLE)
	kharl_chain_active = true
	kharl_chain_hits = 1
	kharl_chain_grace = 8
	_kharl_swing_frames = 14
	_kharl_space_was_down = false
	kharl_last_perfect = false
	_kharl_feedback_text = ""
	_kharl_feedback_frames = 0
	# Lock opponent movement/attacks during Kharl's rally (gravity, air juggles, and grounded blocking stay active!)
	target.chain_locked = true
	_next_kharl_prompt()


func _next_kharl_prompt() -> void:
	kharl_chain_prompt = &"space"
	# Rhythm pacing: starts at 52f (0.87s), ramps smoothly faster each beat down to 24f (0.40s)!
	kharl_chain_max_timer = maxi(24, 52 - (kharl_chain_hits - 1) * 3)
	kharl_chain_timer = kharl_chain_max_timer
	_kharl_ball_phase = 1
	_kharl_ball_t = 0.0
	_update_kharl_prompt_ui()


func _update_kharl_prompt_ui() -> void:
	if kharl_chain_ring == null:
		kharl_chain_ring = KharlQteRing.new()
		kharl_chain_ring.position = Vector2(0.0, -214.0)
		kharl_chain_ring.z_index = 40
		add_child(kharl_chain_ring)
	if kharl_chain_label == null:
		kharl_chain_label = Label.new()
		kharl_chain_label.position = Vector2(-115.0, -276.0)
		kharl_chain_label.size = Vector2(230.0, 56.0)
		kharl_chain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kharl_chain_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kharl_chain_label.z_index = 41
		HudElements.apply_aaa_style(kharl_chain_label, HudElements.kinetic_display(), 20, 5, Vector2(2, 3))
		kharl_chain_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
		add_child(kharl_chain_label)
	var prog := clampf(1.0 - (float(kharl_chain_timer) / float(maxi(1, kharl_chain_max_timer))), 0.0, 1.0)
	if _kharl_feedback_frames > 0:
		kharl_chain_label.text = "%s
RALLY x%d" % [_kharl_feedback_text, kharl_chain_hits]
		kharl_chain_label.add_theme_color_override("font_color", Color(0.32, 0.98, 1.0) if kharl_last_perfect else Color(1.0, 0.86, 0.28))
	else:
		var in_zone := (prog >= 0.56 and prog <= 0.98)
		var p_num := 1 if GameState.is_online() else player_index
		var k_lbl := GameState.get_action_key_label(p_num, &"burst_macro")
		if k_lbl == "" or k_lbl == "—":
			k_lbl = GameState.get_action_key_label(p_num, &"light")
		kharl_chain_label.text = "RALLY x%d\n[ %s! ]" % [kharl_chain_hits, k_lbl] if in_zone else "RALLY x%d\n[ %s ]" % [kharl_chain_hits, k_lbl]
		kharl_chain_label.add_theme_color_override("font_color", Color(0.35, 0.98, 1.0) if (prog >= 0.72 and prog <= 0.88) else (Color(1.0, 0.86, 0.28) if in_zone else Color(0.86, 0.90, 1.0)))
	kharl_chain_label.visible = kharl_chain_active
	kharl_chain_ring.visible = kharl_chain_active
	kharl_chain_ring.progress = prog
	kharl_chain_ring.hits = kharl_chain_hits
	kharl_chain_ring.feedback_text = _kharl_feedback_text
	kharl_chain_ring.feedback_alpha = clampf(float(_kharl_feedback_frames) / 16.0, 0.0, 1.0)
	kharl_chain_ring.last_perfect = kharl_last_perfect
	kharl_chain_ring.queue_redraw()


func _step_kharl_rally_ball_visual() -> void:
	if effects_layer == null or opponent == null:
		return
	if _kharl_rally_ball == null or not is_instance_valid(_kharl_rally_ball):
		_kharl_rally_ball = AnimatedSprite2D.new()
		_kharl_rally_ball.sprite_frames = load("res://assets/sprites/fx/dev_kharl_pingpong_ball_frames.tres")
		_kharl_rally_ball.scale = Vector2(0.72, 0.72)
		_kharl_rally_ball.z_index = 25
		_kharl_rally_ball.play(&"default")
		effects_layer.add_child(_kharl_rally_ball)
	_kharl_rally_ball.visible = kharl_chain_active
	if not kharl_chain_active:
		return
	var dir := 1.0 if opponent.sim_pos.x >= sim_pos.x else -1.0
	facing = 1 if dir >= 0.0 else -1
	var kharl_pt := sim_pos + Vector2(dir * 52.0, -102.0)
	# Always tracks the free-moving opponent's live position (ground or mid-air)!
	var enemy_pt := opponent.sim_pos + Vector2(-dir * 18.0, -104.0)
	var prog := clampf(1.0 - (float(kharl_chain_timer) / float(maxi(1, kharl_chain_max_timer))), 0.0, 1.0)
	_kharl_rally_ball.speed_scale = clampf(1.0 + float(kharl_chain_hits) * 0.14, 1.0, 2.8)
	var prev_pos := _kharl_rally_ball.global_position
	var next_pos := prev_pos
	if prog < 0.24:
		# Outgoing sure-hit homing smash into the opponent's live position!
		var out_t := prog / 0.24
		next_pos = kharl_pt.lerp(enemy_pt, out_t)
		_kharl_rally_ball.flip_h = false
		_kharl_rally_ball.rotation = (enemy_pt - kharl_pt).angle()
		_kharl_rally_ball.scale = Vector2(0.88, 0.64)
	else:
		# Return arc back to Kharl's paddle — hits Kharl's sweet-spot right around prog ~0.80!
		var ret_t := clampf((prog - 0.24) / 0.62, 0.0, 1.15)
		var arc_y := -sin(clampf(ret_t, 0.0, 1.0) * PI) * 64.0
		next_pos = enemy_pt.lerp(kharl_pt, ret_t) + Vector2(0.0, arc_y)
		var vel_vec := next_pos - prev_pos
		_kharl_rally_ball.flip_h = false
		if vel_vec.length_squared() > 0.5:
			_kharl_rally_ball.rotation = vel_vec.angle()
		if ret_t < 0.12:
			_kharl_rally_ball.scale = Vector2(0.62, 0.88)
		else:
			_kharl_rally_ball.scale = Vector2(0.74, 0.72)
	_kharl_rally_ball.global_position = next_pos


func _step_kharl_chain_input(bits: int) -> void:
	if opponent == null or opponent.health <= 0.0:
		_end_kharl_chain(false)
		return
	_step_kharl_rally_ball_visual()
	if _kharl_feedback_frames > 0:
		_kharl_feedback_frames -= 1
	if kharl_chain_grace > 0:
		kharl_chain_grace -= 1
		_update_kharl_prompt_ui()
		return
	kharl_chain_timer -= 1
	_update_kharl_prompt_ui()
	if kharl_chain_timer <= 0:
		if not suppress_rollback_fx:
			AudioManager.play_sfx(&"block", -1.0, 0.65)
		_end_kharl_chain(true)
		return
	var pressed := bits & (~prev_input_bits)
	# Fully deterministic rollback-safe trigger: SPACE (default burst_macro -> L+H+S) OR Light/Heavy/Seize/Jump!
	var trigger_pressed := ((pressed & (InputSource.LIGHT | InputSource.HEAVY | InputSource.SEIZE | InputSource.UP)) != 0)
	if not trigger_pressed:
		return
	var prog := clampf(1.0 - (float(kharl_chain_timer) / float(maxi(1, kharl_chain_max_timer))), 0.0, 1.0)
	if prog >= 0.56 and prog <= 0.98:
		var is_perfect := (prog >= 0.72 and prog <= 0.88)
		kharl_last_perfect = is_perfect
		_kharl_feedback_text = "PERFECT! +DMG" if is_perfect else "GOOD!"
		_kharl_feedback_frames = 18
		kharl_chain_hits += 1
		_kharl_swing_frames = 14
		kharl_topspin_stacks = mini(3, kharl_topspin_stacks + 1)
		add_meter(3.5 if is_perfect else 2.0)
		if sprite != null and sprite.sprite_frames != null:
			var sw_anim := &"skill_ground" if (kharl_chain_hits % 2 == 0) else &"skill_forward"
			if sprite.sprite_frames.has_animation(sw_anim):
				sprite.play(sw_anim)
				sprite.frame = 0
		if opponent != null:
			opponent._flash_visual(Color(0.32, 0.88, 1.0) if is_perfect else Color(1.0, 0.65, 0.25))
		kharl_chain_shot.emit(self, kharl_chain_hits)
		if not kharl_chain_active or opponent == null or opponent.health <= 0.0:
			return
		_next_kharl_prompt()
	else:
		# Pressed too early before the sweet-spot zone — whiff & end rally!
		if not suppress_rollback_fx:
			AudioManager.play_sfx(&"block", -1.0, 0.60)
		_end_kharl_chain(false)


## Resolves a single Kharl [SPACE] Rally shot against this defender:
## Blockable when holding Back/Block, drains heavy Guard Gauge (PERFECT = 36, GOOD = 18),
## shatters into GUARD BREAK! crumple when guard hits 0, and awards heavy PERFECT! bonus damage unblocked!
func receive_kharl_rally_hit(attacker: Fighter, hits: int, is_perfect: bool) -> Dictionary:
	var away := 1.0 if sim_pos.x >= attacker.sim_pos.x else -1.0
	var is_guard_broken_target := (state_machine.state == StateMachine.State.PARRIED)
	var can_block := (health > 0.0) and (not is_guard_broken_target) and blocks_attack_height(&"mid")
	if can_block:
		# Blockable! Deals chip damage + heavy Guard Gauge drain (PERFECT shreds 36% guard -> breaks in 2-3 hits!)
		var chip := 2.5 if is_perfect else 1.5
		health = maxf(1.0, health - chip)
		health_changed.emit(self, health)
		var gdmg := (36.0 if is_perfect else 18.0) + minf(8.0, float(hits - 1) * 1.5)
		guard_health = maxf(0.0, guard_health - gdmg)
		_guard_regen_delay = Balance.GUARD_REGEN_DELAY_FRAMES
		if guard_health <= 0.0:
			# GUARD BREAK! Shatters guard into 38f crumple stun wide open for next rally smash!
			guard_health = guard_max * 0.65
			guard_changed.emit(self, guard_health, guard_max)
			attacker.match_guard_crushes += 1
			_cancel_attack()
			_clear_chord()
			_clear_parry_hold()
			_blockstun_frames = 0
			hurtbox.set_crouching(false)
			_stun_frames = 38
			sim_vel.x = away * 95.0
			state_machine.force(StateMachine.State.PARRIED)
			_flash_visual(Color(1.0, 0.45, 0.14))
			var shatter_dmg := 6.0 if is_perfect else 3.5
			health = maxf(1.0, health - shatter_dmg)
			health_changed.emit(self, health)
			_play_hit(&"hit_guard_crush", 1.0, 1.0)
			_play_hurt_voice(true)
			guard_crushed.emit()
			attacker._kharl_feedback_text = "GUARD BREAK!"
			attacker._kharl_feedback_frames = 22
			return {"blocked": true, "guard_broken": true, "damage": chip + shatter_dmg}
		guard_changed.emit(self, guard_health, guard_max)
		var blk_state := StateMachine.State.CROUCH_BLOCK if _holding_down_back else StateMachine.State.BLOCK
		state_machine.force(blk_state)
		hurtbox.set_crouching(_holding_down_back)
		_blockstun_frames = maxi(_blockstun_frames, 16 if is_perfect else 12)
		sim_vel.x = away * Balance.BLOCK_PUSHBACK * (0.78 if is_perfect else 0.58)
		_play_hit(&"shield_block" if data.id in SHIELD_CHAMPIONS else &"block", 1.12 if is_perfect else 1.0, -0.5)
		_flash_visual(Color(1.0, 0.72, 0.28) if is_perfect else Color(0.88, 0.92, 1.0))
		return {"blocked": true, "guard_broken": false, "damage": chip}

	# Unblocked hit! PERFECT timing grants big bonus damage + streak scaling (and +25% vs Guard-Broken crumple!)
	var streak := mini(hits - 1, 6)
	var dmg := (14.5 + float(streak) * 1.5) if is_perfect else (7.5 + float(streak) * 0.5)
	if is_guard_broken_target:
		dmg *= 1.25
	health = maxf(0.0, health - dmg)
	health_changed.emit(self, health)
	_flash_visual(Color(1.0, 0.72, 0.22) if is_perfect else Color(1.0, 0.48, 0.16))
	combo_taken += 1
	attacker.match_damage_dealt += dmg
	attacker.match_max_combo = maxi(attacker.match_max_combo, combo_taken)
	hit_landed.emit(attacker, self, dmg, false, &"skill_forward", false, combo_taken)
	if health <= 0.0:
		# Proper K.O. knockdown launch -> flat KO pose on floor (never dies standing up!)
		chain_locked = false
		_cancel_attack()
		_clear_chord()
		_clear_parry_hold()
		_blockstun_frames = 0
		hurtbox.set_crouching(false)
		_knock_down(away)
		_play_hurt_voice(true)
		sync_visuals()
	else:
		# Knock enemy upward & juggle them under gravity on every unblocked rally shot!
		_cancel_attack()
		_clear_chord()
		_clear_parry_hold()
		_blockstun_frames = 0
		hurtbox.set_crouching(false)
		var pop_y := -680.0 if is_perfect else -540.0
		if sim_pos.y < Balance.FLOOR_Y - 220.0:
			pop_y = -340.0 if is_perfect else -260.0
		sim_vel = Vector2(away * (78.0 if is_perfect else 56.0), pop_y)
		grounded = false
		_stun_frames = maxi(_stun_frames, 48 if is_perfect else 42)
		state_machine.force(StateMachine.State.HITSTUN)
		_play_hurt_voice(is_perfect)
	return {"blocked": false, "guard_broken": false, "damage": dmg}


func _end_kharl_chain(apply_release_kb: bool) -> void:
	kharl_chain_active = false
	kharl_chain_grace = 0
	_kharl_space_was_down = false
	_kharl_feedback_frames = 0
	if kharl_chain_label != null:
		kharl_chain_label.visible = false
	if kharl_chain_ring != null:
		kharl_chain_ring.visible = false
	if _kharl_rally_ball != null and is_instance_valid(_kharl_rally_ball):
		_kharl_rally_ball.visible = false
	if opponent != null and opponent.chain_locked:
		opponent.chain_locked = false
		if apply_release_kb and opponent.health > 0.0:
			var kb := 1.0 if opponent.sim_pos.x >= sim_pos.x else -1.0
			opponent.sim_vel = Vector2(kb * 380.0, -320.0)
			opponent.grounded = false

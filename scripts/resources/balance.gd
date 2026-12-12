class_name Balance
extends RefCounted
## Every tuning number from Design Plan v3+ lives here. All combat durations
## are counted in 60 Hz frames (Section 13.3 deterministic simulation rules).

# Simulation tick (Section 13.3)
const TICK_RATE := 60
const DT := 1.0 / 60.0

# Arena & Spacing (tuned for 2x 192x128 pixel sprites so bodies never overlap)
const ARENA_WIDTH := 1600.0
const WALL_THICKNESS := 40.0
const FLOOR_Y := 620.0
const SCREEN_WIDTH := 1280.0
const MAX_SEPARATION := 960.0 # keeps both fighters comfortably framed at closer 1.14x-1.28x camera zoom
const SPAWN_OFFSET := 190.0 # fighters start at tight arcade mid-distance
const BODY_HALF_WIDTH := 42.0 # minimum grounded centre-to-centre gap = 84 px (matches torso width!)
const HURTBOX_STAND_SIZE := Vector2(86.0, 166.0)
const HURTBOX_CROUCH_SIZE := Vector2(88.0, 112.0)

# Rounds (counted in 60 Hz frames; *_TIME constants are visual tween hints only)
const START_HEALTH := 220
const ROUND_TIME := 99
const ROUND_TIME_FRAMES := ROUND_TIME * TICK_RATE
const ROUNDS_TO_WIN := 3
const MAX_DRAW_REPLAYS := 2
const INTRO_CARD_FRAMES := 120 # 2.0 s
const BANNER_FRAMES := 96 # 1.6 s
const ROUND_END_FRAMES := 144 # 2.4 s
const CUTIN_FRAMES := 54 # 0.90 s dramatic Ultimate side cut-in freeze (Section 8)
const INTRO_CARD_TIME := 2.0
const BANNER_TIME := 1.6
const ROUND_END_TIME := 2.4

# Ultimate bar (tuned so Ultimates feel earned & strategic, while Rush Cancels stay accessible!)
const METER_MAX := 100.0
const ULTIMATE_COST := 100.0
const METER_GAIN_GLOBAL_SCALE := 1.12 # responsive arcade Ultimate pace (~1-2 Ultimates per round!)
const COMBO_METER_SCALING := [1.0, 0.90, 0.80, 0.72, 0.64, 0.58] # rewards full combos cleanly without infinite dump
## Kei's Monster Form (King Crimson) damage boost: applies to his melee, his skills/projectiles AND the Ultimate Clash cleaves.
const KEI_MONSTER_DAMAGE_MULT := 1.5
const RUSH_CANCEL_COST := 20.0 # SF6 Drive-Rush-style forward dash-cancel on hit
const METER_GAIN_LIGHT := 4.5
const METER_GAIN_HEAVY := 8.0
const METER_GAIN_SEIZE := 10.0
const METER_GAIN_SKILL := 7.8
const METER_GAIN_PARRY := 14.5
const METER_GAIN_BLOCKED_ATTACKER := 2.0
const METER_GAIN_BLOCKED_DEFENDER := 4.5
const METER_PER_DAMAGE_TAKEN := 0.24 # comeback meter on damage taken (further scaled by METER_GAIN_GLOBAL_SCALE)

# Damage, chip, combos & counter-hits (balanced for 220 HP Mortals / 280 HP Gods)
const CHIP_RATIO := 0.14
const ULTIMATE_CHIP_RATIO := 0.35
const DAMAGE_BY_RATING := [0.90, 0.95, 1.00, 1.04, 1.08]
const COMBO_SCALING := [1.0, 0.88, 0.76, 0.64, 0.52, 0.42, 0.34]
const COUNTER_DAMAGE_MULT := 1.25
const COUNTER_EXTRA_HITSTUN := 7

# Hitstop (crisp SF6/Tekken impact freeze frames; snappier lights/skills, chunky heavies/ultimates!)
const HITSTOP_LIGHT := 3
const HITSTOP_HEAVY := 6
const HITSTOP_SKILL := 5
const HITSTOP_PARRY := 9
const HITSTOP_COUNTER := 8
const HITSTOP_ULTIMATE := 11

# Blockstun frames & Real Guard Gauge (authentic fighting-game frame advantage & guard break!)
const BLOCKSTUN_LIGHT := 11
const BLOCKSTUN_HEAVY := 16
const BLOCKSTUN_SKILL := 17
const BLOCKSTUN_ULTIMATE := 22
const GUARD_MAX := 100.0
const GUARD_REGEN_DELAY_FRAMES := 90 # 1.5s out of blockstun before guard bar regenerates
const GUARD_REGEN_PER_TICK := 0.42
const GUARD_DMG_LIGHT := 7.0
const GUARD_DMG_HEAVY := 15.0
const GUARD_DMG_SKILL := 20.0
const GUARD_DMG_BREAKER := 46.0
const GUARD_DMG_ULTIMATE := 28.0
const THROW_INVULN_FRAMES := 5 # grace after blockstun / hitstun / wakeup / tech (prevents unblockable tick-throws!)
const PARRY_COOLDOWN_FRAMES := 14 # prevents zero-risk permanent parry by mashing Back

# Air-juggle & Wall-Bounce physics (silky synchronized DBFZ / Tekken air-combos!)
const AIR_JUGGLE_POP := Vector2(105.0, -640.0)
const WALL_BOUNCE_VEL := Vector2(265.0, -780.0)

# Input cancels, anti-spam punish, landing recovery, parry & seize
const CHORD_BUFFER_FRAMES := 0 # ZERO input lag! Normals fire on Frame 1; startup-cancel upgrades F+G / F+H / G+H!
const SKILL_CANCEL_WINDOW_FRAMES := 12 # forgiving 200ms window where 2nd chord button seamlessly upgrades to F+G / F+H / G+H
const COMBO_CANCEL_EXTRA_FRAMES := 17 # generous recovery cancel window on hit OR block!
const SPAM_MEMORY_FRAMES := 150 # 2.5 s decay window (only penalizes repetitive 3-4x identical spam, never real strings!)
const LANDING_RECOVERY_FRAMES := 8 # brisk landing recovery on whiffed/blocked dive attacks (0f on hit!)
const PARRY_WINDOW_FRAMES := 10 # ~0.167 s rewarding Perfect Parry window
const JUST_GUARD_WINDOW_FRAMES := 6 # tapping Block right as blockstun ends parries the next blockstring hit!
const PARRY_HOLD_THRESHOLD_FRAMES := 8 # quick deliberate parry tap only; normal guard checks never lock out!
const PARRY_LOCKOUT_FRAMES := 6
const PARRY_FAIL_ANIM_FRAMES := 5
const PARRY_SUCCESS_ANIM_FRAMES := 7
const PARRY_STAGGER_FRAMES := 30 # 0.50 s attacker stagger
const SEIZE_THROW_FRAMES := 22 # 0.37 s crisp throw animation before knockdown release
const SEIZE_TECH_WINDOW_FRAMES := 11 # ~0.18 s fair SF/Tekken throw-tech window
const SEIZE_TECH_RECOVERY_FRAMES := 10
const SEIZE_TECH_PUSHBACK := 320.0

# Skill cooldowns in frames (5 directional F+G skills: 4.5s-5.5s tactical SF6/Tekken pacing!)
const SKILL_COOLDOWNS := {
	&"skill_ground": 270,
	&"skill_forward": 300,
	&"skill_back": 330,
	&"skill_air": 300,
	&"skill_low": 300,
}

## Frame data for directional normals, seize, skills, and ultimate (60 Hz frames
## before speed-rating scaling).
## 5-Tier Street Fighter / Tekken Cancel Ladder:
##   Tier 1: Fast Light Starters (can 2-hit jab chain -> Tier 2 / 3 / 4 / 5)
##   Tier 2: Command Lights, Neutral Heavy & Shadow Step Linkers (-> Tier 3 / 4 / 5)
##   Tier 3: Heavy Finishers, Sweeps, Launchers & Breakers (-> Tier 4 / 5, or W Super-Jump on Launch!)
##   Tier 4: 5 Directional Signature Skills (WASD + F+G -> Tier 5 Ultimate!)
##   Tier 5: Ultimate Finisher (T)
const ATTACKS := {
	# --- Light (F) directional family (Tier 1 fast SF/Tekken starters; Forward+F = Tier 2 command linker) ---
	&"light": {
		"base_damage": 8.0, "startup": 4, "active": 5, "recovery": 8,
		"height": &"mid", "hitstun": 21, "reach_scale": 1.06,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT, "category": &"normal",
		"cancel_tier": 1, "rush_cancelable": true, "hitstop": HITSTOP_LIGHT,
		"anim": &"light", "move_cooldown": 0,
	},
	&"light_2": {
		"base_damage": 9.0, "startup": 4, "active": 5, "recovery": 9,
		"height": &"mid", "hitstun": 22, "reach_scale": 1.12,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT, "category": &"normal",
		"cancel_tier": 1, "rush_cancelable": true, "hitstop": HITSTOP_LIGHT,
		"lunge_speed": 140.0, "anim": &"light_2", "move_cooldown": 0,
	},
	&"light_3": {
		"base_damage": 11.0, "startup": 5, "active": 5, "recovery": 11,
		"height": &"mid", "hitstun": 25, "reach_scale": 1.18,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT + 1.5, "category": &"normal",
		"cancel_tier": 2, "rush_cancelable": true, "hitstop": HITSTOP_LIGHT + 1,
		"lunge_speed": 200.0, "anim": &"light_3", "move_cooldown": 0,
	},
	&"forward_light": {
		"base_damage": 10.0, "startup": 6, "active": 5, "recovery": 10,
		"height": &"mid", "hitstun": 25, "reach_scale": 1.20,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT + 2.0, "category": &"normal",
		"cancel_tier": 2, "rush_cancelable": true, "hitstop": HITSTOP_LIGHT + 1,
		"lunge_speed": 280.0, "anim": &"light", "move_cooldown": 0,
	},
	&"back_light": {
		"base_damage": 8.5, "startup": 5, "active": 5, "recovery": 9,
		"height": &"mid", "hitstun": 22, "reach_scale": 1.14,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT, "category": &"normal",
		"cancel_tier": 1, "rush_cancelable": true, "hitstop": HITSTOP_LIGHT,
		"lunge_speed": -175.0, "anim": &"parry", "move_cooldown": 0,
	},
	&"crouch_light": {
		"base_damage": 7.5, "startup": 4, "active": 5, "recovery": 8,
		"height": &"low", "hitstun": 21, "reach_scale": 1.08,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT, "category": &"normal",
		"cancel_tier": 1, "rush_cancelable": true, "hitstop": HITSTOP_LIGHT,
		"anim": &"crouch_light", "move_cooldown": 0,
	},
	&"jump_light": {
		"base_damage": 9.0, "startup": 5, "active": 9, "recovery": 8,
		"height": &"overhead", "hitstun": 26, "reach_scale": 1.16,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT, "category": &"normal",
		"cancel_tier": 1, "hitstop": HITSTOP_LIGHT,
		"air_only": true, "anim": &"light", "move_cooldown": 0,
	},
	# --- Heavy (G) directional family (Neutral G = Tier 2 linker; Directional Heavies = Tier 3 finishers/launchers!) ---
	&"heavy": {
		"base_damage": 14.5, "startup": 9, "active": 6, "recovery": 14,
		"height": &"mid", "hitstun": 28, "reach_scale": 1.18,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY, "category": &"normal",
		"cancel_tier": 2, "rush_cancelable": true, "hitstop": HITSTOP_HEAVY,
		"anim": &"heavy", "move_cooldown": 0,
	},
	&"heavy_2": {
		"base_damage": 16.0, "startup": 8, "active": 6, "recovery": 14,
		"height": &"mid", "hitstun": 28, "reach_scale": 1.24,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY, "category": &"normal",
		"cancel_tier": 2, "rush_cancelable": true, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 190.0, "anim": &"heavy_2", "move_cooldown": 0,
	},
	&"heavy_3": {
		"base_damage": 19.5, "startup": 10, "active": 6, "recovery": 18,
		"height": &"mid", "hitstun": 30, "reach_scale": 1.32,
		"knockdown": true, "wall_bounce": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY + 2.5, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY + 2,
		"lunge_speed": 260.0, "anim": &"heavy_3", "move_cooldown": 0,
	},
	&"forward_heavy": {
		"base_damage": 18.0, "startup": 12, "active": 6, "recovery": 19,
		"height": &"mid", "hitstun": 28, "reach_scale": 1.30,
		"knockdown": true, "wall_bounce": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY + 2.0, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 345.0, "anim": &"heavy", "move_cooldown": 0,
	},
	&"back_heavy": {
		"base_damage": 13.5, "startup": 8, "active": 7, "recovery": 16,
		"height": &"anti_air", "hitstun": 30, "reach_scale": 1.18,
		"knockdown": false, "launcher": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": -75.0, "anim": &"heavy", "move_cooldown": 0,
	},
	&"crouch_heavy": {
		"base_damage": 13.0, "startup": 9, "active": 6, "recovery": 16,
		"height": &"low", "hitstun": 26, "reach_scale": 1.20,
		"knockdown": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY - 1,
		"anim": &"crouch_heavy", "move_cooldown": 0,
	},
	&"jump_heavy": {
		"base_damage": 14.5, "startup": 7, "active": 10, "recovery": 11,
		"height": &"overhead", "hitstun": 30, "reach_scale": 1.26,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY, "category": &"normal",
		"cancel_tier": 2, "hitstop": HITSTOP_HEAVY,
		"air_only": true, "landing_lag": 6,
		"anim": &"heavy", "move_cooldown": 0,
	},
	# --- Seize / Tactical Arts (WASD + H — all 5 directions!) ---
	&"seize": {
		"base_damage": 19.0, "startup": 6, "active": 5, "recovery": 15,
		"height": &"grab", "hitstun": 0, "reach_scale": 1.0,
		"knockdown": true, "parriable": false, "is_grab": true,
		"meter_gain": METER_GAIN_SEIZE, "category": &"normal",
		"cancel_tier": 0, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 115.0, "anim": &"seize", "move_cooldown": 32,
	},
	&"grab_ground": {
		"base_damage": 22.0, "startup": 8, "active": 5, "recovery": 20,
		"height": &"grab", "hitstun": 0, "reach_scale": 1.0,
		"knockdown": true, "parriable": false, "is_grab": true, "is_command_grab": true,
		"meter_gain": METER_GAIN_SEIZE + 2.0, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 130.0, "anim": &"seize", "move_cooldown": 80,
	},
	&"grab_forward": {
		"base_damage": 23.0, "startup": 12, "active": 6, "recovery": 22,
		"height": &"grab", "hitstun": 0, "reach_scale": 1.0,
		"knockdown": true, "parriable": false, "is_grab": true, "is_command_grab": true,
		"meter_gain": METER_GAIN_SEIZE + 2.0, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_HEAVY + 1,
		"lunge_speed": 320.0, "anim": &"seize", "move_cooldown": 90,
	},
	&"grab_back": {
		"base_damage": 18.0, "startup": 7, "active": 5, "recovery": 18,
		"height": &"grab", "hitstun": 0, "reach_scale": 1.0,
		"knockdown": true, "parriable": false, "is_grab": true, "is_command_grab": true,
		"meter_gain": METER_GAIN_SEIZE, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 95.0, "anim": &"seize", "move_cooldown": 80,
	},
	&"grab_low": {
		"base_damage": 17.0, "startup": 9, "active": 5, "recovery": 20,
		"height": &"grab", "hitstun": 38, "reach_scale": 1.0,
		"knockdown": false, "launcher": true, "parriable": false, "is_grab": true, "is_command_grab": true,
		"meter_gain": METER_GAIN_SEIZE, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 140.0, "anim": &"seize", "move_cooldown": 95,
	},
	&"grab_air": {
		"base_damage": 20.0, "startup": 5, "active": 5, "recovery": 12,
		"height": &"grab", "hitstun": 0, "reach_scale": 1.0,
		"knockdown": true, "parriable": false, "is_grab": true, "is_command_grab": true,
		"meter_gain": METER_GAIN_SEIZE + 2.0, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 220.0, "landing_lag": 6, "anim": &"seize", "move_cooldown": 75,
	},
	&"forward_seize": {
		"base_damage": 16.0, "startup": 17, "active": 6, "recovery": 15,
		"height": &"overhead", "hitstun": 30, "reach_scale": 1.28,
		"knockdown": true, "guard_crush": true, "wall_bounce": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_SEIZE, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY + 1,
		"lunge_speed": 410.0, "anim": &"seize_throw", "move_cooldown": 24,
	},
	&"back_seize": {
		"base_damage": 10.5, "startup": 6, "active": 7, "recovery": 12,
		"height": &"mid", "hitstun": 24, "reach_scale": 1.32,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT + 4.0, "category": &"normal",
		"cancel_tier": 2, "hitstop": HITSTOP_LIGHT + 1,
		"lunge_speed": -520.0, "hop_vel": -300.0, "evade_invuln": 10,
		"anim": &"parry", "move_cooldown": 24,
	},
	&"crouch_seize": {
		"base_damage": 13.5, "startup": 8, "active": 7, "recovery": 13,
		"height": &"low", "hitstun": 26, "reach_scale": 1.28,
		"knockdown": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY,
		"lunge_speed": 335.0, "anim": &"crouch_heavy", "move_cooldown": 20,
	},
	&"jump_seize": {
		"base_damage": 15.0, "startup": 8, "active": 9, "recovery": 10,
		"height": &"overhead", "hitstun": 28, "reach_scale": 1.28,
		"knockdown": true, "wall_bounce": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY,
		"air_only": true, "dive_speed": 520.0, "landing_lag": LANDING_RECOVERY_FRAMES,
		"anim": &"skill_air", "move_cooldown": 20,
	},
	# --- F+H & G+H Combination Arts (full WASD x F/G/H arsenal!) ---
	&"feint_step": {
		"base_damage": 11.5, "startup": 5, "active": 6, "recovery": 10,
		"height": &"mid", "hitstun": 27, "reach_scale": 1.28,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_LIGHT + 5.0, "category": &"normal",
		"cancel_tier": 2, "rush_cancelable": true, "hitstop": HITSTOP_LIGHT + 2,
		"lunge_speed": 520.0, "evade_invuln": 8, "anim": &"skill_ground", "move_cooldown": 18,
	},
	&"power_launcher": {
		"base_damage": 15.5, "startup": 11, "active": 7, "recovery": 18,
		"height": &"mid", "hitstun": 38, "reach_scale": 1.24,
		"knockdown": false, "launcher": true, "super_launch": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_HEAVY + 2.0, "category": &"normal",
		"cancel_tier": 3, "hitstop": HITSTOP_HEAVY + 1,
		"lunge_speed": 195.0, "anim": &"heavy", "move_cooldown": 22,
	},
	# --- 5 Directional Skills (WASD + F+G chords — Tier 4, cancelable into Ultimate!) ---
	&"skill_ground": {
		"base_damage": 17.0, "startup": 9, "active": 7, "recovery": 16,
		"height": &"mid", "hitstun": 28, "reach_scale": 1.38,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_SKILL, "category": &"skill",
		"cancel_tier": 4, "rush_cancelable": true, "hitstop": HITSTOP_SKILL,
		"lunge_speed": 210.0, "anim": &"skill_ground", "move_cooldown": 0,
	},
	&"skill_forward": {
		"base_damage": 19.0, "startup": 11, "active": 9, "recovery": 18,
		"height": &"mid", "hitstun": 28, "reach_scale": 1.42,
		"knockdown": true, "guard_crush": false, "wall_bounce": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_SKILL + 2.0, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_SKILL + 1,
		"lunge_speed": 470.0, "anim": &"heavy", "move_cooldown": 0,
	},
	&"skill_back": {
		"base_damage": 14.5, "startup": 7, "active": 8, "recovery": 14,
		"height": &"mid", "hitstun": 26, "reach_scale": 1.46,
		"knockdown": false, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_SKILL, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_SKILL,
		"lunge_speed": -520.0, "hop_vel": -270.0, "evade_invuln": 11,
		"anim": &"skill_ground", "move_cooldown": 0,
	},
	&"skill_air": {
		"base_damage": 16.5, "startup": 8, "active": 10, "recovery": 13,
		"height": &"overhead", "hitstun": 26, "reach_scale": 1.26,
		"knockdown": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_SKILL, "category": &"skill",
		"cancel_tier": 4, "hitstop": HITSTOP_SKILL,
		"air_only": true, "landing_lag": LANDING_RECOVERY_FRAMES, "anim": &"skill_air", "move_cooldown": 0,
	},
	&"skill_low": {
		"base_damage": 15.0, "startup": 10, "active": 7, "recovery": 15,
		"height": &"low", "hitstun": 32, "reach_scale": 1.30,
		"knockdown": false, "launcher": true, "parriable": true, "is_grab": false,
		"meter_gain": METER_GAIN_SKILL, "category": &"skill",
		"cancel_tier": 4, "rush_cancelable": true, "hitstop": HITSTOP_SKILL,
		"lunge_speed": 155.0, "anim": &"skill_low", "move_cooldown": 0,
	},
	# --- Ultimate (T — Tier 5 Super Cancel Finisher with Dynamic Movement Choreography!) ---
	&"ultimate": {
		"base_damage": 54.0, "startup": 14, "active": 24, "recovery": 20,
		"height": &"mid", "hitstun": 0, "reach_scale": 1.65,
		"knockdown": true, "parriable": false, "is_grab": false,
		"meter_gain": 0.0, "flat_damage": true, "chip_ratio": ULTIMATE_CHIP_RATIO,
		"category": &"ultimate", "cancel_tier": 5, "hitstop": HITSTOP_ULTIMATE,
		"lunge_speed": 280.0, "anim": &"ultimate", "move_cooldown": 0,
	},
}

# Movement (snappy SF6/Tekken feel: brisk walk, crisp arc jump, fast double-tap dash + quick-rise!)
const WALK_SPEED_BASE := 285.0
const WALK_SPEED_PER_RATING := 42.0
const BACKWALK_SCALE := 0.90
const REACH_BASE := 58.0
const REACH_PER_RATING := 13.0
const TIMING_SCALE_BY_SPEED := [1.14, 1.05, 1.00, 0.93, 0.86]
const GRAVITY := 4100.0
const JUMP_VELOCITY := -1130.0
const DOUBLE_JUMP_VELOCITY := -980.0 # mid-air second jump to vault over opponents & corners!
const JUMP_FORWARD_SPEED := 375.0
const AIR_DRIFT_ACCEL := 1250.0
const AIR_MAX_SPEED := 395.0
const DASH_TAP_WINDOW_FRAMES := 17 # forgiving SF6/Tekken double-tap window (0.28 s)
const DASH_FRAMES := 11
const DASH_COOLDOWN_FRAMES := 5
const DASH_FORWARD_SPEED := 790.0
const DASH_BACK_SPEED := 680.0
const BACKDASH_INVULN_FRAMES := 6 # crisp Tekken backdash evade frames!
const INPUT_BUFFER_FRAMES := 13 # buttery SF6/Tekken 13-frame buffer (~216ms, captures chords during hitstop too!)
const GROUND_FRICTION := 3200.0
const KNOCKDOWN_FRAMES := 30 # 0.50 s snappy knockdown (or instant Tekken Quick-Rise on button tap!)
const GETUP_FRAMES := 13 # 0.22 s brisk recovery (no ghost frames while already standing!)
const WAKEUP_INVULN_FRAMES := 2 # crisp 2f anti-unblockable grace (immediately cleared on attack so meaty skills connect!)
const BURST_METER_COST := 50.0 # High-stakes Burst Escape / Guard Reversal (10s CD, 50% Meter!)
const BURST_PUSHBACK := 540.0
const CORNER_WALL_BOUNCE_X := 240.0
const JUMP_LAND_GRACE_FRAMES := 2 # 0.033 s crisp landing snap
const HIT_PUSHBACK := 215.0
const BLOCK_PUSHBACK := 175.0
const PARRY_PUSHBACK := 145.0
const KNOCKDOWN_LAUNCH := Vector2(325.0, -455.0)
const ANTI_AIR_LAUNCH := Vector2(125.0, -980.0)
const SUPER_LAUNCH := Vector2(110.0, -1240.0) # G+H sky launcher for high anime air-juggle combos!

# Per-champion kit specializations so every warrior plays & feels unmistakable!
const CHAMPION_KITS := {
	&"zeus": {
		"skill_ground_lunge": 90.0, "skill_forward_lunge": 620.0, "skill_back_lunge": -560.0,
		"skill_air_dive": 540.0, "skill_low_lunge": 110.0,
		"damage_bonus": 1.05, "reach_bonus": 10.0,
	},
	&"leonidas": {
		"skill_ground_lunge": 460.0, "skill_forward_lunge": 540.0, "skill_back_lunge": -320.0,
		"skill_air_dive": 560.0, "skill_low_lunge": 220.0,
		"forward_heavy_armor": true, "reach_bonus": 20.0,
	},
	&"julius_caesar": {
		"skill_ground_lunge": 290.0, "skill_forward_lunge": 460.0, "skill_back_lunge": -420.0,
		"skill_air_dive": 500.0, "skill_low_lunge": 140.0,
		"reach_bonus": 4.0,
	},
	&"ragnar": {
		"skill_ground_lunge": 120.0, "skill_forward_lunge": 500.0, "skill_back_lunge": -420.0,
		"skill_air_dive": 580.0, "skill_low_lunge": 190.0,
		"forward_heavy_armor": true,
	},
	&"musashi": {
		"skill_ground_lunge": 320.0, "skill_forward_lunge": 620.0, "skill_back_lunge": -520.0,
		"skill_air_dive": 460.0, "skill_low_lunge": 260.0,
		"reach_bonus": 12.0,
	},
	&"lapu_lapu": {
		"skill_ground_lunge": 280.0, "skill_forward_lunge": 520.0, "skill_back_lunge": -480.0,
		"skill_air_dive": 520.0, "skill_low_lunge": 240.0,
		"reach_bonus": 6.0,
	},
	&"crazy_horse": {
		"skill_ground_lunge": 380.0, "skill_forward_lunge": 620.0, "skill_back_lunge": -480.0,
		"skill_air_dive": 540.0, "skill_low_lunge": 260.0,
		"reach_bonus": 4.0,
	},
	&"simo_hayha": {
		"skill_ground_lunge": -120.0, "skill_forward_lunge": 520.0, "skill_forward_hop": -500.0,
		"skill_back_lunge": -580.0, "skill_back_hop": -290.0,
		"skill_air_dive": -160.0, "skill_low_lunge": -110.0,
		"reach_bonus": 4.0,
	},
	&"nai_khanom_tom": {
		"skill_ground_lunge": 490.0, "skill_forward_lunge": 580.0, "skill_back_lunge": -480.0,
		"skill_air_dive": 560.0, "skill_low_lunge": 310.0,
	},
	&"thor": {
		"skill_ground_lunge": 140.0, "skill_forward_lunge": 560.0, "skill_back_lunge": -440.0,
		"skill_air_dive": 620.0, "skill_low_lunge": 180.0,
		"forward_heavy_armor": true, "damage_bonus": 1.06, "reach_bonus": 8.0,
	},
	&"susanoo": {
		"skill_ground_lunge": 240.0, "skill_forward_lunge": 620.0, "skill_back_lunge": -520.0,
		"skill_air_dive": 520.0, "skill_low_lunge": 200.0,
		"damage_bonus": 1.04, "reach_bonus": 10.0,
	},
	&"anubis": {
		"skill_ground_lunge": 120.0, "skill_forward_lunge": 560.0, "skill_back_lunge": -540.0,
		"skill_air_dive": 540.0, "skill_low_lunge": 140.0,
		"damage_bonus": 1.04, "reach_bonus": 10.0,
	},
	&"magellan": {
		"skill_ground_lunge": 240.0, "skill_forward_lunge": 540.0, "skill_back_lunge": -500.0,
		"skill_air_dive": 480.0, "skill_low_lunge": 180.0,
		"reach_bonus": 4.0,
	},
	&"genghis_khan": {
		"skill_ground_lunge": 360.0, "skill_forward_lunge": 620.0, "skill_back_lunge": -460.0,
		"skill_air_dive": 540.0, "skill_low_lunge": 240.0,
		"forward_heavy_armor": true, "reach_bonus": 6.0,
	},
	&"sun_tzu": {
		"skill_ground_lunge": 220.0, "skill_forward_lunge": 520.0, "skill_back_lunge": -540.0,
		"skill_air_dive": 480.0, "skill_low_lunge": 180.0,
		"reach_bonus": 12.0,
	},
	&"jack_the_ripper": {
		"skill_ground_lunge": 480.0, "skill_forward_lunge": 660.0, "skill_back_lunge": -580.0,
		"skill_air_dive": 580.0, "skill_low_lunge": 320.0,
		"reach_bonus": 0.0,
	},
	&"joan_of_arc": {
		"skill_ground_lunge": 340.0, "skill_forward_lunge": 560.0, "skill_back_lunge": -420.0,
		"skill_air_dive": 540.0, "skill_low_lunge": 220.0,
		"forward_heavy_armor": true, "reach_bonus": 14.0,
	},
	&"wojtek": {
		"skill_ground_lunge": 60.0, "skill_forward_lunge": 660.0, "skill_back_lunge": -220.0,
		"skill_air_dive": 680.0, "skill_low_lunge": 0.0,
		"forward_heavy_armor": true, "reach_bonus": 4.0,
	},
	&"poseidon": {
		"skill_ground_lunge": 260.0, "skill_forward_lunge": 580.0, "skill_back_lunge": -480.0,
		"skill_air_dive": 580.0, "skill_low_lunge": 200.0,
		"damage_bonus": 1.04, "forward_heavy_armor": true, "reach_bonus": 14.0,
	},
	&"dev_king": {
		"skill_ground_lunge": 360.0, "skill_forward_lunge": 640.0, "skill_back_lunge": -440.0,
		"skill_air_dive": 560.0, "skill_low_lunge": 260.0,
		"forward_heavy_armor": true, "reach_bonus": 0.0,
	},
	&"dev_kharl": {
		"skill_ground_lunge": 220.0, "skill_forward_lunge": 460.0, "skill_back_lunge": -480.0,
		"skill_air_dive": 520.0, "skill_low_lunge": 240.0,
		"reach_bonus": 0.0,
	},
	&"dev_jenny": {
		"skill_ground_lunge": 180.0, "skill_forward_lunge": 560.0, "skill_back_lunge": -480.0,
		"skill_air_dive": 440.0, "skill_low_lunge": 220.0,
		"reach_bonus": 0.0,
	},
}

# Signature Passive catalog (every champion has a distinct fighting-game passive!)
const CHAMPION_PASSIVES := {
	&"simo_hayha": {"name": "WHITE DEATH", "desc": "5-round Mosin mag (Double-Tap ↓ to reload; ←+U+I SMG costs 0 ammo); Long/Deadeye hits (≥420px) deal +15%–28% dmg (-14% point-blank)!"},
	&"ragnar": {"name": "BERSERKER BLOOD", "desc": "True Grappler (+18% grab reach & armor); heals +4 HP on grabs & gains +15% dmg / +25% Meter below 50% HP"},
	&"leonidas": {"name": "SPARTAN PHALANX", "desc": "-35% chip, +40% guard meter, & +18% Riposte (+4 HP on Shield Counter/Reflect)"},
	&"julius_caesar": {"name": "IMPERIAL COMMAND", "desc": "Every 4th hit (+14% dmg, +8 Meter, -1.0s CD) & Legionary Assist hits (+14% follow-up, +6 Meter, -0.8s CD) fuel setplay"},
	&"musashi": {"name": "VOID PRECISION", "desc": "Counter-hits & Crumple Punishes deal +20% dmg, +4f stun, +8 Meter, & -0.75s skill CDs"},
	&"lapu_lapu": {"name": "MACTAN DEFIANCE", "desc": "+18% aerial/anti-air dmg, swift dash recovery, & +5 Meter / -0.4s CD on aerial hits"},
	&"nai_khanom_tom": {"name": "EIGHT LIMBS FLOW", "desc": "4+ hit combos gain +12% dmg & +4 Meter/hit; Tiger Phantom Lunge heals +4 HP & -0.5s CD"},
	&"crazy_horse": {"name": "UNBROKEN WIND", "desc": "+10% move speed, +14% advancing/cross-up dmg, & +6 Meter / -0.6s CD on Cross-Up Dash"},
	&"zeus": {"name": "OLYMPUS SOVEREIGN", "desc": "Steady neutral meter charge and +14% Lightning Skill & Ultimate damage"},
	&"thor": {"name": "STORMFORGED", "desc": "True Grappler (+18% grab reach & armor); +18% guard chip & +5 HP on Guard-Crush or Wall-Bounce"},
	&"susanoo": {"name": "TEMPEST EDGE", "desc": "Landing Skills shaves 0.75s off other skill CDs & empowers follow-up combos (+12% dmg)"},
	&"anubis": {"name": "SCALES OF MA'AT", "desc": "+12% Skill & Ultimate dmg and siphons 16% of unblocked Skill/Ult damage as HP (up to +14 HP/hit)"},
	&"magellan": {"name": "ARMADA SALVO", "desc": "Mid/long shots & strikes deal +14% dmg; Back-Hop Pistol hits grant +6 Meter & -0.6s CDs"},
	&"genghis_khan": {"name": "KHAN'S MOMENTUM", "desc": "Advancing strikes & 3+ hit combos gain +10% dmg and +3 Meter per hit"},
	&"sun_tzu": {"name": "ART OF WAR", "desc": "+18% dmg on Counter-Hits & Empty Fort Ripostes (+10% Skills/Ult); landing Skills shaves 0.75s CD & +7 Meter"},
	&"jack_the_ripper": {"name": "WHITECHAPEL MIST", "desc": "Glass Cannon (175 HP): +8% speed, higher combo floor, 3+ hit combos deal +14% bleed-burst dmg; Shadow-Blink shaves 0.6s off CDs"},
	&"joan_of_arc": {"name": "ORLEANS BANNER", "desc": "+16% Holy Riposte dmg after blocking or Guard Riposte (+8% Skills/Ult), +3 HP on Skill/Ult hit, & -25% chip taken"},
	&"wojtek": {"name": "22ND SUPPLY ORDNANCE", "desc": "True Grappler holding 3 Brass Shells (starts w/ 2): U+I/←+U+I/→+U+O spend 1; Bear Hug (+1) & Resupply ↓+U+I (+2, +10 HP) grant 6s High Morale (+12% dmg & U+I Armor)!"},
	&"poseidon": {"name": "ABYSSAL TIDE", "desc": "True Grappler (+18% grab reach & armor); Trident & Wave skills deal +14% dmg & +18% guard chip"},
	&"dev_kei": {"name": "CRIMSON OVERDRIVE", "desc": "+15% Crimson dmg, +3.5 HP skill siphon, homing blasts, & <35% HP Crimson Awakening (+45% instant Ult meter)!"},
	&"dev_king": {"name": "PHANTOM SLIP + RHYTHM FLOW", "desc": "32% chance to auto-slip & counter-punch when comboed (2+ hits); 3+ hit combos keep 0.42 scaling floor!"},
	&"dev_kharl": {"name": "TOPSPIN OVERDRIVE", "desc": "Homing ping-pong balls speed up +10% per hit (max +30%), refund +2 meter, and power [SPACE] Rhythm Rally Chains!"},
	&"dev_jenny": {"name": "ALTITUDE ACE", "desc": "0.85x gravity + double feather-hop; the higher Jenny jumps, the stronger her homing shuttlecocks (+45% max)!"},
	&"dev_hans": {"name": "PEAK PUMP OVERLORD", "desc": "Untouchable flex poses stack Pump (max 5, +6% dmg/stack) with golden sky beams and overhead slam throws!"},
}

# Home-Turf Map Advantage: every champion gains a signature battlefield buff on their homeland!
const STAGE_HOME_TURF := {
	&"ancient_arena": {
		"champions": [&"julius_caesar"],
		"tag": "HOME TURF",
		"desc": "+8% Damage & Guard Poise",
		"damage_mult": 1.08,
		"guard_mult": 1.15,
	},
	&"mythic_summit": {
		"champions": [&"zeus"],
		"tag": "HOME TURF",
		"desc": "+12% Super Meter Gain",
		"meter_mult": 1.12,
	},
	&"mactan_shore": {
		"champions": [&"lapu_lapu"],
		"tag": "HOME TURF",
		"desc": "+8% Speed & +10% Meter",
		"speed_mult": 1.08,
		"meter_mult": 1.10,
	},
	&"winter_forest": {
		"champions": [&"simo_hayha"],
		"tag": "HOME TURF",
		"desc": "+8% Damage & -10% Cooldowns",
		"damage_mult": 1.08,
		"cd_mult": 0.90,
	},
	&"viking_fjord": {
		"champions": [&"ragnar"],
		"tag": "HOME TURF",
		"desc": "+8% Heavy/Skill Damage",
		"heavy_damage_mult": 1.08,
		"rage_threshold": 0.30,
	},
	&"kyoto_shrine": {
		"champions": [&"musashi"],
		"tag": "HOME TURF",
		"desc": "-15% Cooldowns & +6% Speed",
		"cd_mult": 0.85,
		"speed_mult": 1.06,
	},
	&"great_plains": {
		"champions": [&"crazy_horse"],
		"tag": "HOME TURF",
		"desc": "+10% Dash & +8% Damage",
		"dash_mult": 1.10,
		"damage_mult": 1.08,
	},
	&"ayutthaya_ring": {
		"champions": [&"nai_khanom_tom"],
		"tag": "HOME TURF",
		"desc": "+12% Meter & +6% Speed",
		"meter_mult": 1.12,
		"speed_mult": 1.06,
	},
	&"duat_temple": {
		"champions": [&"anubis"],
		"tag": "HOME TURF",
		"desc": "+12% Meter & +6% Skill Damage",
		"meter_mult": 1.12,
		"heavy_damage_mult": 1.06,
	},
	&"thermopylae_pass": {
		"champions": [&"leonidas"],
		"tag": "HOME TURF",
		"desc": "+8% Damage & +15% Guard Poise",
		"damage_mult": 1.08,
		"guard_mult": 1.15,
	},
	&"magellan_strait": {
		"champions": [&"magellan"],
		"tag": "HOME TURF",
		"desc": "+8% Speed & -12% Cooldowns",
		"speed_mult": 1.08,
		"cd_mult": 0.88,
	},
	&"mongol_steppe": {
		"champions": [&"genghis_khan"],
		"tag": "HOME TURF",
		"desc": "+10% Dash & +8% Damage",
		"dash_mult": 1.10,
		"damage_mult": 1.08,
	},
	&"wu_pavilion": {
		"champions": [&"sun_tzu"],
		"tag": "HOME TURF",
		"desc": "-15% Cooldowns & +10% Meter",
		"cd_mult": 0.85,
		"meter_mult": 1.10,
	},
	&"whitechapel_alley": {
		"champions": [&"jack_the_ripper"],
		"tag": "HOME TURF",
		"desc": "+8% Speed & +10% Dash",
		"speed_mult": 1.08,
		"dash_mult": 1.10,
	},
	&"orleans_ramparts": {
		"champions": [&"joan_of_arc"],
		"tag": "HOME TURF",
		"desc": "+15% Guard Poise & +10% Meter",
		"guard_mult": 1.15,
		"meter_mult": 1.10,
	},
	&"monte_cassino": {
		"champions": [&"wojtek"],
		"tag": "HOME TURF",
		"desc": "+10% Heavy Damage & +12% Guard",
		"heavy_damage_mult": 1.10,
		"guard_mult": 1.12,
	},
	&"sunken_atlantis": {
		"champions": [&"poseidon"],
		"tag": "HOME TURF",
		"desc": "+12% Meter & -12% Cooldowns",
		"meter_mult": 1.12,
		"cd_mult": 0.88,
	},
	&"asgard_bifrost": {
		"champions": [&"thor"],
		"tag": "HOME TURF",
		"desc": "+8% Heavy/Skill Damage",
		"heavy_damage_mult": 1.08,
		"rage_threshold": 0.30,
	},
	&"takamagahara_storm": {
		"champions": [&"susanoo"],
		"tag": "HOME TURF",
		"desc": "-15% Cooldowns & +8% Skill Damage",
		"cd_mult": 0.85,
		"heavy_damage_mult": 1.08,
	},
}

static func home_turf_for(stage_id: StringName, warrior_id: StringName) -> Dictionary:
	if not STAGE_HOME_TURF.has(stage_id):
		return {}
	var info: Dictionary = STAGE_HOME_TURF[stage_id]
	var champs: Array = info.get("champions", [])
	if warrior_id in champs:
		return info
	return {}

# Arcade (GDD Sections 6.1 and II Outcome)
const ARCADE_CONTINUES := 3
const SCORE_MATCH_WIN := 1000
const SCORE_PER_HEALTH := 10
const SCORE_PERFECT := 500


static func scale_frames(base_frames: int, scale: float) -> int:
	return maxi(1, roundi(float(base_frames) * scale))


static func combo_scale(combo_hit_index: int) -> float:
	var idx := clampi(combo_hit_index - 1, 0, COMBO_SCALING.size() - 1)
	return COMBO_SCALING[idx]


static func combo_meter_scale(combo_hit_index: int) -> float:
	var idx := clampi(combo_hit_index - 1, 0, COMBO_METER_SCALING.size() - 1)
	return COMBO_METER_SCALING[idx]


## Simo Häyhä ("The White Death") distance sniper multiplier:
## Balanced: CQC penalty up close, crisp bonus at true sniper range without melting health bars.
static func simo_distance_multiplier(dist: float) -> float:
	if dist >= 640.0:
		return 1.28
	if dist >= 420.0:
		return 1.15
	if dist >= 220.0:
		return 1.00
	return 0.86


const AIR_TECH_MIN_HITS := 4
const TRUE_GRAPPLERS := [&"ragnar", &"dev_hans", &"nai_khanom_tom", &"thor", &"genghis_khan", &"poseidon", &"wojtek"]
const HEAVY_GRAPPLERS := [&"ragnar", &"thor", &"poseidon", &"dev_hans", &"wojtek"]
const GRAPPLER_REACH_BONUS := 1.18
const GRAPPLER_THROW_METER_BONUS := 4.0

const CHAMPION_GRABS := {
	&"leonidas":        ["SPARTAN KICK-THROW", "Shield-hook clinch into a full-screen wall-splat kick!"],
	&"julius_caesar":   ["IMPERIAL SUBJUGATION", "Collar toss into a Legionary pop-up for combo follow-up!"],
	&"ragnar":          ["VIKING SPINEBREAKER", "Heavy armored bearhug into a high-damage ground-bounce slam!"],
	&"musashi":         ["HILT-LOCK REVERSAL", "Wrist-lock side-switch + pommel stun to escape corners!"],
	&"lapu_lapu":       ["MACTAN TIDE-FLIP", "Agile hip-throw launching the foe into aerial juggles!"],
	&"crazy_horse":     ["PLAINS SPIRIT SLAM", "Lunging tackle grab into a spirit-wind ground bounce!"],
	&"simo_hayha":      ["RIFLE-BUTT DISENGAGE", "Point-blank stock check kicking foe far back (+12% meter)!"],
	&"nai_khanom_tom":  ["MUAY THAI PLUM CLINCH", "Devastating clinch knee barrage into hard elbow knockdown!"],
	&"zeus":            ["OLYMPIAN CHOKE-BOLT", "One-handed throat lift + point-blank golden sky-bolt slam!"],
	&"thor":            ["MJOLNIR PRESS SLAM", "Overhead press slamming the foe into a thunder shockwave!"],
	&"susanoo":         ["TEMPEST VORTEX TOSS", "Storm suction grab launching the foe skyward for juggles!"],
	&"anubis":          ["WEIGHING OF THE HEART", "Spectral choke that steals 15% Super Meter & heals Anubis!"],
	&"magellan":        ["POINT-BLANK BROADSIDE", "Collar grab + chest-level flintlock blast sending foes flying!"],
	&"genghis_khan":    ["STEPPE DRAG-SLAM", "Armored snatch dragging the foe into a fiery ground slam!"],
	&"sun_tzu":         ["ART OF REDIRECTION", "Soft-hand side-switch throw leaving the foe crumpled in stun!"],
	&"jack_the_ripper": ["WHITECHAPEL BACKSTAB", "Shadow-blink behind the foe into a crimson twin-dagger carve!"],
	&"joan_of_arc":     ["SANCTIFIED THROW", "Gauntlet clinch into a radiant toss granting +15% Super Meter!"],
	&"wojtek":          ["22ND COMPANY BEAR HUG", "Spine-crushing bear hug loading +1 Brass Shell & igniting 6s High Morale!"],
	&"poseidon":        ["ABYSSAL UNDERTOW", "Tidal pull slamming the foe onto a launching ocean geyser!"],
	&"dev_king":        ["CLINCH UPPERCUT", "Boxing tie-up into a body hook + launching chin uppercut!"],
	&"dev_kharl":       ["SMASH SERVE TOSS", "Tosses the foe upward and spikes them into a ground bounce!"],
	&"dev_jenny":       ["NET-CLIP VAULT", "Agile hurricanrana side-switch popping foes for air chases!"],
	&"dev_hans":        ["MR. OLYMPIA PRESS", "Overhead flex press slam +1 Pump stack & golden shockwave!"],
	&"dev_kei":         ["VOID COLLAR SLAM", "Dark-energy slam straight into the arena floor!"],
}

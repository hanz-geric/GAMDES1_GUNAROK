class_name CpuBrain
extends InputSource
## Smart, human-like arcade opponent using 60 Hz frame counters and seeded RNG.
## Outputs the same per-tick input bit-field as PlayerInput (Section 13.3).
## Features: footsies, dashes, crouch-blocking lows, anti-airs, whiff punishes,
## hit-confirm chain combos, projectile defense, and Counter-Ultimate Clashes!

const GUARD_FRAMES := 34 # >= PARRY_HOLD_THRESHOLD_FRAMES so normal blocks never trigger lockout

var tier: CpuTier
var _rng := RandomNumberGenerator.new()
var _base_seed := 1337
var _round_no := 1
var _round_frames := 0
var _attack_frames := 0
var _planned_attack: StringName = &""
var _move_dir := 0
var _guard_frames := 0
var _guard_low := false
var _read_frames := -1
var _reaction_frames := -1
var _seen_attack_serial := -1
var _parry_hold_frames := 0
var _grab_tech_checked := false
var _grab_tech_wait := 0
var _ult_react_wait := -1
var _proj_react_wait := -1
var _anti_air_wait := -1
var _punish_checked_serial := -1
var _dash_seq: Array[int] = []
var _shimmy_dir := 0
var _shimmy_frames := 0


func _init(cpu_tier: CpuTier, rng_seed: int = 1337) -> void:
	tier = cpu_tier
	_base_seed = rng_seed
	_rng.seed = rng_seed


func reset_for_round(round_no: int) -> void:
	_round_no = round_no
	_rng.seed = _base_seed + round_no * 7919
	_round_frames = 0
	_planned_attack = &""
	_move_dir = 0
	_guard_frames = 0
	_guard_low = false
	_read_frames = -1
	_reaction_frames = -1
	_seen_attack_serial = -1
	_parry_hold_frames = 0
	_grab_tech_checked = false
	_grab_tech_wait = 0
	_ult_react_wait = -1
	_proj_react_wait = -1
	_anti_air_wait = -1
	_punish_checked_serial = -1
	_dash_seq.clear()
	_shimmy_dir = 0
	_shimmy_frames = 0
	_attack_frames = _next_gap_frames()


func sample_bits() -> int:
	_move_dir = 0
	if fighter == null or fighter.opponent == null or not fighter.input_enabled:
		return 0
	_round_frames += 1
	var opponent := fighter.opponent

	# Execute queued double-tap dash sequence (tap -> release -> tap).
	if not _dash_seq.is_empty():
		return _dash_seq.pop_front()

	var reaction_frames := maxi(2, roundi(tier.reaction_delay * float(Balance.TICK_RATE)))

	# Fair Throw-Tech reaction: respects tier.reaction_delay instead of Frame-1 input reading!
	if fighter.state_machine.state == StateMachine.State.GRABBED:
		if not _grab_tech_checked:
			_grab_tech_checked = true
			_grab_tech_wait = mini(reaction_frames, Balance.SEIZE_TECH_WINDOW_FRAMES - 1) if _rng.randf() < tier.capped_block_chance() * 0.68 else -1
		if _grab_tech_wait > 0:
			_grab_tech_wait -= 1
			if _grab_tech_wait == 0:
				_grab_tech_wait = -1
				return SEIZE
		return 0
	_grab_tech_checked = false
	_grab_tech_wait = 0

	var dx := opponent.sim_pos.x - fighter.sim_pos.x
	var dist := absf(dx)
	var toward := 1 if dx > 0.0 else -1
	var skill_lvl := tier.capped_block_chance()

	# Corner/Pressure Escape Burst: respects real burst gates!
	if fighter.can_burst_escape() and (fighter.is_cornered() or fighter.combo_taken >= 4) \
			and _rng.randf() < 0.06 + skill_lvl * 0.14:
		return LIGHT | HEAVY | SEIZE

	# Mid-Air Juggle Follow-Up after Super-Jump Chase!
	if not fighter.grounded and opponent.state_machine.state == StateMachine.State.HITSTUN and not opponent.grounded and dist <= 220.0:
		if fighter.is_move_ready(&"grab_air") and dist <= 165.0 and _rng.randf() < 0.24:
			return _compose_bits(0, &"grab_air", false, false, false)
		if fighter.is_skill_ready(&"skill_air") and _rng.randf() < 0.28:
			return _compose_bits(0, &"skill_air", false, false, false)
		if _rng.randf() < 0.36:
			return _compose_bits(0, &"jump_light" if _rng.randf() < 0.55 else &"jump_heavy", false, false, false)

	# Double-Jump vault over opponent when airborne and cornered!
	if not fighter.grounded and fighter.air_jumps_left > 0 and fighter.is_cornered() \
			and dist < 210.0 and _rng.randf() < 0.08 + skill_lvl * 0.14:
		return UP | (RIGHT if toward > 0 else LEFT)

	# Fair Counter-Ultimate Clash: gated by reaction_delay instead of per-frame Frame-1 rolling!
	if opponent.is_attacking() and opponent.attack_name == &"ultimate" and fighter.meter >= Balance.ULTIMATE_COST:
		if _ult_react_wait < 0:
			_ult_react_wait = reaction_frames if _rng.randf() < (0.28 + skill_lvl * 0.58) else 999
		elif _ult_react_wait < 999:
			_ult_react_wait -= 1
			if _ult_react_wait <= 0:
				_ult_react_wait = 999
				return ULTIMATE
	else:
		_ult_react_wait = -1

	_update_guard(opponent, dist)

	# Simo Häyhä AI: manually reloads via Double-Tap Down when magazine is empty or low at safe range!
	if fighter.data.id == &"simo_hayha" and fighter.grounded and fighter.simo_reload_frames <= 0 and _guard_frames <= 0:
		if fighter.simo_ammo <= 0 or (fighter.simo_ammo <= 1 and dist > 290.0):
			return DOWN if (fighter.state_machine.frames_in_state % 2 == 0) else 0

	# Wojtek AI: prioritizes Resupply (↓+U+I) when out of shells at safe mid/long range!
	if fighter.data.id == &"wojtek" and fighter.grounded and _guard_frames <= 0 and _attack_frames <= 0 \
			and fighter.wojtek_shells <= 0 and dist > 250.0 and fighter.is_skill_ready(&"skill_low"):
		_attack_frames = _next_gap_frames()
		return _compose_bits(0, &"skill_low", false, false, false)

	# Simo Häyhä AI: uses evasive tools occasionally when pressured (gated on attack gap so he isn't uncatchable!)
	if fighter.data.id == &"simo_hayha" and dist < 190.0 and fighter.grounded and _guard_frames <= 0 and _attack_frames <= 0:
		if fighter.is_cornered() and fighter.is_skill_ready(&"skill_forward") and _rng.randf() < 0.06 + skill_lvl * 0.08:
			_attack_frames = _next_gap_frames()
			return _compose_bits(0, &"skill_forward", false, false, false)
		if not fighter.is_cornered():
			if fighter.is_skill_ready(&"skill_back") and _rng.randf() < 0.04 + skill_lvl * 0.07:
				_attack_frames = _next_gap_frames()
				return _compose_bits(0, &"skill_back", false, false, false)
			if fighter.is_move_ready(&"back_seize") and _rng.randf() < 0.04 + skill_lvl * 0.06:
				_attack_frames = _next_gap_frames()
				return _compose_bits(0, &"back_seize", false, false, false)

	# Fair Projectile Defense: gated on reaction_delay instead of Frame-1 per-frame rolling!
	if _has_incoming_projectile():
		if _proj_react_wait < 0:
			_proj_react_wait = maxi(2, reaction_frames / 2)
		elif _proj_react_wait > 0:
			_proj_react_wait -= 1
		if _proj_react_wait == 0:
			_proj_react_wait = 18
			if fighter.grounded and _rng.randf() < 0.30 + skill_lvl * 0.62:
				_guard_frames = maxi(_guard_frames, 22)
				_guard_low = false
			elif fighter.grounded and dist > 260.0 and _rng.randf() < 0.28:
				return UP | (RIGHT if toward > 0 else LEFT)
	else:
		_proj_react_wait = -1

	# Fair Anti-Air: gated on reaction_delay instead of Frame-1 jump reading!
	if opponent.is_airborne() and dist <= fighter.attack_range(&"back_heavy") + 35.0 and fighter.grounded:
		if _anti_air_wait < 0:
			_anti_air_wait = reaction_frames if _rng.randf() < (0.28 + skill_lvl * 0.62) else 999
		elif _anti_air_wait < 999:
			_anti_air_wait -= 1
			if _anti_air_wait <= 0:
				_anti_air_wait = 999
				_guard_frames = 0
				if fighter.is_skill_ready(&"skill_air") and _rng.randf() < 0.35:
					return _compose_bits(0, &"skill_air", false, false, false)
				return _compose_bits(0, &"back_heavy", false, false, false)
	else:
		_anti_air_wait = -1

	# Tekken Quick-Rise on knockdown (higher tiers quick-tech smoothly instead of lying flat!)
	if fighter.state_machine.state == StateMachine.State.KNOCKDOWN and fighter.grounded \
			and _rng.randf() < 0.08 + skill_lvl * 0.22:
		var back_bit := LEFT if fighter.facing >= 0 else RIGHT
		return UP | (back_bit if _rng.randf() < 0.45 else 0)

	# Smart 5-Tier Hit-Confirm Combo Cancel (Light -> Linker -> Finisher/Launcher -> Skill -> Ultimate)!
	if fighter.combo_cancel_ready:
		var combo_chance := 0.42 + skill_lvl * 0.55
		if _rng.randf() < combo_chance:
			var cur_info: Dictionary = Balance.ATTACKS.get(fighter.attack_name, {})
			var cur_tier: int = int(cur_info.get("cancel_tier", 1))
			# Super-Jump Chase after landing a Sky Launcher / Anti-Air!
			if fighter.combo_hit_landed and bool(cur_info.get("launcher", false)) and _rng.randf() < 0.30 + skill_lvl * 0.45:
				return UP
			if fighter.meter >= Balance.ULTIMATE_COST and (cur_tier >= 3 or fighter.is_in_rage() or opponent.health <= 58.0):
				return _compose_bits(0, &"ultimate", false, false, false)
			if cur_tier == 1:
				if _rng.randf() < 0.42:
					return _compose_bits(0, &"forward_light", false, false, false)
				return _compose_bits(0, &"heavy", false, false, false)
			if cur_tier == 2:
				var r2 := _rng.randf()
				if r2 < 0.36 and fighter.is_move_ready(&"power_launcher"):
					return _compose_bits(0, &"power_launcher", false, false, false)
				if r2 < 0.70:
					return _compose_bits(0, &"forward_heavy", false, false, false)
				return _compose_bits(0, &"crouch_heavy", false, false, false)
			if cur_tier == 3:
				if fighter.is_skill_ready(&"skill_ground") and _rng.randf() < 0.60:
					return _compose_bits(0, &"skill_ground", false, false, false)
				if fighter.is_skill_ready(&"skill_low") and _rng.randf() < 0.55:
					return _compose_bits(0, &"skill_low", false, false, false)

	# Honest Whiff-Punish: ONLY reacts to opponent Recovery / Parried / Parry-Fail (NEVER Frame-1 Startup input reading!)
	var opp_punishable := opponent.state_machine.state == StateMachine.State.PARRIED \
		or opponent.state_machine.state == StateMachine.State.PARRY_FAIL \
		or (opponent.state_machine.state == StateMachine.State.ATTACK and opponent.attack_phase == Fighter.Phase.RECOVERY)
	if opp_punishable and _guard_frames <= 0 and fighter.grounded and opponent.attack_serial != _punish_checked_serial:
		_punish_checked_serial = opponent.attack_serial
		if dist <= fighter.attack_range(&"forward_heavy") + 15.0 and _rng.randf() < 0.24 + skill_lvl * 0.56:
			if fighter.meter >= Balance.ULTIMATE_COST and _rng.randf() < 0.55:
				return _compose_bits(0, &"ultimate", false, false, false)
			if fighter.is_skill_ready(&"skill_ground") and _rng.randf() < 0.50:
				return _compose_bits(0, &"skill_ground", false, false, false)
			if fighter.is_move_ready(&"forward_heavy"):
				return _compose_bits(0, &"forward_heavy", false, false, false)
			return _compose_bits(0, &"heavy", false, false, false)
		elif dist <= 340.0 and fighter.dash_cooldown_frames <= 0 and _rng.randf() < 0.16 + skill_lvl * 0.30:
			_queue_dash(toward)
			return _dash_seq.pop_front()

	# M1, round 1: brief opening pause so the player can get bearings (GDD 5.4).
	var idle_start_frames := roundi(tier.idle_start_time * float(Balance.TICK_RATE))
	if _round_no == 1 and _round_frames < idle_start_frames:
		return _compose_bits(0, &"", _guard_frames > 0, _guard_low, _consume_parry_tap())

	var fire_attack: StringName = &""
	_attack_frames -= 1
	if _planned_attack == &"" and _attack_frames <= 0:
		_planned_attack = _choose_attack(opponent, dist)

	if _planned_attack != &"":
		var desired_range := _effective_attack_range(_planned_attack)
		if dist <= desired_range:
			fire_attack = _planned_attack
			_planned_attack = &""
			_guard_frames = 0
			_attack_frames = _next_gap_frames()
		elif _guard_frames <= 0:
			# Dash in aggressively when closing mid/long distance!
			if dist > desired_range + 130.0 and fighter.grounded and fighter.dash_cooldown_frames <= 0 \
					and _rng.randf() < 0.08 + skill_lvl * 0.18:
				_queue_dash(toward)
				return _dash_seq.pop_front()
			_move_dir = toward
		return _compose_bits(_move_dir, fire_attack, _guard_frames > 0, _guard_low, _consume_parry_tap())

	if _guard_frames > 0:
		return _compose_bits(0, &"", true, _guard_low, _consume_parry_tap())

	_move_dir = _positioning(opponent, dist, toward, skill_lvl)
	return _compose_bits(_move_dir, &"", false, false, _consume_parry_tap())


func _queue_dash(dir: int) -> void:
	var b := RIGHT if dir > 0 else LEFT
	_dash_seq = [b, 0, b]


func _has_incoming_projectile() -> bool:
	var match_node := fighter.get_parent()
	if match_node == null or not ("projectiles" in match_node):
		return false
	for p in match_node.projectiles:
		if p == null or p.finished or p.owner_fighter == fighter or p.owner_fighter == null:
			continue
		var pdx: float = fighter.sim_pos.x - p.sim_pos.x
		if absf(pdx) < 280.0 and (p.kind == Projectile.Kind.SKY_STRIKE or signf(pdx) == float(p.facing)):
			return true
	return false


func _effective_attack_range(atk: StringName) -> float:
	var id := fighter.data.id
	if atk == &"ultimate":
		return 720.0 if id in [&"zeus", &"thor", &"susanoo", &"anubis", &"simo_hayha", &"julius_caesar", &"musashi", &"lapu_lapu", &"ragnar", &"magellan", &"genghis_khan", &"sun_tzu", &"joan_of_arc", &"poseidon", &"wojtek"] else 280.0
	if id == &"simo_hayha" and (atk == &"heavy" or atk == &"forward_heavy"):
		return 640.0
	if atk == &"skill_ground" and id in [&"zeus", &"thor", &"susanoo", &"anubis", &"simo_hayha", &"ragnar", &"musashi", &"lapu_lapu", &"magellan", &"genghis_khan", &"sun_tzu", &"joan_of_arc", &"poseidon", &"wojtek"]:
		return 600.0
	if atk == &"skill_low" and id in [&"zeus", &"thor", &"susanoo", &"anubis", &"julius_caesar", &"ragnar", &"simo_hayha", &"musashi", &"lapu_lapu", &"magellan", &"genghis_khan", &"sun_tzu", &"poseidon"]:
		return 440.0
	return fighter.attack_range(atk) - 8.0


func _update_guard(opponent: Fighter, dist: float) -> void:
	if _guard_frames > 0:
		_guard_frames -= 1
	var reaction_frames := maxi(1, roundi(tier.reaction_delay * float(Balance.TICK_RATE)))
	if opponent.attack_serial != _seen_attack_serial:
		_seen_attack_serial = opponent.attack_serial
		if opponent.is_attacking():
			_reaction_frames = reaction_frames
	if _reaction_frames >= 0:
		_reaction_frames -= 1
		if _reaction_frames < 0 and opponent.is_attacking():
			var opp_info: Dictionary = Balance.ATTACKS.get(opponent.attack_name, {})
			if opp_info.get("is_grab", false):
				# Backdash or jump to evade Seize on higher tiers!
				_guard_frames = 0
				if fighter.grounded and fighter.dash_cooldown_frames <= 0 and _rng.randf() < tier.capped_block_chance() * 0.65:
					_queue_dash(-fighter.facing)
			else:
				var is_low: bool = opp_info.get("height", &"mid") == &"low"
				_roll_defense(is_low)
	var in_threat := dist <= opponent.attack_range(&"heavy") + 36.0
	if not in_threat:
		_read_frames = -1
		return
	if _read_frames < 0:
		_read_frames = reaction_frames
	_read_frames -= 1
	if _read_frames <= 0:
		_roll_defense(opponent.is_crouching())
		_read_frames = reaction_frames + GUARD_FRAMES


func _roll_defense(prefer_low: bool) -> void:
	if _guard_frames > 0 or fighter.block_lockout_frames > 0:
		return
	var chance := tier.capped_block_chance()
	if _rng.randf() < chance:
		# Higher tiers occasionally attempt a crisp 4-frame parry tap against non-low strikes.
		if not prefer_low and chance >= 0.35 and _rng.randf() < 0.26:
			_parry_hold_frames = 4
		else:
			_guard_frames = GUARD_FRAMES
			_guard_low = prefer_low


func _consume_parry_tap() -> bool:
	if _parry_hold_frames > 0:
		_parry_hold_frames -= 1
		return true
	return false


func _choose_attack(opponent: Fighter, dist: float) -> StringName:
	var id := fighter.data.id
	var is_zoner := id in [&"simo_hayha", &"zeus", &"magellan", &"sun_tzu", &"poseidon"]

	if fighter.meter >= Balance.ULTIMATE_COST and _rng.randf() < maxf(tier.special_weight, 0.55):
		return &"ultimate"
	if opponent.is_airborne() and fighter.is_move_ready(&"back_heavy") and _rng.randf() < 0.60:
		return &"back_heavy"
	# Air-to-air command grab intercept!
	if not fighter.grounded and opponent.is_airborne() and dist <= 195.0 and fighter.is_move_ready(&"grab_air") and _rng.randf() < 0.42:
		return &"grab_air"
	# Guard-break command grabs + Universal O throw when opponent blocks or gets close!
	var is_grappler := id in Balance.TRUE_GRAPPLERS
	if opponent.is_blocking() and dist <= 185.0:
		if fighter.is_cornered() and fighter.is_move_ready(&"grab_back") and _rng.randf() < 0.55:
			return &"grab_back"
		if fighter.is_move_ready(&"grab_ground") and _rng.randf() < (0.58 if is_grappler else 0.36):
			return &"grab_ground"
		if fighter.is_move_ready(&"grab_low") and _rng.randf() < (0.50 if is_grappler else 0.28):
			return &"grab_low"
		if fighter.is_move_ready(&"grab_forward") and _rng.randf() < 0.34:
			return &"grab_forward"
		if fighter.is_move_ready(&"seize") and _rng.randf() < 0.55:
			return &"seize"
	# Close-range neutral/mix-up command grabs so bots actively grapple!
	if dist <= 175.0 and fighter.grounded and _rng.randf() < (0.34 if is_grappler else 0.18):
		if fighter.is_cornered() and fighter.is_move_ready(&"grab_back"):
			return &"grab_back"
		var g_opts: Array[StringName] = [&"grab_ground", &"grab_forward", &"grab_low", &"grab_back", &"seize"]
		var g_pick: StringName = g_opts[_rng.randi() % g_opts.size()]
		if fighter.is_move_ready(g_pick):
			return g_pick

	# Zoners & projectile champions open up with ranged skills at mid/long distance!
	if dist > 230.0:
		if fighter.is_skill_ready(&"skill_ground") and _rng.randf() < (0.65 if is_zoner else 0.32):
			return &"skill_ground"
		if fighter.is_skill_ready(&"skill_forward") and not is_zoner and _rng.randf() < 0.30:
			return &"skill_forward"
		if fighter.is_skill_ready(&"skill_low") and _rng.randf() < (0.45 if is_zoner else 0.24):
			return &"skill_low"
		if fighter.is_skill_ready(&"skill_air") and _rng.randf() < 0.20:
			return &"skill_air"

	# Close/mid-range combo starters, launchers & skill variety!
	if fighter.is_skill_ready(&"skill_ground") and _rng.randf() < 0.20:
		return &"skill_ground"
	if fighter.is_skill_ready(&"skill_forward") and _rng.randf() < 0.18:
		return &"skill_forward"
	if fighter.is_skill_ready(&"skill_back") and _rng.randf() < 0.14:
		return &"skill_back"
	if fighter.is_skill_ready(&"skill_low") and _rng.randf() < 0.16:
		return &"skill_low"
	if fighter.is_move_ready(&"power_launcher") and _rng.randf() < 0.14:
		return &"power_launcher"
	if opponent.is_blocking() and fighter.is_move_ready(&"forward_seize") and _rng.randf() < 0.22:
		return &"forward_seize"

	var roll := _rng.randf()
	if roll < 0.22:
		return &"light"
	if roll < 0.38:
		return &"crouch_light"
	if roll < 0.52 and fighter.is_move_ready(&"forward_light"):
		return &"forward_light"
	if roll < 0.62 and fighter.is_move_ready(&"back_light"):
		return &"back_light"
	if roll < 0.74:
		return &"heavy"
	if roll < 0.85 and fighter.is_move_ready(&"forward_heavy"):
		return &"forward_heavy"
	if roll < 0.94 and fighter.is_move_ready(&"crouch_heavy"):
		return &"crouch_heavy"
	return &"seize" if fighter.is_move_ready(&"seize") else &"light"


func _positioning(opponent: Fighter, dist: float, toward: int, skill_lvl: float) -> int:
	var id := fighter.data.id
	var is_zoner := id in [&"simo_hayha", &"zeus", &"magellan", &"sun_tzu", &"poseidon"]
	var is_rushdown := id in [&"nai_khanom_tom", &"musashi", &"ragnar", &"jack_the_ripper", &"genghis_khan", &"wojtek", &"joan_of_arc"]

	var ideal := fighter.attack_range(&"heavy") + 32.0
	if id == &"simo_hayha":
		ideal = 430.0 # Balanced marksman range (keeps spacing without running endlessly to the wall)
	elif id == &"zeus":
		ideal = 360.0
	elif is_rushdown:
		ideal = fighter.attack_range(&"light") - 10.0
	if tier.retreats_when_ahead and fighter.health > opponent.health + 12.0:
		ideal += 180.0
	if tier.presses_to_corner:
		ideal = fighter.attack_range(&"light") - 15.0

	# Backdash away if cornered/pressured as a zoner!
	if is_zoner and dist < 130.0 and not fighter.is_cornered() \
			and fighter.dash_cooldown_frames <= 0 and _rng.randf() < 0.05 + skill_lvl * 0.08:
		_queue_dash(-toward)
		return 0

	# Natural human-like neutral footsies shimmying when near ideal range!
	if absf(dist - ideal) <= 45.0:
		_shimmy_frames -= 1
		if _shimmy_frames <= 0:
			_shimmy_frames = _rng.randi_range(10, 24)
			var r := _rng.randf()
			_shimmy_dir = toward if r < 0.36 else (-toward if r < 0.72 else 0)
		return _shimmy_dir

	if dist > ideal + 24.0:
		return toward
	if dist < ideal - 24.0:
		return -toward
	return 0


func _next_gap_frames() -> int:
	var gap := tier.attack_gap * 0.85 # slightly livelier neutral pacing
	if _round_no >= 2:
		gap *= tier.later_round_gap_scale
	gap += _rng.randf_range(-tier.attack_gap_jitter, tier.attack_gap_jitter)
	gap = maxf(gap, tier.min_attack_gap * 0.85)
	return maxi(1, roundi(gap * float(Balance.TICK_RATE)))


func _compose_bits(dir: int, attack: StringName, hold_block: bool, crouch_block: bool, parry_tap: bool) -> int:
	var bits := 0
	if dir < 0:
		bits |= LEFT
	elif dir > 0:
		bits |= RIGHT
	if hold_block or parry_tap:
		bits = (bits & ~(LEFT | RIGHT)) | (LEFT if fighter.facing > 0 else RIGHT)
		if crouch_block:
			bits |= DOWN
	var fwd_bit := RIGHT if fighter.facing >= 0 else LEFT
	var back_bit := LEFT if fighter.facing >= 0 else RIGHT
	match attack:
		&"light":
			bits = (bits & ~(LEFT | RIGHT)) | LIGHT
		&"forward_light":
			bits = (bits & ~(LEFT | RIGHT)) | fwd_bit | LIGHT
		&"back_light":
			bits = (bits & ~(LEFT | RIGHT)) | back_bit | LIGHT
		&"heavy":
			bits = (bits & ~(LEFT | RIGHT)) | HEAVY
		&"forward_heavy":
			bits = (bits & ~(LEFT | RIGHT)) | fwd_bit | HEAVY
		&"back_heavy":
			bits = (bits & ~(LEFT | RIGHT)) | back_bit | HEAVY
		&"seize":
			bits = (bits & ~(LEFT | RIGHT)) | SEIZE
		&"forward_seize":
			bits = (bits & ~(LEFT | RIGHT)) | fwd_bit | SEIZE
		&"back_seize":
			bits = (bits & ~(LEFT | RIGHT)) | back_bit | SEIZE
		&"crouch_seize":
			bits |= DOWN | SEIZE
		&"grab_ground":
			bits = (bits & ~(LEFT | RIGHT | UP | DOWN)) | LIGHT | SEIZE
		&"grab_forward":
			bits = (bits & ~(LEFT | RIGHT | UP | DOWN)) | fwd_bit | LIGHT | SEIZE
		&"grab_back":
			bits = (bits & ~(LEFT | RIGHT | UP | DOWN)) | back_bit | LIGHT | SEIZE
		&"grab_low":
			bits = (bits & ~(LEFT | RIGHT | UP)) | DOWN | LIGHT | SEIZE
		&"grab_air":
			bits = (bits & ~(DOWN)) | UP | LIGHT | SEIZE
		&"feint_step":
			bits |= LIGHT | SEIZE
		&"power_launcher":
			bits |= HEAVY | SEIZE
		&"crouch_light":
			bits |= DOWN | LIGHT
		&"crouch_heavy":
			bits |= DOWN | HEAVY
		&"skill_ground":
			bits = (bits & ~(LEFT | RIGHT)) | LIGHT | HEAVY
		&"skill_forward":
			bits = (bits & ~(LEFT | RIGHT)) | fwd_bit | LIGHT | HEAVY
		&"skill_back":
			bits = (bits & ~(LEFT | RIGHT)) | back_bit | LIGHT | HEAVY
		&"skill_air":
			bits |= UP | LIGHT | HEAVY
		&"skill_low":
			bits |= DOWN | LIGHT | HEAVY
		&"ultimate":
			bits |= ULTIMATE
	return bits

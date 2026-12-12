class_name Projectile
extends Node2D
## Deterministic 60 Hz projectile / wave / sky-strike FX actor (no Area2D,
## Design Plan v3 Section 13.3). Stepped explicitly by Match.step_simulation.
## Supports projectile vs melee-rush cancellation rules and multi-layer AAA CombatVfx!

enum Kind { TRAVEL, SKY_STRIKE, VISUAL_ONLY }

var owner_fighter: Fighter
var kind: Kind = Kind.TRAVEL
var sim_pos := Vector2.ZERO
var _prev_sim_pos := Vector2.ZERO
var sim_vel := Vector2.ZERO
var gravity := 0.0
var facing := 1
var box_size := Vector2(70.0, 70.0)
var damage := 10.0
var height: StringName = &"mid"
var is_ultimate := false
var hits_otg := false
var cancel_on_owner_hit := false # true for melee/rush Ults; false for already-fired projectiles!
var knockdown := false
var launcher := false
var launch_vel := Vector2(120.0, -920.0)
var hitstun_frames := 20
var hitstop_frames := 4
var meter_gain := 6.0
var chip_ratio := Balance.CHIP_RATIO
var move_name: StringName = &"skill_ground"
var delay_frames := 0
var life_frames := 90
var hits_left := 1
var hit_cooldown := 0
var hit_interval := 8
var clash_fx_cooldown := 0
var finished := false
var trail_type: StringName = &""
var trail_color: Color = Color(1.0, 0.88, 0.35)
var impact_shatter := false
var launch_pillar := false
var launch_slash := false
var launch_spear := false
var launch_phalanx := false
var phalanx_angle := 0.0
var phalanx_count := 12
var spear_length := 175.0
var spear_thickness := 6.5
var follow_owner_on_delay := false
var follow_owner := false
var visual_fade_tail := 0
var visual_base_alpha := 1.0
var floor_locked := false
var spawn_offset := Vector2.ZERO
var track_target_x := false
var target_x_offset := 0.0
var spin_dps := 0.0
var floor_bounces := 0
var pierces_projectiles := false
var triggers_kharl_chain := false
var ground_bounce_air := false
var guard_crush := false
var wall_bounce := false
var homing_strength := 0.0
var detonate_fx: String = ""
var detonate_scale: float = 1.65
var detonate_sfx: StringName = &""
var align_vel_rot: bool = false
var _active_started := false
var kinetic_mode: StringName = &""
var kinetic_target := Vector2.ZERO
var kinetic_center := Vector2.ZERO
var kinetic_base_scale := 1.75
var kinetic_drag := 1.0
var kinetic_accel := Vector2.ZERO
var kinetic_orbit_r := Vector2(88.0, 34.0)
var kinetic_orbit_angle := 0.0
var kinetic_orbit_speed := 11.5
var kinetic_impact_tick := 12
var kinetic_impacted := false
var kinetic_fade_tail := 6
var kinetic_base_alpha := 1.0
var kinetic_total_life := 24
var kinetic_attacker: Fighter = null
var kinetic_defender: Fighter = null
var kinetic_beat_damage := 0.0
var _tick_count := 0

var _sprite: AnimatedSprite2D
var _telegraph_sprite: AnimatedSprite2D
var _fx_frames_path: String = ""
var _telegraph_frames_path: String = ""
var _init_scale: float = 1.75
var _init_additive: bool = true
var _init_tint: Color = Color.WHITE
var _init_rot_deg: float = 0.0


func setup_travel(
	attacker: Fighter,
	fx_frames_path: String,
	start_pos: Vector2,
	vel: Vector2,
	size: Vector2,
	dmg: float,
	move_id: StringName,
	opts: Dictionary = {}
) -> void:
	owner_fighter = attacker
	kind = Kind.TRAVEL
	facing = attacker.facing
	sim_pos = start_pos
	sim_vel = vel
	if vel.length_squared() > 1.0:
		# Sweep frame-1 back toward the caster's torso so point-blank bullets/waves never spawn past a close opponent!
		var back_dist := minf(48.0, absf(start_pos.x - attacker.sim_pos.x))
		_prev_sim_pos = start_pos - vel.normalized() * back_dist
	else:
		_prev_sim_pos = start_pos
	gravity = float(opts.get("gravity", 0.0))
	box_size = size
	damage = dmg
	move_name = move_id
	height = opts.get("height", &"mid")
	is_ultimate = bool(opts.get("is_ultimate", false))
	hits_otg = bool(opts.get("hits_otg", opts.get("otg", false)))
	guard_crush = bool(opts.get("guard_crush", false))
	wall_bounce = bool(opts.get("wall_bounce", false))
	cancel_on_owner_hit = bool(opts.get("cancel_on_owner_hit", false))
	knockdown = bool(opts.get("knockdown", is_ultimate))
	launcher = bool(opts.get("launcher", false))
	launch_vel = opts.get("launch_vel", Vector2(120.0, -920.0))
	hitstun_frames = int(opts.get("hitstun", 22))
	hitstop_frames = int(opts.get("hitstop", 5 if is_ultimate else 4))
	meter_gain = float(opts.get("meter_gain", 0.0 if is_ultimate else Balance.METER_GAIN_SKILL))
	chip_ratio = Balance.ULTIMATE_CHIP_RATIO if is_ultimate else Balance.CHIP_RATIO
	delay_frames = int(opts.get("delay_frames", 0))
	life_frames = int(opts.get("life_frames", 95))
	hits_left = int(opts.get("hits", 1))
	hit_interval = int(opts.get("hit_interval", 9))
	trail_type = opts.get("trail_type", &"")
	trail_color = opts.get("trail_color", attacker.data.accent_color)
	impact_shatter = bool(opts.get("impact_shatter", false))
	launch_pillar = bool(opts.get("launch_pillar", false))
	launch_slash = bool(opts.get("launch_slash", false))
	launch_spear = bool(opts.get("launch_spear", false))
	launch_phalanx = bool(opts.get("launch_phalanx", false))
	phalanx_angle = float(opts.get("phalanx_angle", 0.0))
	phalanx_count = int(opts.get("phalanx_count", 12))
	spear_length = float(opts.get("spear_length", 175.0))
	spear_thickness = float(opts.get("spear_thickness", 6.5))
	follow_owner_on_delay = bool(opts.get("follow_owner_on_delay", false))
	floor_locked = bool(opts.get("floor_locked", false))
	spawn_offset = opts.get("spawn_offset", Vector2.ZERO)
	spin_dps = float(opts.get("spin_dps", 0.0))
	floor_bounces = int(opts.get("floor_bounces", 0))
	pierces_projectiles = bool(opts.get("pierces_projectiles", false))
	triggers_kharl_chain = bool(opts.get("triggers_kharl_chain", false))
	ground_bounce_air = bool(opts.get("ground_bounce_air", false))
	homing_strength = float(opts.get("homing_strength", 0.0))
	detonate_fx = String(opts.get("detonate_fx", ""))
	detonate_scale = float(opts.get("detonate_scale", 1.65))
	detonate_sfx = opts.get("detonate_sfx", &"")
	align_vel_rot = bool(opts.get("align_vel_rot", false))

	var scale_val: float = float(opts.get("scale", 1.75))
	var additive: bool = bool(opts.get("additive", true))
	var tint: Color = opts.get("tint", Color.WHITE)
	var rot_deg: float = float(opts.get("rotation_deg", 0.0))
	_fx_frames_path = fx_frames_path
	_init_scale = scale_val
	_init_additive = additive
	_init_tint = tint
	_init_rot_deg = rot_deg
	_build_sprite(fx_frames_path, scale_val, additive, tint, rot_deg)
	if not is_zero_approx(spin_dps) and _sprite != null:
		_sprite.pause()
		_sprite.frame = 0
	if delay_frames > 0:
		visible = false
	global_position = sim_pos
	z_index = 8 if is_ultimate else 5


func setup_sky_strike(
	attacker: Fighter,
	bolt_frames_path: String,
	telegraph_frames_path: String,
	target_x: float,
	dmg: float,
	delay: int,
	move_id: StringName,
	does_knockdown: bool = true
) -> void:
	owner_fighter = attacker
	kind = Kind.SKY_STRIKE
	facing = attacker.facing
	sim_pos = Vector2(target_x, Balance.FLOOR_Y)
	box_size = Vector2(188.0, 460.0)
	damage = dmg
	move_name = move_id
	height = &"mid"
	is_ultimate = true
	cancel_on_owner_hit = false # Sky lightning already called from the heavens!
	knockdown = does_knockdown
	hitstun_frames = 28
	hitstop_frames = Balance.HITSTOP_ULTIMATE if does_knockdown else 6
	meter_gain = 0.0
	chip_ratio = Balance.ULTIMATE_CHIP_RATIO
	delay_frames = delay
	life_frames = 28
	hits_left = 1
	track_target_x = true
	target_x_offset = target_x - (attacker.opponent.sim_pos.x if attacker.opponent != null else target_x)
	trail_color = Color(1.0, 0.94, 0.36)

	_fx_frames_path = bolt_frames_path
	_telegraph_frames_path = telegraph_frames_path
	_init_scale = 2.65
	_init_additive = true
	_init_tint = Color.WHITE
	_init_rot_deg = 0.0
	if ResourceLoader.exists(telegraph_frames_path):
		_telegraph_sprite = AnimatedSprite2D.new()
		_telegraph_sprite.sprite_frames = load(telegraph_frames_path)
		_telegraph_sprite.scale = Vector2(2.2, 1.7)
		_telegraph_sprite.position = Vector2(0, -48)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_telegraph_sprite.material = mat
		add_child(_telegraph_sprite)
		_telegraph_sprite.play(&"default")

	_build_sprite(bolt_frames_path, 2.65, true, Color.WHITE, 0.0)
	_sprite.position = Vector2(0, -295)
	_sprite.visible = false
	global_position = sim_pos
	z_index = 6


func setup_visual(fx_frames_path: String, pos: Vector2, dir: int, scale_val: float, frames_life: int, additive: bool = true, tint: Color = Color.WHITE) -> void:
	kind = Kind.VISUAL_ONLY
	facing = dir
	sim_pos = pos
	life_frames = frames_life
	_fx_frames_path = fx_frames_path
	_init_scale = scale_val
	_init_additive = additive
	_init_tint = tint
	_init_rot_deg = 0.0
	_build_sprite(fx_frames_path, scale_val, additive, tint, 0.0)
	global_position = sim_pos
	z_index = 6


func setup_kinetic_visual(
	fx_frames_path: String,
	pos: Vector2,
	dir: int,
	scale_val: float,
	frames_life: int,
	additive: bool,
	mode: StringName,
	opts: Dictionary = {}
) -> void:
	kind = Kind.VISUAL_ONLY
	facing = dir
	sim_pos = pos
	life_frames = frames_life
	kinetic_total_life = maxi(1, frames_life)
	kinetic_mode = mode
	kinetic_base_scale = scale_val
	kinetic_target = opts.get("target", pos)
	kinetic_center = opts.get("center", pos)
	sim_vel = opts.get("vel", Vector2.ZERO)
	gravity = float(opts.get("gravity", 0.0))
	kinetic_drag = float(opts.get("drag", 1.0))
	kinetic_accel = opts.get("accel", Vector2.ZERO)
	kinetic_orbit_r = opts.get("orbit_r", Vector2(88.0, 34.0))
	kinetic_orbit_angle = float(opts.get("orbit_angle", 0.0))
	kinetic_orbit_speed = float(opts.get("orbit_speed", 11.5))
	kinetic_impact_tick = int(opts.get("impact_tick", 12))
	kinetic_impacted = false
	kinetic_fade_tail = int(opts.get("fade_tail", 6))
	kinetic_base_alpha = float(opts.get("alpha", 1.0))
	kinetic_attacker = opts.get("attacker", null)
	kinetic_defender = opts.get("defender", null)
	kinetic_beat_damage = float(opts.get("beat_dmg", 0.0))
	spin_dps = float(opts.get("spin_dps", 0.0))
	trail_color = opts.get("color", Color(1.0, 0.85, 0.35))
	delay_frames = int(opts.get("delay", 0))
	var rot_deg: float = float(opts.get("rot_deg", 0.0))
	var tint: Color = opts.get("tint", Color.WHITE)
	_fx_frames_path = fx_frames_path
	_init_scale = scale_val
	_init_additive = additive
	_init_tint = tint
	_init_rot_deg = rot_deg
	_build_sprite(fx_frames_path, scale_val, additive, tint, rot_deg)
	if _sprite != null:
		if mode == &"floor_erupt":
			_sprite.scale = Vector2(scale_val * 0.85, scale_val * 0.22)
		elif mode == &"beam_strike":
			_sprite.scale = Vector2(scale_val * 0.45, scale_val * 1.12)
		modulate.a = kinetic_base_alpha
	if delay_frames > 0:
		visible = false
	global_position = sim_pos
	z_index = int(opts.get("z_index", 7))


var _current_sim_frame := 0

func _trigger_kinetic_beat_hit() -> void:
	if kinetic_beat_damage <= 0.0 or kinetic_attacker == null or kinetic_defender == null or life_frames <= 0:
		return
	if kinetic_defender.state_machine.state != StateMachine.State.GRABBED:
		return
	if kinetic_defender.health <= 1.0:
		return
	var dmg := minf(kinetic_beat_damage, maxf(0.0, kinetic_defender.health - 1.0))
	if dmg > 0.5:
		kinetic_defender.receive_seize_beat_damage(kinetic_attacker, dmg, _current_sim_frame)
		kinetic_defender._grab_visual_offset = Vector2(float(facing) * 11.0, -5.0)
		kinetic_defender._grab_visual_rot = float(facing) * 15.0


func _build_sprite(frames_path: String, scale_val: float, additive: bool, tint: Color, rot_deg: float) -> void:
	_sprite = AnimatedSprite2D.new()
	if ResourceLoader.exists(frames_path):
		_sprite.sprite_frames = load(frames_path)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(scale_val, scale_val)
	_sprite.flip_h = facing < 0
	_sprite.rotation_degrees = rot_deg * float(facing)
	_sprite.modulate = tint
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_sprite.material = mat
	add_child(_sprite)
	if _sprite.sprite_frames != null:
		_sprite.play(&"default")


func step_tick(arena_width: float, sim_frame: int = 0) -> void:
	_current_sim_frame = sim_frame
	if finished:
		return
	var fx_parent := get_parent()
	if delay_frames > 0:
		delay_frames -= 1
		# Track moving fighter or sky-strike target while waiting to fire so moving Ultimates ALWAYS connect!
		if follow_owner_on_delay and owner_fighter != null:
			facing = owner_fighter.facing
			var anchor_y := Balance.FLOOR_Y if floor_locked else owner_fighter.sim_pos.y
			sim_pos = Vector2(
				clampf(owner_fighter.sim_pos.x + float(facing) * spawn_offset.x, 48.0, arena_width - 48.0),
				anchor_y + spawn_offset.y
			)
			sim_vel.x = absf(sim_vel.x) * float(facing)
			if _sprite != null:
				_sprite.flip_h = facing < 0
			global_position = sim_pos
		elif kind == Kind.SKY_STRIKE and track_target_x and delay_frames >= 5 and owner_fighter != null and owner_fighter.opponent != null:
			sim_pos.x = clampf(owner_fighter.opponent.sim_pos.x + target_x_offset, 95.0, arena_width - 95.0)
			global_position = sim_pos
		if kind == Kind.SKY_STRIKE and delay_frames % 5 == 0 and fx_parent != null:
			CombatVfx.spawn_shockwave_ring(fx_parent, sim_pos, trail_color, 95.0, 0.22, 0.25, 5.0)
		if delay_frames == 0:
			visible = true
			_active_started = true
			if kind == Kind.TRAVEL and sim_vel.length_squared() > 1.0:
				_prev_sim_pos = sim_pos - sim_vel.normalized() * 38.0
			else:
				_prev_sim_pos = sim_pos
			if kind == Kind.SKY_STRIKE:
				if _telegraph_sprite != null:
					_telegraph_sprite.visible = false
				if _sprite != null:
					_sprite.visible = true
					_sprite.frame = 0
					_sprite.play(&"default")
				if fx_parent != null:
					CombatVfx.spawn_energy_pillar(fx_parent, sim_pos, trail_color, 110.0, 0.28)
					CombatVfx.spawn_lightning_arc(fx_parent, Vector2(sim_pos.x, sim_pos.y - 600.0), sim_pos, trail_color, 0.32, 10.0, 4)
					CombatVfx.spawn_ground_shatter(fx_parent, sim_pos, trail_color, 1.35)
					CombatVfx.spawn_shockwave_ring(fx_parent, sim_pos, trail_color, 210.0, 0.32, 0.26, 9.0)
				AudioManager.play_sfx(&"thunder", 2.5)
			else:
				if _sprite != null:
					if is_zero_approx(spin_dps):
						_sprite.frame = 0
						_sprite.play(&"default")
				if fx_parent != null:
					if launch_slash:
						CombatVfx.spawn_slash_arc(fx_parent, sim_pos, facing, trail_color, 118.0, -1.45, 1.30, 15.0, 0.20)
					if launch_spear:
						CombatVfx.spawn_spear_thrust(fx_parent, sim_pos, facing, trail_color, 185.0, 0.22)
					if launch_phalanx:
						# Crisp golden launch ring + fiery bronze burst sparks framing each 16-bit pixel-art spear!
						CombatVfx.spawn_shockwave_ring(fx_parent, sim_pos, trail_color, 68.0, 0.20, 0.45, 6.0)
						CombatVfx.spawn_radial_burst(fx_parent, sim_pos, Color(1.0, 0.86, 0.36), 8, 340.0, 0.20)
					if launch_pillar:
						CombatVfx.spawn_energy_pillar(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 72.0, 0.24)
						CombatVfx.spawn_ground_shatter(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 0.95)
		return

	_active_started = true
	_tick_count += 1
	if hit_cooldown > 0:
		hit_cooldown -= 1
	if clash_fx_cooldown > 0:
		clash_fx_cooldown -= 1

	if kind == Kind.TRAVEL:
		# Preserve frame-1 torso sweep on the very first active tick; continuously sweep every tick thereafter.
		if _tick_count > 1:
			_prev_sim_pos = sim_pos
		if homing_strength > 0.0 and owner_fighter != null and owner_fighter.opponent != null and owner_fighter.opponent.health > 0.0:
			var tgt := owner_fighter.opponent.sim_pos + Vector2(0.0, -96.0)
			var to_tgt := tgt - sim_pos
			if to_tgt.length_squared() > 16.0:
				var cur_spd := maxf(sim_vel.length(), 420.0)
				var des_vel := to_tgt.normalized() * cur_spd
				sim_vel = sim_vel.lerp(des_vel, clampf(homing_strength * Balance.DT, 0.0, 0.35))
		sim_vel.y += gravity * Balance.DT
		sim_pos += sim_vel * Balance.DT
		if not is_zero_approx(spin_dps) and _sprite != null:
			_sprite.rotation_degrees += spin_dps * float(facing) * Balance.DT
		elif align_vel_rot and _sprite != null and sim_vel.length_squared() > 16.0:
			_sprite.rotation = atan2(sim_vel.y, absf(sim_vel.x)) * float(facing)
		if fx_parent != null and trail_type != &"":
			if trail_type == &"dust" and _tick_count % 4 == 0:
				CombatVfx.spawn_dust_puff(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), facing, 5)
			elif trail_type == &"lightning" and _tick_count % 4 == 0:
				CombatVfx.spawn_lightning_arc(fx_parent, sim_pos, sim_pos + Vector2(-float(facing) * 75.0, -20.0), trail_color, 0.16, 5.0, 2)
			elif trail_type == &"fire" and _tick_count % 4 == 0:
				CombatVfx.spawn_radial_burst(fx_parent, sim_pos, trail_color, 5, 170.0, 0.16)
			elif trail_type == &"slash" and _tick_count % 6 == 0:
				CombatVfx.spawn_shockwave_ring(fx_parent, sim_pos, trail_color, 72.0, 0.16, 1.0, 5.0)
			elif trail_type == &"steel" and _tick_count % 3 == 0:
				CombatVfx.spawn_slash_arc(fx_parent, sim_pos, facing, Color(0.92, 0.94, 0.98), 34.0, -1.2, 1.2, 4.5, 0.09)
			elif trail_type == &"frost" and _tick_count % 3 == 0:
				CombatVfx.spawn_radial_burst(fx_parent, sim_pos, trail_color, 6, 195.0, 0.15)

		if sim_pos.y > Balance.FLOOR_Y - 12.0:
			sim_pos.y = Balance.FLOOR_Y - 12.0
			if floor_bounces > 0 and (gravity > 0.0 or sim_vel.y > 0.0):
				floor_bounces -= 1
				sim_vel.y = -maxf(320.0, absf(sim_vel.y) * 0.72)
				if fx_parent != null:
					CombatVfx.spawn_shockwave_ring(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 78.0, 0.20, 0.28, 6.0)
				AudioManager.play_sfx(&"hit_light", 1.2, 1.55)
			elif gravity > 0.0 or sim_vel.y > 0.0:
				if impact_shatter and fx_parent != null:
					CombatVfx.spawn_ground_shatter(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 1.25)
					CombatVfx.spawn_shockwave_ring(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 155.0, 0.28, 0.26, 9.0)
				_spawn_detonation(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), true)
				finished = true
		if sim_pos.x < -140.0 or sim_pos.x > arena_width + 140.0:
			finished = true

	elif kind == Kind.VISUAL_ONLY and kinetic_mode != &"":
		match kinetic_mode:
			&"charge_dash", &"pincer_converge":
				# Deterministic ease-out lunge from kinetic_center -> kinetic_target (ALWAYS lands dead-on enemy!)
				var dur_imp := maxf(1.0, float(kinetic_impact_tick))
				var prog := clampf(float(_tick_count) / dur_imp, 0.0, 1.0)
				var ease_p := 1.0 - pow(1.0 - prog, 2.4)
				if prog < 1.0:
					sim_pos = kinetic_center.lerp(kinetic_target, ease_p)
				else:
					# Slight follow-through past enemy after impact
					sim_pos += sim_vel * Balance.DT
					sim_vel *= 0.82
				if not is_zero_approx(spin_dps) and _sprite != null:
					_sprite.rotation_degrees += spin_dps * float(facing) * Balance.DT
				if not kinetic_impacted and _tick_count >= kinetic_impact_tick:
					kinetic_impacted = true
					_trigger_kinetic_beat_hit()
					if _sprite != null:
						_sprite.scale = Vector2(kinetic_base_scale * 1.20, kinetic_base_scale * 0.94)
					if fx_parent != null:
						CombatVfx.spawn_shockwave_ring(fx_parent, kinetic_target, trail_color, 92.0, 0.18, 0.45, 6.0)
				elif _sprite != null:
					_sprite.scale = _sprite.scale.lerp(Vector2(kinetic_base_scale, kinetic_base_scale), 0.24)
			&"sky_drop":
				if not kinetic_impacted:
					sim_vel.y += gravity * Balance.DT
					sim_pos += sim_vel * Balance.DT
					if not is_zero_approx(spin_dps) and _sprite != null:
						_sprite.rotation_degrees += spin_dps * float(facing) * Balance.DT
					if sim_pos.y >= kinetic_target.y:
						sim_pos.y = kinetic_target.y
						sim_vel = Vector2.ZERO
						kinetic_impacted = true
						_trigger_kinetic_beat_hit()
						if _sprite != null:
							_sprite.scale = Vector2(kinetic_base_scale * 1.24, kinetic_base_scale * 0.80)
						if fx_parent != null:
							CombatVfx.spawn_shockwave_ring(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 124.0, 0.22, 0.26, 7.0)
							CombatVfx.spawn_ground_shatter(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 1.0)
				elif _sprite != null:
					_sprite.scale = _sprite.scale.lerp(Vector2(kinetic_base_scale, kinetic_base_scale), 0.22)
			&"floor_erupt":
				var ep := clampf(float(_tick_count) / 7.0, 0.0, 1.0)
				var ease_out := 1.0 - pow(1.0 - ep, 3.0)
				sim_pos.y = lerpf(kinetic_center.y + 64.0, kinetic_target.y, ease_out)
				if _sprite != null:
					var sy := lerpf(0.24, 1.16, ease_out) if ep < 1.0 else lerpf(_sprite.scale.y / maxf(0.01, kinetic_base_scale), 1.0, 0.22)
					_sprite.scale = Vector2(kinetic_base_scale * lerpf(0.88, 1.04, ease_out), kinetic_base_scale * sy)
				if not kinetic_impacted and _tick_count == 3:
					kinetic_impacted = true
					_trigger_kinetic_beat_hit()
					if fx_parent != null:
						CombatVfx.spawn_shockwave_ring(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 110.0, 0.20, 0.28, 6.0)
			&"orbit_swirl":
				kinetic_orbit_angle += kinetic_orbit_speed * float(facing) * Balance.DT
				sim_pos = kinetic_center + Vector2(cos(kinetic_orbit_angle) * kinetic_orbit_r.x, sin(kinetic_orbit_angle) * kinetic_orbit_r.y)
				var depth_s := 1.0 + sin(kinetic_orbit_angle) * 0.14
				if _sprite != null:
					_sprite.scale = Vector2(kinetic_base_scale * depth_s, kinetic_base_scale * depth_s)
					if not is_zero_approx(spin_dps):
						_sprite.rotation_degrees += spin_dps * float(facing) * Balance.DT
				if not kinetic_impacted and _tick_count >= 8:
					kinetic_impacted = true
					_trigger_kinetic_beat_hit()
			&"boomerang":
				sim_vel += kinetic_accel * Balance.DT
				sim_pos += sim_vel * Balance.DT
				if _sprite != null and not is_zero_approx(spin_dps):
					_sprite.rotation_degrees += spin_dps * float(facing) * Balance.DT
				if not kinetic_impacted and _tick_count >= kinetic_impact_tick:
					kinetic_impacted = true
					_trigger_kinetic_beat_hit()
					if fx_parent != null:
						CombatVfx.spawn_shockwave_ring(fx_parent, kinetic_target, trail_color, 88.0, 0.18, 0.75, 5.0)
			&"beam_strike":
				sim_pos += sim_vel * Balance.DT
				sim_vel *= 0.86
				if _sprite != null:
					var bp := clampf(float(_tick_count) / 5.0, 0.0, 1.0)
					var sx := lerpf(0.55, 1.38, bp) if bp < 1.0 else lerpf(_sprite.scale.x / maxf(0.01, kinetic_base_scale), 1.0, 0.22)
					_sprite.scale = Vector2(kinetic_base_scale * sx, kinetic_base_scale * lerpf(1.08, 0.96, bp))
				if not kinetic_impacted and _tick_count == 3:
					kinetic_impacted = true
					_trigger_kinetic_beat_hit()
					if fx_parent != null:
						CombatVfx.spawn_shockwave_ring(fx_parent, kinetic_target, trail_color, 98.0, 0.18, 0.85, 6.0)
			&"blink_ghost":
				sim_pos += sim_vel * Balance.DT
				sim_vel *= 0.84
				if not kinetic_impacted and _tick_count >= 3:
					kinetic_impacted = true
					_trigger_kinetic_beat_hit()
				var gp := clampf(float(life_frames) / float(kinetic_total_life), 0.0, 1.0)
				modulate.a = kinetic_base_alpha * gp
		if kinetic_mode != &"blink_ghost" and life_frames <= kinetic_fade_tail:
			modulate.a = kinetic_base_alpha * clampf(float(life_frames) / float(maxi(1, kinetic_fade_tail)), 0.0, 1.0)

	if follow_owner and owner_fighter != null:
		facing = owner_fighter.facing
		var f_anchor_y := Balance.FLOOR_Y if floor_locked else owner_fighter.sim_pos.y
		sim_pos = Vector2(
			clampf(owner_fighter.sim_pos.x + float(facing) * spawn_offset.x, 48.0, arena_width - 48.0),
			f_anchor_y + spawn_offset.y
		)
		if _sprite != null:
			_sprite.flip_h = facing < 0
	if kind == Kind.VISUAL_ONLY and kinetic_mode == &"" and visual_fade_tail > 0 and life_frames <= visual_fade_tail:
		modulate.a = visual_base_alpha * clampf(float(life_frames) / float(maxi(1, visual_fade_tail)), 0.0, 1.0)

	life_frames -= 1
	if life_frames <= 0:
		finished = true
	global_position = sim_pos


func get_rect() -> Rect2:
	if kind == Kind.SKY_STRIKE:
		return Rect2(sim_pos.x - box_size.x * 0.5, sim_pos.y - box_size.y, box_size.x, box_size.y)
	return Rect2(sim_pos.x - box_size.x * 0.5, sim_pos.y - box_size.y * 0.5, box_size.x, box_size.y)


func is_active_combat() -> bool:
	return not finished and kind != Kind.VISUAL_ONLY and _active_started and hits_left > 0


func check_hit(defender: Fighter) -> StringName:
	if not is_active_combat() or hit_cooldown > 0:
		return &""
	var rect := get_rect()
	if kind == Kind.TRAVEL and _prev_sim_pos.distance_squared_to(sim_pos) > 1.0:
		# Continuous swept AABB between _prev_sim_pos and sim_pos prevents fast shots/waves from tunneling past close/dashing foes.
		var prev_rect := Rect2(_prev_sim_pos.x - box_size.x * 0.5, _prev_sim_pos.y - box_size.y * 0.5, box_size.x, box_size.y)
		rect = rect.merge(prev_rect)
	var allow_otg := is_ultimate or hits_otg or height == &"low" \
		or move_name in [&"skill_low", &"skill_ground", &"skill_neutral", &"skill_forward", &"skill_back", &"skill_air", &"crouch_light", &"crouch_heavy", &"crouch_seize"]
	if defender == null or defender == owner_fighter or not defender.can_be_hit(allow_otg):
		return &""
	if height == &"high" and defender.is_crouching():
		return &""
	var def_in_combo := defender.state_machine.state in [StateMachine.State.HITSTUN, StateMachine.State.PARRIED, StateMachine.State.KNOCKDOWN]
	# Only let genuinely airborne jumps (28px+ off the floor) hop over low skill projectiles!
	if height == &"low" and defender.is_airborne() and defender.sim_pos.y < Balance.FLOOR_Y - 28.0 and not def_in_combo:
		return &""
	if def_in_combo and (is_ultimate or Balance.SKILL_COOLDOWNS.has(move_name)):
		rect = Rect2(rect.position.x - 18.0, rect.position.y - 68.0, rect.size.x + 36.0, rect.size.y + 84.0)
	if not rect.intersects(defender.hurtbox.get_rect(defender.sim_pos)):
		return &""
	if not is_ultimate and defender.is_in_parry_window(height):
		return &"parry"
	return &"block" if defender.blocks_attack_height(height) else &"hit"


func set_slowmo_scale(s: float) -> void:
	if _sprite != null:
		_sprite.speed_scale = s
	if _telegraph_sprite != null:
		_telegraph_sprite.speed_scale = s


func reverse_visual(new_facing: int) -> void:
	facing = new_facing
	if _sprite != null:
		_sprite.flip_h = (facing < 0)
		_sprite.rotation_degrees = -_sprite.rotation_degrees
		_sprite.modulate = Color(1.0, 0.86, 0.38)


func _spawn_detonation(fx_parent: Node, pos: Vector2, force_ground: bool = false) -> void:
	if fx_parent == null or detonate_fx.is_empty():
		return
	# Anchor artillery explosions cleanly IN THE GROUND on Balance.FLOOR_Y (only air-burst high anti-air flak!).
	var is_air_flak := (not force_ground) and (not is_ultimate) and move_name == &"skill_back" and pos.y < (Balance.FLOOR_Y - 190.0)
	var ground_anchor := Vector2(pos.x, pos.y if is_air_flak else Balance.FLOOR_Y)
	# Frame height is 144px with explosion base/debris at y=136 (+64px below center), so offset Y by -62*scale!
	var sprite_pos := ground_anchor if is_air_flak else Vector2(pos.x, Balance.FLOOR_Y - 62.0 * detonate_scale)
	if ResourceLoader.exists(detonate_fx):
		var blast := AnimatedSprite2D.new()
		blast.sprite_frames = load(detonate_fx)
		blast.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		blast.scale = Vector2(detonate_scale, detonate_scale)
		blast.flip_h = (facing < 0)
		blast.global_position = sprite_pos
		blast.z_index = 9
		fx_parent.add_child(blast)
		blast.play(&"default")
		blast.animation_finished.connect(blast.queue_free)
	if not is_air_flak:
		CombatVfx.spawn_ground_shatter(fx_parent, Vector2(pos.x, Balance.FLOOR_Y), trail_color, 1.45 if is_ultimate else 1.15)
		CombatVfx.spawn_shockwave_ring(fx_parent, Vector2(pos.x, Balance.FLOOR_Y), trail_color, 178.0 if is_ultimate else 142.0, 0.28, 0.26, 10.0)
		CombatVfx.spawn_radial_burst(fx_parent, Vector2(pos.x, Balance.FLOOR_Y - 22.0), trail_color, 14, 380.0, 0.24)
	else:
		CombatVfx.spawn_shockwave_ring(fx_parent, ground_anchor, trail_color, 132.0, 0.24, 0.9, 8.0)
		CombatVfx.spawn_radial_burst(fx_parent, ground_anchor, trail_color, 12, 340.0, 0.22)
	if detonate_sfx != &"":
		AudioManager.play_sfx(detonate_sfx, -2.0 if not is_ultimate else -1.0, 1.0)


func register_contact() -> void:
	hits_left -= 1
	hit_cooldown = hit_interval
	var fx_parent := get_parent()
	if fx_parent != null and is_ultimate:
		CombatVfx.spawn_shockwave_ring(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 148.0, 0.26, 0.28, 10.0)
		CombatVfx.spawn_radial_burst(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y - 36.0), trail_color, 14, 420.0, 0.28)
		if impact_shatter:
			CombatVfx.spawn_ground_shatter(fx_parent, Vector2(sim_pos.x, Balance.FLOOR_Y), trail_color, 1.25)
	if hits_left <= 0 and kind == Kind.TRAVEL:
		_spawn_detonation(fx_parent, sim_pos, is_ultimate)
		finished = true


func is_rollback_synced() -> bool:
	return kind != Kind.VISUAL_ONLY or kinetic_beat_damage > 0.0


func export_state() -> Dictionary:
	return {
		"owner_idx": owner_fighter.player_index if owner_fighter != null else 0,
		"kind": int(kind),
		"sim_pos": sim_pos,
		"prev_sim_pos": _prev_sim_pos,
		"sim_vel": sim_vel,
		"gravity": gravity,
		"facing": facing,
		"box_size": box_size,
		"damage": damage,
		"height": height,
		"is_ultimate": is_ultimate,
		"hits_otg": hits_otg,
		"cancel_on_owner_hit": cancel_on_owner_hit,
		"knockdown": knockdown,
		"launcher": launcher,
		"launch_vel": launch_vel,
		"hitstun_frames": hitstun_frames,
		"hitstop_frames": hitstop_frames,
		"meter_gain": meter_gain,
		"chip_ratio": chip_ratio,
		"move_name": move_name,
		"delay_frames": delay_frames,
		"life_frames": life_frames,
		"hits_left": hits_left,
		"hit_cooldown": hit_cooldown,
		"hit_interval": hit_interval,
		"clash_fx_cooldown": clash_fx_cooldown,
		"finished": finished,
		"trail_type": trail_type,
		"trail_color": trail_color,
		"impact_shatter": impact_shatter,
		"launch_pillar": launch_pillar,
		"launch_slash": launch_slash,
		"launch_spear": launch_spear,
		"launch_phalanx": launch_phalanx,
		"phalanx_angle": phalanx_angle,
		"phalanx_count": phalanx_count,
		"spear_length": spear_length,
		"spear_thickness": spear_thickness,
		"follow_owner_on_delay": follow_owner_on_delay,
		"follow_owner": follow_owner,
		"visual_fade_tail": visual_fade_tail,
		"visual_base_alpha": visual_base_alpha,
		"floor_locked": floor_locked,
		"spawn_offset": spawn_offset,
		"track_target_x": track_target_x,
		"target_x_offset": target_x_offset,
		"spin_dps": spin_dps,
		"floor_bounces": floor_bounces,
		"pierces_projectiles": pierces_projectiles,
		"triggers_kharl_chain": triggers_kharl_chain,
		"ground_bounce_air": ground_bounce_air,
		"guard_crush": guard_crush,
		"wall_bounce": wall_bounce,
		"homing_strength": homing_strength,
		"detonate_fx": detonate_fx,
		"detonate_scale": detonate_scale,
		"detonate_sfx": detonate_sfx,
		"align_vel_rot": align_vel_rot,
		"active_started": _active_started,
		"tick_count": _tick_count,
		"kinetic_mode": kinetic_mode,
		"kinetic_target": kinetic_target,
		"kinetic_center": kinetic_center,
		"kinetic_base_scale": kinetic_base_scale,
		"kinetic_drag": kinetic_drag,
		"kinetic_accel": kinetic_accel,
		"kinetic_orbit_r": kinetic_orbit_r,
		"kinetic_orbit_angle": kinetic_orbit_angle,
		"kinetic_orbit_speed": kinetic_orbit_speed,
		"kinetic_impact_tick": kinetic_impact_tick,
		"kinetic_impacted": kinetic_impacted,
		"kinetic_fade_tail": kinetic_fade_tail,
		"kinetic_base_alpha": kinetic_base_alpha,
		"kinetic_total_life": kinetic_total_life,
		"kinetic_beat_damage": kinetic_beat_damage,
		"kinetic_attacker_idx": kinetic_attacker.player_index if kinetic_attacker != null else 0,
		"kinetic_defender_idx": kinetic_defender.player_index if kinetic_defender != null else 0,
		"fx_frames_path": _fx_frames_path,
		"telegraph_frames_path": _telegraph_frames_path,
		"init_scale": _init_scale,
		"init_additive": _init_additive,
		"init_tint": _init_tint,
		"init_rot_deg": _init_rot_deg,
		"z_index": z_index,
	}


func import_state(d: Dictionary, owner_f: Fighter, f1: Fighter = null, f2: Fighter = null) -> void:
	owner_fighter = owner_f
	kind = int(d["kind"]) as Kind
	sim_pos = d["sim_pos"]
	_prev_sim_pos = d.get("prev_sim_pos", sim_pos)
	sim_vel = d["sim_vel"]
	gravity = float(d["gravity"])
	facing = int(d["facing"])
	box_size = d["box_size"]
	damage = float(d["damage"])
	height = d["height"]
	is_ultimate = bool(d["is_ultimate"])
	hits_otg = bool(d["hits_otg"])
	cancel_on_owner_hit = bool(d["cancel_on_owner_hit"])
	knockdown = bool(d["knockdown"])
	launcher = bool(d["launcher"])
	launch_vel = d["launch_vel"]
	hitstun_frames = int(d["hitstun_frames"])
	hitstop_frames = int(d["hitstop_frames"])
	meter_gain = float(d["meter_gain"])
	chip_ratio = float(d["chip_ratio"])
	move_name = d["move_name"]
	delay_frames = int(d["delay_frames"])
	life_frames = int(d["life_frames"])
	hits_left = int(d["hits_left"])
	hit_cooldown = int(d["hit_cooldown"])
	hit_interval = int(d["hit_interval"])
	clash_fx_cooldown = int(d["clash_fx_cooldown"])
	finished = bool(d["finished"])
	trail_type = d["trail_type"]
	trail_color = d["trail_color"]
	impact_shatter = bool(d["impact_shatter"])
	launch_pillar = bool(d["launch_pillar"])
	launch_slash = bool(d["launch_slash"])
	launch_spear = bool(d["launch_spear"])
	launch_phalanx = bool(d["launch_phalanx"])
	phalanx_angle = float(d["phalanx_angle"])
	phalanx_count = int(d["phalanx_count"])
	spear_length = float(d["spear_length"])
	spear_thickness = float(d["spear_thickness"])
	follow_owner_on_delay = bool(d["follow_owner_on_delay"])
	follow_owner = bool(d.get("follow_owner", false))
	visual_fade_tail = int(d.get("visual_fade_tail", 0))
	visual_base_alpha = float(d.get("visual_base_alpha", 1.0))
	floor_locked = bool(d["floor_locked"])
	spawn_offset = d["spawn_offset"]
	track_target_x = bool(d["track_target_x"])
	target_x_offset = float(d["target_x_offset"])
	spin_dps = float(d["spin_dps"])
	floor_bounces = int(d["floor_bounces"])
	pierces_projectiles = bool(d["pierces_projectiles"])
	triggers_kharl_chain = bool(d["triggers_kharl_chain"])
	ground_bounce_air = bool(d["ground_bounce_air"])
	guard_crush = bool(d["guard_crush"])
	wall_bounce = bool(d["wall_bounce"])
	homing_strength = float(d["homing_strength"])
	detonate_fx = String(d.get("detonate_fx", ""))
	detonate_scale = float(d.get("detonate_scale", 1.65))
	detonate_sfx = d.get("detonate_sfx", &"")
	align_vel_rot = bool(d.get("align_vel_rot", false))
	_active_started = bool(d["active_started"])
	_tick_count = int(d["tick_count"])
	kinetic_mode = d.get("kinetic_mode", &"")
	kinetic_target = d.get("kinetic_target", Vector2.ZERO)
	kinetic_center = d.get("kinetic_center", Vector2.ZERO)
	kinetic_base_scale = float(d.get("kinetic_base_scale", 1.75))
	kinetic_drag = float(d.get("kinetic_drag", 1.0))
	kinetic_accel = d.get("kinetic_accel", Vector2.ZERO)
	kinetic_orbit_r = d.get("kinetic_orbit_r", Vector2(88.0, 34.0))
	kinetic_orbit_angle = float(d.get("kinetic_orbit_angle", 0.0))
	kinetic_orbit_speed = float(d.get("kinetic_orbit_speed", 11.5))
	kinetic_impact_tick = int(d.get("kinetic_impact_tick", 12))
	kinetic_impacted = bool(d.get("kinetic_impacted", false))
	kinetic_fade_tail = int(d.get("kinetic_fade_tail", 6))
	kinetic_base_alpha = float(d.get("kinetic_base_alpha", 1.0))
	kinetic_total_life = int(d.get("kinetic_total_life", 24))
	kinetic_beat_damage = float(d.get("kinetic_beat_damage", 0.0))
	var ka_idx := int(d.get("kinetic_attacker_idx", 0))
	var kd_idx := int(d.get("kinetic_defender_idx", 0))
	kinetic_attacker = f1 if ka_idx == 1 else (f2 if ka_idx == 2 else null)
	kinetic_defender = f1 if kd_idx == 1 else (f2 if kd_idx == 2 else null)
	_fx_frames_path = String(d.get("fx_frames_path", ""))
	_telegraph_frames_path = String(d.get("telegraph_frames_path", ""))
	_init_scale = float(d.get("init_scale", 1.75))
	_init_additive = bool(d.get("init_additive", true))
	_init_tint = d.get("init_tint", Color.WHITE)
	_init_rot_deg = float(d.get("init_rot_deg", 0.0))
	z_index = int(d.get("z_index", 5))
	if _sprite == null and not _fx_frames_path.is_empty():
		if kind == Kind.SKY_STRIKE and not _telegraph_frames_path.is_empty() and ResourceLoader.exists(_telegraph_frames_path):
			_telegraph_sprite = AnimatedSprite2D.new()
			_telegraph_sprite.sprite_frames = load(_telegraph_frames_path)
			_telegraph_sprite.scale = Vector2(2.2, 1.7)
			_telegraph_sprite.position = Vector2(0, -48)
			var tmat := CanvasItemMaterial.new()
			tmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			_telegraph_sprite.material = tmat
			add_child(_telegraph_sprite)
			_telegraph_sprite.play(&"default")
		_build_sprite(_fx_frames_path, _init_scale, _init_additive, _init_tint, _init_rot_deg)
		if kind == Kind.SKY_STRIKE and _sprite != null:
			_sprite.position = Vector2(0, -295)
	if kind == Kind.SKY_STRIKE:
		if _telegraph_sprite != null:
			_telegraph_sprite.visible = delay_frames > 0
		if _sprite != null:
			_sprite.visible = delay_frames <= 0
		visible = true
	else:
		visible = delay_frames <= 0
	global_position = sim_pos

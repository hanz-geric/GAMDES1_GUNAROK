class_name CombatVfx
extends Node2D
## High-impact Anime-Fighter Combat VFX Engine (Street Fighter / Guilty Gear / Tekken feel).
## Multi-layered luminous additive bloom, tapered crescent weapon slashes, glowing
## molten ground fissures, plasma lightning bolts, supersonic Mach-cone sniper beams,
## and dramatic Super-Art flashes. Purely visual (Section 13.3).

enum Kind {
	SLASH_ARC,
	SHOCKWAVE_RING,
	GROUND_SHATTER,
	DUST_PUFF,
	LIGHTNING_ARC,
	SNIPER_BEAM,
	SNIPER_RETICLE,
	RADIAL_BURST,
	SUPER_BACKDROP,
	SPEAR_THRUST,
	PHALANX_BARRAGE,
	ENERGY_PILLAR,
	IMPACT_FRAME,
}

const _ONE_PIECE_IMPACT_SHADER := """shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear;
uniform vec2 impact_uv = vec2(0.5, 0.5);
uniform float progress = 0.0;
uniform float aspect = 1.7777;
uniform float seed = 1.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 delta = uv - impact_uv;
	vec2 aspect_delta = vec2(delta.x * aspect, delta.y);
	float dist = length(aspect_delta);
	vec2 dir = dist > 0.0001 ? (delta / dist) : vec2(1.0, 0.0);
	float ang = atan(aspect_delta.y, aspect_delta.x);

	// 1. Air-pressure shockwave distortion ring warping the real fighters & stage!
	float ring_r = mix(0.05, 0.94, pow(progress, 0.65));
	float ring_band = exp(-pow((dist - ring_r) * 14.0, 2.0));
	float warp_amt = ring_band * 0.030 * (1.0 - progress * 0.60);
	vec2 w_uv = clamp(uv - dir * warp_amt, vec2(0.002), vec2(0.998));

	// 2. Radial sakuga directional zoom-smear pulling toward the exact hit point
	float blur_str = (0.018 * (1.0 - progress * 0.58)) * smoothstep(0.04, 0.44, dist);
	vec3 s0 = texture(SCREEN_TEXTURE, w_uv).rgb;
	vec3 s1 = texture(SCREEN_TEXTURE, clamp(w_uv - dir * blur_str * 0.45, vec2(0.002), vec2(0.998))).rgb;
	vec3 s2 = texture(SCREEN_TEXTURE, clamp(w_uv - dir * blur_str * 0.90, vec2(0.002), vec2(0.998))).rgb;
	vec3 s3 = texture(SCREEN_TEXTURE, clamp(w_uv - dir * blur_str * 1.45, vec2(0.002), vec2(0.998))).rgb;
	vec3 col = s0 * 0.44 + s1 * 0.28 + s2 * 0.18 + s3 * 0.10;

	// 3. Manga ink edge detection on actual fighter sprites, weapons, and VFX
	vec2 px = SCREEN_PIXEL_SIZE * 2.2;
	float l_l = dot(texture(SCREEN_TEXTURE, clamp(w_uv + vec2(-px.x, 0.0), vec2(0.002), vec2(0.998))).rgb, vec3(0.299, 0.587, 0.114));
	float l_r = dot(texture(SCREEN_TEXTURE, clamp(w_uv + vec2( px.x, 0.0), vec2(0.002), vec2(0.998))).rgb, vec3(0.299, 0.587, 0.114));
	float l_u = dot(texture(SCREEN_TEXTURE, clamp(w_uv + vec2(0.0, -px.y), vec2(0.002), vec2(0.998))).rgb, vec3(0.299, 0.587, 0.114));
	float l_d = dot(texture(SCREEN_TEXTURE, clamp(w_uv + vec2(0.0,  px.y), vec2(0.002), vec2(0.998))).rgb, vec3(0.299, 0.587, 0.114));
	float edge = clamp((abs(l_r - l_l) + abs(l_d - l_u)) * 3.5, 0.0, 1.0);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	// 4. Polar manga concentration lines (Shuchusen) framing outer edges while keeping fighters clear
	float sector = floor((ang + 3.14159265) * 26.0 + seed * 13.0);
	float sub = fract((ang + 3.14159265) * 26.0 + seed * 13.0);
	float rnd = hash11(sector + floor(progress * 3.0) * 37.0);
	float line_start = mix(0.28, 0.60, rnd);
	float half_w = mix(0.05, 0.32, pow(rnd, 1.6)) * smoothstep(line_start, line_start + 0.30, dist);
	float shuchusen = step(abs(sub - 0.5), half_w) * smoothstep(line_start, line_start + 0.06, dist);

	// 5. Crisp exponential 4-point anime contact flash centered cleanly on impact_uv
	float ax = abs(aspect_delta.x);
	float ay = abs(aspect_delta.y);
	float h_flare = exp(-ay * 52.0) * exp(-ax * 2.4);
	float v_flare = exp(-ax * 58.0) * exp(-ay * 4.2);
	float core_flash = exp(-dist * 11.0);
	float star = clamp((h_flare + v_flare * 0.85 + core_flash * 0.95) * (1.0 - progress * 0.72), 0.0, 1.0);

	// 6. 4-Beat One Piece Wano/Egghead Sakuga Strobe (pure B&W manga ink + negative void!)
	vec3 out_rgb = col;
	float out_a = 1.0;

	if (progress < 0.24) {
		float ink = smoothstep(0.30, 0.45, lum);
		vec3 bw = mix(vec3(0.015, 0.015, 0.02), vec3(0.88, 0.875, 0.855), ink);
		bw = mix(bw, vec3(0.012, 0.012, 0.016), smoothstep(0.26, 0.54, edge) * 0.92);
		bw = mix(bw, vec3(0.012, 0.012, 0.016), shuchusen * 0.85);
		bw = mix(bw, vec3(0.88, 0.88, 0.865), clamp(ring_band * 0.85, 0.0, 1.0));
		bw = mix(bw, vec3(0.012, 0.012, 0.016), clamp(star * 0.95, 0.0, 1.0));
		out_rgb = bw;
	} else if (progress < 0.58) {
		float inv_ink = smoothstep(0.26, 0.46, 1.0 - lum);
		vec3 bw = mix(vec3(0.012, 0.012, 0.016), vec3(0.88, 0.88, 0.87), inv_ink);
		bw = mix(bw, vec3(0.90, 0.90, 0.89), smoothstep(0.22, 0.48, edge) * 0.78);
		bw = mix(bw, vec3(0.87, 0.87, 0.855), shuchusen * 0.82);
		bw = mix(bw, vec3(0.90, 0.90, 0.89), clamp(ring_band * 0.92 + star, 0.0, 1.0));
		out_rgb = bw;
	} else if (progress < 0.80) {
		float ink2 = smoothstep(0.36, 0.54, lum);
		vec3 bw = mix(vec3(0.015, 0.015, 0.02), vec3(0.875, 0.87, 0.85), ink2);
		bw = mix(bw, vec3(0.012, 0.012, 0.016), smoothstep(0.25, 0.52, edge) * 0.85);
		bw = mix(bw, vec3(0.012, 0.012, 0.016), shuchusen * 0.70);
		bw = mix(bw, vec3(0.90, 0.90, 0.89), clamp(star * 0.90 + ring_band * 0.75, 0.0, 1.0));
		out_rgb = bw;
	} else {
		float f = clamp((progress - 0.80) / 0.20, 0.0, 1.0);
		float inv_f = 1.0 - f;
		vec3 punched = clamp((col - 0.5) * (1.0 + 0.85 * inv_f) + 0.5, 0.0, 1.0);
		punched = mix(punched, vec3(0.012, 0.012, 0.016), shuchusen * 0.50 * inv_f);
		punched = mix(punched, vec3(0.90, 0.90, 0.885), ring_band * 0.55 * inv_f);
		out_rgb = punched;
		out_a = inv_f;
	}

	COLOR = vec4(out_rgb, out_a);
}
"""

static var _impact_shader_cache: Shader
static var _active_impact_fx: CombatVfx

var kind: Kind = Kind.SHOCKWAVE_RING
var color: Color = Color(1.0, 0.85, 0.3)
var duration := 0.28
var _life := 0.0
var _radius := 90.0
var _thickness := 12.0
var _angle_a := -1.1
var _angle_b := 1.1
var _tilt_y := 1.0
var _rot_rad := 0.0
var _facing := 1
var _p_from := Vector2.ZERO
var _p_to := Vector2.ZERO
var _particles: Array[Dictionary] = []
var _bolts: Array[PackedVector2Array] = []
var _cracks: Array[PackedVector2Array] = []
var _rng := RandomNumberGenerator.new()
var _impact_layer: CanvasLayer
var _impact_mat: ShaderMaterial


static func _make(parent: Node, pos: Vector2, k: Kind, col: Color, dur: float, z: int, additive: bool = true) -> CombatVfx:
	var fx := CombatVfx.new()
	fx.kind = k
	fx.color = col
	fx.duration = dur
	fx.global_position = pos
	fx.z_index = z
	fx._rng.seed = int(absf(pos.x * 31.0 + pos.y * 17.0)) + int(k) * 997 + parent.get_child_count() * 131
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		fx.material = mat
	parent.add_child(fx)
	return fx


static func spawn_slash_arc(
	parent: Node,
	pos: Vector2,
	facing: int,
	col: Color,
	radius: float = 86.0,
	angle_start: float = -1.25,
	angle_end: float = 1.05,
	thickness: float = 16.0,
	dur: float = 0.20,
	tilt_y: float = 0.78,
	rot_deg: float = 0.0
) -> CombatVfx:
	# Animated progressive head-to-tail steel sword/axe whip-slice (alpha-blended ink+steel+accent,
	# NOT a static floating neon banana!).
	var fx := _make(parent, pos, Kind.SLASH_ARC, col, dur, 6, false)
	fx._facing = facing
	fx._radius = radius
	fx._angle_a = angle_start
	fx._angle_b = angle_end
	fx._thickness = thickness
	fx._tilt_y = tilt_y
	fx._rot_rad = deg_to_rad(rot_deg)
	for i in 10:
		var t := float(i) / 9.0
		var ang := lerpf(angle_start, angle_end, t)
		var local_p := Vector2(cos(ang), sin(ang) * tilt_y).rotated(fx._rot_rad)
		local_p.x *= float(facing)
		var tan_v := Vector2(-sin(ang), cos(ang) * tilt_y).rotated(fx._rot_rad)
		tan_v.x *= float(facing)
		if angle_end < angle_start:
			tan_v = -tan_v
		fx._particles.append({
			"pos": local_p * (radius * fx._rng.randf_range(0.88, 1.08)),
			"vel": (tan_v.normalized() * 0.65 + local_p.normalized() * 0.35) * fx._rng.randf_range(160.0, 340.0),
			"len": fx._rng.randf_range(12.0, 28.0),
			"size": fx._rng.randf_range(1.8, 3.6),
			"spawn_t": t * 0.34,
		})
	return fx


static func spawn_spear_thrust(
	parent: Node,
	pos: Vector2,
	facing: int,
	col: Color,
	length: float = 175.0,
	dur: float = 0.22,
	angle_deg: float = 0.0,
	width_scale: float = 1.0
) -> CombatVfx:
	# Razor-sharp piercing spear/bayonet/sword thrust lance with supersonic Mach shock-collar!
	var fx := _make(parent, pos, Kind.SPEAR_THRUST, col, dur, 6, false)
	fx._facing = facing
	fx._radius = length
	fx._rot_rad = deg_to_rad(angle_deg)
	fx._thickness = width_scale
	for i in 12:
		var fwd := Vector2(cos(fx._rot_rad) * float(facing), sin(fx._rot_rad))
		var perp := Vector2(-fwd.y, fwd.x)
		var along := fx._rng.randf_range(18.0, length * 0.92)
		var off := fx._rng.randf_range(-18.0, 18.0) * width_scale
		fx._particles.append({
			"pos": fwd * along + perp * off,
			"vel": fwd * fx._rng.randf_range(280.0, 560.0) + perp * fx._rng.randf_range(-55.0, 55.0),
			"len": fx._rng.randf_range(16.0, 36.0),
			"size": fx._rng.randf_range(1.8, 3.6),
		})
	return fx


static func spawn_energy_spear(
	parent: Node,
	pos: Vector2,
	facing: int,
	col: Color = Color(1.0, 0.82, 0.28),
	angle_deg: float = 0.0,
	length: float = 165.0,
	travel_dist: float = 520.0,
	dur: float = 0.34,
	thickness: float = 6.2
) -> CombatVfx:
	# ONE badass animated Spartan golden energy spear:
	# 1. Golden summoning Mach ring snaps open
	# 2. Spear materializes tip-first out of the ring
	# 3. Rockets forward at supersonic speed leaving a blazing plasma wake & sparks!
	var fx := _make(parent, pos, Kind.PHALANX_BARRAGE, col, dur, 7, false)
	fx._facing = facing
	fx._rot_rad = deg_to_rad(angle_deg)
	fx._particles.append({
		"origin": Vector2.ZERO,
		"spawn_t": 0.0,
		"len": length,
		"travel": travel_dist,
		"w": thickness,
	})
	return fx


static func spawn_phalanx_barrage(
	parent: Node,
	pos: Vector2,
	facing: int,
	col: Color = Color(1.0, 0.80, 0.28),
	angle_deg: float = 0.0,
	spear_count: int = 8,
	dur: float = 0.72
) -> CombatVfx:
	# Sequential one-by-one golden Spartan energy spears (strictly ordered stagger, NEVER a block!).
	var fx := _make(parent, pos, Kind.PHALANX_BARRAGE, col, dur, 7, false)
	fx._facing = facing
	fx._rot_rad = deg_to_rad(angle_deg)
	var fwd := Vector2(cos(fx._rot_rad) * float(facing), sin(fx._rot_rad))
	var perp := Vector2(-fwd.y, fwd.x)
	for i in spear_count:
		var rank := float(i) / float(maxi(1, spear_count - 1))
		var row_off := (rank - 0.5) * 140.0
		var back_off := -36.0 - float(i % 3) * 28.0
		fx._particles.append({
			"origin": fwd * back_off + perp * row_off,
			"spawn_t": rank * 0.62,
			"len": 155.0 + float(i % 2) * 25.0,
			"travel": 480.0 + float(i % 3) * 55.0,
			"w": 5.8 + float(i % 2) * 1.4,
		})
	return fx


static func spawn_energy_pillar(
	parent: Node,
	pos: Vector2,
	col: Color,
	width: float = 95.0,
	dur: float = 0.28
) -> CombatVfx:
	# Crisp tapered ink-and-force shock-geyser (behind Fighters & Hero Ult FX so sprites stay 100% visible!)
	var fx := _make(parent, pos, Kind.ENERGY_PILLAR, col, dur, 0, false)
	fx._radius = width
	for i in 12:
		fx._particles.append({
			"x": fx._rng.randf_range(-width * 0.55, width * 0.55),
			"y": fx._rng.randf_range(-35.0, 0.0),
			"vy": -fx._rng.randf_range(520.0, 980.0),
			"len": fx._rng.randf_range(36.0, 96.0),
			"w": fx._rng.randf_range(2.0, 4.5),
		})
	return fx


static func spawn_impact_frame(
	parent: Node,
	focus_pos: Vector2,
	accent_col: Color = Color(0.95, 0.22, 0.16),
	dur: float = 0.115
) -> CombatVfx:
	# Authentic One Piece Wano/Egghead FULL-SCREEN Manga Impact Frame post-process!
	# Turns the ACTUAL fighters, weapons, Ultimates & stage into high-contrast B&W ink silhouettes,
	# negative black-void inversion, radial zoom-smear, air-pressure shockwave warp & Shuchusen lines!
	if _active_impact_fx != null and is_instance_valid(_active_impact_fx):
		_active_impact_fx.queue_free()
	if _impact_shader_cache == null:
		_impact_shader_cache = Shader.new()
		_impact_shader_cache.code = _ONE_PIECE_IMPACT_SHADER
	var final_dur := clampf(dur * 1.35, 0.115, 0.165)
	var fx := _make(parent, focus_pos, Kind.IMPACT_FRAME, accent_col, final_dur, 0, false)
	_active_impact_fx = fx

	# Dedicated CanvasLayer (layer = 2: above World/Fighters/VFX, cleanly below HUD on layer 5!)
	var cl := CanvasLayer.new()
	cl.layer = 2
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _impact_shader_cache
	mat.set_shader_parameter(&"progress", 0.0)
	mat.set_shader_parameter(&"seed", fx._rng.randf_range(0.0, 99.0))
	rect.material = mat
	cl.add_child(rect)
	fx.add_child(cl)
	fx._impact_layer = cl
	fx._impact_mat = mat
	fx._sync_impact_shader(0.0)
	return fx


static func spawn_shockwave_ring(
	parent: Node,
	pos: Vector2,
	col: Color,
	max_radius: float = 125.0,
	dur: float = 0.22,
	tilt_y: float = 1.0,
	thickness: float = 7.0
) -> CombatVfx:
	# Clean single high-contrast force ring (behind Fighters & Hero Ult FX so explosions frame them cleanly!)
	var fx := _make(parent, pos, Kind.SHOCKWAVE_RING, col, dur, 0, false)
	fx._radius = max_radius
	fx._tilt_y = tilt_y
	fx._thickness = thickness
	return fx


static func spawn_ground_shatter(
	parent: Node,
	pos: Vector2,
	col: Color = Color(1.0, 0.85, 0.42),
	scale_mult: float = 1.0,
	dur: float = 0.48
) -> CombatVfx:
	# Sleek, perspective-grounded AAA impact crater + radial floor rays + crisp flying shard streaks!
	var fx := _make(parent, pos, Kind.GROUND_SHATTER, col, dur, 0, true)
	fx._radius = 128.0 * scale_mult
	# 10 clean, symmetrical perspective-flattened ground fracture rays (NO wanky spaghetti!)
	for c in 10:
		var ang := (float(c) / 10.0) * TAU + fx._rng.randf_range(-0.08, 0.08)
		var ray_len := fx._rng.randf_range(0.62, 1.05) * fx._radius
		var dir_v := Vector2(cos(ang), sin(ang) * 0.24)
		var mid := dir_v * (ray_len * 0.52) + Vector2(0.0, fx._rng.randf_range(-2.5, 2.5))
		var tip := dir_v * ray_len
		fx._cracks.append(PackedVector2Array([Vector2.ZERO, mid, tip]))
	# 12 crisp luminous shard streaks arcing cleanly upward from ground contact
	for i in 12:
		var side := -1.0 if (i % 2 == 0) else 1.0
		var vx := side * fx._rng.randf_range(70.0, 290.0) * scale_mult
		var vy := fx._rng.randf_range(-340.0, -140.0) * scale_mult
		fx._particles.append({
			"pos": Vector2(side * fx._rng.randf_range(8.0, 34.0) * scale_mult, -2.0),
			"vel": Vector2(vx, vy),
			"len": fx._rng.randf_range(12.0, 26.0) * scale_mult,
			"size": fx._rng.randf_range(2.2, 4.4) * scale_mult,
		})
	return fx


static func spawn_dust_puff(
	parent: Node,
	pos: Vector2,
	dir: int = 0,
	count: int = 8,
	col: Color = Color(0.96, 0.91, 0.82, 0.85),
	dur: float = 0.30
) -> CombatVfx:
	# Clean symmetrical ground-hugging anime shock-plume & soft billowing sand wisps (NO random floating bubbles!).
	var fx := _make(parent, pos, Kind.DUST_PUFF, col, dur, 3, false)
	fx._facing = dir
	fx._radius = clampf(44.0 + float(count) * 4.5, 58.0, 108.0)
	var wisps := clampi(count, 6, 12)
	for i in wisps:
		var side: float
		if dir == 0:
			side = -1.0 if (i % 2 == 0) else 1.0
		else:
			side = -float(dir)
		var tier := float(i / 2) / maxf(1.0, float(wisps / 2))
		var vx := side * lerpf(95.0, 235.0, tier) * fx._rng.randf_range(0.88, 1.12)
		var vy := -lerpf(18.0, 68.0, 1.0 - tier)
		fx._particles.append({
			"pos": Vector2(side * (10.0 + tier * 18.0), -2.0),
			"vel": Vector2(vx, vy),
			"rx": fx._rng.randf_range(14.0, 26.0),
			"ry": fx._rng.randf_range(6.0, 12.0),
			"side": side,
		})
	return fx


static func spawn_lightning_arc(
	parent: Node,
	p_from: Vector2,
	p_to: Vector2,
	col: Color = Color(1.0, 0.94, 0.36),
	dur: float = 0.26,
	thickness: float = 7.0,
	branches: int = 3
) -> CombatVfx:
	var fx := _make(parent, Vector2.ZERO, Kind.LIGHTNING_ARC, col, dur, 0, true)
	fx._p_from = p_from
	fx._p_to = p_to
	fx._thickness = thickness
	fx._bolts.append(fx._build_jagged_bolt(p_from, p_to, 10, 28.0))
	for b in branches:
		var mid := p_from.lerp(p_to, fx._rng.randf_range(0.22, 0.78))
		var offset := Vector2(fx._rng.randf_range(-85.0, 85.0), fx._rng.randf_range(-55.0, 80.0))
		fx._bolts.append(fx._build_jagged_bolt(mid, mid + offset, 5, 16.0))
	return fx


static func spawn_sniper_beam(
	parent: Node,
	p_from: Vector2,
	p_to: Vector2,
	col: Color = Color(0.74, 0.95, 1.0),
	dur: float = 0.48,
	thickness: float = 22.0
) -> CombatVfx:
	var fx := _make(parent, Vector2.ZERO, Kind.SNIPER_BEAM, col, dur, 7, true)
	fx._p_from = p_from
	fx._p_to = p_to
	fx._thickness = thickness
	for i in 6:
		var t := 0.10 + float(i) * 0.16
		fx._particles.append({
			"pos": p_from.lerp(p_to, t),
			"size": 28.0 + float(i) * 9.0,
			"delay": float(i) * 0.022,
		})
	return fx


static func spawn_sniper_reticle(
	parent: Node,
	target_pos: Vector2,
	col: Color = Color(1.0, 0.24, 0.22),
	dur: float = 0.70
) -> CombatVfx:
	var fx := _make(parent, target_pos, Kind.SNIPER_RETICLE, col, dur, 8, true)
	fx._radius = 78.0
	return fx


static func spawn_radial_burst(
	parent: Node,
	pos: Vector2,
	col: Color,
	count: int = 18,
	speed: float = 460.0,
	dur: float = 0.34
) -> CombatVfx:
	var fx := _make(parent, pos, Kind.RADIAL_BURST, col, dur, 0, true)
	for i in count:
		var ang := (float(i) / float(maxi(1, count))) * TAU + fx._rng.randf_range(-0.18, 0.18)
		var spd := speed * fx._rng.randf_range(0.45, 1.25)
		fx._particles.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"len": fx._rng.randf_range(16.0, 42.0),
			"size": fx._rng.randf_range(2.5, 5.5),
		})
	return fx


static func spawn_air_scythes(
	parent: Node,
	pos: Vector2,
	col: Color,
	count: int = 7,
	radius: float = 180.0,
	dur: float = 0.20,
	spread: float = 1.0
) -> void:
	# Anime compressed-air crescents: several short curved blades thrown off at
	# random angles, each a different size and starting a beat apart, so they
	# read as fast slashes of displaced air rather than a tidy ring.
	#
	# SLASH_ARC already draws a crescent and takes a rotation, so this is a
	# scatter of them rather than a new effect kind. The randomness is the
	# point - evenly spaced arcs read as a mandala, not as force.
	for i in count:
		var ang := randf_range(0.0, 360.0)
		var r := radius * randf_range(0.62, 1.35) * spread
		var span := randf_range(0.45, 0.95)          # short blades, not long sweeps
		var mid := randf_range(-0.35, 0.35)
		spawn_slash_arc(
			parent, pos,
			1 if randf() < 0.5 else -1,
			col,
			r,
			mid - span,
			mid + span,
			randf_range(7.0, 15.0),                   # thin: a blade, not a smear
			dur * randf_range(0.70, 1.25),
			randf_range(0.55, 1.0),
			ang)


static func spawn_radial_implode(
	parent: Node,
	pos: Vector2,
	col: Color,
	count: int = 18,
	radius: float = 220.0,
	dur: float = 0.34
) -> CombatVfx:
	# A vacuum, not a blast. Hans's Sky Vacuum Pose draws the abdomen IN, so an
	# expanding ring would contradict the animation - the air has to rush toward
	# him instead. RADIAL_BURST already integrates pos += vel * delta with drag,
	# so seeding each particle out at `radius` with an inward velocity is the
	# only difference, and the drag makes them settle as they converge.
	var fx := spawn_radial_burst(parent, pos, col, count, 0.0, dur)
	for p in fx._particles:
		var ang := fx._rng.randf_range(0.0, TAU)
		var off := Vector2(cos(ang), sin(ang)) * radius * fx._rng.randf_range(0.70, 1.15)
		p["pos"] = off
		p["vel"] = -off / maxf(0.08, dur * 0.55)
	return fx


static func spawn_super_backdrop(
	parent: Node,
	center_pos: Vector2,
	col: Color,
	dur: float = 1.15
) -> CombatVfx:
	# Dramatic moody dark-ink Super-Art dim + crisp manga radial focus needles (NO neon rectangles!)
	var fx := _make(parent, center_pos, Kind.SUPER_BACKDROP, col, dur, -1, false)
	fx._radius = 320.0
	for i in 24:
		var ang := (float(i) / 24.0) * TAU + fx._rng.randf_range(-0.05, 0.05)
		fx._particles.append({
			"ang": ang,
			"r0": fx._rng.randf_range(160.0, 320.0),
			"w": fx._rng.randf_range(2.5, 7.5),
		})
	return fx


func _build_jagged_bolt(a: Vector2, b: Vector2, segs: int, jitter: float) -> PackedVector2Array:
	var pts := PackedVector2Array([a])
	var delta := b - a
	var perp := Vector2(-delta.y, delta.x).normalized()
	for i in range(1, segs):
		var t := float(i) / float(segs)
		var base := a.lerp(b, t)
		var off := perp * _rng.randf_range(-jitter, jitter)
		pts.append(base + off)
	pts.append(b)
	return pts


func _exit_tree() -> void:
	if _active_impact_fx == self:
		_active_impact_fx = null


func _sync_impact_shader(t: float) -> void:
	if _impact_mat == null:
		return
	var vp := get_viewport()
	if vp != null:
		var vp_size := vp.get_visible_rect().size
		if vp_size.x > 1.0 and vp_size.y > 1.0:
			var sp := vp.get_canvas_transform() * global_position
			var uv := Vector2(clampf(sp.x / vp_size.x, 0.06, 0.94), clampf(sp.y / vp_size.y, 0.08, 0.92))
			_impact_mat.set_shader_parameter(&"impact_uv", uv)
			_impact_mat.set_shader_parameter(&"aspect", vp_size.x / vp_size.y)
	_impact_mat.set_shader_parameter(&"progress", clampf(t, 0.0, 1.0))


func _process(delta: float) -> void:
	_life += delta
	if _life >= duration:
		queue_free()
		return
	match kind:
		Kind.IMPACT_FRAME:
			_sync_impact_shader(_life / maxf(duration, 0.001))
			return
		Kind.SLASH_ARC, Kind.RADIAL_BURST, Kind.SPEAR_THRUST:
			for p in _particles:
				p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
				p["vel"] = (p["vel"] as Vector2) * 0.90
		Kind.ENERGY_PILLAR:
			for p in _particles:
				p["y"] = float(p["y"]) + float(p["vy"]) * delta
		Kind.GROUND_SHATTER:
			for p in _particles:
				var v: Vector2 = p["vel"]
				v.y += 1500.0 * delta
				p["vel"] = v
				var np: Vector2 = (p["pos"] as Vector2) + v * delta
				if np.y > 0.0:
					np.y = 0.0
					v.y *= -0.24
					v.x *= 0.6
					p["vel"] = v
				p["pos"] = np
		Kind.DUST_PUFF:
			for p in _particles:
				p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
				p["vel"] = (p["vel"] as Vector2) * 0.87
		Kind.SUPER_BACKDROP, Kind.IMPACT_FRAME, Kind.PHALANX_BARRAGE:
			pass
	queue_redraw()


func _draw() -> void:
	var t := clampf(_life / maxf(duration, 0.001), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var alpha := clampf(1.0 - pow(t, 1.65), 0.0, 1.0)

	match kind:
		Kind.SLASH_ARC:
			# True progressive animated sword/axe whip-slice:
			# Leading blade tip whips rapidly from _angle_a -> _angle_b while the trailing wake chases behind!
			var head_p := clampf(0.14 + 0.86 * (1.0 - pow(1.0 - clampf(t * 2.85, 0.0, 1.0), 2.4)), 0.0, 1.0)
			var tail_p := clampf(pow(clampf((t - 0.14) / 0.86, 0.0, 1.0), 1.35), 0.0, 0.98)
			if head_p - tail_p > 0.03:
				var r := _radius * (0.90 + 0.16 * ease_out)
				var segs := 18
				var ink_outer := PackedVector2Array()
				var ink_inner := PackedVector2Array()
				var wake_outer := PackedVector2Array()
				var wake_inner := PackedVector2Array()
				var steel_outer := PackedVector2Array()
				var steel_inner := PackedVector2Array()
				var edge_pts := PackedVector2Array()
				var w_max := _thickness * (1.18 - 0.62 * t)
				for i in range(segs + 1):
					var f := float(i) / float(segs)
					var prog := lerpf(tail_p, head_p, f)
					var ang := lerpf(_angle_a, _angle_b, prog)
					# Asymmetric blade profile: razor point at leading tip (f=1), widest near f=0.76, crisp whisper tail at f=0!
					var taper := pow(sin(f * PI), 0.65) * (0.38 + 0.62 * pow(f, 0.55))
					var base_n := Vector2(cos(ang), sin(ang) * _tilt_y).rotated(_rot_rad)
					var radial := Vector2(base_n.x * float(_facing), base_n.y)
					var out_n := Vector2(cos(ang), sin(ang) / maxf(_tilt_y, 0.25)).rotated(_rot_rad).normalized()
					out_n.x *= float(_facing)
					var p_center := radial * r
					var half_w := w_max * taper
					ink_outer.append(p_center + out_n * (half_w * 0.72 + 2.5))
					ink_inner.append(p_center - out_n * (half_w * 1.12 + 2.0))
					wake_outer.append(p_center + out_n * (half_w * 0.65))
					wake_inner.append(p_center - out_n * (half_w * 1.05))
					steel_outer.append(p_center + out_n * (half_w * 0.56))
					steel_inner.append(p_center - out_n * (half_w * 0.22))
					edge_pts.append(p_center + out_n * (half_w * 0.52))
				ink_inner.reverse()
				wake_inner.reverse()
				steel_inner.reverse()
				ink_outer.append_array(ink_inner)
				wake_outer.append_array(wake_inner)
				steel_outer.append_array(steel_inner)
				# 1. Stark dark-ink contour (pops like Guilty Gear / Samurai Shodown over any stage!)
				draw_colored_polygon(ink_outer, Color(0.03, 0.03, 0.05, alpha * 0.62))
				# 2. Champion accent blade wake
				draw_colored_polygon(wake_outer, Color(color.r, color.g, color.b, alpha * 0.84))
				# 3. Gleaming forged-steel cutting body
				draw_colored_polygon(steel_outer, Color(0.88, 0.94, 1.0, alpha * 0.92))
				# 4. Razor-sharp white-hot leading cutting edge
				draw_polyline(edge_pts, Color(1.0, 1.0, 0.96, alpha), clampf(w_max * 0.18, 1.8, 4.0), true)

			for p in _particles:
				if t < float(p.get("spawn_t", 0.0)):
					continue
				var pos: Vector2 = p["pos"]
				var v: Vector2 = p["vel"]
				var tail := pos - v.normalized() * float(p["len"]) * (1.0 - t * 0.60)
				draw_line(tail, pos, Color(0.04, 0.04, 0.06, alpha * 0.55), float(p["size"]) + 1.8)
				draw_line(tail, pos, Color(color.r, color.g, color.b, alpha * 0.90), float(p["size"]))
				draw_line(tail.lerp(pos, 0.55), pos, Color(1.0, 1.0, 0.96, alpha), float(p["size"]) * 0.55)

		Kind.SPEAR_THRUST:
			# Razor-sharp piercing spear/bayonet/sword thrust lance with supersonic Mach shock-collar!
			var shoot := clampf(1.0 - pow(1.0 - clampf(t * 2.9, 0.0, 1.0), 3.0), 0.0, 1.0)
			var len_now := _radius * (0.18 + 0.92 * shoot)
			var tail_x := _radius * clampf((t - 0.30) * 1.15, 0.0, 0.72)
			var fwd := Vector2(cos(_rot_rad) * float(_facing), sin(_rot_rad))
			var perp := Vector2(-fwd.y, fwd.x)
			var w_sc := _thickness
			var spread := 24.0 * w_sc * (1.0 - t * 0.62)
			var tip_pt := fwd * len_now
			var mid_pt := fwd * lerpf(tail_x, len_now, 0.42)
			var back_pt := fwd * tail_x

			# 1. Stark dark-ink contour + metallic accent thrust lance
			var ink_cone := PackedVector2Array([
				tip_pt + fwd * 4.0,
				mid_pt - perp * (spread + 2.5),
				back_pt,
				mid_pt + perp * (spread + 2.5),
			])
			var outer_cone := PackedVector2Array([
				tip_pt,
				mid_pt - perp * spread,
				back_pt + fwd * 8.0,
				mid_pt + perp * spread,
			])
			var core_cone := PackedVector2Array([
				tip_pt - fwd * 2.0,
				mid_pt - perp * (spread * 0.42),
				back_pt + fwd * 18.0,
				mid_pt + perp * (spread * 0.42),
			])
			draw_colored_polygon(ink_cone, Color(0.03, 0.03, 0.05, alpha * 0.62))
			draw_colored_polygon(outer_cone, Color(color.r, color.g, color.b, alpha * 0.85))
			draw_colored_polygon(core_cone, Color(0.96, 0.98, 1.0, alpha * 0.96))
			# Bright central piercing needle line
			draw_line(back_pt + fwd * 10.0, tip_pt, Color(1.0, 1.0, 0.98, alpha), 3.0 * w_sc)

			# 2. Foreshortened supersonic Mach shock-collar ring around the spear shaft!
			var collar_c := fwd * (len_now * 0.46)
			var cr_y := (18.0 + 30.0 * ease_out) * w_sc
			var cr_x := cr_y * 0.30
			var collar_pts := PackedVector2Array()
			for c_i in range(21):
				var ca := float(c_i) / 20.0 * TAU
				collar_pts.append(collar_c + fwd * (cos(ca) * cr_x) + perp * (sin(ca) * cr_y))
			draw_polyline(collar_pts, Color(0.03, 0.03, 0.05, alpha * 0.55), 4.2, true)
			draw_polyline(collar_pts, Color(1.0, 0.98, 0.92, alpha * 0.90), 2.2, true)

			for p in _particles:
				var pos: Vector2 = p["pos"]
				var v: Vector2 = p["vel"]
				var p_tail := pos - v.normalized() * float(p["len"]) * (1.0 - t * 0.55)
				draw_line(p_tail, pos, Color(color.r, color.g, color.b, alpha * 0.85), float(p["size"]))
				draw_line(p_tail.lerp(pos, 0.5), pos, Color(1.0, 1.0, 0.96, alpha), float(p["size"]) * 0.5)

		Kind.ENERGY_PILLAR:
			# Handcrafted tapered ink-and-force eruption spire (replaces cheap neon rectangles!)
			var w := _radius * (0.95 - 0.72 * t)
			var h := lerpf(160.0, 440.0, ease_out)
			var outer_spire := PackedVector2Array([
				Vector2(-w * 0.58, 0.0),
				Vector2(-w * 0.14, -h),
				Vector2(0.0, -h - 36.0),
				Vector2(w * 0.14, -h),
				Vector2(w * 0.58, 0.0),
			])
			var inner_spire := PackedVector2Array([
				Vector2(-w * 0.24, 0.0),
				Vector2(-w * 0.05, -h * 0.88),
				Vector2(0.0, -h * 0.96),
				Vector2(w * 0.05, -h * 0.88),
				Vector2(w * 0.24, 0.0),
			])
			draw_colored_polygon(outer_spire, Color(0.06, 0.05, 0.08, alpha * 0.65))
			draw_colored_polygon(inner_spire, Color(color.r, color.g, color.b, alpha * 0.52))
			draw_line(Vector2(0.0, 0.0), Vector2(0.0, -h * 0.92), Color(1.0, 0.97, 0.90, alpha * 0.88), maxf(2.0, w * 0.10), true)
			for p in _particles:
				var px: float = float(p["x"]) * (1.0 - t * 0.35)
				var py: float = float(p["y"])
				var pl: float = float(p["len"])
				draw_line(Vector2(px, py), Vector2(px, py + pl), Color(1.0, 0.96, 0.86, alpha * 0.80), float(p["w"]), true)

		Kind.IMPACT_FRAME:
			# Rendered via full-screen One Piece sakuga post-process shader on CanvasLayer (layer = 2)!
			pass

		Kind.SHOCKWAVE_RING:
			var r := lerpf(_radius * 0.20, _radius, ease_out)
			var thick := maxf(1.5, _thickness * (1.0 - t * 0.82))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, _tilt_y))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(0.05, 0.04, 0.06, alpha * 0.45), thick * 1.45, true)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(color.r, color.g, color.b, alpha * 0.68), thick, true)
			draw_arc(Vector2.ZERO, r * 0.97, 0.0, TAU, 36, Color(1.0, 0.97, 0.90, alpha * 0.85), maxf(1.2, thick * 0.36), true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		Kind.GROUND_SHATTER:
			var env := clampf(1.0 - pow(t, 1.5), 0.0, 1.0)
			# Perspective-flattened glowing crater shockwave rings along the arena floor
			var ring_r := lerpf(_radius * 0.22, _radius * 1.12, ease_out)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.24))
			draw_circle(Vector2.ZERO, ring_r * 0.65, Color(color.r, color.g, color.b, env * 0.28))
			draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 40, Color(color.r, color.g, color.b, env * 0.65), 11.0 * (1.0 - t * 0.65), true)
			draw_arc(Vector2.ZERO, ring_r * 0.94, 0.0, TAU, 36, Color(1.0, 0.98, 0.90, env * 0.92), 3.2, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# Symmetrical glowing fracture rays radiating cleanly along ground plane
			var ray_grow := clampf(ease_out * 1.15, 0.0, 1.0)
			for pts in _cracks:
				var p0 := pts[0]
				var p1 := p0.lerp(pts[1], ray_grow)
				var p2 := p0.lerp(pts[2], ray_grow)
				draw_line(p0, p1, Color(color.r, color.g, color.b, env * 0.72), 4.5, true)
				draw_line(p1, p2, Color(color.r, color.g, color.b, env * 0.55), 2.4, true)
				draw_line(p0, p1, Color(1.0, 0.98, 0.90, env * 0.85), 1.8, true)
			# Crisp luminous spark streaks arcing cleanly off the impact point
			for p in _particles:
				var pos: Vector2 = p["pos"]
				var v: Vector2 = p["vel"]
				var tail := pos - v.normalized() * float(p["len"]) * (1.0 - t * 0.6)
				var sz := float(p["size"]) * (1.0 - t * 0.5)
				draw_line(tail, pos, Color(color.r, color.g, color.b, env * 0.85), sz * 1.5, true)
				draw_line(tail.lerp(pos, 0.5), pos, Color(1.0, 0.98, 0.92, env), maxf(1.2, sz * 0.65), true)

		Kind.DUST_PUFF:
			# Sleek ground-hugging anime dust-wave wings + feathered billowing sand mist!
			var env := clampf(1.0 - pow(t, 1.45), 0.0, 1.0)
			var wing_span := _radius * (0.35 + 0.85 * ease_out)
			var wing_h := 16.0 * (1.0 - t * 0.55)
			# Symmetrical left/right (or single-direction) tapered wind-dust floor sweep
			var sides := PackedFloat32Array([-1.0, 1.0]) if _facing == 0 else PackedFloat32Array([-float(_facing)])
			for s in sides:
				var poly := PackedVector2Array([
					Vector2(s * 6.0, 2.0),
					Vector2(s * wing_span, 2.0),
					Vector2(s * wing_span * 0.76, -wing_h * 0.85),
					Vector2(s * wing_span * 0.34, -wing_h * 1.15),
					Vector2(s * 8.0, -wing_h * 0.35),
				])
				draw_colored_polygon(poly, Color(color.r * 0.82, color.g * 0.78, color.b * 0.72, color.a * env * 0.34))
				# Crisp ground air-gust rim streak along the leading edge
				draw_line(
					Vector2(s * wing_span * 0.28, -wing_h * 0.82),
					Vector2(s * wing_span * 0.96, -2.0),
					Color(1.0, 0.98, 0.94, color.a * env * 0.55),
					2.5 * (1.0 - t * 0.5),
					true
				)
			# Soft elliptical ground-hugging mist puffs curling outward
			for p in _particles:
				var pos: Vector2 = p["pos"]
				var rx := float(p["rx"]) * (0.7 + 0.85 * ease_out)
				var ry := float(p["ry"]) * (0.7 + 0.65 * ease_out)
				draw_set_transform(pos, 0.0, Vector2(1.0, ry / maxf(rx, 1.0)))
				draw_circle(Vector2.ZERO, rx, Color(color.r * 0.78, color.g * 0.74, color.b * 0.68, color.a * env * 0.32))
				draw_circle(Vector2(-rx * 0.12, -rx * 0.14), rx * 0.62, Color(1.0, 0.98, 0.94, color.a * env * 0.28))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		Kind.LIGHTNING_ARC:
			var flicker := 1.0 if int(_life * 60.0) % 2 == 0 else 0.75
			var a := alpha * flicker
			for i in _bolts.size():
				var pts := _bolts[i]
				var w := _thickness if i == 0 else (_thickness * 0.52)
				draw_polyline(pts, Color(color.r, color.g, color.b, a * 0.45), w * 3.4)
				draw_polyline(pts, Color(color.r, color.g, color.b, a * 0.92), w * 1.45)
				draw_polyline(pts, Color(1.0, 1.0, 0.96, a), maxf(1.8, w * 0.55))

		Kind.SNIPER_BEAM:
			var w := _thickness * (1.0 - t * 0.72)
			draw_line(_p_from, _p_to, Color(color.r, color.g, color.b, alpha * 0.42), w * 3.0)
			draw_line(_p_from, _p_to, Color(color.r, color.g, color.b, alpha * 0.92), w * 1.2)
			draw_line(_p_from, _p_to, Color(1.0, 1.0, 1.0, alpha), maxf(2.5, w * 0.44))
			var dir := (_p_to - _p_from).normalized()
			var ang := dir.angle()
			for p in _particles:
				var pt := clampf((_life - float(p["delay"])) / maxf(duration - float(p["delay"]), 0.01), 0.0, 1.0)
				if pt <= 0.0:
					continue
				var r := float(p["size"]) * (0.4 + 1.55 * pt)
				var ra := (1.0 - pt) * 0.92
				draw_set_transform(p["pos"] as Vector2, ang, Vector2(0.30, 1.0))
				draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(color.r, color.g, color.b, ra * 0.85), 5.0)
				draw_arc(Vector2.ZERO, r * 0.88, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, ra), 2.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		Kind.SNIPER_RETICLE:
			# Simo Deadeye lock-on reticle snapping tight around the target!
			var r := lerpf(_radius * 1.6, _radius * 0.48, ease_out)
			var spin := _life * 3.2
			var col := Color(color.r, color.g, color.b, alpha * 0.95)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, col, 3.5)
			draw_arc(Vector2.ZERO, r * 0.55, 0.0, TAU, 24, Color(1.0, 0.92, 0.92, alpha * 0.85), 2.0)
			for i in 4:
				var a := spin + float(i) * PI * 0.5
				var d := Vector2(cos(a), sin(a))
				draw_line(d * (r * 0.35), d * (r * 1.25), col, 3.0)
			draw_circle(Vector2.ZERO, 4.5, Color(1.0, 0.95, 0.95, alpha))

		Kind.RADIAL_BURST:
			for p in _particles:
				var pos: Vector2 = p["pos"]
				var v: Vector2 = p["vel"]
				var tail := pos - v.normalized() * float(p["len"]) * (1.0 - t * 0.6)
				var sz := float(p["size"]) * (1.0 - t * 0.6)
				draw_line(tail, pos, Color(color.r, color.g, color.b, alpha * 0.85), sz * 1.7)
				draw_line(tail.lerp(pos, 0.45), pos, Color(1.0, 1.0, 0.96, alpha), maxf(1.2, sz * 0.75))

		Kind.SUPER_BACKDROP:
			# Moody dark-ink stage vignette + crisp radial manga focus needles (NO neon scrolling bars!)
			var env := clampf(minf(t * 8.0, (1.0 - t) * 4.0), 0.0, 1.0)
			draw_rect(Rect2(-2400.0, -1200.0, 4800.0, 2400.0), Color(0.03, 0.02, 0.04, env * 0.68))
			for p in _particles:
				var ang: float = float(p["ang"])
				var r0: float = float(p["r0"]) * (0.9 + 0.2 * sin(_life * 18.0 + ang * 3.0))
				var w_tip: float = float(p["w"])
				var d := Vector2(cos(ang), sin(ang))
				var perp := Vector2(-d.y, d.x)
				var far_c := d * 1350.0
				var tri := PackedVector2Array([d * r0, far_c + perp * w_tip, far_c - perp * w_tip])
				draw_colored_polygon(tri, Color(0.96, 0.93, 0.86, env * 0.14))
			# Subtle focused rim burst right behind caster on ignition
			if t < 0.20:
				var ft := 1.0 - t / 0.20
				draw_arc(Vector2.ZERO, _radius * 0.42 * (0.4 + 0.9 * (1.0 - ft)), 0.0, TAU, 32, Color(color.r, color.g, color.b, ft * 0.55), 4.0, true)

		Kind.PHALANX_BARRAGE:
			# Sequential Spartan Golden Energy-Spear Volley: materialize -> Mach ignition ring -> supersonic launch!
			var fwd := Vector2(cos(_rot_rad) * float(_facing), sin(_rot_rad))
			var perp := Vector2(-fwd.y, fwd.x)
			var ang := atan2(fwd.y, fwd.x)
			for p in _particles:
				var st: float = float(p["spawn_t"])
				var local_t := (t - st) / maxf(1.0 - st, 0.01)
				if local_t <= 0.0 or local_t >= 1.0:
					continue
				var origin: Vector2 = p["origin"]
				var slen: float = float(p["len"])
				var travel: float = float(p["travel"])
				var sw: float = float(p["w"])
				# Phase A (0..0.30): golden portal ring opens & spear emerges tip-first
				# Phase B (0.28..1.0): rockets violently forward leaving blazing plasma shaft + razor spearhead
				var charge_p := clampf(local_t / 0.30, 0.0, 1.0)
				var launch_p := clampf((local_t - 0.26) / 0.74, 0.0, 1.0)
				var flight := pow(launch_p, 0.78) * travel
				var env := clampf(minf(charge_p * 2.5, (1.0 - local_t) * 3.6), 0.0, 1.0)
				var cur_len := slen * (0.25 + 0.75 * charge_p + 0.50 * launch_p)
				var tip := origin + fwd * (flight + cur_len * 0.65)
				var tail := tip - fwd * cur_len
				var neck := tip - fwd * (28.0 + sw * 1.4)
				# 1. Golden summoning Mach portal ring right at launch origin
				if local_t < 0.55:
					var ring_p := local_t / 0.55
					var ra := sin(ring_p * PI) * 0.95
					draw_set_transform(origin, ang, Vector2(0.30, 1.0))
					draw_arc(Vector2.ZERO, 12.0 + ring_p * 30.0, 0.0, TAU, 24, Color(color.r, color.g, color.b, ra), 3.8, true)
					draw_arc(Vector2.ZERO, 8.0 + ring_p * 20.0, 0.0, TAU, 20, Color(1.0, 0.98, 0.90, ra), 1.8, true)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# 2. Dark ink-edged plasma shaft + molten bronze core + white-hot spine
				draw_line(tail, neck, Color(0.05, 0.03, 0.02, env * 0.78), sw + 4.5, true)
				draw_line(tail, neck, Color(color.r, color.g, color.b, env * 0.95), sw + 0.8, true)
				draw_line(tail.lerp(tip, 0.22), tip, Color(1.0, 0.99, 0.90, env), maxf(2.0, sw * 0.45), true)
				# 3. Razor-sharp forged energy spearhead (diamond bronze blade + white tip)
				var head_ink := PackedVector2Array([
					tip + fwd * 5.0,
					neck + perp * (sw * 1.65 + 2.5),
					neck - fwd * 10.0,
					neck - perp * (sw * 1.65 + 2.5),
				])
				var head_gold := PackedVector2Array([
					tip,
					neck + perp * (sw * 1.45),
					neck - fwd * 6.0,
					neck - perp * (sw * 1.45),
				])
				var head_core := PackedVector2Array([
					tip - fwd * 2.0,
					neck + perp * (sw * 0.60),
					neck,
					neck - perp * (sw * 0.60),
				])
				draw_colored_polygon(head_ink, Color(0.05, 0.03, 0.02, env * 0.82))
				draw_colored_polygon(head_gold, Color(color.r, color.g, color.b, env * 0.98))
				draw_colored_polygon(head_core, Color(1.0, 0.99, 0.92, env))


# ==================== PHASE 2 DEV CHAMPIONS: BESPOKE PIXEL-SNAPPED VFX ====================

static func spawn_king_ring_shockwave(parent: Node, pos: Vector2, facing: int, is_big: bool = false) -> void:
	if parent == null:
		return
	var dir := float(facing)
	# Crisp championship crimson-gold double shockwave + ring-bell directional sparks
	spawn_shockwave_ring(parent, pos, Color(1.0, 0.82, 0.22), 148.0 if is_big else 94.0, 0.20 if is_big else 0.14, 1.0, 9.0 if is_big else 5.5)
	spawn_shockwave_ring(parent, pos, Color(0.96, 0.18, 0.20), 196.0 if is_big else 124.0, 0.26 if is_big else 0.18, 1.0, 6.0 if is_big else 4.0)
	spawn_radial_burst(parent, pos + Vector2(dir * 10.0, 0.0), Color(1.0, 0.88, 0.34), 12 if is_big else 7, 420.0 if is_big else 290.0, 0.18 if is_big else 0.13)
	if is_big:
		spawn_slash_arc(parent, pos, facing, Color(1.0, 0.78, 0.20), 118.0, -1.15, 0.85, 18.0, 0.17)


static func spawn_kharl_topspin_arc(parent: Node, pos: Vector2, facing: int, is_big: bool = false) -> void:
	if parent == null:
		return
	# Blazing KOF '98 Inferno Orange-Red & White-Gold topspin whip with razor electric-blue inner speed edge!
	var rad := 110.0 if is_big else 74.0
	spawn_slash_arc(parent, pos, facing, Color(0.98, 0.30, 0.10), rad, -1.35, 1.05, 13.0 if is_big else 8.5, 0.15 if is_big else 0.11)
	spawn_slash_arc(parent, pos + Vector2(float(facing) * 5.0, -4.0), facing, Color(1.0, 0.76, 0.24), rad * 0.82, -1.05, 1.25, 8.5 if is_big else 5.5, 0.13 if is_big else 0.09)
	spawn_slash_arc(parent, pos + Vector2(float(facing) * -4.0, -2.0), facing, Color(0.28, 0.74, 1.0), rad * 0.66, -1.15, 0.95, 4.5 if is_big else 3.0, 0.11 if is_big else 0.08)
	spawn_radial_burst(parent, pos, Color(1.0, 0.50, 0.14), 8 if is_big else 5, 300.0 if is_big else 210.0, 0.13 if is_big else 0.09)


static func spawn_hans_olympia_flex_burst(parent: Node, pos: Vector2, facing: int, is_big: bool = false) -> void:
	if parent == null:
		return
	# Radiant CPS-2 Olympia Gold twin kinetic rings + blazing flex burst!
	spawn_shockwave_ring(parent, pos, Color(1.0, 0.84, 0.24), 178.0 if is_big else 118.0, 0.24 if is_big else 0.16, 1.0, 11.0 if is_big else 6.5)
	spawn_shockwave_ring(parent, pos, Color(1.0, 0.96, 0.72), 124.0 if is_big else 82.0, 0.20 if is_big else 0.14, 1.0, 7.0 if is_big else 4.5)
	spawn_radial_burst(parent, pos + Vector2(float(facing) * 6.0, -8.0), Color(1.0, 0.88, 0.34), 14 if is_big else 8, 440.0 if is_big else 310.0, 0.20 if is_big else 0.14)


static func spawn_jenny_racket_arc(parent: Node, pos: Vector2, facing: int, is_big: bool = false) -> void:
	if parent == null:
		return
	# Crisp CPS-2 Sky-Cyan & Ice-White aerodynamic badminton racket whip + feather-wind sparks!
	var rad := 118.0 if is_big else 78.0
	spawn_slash_arc(parent, pos, facing, Color(0.18, 0.82, 1.0), rad, -1.42, 1.12, 14.0 if is_big else 8.5, 0.16 if is_big else 0.11)
	spawn_slash_arc(parent, pos + Vector2(float(facing) * 6.0, -4.0), facing, Color(0.92, 0.98, 1.0), rad * 0.80, -1.10, 1.22, 8.0 if is_big else 5.0, 0.13 if is_big else 0.09)
	spawn_shockwave_ring(parent, pos + Vector2(float(facing) * 8.0, 0.0), Color(0.24, 0.90, 1.0), 132.0 if is_big else 82.0, 0.18 if is_big else 0.13, 0.82, 7.5 if is_big else 4.5)
	spawn_radial_burst(parent, pos, Color(0.75, 0.96, 1.0), 10 if is_big else 6, 360.0 if is_big else 240.0, 0.15 if is_big else 0.10)

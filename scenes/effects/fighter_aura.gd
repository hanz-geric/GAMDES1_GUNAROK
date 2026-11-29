class_name FighterAura
extends Node2D
## Dynamic multi-layered fighter power aura (Tekken 8 Rage / DBFZ / SF6 style).
## Wraps around the fighter with ground energy rings, rising tapered flame wisps,
## and orbiting embers in BOTH behind (-1) and in-front (+1) layers so it radiates
## organically from the warrior instead of looking pasted onto their back!

var intensity := 0.0
var primary_color := Color(1.0, 0.78, 0.25)
var core_color := Color(1.0, 0.96, 0.80)
var _time := 0.0
var _wisps: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _front_layer: Node2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = -1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	_rng.seed = 4242 + get_instance_id() % 997

	for i in 14:
		_wisps.append({
			"x": _rng.randf_range(-48.0, 48.0),
			"y": _rng.randf_range(0.0, 1.0),
			"speed": _rng.randf_range(0.75, 1.45),
			"width": _rng.randf_range(12.0, 26.0),
			"height": _rng.randf_range(38.0, 78.0),
			"phase": _rng.randf_range(0.0, TAU),
		})
	for i in 12:
		_sparks.append({
			"x": _rng.randf_range(-56.0, 56.0),
			"y": _rng.randf_range(0.0, 1.0),
			"speed": _rng.randf_range(0.9, 1.8),
			"size": _rng.randf_range(2.5, 5.5),
			"phase": _rng.randf_range(0.0, TAU),
			"front": i % 2 == 0,
		})

	_front_layer = _FrontAuraSparks.new()
	_front_layer.owner_aura = self
	_front_layer.z_index = 2
	_front_layer.material = mat
	add_child(_front_layer)


func set_aura(level: float, col: Color) -> void:
	intensity = clampf(level, 0.0, 1.0)
	primary_color = col
	core_color = col.lightened(0.65)
	visible = intensity > 0.02


func _process(delta: float) -> void:
	if intensity <= 0.02:
		return
	_time += delta
	for w in _wisps:
		var ny: float = float(w["y"]) + float(w["speed"]) * delta * (0.85 + intensity * 0.65)
		if ny > 1.0:
			ny -= 1.0
			w["x"] = _rng.randf_range(-46.0, 46.0)
		w["y"] = ny
	for s in _sparks:
		var sy: float = float(s["y"]) + float(s["speed"]) * delta * (0.9 + intensity * 0.75)
		if sy > 1.0:
			sy -= 1.0
			s["x"] = _rng.randf_range(-58.0, 58.0)
		s["y"] = sy
	queue_redraw()
	if _front_layer != null:
		_front_layer.queue_redraw()


func _draw() -> void:
	if intensity <= 0.02:
		return
	var pulse := 0.88 + 0.12 * sin(_time * 8.0)

	# 1. Restrained ground-anchored heat ring at the boots (no distracting neon blobs!)
	draw_set_transform(Vector2(0.0, -2.0), 0.0, Vector2(1.0, 0.24))
	var ring_r := 38.0 + fmod(_time * 62.0, 34.0)
	var ring_a := (1.0 - (ring_r - 38.0) / 34.0) * 0.32 * intensity
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 28, Color(primary_color.r, primary_color.g, primary_color.b, ring_a), 2.2)
	draw_circle(Vector2.ZERO, 36.0 * pulse, Color(primary_color.r, primary_color.g, primary_color.b, 0.10 * intensity))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 2. Subtle rising heat embers behind the warrior (keeps pixel-art silhouette razor clear!)
	for s in _sparks:
		if bool(s["front"]):
			continue
		_draw_spark(s)


func _draw_spark(s: Dictionary) -> void:
	var prog: float = float(s["y"])
	var env := sin(prog * PI)
	if env <= 0.05:
		return
	var sx: float = float(s["x"]) + sin(_time * 6.0 + float(s["phase"])) * 8.0
	var sy := -10.0 - prog * (150.0 + intensity * 40.0)
	var sz: float = float(s["size"]) * (0.55 + intensity * 0.25)
	draw_line(Vector2(sx, sy), Vector2(sx, sy + sz * 2.2), Color(primary_color.r, primary_color.g, primary_color.b, env * 0.45 * intensity), maxf(1.2, sz * 0.65))
	draw_circle(Vector2(sx, sy), sz * 0.42, Color(1.0, 0.96, 0.88, env * 0.65 * intensity))


class _FrontAuraSparks extends Node2D:
	var owner_aura: FighterAura
	func _draw() -> void:
		if owner_aura == null or owner_aura.intensity <= 0.02:
			return
		for s in owner_aura._sparks:
			if bool(s["front"]):
				owner_aura._draw_spark(s)

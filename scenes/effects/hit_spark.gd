class_name HitSpark
extends Node2D
## AAA Anime-Fighter Impact Sparks: layers crisp additive 4-point cross-flares,
## expanding contact shockwave rings, directional impact streaks, and sprite bursts.
## Visual only; never affects simulation state.

const DURATION := 0.26
const SPARK_LIGHT_PATH := "res://assets/sprites/fx/hit_spark_light_frames.tres"
const SPARK_HEAVY_PATH := "res://assets/sprites/fx/hit_spark_heavy_frames.tres"
const SPARK_BLOCK_PATH := "res://assets/sprites/fx/block_spark_frames.tres"

var blocked := false
var big := false
var parried := false
var color := Color(1.0, 0.85, 0.4)
var _life := 0.0
var _sprite: AnimatedSprite2D
var _streaks: Array[Dictionary] = []


func setup(is_blocked: bool, is_big: bool, accent: Color, is_parry: bool = false) -> void:
	blocked = is_blocked
	big = is_big
	parried = is_parry
	color = accent
	z_index = 7

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_mat

	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 19.0 + global_position.y * 37.0)) + (99 if big else 17)
	var count := 14 if (big or parried) else 8
	for i in count:
		var ang := (float(i) / float(count)) * TAU + rng.randf_range(-0.22, 0.22)
		_streaks.append({
			"dir": Vector2(cos(ang), sin(ang)),
			"dist": rng.randf_range(52.0, 138.0) * (1.28 if (big or parried) else 0.78),
			"len": rng.randf_range(16.0, 44.0) * (1.25 if (big or parried) else 0.82),
			"w": rng.randf_range(2.2, 4.8),
		})

	var path := SPARK_BLOCK_PATH if blocked else (SPARK_HEAVY_PATH if (big or parried) else SPARK_LIGHT_PATH)
	if ResourceLoader.exists(path):
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = load(path)
		var s := 1.75 if (big or parried) else 1.22
		_sprite.scale = Vector2(s, s)
		if parried:
			_sprite.modulate = Color(1.0, 0.94, 0.35)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_sprite.material = mat
		add_child(_sprite)
		_sprite.play(&"default")


func _process(delta: float) -> void:
	_life += delta
	if _life >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_life / DURATION, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var alpha := clampf(1.0 - pow(t, 1.6), 0.0, 1.0)

	if parried:
		var r := lerpf(28.0, 125.0, ease_out)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(1.0, 0.92, 0.30, alpha * 0.85), 9.0 * (1.0 - t * 0.6), true)
		draw_arc(Vector2.ZERO, r * 0.78, 0.0, TAU, 32, Color(1.0, 1.0, 0.94, alpha), 3.5, true)
		_draw_star_flare(96.0 * (1.0 - t * 0.55), Color(1.0, 0.92, 0.35, alpha))
		_draw_streaks(ease_out, alpha, Color(1.0, 0.92, 0.35))
		return

	if blocked:
		# Crisp cyan guard-barrier hexagon ring + defensive sparks
		var r := lerpf(24.0, 82.0, ease_out)
		var hex := PackedVector2Array()
		for i in 7:
			var a := float(i) * TAU / 6.0 - PI * 0.5
			hex.append(Vector2(cos(a) * r * 0.85, sin(a) * r))
		draw_polyline(hex, Color(0.45, 0.88, 1.0, alpha * 0.90), 5.0 * (1.0 - t * 0.5), true)
		draw_polyline(hex, Color(0.92, 0.98, 1.0, alpha), 2.0, true)
		_draw_streaks(ease_out, alpha * 0.8, Color(0.55, 0.90, 1.0))
		return

	# Unblocked Hit Impact: crisp anime 4-point cross-flare + contact ring + flying sparks!
	var max_r := 112.0 if big else 64.0
	var r := lerpf(16.0, max_r, ease_out)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(color.r, color.g, color.b, alpha * 0.72), (7.5 if big else 4.5) * (1.0 - t * 0.65), true)
	draw_arc(Vector2.ZERO, r * 0.92, 0.0, TAU, 28, Color(1.0, 0.98, 0.92, alpha * 0.85), 2.2, true)
	if t < 0.55:
		var ft := 1.0 - t / 0.55
		draw_circle(Vector2.ZERO, (36.0 if big else 22.0) * ft, Color(1.0, 0.98, 0.92, ft * 0.65))
		_draw_star_flare((88.0 if big else 46.0) * (0.65 + 0.5 * (1.0 - ft)), Color(color.r, color.g, color.b, ft * 0.95))
	_draw_streaks(ease_out, alpha, color)


func _draw_star_flare(arm: float, col: Color) -> void:
	var thin := arm * 0.14
	var h_poly := PackedVector2Array([
		Vector2(-arm, 0), Vector2(0, -thin), Vector2(arm, 0), Vector2(0, thin)
	])
	var v_poly := PackedVector2Array([
		Vector2(0, -arm * 0.82), Vector2(thin, 0), Vector2(0, arm * 0.82), Vector2(-thin, 0)
	])
	draw_colored_polygon(h_poly, col)
	draw_colored_polygon(v_poly, col)
	var core_col := Color(1.0, 1.0, 0.96, col.a)
	var hc := PackedVector2Array([
		Vector2(-arm * 0.65, 0), Vector2(0, -thin * 0.55), Vector2(arm * 0.65, 0), Vector2(0, thin * 0.55)
	])
	var vc := PackedVector2Array([
		Vector2(0, -arm * 0.52), Vector2(thin * 0.55, 0), Vector2(0, arm * 0.52), Vector2(-thin * 0.55, 0)
	])
	draw_colored_polygon(hc, core_col)
	draw_colored_polygon(vc, core_col)


func _draw_streaks(ease_out: float, alpha: float, col: Color) -> void:
	for s in _streaks:
		var d: Vector2 = s["dir"]
		var tip := d * (12.0 + float(s["dist"]) * ease_out)
		var tail := tip - d * float(s["len"]) * (1.0 - ease_out * 0.55)
		draw_line(tail, tip, Color(col.r, col.g, col.b, alpha * 0.85), float(s["w"]), true)
		draw_line(tail.lerp(tip, 0.45), tip, Color(1.0, 0.99, 0.94, alpha), float(s["w"]) * 0.48, true)

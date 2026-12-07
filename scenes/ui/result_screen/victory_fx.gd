class_name VictoryFx
extends Control
## Slick Full-Bleed AAA Studio Victory, Defeat, Ending & Game Over Backdrop
## Strictly Obsidian / Brushed Silver / Molten Gold / Blood Crimson — zero clutter, zero cinema-bar squish!

var accent := SfxtUi.GOLD
var is_defeat := false
var _time := 0.0
var _motes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 404911
	for i in range(26):
		_motes.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(0.0, 720.0),
			"vy": rng.randf_range(12.0, 34.0),
			"vx": rng.randf_range(4.0, 14.0),
			"phase": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(1.4, 2.6),
			"alpha": rng.randf_range(0.16, 0.46),
		})


func configure(_hero_accent: Color, _hero_primary: Color, defeat_mode: bool = false) -> void:
	is_defeat = defeat_mode
	accent = SfxtUi.CRIMSON if defeat_mode else SfxtUi.GOLD
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for m in _motes:
		var dir_y := 1.0 if is_defeat else -1.0
		var ny: float = float(m["y"]) + dir_y * float(m["vy"]) * delta
		var nx: float = float(m["x"]) + (float(m["vx"]) + sin(_time * 1.2 + float(m["phase"])) * 7.0) * delta
		if ny < -6.0: ny = 726.0
		elif ny > 726.0: ny = -6.0
		if nx > 1290.0: nx = -10.0
		elif nx < -10.0: nx = 1290.0
		m["x"] = nx
		m["y"] = ny
	queue_redraw()


func _draw() -> void:
	var trim_hi := SfxtUi.CRIMSON_HI if is_defeat else SfxtUi.GOLD_HI
	var trim_mid := SfxtUi.CRIMSON if is_defeat else SfxtUi.GOLD
	var trim_lo := SfxtUi.CRIMSON_DARK if is_defeat else SfxtUi.GOLD_DEEP

	# 1. Right-side deep smoked-obsidian editorial canvas (full 720px height)
	var bg_pts := PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)])
	var bg_tl := Color(0.066, 0.022, 0.026, 1.0) if is_defeat else Color(0.048, 0.050, 0.062, 1.0)
	var bg_tr := Color(0.032, 0.018, 0.022, 1.0) if is_defeat else Color(0.028, 0.030, 0.038, 1.0)
	var bg_bot := Color(0.016, 0.015, 0.020, 1.0)
	draw_polygon(bg_pts, PackedColorArray([bg_tl, bg_tr, bg_bot, bg_bot]))

	# 2. Left Full-Bleed Portrait Studio Stage (widened: top x=668 -> bottom x=592)
	var hero_stage := PackedVector2Array([Vector2(0, 0), Vector2(668, 0), Vector2(592, 720), Vector2(0, 720)])
	var st_top := Color(0.16, 0.038, 0.042, 1.0) if is_defeat else Color(0.14, 0.12, 0.088, 1.0)
	var st_tr := Color(0.072, 0.020, 0.024, 1.0) if is_defeat else Color(0.068, 0.062, 0.052, 1.0)
	var st_bot := Color(0.018, 0.016, 0.022, 1.0)
	draw_polygon(hero_stage, PackedColorArray([st_top, st_tr, st_bot, st_bot]))

	# Dramatic overhead studio rim-light wash behind the full-bleed fighter cut-in
	var pulse := 0.88 + 0.12 * sin(_time * 1.6)
	var key_a := (0.14 if is_defeat else 0.16) * pulse
	draw_polygon(
		PackedVector2Array([Vector2(20.0, 0.0), Vector2(602.0, 0.0), Vector2(512.0, 560.0), Vector2(0.0, 560.0)]),
		PackedColorArray([
			Color(trim_hi.r, trim_hi.g, trim_hi.b, key_a),
			Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, key_a * 0.45),
			Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.0),
			Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.0),
		])
	)

	# 3. Single razor-sharp Forged Diagonal Divider Blade (Silver edge + Gold/Crimson bevel + soft drop shadow)
	var shadow_slab := PackedVector2Array([Vector2(668, 0), Vector2(704, 0), Vector2(628, 720), Vector2(592, 720)])
	draw_polygon(shadow_slab, PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.86), Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.86),
	]))
	var blade := PackedVector2Array([Vector2(660, 0), Vector2(668, 0), Vector2(592, 720), Vector2(584, 720)])
	draw_polygon(blade, PackedColorArray([trim_hi, trim_mid, trim_lo, trim_mid]))
	draw_line(Vector2(668.5, 0), Vector2(592.5, 720), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.72), 1.4, true)

	# Smooth liquid specular glint gliding down the diagonal blade
	var gl_t := fmod(_time * 0.38, 1.8)
	if gl_t <= 1.0:
		var gy0 := lerpf(0.0, 720.0, clampf(gl_t - 0.14, 0.0, 1.0))
		var gy1 := lerpf(0.0, 720.0, clampf(gl_t + 0.14, 0.0, 1.0))
		var gx0 := lerpf(664.0, 588.0, gy0 / 720.0)
		var gx1 := lerpf(664.0, 588.0, gy1 / 720.0)
		draw_line(Vector2(gx0, gy0), Vector2(gx1, gy1), Color(1.0, 0.99, 0.94, 0.80 * sin(gl_t * PI)), 3.2, true)

	# 4. Quiet luminous drifting dust motes
	for m in _motes:
		var pos := Vector2(float(m["x"]), float(m["y"]))
		var sz := float(m["size"])
		var a := float(m["alpha"]) * (0.55 + 0.45 * sin(_time * 2.4 + float(m["phase"])))
		var core := Color(1.0, 0.36, 0.26, a) if is_defeat else Color(1.0, 0.92, 0.68, a)
		draw_rect(Rect2(pos.x - sz * 0.5, pos.y - sz * 0.5, sz, sz), core)

class_name VictoryFx
extends Control
## AAA Studio-Lit Editorial Victory, Defeat, Ending & Game Over Backdrop
## Strictly locked to Gunarok's Obsidian / Brushed Silver-Steel / Molten Gold / Blood Crimson palette:
## - Dramatic vertical studio key-light & subtle architectural framing behind the full-bleed portrait photo
## - Forged double-bevel Silver + Gold/Crimson diagonal divider blade with smooth traveling liquid sheen
## - Quiet drifting luminous dust motes (Victory) / falling crimson ash (Defeat)
## - Clean 36px matte cinema letterbox bars

var accent := SfxtUi.GOLD
var is_defeat := false
var _time := 0.0
var _motes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 404911
	for i in range(28):
		_motes.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(40.0, 680.0),
			"vy": rng.randf_range(12.0, 36.0),
			"vx": rng.randf_range(4.0, 16.0),
			"phase": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(1.4, 2.8),
			"alpha": rng.randf_range(0.18, 0.50),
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
		var nx: float = float(m["x"]) + (float(m["vx"]) + sin(_time * 1.2 + float(m["phase"])) * 8.0) * delta
		if ny < 36.0: ny = 684.0
		elif ny > 684.0: ny = 36.0
		if nx > 1290.0: nx = -10.0
		elif nx < -10.0: nx = 1290.0
		m["x"] = nx
		m["y"] = ny
	queue_redraw()


func _draw() -> void:
	var trim_hi := SfxtUi.CRIMSON_HI if is_defeat else SfxtUi.GOLD_HI
	var trim_mid := SfxtUi.CRIMSON if is_defeat else SfxtUi.GOLD
	var trim_lo := SfxtUi.CRIMSON_DARK if is_defeat else SfxtUi.GOLD_DEEP

	# 1. Right-side deep luxury smoked-obsidian editorial canvas
	var bg_pts := PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720)])
	var bg_tl := Color(0.068, 0.024, 0.028, 1.0) if is_defeat else Color(0.052, 0.052, 0.064, 1.0)
	var bg_tr := Color(0.036, 0.020, 0.024, 1.0) if is_defeat else Color(0.034, 0.035, 0.044, 1.0)
	var bg_bot := Color(0.018, 0.016, 0.022, 1.0)
	draw_polygon(bg_pts, PackedColorArray([bg_tl, bg_tr, bg_bot, bg_bot]))

	# Subtle drifting diagonal brushed-silver studio ambient light across right column
	var sweep_x := 640.0 + sin(_time * 0.35) * 90.0
	draw_polygon(
		PackedVector2Array([Vector2(sweep_x, 36.0), Vector2(sweep_x + 260.0, 36.0), Vector2(sweep_x + 140.0, 684.0), Vector2(sweep_x - 120.0, 684.0)]),
		PackedColorArray([
			Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.024),
			Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0),
			Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0),
			Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.014),
		])
	)

	# 2. Left Portrait Studio Backdrop (clean dramatic chiaroscuro — NO pizza rays!)
	var hero_stage := PackedVector2Array([Vector2(0, 36), Vector2(582, 36), Vector2(518, 684), Vector2(0, 684)])
	var st_top := Color(0.16, 0.040, 0.044, 1.0) if is_defeat else Color(0.145, 0.125, 0.092, 1.0)
	var st_tr := Color(0.075, 0.022, 0.026, 1.0) if is_defeat else Color(0.072, 0.066, 0.056, 1.0)
	var st_bot := Color(0.018, 0.016, 0.022, 1.0)
	draw_polygon(hero_stage, PackedColorArray([st_top, st_tr, st_bot, st_bot]))

	# Soft overhead volumetric photography rim-light shaft (slowly breathes)
	var pulse := 0.86 + 0.14 * sin(_time * 1.6)
	var key_a := (0.14 if is_defeat else 0.16) * pulse
	draw_polygon(
		PackedVector2Array([Vector2(40.0, 36.0), Vector2(490.0, 36.0), Vector2(410.0, 560.0), Vector2(0.0, 560.0)]),
		PackedColorArray([
			Color(trim_hi.r, trim_hi.g, trim_hi.b, key_a),
			Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, key_a * 0.45),
			Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.0),
			Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.0),
		])
	)

	# Quiet refined editorial silver registration ticks inside right canvas margin
	draw_line(Vector2(1248.0, 54.0), Vector2(1248.0, 666.0), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.10), 1.0)
	draw_line(Vector2(1240.0, 54.0), Vector2(1248.0, 54.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.24), 1.0)
	draw_line(Vector2(1240.0, 666.0), Vector2(1248.0, 666.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.24), 1.0)

	# 3. Forged Double-Bevel Diagonal Divider Blade (Obsidian drop shadow + Gold/Crimson core + Brushed Silver edge)
	var shadow_slab := PackedVector2Array([Vector2(582, 36), Vector2(614, 36), Vector2(550, 684), Vector2(518, 684)])
	draw_polygon(shadow_slab, PackedColorArray([
		Color(0.0, 0.0, 0.0, 0.85), Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.85),
	]))
	# Inner thin brushed-silver companion hairline on portrait side
	draw_line(Vector2(566.0, 36.0), Vector2(502.0, 684.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.28), 1.0, true)
	# Forged primary metallic blade
	var blade := PackedVector2Array([Vector2(573, 36), Vector2(582, 36), Vector2(518, 684), Vector2(509, 684)])
	draw_polygon(blade, PackedColorArray([trim_hi, trim_mid, trim_lo, trim_mid]))
	draw_line(Vector2(582.5, 36), Vector2(518.5, 684), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.72), 1.4, true)

	# Smooth liquid specular glint gliding down the diagonal blade
	var gl_t := fmod(_time * 0.40, 1.6)
	if gl_t <= 1.0:
		var gy0 := lerpf(36.0, 684.0, clampf(gl_t - 0.14, 0.0, 1.0))
		var gy1 := lerpf(36.0, 684.0, clampf(gl_t + 0.14, 0.0, 1.0))
		var gx0 := lerpf(577.5, 513.5, (gy0 - 36.0) / 648.0)
		var gx1 := lerpf(577.5, 513.5, (gy1 - 36.0) / 648.0)
		draw_line(Vector2(gx0, gy0), Vector2(gx1, gy1), Color(1.0, 0.99, 0.94, 0.82 * sin(gl_t * PI)), 3.6, true)

	# 4. Quiet luminous drifting dust motes (Gold/Silver on Victory, Crimson/Silver on Defeat)
	for m in _motes:
		var pos := Vector2(float(m["x"]), float(m["y"]))
		var sz := float(m["size"])
		var a := float(m["alpha"]) * (0.55 + 0.45 * sin(_time * 2.4 + float(m["phase"])))
		var core := Color(1.0, 0.36, 0.26, a) if is_defeat else Color(1.0, 0.92, 0.68, a)
		draw_rect(Rect2(pos.x - sz * 0.5, pos.y - sz * 0.5, sz, sz), core)

	# 5. Matte-black cinema letterbox bars (36px top & bottom) with brushed silver-gold/crimson edge
	draw_rect(Rect2(0.0, 0.0, 1280.0, 36.0), SfxtUi.INK)
	draw_rect(Rect2(0.0, 684.0, 1280.0, 36.0), SfxtUi.INK)
	draw_line(Vector2(0.0, 36.0), Vector2(1280.0, 36.0), Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.72), 1.4)
	draw_line(Vector2(0.0, 684.0), Vector2(1280.0, 684.0), Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.72), 1.4)

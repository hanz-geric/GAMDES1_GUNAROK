class_name StageAtmosphere
extends Node2D
## Purely visual 16-bit atmospheric background animation engine for all 10 stages
## (Design Plan v3 Section 13.3 — never mutates simulation state).
## Gives every stage living weather, lighting, water, embers, snow, petals, or aurora!

enum Mood {
	ANCIENT_ARENA,
	BATTLEFIELD,
	MYTHIC_SUMMIT,
	MACTAN_SHORE,
	WINTER_FOREST,
	VIKING_FJORD,
	KYOTO_SHRINE,
	GREAT_PLAINS,
	AYUTTHAYA_RING,
	DUAT_TEMPLE,
}

var mood: Mood = Mood.ANCIENT_ARENA
var arena_width := 1600.0
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _particles: Array[Dictionary] = []
var _ribbons: Array[Dictionary] = []
var _lamps: Array[Dictionary] = []
var _lightning_timer := 2.4
var _lightning_flash := 0.0
var _lightning_bolt: PackedVector2Array = PackedVector2Array()


func setup(stage_name: String, width: float = 1600.0) -> void:
	arena_width = width
	mood = _resolve_mood(stage_name)
	_rng.seed = hash(stage_name) ^ 0x5A17C3
	z_index = 1 # Relative to Stage (-10) -> global -9 (above background art, cleanly behind fighters!)
	_build_elements()


func _resolve_mood(stage_name: String) -> Mood:
	var n := stage_name.to_lower()
	if n.contains("mactan") or n.contains("shore"):
		return Mood.MACTAN_SHORE
	if n.contains("karelian") or n.contains("snow") or n.contains("winter"):
		return Mood.WINTER_FOREST
	if n.contains("kattegat") or n.contains("fjord") or n.contains("viking"):
		return Mood.VIKING_FJORD
	if n.contains("ganryu") or n.contains("kyoto") or n.contains("shrine"):
		return Mood.KYOTO_SHRINE
	if n.contains("black hills") or n.contains("plains"):
		return Mood.GREAT_PLAINS
	if n.contains("ayutthaya") or n.contains("ring"):
		return Mood.AYUTTHAYA_RING
	if n.contains("duat") or n.contains("egypt"):
		return Mood.DUAT_TEMPLE
	if n.contains("summit") or n.contains("olympus") or n.contains("mythic"):
		return Mood.MYTHIC_SUMMIT
	if n.contains("takamagahara") or n.contains("bifrost") or n.contains("asgard"):
		return Mood.MYTHIC_SUMMIT
	if n.contains("atlantis") or n.contains("magellan"):
		return Mood.VIKING_FJORD
	if n.contains("whitechapel") or n.contains("cassino"):
		return Mood.BATTLEFIELD
	if n.contains("mongol") or n.contains("steppe") or n.contains("thermopylae"):
		return Mood.GREAT_PLAINS
	if n.contains("wu ") or n.contains("pavilion") or n.contains("orleans"):
		return Mood.ANCIENT_ARENA
	if n.contains("battlefield"):
		return Mood.BATTLEFIELD
	return Mood.ANCIENT_ARENA


func _build_elements() -> void:
	_particles.clear()
	_ribbons.clear()
	_lamps.clear()

	match mood:
		Mood.ANCIENT_ARENA:
			# Golden sunlit arena dust motes + warm sunbeam shafts + torch flecks
			for i in 42:
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(90.0, 610.0)),
					"vel": Vector2(_rng.randf_range(-16.0, 22.0), _rng.randf_range(-18.0, -5.0)),
					"size": float(_rng.randi_range(2, 4)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(1.0, 0.90, 0.56, _rng.randf_range(0.28, 0.65)),
				})
			for b in 4:
				_lamps.append({
					"x": 240.0 + float(b) * 370.0,
					"w": _rng.randf_range(95.0, 145.0),
					"phase": _rng.randf_range(0.0, TAU),
				})

		Mood.BATTLEFIELD:
			# Rising war embers + ash flecks + low drifting smoke ribbons
			for i in 54:
				var is_ember := (i % 3 != 0)
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(120.0, 635.0)),
					"vel": Vector2(_rng.randf_range(18.0, 64.0), _rng.randf_range(-56.0, -18.0)),
					"size": float(_rng.randi_range(2, 4)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(1.0, 0.52, 0.16, 0.85) if is_ember else Color(0.75, 0.72, 0.70, 0.42),
				})
			for r in 6:
				_ribbons.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(440.0, 615.0)),
					"w": _rng.randf_range(170.0, 320.0),
					"h": _rng.randf_range(22.0, 44.0),
					"vx": _rng.randf_range(14.0, 34.0),
					"alpha": _rng.randf_range(0.07, 0.15),
				})

		Mood.MYTHIC_SUMMIT:
			# Crackling golden Olympus storm sparks + high-altitude swirling mist ribbons
			for i in 48:
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(60.0, 610.0)),
					"vel": Vector2(_rng.randf_range(-34.0, 48.0), _rng.randf_range(-42.0, -12.0)),
					"size": float(_rng.randi_range(2, 4)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(1.0, 0.94, 0.46, _rng.randf_range(0.45, 0.85)),
				})
			for r in 7:
				_ribbons.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(120.0, 560.0)),
					"w": _rng.randf_range(200.0, 380.0),
					"h": _rng.randf_range(18.0, 34.0),
					"vx": _rng.randf_range(24.0, 58.0),
					"alpha": _rng.randf_range(0.07, 0.14),
				})

		Mood.MACTAN_SHORE:
			# Sea-spray motes & coastal torch sparks + rolling turquoise shoreline wave crests
			for i in 38:
				var is_spark := (i < 14)
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(240.0, 610.0)),
					"vel": Vector2(_rng.randf_range(-28.0, -8.0) if not is_spark else _rng.randf_range(-16.0, 16.0), _rng.randf_range(-32.0, -10.0)),
					"size": float(_rng.randi_range(2, 4)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(1.0, 0.68, 0.24, 0.80) if is_spark else Color(0.84, 0.98, 1.0, 0.50),
				})
			for w in 12:
				_ribbons.append({
					"pos": Vector2(float(w) * 145.0 + _rng.randf_range(-25.0, 25.0), _rng.randf_range(515.0, 595.0)),
					"w": _rng.randf_range(76.0, 148.0),
					"phase": _rng.randf_range(0.0, TAU),
					"speed": _rng.randf_range(1.6, 2.8),
				})

		Mood.WINTER_FOREST:
			# Multi-depth drifting Finnish snow flurries + icy wind streaks
			for i in 96:
				var depth := _rng.randf_range(0.45, 1.0)
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(0.0, 640.0)),
					"vel": Vector2(_rng.randf_range(-62.0, -24.0) * depth, _rng.randf_range(34.0, 88.0) * depth),
					"size": 4.0 if depth > 0.82 else (3.0 if depth > 0.60 else 2.0),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(0.92, 0.97, 1.0, 0.35 + 0.55 * depth),
				})
			for r in 6:
				_ribbons.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(140.0, 590.0)),
					"w": _rng.randf_range(150.0, 290.0),
					"h": 4.0,
					"vx": -_rng.randf_range(120.0, 210.0),
					"alpha": _rng.randf_range(0.10, 0.22),
				})

		Mood.VIKING_FJORD:
			# Rippling Aurora Borealis sky curtains + drifting Norse snow + warm harbor torch embers
			for i in 70:
				var is_ember := (i < 22)
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(40.0, 625.0) if not is_ember else _rng.randf_range(360.0, 625.0)),
					"vel": Vector2(_rng.randf_range(-18.0, 22.0), _rng.randf_range(-46.0, -18.0)) if is_ember else Vector2(_rng.randf_range(-34.0, -10.0), _rng.randf_range(26.0, 56.0)),
					"size": float(_rng.randi_range(2, 4)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(1.0, 0.58, 0.20, 0.82) if is_ember else Color(0.86, 0.96, 1.0, 0.60),
				})
			for c in 4:
				_lamps.append({
					"x": 180.0 + float(c) * 410.0,
					"y": 515.0 + _rng.randf_range(-18.0, 18.0),
					"r": _rng.randf_range(38.0, 56.0),
					"phase": _rng.randf_range(0.0, TAU),
				})

		Mood.KYOTO_SHRINE:
			# Tumbling pink Sakura cherry-blossom petals + softly breathing shrine lantern glows
			for i in 64:
				var depth := _rng.randf_range(0.55, 1.0)
				var pink := Color(1.0, 0.72, 0.82, 0.55 + 0.35 * depth) if (i % 3 != 0) else Color(1.0, 0.86, 0.90, 0.78)
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(0.0, 620.0)),
					"vel": Vector2(_rng.randf_range(-54.0, -18.0) * depth, _rng.randf_range(24.0, 56.0) * depth),
					"size": 5.0 if depth > 0.82 else 4.0,
					"phase": _rng.randf_range(0.0, TAU),
					"col": pink,
				})
			for l in 4:
				_lamps.append({
					"x": 210.0 + float(l) * 390.0,
					"y": 498.0 + _rng.randf_range(-14.0, 14.0),
					"r": _rng.randf_range(40.0, 58.0),
					"phase": _rng.randf_range(0.0, TAU),
				})

		Mood.GREAT_PLAINS:
			# Sweeping golden-hour Great Plains wind ribbons + drifting sunlit canyon dust & grass flecks
			for i in 52:
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(160.0, 625.0)),
					"vel": Vector2(_rng.randf_range(46.0, 118.0), _rng.randf_range(-14.0, 10.0)),
					"size": float(_rng.randi_range(2, 4)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(1.0, 0.84, 0.48, _rng.randf_range(0.36, 0.72)),
				})
			for r in 8:
				_ribbons.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(180.0, 590.0)),
					"w": _rng.randf_range(130.0, 260.0),
					"h": 3.0,
					"vx": _rng.randf_range(115.0, 220.0),
					"alpha": _rng.randf_range(0.12, 0.24),
				})

		Mood.AYUTTHAYA_RING:
			# Rising warm temple candlelight embers + breathing lantern halos
			for i in 54:
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(160.0, 625.0)),
					"vel": Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-40.0, -14.0)),
					"size": float(_rng.randi_range(2, 4)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(1.0, 0.78, 0.30, _rng.randf_range(0.45, 0.88)),
				})
			for l in 5:
				_lamps.append({
					"x": 160.0 + float(l) * 320.0,
					"y": 512.0 + _rng.randf_range(-20.0, 12.0),
					"r": _rng.randf_range(42.0, 62.0),
					"phase": _rng.randf_range(0.0, TAU),
				})

		Mood.DUAT_TEMPLE:
			# Rising violet-gold Underworld soul wisps + flickering spectral brazier glows
			for i in 56:
				var is_gold := (i % 3 == 0)
				_particles.append({
					"pos": Vector2(_rng.randf_range(0.0, arena_width), _rng.randf_range(120.0, 625.0)),
					"vel": Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-48.0, -16.0)),
					"size": float(_rng.randi_range(3, 5)),
					"phase": _rng.randf_range(0.0, TAU),
					"col": Color(0.98, 0.82, 0.36, 0.76) if is_gold else Color(0.76, 0.38, 1.0, 0.78),
				})
			for l in 4:
				_lamps.append({
					"x": 220.0 + float(l) * 380.0,
					"y": 495.0 + _rng.randf_range(-18.0, 18.0),
					"r": _rng.randf_range(48.0, 68.0),
					"phase": _rng.randf_range(0.0, TAU),
				})


func _process(delta: float) -> void:
	_time += delta

	# Update particles with clean wrap-around across the 1600px stage
	for p in _particles:
		var pos: Vector2 = p["pos"]
		var vel: Vector2 = p["vel"]
		var phase: float = float(p["phase"])
		var sway_x := sin(_time * 2.2 + phase) * (24.0 if mood == Mood.KYOTO_SHRINE else (14.0 if mood == Mood.WINTER_FOREST else 8.0))
		pos.x += (vel.x + sway_x) * delta
		pos.y += vel.y * delta
		if pos.x < -20.0:
			pos.x = arena_width + 18.0
		elif pos.x > arena_width + 20.0:
			pos.x = -18.0
		if vel.y < 0.0 and pos.y < 30.0:
			pos.y = 628.0
			pos.x = _rng.randf_range(0.0, arena_width)
		elif vel.y > 0.0 and pos.y > 635.0:
			pos.y = -10.0
			pos.x = _rng.randf_range(0.0, arena_width)
		p["pos"] = pos

	# Update horizontal drift ribbons (smoke, mist, wind)
	for r in _ribbons:
		if r.has("vx"):
			var rpos: Vector2 = r["pos"]
			var vx: float = float(r["vx"])
			var rw: float = float(r["w"])
			rpos.x += vx * delta
			if vx > 0.0 and rpos.x > arena_width + rw:
				rpos.x = -rw
			elif vx < 0.0 and rpos.x < -rw:
				rpos.x = arena_width + rw
			r["pos"] = rpos

	# Periodic distant Olympus sky lightning on Mythic Summit
	if mood == Mood.MYTHIC_SUMMIT:
		if _lightning_flash > 0.0:
			_lightning_flash = maxf(0.0, _lightning_flash - delta * 4.5)
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = _rng.randf_range(2.6, 5.4)
			_lightning_flash = 1.0
			_spawn_distant_bolt()

	queue_redraw()


func _spawn_distant_bolt() -> void:
	var pts := PackedVector2Array()
	var x := _rng.randf_range(220.0, arena_width - 220.0)
	var y := 10.0
	pts.append(Vector2(x, y))
	for step in range(1, 7):
		x += _rng.randf_range(-42.0, 42.0)
		y = float(step) * 58.0
		pts.append(Vector2(x, y))
	_lightning_bolt = pts


func _draw() -> void:
	match mood:
		Mood.ANCIENT_ARENA:
			# Soft breathing golden colosseum sunbeams
			for b in _lamps:
				var bx: float = float(b["x"])
				var bw: float = float(b["w"])
				var ph: float = float(b["phase"])
				var a := 0.045 + 0.025 * sin(_time * 1.1 + ph)
				var poly := PackedVector2Array([
					Vector2(bx, 0.0), Vector2(bx + bw, 0.0),
					Vector2(bx + bw + 170.0, 620.0), Vector2(bx + 150.0, 620.0),
				])
				draw_colored_polygon(poly, Color(1.0, 0.92, 0.62, a))

		Mood.VIKING_FJORD:
			# Shimmering Aurora Borealis curtains undulating across the Nordic night sky!
			for band in 3:
				var base_y := 86.0 + float(band) * 44.0
				var col := Color(0.22, 0.96, 0.64, 0.11) if band == 0 else (Color(0.20, 0.78, 0.94, 0.09) if band == 1 else Color(0.56, 0.34, 0.95, 0.08))
				var top_pts := PackedVector2Array()
				var bot_pts := PackedVector2Array()
				var segs := 28
				for s in range(segs + 1):
					var x := (float(s) / float(segs)) * arena_width
					var wave := sin(x * 0.0065 + _time * (0.9 + float(band) * 0.25) + float(band) * 1.8) * 28.0
					var wave2 := cos(x * 0.013 - _time * 0.6) * 12.0
					var y_top := base_y + wave + wave2
					var h_band := 52.0 + 18.0 * sin(x * 0.009 + _time * 1.3)
					top_pts.append(Vector2(x, y_top))
					bot_pts.append(Vector2(x, y_top + h_band))
				bot_pts.reverse()
				top_pts.append_array(bot_pts)
				draw_colored_polygon(top_pts, col)
			_draw_warm_lamps(Color(1.0, 0.60, 0.20))

		Mood.MYTHIC_SUMMIT:
			if _lightning_flash > 0.0:
				draw_rect(Rect2(0.0, 0.0, arena_width, 460.0), Color(0.95, 0.94, 1.0, _lightning_flash * 0.16))
				if _lightning_bolt.size() >= 2:
					draw_polyline(_lightning_bolt, Color(1.0, 0.95, 0.62, _lightning_flash * 0.78), 4.0, true)
					draw_polyline(_lightning_bolt, Color(1.0, 1.0, 0.96, _lightning_flash * 0.95), 1.8, true)
			_draw_soft_ribbons(Color(0.84, 0.90, 1.0))

		Mood.MACTAN_SHORE:
			# Rolling pixel-crisp turquoise shore wave crests lapping gently!
			for w in _ribbons:
				var wp: Vector2 = w["pos"]
				var ww: float = float(w["w"])
				var ph: float = float(w["phase"])
				var spd: float = float(w["speed"])
				var surge := sin(_time * spd + ph)
				var y := floorf(wp.y + surge * 5.0)
				var a := 0.28 + 0.28 * (0.5 + 0.5 * surge)
				var len_now := ww * (0.78 + 0.22 * (0.5 + 0.5 * surge))
				draw_rect(Rect2(floorf(wp.x - len_now * 0.5), y, floorf(len_now), 3.0), Color(0.86, 0.99, 1.0, a))
				draw_rect(Rect2(floorf(wp.x - len_now * 0.35), y + 4.0, floorf(len_now * 0.70), 2.0), Color(0.32, 0.88, 0.88, a * 0.65))

		Mood.BATTLEFIELD:
			_draw_soft_ribbons(Color(0.16, 0.14, 0.15))

		Mood.WINTER_FOREST:
			_draw_wind_streaks(Color(0.88, 0.96, 1.0))

		Mood.GREAT_PLAINS:
			_draw_wind_streaks(Color(1.0, 0.88, 0.58))

		Mood.KYOTO_SHRINE:
			_draw_warm_lamps(Color(1.0, 0.68, 0.30))

		Mood.AYUTTHAYA_RING:
			_draw_warm_lamps(Color(1.0, 0.72, 0.24))

		Mood.DUAT_TEMPLE:
			_draw_warm_lamps(Color(0.76, 0.34, 1.0))

	# Draw crisp 16-bit pixel-snapped atmospheric particles
	for p in _particles:
		var pos: Vector2 = p["pos"]
		var sz: float = float(p["size"])
		var ph: float = float(p["phase"])
		var col: Color = p["col"]
		var tw := 0.72 + 0.28 * sin(_time * 4.2 + ph)
		var c := Color(col.r, col.g, col.b, col.a * tw)
		var px := floorf(pos.x)
		var py := floorf(pos.y)
		if mood == Mood.KYOTO_SHRINE:
			# Tumbling rectangular sakura petal
			var pw := sz + 1.0 if sin(_time * 3.5 + ph) > 0.0 else sz - 1.0
			draw_rect(Rect2(px, py, maxf(2.0, pw), maxf(2.0, sz - 1.0)), c)
		else:
			draw_rect(Rect2(px, py, sz, sz), c)


func _draw_warm_lamps(col: Color) -> void:
	for l in _lamps:
		var lx: float = float(l["x"])
		var ly: float = float(l["y"])
		var r: float = float(l["r"])
		var ph: float = float(l["phase"])
		var flick := 0.82 + 0.18 * sin(_time * 6.5 + ph) * cos(_time * 3.1 + ph * 0.7)
		draw_circle(Vector2(lx, ly), r * flick, Color(col.r, col.g, col.b, 0.09 * flick))
		draw_circle(Vector2(lx, ly), r * 0.48 * flick, Color(1.0, 0.92, 0.65, 0.12 * flick))


func _draw_soft_ribbons(col: Color) -> void:
	for r in _ribbons:
		var rp: Vector2 = r["pos"]
		var rw: float = float(r["w"])
		var rh: float = float(r["h"])
		var a: float = float(r["alpha"])
		draw_rect(Rect2(floorf(rp.x), floorf(rp.y), rw, rh), Color(col.r, col.g, col.b, a))


func _draw_wind_streaks(col: Color) -> void:
	for r in _ribbons:
		var rp: Vector2 = r["pos"]
		var rw: float = float(r["w"])
		var rh: float = float(r["h"])
		var a: float = float(r["alpha"])
		draw_rect(Rect2(floorf(rp.x), floorf(rp.y), rw, rh), Color(col.r, col.g, col.b, a))
		draw_rect(Rect2(floorf(rp.x + rw * 0.2), floorf(rp.y + 4.0), rw * 0.55, maxf(1.5, rh * 0.6)), Color(col.r, col.g, col.b, a * 0.6))

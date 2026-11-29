class_name VictoryFx
extends Control
## AAA Studio-Lit Arcade Victory & Ending Backdrop (Tekken 8 / Samurai Shodown / SF6 craft):
## - Dramatic chiaroscuro radial spotlight behind the champion bust (zero flat solid fills!)
## - Engraved slowly rotating geometric Warrior Compass / Crest watermark behind the portrait
## - Multi-layered forged obsidian, silver-steel & burnished-gold blade-slash divider
## - Subtle brushed-metal editorial column texture, cinema letterbox bars & floating embers

const OBSIDIAN := Color(0.025, 0.025, 0.035, 1.0)
const LETTERBOX := Color(0.02, 0.02, 0.028, 1.0)
const GOLD_HI := Color(1.0, 0.94, 0.66, 1.0)
const GOLD_MID := Color(0.86, 0.64, 0.22, 0.96)
const GOLD_LO := Color(0.46, 0.30, 0.10, 0.92)
const SILVER_HI := Color(0.88, 0.92, 0.98, 0.72)
const CRIMSON := Color(0.82, 0.18, 0.16, 0.96)
const CRIMSON_HI := Color(1.0, 0.44, 0.30, 0.95)

var accent := Color(0.88, 0.66, 0.24)
var primary := Color(0.14, 0.15, 0.20)
var is_defeat := false
var _time := 0.0
var _motes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 404911
	for i in range(32):
		_motes.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(40.0, 680.0),
			"vy": rng.randf_range(14.0, 46.0),
			"vx": rng.randf_range(6.0, 24.0),
			"phase": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(1.6, 3.4),
			"alpha": rng.randf_range(0.18, 0.56),
		})


func configure(hero_accent: Color, hero_primary: Color, defeat_mode: bool = false) -> void:
	accent = hero_accent.lerp(GOLD_MID, 0.35)
	primary = hero_primary.darkened(0.72)
	is_defeat = defeat_mode
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for m in _motes:
		var ny: float = float(m["y"]) - float(m["vy"]) * delta
		var nx: float = float(m["x"]) + (float(m["vx"]) + sin(_time * 1.5 + float(m["phase"])) * 10.0) * delta
		if ny < 36.0:
			ny = 684.0
		if nx > 1290.0:
			nx = -10.0
		m["x"] = nx
		m["y"] = ny
	queue_redraw()


func _draw_ring_poly(center: Vector2, radius: float, segs: int, rot: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in range(segs + 1):
		var a := rot + TAU * float(i) / float(segs)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	draw_polyline(pts, col, width, true)


func _draw() -> void:
	var trim_hi := CRIMSON_HI if is_defeat else GOLD_HI
	var trim_mid := CRIMSON if is_defeat else GOLD_MID
	var trim_lo := Color(0.38, 0.06, 0.08, 0.92) if is_defeat else GOLD_LO

	# 1. Multi-stop forged dark-steel editorial backdrop (right column + base canvas)
	var bg_pts := PackedVector2Array([
		Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 720), Vector2(0, 720),
	])
	var bg_top := Color(0.09, 0.04, 0.05, 0.94) if is_defeat else Color(0.08, 0.09, 0.125, 0.94)
	var bg_bot := Color(0.035, 0.025, 0.035, 0.98)
	draw_polygon(bg_pts, PackedColorArray([bg_top, bg_top.darkened(0.18), bg_bot, bg_bot]))

	# Subtle brushed diagonal architectural stripes across the right editorial canvas
	for k in range(28):
		var sx: float = 540.0 + float(k) * 32.0
		draw_line(Vector2(sx, 38.0), Vector2(sx - 180.0, 682.0), Color(1.0, 0.96, 0.86, 0.022), 1.0)

	# Soft ambient right-column top highlight bloom
	for r_i in range(6):
		var rf := 1.0 - float(r_i) / 6.0
		var rad: float = 420.0 * rf
		var a := (1.0 - rf) * 0.038
		var glow_col := Color(0.86, 0.22, 0.18, a) if is_defeat else Color(accent.r, accent.g, accent.b, a)
		draw_circle(Vector2(940.0, 170.0), rad, glow_col)

	# 2. Left Hero Stage with dramatic chiaroscuro studio spotlight
	var hero_stage := PackedVector2Array([
		Vector2(0, 38), Vector2(598, 38), Vector2(534, 682), Vector2(0, 682),
	])
	var st_top := Color(0.15, 0.05, 0.06, 0.96) if is_defeat else Color(primary.r + 0.06, primary.g + 0.065, primary.b + 0.09, 0.96)
	var st_bot := Color(0.03, 0.025, 0.035, 0.98)
	draw_polygon(hero_stage, PackedColorArray([st_top, st_top.darkened(0.22), st_bot, st_bot]))

	# Studio rim-light spotlight centered behind the champion's torso/shoulders
	var spot_c := Vector2(282.0, 336.0)
	for s_i in range(9):
		var frac := 1.0 - float(s_i) / 9.0
		var rad := 340.0 * frac
		var alpha := (1.0 - frac) * 0.055
		var s_col := Color(0.92, 0.24, 0.18, alpha) if is_defeat else accent.lerp(GOLD_HI, 0.35)
		s_col.a = alpha
		draw_circle(spot_c, rad, s_col)

	# Engraved slowly rotating Warrior Astrolabe / Crest watermark behind hero bust
	var crest_rot := _time * 0.045
	var crest_col := Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.14)
	var crest_faint := Color(trim_hi.r, trim_hi.g, trim_hi.b, 0.07)
	_draw_ring_poly(spot_c, 224.0, 48, 0.0, crest_col, 1.5)
	_draw_ring_poly(spot_c, 214.0, 48, 0.0, crest_faint, 1.0)
	_draw_ring_poly(spot_c, 168.0, 8, crest_rot, crest_col, 1.6)
	_draw_ring_poly(spot_c, 168.0, 8, crest_rot + PI / 8.0, crest_faint, 1.1)
	for t_i in range(12):
		var ang := crest_rot * 0.6 + TAU * float(t_i) / 12.0
		var p0 := spot_c + Vector2(cos(ang), sin(ang)) * 188.0
		var p1 := spot_c + Vector2(cos(ang), sin(ang)) * (212.0 if t_i % 3 == 0 else 200.0)
		draw_line(p0, p1, crest_col, 1.8 if t_i % 3 == 0 else 1.0, true)

	# Subtle dramatic diagonal light beam cutting across the Hero Stage
	var beam := PackedVector2Array([
		Vector2(0, 148), Vector2(582, 74), Vector2(564, 244), Vector2(0, 318),
	])
	draw_polygon(beam, PackedColorArray([
		Color(1.0, 0.96, 0.84, 0.04), Color(1.0, 0.96, 0.84, 0.015),
		Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0),
	]))

	# Grounded lower vignette fading into the bottom cinema bar
	for v_i in range(6):
		var vt0 := float(v_i) / 6.0
		var vt1 := float(v_i + 1) / 6.0
		var y0 := 520.0 + vt0 * 162.0
		var y1 := 520.0 + vt1 * 162.0
		draw_rect(Rect2(0.0, y0, 560.0, y1 - y0 + 1.0), Color(0.02, 0.02, 0.03, vt1 * vt1 * 0.62))

	# 3. Multi-Layered Forged Blade-Slash Divider (Obsidian slab + Silver edge + Gleaming Gold spine)
	var shadow_slab := PackedVector2Array([
		Vector2(598, 38), Vector2(616, 38), Vector2(552, 682), Vector2(534, 682),
	])
	draw_polygon(shadow_slab, PackedColorArray([
		Color(0.01, 0.01, 0.02, 0.88), Color(0.01, 0.01, 0.02, 0.0),
		Color(0.01, 0.01, 0.02, 0.0), Color(0.01, 0.01, 0.02, 0.88),
	]))
	var gold_blade := PackedVector2Array([
		Vector2(584, 38), Vector2(594, 38), Vector2(530, 682), Vector2(520, 682),
	])
	draw_polygon(gold_blade, PackedColorArray([trim_hi, trim_mid, trim_lo, trim_mid]))
	draw_line(Vector2(584, 38), Vector2(520, 682), OBSIDIAN, 2.2, true)
	draw_line(Vector2(594, 38), Vector2(530, 682), OBSIDIAN, 2.2, true)
	draw_line(Vector2(598, 38), Vector2(534, 682), SILVER_HI, 1.5, true)

	# 4. Chiseled Editorial Double-Rule beneath the right-column VICTORY / DEFEAT headline
	draw_line(Vector2(612, 178), Vector2(1228, 178), Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.42), 1.5)
	draw_line(Vector2(612, 182), Vector2(1228, 182), Color(0.02, 0.02, 0.03, 0.72), 1.5)
	var accent_bar := PackedVector2Array([
		Vector2(612, 174), Vector2(738, 174), Vector2(728, 181), Vector2(612, 181),
	])
	draw_polygon(accent_bar, PackedColorArray([trim_hi, trim_mid, trim_lo, trim_mid]))
	# Small diamond filigree cap on the accent bar
	var dia := PackedVector2Array([
		Vector2(746, 177.5), Vector2(752, 172.5), Vector2(758, 177.5), Vector2(752, 182.5),
	])
	draw_colored_polygon(dia, trim_hi)

	# 5. Quiet drifting ember / ash sparks with soft bloom core
	for m in _motes:
		var pos := Vector2(float(m["x"]), float(m["y"]))
		var sz := float(m["size"])
		var a := float(m["alpha"]) * (0.68 + 0.32 * sin(_time * 2.8 + float(m["phase"])))
		var core := Color(1.0, 0.56, 0.38, a) if is_defeat else Color(1.0, 0.90, 0.58, a)
		var halo := Color(core.r, core.g, core.b, a * 0.28)
		draw_circle(pos, sz * 1.9, halo)
		draw_rect(Rect2(pos.x - sz * 0.5, pos.y - sz * 0.5, sz, sz), core)

	# 6. Matte-Black Cinema Letterbox Framing (top & bottom 38px) with metallic double-bevel hairlines
	draw_rect(Rect2(0.0, 0.0, 1280.0, 38.0), LETTERBOX)
	draw_rect(Rect2(0.0, 682.0, 1280.0, 38.0), LETTERBOX)
	draw_line(Vector2(0.0, 38.0), Vector2(1280.0, 38.0), trim_mid, 1.8)
	draw_line(Vector2(0.0, 36.0), Vector2(1280.0, 36.0), Color(trim_hi.r, trim_hi.g, trim_hi.b, 0.35), 1.0)
	draw_line(Vector2(0.0, 682.0), Vector2(1280.0, 682.0), trim_mid, 1.8)
	draw_line(Vector2(0.0, 684.0), Vector2(1280.0, 684.0), Color(trim_hi.r, trim_hi.g, trim_hi.b, 0.35), 1.0)

	# Subtle AAA corner bracket accents on the editorial frame
	var brk_col := Color(trim_mid.r, trim_mid.g, trim_mid.b, 0.65)
	draw_line(Vector2(1236, 54), Vector2(1258, 54), brk_col, 2.0)
	draw_line(Vector2(1258, 54), Vector2(1258, 76), brk_col, 2.0)
	draw_line(Vector2(1236, 666), Vector2(1258, 666), brk_col, 2.0)
	draw_line(Vector2(1258, 644), Vector2(1258, 666), brk_col, 2.0)

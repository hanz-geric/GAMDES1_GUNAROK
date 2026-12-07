class_name HudChrome
extends Control
## AAA Chiseled Forged-Steel & Burnished-Gold Fighting-Game HUD Chrome
## (matching the silver-chevron + metallic-gold + obsidian-steel visual craft of arcade_button_pixel.png):
## - Multi-stop vertex-gradient metallic bevels (zero flat single-color boxes!)
## - Brushed silver-steel outer wing chevrons interlocking with octagonal portrait crests
## - Slanted blade-wing HP housings locking seamlessly into the Center Timer Shield
## - Forged bottom-corner 4-segment Super Meter housings with live RAGE / MAX / low-time states

const OBSIDIAN := Color(0.025, 0.025, 0.035, 0.98)
const IRON_TOP := Color(0.15, 0.17, 0.22, 0.96)
const IRON_BOT := Color(0.06, 0.07, 0.10, 0.98)
const GOLD_HI := Color(1.0, 0.93, 0.62, 1.0)
const GOLD_MID := Color(0.88, 0.64, 0.20, 1.0)
const GOLD_LO := Color(0.46, 0.29, 0.09, 1.0)
const SILVER_HI := Color(0.92, 0.95, 1.0, 1.0)
const SILVER_MID := Color(0.54, 0.59, 0.68, 1.0)
const SILVER_LO := Color(0.22, 0.25, 0.32, 1.0)
const CRIMSON := Color(0.84, 0.18, 0.16, 1.0)
const CRIMSON_HI := Color(1.0, 0.44, 0.30, 1.0)

var p1_low := false
var p2_low := false
var p1_ready := false
var p2_ready := false
var timer_low := false
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_reactive_state(low1: bool, low2: bool, ready1: bool, ready2: bool, t_low: bool) -> void:
	var changed := (p1_low != low1 or p2_low != low2 or p1_ready != ready1 or p2_ready != ready2 or timer_low != t_low)
	p1_low = low1
	p2_low = low2
	p1_ready = ready1
	p2_ready = ready2
	timer_low = t_low
	if changed:
		queue_redraw()


func _process(delta: float) -> void:
	# Always animate metallic sheen, timer jewel breathing, and reactive danger/MAX pulses!
	_time += delta
	queue_redraw()


func _draw_bevel_poly(pts: PackedVector2Array, top_col: Color, bot_col: Color, outline_col: Color, outline_w: float = 2.0) -> void:
	var min_y: float = pts[0].y
	var max_y: float = pts[0].y
	for p: Vector2 in pts:
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
	var span := maxf(max_y - min_y, 1.0)
	var cols := PackedColorArray()
	for p: Vector2 in pts:
		var t := clampf((p.y - min_y) / span, 0.0, 1.0)
		cols.append(top_col.lerp(bot_col, t))
	draw_polygon(pts, cols)
	if outline_w > 0.0:
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, outline_col, outline_w, true)


func _draw_octa_frame(cx: float, cy: float, half_w: float, half_h: float, cut: float, rim_hi: Color, rim_lo: Color) -> void:
	# Outer obsidian keyline
	var o_pts := _octa_pts(cx, cy, half_w + 3.0, half_h + 3.0, cut + 1.5)
	draw_colored_polygon(o_pts, OBSIDIAN)
	# Metallic bevel frame
	var m_pts := _octa_pts(cx, cy, half_w, half_h, cut)
	_draw_bevel_poly(m_pts, rim_hi, rim_lo, OBSIDIAN, 1.5)
	# Inner recessed dark steel well
	var i_pts := _octa_pts(cx, cy, half_w - 4.0, half_h - 4.0, cut - 1.5)
	_draw_bevel_poly(i_pts, IRON_TOP, IRON_BOT, OBSIDIAN, 1.5)


func _octa_pts(cx: float, cy: float, hw: float, hh: float, c: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cx - hw + c, cy - hh),
		Vector2(cx + hw - c, cy - hh),
		Vector2(cx + hw, cy - hh + c),
		Vector2(cx + hw, cy + hh - c),
		Vector2(cx + hw - c, cy + hh),
		Vector2(cx - hw + c, cy + hh),
		Vector2(cx - hw, cy + hh - c),
		Vector2(cx - hw, cy - hh + c),
	])


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 8.0)

	# 1. Subtle studio top & bottom edge vignette so HUD stays razor-legible over bright sky stages
	for i in range(6):
		var t0 := float(i) / 6.0
		var t1 := float(i + 1) / 6.0
		var top_a := (1.0 - t0) * (1.0 - t0) * 0.44
		draw_rect(Rect2(0.0, t0 * 106.0, 1280.0, (t1 - t0) * 106.0 + 1.0), Color(0.02, 0.02, 0.03, top_a))
		var bot_a := t1 * t1 * 0.50
		draw_rect(Rect2(0.0, 626.0 + t0 * 94.0, 1280.0, (t1 - t0) * 94.0 + 1.0), Color(0.02, 0.02, 0.03, bot_a))

	# 2. Sleek fading dark-steel Name Plate Under-Ribbons (cleanly BELOW the combined Health + Guard unit!)
	var p1_name_plate := PackedVector2Array([
		Vector2(92, 64), Vector2(454, 64), Vector2(440, 90), Vector2(92, 90),
	])
	var p2_name_plate := PackedVector2Array([
		Vector2(826, 64), Vector2(1188, 64), Vector2(1188, 90), Vector2(840, 90),
	])
	draw_polygon(p1_name_plate, PackedColorArray([
		Color(0.04, 0.045, 0.06, 0.86), Color(0.04, 0.045, 0.06, 0.15),
		Color(0.04, 0.045, 0.06, 0.05), Color(0.04, 0.045, 0.06, 0.78),
	]))
	draw_polygon(p2_name_plate, PackedColorArray([
		Color(0.04, 0.045, 0.06, 0.15), Color(0.04, 0.045, 0.06, 0.86),
		Color(0.04, 0.045, 0.06, 0.78), Color(0.04, 0.045, 0.06, 0.05),
	]))
	draw_line(Vector2(94, 90), Vector2(360, 90), Color(0.82, 0.62, 0.24, 0.45), 1.2)
	draw_line(Vector2(920, 90), Vector2(1186, 90), Color(0.82, 0.62, 0.24, 0.45), 1.2)

	# 3. Interlocking Blade-Wing Health Bar Housings (matching arcade_button_pixel.png!)
	# Outer Obsidian Keyline
	var p1_outer := PackedVector2Array([
		Vector2(88, 15), Vector2(574, 15), Vector2(556, 57), Vector2(88, 57),
	])
	var p2_outer := PackedVector2Array([
		Vector2(706, 15), Vector2(1192, 15), Vector2(1192, 57), Vector2(724, 57),
	])
	draw_colored_polygon(p1_outer, OBSIDIAN)
	draw_colored_polygon(p2_outer, OBSIDIAN)

	# Burnished Metallic Gold Bevel Frame
	var p1_gold_hi := CRIMSON_HI.lerp(GOLD_HI, 0.35 * (1.0 - pulse)) if p1_low else GOLD_HI
	var p1_gold_lo := CRIMSON.darkened(0.35) if p1_low else GOLD_LO
	var p2_gold_hi := CRIMSON_HI.lerp(GOLD_HI, 0.35 * (1.0 - pulse)) if p2_low else GOLD_HI
	var p2_gold_lo := CRIMSON.darkened(0.35) if p2_low else GOLD_LO

	var p1_bevel := PackedVector2Array([
		Vector2(91, 18), Vector2(569, 18), Vector2(553, 54), Vector2(91, 54),
	])
	var p2_bevel := PackedVector2Array([
		Vector2(711, 18), Vector2(1189, 18), Vector2(1189, 54), Vector2(727, 54),
	])
	_draw_bevel_poly(p1_bevel, p1_gold_hi, p1_gold_lo, OBSIDIAN, 1.5)
	_draw_bevel_poly(p2_bevel, p2_gold_hi, p2_gold_lo, OBSIDIAN, 1.5)

	# Recessed Obsidian Bar Channel (holds the shader HealthGauge cleanly)
	var p1_inner := PackedVector2Array([
		Vector2(95, 21), Vector2(562, 21), Vector2(549, 51), Vector2(95, 51),
	])
	var p2_inner := PackedVector2Array([
		Vector2(718, 21), Vector2(1185, 21), Vector2(1185, 51), Vector2(731, 51),
	])
	draw_colored_polygon(p1_inner, OBSIDIAN)
	draw_colored_polygon(p2_inner, OBSIDIAN)

	# Sharp metallic top specular highlight edge + live traveling forged-gold sheen!
	draw_line(Vector2(96, 19), Vector2(566, 19), Color(1.0, 0.97, 0.80, 0.85), 1.2)
	draw_line(Vector2(714, 19), Vector2(1184, 19), Color(1.0, 0.97, 0.80, 0.85), 1.2)
	var sheen_p := fmod(_time * 0.42, 1.8)
	if sheen_p < 1.0:
		var sx1 := lerpf(104.0, 548.0, sheen_p)
		var sx2 := lerpf(1176.0, 732.0, sheen_p)
		var sa := sin(sheen_p * PI) * 0.65
		draw_line(Vector2(sx1 - 24.0, 19.0), Vector2(sx1 + 24.0, 19.0), Color(1.0, 0.99, 0.92, sa), 2.6, true)
		draw_line(Vector2(sx2 - 24.0, 19.0), Vector2(sx2 + 24.0, 19.0), Color(1.0, 0.99, 0.92, sa), 2.6, true)

	# 4. Brushed Silver-Steel Outer Wing Chevrons + Octagonal Portrait Crests (P1 Left & P2 Right)
	var left_wing_o := PackedVector2Array([
		Vector2(4, 52), Vector2(18, 24), Vector2(30, 24), Vector2(17, 52), Vector2(30, 80), Vector2(18, 80),
	])
	var right_wing_o := PackedVector2Array([
		Vector2(1276, 52), Vector2(1262, 24), Vector2(1250, 24), Vector2(1263, 52), Vector2(1250, 80), Vector2(1262, 80),
	])
	_draw_bevel_poly(left_wing_o, SILVER_HI, SILVER_LO, OBSIDIAN, 2.0)
	_draw_bevel_poly(right_wing_o, SILVER_HI, SILVER_LO, OBSIDIAN, 2.0)

	_draw_octa_frame(56.0, 52.0, 38.0, 38.0, 11.0, p1_gold_hi, p1_gold_lo)
	_draw_octa_frame(1224.0, 52.0, 38.0, 38.0, 11.0, p2_gold_hi, p2_gold_lo)

	# 5. Monolithic Chiseled Center Timer Shield (interlocking directly with both HP wings!)
	var t_rim_hi := CRIMSON_HI.lerp(GOLD_HI, 0.25 * (1.0 - pulse)) if timer_low else GOLD_HI
	var t_rim_lo := CRIMSON.darkened(0.30) if timer_low else GOLD_LO

	# Outer Obsidian Shield Keyline
	var shield_o := PackedVector2Array([
		Vector2(576, 6), Vector2(704, 6),
		Vector2(716, 20), Vector2(704, 68),
		Vector2(676, 89), Vector2(604, 89),
		Vector2(576, 68), Vector2(564, 20),
	])
	draw_colored_polygon(shield_o, OBSIDIAN)

	# Metallic Silver Side Ear Flanges on Timer Shield
	var ear_l := PackedVector2Array([
		Vector2(568, 22), Vector2(579, 12), Vector2(582, 58), Vector2(576, 64),
	])
	var ear_r := PackedVector2Array([
		Vector2(712, 22), Vector2(701, 12), Vector2(698, 58), Vector2(704, 64),
	])
	_draw_bevel_poly(ear_l, SILVER_HI, SILVER_LO, OBSIDIAN, 1.4)
	_draw_bevel_poly(ear_r, SILVER_HI, SILVER_LO, OBSIDIAN, 1.4)

	# Burnished Gold Shield Body
	var shield_g := PackedVector2Array([
		Vector2(580, 10), Vector2(700, 10),
		Vector2(708, 22), Vector2(698, 65),
		Vector2(674, 85), Vector2(606, 85),
		Vector2(582, 65), Vector2(572, 22),
	])
	_draw_bevel_poly(shield_g, t_rim_hi, t_rim_lo, OBSIDIAN, 1.8)

	# Recessed Dark Gunmetal Clockface
	var dial := PackedVector2Array([
		Vector2(587, 16), Vector2(693, 16),
		Vector2(700, 26), Vector2(691, 62),
		Vector2(670, 79), Vector2(610, 79),
		Vector2(589, 62), Vector2(580, 26),
	])
	_draw_bevel_poly(dial, IRON_TOP, IRON_BOT, OBSIDIAN, 1.8)
	# Inner top specular glint & breathing crimson-gold jewel apex
	draw_line(Vector2(591, 18), Vector2(689, 18), Color(1.0, 0.96, 0.78, 0.55 + 0.30 * sin(_time * 2.8)), 1.4)
	var jewel_p := 0.5 + 0.5 * sin(_time * (9.0 if timer_low else 3.2))
	var jewel := PackedVector2Array([
		Vector2(640, 77), Vector2(647, 84), Vector2(640, 91), Vector2(633, 84),
	])
	_draw_bevel_poly(jewel, CRIMSON_HI.lerp(GOLD_HI, jewel_p * 0.45), CRIMSON.darkened(0.35), OBSIDIAN, 1.5)
	draw_circle(Vector2(640, 84), 5.0 + jewel_p * 3.5, Color(1.0, 0.52, 0.28, 0.16 + jewel_p * 0.18))

	# 6. Bottom-Corner Forged 4-Segment Super Meter Housings (with Silver Chevron Caps!)
	_draw_super_housing(true, p1_ready, pulse)
	_draw_super_housing(false, p2_ready, pulse)


func _draw_super_housing(is_p1: bool, is_ready: bool, pulse: float) -> void:
	var g_hi := Color(1.0, 0.98, 0.76).lerp(GOLD_HI, 0.35 * (1.0 - pulse)) if is_ready else GOLD_HI.lerp(GOLD_MID, 0.25)
	var g_lo := GOLD_MID.darkened(0.15) if is_ready else GOLD_LO

	if is_p1:
		# Left silver chevron wing cap
		var cap := PackedVector2Array([
			Vector2(10, 684), Vector2(22, 668), Vector2(33, 668), Vector2(22, 684), Vector2(33, 700), Vector2(22, 700),
		])
		_draw_bevel_poly(cap, SILVER_HI, SILVER_LO, OBSIDIAN, 2.0)

		# Outer obsidian + gold angled bar housing
		var o := PackedVector2Array([
			Vector2(25, 668), Vector2(384, 668), Vector2(371, 700), Vector2(25, 700),
		])
		draw_colored_polygon(o, OBSIDIAN)
		var b := PackedVector2Array([
			Vector2(28, 671), Vector2(379, 671), Vector2(368, 697), Vector2(28, 697),
		])
		_draw_bevel_poly(b, g_hi, g_lo, OBSIDIAN, 1.5)
		var ch := PackedVector2Array([
			Vector2(30, 674), Vector2(374, 674), Vector2(364, 694), Vector2(30, 694),
		])
		draw_colored_polygon(ch, OBSIDIAN)
		draw_line(Vector2(30, 672), Vector2(376, 672), Color(1.0, 0.97, 0.80, 0.8), 1.0)
	else:
		# Right silver chevron wing cap
		var cap := PackedVector2Array([
			Vector2(1270, 684), Vector2(1258, 668), Vector2(1247, 668), Vector2(1258, 684), Vector2(1247, 700), Vector2(1258, 700),
		])
		_draw_bevel_poly(cap, SILVER_HI, SILVER_LO, OBSIDIAN, 2.0)

		var o := PackedVector2Array([
			Vector2(896, 668), Vector2(1255, 668), Vector2(1255, 700), Vector2(909, 700),
		])
		draw_colored_polygon(o, OBSIDIAN)
		var b := PackedVector2Array([
			Vector2(901, 671), Vector2(1252, 671), Vector2(1252, 697), Vector2(912, 697),
		])
		_draw_bevel_poly(b, g_hi, g_lo, OBSIDIAN, 1.5)
		var ch := PackedVector2Array([
			Vector2(906, 674), Vector2(1250, 674), Vector2(1250, 694), Vector2(916, 694),
		])
		draw_colored_polygon(ch, OBSIDIAN)
		draw_line(Vector2(904, 672), Vector2(1250, 672), Color(1.0, 0.97, 0.80, 0.8), 1.0)

class_name HudChrome
extends Control
## Handcrafted Forged-Iron & Antique-Bronze Fighting-Game Arcade HUD Chrome:
## Sharp beveled gunmetal plates, antique bronze trim, 25%/50%/75% HP gauge notches,
## monolithic center Timer plaque, and bottom-corner 4-segment Super Meter housings
## (Street Fighter III / Samurai Shodown / KOF XIII arcade aesthetic — zero neon AI slop!).

const IRON_DARK := Color(0.08, 0.07, 0.08, 0.96)
const IRON_MID := Color(0.15, 0.13, 0.14, 0.94)
const BRONZE := Color(0.79, 0.62, 0.30, 0.96)
const BRONZE_LIGHT := Color(0.95, 0.84, 0.56, 0.72)
const BRONZE_DARK := Color(0.38, 0.28, 0.14, 0.92)
const CRIMSON := Color(0.76, 0.18, 0.15, 0.95)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	# 1. Subtle warm-ink top & bottom cinema edge shading for effortless readability on all stages
	for i in 8:
		var t0 := float(i) / 8.0
		var t1 := float(i + 1) / 8.0
		var top_a := (1.0 - t0) * (1.0 - t0) * 0.52
		draw_rect(Rect2(0.0, t0 * 112.0, 1280.0, (t1 - t0) * 112.0 + 1.0), Color(0.03, 0.02, 0.03, top_a))
		var bot_a := t1 * t1 * 0.56
		draw_rect(Rect2(0.0, 628.0 + t0 * 92.0, 1280.0, (t1 - t0) * 92.0 + 1.0), Color(0.03, 0.02, 0.03, bot_a))

	# 2. Forged-iron angled health bar housings (hard-edged, zero rounded corners!)
	var p1_wing := PackedVector2Array([
		Vector2(90, 18), Vector2(566, 18), Vector2(552, 54), Vector2(90, 54),
	])
	var p2_wing := PackedVector2Array([
		Vector2(714, 18), Vector2(1190, 18), Vector2(1190, 54), Vector2(728, 54),
	])
	draw_colored_polygon(p1_wing, IRON_DARK)
	draw_colored_polygon(p2_wing, IRON_DARK)
	# Subtle forged steel top highlight bevel + heavy bronze frame
	draw_line(Vector2(92, 20), Vector2(562, 20), BRONZE_LIGHT, 1.5)
	draw_line(Vector2(718, 20), Vector2(1188, 20), BRONZE_LIGHT, 1.5)
	var p1_loop := p1_wing.duplicate(); p1_loop.append(p1_wing[0])
	var p2_loop := p2_wing.duplicate(); p2_loop.append(p2_wing[0])
	draw_polyline(p1_loop, BRONZE, 2.2)
	draw_polyline(p2_loop, BRONZE, 2.2)
	# Subtle dark crimson under-rule anchoring the forged housing
	draw_line(Vector2(90, 56), Vector2(550, 56), CRIMSON, 2.0)
	draw_line(Vector2(730, 56), Vector2(1190, 56), CRIMSON, 2.0)

	# 25% / 50% / 75% subtle gauge notches on top edge of both HP bars
	for step: float in [0.25, 0.5, 0.75]:
		var x1: float = 98.0 + 456.0 * step
		var x2: float = 726.0 + 456.0 * step
		draw_line(Vector2(x1, 18), Vector2(x1, 24), BRONZE, 1.5)
		draw_line(Vector2(x2, 18), Vector2(x2, 24), BRONZE, 1.5)

	# 3. Monolithic Forged-Steel Center Timer Plaque (trapezoid arcade crest, x = 574..706, y = 10..84)
	var crest := PackedVector2Array([
		Vector2(574, 10), Vector2(706, 10),
		Vector2(706, 68), Vector2(690, 84),
		Vector2(590, 84), Vector2(574, 68),
	])
	draw_colored_polygon(crest, IRON_DARK)
	var crest_loop := crest.duplicate(); crest_loop.append(crest[0])
	draw_polyline(crest_loop, BRONZE, 2.6)
	var inner_crest := PackedVector2Array([
		Vector2(580, 16), Vector2(700, 16),
		Vector2(700, 65), Vector2(686, 78),
		Vector2(594, 78), Vector2(580, 65),
		Vector2(580, 16),
	])
	draw_polyline(inner_crest, BRONZE_DARK, 1.4)
	# Corner rivets on Timer Plaque
	for pt: Vector2 in [Vector2(584, 20), Vector2(696, 20)]:
		draw_rect(Rect2(pt.x - 2.0, pt.y - 2.0, 4.0, 4.0), BRONZE_LIGHT)

	# 4. Bottom-Corner Forged Super Meter Housings (classic SF/KOF layout — keeps upper arena 100% clean!)
	var m1 := Rect2(26, 672, 344, 24)
	var m2 := Rect2(910, 672, 344, 24)
	for rect: Rect2 in [m1, m2]:
		draw_rect(rect, IRON_DARK)
		draw_rect(rect, BRONZE, false, 2.0)
		draw_line(Vector2(rect.position.x + 2, rect.position.y + 2), Vector2(rect.end.x - 2, rect.position.y + 2), BRONZE_LIGHT, 1.0)
		# 4 crisp segment notches (25 / 50 / 75 / 100 — Rush Cancel = 1 bar, Ultimate = 4 bars!)
		for seg: float in [0.25, 0.5, 0.75]:
			var sx: float = rect.position.x + rect.size.x * seg
			draw_line(Vector2(sx, rect.position.y), Vector2(sx, rect.end.y), BRONZE_DARK, 2.0)

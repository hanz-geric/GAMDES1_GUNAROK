class_name VictoryFx
extends Control
## Handcrafted Editorial Arcade Victory Backdrop (Samurai Shodown / SF3 / Tekken 8):
## Matte charcoal-ink stage, muted architectural diagonal sash behind the champion bust,
## top & bottom cinema letterbox bars with razor-thin antique-bronze hairlines,
## crisp editorial structural rules, and quiet drifting ash/ember flecks (ZERO neon slop!).

const INK_BG := Color(0.06, 0.055, 0.065, 0.96)
const LETTERBOX := Color(0.03, 0.025, 0.035, 1.0)
const BRONZE := Color(0.79, 0.62, 0.30, 0.90)
const BRONZE_FAINT := Color(0.79, 0.62, 0.30, 0.32)
const CRIMSON := Color(0.76, 0.18, 0.15, 0.95)

var accent := Color(0.82, 0.64, 0.30)
var primary := Color(0.14, 0.12, 0.14)
var is_defeat := false
var _time := 0.0
var _motes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 404911
	for i in 24:
		_motes.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(40.0, 680.0),
			"vy": rng.randf_range(12.0, 38.0),
			"vx": rng.randf_range(8.0, 26.0),
			"phase": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(1.4, 3.0),
			"alpha": rng.randf_range(0.16, 0.45),
		})


func configure(hero_accent: Color, hero_primary: Color, defeat_mode: bool = false) -> void:
	accent = hero_accent.lerp(BRONZE, 0.45)
	primary = hero_primary.darkened(0.76)
	is_defeat = defeat_mode
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for m in _motes:
		var ny: float = float(m["y"]) - float(m["vy"]) * delta
		var nx: float = float(m["x"]) + (float(m["vx"]) + sin(_time * 1.4 + float(m["phase"])) * 10.0) * delta
		if ny < 36.0:
			ny = 684.0
		if nx > 1290.0:
			nx = -10.0
		m["x"] = nx
		m["y"] = ny
	queue_redraw()


func _draw() -> void:
	# 1. Full-bleed matte charcoal-ink canvas
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), INK_BG)

	# 2. Restrained angled architectural sash behind the left Hero Portrait
	var hero_stage := PackedVector2Array([
		Vector2(0, 38), Vector2(598, 38), Vector2(534, 682), Vector2(0, 682),
	])
	var stage_col := Color(0.12, 0.05, 0.06, 0.92) if is_defeat else Color(primary.r + 0.05, primary.g + 0.045, primary.b + 0.055, 0.92)
	draw_colored_polygon(hero_stage, stage_col)

	# Subtle dark geometric cross-band inside the Hero Stage for grounded depth
	var sash := PackedVector2Array([
		Vector2(0, 180), Vector2(576, 112), Vector2(560, 290), Vector2(0, 358),
	])
	draw_colored_polygon(sash, Color(0.03, 0.025, 0.035, 0.46))

	# Crisp diagonal forged-bronze architectural split line (zero neon bloom!)
	draw_line(Vector2(598, 38), Vector2(534, 682), BRONZE_FAINT, 1.5, true)
	draw_line(Vector2(586, 38), Vector2(522, 682), CRIMSON if is_defeat else BRONZE, 3.0, true)

	# 3. Clean editorial rule beneath the right-column display headline (x = 612..1228, y = 178)
	draw_line(Vector2(612, 178), Vector2(1228, 178), BRONZE_FAINT, 1.5)
	draw_rect(Rect2(612, 176, 78, 4), CRIMSON if is_defeat else BRONZE)

	# 4. Quiet drifting ash / ember flecks
	for m in _motes:
		var pos := Vector2(float(m["x"]), float(m["y"]))
		var sz := float(m["size"])
		var a := float(m["alpha"]) * (0.7 + 0.3 * sin(_time * 2.8 + float(m["phase"])))
		var col := Color(0.88, 0.38, 0.32, a) if is_defeat else Color(0.92, 0.84, 0.66, a)
		draw_rect(Rect2(pos.x, pos.y, sz, sz), col)

	# 5. Matte-black cinema letterbox framing (top & bottom 38px) + razor antique-bronze hairlines
	draw_rect(Rect2(0.0, 0.0, 1280.0, 38.0), LETTERBOX)
	draw_rect(Rect2(0.0, 682.0, 1280.0, 38.0), LETTERBOX)
	draw_line(Vector2(0.0, 38.0), Vector2(1280.0, 38.0), BRONZE_FAINT, 1.0)
	draw_line(Vector2(0.0, 682.0), Vector2(1280.0, 682.0), BRONZE_FAINT, 1.0)

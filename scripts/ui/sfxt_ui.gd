class_name SfxtUi
extends RefCounted
## Gunarok AAA Street Fighter x Tekken Visual Design System
## Palette: Forged Steel & Ember (Ink Black, Brushed Chrome, Molten Gold, Blood Crimson)
## Zero rounded SaaS boxes, zero thin neon outlines, zero flat left-stripe cards.

# --- Forged Steel & Ember Palette -------------------------------------------
const INK := Color(0.031, 0.031, 0.043, 1.0)           # #08080B Graphic-novel ink black
const INK_SOFT := Color(0.055, 0.058, 0.075, 0.94)
const STEEL_DARK := Color(0.088, 0.094, 0.118, 1.0)    # Dark forged gunmetal
const STEEL_MID := Color(0.165, 0.180, 0.215, 1.0)     # Brushed iron
const STEEL_LIGHT := Color(0.29, 0.32, 0.38, 1.0)      # Bevel iron
const CHROME_HI := Color(0.94, 0.96, 1.0, 1.0)         # Specular chrome edge
const CHROME_MID := Color(0.60, 0.64, 0.72, 1.0)       # Mid chrome
const CHROME_LO := Color(0.24, 0.27, 0.34, 1.0)        # Shadow steel
const BONE := Color(0.965, 0.945, 0.895, 1.0)          # Crisp alabaster ink-white
const BONE_DIM := Color(0.72, 0.70, 0.66, 1.0)         # Muted parchment meta
const GOLD_HI := Color(1.0, 0.94, 0.62, 1.0)           # Highlight gold
const GOLD := Color(0.95, 0.70, 0.18, 1.0)             # Molten amber gold (matches GUNAROK logo)
const GOLD_DEEP := Color(0.54, 0.30, 0.06, 1.0)        # Burnished bronze shadow
const CRIMSON_HI := Color(1.0, 0.42, 0.26, 1.0)        # Ember spark highlight
const CRIMSON := Color(0.86, 0.16, 0.15, 1.0)          # Blood crimson
const CRIMSON_DARK := Color(0.42, 0.05, 0.07, 1.0)     # Deep crimson shadow
const P1_BLUE := Color(0.95, 0.70, 0.18, 1.0)          # Forged Molten Gold (P1 — matches GUNAROK palette, zero random blue!)
const P1_BLUE_HI := Color(1.0, 0.92, 0.56, 1.0)
const P2_RED := Color(0.86, 0.16, 0.15, 1.0)           # Blood Crimson (P2)
const P2_RED_HI := Color(1.0, 0.44, 0.30, 1.0)

static var _font_display_black: FontVariation
static var _font_impact_tall: FontVariation
static var _font_callout_sharp: FontVariation
static var _font_header_bold: FontVariation
static var _font_meta_semi: FontVariation


# --- Gunarok Forged Fighting-Game Typography (Zero Inter / SaaS fonts!) -----

static func _load_font(path: String) -> Font:
	var f := load(path) as Font
	if f == null:
		f = load("res://assets/fonts/DejaVuSansCondensed-Bold.ttf") as Font
	return f


static func font_display() -> FontVariation:
	## Razor-sharp AAA fighting-game display font (Barlow Condensed Black Italic — Tekken 8 / SF6 punch!).
	if _font_display_black == null:
		_font_display_black = FontVariation.new()
		_font_display_black.base_font = _load_font("res://assets/fonts/BarlowCondensed-BlackItalic.ttf")
		_font_display_black.spacing_glyph = 1
	return _font_display_black


static func font_impact() -> FontVariation:
	## Heavyweight condensed italic impact font for VICTORY, DEFEAT, VS, GAME OVER.
	if _font_impact_tall == null:
		_font_impact_tall = FontVariation.new()
		_font_impact_tall.base_font = _load_font("res://assets/fonts/BarlowCondensed-BlackItalic.ttf")
		_font_impact_tall.variation_embolden = 0.08
		_font_impact_tall.spacing_glyph = 0
	return _font_impact_tall


static func font_callout() -> FontVariation:
	## Razor-sharp heavyweight fighting-game callout font for READY / SET! / FIGHT! / K.O. (ZERO sci-fi look!).
	if _font_callout_sharp == null:
		_font_callout_sharp = FontVariation.new()
		_font_callout_sharp.base_font = _load_font("res://assets/fonts/BarlowCondensed-BlackItalic.ttf")
		_font_callout_sharp.variation_embolden = 0.14
		_font_callout_sharp.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.08, 1.0), Vector2.ZERO)
		_font_callout_sharp.spacing_glyph = -2
	return _font_callout_sharp


static func font_condensed_impact() -> FontVariation:
	return font_impact()


static func font_header() -> FontVariation:
	## Crisp angular fighting-game header/row font (Chakra Petch Bold).
	if _font_header_bold == null:
		_font_header_bold = FontVariation.new()
		_font_header_bold.base_font = _load_font("res://assets/fonts/ChakraPetch-Bold.ttf")
		_font_header_bold.spacing_glyph = 1
	return _font_header_bold


static func font_meta() -> FontVariation:
	## Clean readable angular secondary font (Chakra Petch SemiBold).
	if _font_meta_semi == null:
		_font_meta_semi = FontVariation.new()
		_font_meta_semi.base_font = _load_font("res://assets/fonts/ChakraPetch-SemiBold.ttf")
		_font_meta_semi.spacing_glyph = 1
	return _font_meta_semi


static func style_label(
	lbl: Label,
	font: Font,
	size_px: int,
	color: Color = BONE,
	outline_px: int = 4,
	shadow_off: Vector2i = Vector2i(3, 4)
) -> void:
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", INK)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.add_theme_color_override("font_shadow_color", Color(0.01, 0.01, 0.02, 0.94))
	lbl.add_theme_constant_override("shadow_offset_x", shadow_off.x)
	lbl.add_theme_constant_override("shadow_offset_y", shadow_off.y)
	lbl.add_theme_constant_override("shadow_outline_size", maxi(1, outline_px / 2))


static func fit_text(lbl: Label, text: String, max_w: float, base_px: int, min_px: int) -> void:
	lbl.text = text
	var f: Font = lbl.get_theme_font("font")
	var sz := base_px
	if f != null:
		while sz > min_px and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
			sz -= 1
	lbl.add_theme_font_size_override("font_size", sz)


# --- Geometry Builders ------------------------------------------------------

static func skew_rect(x: float, y: float, w: float, h: float, slant: float = 14.0) -> PackedVector2Array:
	## Forward-leaning SFxT parallelogram (top shifts right by +slant relative to bottom-left).
	return PackedVector2Array([
		Vector2(x + slant, y),
		Vector2(x + w, y),
		Vector2(x + w - slant, y + h),
		Vector2(x, y + h),
	])


static func skew_rect_left_flush(x: float, y: float, w: float, h: float, slant: float = 14.0) -> PackedVector2Array:
	## Flush on left edge, angled blade-cut on the right edge.
	return PackedVector2Array([
		Vector2(x, y),
		Vector2(x + w, y),
		Vector2(x + w - slant, y + h),
		Vector2(x, y + h),
	])


static func skew_rect_right_flush(x: float, y: float, w: float, h: float, slant: float = 14.0) -> PackedVector2Array:
	## Angled blade-cut on left edge, flush on the right edge.
	return PackedVector2Array([
		Vector2(x + slant, y),
		Vector2(x + w, y),
		Vector2(x + w, y + h),
		Vector2(x, y + h),
	])


static func chamfer_rect(x: float, y: float, w: float, h: float, cut: float = 8.0) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x + cut, y),
		Vector2(x + w - cut, y),
		Vector2(x + w, y + cut),
		Vector2(x + w, y + h - cut),
		Vector2(x + w - cut, y + h),
		Vector2(x + cut, y + h),
		Vector2(x, y + h - cut),
		Vector2(x, y + cut),
	])


static func offset_poly(pts: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for i in pts.size():
		out[i] = pts[i] + delta
	return out


# --- High-Craft SFxT Drawing Primitives -------------------------------------

static func draw_poly_grad_v(ci: CanvasItem, pts: PackedVector2Array, top_col: Color, bot_col: Color) -> void:
	if pts.is_empty():
		return
	var min_y: float = pts[0].y
	var max_y: float = pts[0].y
	for p in pts:
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
	var span := maxf(max_y - min_y, 1.0)
	var cols := PackedColorArray()
	cols.resize(pts.size())
	for i in pts.size():
		cols[i] = top_col.lerp(bot_col, clampf((pts[i].y - min_y) / span, 0.0, 1.0))
	ci.draw_polygon(pts, cols)


static func draw_poly_outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float = 2.0) -> void:
	if pts.size() < 2:
		return
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, col, width, true)


static func draw_bevel_focus_bar(
	ci: CanvasItem,
	rect: Rect2,
	accent: Color,
	slant: float = 14.0,
	flash: float = 0.0,
	show_chevron: bool = true,
	anim_time: float = 0.0
) -> void:
	## Sleek AAA Obsidian-Steel & Crimson/Gold Animated Active Bar:
	## Deep matte smoked-obsidian core (NEVER muddy brown or flat yellow!),
	## razor crimson/gold leading energy blade, crisp brushed chrome top/bottom hairlines,
	## and a smooth traveling specular metallic sheen sweep!
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var poly := skew_rect_left_flush(x, y, w, h, slant)

	# 1. Crisp hard dark drop shadow
	ci.draw_colored_polygon(offset_poly(poly, Vector2(3.0, 4.0)), Color(0.0, 0.0, 0.0, 0.78))

	# 2. Sleek smoked-obsidian to brushed-charcoal horizontal fade (pure neutral steel — zero muddy brown!)
	var c_left := Color(0.09, 0.095, 0.115, 0.94).lerp(Color.WHITE, flash * 0.42)
	var c_right := Color(0.04, 0.042, 0.052, 0.78).lerp(accent, flash * 0.25)
	ci.draw_polygon(poly, PackedColorArray([c_left, c_right, c_right, c_left]))

	# 3. Animated traveling brushed-silver specular light sweep across the bar
	var sweep_t := fmod(anim_time * 0.55, 1.55) - 0.25
	if sweep_t > -0.15 and sweep_t < 1.10:
		var sx := x + clampf(sweep_t, 0.0, 1.0) * (w - slant)
		var sw := 58.0
		var s0 := clampf(sx - sw, x + 8.0, x + w - slant)
		var s1 := clampf(sx + sw, x + 8.0, x + w - slant)
		if s1 > s0 + 4.0:
			var sm := (s0 + s1) * 0.5
			var a_mid := 0.14 * sin(clampf(sweep_t, 0.0, 1.0) * PI)
			var c0 := Color(1.0, 0.98, 0.94, 0.0)
			var cm := Color(1.0, 0.98, 0.94, a_mid)
			ci.draw_polygon(
				PackedVector2Array([Vector2(s0 + slant * 0.4, y + 1.0), Vector2(sm + slant * 0.4, y + 1.0), Vector2(sm - slant * 0.4, y + h - 1.0), Vector2(s0 - slant * 0.4, y + h - 1.0)]),
				PackedColorArray([c0, cm, cm, c0])
			)
			ci.draw_polygon(
				PackedVector2Array([Vector2(sm + slant * 0.4, y + 1.0), Vector2(s1 + slant * 0.4, y + 1.0), Vector2(s1 - slant * 0.4, y + h - 1.0), Vector2(sm - slant * 0.4, y + h - 1.0)]),
				PackedColorArray([cm, c0, c0, cm])
			)

	# 4. Crisp blazing leading accent blade (pulsing gently)
	var pulse := 0.5 + 0.5 * sin(anim_time * 4.2)
	var blade_hi := accent.lerp(CHROME_HI, 0.35 + 0.22 * pulse)
	ci.draw_polygon(
		PackedVector2Array([Vector2(x, y), Vector2(x + 7.0, y), Vector2(x + 7.0, y + h), Vector2(x, y + h)]),
		PackedColorArray([blade_hi, blade_hi, accent.darkened(0.20), accent.darkened(0.20)])
	)
	# Subtle warm glow wash right behind the leading edge (never muddies text!)
	ci.draw_polygon(
		PackedVector2Array([Vector2(x + 7.0, y), Vector2(x + 78.0, y), Vector2(x + 68.0, y + h), Vector2(x + 7.0, y + h)]),
		PackedColorArray([Color(accent.r, accent.g, accent.b, 0.26), Color(accent.r, accent.g, accent.b, 0.0), Color(accent.r, accent.g, accent.b, 0.0), Color(accent.r, accent.g, accent.b, 0.18)])
	)

	if show_chevron:
		var cy := y + h * 0.5
		var shift := sin(anim_time * 5.0) * 1.6
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(x + 17.0 + shift, cy - 5.0), Vector2(x + 24.0 + shift, cy), Vector2(x + 17.0 + shift, cy + 5.0),
		]), blade_hi)

	# 5. Razor brushed-silver top & bottom border hairlines + angled right slash
	ci.draw_line(Vector2(x, y + 1.0), Vector2(x + w - 1.0, y + 1.0), Color(CHROME_HI.r, CHROME_HI.g, CHROME_HI.b, 0.62), 1.4, true)
	ci.draw_line(Vector2(x, y + h - 1.0), Vector2(x + w - slant - 1.0, y + h - 1.0), Color(accent.r, accent.g, accent.b, 0.78), 1.6, true)
	ci.draw_line(Vector2(x + w - 1.0, y), Vector2(x + w - slant - 1.0, y + h), Color(CHROME_HI.r, CHROME_HI.g, CHROME_HI.b, 0.42), 1.5, true)


static func draw_bevel_keycap(
	ci: CanvasItem,
	rect: Rect2,
	label_text: String,
	accent: Color,
	active: bool = false,
	capturing: bool = false,
	font_px: int = 13
) -> void:
	## Forged chamfered arcade/fightstick keycap (matches Gunarok steel & gold DNA!).
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var cut := minf(6.0, h * 0.22)
	var base := chamfer_rect(x, y + 2.5, w, h, cut)
	ci.draw_colored_polygon(base, INK)

	var top := chamfer_rect(x, y, w, h - 1.5, cut)
	var c_top: Color
	var c_bot: Color
	var rim: Color
	var txt_col: Color
	if capturing:
		c_top = CRIMSON_HI
		c_bot = CRIMSON_DARK
		rim = Color.WHITE
		txt_col = BONE
	elif active:
		c_top = accent.lerp(CHROME_HI, 0.32)
		c_bot = accent.darkened(0.32)
		rim = CHROME_HI
		txt_col = INK
	else:
		c_top = Color(0.16, 0.175, 0.22, 1.0)
		c_bot = Color(0.075, 0.082, 0.11, 1.0)
		rim = Color(0.56, 0.60, 0.70, 0.72)
		txt_col = BONE
	draw_poly_grad_v(ci, top, c_top, c_bot)
	draw_poly_outline(ci, top, rim, 1.6 if (active or capturing) else 1.2)
	ci.draw_line(Vector2(x + cut, y + 1.5), Vector2(x + w - cut, y + 1.5), Color(1.0, 1.0, 1.0, 0.50 if active else 0.24), 1.2, true)

	var f := font_header()
	var sz := f.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)
	var tx := x + (w - sz.x) * 0.5
	var ty := y + (h - 1.5 + float(font_px) * 0.72) * 0.5
	ci.draw_string(f, Vector2(tx, ty), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, txt_col)


static func draw_forged_blade(
	ci: CanvasItem,
	rect: Rect2,
	slant: float,
	accent: Color,
	active: bool = false,
	flash: float = 0.0,
	drop_block: Vector2 = Vector2(5.0, 6.0)
) -> void:
	## Signature SFxT forged-steel skewed blade with solid graphic ink drop-block,
	## chiseled accent fang, brushed metal bevel, and crisp chrome highlight.
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var poly := skew_rect(x, y, w, h, slant)

	# 1. Hard graphic-novel solid ink drop-block
	if drop_block != Vector2.ZERO:
		ci.draw_colored_polygon(offset_poly(poly, drop_block), Color(0.01, 0.01, 0.02, 0.92))

	# 2. Outer thick ink keyline shell
	var outer := skew_rect(x - 2.0, y - 2.0, w + 4.0, h + 4.0, slant)
	ci.draw_colored_polygon(outer, INK)

	# 3. Main brushed steel / lit core gradient
	var top_c := STEEL_MID.lerp(accent, 0.24) if active else STEEL_DARK.lightened(0.05)
	var bot_c := STEEL_DARK.lerp(accent.darkened(0.65), 0.22) if active else Color(0.052, 0.055, 0.072, 0.96)
	if flash > 0.0:
		top_c = top_c.lerp(BONE, flash * 0.72)
		bot_c = bot_c.lerp(GOLD_HI, flash * 0.55)
	draw_poly_grad_v(ci, poly, top_c, bot_c)

	# 4. Subtle diagonal hazard-steel micro-stripes inside active blade
	if active:
		var sx := x + 28.0
		while sx < x + w - 24.0:
			ci.draw_line(
				Vector2(sx + slant * 0.45, y + 3.0),
				Vector2(sx - slant * 0.35, y + h - 3.0),
				Color(1.0, 0.98, 0.90, 0.055), 3.0, true
			)
			sx += 22.0

	# 5. Bold leading accent fang (left angled wedge) + crisp twin secondary tick
	var fang_w := 14.0 if active else 7.0
	var fang := PackedVector2Array([
		Vector2(x + slant, y),
		Vector2(x + slant + fang_w, y),
		Vector2(x + fang_w, y + h),
		Vector2(x, y + h),
	])
	var fang_hi := accent.lerp(CHROME_HI, 0.42 if active else 0.15)
	draw_poly_grad_v(ci, fang, fang_hi, accent.darkened(0.35))

	if active:
		var tick := PackedVector2Array([
			Vector2(x + slant + fang_w + 4.0, y),
			Vector2(x + slant + fang_w + 8.0, y),
			Vector2(x + fang_w + 8.0, y + h),
			Vector2(x + fang_w + 4.0, y + h),
		])
		ci.draw_colored_polygon(tick, Color(CHROME_HI.r, CHROME_HI.g, CHROME_HI.b, 0.78))

	# 6. Top specular chrome bevel + bottom metallic trim
	var rim_col := accent.lerp(CHROME_HI, 0.35) if active else Color(CHROME_MID.r, CHROME_MID.g, CHROME_MID.b, 0.42)
	ci.draw_line(Vector2(x + slant + 1.0, y + 1.5), Vector2(x + w - 1.0, y + 1.5), rim_col, 2.2 if active else 1.2, true)
	ci.draw_line(Vector2(x + 1.0, y + h - 1.5), Vector2(x + w - slant - 1.0, y + h - 1.5), accent if active else Color(0.22, 0.24, 0.30, 0.55), 2.0 if active else 1.0, true)

	# 7. Trailing sharp chrome bevel slash on right edge
	if active:
		ci.draw_line(Vector2(x + w - 1.0, y), Vector2(x + w - slant - 1.0, y + h), CHROME_HI, 2.4, true)


static func draw_ink_slash_band(
	ci: CanvasItem,
	origin: Vector2,
	length: float,
	thickness: float,
	angle_rad: float,
	col: Color,
	seed_val: int = 7
) -> void:
	## Jagged SFxT sumi-ink brush slash polygon (tapered, energetic, razor-sharp).
	var dir := Vector2(cos(angle_rad), sin(angle_rad))
	var nrm := Vector2(-dir.y, dir.x)
	var half := thickness * 0.5
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	var steps := 10
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var env := sin(t * PI)
		var jag_a := sin(float(i * 17 + seed_val) * 1.9) * 0.28
		var jag_b := cos(float(i * 23 + seed_val) * 2.3) * 0.28
		var p := origin + dir * (t * length)
		top_pts.append(p + nrm * (half * env * (1.0 + jag_a)))
		bot_pts.append(p - nrm * (half * env * (1.0 + jag_b)))
	var poly := PackedVector2Array()
	for p in top_pts:
		poly.append(p)
	for i in range(bot_pts.size() - 1, -1, -1):
		poly.append(bot_pts[i])
	ci.draw_colored_polygon(poly, col)


static func draw_impact_starburst(
	ci: CanvasItem,
	center: Vector2,
	inner_r: float,
	outer_r: float,
	rays: int,
	col: Color,
	rot_rad: float = 0.0,
	seed_val: int = 13
) -> void:
	## High-impact manga/SFxT spiked burst behind K.O. / FIGHT! / VS emblems.
	var pts := PackedVector2Array()
	for i in range(rays * 2):
		var a := rot_rad + TAU * float(i) / float(rays * 2)
		var is_tip := (i % 2 == 0)
		var jitter := 1.0 + 0.24 * sin(float(i * 11 + seed_val) * 1.7)
		var r := (outer_r * jitter) if is_tip else (inner_r * (0.85 + 0.15 * cos(float(i * 7 + seed_val))))
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, col)


static func draw_speed_lines_radial(
	ci: CanvasItem,
	center: Vector2,
	min_r: float,
	max_r: float,
	count: int,
	col: Color,
	rot_offset: float = 0.0
) -> void:
	for i in count:
		var a := rot_offset + TAU * float(i) / float(count)
		var dir := Vector2(cos(a), sin(a))
		var nrm := Vector2(-dir.y, dir.x)
		var jitter := 0.80 + 0.35 * fmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		var r0 := min_r * (0.88 + 0.22 * absf(sin(float(i) * 3.1)))
		var r1 := max_r * jitter
		var w_end := 2.4 + 3.2 * absf(cos(float(i) * 5.7))
		var p0 := center + dir * r0
		var p1 := center + dir * r1 + nrm * w_end
		var p2 := center + dir * r1 - nrm * w_end
		ci.draw_colored_polygon(PackedVector2Array([p0, p1, p2]), col)


static func draw_halftone_fade_band(
	ci: CanvasItem,
	rect: Rect2,
	col: Color,
	spacing: float = 9.0,
	vertical_fade: bool = true,
	invert: bool = false
) -> void:
	## Crisp vector halftone dot-strip accent for headers, nameplates & dividers.
	var cols := int(rect.size.x / spacing)
	var rows := int(rect.size.y / spacing)
	for r in rows:
		var ty := (float(r) + 0.5) / maxf(float(rows), 1.0)
		for c in cols:
			var tx := (float(c) + 0.5) / maxf(float(cols), 1.0)
			var t := ty if vertical_fade else tx
			if invert:
				t = 1.0 - t
			var rad := spacing * 0.36 * clampf(t, 0.0, 1.0)
			if rad < 0.75:
				continue
			var stagger := (spacing * 0.5) if (r % 2 == 1) else 0.0
			var px := rect.position.x + float(c) * spacing + stagger
			var py := rect.position.y + float(r) * spacing + spacing * 0.5
			if px > rect.position.x + rect.size.x:
				continue
			ci.draw_circle(Vector2(px, py), rad, col)


static func draw_segmented_stat_bar(
	ci: CanvasItem,
	rect: Rect2,
	rating: int,
	max_rating: int,
	accent: Color,
	right_aligned: bool = false,
	slant: float = 6.0
) -> void:
	## Tekken 8 / SFxT angled 5-pip forged stat bar (PWR / RCH / SPD).
	var gap := 5.0
	var seg_w := (rect.size.x - gap * float(max_rating - 1)) / float(max_rating)
	var h := rect.size.y
	for idx in max_rating:
		var slot := (max_rating - 1 - idx) if right_aligned else idx
		var sx := rect.position.x + float(slot) * (seg_w + gap)
		var sy := rect.position.y
		var filled := idx < rating
		var poly := skew_rect(sx, sy, seg_w, h, slant)
		ci.draw_colored_polygon(offset_poly(poly, Vector2(2.0, 2.0)), INK)
		if filled:
			draw_poly_grad_v(ci, poly, accent.lerp(CHROME_HI, 0.38), accent.darkened(0.28))
			ci.draw_line(Vector2(sx + slant, sy + 1.0), Vector2(sx + seg_w, sy + 1.0), CHROME_HI, 1.4, true)
		else:
			ci.draw_colored_polygon(poly, Color(0.10, 0.11, 0.14, 0.88))
			draw_poly_outline(ci, poly, Color(0.32, 0.35, 0.42, 0.55), 1.0)


static func draw_arcade_keycap(
	ci: CanvasItem,
	rect: Rect2,
	label_text: String,
	accent: Color,
	lit: bool = false,
	font_px: int = 12
) -> void:
	## 3D-extruded physical arcade/keyboard keycap (zero flat rectangles!).
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	var slant := 5.0

	# Extruded base lip
	var base := skew_rect(x, y + 3.0, w, h, slant)
	ci.draw_colored_polygon(base, INK)
	# Top keycap surface
	var top := skew_rect(x, y, w, h - 2.0, slant)
	var c_top := accent.lerp(CHROME_HI, 0.45) if lit else Color(0.18, 0.20, 0.25, 1.0)
	var c_bot := accent.darkened(0.20) if lit else Color(0.09, 0.10, 0.13, 1.0)
	draw_poly_grad_v(ci, top, c_top, c_bot)
	draw_poly_outline(ci, top, accent if lit else Color(0.55, 0.58, 0.66, 0.72), 1.6 if lit else 1.2)
	ci.draw_line(Vector2(x + slant + 2.0, y + 1.5), Vector2(x + w - 2.0, y + 1.5), CHROME_HI if lit else Color(1, 1, 1, 0.32), 1.3, true)

	var f := font_header()
	var txt_col := INK if lit else BONE
	var sz := f.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_px)
	var tx := x + (w - sz.x) * 0.5
	var ty := y + (h - 2.0 + float(font_px) * 0.72) * 0.5
	ci.draw_string(f, Vector2(tx, ty), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, txt_col)


static func draw_dir_badge(ci: CanvasItem, center: Vector2, radius: float, dir_str: String) -> void:
	## Bold Street Fighter / Tekken directional arrow medallion (→ ← ↓ AIR).
	ci.draw_circle(center + Vector2(2.0, 2.0), radius, INK)
	ci.draw_circle(center, radius, STEEL_DARK)
	ci.draw_arc(center, radius, 0.0, TAU, 24, CHROME_MID, 1.8, true)
	var c := BONE
	if dir_str == "→":
		var pts := PackedVector2Array([
			center + Vector2(-radius * 0.45, -radius * 0.22),
			center + Vector2(radius * 0.05, -radius * 0.22),
			center + Vector2(radius * 0.05, -radius * 0.50),
			center + Vector2(radius * 0.56, 0.0),
			center + Vector2(radius * 0.05, radius * 0.50),
			center + Vector2(radius * 0.05, radius * 0.22),
			center + Vector2(-radius * 0.45, radius * 0.22),
		])
		ci.draw_colored_polygon(pts, c)
	elif dir_str == "←":
		var pts := PackedVector2Array([
			center + Vector2(radius * 0.45, -radius * 0.22),
			center + Vector2(-radius * 0.05, -radius * 0.22),
			center + Vector2(-radius * 0.05, -radius * 0.50),
			center + Vector2(-radius * 0.56, 0.0),
			center + Vector2(-radius * 0.05, radius * 0.50),
			center + Vector2(-radius * 0.05, radius * 0.22),
			center + Vector2(radius * 0.45, radius * 0.22),
		])
		ci.draw_colored_polygon(pts, c)
	elif dir_str == "↓":
		var pts := PackedVector2Array([
			center + Vector2(-radius * 0.22, -radius * 0.45),
			center + Vector2(radius * 0.22, -radius * 0.45),
			center + Vector2(radius * 0.22, radius * 0.05),
			center + Vector2(radius * 0.50, radius * 0.05),
			center + Vector2(0.0, radius * 0.56),
			center + Vector2(-radius * 0.50, radius * 0.05),
			center + Vector2(-radius * 0.22, radius * 0.05),
		])
		ci.draw_colored_polygon(pts, c)
	else:
		var f := font_header()
		var sz := f.get_string_size(dir_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		ci.draw_string(f, Vector2(center.x - sz.x * 0.5, center.y + 3.5), dir_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GOLD_HI)

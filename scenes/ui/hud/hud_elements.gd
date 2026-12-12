class_name HudElements
extends RefCounted
## Custom-drawn AAA fighting-game HUD micro-widgets & Kinetic Typography helpers:
## - RoundGem: faceted crimson-gold diamond round-win emblem
## - SkillPip: chamfered obsidian-and-gold tactical skill badge with countdown
## - ComboPlate: slanted crimson-and-gold fighting-game combo slash banner
## - kinetic_display / kinetic_name / studio_caps / apply_aaa_style / apply_metallic_sheen

const _TEXT_SHADER_CODE := """shader_type canvas_item;
uniform vec4 top_color : source_color = vec4(1.0, 0.97, 0.80, 1.0);
uniform vec4 mid_color : source_color = vec4(0.98, 0.78, 0.30, 1.0);
uniform vec4 bot_color : source_color = vec4(0.76, 0.44, 0.12, 1.0);
uniform float sheen_speed = 1.65;
uniform float sheen_strength = 0.55;
uniform float pulse_amount = 0.0;
uniform float text_height = 48.0;
uniform float y_offset = 0.0;
varying vec2 v_local_pos;
void vertex() {
	v_local_pos = VERTEX;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 base = tex * COLOR;
	if (base.a < 0.01) {
		discard;
	}
	float lum = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	float fill_mask = smoothstep(0.36, 0.62, lum);
	float gy = clamp((v_local_pos.y - y_offset) / max(text_height, 8.0), 0.0, 1.0);
	vec3 grad = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, 0.52, gy));
	grad = mix(grad, bot_color.rgb, smoothstep(0.48, 1.0, gy));
	float sweep_pos = mod(TIME * sheen_speed, 3.6) - 0.8;
	float diag = v_local_pos.x * 0.0022 - v_local_pos.y * 0.0018;
	float band = exp(-pow((diag - sweep_pos) * 5.6, 2.0));
	float pulse = 1.0 + sin(TIME * 7.0) * pulse_amount;
	vec3 lit = grad * pulse + vec3(1.0, 0.98, 0.92) * band * sheen_strength;
	COLOR = vec4(mix(base.rgb, lit, fill_mask), base.a);
}
"""

static var _font_display_res: Font
static var _font_name_res: Font
static var _font_caps_res: Font
static var _text_shader: Shader
static var _display_font: FontVariation
static var _name_font: FontVariation
static var _caps_font: FontVariation


static func _load_font_or_fallback(path: String) -> Font:
	var f := load(path) as Font
	if f == null:
		f = load("res://assets/fonts/DejaVuSansCondensed-Bold.ttf") as Font
	return f


static func _get_display_font() -> Font:
	if _font_display_res == null:
		_font_display_res = _load_font_or_fallback("res://assets/fonts/BarlowCondensed-BlackItalic.ttf")
	return _font_display_res


static func _get_name_font() -> Font:
	if _font_name_res == null:
		_font_name_res = _load_font_or_fallback("res://assets/fonts/ChakraPetch-Bold.ttf")
	return _font_name_res


static func _get_caps_font() -> Font:
	if _font_caps_res == null:
		_font_caps_res = _load_font_or_fallback("res://assets/fonts/ChakraPetch-SemiBold.ttf")
	return _font_caps_res


static func _get_text_shader() -> Shader:
	if _text_shader == null:
		_text_shader = Shader.new()
		_text_shader.code = _TEXT_SHADER_CODE
	return _text_shader


static func kinetic_display() -> FontVariation:
	if _display_font == null:
		_display_font = FontVariation.new()
		_display_font.base_font = _get_display_font()
		_display_font.variation_embolden = 0.08
		_display_font.spacing_glyph = 0
	return _display_font


static func kinetic_name() -> FontVariation:
	if _name_font == null:
		_name_font = FontVariation.new()
		_name_font.base_font = _get_name_font()
		_name_font.spacing_glyph = 1
	return _name_font


static func studio_caps() -> FontVariation:
	if _caps_font == null:
		_caps_font = FontVariation.new()
		_caps_font.base_font = _get_caps_font()
		_caps_font.spacing_glyph = 1
	return _caps_font


static func apply_aaa_style(
	label: Label,
	font_var: FontVariation,
	size_px: int,
	outline_px: int = 4,
	shadow_off: Vector2 = Vector2(2.0, 3.0)
) -> void:
	# Crisp Tekken 8 editorial typography: razor 2-3px ink keyline + hard shadow, zero bubbly outlines
	var clean_outline := mini(outline_px, maxi(1, int(round(float(size_px) * 0.07))))
	label.add_theme_font_override("font", font_var)
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.96))
	label.add_theme_constant_override("outline_size", clean_outline)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", clampi(int(shadow_off.x), -3, 3))
	label.add_theme_constant_override("shadow_offset_y", clampi(int(shadow_off.y), -3, 4))
	label.add_theme_constant_override("shadow_outline_size", 1)


## Shrinks a label's font (from base_size down to min_size) until `text` fits max_width, so long names such as
## "MIYAMOTO MUSASHI" are never trimmed with "..." or run into the next element.  Call it AFTER apply_aaa_style and
## every time the text changes (it always starts again from base_size, so a short name gets its full size back).
static func fit_label_text(label: Label, text: String, max_width: float, base_size: int, min_size: int) -> void:
	label.text = text
	var font: Font = label.get_theme_font("font")
	var size := base_size
	if font != null:
		while size > min_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
			size -= 1
	label.add_theme_font_size_override("font_size", size)


static func apply_metallic_sheen(
	label: Label,
	top_col: Color = Color(1.0, 0.96, 0.76),
	mid_col: Color = Color(0.95, 0.70, 0.18),
	bot_col: Color = Color(0.58, 0.32, 0.06),
	speed: float = 1.55,
	strength: float = 0.52,
	pulse: float = 0.0,
	height_px: float = 48.0,
	y_off: float = 0.0
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_text_shader()
	mat.set_shader_parameter(&"top_color", top_col)
	mat.set_shader_parameter(&"mid_color", mid_col)
	mat.set_shader_parameter(&"bot_color", bot_col)
	mat.set_shader_parameter(&"sheen_speed", speed)
	mat.set_shader_parameter(&"sheen_strength", strength)
	mat.set_shader_parameter(&"pulse_amount", pulse)
	mat.set_shader_parameter(&"text_height", height_px)
	mat.set_shader_parameter(&"y_offset", y_off)
	label.material = mat
	return mat


class RoundGem extends Control:
	var won := false
	var _time := 0.0
	var _pop := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(22.0, 20.0)
		pivot_offset = Vector2(11.0, 10.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_won(value: bool) -> void:
		if won != value:
			var newly := value and not won
			won = value
			if newly:
				_pop = 1.0
				scale = Vector2(1.55, 1.55)
				var tw := create_tween()
				tw.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			queue_redraw()

	func _process(delta: float) -> void:
		if won or _pop > 0.0:
			_time += delta
			_pop = maxf(0.0, _pop - delta * 2.8)
			queue_redraw()

	func _draw() -> void:
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		var rx := 9.0
		var ry := 8.5
		var outer := PackedVector2Array([
			Vector2(cx, cy - ry - 1.8), Vector2(cx + rx + 1.8, cy),
			Vector2(cx, cy + ry + 1.8), Vector2(cx - rx - 1.8, cy),
		])
		draw_colored_polygon(outer, Color(0.025, 0.025, 0.035, 0.98))

		var rim := PackedVector2Array([
			Vector2(cx, cy - ry), Vector2(cx + rx, cy),
			Vector2(cx, cy + ry), Vector2(cx - rx, cy),
		])
		var rim_hi := Color(1.0, 0.94, 0.62) if won else Color(0.54, 0.43, 0.22, 0.92)
		var rim_lo := Color(0.68, 0.42, 0.12) if won else Color(0.24, 0.18, 0.10, 0.92)
		draw_polygon(rim, PackedColorArray([rim_hi, rim_hi.lerp(rim_lo, 0.45), rim_lo, rim_hi.lerp(rim_lo, 0.45)]))

		var inner := PackedVector2Array([
			Vector2(cx, cy - ry + 2.6), Vector2(cx + rx - 2.6, cy),
			Vector2(cx, cy + ry - 2.6), Vector2(cx - rx + 2.6, cy),
		])
		if won:
			draw_polygon(inner, PackedColorArray([
				Color(1.0, 0.72, 0.34), Color(0.92, 0.24, 0.16),
				Color(0.54, 0.06, 0.08), Color(0.92, 0.24, 0.16),
			]))
			# Animated living specular facet glint + golden ring burst when newly won
			var glint_a := 0.55 + 0.35 * sin(_time * 4.5)
			var glint := PackedVector2Array([
				Vector2(cx, cy - ry + 3.2), Vector2(cx + 3.4, cy - 1.0),
				Vector2(cx, cy + 0.5), Vector2(cx - 3.4, cy - 1.0),
			])
			draw_colored_polygon(glint, Color(1.0, 0.96, 0.80, glint_a))
			if _pop > 0.0:
				draw_arc(Vector2(cx, cy), 9.0 + (1.0 - _pop) * 10.0, 0.0, TAU, 20, Color(1.0, 0.90, 0.42, _pop * 0.9), 2.2, true)
		else:
			draw_polygon(inner, PackedColorArray([
				Color(0.14, 0.15, 0.20, 0.96), Color(0.08, 0.09, 0.12, 0.96),
				Color(0.05, 0.055, 0.08, 0.96), Color(0.08, 0.09, 0.12, 0.96),
			]))


class SkillPip extends Control:
	var ready_state := true
	var is_burst := false
	var cd_ratio := 0.0       # 1.0 = full cooldown remaining -> drains smoothly DOWN to 0.0
	var meter_fill := 1.0     # Used by Burst when off CD to show charge toward 50% meter
	var label_node: Label
	var _flash := 0.0
	var _time := 0.0

	func _init(tag_text: String, pip_width: float = 52.0, burst_mode: bool = false) -> void:
		is_burst = burst_mode
		custom_minimum_size = Vector2(pip_width, 22.0)
		pivot_offset = Vector2(pip_width * 0.5, 11.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		label_node = Label.new()
		label_node.set_anchors_preset(Control.PRESET_FULL_RECT)
		label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(label_node, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
		label_node.text = tag_text
		add_child(label_node)

	func set_state(is_ready: bool, display_text: String) -> void:
		set_cooldown(is_ready, 0.0 if is_ready else 1.0, display_text, 1.0 if is_ready else 0.0)

	func set_cooldown(is_ready: bool, new_cd_ratio: float, display_text: String = "", new_meter_fill: float = 1.0) -> void:
		var clamped_cd := clampf(new_cd_ratio, 0.0, 1.0)
		var clamped_mf := clampf(new_meter_fill, 0.0, 1.0)
		var became_ready := is_ready and not ready_state
		var changed := (
			is_ready != ready_state
			or absf(clamped_cd - cd_ratio) > 0.002
			or absf(clamped_mf - meter_fill) > 0.004
			or (not display_text.is_empty() and label_node.text != display_text)
		)
		ready_state = is_ready
		cd_ratio = clamped_cd
		meter_fill = clamped_mf
		if not display_text.is_empty():
			label_node.text = display_text
		if is_ready:
			label_node.add_theme_color_override("font_color",
				Color(1.0, 0.96, 0.78) if is_burst else Color(0.98, 0.93, 0.78))
		elif cd_ratio > 0.002:
			label_node.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 0.92))
		else:
			label_node.add_theme_color_override("font_color", Color(0.68, 0.66, 0.70, 0.86))
		if became_ready:
			_flash = 1.0
			scale = Vector2(1.24, 1.24)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			changed = true
		if changed:
			queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 3.5)
			queue_redraw()
		elif ready_state:
			queue_redraw()

	func _chamfer_band(w: float, h: float, b: float, c: float, y0: float, y1: float) -> PackedVector2Array:
		var top_y := clampf(y0, b, h - b)
		var bot_y := clampf(y1, b, h - b)
		if bot_y <= top_y + 0.2:
			return PackedVector2Array()
		var c_top := c + 0.6
		var c_bot := h - c - 0.6
		var ys: Array[float] = [top_y]
		if c_top > top_y + 0.1 and c_top < bot_y - 0.1:
			ys.append(c_top)
		if c_bot > top_y + 0.1 and c_bot < bot_y - 0.1:
			ys.append(c_bot)
		ys.append(bot_y)
		var pts := PackedVector2Array()
		for y in ys:
			var inset := maxf(maxf(0.0, c_top - y), maxf(0.0, y - c_bot))
			pts.append(Vector2(w - b - inset, y))
		for idx in range(ys.size() - 1, -1, -1):
			var y: float = ys[idx]
			var inset := maxf(maxf(0.0, c_top - y), maxf(0.0, y - c_bot))
			pts.append(Vector2(b + inset, y))
		return pts

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := 4.5
		var outer := PackedVector2Array([
			Vector2(c, 0), Vector2(w - c, 0), Vector2(w, c), Vector2(w, h - c),
			Vector2(w - c, h), Vector2(c, h), Vector2(0, h - c), Vector2(0, c),
		])
		draw_colored_polygon(outer, Color(0.025, 0.025, 0.035, 0.96))

		var b := 1.8
		var inner := PackedVector2Array([
			Vector2(c + 0.6, b), Vector2(w - c - 0.6, b), Vector2(w - b, c + 0.6), Vector2(w - b, h - c - 0.6),
			Vector2(w - c - 0.6, h - b), Vector2(c + 0.6, h - b), Vector2(b, h - c - 0.6), Vector2(b, c + 0.6),
		])
		var loop := inner.duplicate()
		loop.append(inner[0])

		if ready_state:
			var hi_bg := Color(0.28, 0.22, 0.12, 0.96) if is_burst else Color(0.20, 0.18, 0.16, 0.95)
			var mid_bg := Color(0.18, 0.14, 0.10, 0.96) if is_burst else Color(0.14, 0.13, 0.14, 0.95)
			var lo_bg := Color(0.11, 0.09, 0.08, 0.96) if is_burst else Color(0.09, 0.09, 0.11, 0.95)
			draw_polygon(inner, PackedColorArray([
				hi_bg, hi_bg, mid_bg, lo_bg,
				lo_bg, lo_bg, mid_bg, hi_bg,
			]))
			var pulse := 0.5 + 0.5 * sin(_time * (4.2 if is_burst else 3.0))
			var rim_col := Color(1.0, 0.82, 0.28, 0.88 + 0.12 * pulse) if is_burst else Color(0.92, 0.70, 0.26, 0.82 + 0.18 * pulse)
			draw_polyline(loop, rim_col.lerp(Color.WHITE, _flash * 0.8), 1.65, true)
			draw_line(Vector2(c + 2.0, b + 1.0), Vector2(w - c - 2.0, b + 1.0), Color(1.0, 0.96, 0.78, 0.55 + 0.35 * pulse + _flash * 0.4), 1.2)
		elif cd_ratio > 0.002:
			# Going-down cooldown curtain: warm forged-bronze plate revealed from top as dark obsidian curtain drains DOWN!
			draw_colored_polygon(inner, Color(0.22, 0.17, 0.11, 0.94))
			var sweep_y := lerpf(h - b, b, cd_ratio)
			var curtain := _chamfer_band(w, h, b, c, sweep_y, h - b)
			if curtain.size() >= 3:
				draw_colored_polygon(curtain, Color(0.045, 0.04, 0.038, 0.95))
			# Molten forged-gold descending frontier hairline (zero blue!)
			var inset := maxf(maxf(0.0, (c + 0.6) - sweep_y), maxf(0.0, sweep_y - (h - c - 0.6)))
			var line_col := Color(1.0, 0.90, 0.48, 0.98) if is_burst else Color(0.98, 0.78, 0.30, 0.94)
			draw_line(Vector2(b + inset + 0.5, sweep_y), Vector2(w - b - inset - 0.5, sweep_y), line_col, 1.6, true)
			draw_polyline(loop, Color(0.56, 0.44, 0.24, 0.86), 1.25, true)
		else:
			# Off-CD Burst waiting on 50% Super Meter: sleek rising golden meter-charge fill!
			draw_colored_polygon(inner, Color(0.055, 0.06, 0.08, 0.92))
			if is_burst and meter_fill > 0.01:
				var fill_top := lerpf(h - b, b, meter_fill)
				var fill_poly := _chamfer_band(w, h, b, c, fill_top, h - b)
				if fill_poly.size() >= 3:
					draw_colored_polygon(fill_poly, Color(0.42, 0.31, 0.10, 0.82))
				var inset := maxf(maxf(0.0, (c + 0.6) - fill_top), maxf(0.0, fill_top - (h - c - 0.6)))
				draw_line(Vector2(b + inset + 0.5, fill_top), Vector2(w - b - inset - 0.5, fill_top), Color(0.96, 0.78, 0.30, 0.78), 1.3, true)
			draw_polyline(loop, Color(0.36, 0.34, 0.38, 0.78), 1.2, true)


class ComboPlate extends Control:
	## Slick Street Fighter / Guilty Gear open arcade combo typography (ZERO AI box!)
	var is_right := false
	var tier_color := SfxtUi.GOLD
	var combo_val := 0
	var _time := 0.0
	var _hit_t := 0.0
	var num_label: Label
	var hits_label: Label
	var sub_label: Label

	func _init(right_aligned: bool) -> void:
		is_right = right_aligned
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(300.0, 96.0)
		pivot_offset = Vector2(292.0 if right_aligned else 8.0, 48.0)

		num_label = Label.new()
		num_label.offset_left = 4.0
		num_label.offset_right = 204.0
		num_label.offset_top = 0.0
		num_label.offset_bottom = 64.0
		num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right_aligned else HORIZONTAL_ALIGNMENT_LEFT
		num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(num_label, SfxtUi.font_callout(), 56, Color.WHITE, 8, Vector2i(3, 4))
		HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.4, 0.72, 0.05, 56.0, 2.0)
		add_child(num_label)

		hits_label = Label.new()
		hits_label.text = "HITS"
		hits_label.offset_top = 24.0
		hits_label.offset_bottom = 56.0
		hits_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(hits_label, SfxtUi.font_display(), 21, SfxtUi.BONE, 5, Vector2i(2, 3))
		add_child(hits_label)

		sub_label = Label.new()
		sub_label.offset_left = 6.0
		sub_label.offset_right = 290.0
		sub_label.offset_top = 68.0
		sub_label.offset_bottom = 92.0
		sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right_aligned else HORIZONTAL_ALIGNMENT_LEFT
		sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(sub_label, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
		add_child(sub_label)

	func _process(delta: float) -> void:
		if not visible:
			return
		_time += delta
		_hit_t = minf(1.0, _hit_t + delta * 5.0)
		if combo_val >= 5:
			num_label.position.y = sin(_time * 48.0) * (1.8 if combo_val >= 7 else 0.9)
		else:
			num_label.position.y = 0.0
		queue_redraw()

	func set_combo(count: int, total_dmg: float = 0.0, scale_pct: int = 100) -> void:
		combo_val = count
		_hit_t = 0.0
		var num_str := str(count)
		num_label.text = num_str
		var f := SfxtUi.font_callout()
		var nw := f.get_string_size(num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x
		if is_right:
			hits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hits_label.offset_left = 206.0; hits_label.offset_right = 288.0
			num_label.offset_left = 4.0; num_label.offset_right = 208.0
		else:
			num_label.offset_left = 6.0; num_label.offset_right = maxf(70.0, nw + 22.0)
			hits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			hits_label.offset_left = nw + 18.0; hits_label.offset_right = 290.0

		var tier_txt := "CHAIN"
		if count >= 6:
			tier_txt = "GODLIKE COMBO"
			tier_color = SfxtUi.CRIMSON_HI
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 2.8, 0.80, 0.08, 56.0, 2.0)
		elif count >= 4:
			tier_txt = "SUPER COMBO"
			tier_color = SfxtUi.GOLD_HI
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.GOLD_HI, Color(0.84, 0.32, 0.06), 2.5, 0.74, 0.05, 56.0, 2.0)
		elif count >= 3:
			tier_txt = "GREAT COMBO"
			tier_color = SfxtUi.GOLD
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.2, 0.65, 0.03, 56.0, 2.0)
		else:
			tier_color = SfxtUi.CHROME_HI
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.CHROME_HI, SfxtUi.CHROME_MID, 1.8, 0.55, 0.0, 56.0, 2.0)
		var sub_txt := ("%s  •  %d DMG (%d%%)" % [tier_txt, roundi(total_dmg), scale_pct]) if total_dmg > 0.5 else tier_txt
		SfxtUi.fit_text(sub_label, sub_txt, 280.0, 13, 10)
		sub_label.add_theme_color_override("font_color", tier_color)
		queue_redraw()

	func _draw() -> void:
		# ZERO box! Just a razor-sharp animated tapered metallic slash needle beneath the giant combo digits!
		var w := size.x
		var p := ease(_hit_t, 0.22)
		var reach := 196.0 * p
		var sy := 64.0
		var hi := tier_color.lerp(Color.WHITE, 0.35)
		if is_right:
			var spear := PackedVector2Array([
				Vector2(w, sy - 2.2), Vector2(w - reach, sy),
				Vector2(w, sy + 2.2),
			])
			draw_polygon(spear, PackedColorArray([hi, Color(tier_color.r, tier_color.g, tier_color.b, 0.0), tier_color]))
			draw_line(Vector2(w, sy - 2.6), Vector2(w - reach * 0.65, sy - 1.2), Color(1.0, 1.0, 1.0, 0.70), 1.2, true)
		else:
			var spear := PackedVector2Array([
				Vector2(0.0, sy - 2.2), Vector2(reach, sy),
				Vector2(0.0, sy + 2.2),
			])
			draw_polygon(spear, PackedColorArray([hi, Color(tier_color.r, tier_color.g, tier_color.b, 0.0), tier_color]))
			draw_line(Vector2(0.0, sy - 2.6), Vector2(reach * 0.65, sy - 1.2), Color(1.0, 1.0, 1.0, 0.70), 1.2, true)
		# Crisp fleeting diagonal slash flash right as each new hit lands
		if _hit_t < 0.45:
			var fa := (1.0 - _hit_t / 0.45) * 0.80
			var sx := (w - 40.0) if is_right else 36.0
			draw_line(Vector2(sx - 28.0, 54.0), Vector2(sx + 38.0, 10.0), Color(1.0, 0.98, 0.90, fa), 2.8, true)


class GuardGauge extends Control:
	## Forged-steel slanted 4-segment Guard Gauge with heraldic Shield Crest,
	## delayed damage trail, dynamic sapphire/amber/crimson states, and low-guard alert pulse.
	var is_right: bool = false
	var ratio: float = 1.0
	var trail_ratio: float = 1.0
	var _hit_flash: float = 0.0
	var _trail_hold: float = 0.0
	var _time: float = 0.0
	var _shake: float = 0.0

	func _init(right_aligned: bool) -> void:
		is_right = right_aligned
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(280.0, 11.0)

	func set_guard(value: float, max_value: float, instant: bool = false) -> void:
		var next_ratio := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
		var took_chip := next_ratio < ratio - 0.004
		if instant or next_ratio >= ratio:
			trail_ratio = maxf(trail_ratio, next_ratio) if not instant else next_ratio
			if next_ratio >= trail_ratio:
				trail_ratio = next_ratio
			if instant:
				_hit_flash = 0.0
				_shake = 0.0
				_trail_hold = 0.0
		elif took_chip:
			_hit_flash = 1.0
			_shake = 1.0
			_trail_hold = 0.16
		ratio = next_ratio
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		var dirty := false
		if _hit_flash > 0.0:
			_hit_flash = maxf(0.0, _hit_flash - delta * 4.2)
			dirty = true
		if _shake > 0.0:
			_shake = maxf(0.0, _shake - delta * 6.5)
			dirty = true
		if _trail_hold > 0.0:
			_trail_hold = maxf(0.0, _trail_hold - delta)
			dirty = true
		elif trail_ratio > ratio:
			trail_ratio = maxf(ratio, trail_ratio - delta * 1.45)
			dirty = true
		if ratio <= 0.28 and ratio > 0.0:
			dirty = true
		if dirty:
			queue_redraw()

	func _skew_quad(x0: float, x1: float, y0: float, y1: float, skew: float) -> PackedVector2Array:
		if is_right:
			return PackedVector2Array([
				Vector2(x0, y0), Vector2(x1, y0),
				Vector2(x1 + skew, y1), Vector2(x0 + skew, y1),
			])
		return PackedVector2Array([
			Vector2(x0 + skew, y0), Vector2(x1 + skew, y0),
			Vector2(x1, y1), Vector2(x0, y1),
		])

	func _draw_shield_crest(cx: float, cy: float, core_hi: Color, core_lo: Color, rim_col: Color) -> void:
		var outer := PackedVector2Array([
			Vector2(cx, cy - 6.0),
			Vector2(cx + 5.6, cy - 3.8),
			Vector2(cx + 4.9, cy + 1.2),
			Vector2(cx, cy + 6.0),
			Vector2(cx - 4.9, cy + 1.2),
			Vector2(cx - 5.6, cy - 3.8),
		])
		draw_colored_polygon(outer, Color(0.025, 0.028, 0.045, 0.98))
		var inner := PackedVector2Array([
			Vector2(cx, cy - 4.4),
			Vector2(cx + 4.1, cy - 2.7),
			Vector2(cx + 3.5, cy + 0.9),
			Vector2(cx, cy + 4.3),
			Vector2(cx - 3.5, cy + 0.9),
			Vector2(cx - 4.1, cy - 2.7),
		])
		draw_polygon(inner, PackedColorArray([
			core_hi, core_hi.lerp(core_lo, 0.35),
			core_lo, core_lo.darkened(0.25),
			core_lo, core_hi.lerp(core_lo, 0.35),
		]))
		var gloss := PackedVector2Array([
			Vector2(cx, cy - 3.7),
			Vector2(cx + 2.8, cy - 2.2),
			Vector2(cx, cy - 0.6),
			Vector2(cx - 2.8, cy - 2.2),
		])
		draw_colored_polygon(gloss, Color(1.0, 1.0, 1.0, 0.42 + _hit_flash * 0.45))
		var loop := outer.duplicate()
		loop.append(outer[0])
		draw_polyline(loop, rim_col, 1.25, true)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var jitter_x := 0.0
		var jitter_y := 0.0
		if _shake > 0.0:
			jitter_x = sin(_time * 84.0) * _shake * 1.8
			jitter_y = cos(_time * 68.0) * _shake * 1.0
		elif ratio <= 0.28 and ratio > 0.0:
			jitter_x = sin(_time * 42.0) * 0.65

		var is_danger := ratio <= 0.28
		var is_warn := (not is_danger) and ratio <= 0.55
		var danger_pulse := 0.5 + 0.5 * sin(_time * 11.0)

		var fill_top := Color(0.56, 0.94, 1.0, 0.98)
		var fill_bot := Color(0.12, 0.44, 0.78, 0.98)
		var rim_col := Color(0.76, 0.84, 0.92, 0.92)
		if is_danger:
			fill_top = Color(1.0, 0.46, 0.34, 0.98).lerp(Color(1.0, 0.90, 0.76, 1.0), danger_pulse * 0.38)
			fill_bot = Color(0.62, 0.06, 0.08, 0.98)
			rim_col = Color(1.0, 0.36, 0.24, 0.96).lerp(Color(1.0, 0.88, 0.52, 1.0), danger_pulse * 0.45)
		elif is_warn:
			fill_top = Color(1.0, 0.88, 0.44, 0.98)
			fill_bot = Color(0.76, 0.34, 0.06, 0.98)
			rim_col = Color(0.96, 0.76, 0.34, 0.94)

		fill_top = fill_top.lerp(Color.WHITE, _hit_flash * 0.75)
		fill_bot = fill_bot.lerp(Color(0.86, 0.96, 1.0), _hit_flash * 0.55)
		rim_col = rim_col.lerp(Color.WHITE, _hit_flash * 0.65)

		var skew := 4.5
		var bar_y0 := 1.5 + jitter_y
		var bar_y1 := h - 1.5 + jitter_y
		var bar_x0 := (15.0 if not is_right else 6.0) + jitter_x
		var bar_x1 := ((w - 6.0) if not is_right else (w - 15.0)) + jitter_x
		var bar_w := maxf(bar_x1 - bar_x0, 10.0)

		# 1) Outer obsidian drop shadow & forged frame
		var outer := _skew_quad(bar_x0 - 2.0, bar_x1 + 2.0, bar_y0 - 2.0, bar_y1 + 2.0, skew)
		draw_colored_polygon(outer, Color(0.02, 0.024, 0.04, 0.96))

		# 2) Inner recessed steel trough
		var trough := _skew_quad(bar_x0, bar_x1, bar_y0, bar_y1, skew)
		draw_polygon(trough, PackedColorArray([
			Color(0.06, 0.075, 0.11, 0.96), Color(0.06, 0.075, 0.11, 0.96),
			Color(0.11, 0.13, 0.19, 0.96), Color(0.11, 0.13, 0.19, 0.96),
		]))

		# 3) Delayed guard-damage trail
		if trail_ratio > ratio + 0.004:
			var tx0 := (bar_x1 - bar_w * trail_ratio) if is_right else bar_x0
			var tx1 := bar_x1 if is_right else (bar_x0 + bar_w * trail_ratio)
			var trail_poly := _skew_quad(tx0, tx1, bar_y0, bar_y1, skew)
			draw_colored_polygon(trail_poly, Color(1.0, 0.92, 0.72, 0.76))

		# 4) Active liquid-metal Guard Fill
		if ratio > 0.004:
			var fx0 := (bar_x1 - bar_w * ratio) if is_right else bar_x0
			var fx1 := bar_x1 if is_right else (bar_x0 + bar_w * ratio)
			var fill_poly := _skew_quad(fx0, fx1, bar_y0, bar_y1, skew)
			draw_polygon(fill_poly, PackedColorArray([fill_top, fill_top, fill_bot, fill_bot]))
			# Upper specular chrome gleam along the active fill
			var top_a := fx0 + (0.0 if is_right else skew)
			var top_b := fx1 + (0.0 if is_right else skew)
			draw_line(
				Vector2(top_a + 1.5, bar_y0 + 1.6),
				Vector2(top_b - 1.5, bar_y0 + 1.6),
				Color(1.0, 1.0, 1.0, 0.56 + _hit_flash * 0.35),
				1.3, true
			)

		# 5) 4-segment etched dark tick notches (25%, 50%, 75%)
		for seg in [0.25, 0.50, 0.75]:
			var sx := bar_x0 + bar_w * float(seg)
			var top_x := sx if is_right else (sx + skew)
			var bot_x := (sx + skew) if is_right else sx
			draw_line(Vector2(top_x, bar_y0), Vector2(bot_x, bar_y1), Color(0.02, 0.025, 0.04, 0.88), 1.6, true)

		# 6) Metallic outer bezel outline
		var frame := _skew_quad(bar_x0 - 1.0, bar_x1 + 1.0, bar_y0 - 1.0, bar_y1 + 1.0, skew)
		var frame_loop := frame.duplicate()
		frame_loop.append(frame[0])
		draw_polyline(frame_loop, rim_col, 1.35, true)

		# 7) Heraldic Shield Crest anchored at the outer edge
		var shield_cx := ((w - 8.0) if is_right else 8.0) + jitter_x
		var shield_cy := h * 0.5 + jitter_y
		var crest_hi := fill_top if ratio > 0.004 else Color(0.32, 0.34, 0.40)
		var crest_lo := fill_bot if ratio > 0.004 else Color(0.12, 0.13, 0.17)
		_draw_shield_crest(shield_cx, shield_cy, crest_hi, crest_lo, rim_col)


class PassiveEmblem extends Control:
	## Open diegetic AAA fighting-game passive gauge (ZERO bulky card box!):
	## Sculpted champion crest + kinetic title + slanted metallic gem/blade track directly above Skill Pips.
	## Always visible in a refined dormant steel state for passive-tracked champions, igniting in full color when active!
	var is_right: bool = false
	var champ_id: StringName = &""
	var title_text: String = ""
	var accent_hi: Color = Color(1.0, 0.88, 0.42)
	var accent_lo: Color = Color(0.68, 0.36, 0.08)
	var stacks: int = 0
	var max_stacks: int = 0
	var timer_ratio: float = 0.0
	var is_active: bool = false
	var secondary_glow: bool = false
	var _proc_flash: float = 0.0
	var _prev_stacks: int = 0
	var _was_active: bool = false
	var _time: float = 0.0
	var _title_lbl: Label

	func _init(right_aligned: bool) -> void:
		is_right = right_aligned
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(210.0, 26.0)
		size = Vector2(210.0, 26.0)
		pivot_offset = Vector2(204.0 if right_aligned else 6.0, 13.0)
		visible = false

		_title_lbl = Label.new()
		_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_lbl.offset_top = -1.0
		_title_lbl.offset_bottom = 15.0
		if right_aligned:
			_title_lbl.offset_left = 4.0
			_title_lbl.offset_right = 176.0
			_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		else:
			_title_lbl.offset_left = 34.0
			_title_lbl.offset_right = 206.0
			_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		HudElements.apply_aaa_style(_title_lbl, HudElements.kinetic_name(), 12, 4, Vector2(1, 2))
		add_child(_title_lbl)

	func configure_stacks(cid: StringName, label_txt: String, cur_stacks: int, total_stacks: int, hi: Color, lo: Color, extra_glow: bool = false) -> void:
		var cid_changed := (champ_id != cid)
		if cid_changed:
			_prev_stacks = cur_stacks
			_proc_flash = 0.0
		var triggered_fourth := (not cid_changed and _prev_stacks >= total_stacks - 1 and cur_stacks == 0)
		var gained_stack := (not cid_changed and cur_stacks > _prev_stacks)
		var changed := (
			cid_changed
			or title_text != label_txt
			or stacks != cur_stacks
			or max_stacks != total_stacks
			or secondary_glow != extra_glow
			or not visible
		)
		champ_id = cid
		title_text = label_txt
		stacks = clampi(cur_stacks, 0, total_stacks)
		max_stacks = total_stacks
		timer_ratio = 0.0
		accent_hi = hi
		accent_lo = lo
		secondary_glow = extra_glow
		is_active = (stacks >= total_stacks - 1) or extra_glow or (_proc_flash > 0.0)
		visible = true
		_prev_stacks = cur_stacks

		var primed := (stacks == total_stacks - 1) or (_proc_flash > 0.0)
		_title_lbl.text = (label_txt + "  ★") if primed else label_txt
		_title_lbl.add_theme_color_override("font_color",
			Color(1.0, 0.94, 0.56) if (primed or extra_glow) else hi.lerp(Color(0.95, 0.93, 0.88), 0.45))

		if triggered_fourth:
			_proc_flash = 1.0
			scale = Vector2(1.16, 1.16)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			changed = true
		elif gained_stack:
			scale = Vector2(1.06, 1.06)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			changed = true
		if changed:
			queue_redraw()

	func configure_timer(cid: StringName, idle_txt: String, active_txt: String, ratio_left: float, active_flag: bool, hi: Color, lo: Color) -> void:
		var cid_changed := (champ_id != cid)
		var clamped := clampf(ratio_left, 0.0, 1.0)
		var label_txt := active_txt if active_flag else idle_txt
		var became_active := active_flag and not _was_active and not cid_changed
		var changed := (
			cid_changed
			or title_text != label_txt
			or max_stacks != 0
			or absf(timer_ratio - clamped) > 0.004
			or is_active != active_flag
			or not visible
		)
		champ_id = cid
		title_text = label_txt
		max_stacks = 0
		stacks = 0
		timer_ratio = clamped
		accent_hi = hi
		accent_lo = lo
		is_active = active_flag
		secondary_glow = false
		visible = true
		_was_active = active_flag

		_title_lbl.text = label_txt
		if active_flag:
			_title_lbl.add_theme_color_override("font_color", hi.lerp(Color.WHITE, 0.35))
		else:
			_title_lbl.add_theme_color_override("font_color", Color(0.76, 0.75, 0.72, 0.84))
		if became_active:
			_proc_flash = 0.90
			scale = Vector2(1.14, 1.14)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			changed = true
		if changed:
			queue_redraw()

	func hide_emblem() -> void:
		if visible or _was_active:
			visible = false
			is_active = false
			_was_active = false
			_proc_flash = 0.0
			champ_id = &""

	func _process(delta: float) -> void:
		if not visible:
			return
		_time += delta
		var dirty := false
		if _proc_flash > 0.0:
			_proc_flash = maxf(0.0, _proc_flash - delta * 1.85)
			dirty = true
		if is_active or (max_stacks > 0 and stacks >= max_stacks - 1):
			dirty = true
		if dirty:
			queue_redraw()

	func _draw_champion_crest(cx: float, cy: float, hi: Color, lo: Color, lit: bool, pulse: float) -> void:
		# Open sculpted heraldic crest pin with heavy obsidian drop-outline (NO boxy card around it!)
		var cr := 11.5
		var crest_hi := hi.lerp(Color.WHITE, _proc_flash * 0.75 + (pulse * 0.25 if lit else 0.0)) if lit else hi.lerp(Color(0.54, 0.54, 0.58), 0.55)
		var crest_lo := lo if lit else Color(0.18, 0.18, 0.22)
		var rim_col := Color(1.0, 0.92, 0.52, 0.98) if (lit or _proc_flash > 0.0) else Color(0.62, 0.58, 0.50, 0.72)

		# Expanding golden shock-ring on activation / 4th hit!
		if _proc_flash > 0.0:
			draw_arc(Vector2(cx, cy), cr + (1.0 - _proc_flash) * 14.0, 0.0, TAU, 24, Color(1.0, 0.92, 0.48, _proc_flash * 0.90), 2.2, true)

		# Sculpted diamond-shield crest backing (deep obsidian keyline + metallic inlay)
		var outer := PackedVector2Array([
			Vector2(cx, cy - cr),
			Vector2(cx + cr * 0.92, cy - cr * 0.42),
			Vector2(cx + cr * 0.78, cy + cr * 0.45),
			Vector2(cx, cy + cr),
			Vector2(cx - cr * 0.78, cy + cr * 0.45),
			Vector2(cx - cr * 0.92, cy - cr * 0.42),
		])
		draw_colored_polygon(outer, Color(0.02, 0.02, 0.03, 0.96))
		var inner := PackedVector2Array([
			Vector2(cx, cy - cr * 0.78),
			Vector2(cx + cr * 0.72, cy - cr * 0.30),
			Vector2(cx + cr * 0.60, cy + cr * 0.34),
			Vector2(cx, cy + cr * 0.78),
			Vector2(cx - cr * 0.60, cy + cr * 0.34),
			Vector2(cx - cr * 0.72, cy - cr * 0.30),
		])
		draw_polygon(inner, PackedColorArray([
			crest_lo.darkened(0.25), crest_lo.darkened(0.35),
			Color(0.05, 0.05, 0.07, 0.95), Color(0.03, 0.03, 0.05, 0.96),
			Color(0.05, 0.05, 0.07, 0.95), crest_lo.darkened(0.35),
		]))
		var rim := outer.duplicate()
		rim.append(outer[0])
		draw_polyline(rim, rim_col, 1.45, true)

		var glyph_col := crest_hi.lerp(Color.WHITE, 0.30 + _proc_flash * 0.70) if lit else crest_hi
		match champ_id:
			&"julius_caesar":
				# Roman Golden Laurel Wreath + Imperial Star!
				draw_arc(Vector2(cx, cy + 0.4), 6.2, PI * 0.68, PI * 1.38, 10, Color(1.0, 0.84, 0.32, 0.95 if lit else 0.75), 1.8, true)
				draw_arc(Vector2(cx, cy + 0.4), 6.2, -PI * 0.38, PI * 0.32, 10, Color(1.0, 0.84, 0.32, 0.95 if lit else 0.75), 1.8, true)
				var star := PackedVector2Array([
					Vector2(cx, cy - 5.0), Vector2(cx + 1.8, cy - 1.5),
					Vector2(cx + 4.6, cy), Vector2(cx + 1.8, cy + 1.5),
					Vector2(cx, cy + 5.0), Vector2(cx - 1.8, cy + 1.5),
					Vector2(cx - 4.6, cy), Vector2(cx - 1.8, cy - 1.5),
				])
				draw_colored_polygon(star, glyph_col)
			&"ragnar":
				# Viking Twin-Blade Berserker Axe
				draw_line(Vector2(cx, cy - 6.6), Vector2(cx, cy + 6.8), Color(0.86, 0.78, 0.68), 1.8, true)
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx - 1.0, cy - 3.8), Vector2(cx - 6.0, cy - 5.4),
					Vector2(cx - 6.4, cy + 1.0), Vector2(cx - 1.0, cy + 0.4),
				]), glyph_col)
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx + 1.0, cy - 3.8), Vector2(cx + 6.0, cy - 5.4),
					Vector2(cx + 6.4, cy + 1.0), Vector2(cx + 1.0, cy + 0.4),
				]), glyph_col)
			&"leonidas":
				# Spartan Bronze Lambda (Λ) Shield
				draw_arc(Vector2(cx, cy), 6.6, 0.0, TAU, 18, Color(1.0, 0.82, 0.34, 0.96 if lit else 0.68), 1.5, true)
				draw_polyline(PackedVector2Array([
					Vector2(cx - 4.2, cy + 4.4), Vector2(cx, cy - 4.8), Vector2(cx + 4.2, cy + 4.4),
				]), glyph_col, 2.3, true)
			&"joan_of_arc":
				# Orleans Holy Cross & Radiant Crown
				draw_line(Vector2(cx, cy - 6.4), Vector2(cx, cy + 6.4), glyph_col, 2.1, true)
				draw_line(Vector2(cx - 5.0, cy - 1.2), Vector2(cx + 5.0, cy - 1.2), glyph_col, 2.1, true)
				draw_circle(Vector2(cx, cy - 1.2), 2.0, Color(1.0, 0.96, 0.78, 1.0 if lit else 0.75))
			&"sun_tzu":
				# Art of War Jade War-Fan
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx, cy + 5.0), Vector2(cx - 6.6, cy - 1.4),
					Vector2(cx - 3.4, cy - 5.2), Vector2(cx, cy - 6.2),
					Vector2(cx + 3.4, cy - 5.2), Vector2(cx + 6.6, cy - 1.4),
				]), Color(glyph_col.r, glyph_col.g, glyph_col.b, 0.92))
				draw_line(Vector2(cx, cy + 5.0), Vector2(cx - 3.2, cy - 4.6), Color(0.04, 0.10, 0.08, 0.85), 1.1, true)
				draw_line(Vector2(cx, cy + 5.0), Vector2(cx, cy - 5.6), Color(0.04, 0.10, 0.08, 0.85), 1.1, true)
				draw_line(Vector2(cx, cy + 5.0), Vector2(cx + 3.2, cy - 4.6), Color(0.04, 0.10, 0.08, 0.85), 1.1, true)
			&"susanoo":
				# Storm Lightning Bolt
				draw_colored_polygon(PackedVector2Array([
					Vector2(cx + 1.8, cy - 6.6), Vector2(cx - 4.2, cy + 0.4),
					Vector2(cx - 0.2, cy + 0.4), Vector2(cx - 2.2, cy + 6.6),
					Vector2(cx + 4.4, cy - 1.0), Vector2(cx + 0.4, cy - 1.0),
				]), glyph_col)
			&"wojtek":
				# 22nd Artillery 5-Point Brass Star
				var pts := PackedVector2Array()
				for k in 10:
					var ang := -PI * 0.5 + float(k) * PI * 0.2
					var rad := 6.6 if (k % 2 == 0) else 2.7
					pts.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
				draw_colored_polygon(pts, glyph_col)
			&"dev_king":
				# Championship Red-Gold Boxing Glove
				draw_circle(Vector2(cx + 0.5, cy - 1.2), 5.2, glyph_col)
				draw_circle(Vector2(cx - 4.4, cy + 0.2), 2.5, glyph_col)
				draw_rect(Rect2(cx - 3.6, cy + 2.8, 7.8, 3.2), Color(0.96, 0.94, 0.90, 0.95 if lit else 0.78))
				draw_line(Vector2(cx - 3.6, cy + 2.8), Vector2(cx + 4.2, cy + 2.8), Color(1.0, 0.82, 0.24, 0.95), 1.4, true)
			&"dev_kharl":
				# Red Table-Tennis Paddle + Spinning White Ping-Pong Ball
				draw_line(Vector2(cx - 4.6, cy + 5.2), Vector2(cx - 1.2, cy + 1.8), Color(0.76, 0.54, 0.32, 0.95), 2.6, true)
				draw_circle(Vector2(cx + 0.8, cy - 1.2), 4.8, Color(0.92, 0.16, 0.18, 0.98 if lit else 0.84))
				draw_circle(Vector2(cx + 5.6, cy - 4.8), 2.0, Color(1.0, 0.98, 0.94, 0.98))
			&"dev_hans":
				# Golden Olympia Dumbbell + Championship Crown Peak
				draw_line(Vector2(cx - 5.2, cy + 1.2), Vector2(cx + 5.2, cy + 1.2), Color(1.0, 0.92, 0.52, 0.96), 2.2, true)
				draw_rect(Rect2(cx - 6.8, cy - 2.4, 2.8, 7.2), glyph_col)
				draw_rect(Rect2(cx + 4.0, cy - 2.4, 2.8, 7.2), glyph_col)
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 3.6, cy - 2.6), Vector2(cx - 2.0, cy - 6.2), Vector2(cx, cy - 3.6), Vector2(cx + 2.0, cy - 6.2), Vector2(cx + 3.6, cy - 2.6)]), Color(1.0, 0.90, 0.34, 0.98 if lit else 0.82))
			&"dev_jenny":
				# Sky-Cyan Badminton Racket + White Feathered Shuttlecock
				draw_line(Vector2(cx - 5.2, cy + 5.6), Vector2(cx - 0.8, cy + 1.2), Color(0.94, 0.98, 1.0, 0.96), 2.0, true)
				draw_arc(Vector2(cx + 1.4, cy - 1.6), 4.2, 0.0, TAU, 16, glyph_col, 1.8, true)
				draw_line(Vector2(cx - 1.4, cy - 1.6), Vector2(cx + 4.2, cy - 1.6), Color(0.90, 0.97, 1.0, 0.55), 0.9, true)
				draw_line(Vector2(cx + 1.4, cy - 4.6), Vector2(cx + 1.4, cy + 1.4), Color(0.90, 0.97, 1.0, 0.55), 0.9, true)
				draw_colored_polygon(PackedVector2Array([Vector2(cx + 4.8, cy - 5.6), Vector2(cx + 7.2, cy - 2.2), Vector2(cx + 3.6, cy - 3.4)]), Color(0.98, 0.99, 1.0, 0.96))
			_:
				draw_circle(Vector2(cx, cy), 4.5, glyph_col)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pulse := 0.5 + 0.5 * sin(_time * 6.5)
		var primed := (max_stacks > 0 and stacks >= max_stacks - 1) or (_proc_flash > 0.0)
		var lit := is_active or primed or secondary_glow

		# Open diegetic slanted track directly under the kinetic title (ZERO outer card box!)
		var bar_x0 := 34.0 if not is_right else 8.0
		var bar_x1 := (w - 8.0) if not is_right else (w - 34.0)
		var bar_w := maxf(bar_x1 - bar_x0, 20.0)
		var by0 := 17.0
		var by1 := 23.0
		var skew := 4.0

		if max_stacks > 0:
			var gap := 4.5
			var pip_w := (bar_w - gap * float(max_stacks - 1)) / float(max_stacks)
			for idx in max_stacks:
				var slot_idx := (max_stacks - 1 - idx) if is_right else idx
				var x0 := bar_x0 + float(slot_idx) * (pip_w + gap)
				var x1 := x0 + pip_w
				var quad := PackedVector2Array([
					Vector2(x0 + skew, by0), Vector2(x1 + skew, by0),
					Vector2(x1, by1), Vector2(x0, by1),
				]) if not is_right else PackedVector2Array([
					Vector2(x0, by0), Vector2(x1, by0),
					Vector2(x1 + skew, by1), Vector2(x0 + skew, by1),
				])
				# Crisp obsidian shadow outline under each open gem socket
				var oq := PackedVector2Array([
					quad[0] + Vector2(-1.2, -1.2), quad[1] + Vector2(1.2, -1.2),
					quad[2] + Vector2(1.2, 1.2), quad[3] + Vector2(-1.2, 1.2),
				])
				draw_colored_polygon(oq, Color(0.02, 0.02, 0.03, 0.94))

				var is_last_star := (idx == max_stacks - 1)
				var filled := (idx < stacks) or (_proc_flash > 0.0)
				if filled:
					var top_c := Color(1.0, 0.95, 0.58) if (_proc_flash > 0.0 or is_last_star or secondary_glow) else accent_hi
					var bot_c := Color(0.88, 0.48, 0.08) if (_proc_flash > 0.0 or is_last_star or secondary_glow) else accent_lo
					draw_polygon(quad, PackedColorArray([top_c, top_c, bot_c, bot_c]))
				elif is_last_star and stacks == max_stacks - 1:
					draw_colored_polygon(quad, Color(1.0, 0.88, 0.34, 0.35 + 0.58 * pulse))
				else:
					draw_colored_polygon(quad, Color(0.10, 0.095, 0.13, 0.90))
				var qloop := quad.duplicate()
				qloop.append(quad[0])
				var rim := Color(1.0, 0.92, 0.55, 0.92) if (filled or (is_last_star and stacks == max_stacks - 1)) else Color(0.46, 0.42, 0.48, 0.72)
				draw_polyline(qloop, rim, 1.15, true)
		else:
			# Open slanted metallic blade bar (dormant thin iron channel -> blazing metallic fill when active!)
			var track := PackedVector2Array([
				Vector2(bar_x0 + skew, by0), Vector2(bar_x1 + skew, by0),
				Vector2(bar_x1, by1), Vector2(bar_x0, by1),
			]) if not is_right else PackedVector2Array([
				Vector2(bar_x0, by0), Vector2(bar_x1, by0),
				Vector2(bar_x1 + skew, by1), Vector2(bar_x0 + skew, by1),
			])
			var otrack := PackedVector2Array([
				track[0] + Vector2(-1.4, -1.4), track[1] + Vector2(1.4, -1.4),
				track[2] + Vector2(1.4, 1.4), track[3] + Vector2(-1.4, 1.4),
			])
			draw_colored_polygon(otrack, Color(0.02, 0.02, 0.03, 0.92))
			draw_colored_polygon(track, Color(0.08, 0.08, 0.10, 0.86))
			if is_active and timer_ratio > 0.004:
				var fw := bar_w * clampf(timer_ratio, 0.0, 1.0)
				var fx0 := (bar_x1 - fw) if is_right else bar_x0
				var fx1 := bar_x1 if is_right else (bar_x0 + fw)
				var fpoly := PackedVector2Array([
					Vector2(fx0 + skew, by0), Vector2(fx1 + skew, by0),
					Vector2(fx1, by1), Vector2(fx0, by1),
				]) if not is_right else PackedVector2Array([
					Vector2(fx0, by0), Vector2(fx1, by0),
					Vector2(fx1 + skew, by1), Vector2(fx0 + skew, by1),
				])
				draw_polygon(fpoly, PackedColorArray([accent_hi, accent_hi, accent_lo, accent_lo]))
				draw_line(fpoly[0] + Vector2(1.0, 1.2), fpoly[1] + Vector2(-1.0, 1.2), Color(1.0, 1.0, 1.0, 0.62), 1.1, true)
			var tloop := track.duplicate()
			tloop.append(track[0])
			var t_rim := accent_hi.lerp(Color.WHITE, pulse * 0.3) if is_active else Color(0.46, 0.44, 0.42, 0.68)
			draw_polyline(tloop, t_rim, 1.25 if is_active else 1.0, true)

		# Sculpted Champion Crest Pin anchored flush on the outer edge!
		var logo_cx := (w - 14.0) if is_right else 14.0
		_draw_champion_crest(logo_cx, h * 0.5, accent_hi, accent_lo, lit, pulse)

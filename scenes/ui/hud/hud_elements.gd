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
	var label_node: Label
	var _flash := 0.0
	var _time := 0.0

	func _init(tag_text: String) -> void:
		custom_minimum_size = Vector2(52.0, 22.0)
		pivot_offset = Vector2(26.0, 11.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		label_node = Label.new()
		label_node.set_anchors_preset(Control.PRESET_FULL_RECT)
		label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(label_node, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
		label_node.text = tag_text
		add_child(label_node)

	func set_state(is_ready: bool, display_text: String) -> void:
		var became_ready := is_ready and not ready_state
		ready_state = is_ready
		label_node.text = display_text
		label_node.add_theme_color_override("font_color",
			Color(0.98, 0.93, 0.78) if is_ready else Color(0.56, 0.58, 0.64))
		if became_ready:
			_flash = 1.0
			scale = Vector2(1.24, 1.24)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 3.5)
			queue_redraw()
		elif ready_state:
			queue_redraw()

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
		if ready_state:
			draw_polygon(inner, PackedColorArray([
				Color(0.20, 0.18, 0.16, 0.95), Color(0.20, 0.18, 0.16, 0.95),
				Color(0.14, 0.13, 0.14, 0.95), Color(0.09, 0.09, 0.11, 0.95),
				Color(0.09, 0.09, 0.11, 0.95), Color(0.09, 0.09, 0.11, 0.95),
				Color(0.14, 0.13, 0.14, 0.95), Color(0.20, 0.18, 0.16, 0.95),
			]))
			var loop := inner.duplicate()
			loop.append(inner[0])
			var pulse := 0.5 + 0.5 * sin(_time * 3.0)
			draw_polyline(loop, Color(0.92, 0.70, 0.26, 0.82 + 0.18 * pulse).lerp(Color.WHITE, _flash * 0.8), 1.6, true)
			draw_line(Vector2(c + 2.0, b + 1.0), Vector2(w - c - 2.0, b + 1.0), Color(1.0, 0.96, 0.78, 0.55 + 0.35 * pulse + _flash * 0.4), 1.2)
		else:
			draw_colored_polygon(inner, Color(0.06, 0.065, 0.085, 0.88))
			var loop := inner.duplicate()
			loop.append(inner[0])
			draw_polyline(loop, Color(0.32, 0.30, 0.34, 0.72), 1.2, true)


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
		size = Vector2(260.0, 96.0)
		pivot_offset = Vector2(260.0 if right_aligned else 0.0, 48.0)

		num_label = Label.new()
		num_label.offset_left = 0.0
		num_label.offset_right = 156.0 if not right_aligned else 196.0
		num_label.offset_top = 0.0
		num_label.offset_bottom = 64.0
		num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right_aligned else HORIZONTAL_ALIGNMENT_LEFT
		num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(num_label, SfxtUi.font_callout(), 60, Color.WHITE, 9, Vector2i(4, 5))
		HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.4, 0.72, 0.05, 60.0, 2.0)
		add_child(num_label)

		hits_label = Label.new()
		hits_label.text = "HITS"
		hits_label.offset_top = 26.0
		hits_label.offset_bottom = 58.0
		hits_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		SfxtUi.style_label(hits_label, SfxtUi.font_display(), 22, SfxtUi.BONE, 5, Vector2i(2, 3))
		add_child(hits_label)

		sub_label = Label.new()
		sub_label.offset_left = 4.0
		sub_label.offset_right = 256.0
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
		var nw := f.get_string_size(num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
		if is_right:
			hits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hits_label.offset_left = 186.0; hits_label.offset_right = 256.0
			num_label.offset_left = 0.0; num_label.offset_right = 198.0
		else:
			num_label.offset_left = 0.0; num_label.offset_right = maxf(64.0, nw + 16.0)
			hits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			hits_label.offset_left = nw + 12.0; hits_label.offset_right = nw + 110.0

		var tier_txt := "CHAIN"
		if count >= 6:
			tier_txt = "GODLIKE COMBO"
			tier_color = SfxtUi.CRIMSON_HI
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON_DARK, 2.8, 0.80, 0.08, 60.0, 2.0)
		elif count >= 4:
			tier_txt = "SUPER COMBO"
			tier_color = SfxtUi.GOLD_HI
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.GOLD_HI, Color(0.84, 0.32, 0.06), 2.5, 0.74, 0.05, 60.0, 2.0)
		elif count >= 3:
			tier_txt = "GREAT COMBO"
			tier_color = SfxtUi.GOLD
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 2.2, 0.65, 0.03, 60.0, 2.0)
		else:
			tier_color = SfxtUi.CHROME_HI
			HudElements.apply_metallic_sheen(num_label, Color.WHITE, SfxtUi.CHROME_HI, SfxtUi.CHROME_MID, 1.8, 0.55, 0.0, 60.0, 2.0)
		if total_dmg > 0.5:
			sub_label.text = "%s  •  %d DMG (%d%%)" % [tier_txt, roundi(total_dmg), scale_pct]
		else:
			sub_label.text = tier_txt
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

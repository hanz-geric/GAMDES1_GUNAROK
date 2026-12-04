
class_name UiStyle
extends RefCounted

const GOLD := Color(1.0, 0.82, 0.3)

const BUTTON_SIZE := Vector2(380, 58)

const ARCADE_TEXTURE: Texture2D = preload(
    "res://assets/ui/buttons/arcade_button_pixel.png"
)

const VERSUS_TEXTURE: Texture2D = preload(
    "res://assets/ui/buttons/versus_button_pixel.png"
)

const QUIT_TEXTURE: Texture2D = preload(
    "res://assets/ui/buttons/quit_button_pixel.png"
)

static var _btn_tex_normal: ImageTexture
static var _btn_tex_hover: ImageTexture
static var _btn_tex_pressed: ImageTexture
static var _btn_tex_disabled: ImageTexture
static var _plate_cache: Dictionary = {}


static func style_button(button: Button, font_size: int = 26) -> void:
	var texture: Texture2D

	match button.name:
		"ArcadeButton":
			texture = ARCADE_TEXTURE

		"VersusButton":
			texture = VERSUS_TEXTURE

		"QuitButton":
			texture = QUIT_TEXTURE

		_:
			_style_aaa_button(button, font_size)
			return

	# PNG already contains the text.
	button.text = ""

	# All buttons have exactly the same dimensions.
	button.custom_minimum_size = BUTTON_SIZE
	button.size = BUTTON_SIZE

	# Center the buttons.
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	# Normal state.
	button.add_theme_stylebox_override(
		"normal",
		_make_box(texture, Color.WHITE)
	)

	# Hover state.
	button.add_theme_stylebox_override(
		"hover",
		_make_box(texture, Color(1.1, 1.1, 1.1))
	)

	# Pressed state.
	button.add_theme_stylebox_override(
		"pressed",
		_make_box(texture, Color(0.85, 0.85, 0.85))
	)

	# Focus state.
	button.add_theme_stylebox_override(
		"focus",
		_make_box(texture, Color.WHITE)
	)

	# Disabled state.
	button.add_theme_stylebox_override(
		"disabled",
		_make_box(texture, Color(0.5, 0.5, 0.5))
	)


static func _make_box(
	texture: Texture2D,
	tint: Color
) -> StyleBoxTexture:

	var box := StyleBoxTexture.new()

	box.texture = texture
	box.modulate_color = tint

	return box


static func _style_aaa_button(button: Button, font_size: int = 20) -> void:
	# Bespoke chiseled silver-chevron + burnished-gold + dark-obsidian steel arcade button
	# matching the exact visual craft of arcade_button_pixel.png!
	_ensure_button_textures()
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_font_override("font", HudElements.kinetic_name())
	button.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.98, 0.80, 0.34))
	button.add_theme_color_override("font_disabled_color", Color(0.48, 0.48, 0.52))
	button.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 1.0))
	button.add_theme_constant_override("outline_size", 5)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.075, 0.10, 0.94)
	normal.set_border_width_all(2)
	normal.border_color = Color(0.58, 0.50, 0.34, 0.85)
	normal.content_margin_left = 22.0; normal.content_margin_right = 22.0; normal.content_margin_top = 10.0; normal.content_margin_bottom = 10.0
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.14, 0.13, 0.12, 0.98)
	hover.set_border_width_all(2)
	hover.border_color = Color(0.96, 0.78, 0.30, 1.0)
	hover.content_margin_left = 22.0; hover.content_margin_right = 22.0; hover.content_margin_top = 10.0; hover.content_margin_bottom = 10.0
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.20, 0.17, 0.12, 0.98)
	pressed.set_border_width_all(2)
	pressed.border_color = Color(1.0, 0.90, 0.48, 1.0)
	pressed.content_margin_left = 22.0; pressed.content_margin_right = 22.0; pressed.content_margin_top = 12.0; pressed.content_margin_bottom = 8.0
	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color(0.05, 0.05, 0.07, 0.70)
	disabled.set_border_width_all(1)
	disabled.border_color = Color(0.30, 0.30, 0.35, 0.50)
	disabled.content_margin_left = 22.0; disabled.content_margin_right = 22.0; disabled.content_margin_top = 10.0; disabled.content_margin_bottom = 10.0

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)


static func make_plate_stylebox(accent: Color = Color(0.86, 0.68, 0.30), fill_alpha: float = 0.95, margin_h: float = 18.0, margin_v: float = 10.0) -> StyleBoxTexture:
	var key := "%s_%.2f" % [accent.to_html(false), fill_alpha]
	var tex: ImageTexture
	if _plate_cache.has(key):
		tex = _plate_cache[key] as ImageTexture
	else:
		tex = _build_chamfer_plate_texture(accent, fill_alpha)
		_plate_cache[key] = tex
	return _make_ninepatch(tex, 20, 20, 14, 14, margin_h, margin_h, margin_v, margin_v)


static func _make_ninepatch(tex: Texture2D, ml: float, mr: float, mt: float, mb: float, cl: float, cr: float, ct: float, cb: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = ml
	sb.texture_margin_right = mr
	sb.texture_margin_top = mt
	sb.texture_margin_bottom = mb
	sb.content_margin_left = cl
	sb.content_margin_right = cr
	sb.content_margin_top = ct
	sb.content_margin_bottom = cb
	return sb


static func _ensure_button_textures() -> void:
	if _btn_tex_normal != null:
		return
	_btn_tex_normal = _build_chevron_button_texture(
		Color(0.88, 0.64, 0.18), Color(1.0, 0.93, 0.62), Color(0.46, 0.28, 0.08),
		Color(0.14, 0.17, 0.24), Color(0.08, 0.10, 0.15), 1.0
	)
	_btn_tex_hover = _build_chevron_button_texture(
		Color(0.98, 0.78, 0.28), Color(1.0, 0.98, 0.78), Color(0.62, 0.38, 0.10),
		Color(0.24, 0.20, 0.17), Color(0.14, 0.12, 0.12), 1.16
	)
	_btn_tex_pressed = _build_chevron_button_texture(
		Color(0.76, 0.54, 0.16), Color(0.96, 0.84, 0.44), Color(0.36, 0.22, 0.06),
		Color(0.10, 0.10, 0.13), Color(0.06, 0.06, 0.09), 0.92
	)
	_btn_tex_disabled = _build_chevron_button_texture(
		Color(0.36, 0.34, 0.32), Color(0.52, 0.50, 0.48), Color(0.20, 0.19, 0.18),
		Color(0.10, 0.11, 0.13), Color(0.07, 0.08, 0.10), 0.55
	)


static func _build_chevron_button_texture(
	gold_mid: Color, gold_hi: Color, gold_lo: Color,
	core_top: Color, core_bot: Color, silver_boost: float
) -> ImageTexture:
	var w := 240
	var h := 56
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var half_h := float(h - 1) * 0.5
	var obsidian := Color(0.025, 0.025, 0.035, 1.0)
	var silver_hi := Color(minf(0.94 * silver_boost, 1.0), minf(0.96 * silver_boost, 1.0), minf(1.0 * silver_boost, 1.0), 1.0)
	var silver_mid := Color(minf(0.56 * silver_boost, 1.0), minf(0.60 * silver_boost, 1.0), minf(0.68 * silver_boost, 1.0), 1.0)
	var silver_lo := Color(0.24 * silver_boost, 0.27 * silver_boost, 0.34 * silver_boost, 1.0)

	for y in range(h):
		var cy := absf(float(y) - half_h)
		var v_norm := float(y) / float(h - 1)
		var x_out := cy * 0.88
		for x in range(w):
			var dist_edge := minf(float(x), float(w - 1 - x)) - x_out
			if dist_edge < 0.0:
				continue
			var col := Color(0, 0, 0, 0)
			if dist_edge < 2.2 or y < 2 or y >= h - 2:
				col = obsidian
			elif dist_edge < 12.2:
				# Brushed silver-steel outer chevron wing (chiseled upper/lower ridge)
				var ridge := (dist_edge - 2.2) / 10.0
				var is_upper := float(y) < half_h
				var bevel := 1.0 - absf(ridge - 0.38) * 1.4
				if is_upper:
					col = silver_mid.lerp(silver_hi, clampf(bevel * 0.85 + 0.15, 0.0, 1.0))
				else:
					col = silver_lo.lerp(silver_mid, clampf(bevel * 0.85, 0.0, 1.0))
			elif dist_edge < 14.6:
				col = obsidian
			elif dist_edge < 25.0:
				# Gleaming metallic gold inner chevron
				var g_t := (dist_edge - 14.6) / 10.4
				var is_upper := float(y) < half_h
				var peak := 1.0 - absf(g_t - 0.42) * 1.65
				if is_upper:
					col = gold_mid.lerp(gold_hi, clampf(peak * 0.90 + 0.10, 0.0, 1.0))
				else:
					col = gold_lo.lerp(gold_mid, clampf(peak * 0.90 + 0.10, 0.0, 1.0))
			elif dist_edge < 27.4:
				col = obsidian
			elif y < 7 or y >= h - 7:
				# Horizontal burnished-gold top/bottom rails
				if y == 2 or y == h - 3:
					col = gold_lo
				elif y == 3 or y == 4:
					col = gold_hi if y == 3 else gold_mid
				elif y == h - 6 or y == h - 5:
					col = gold_mid if y == h - 6 else gold_hi.lerp(gold_mid, 0.35)
				else:
					col = gold_lo
			elif y == 7 or y == h - 8:
				col = obsidian
			else:
				# Forged dark gunmetal-obsidian center with sharp arcade midline reflection
				if float(y) < half_h:
					var t := clampf((float(y) - 8.0) / maxf(half_h - 8.0, 1.0), 0.0, 1.0)
					col = core_top.lerp(core_bot.lerp(core_top, 0.35), t)
				else:
					var t := clampf((float(y) - half_h) / maxf(half_h - 8.0, 1.0), 0.0, 1.0)
					col = core_bot.lerp(core_top.lerp(core_bot, 0.25), t)
				# Subtle diagonal brushed-steel specular sheen
				var sheen := clampf(1.0 - absf((float(x) / float(w)) - 0.5) * 2.1, 0.0, 1.0)
				col = col.lightened(sheen * 0.07)
				if y == 8:
					col = col.lightened(0.14)
				elif y == h - 9:
					col = col.darkened(0.20)
				col.a = 1.0
				var _unused := v_norm
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _build_chamfer_plate_texture(accent: Color, fill_alpha: float) -> ImageTexture:
	var w := 160
	var h := 72
	var chamfer := 11.0
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var obsidian := Color(0.025, 0.025, 0.035, 0.98)
	var hi_trim := accent.lerp(Color(1.0, 0.96, 0.78), 0.55)
	var lo_trim := accent.darkened(0.48)
	var bg_top := Color(0.11, 0.12, 0.16, fill_alpha)
	var bg_mid := Color(0.065, 0.07, 0.095, fill_alpha)
	var bg_bot := Color(0.09, 0.095, 0.13, fill_alpha)

	for y in range(h):
		var vy := minf(float(y), float(h - 1 - y))
		var cut := maxf(0.0, chamfer - vy)
		var y_norm := float(y) / float(h - 1)
		for x in range(w):
			var hx := minf(float(x), float(w - 1 - x))
			var diag := (hx + vy) - chamfer
			if float(x) < cut or float(w - 1 - x) < cut:
				continue
			var edge := minf(minf(hx, vy), diag * 0.7071)
			var col: Color
			if edge < 1.8:
				col = obsidian
			elif edge < 3.6:
				# Metallic top-left specular bevel fading to deep bronze bottom-right
				var lit := clampf(1.0 - (y_norm * 0.75 + (float(x) / float(w)) * 0.25), 0.0, 1.0)
				col = lo_trim.lerp(hi_trim, lit)
				col.a = 1.0
			elif edge < 5.0:
				col = Color(0.03, 0.03, 0.045, 0.96)
			else:
				if y_norm < 0.48:
					col = bg_top.lerp(bg_mid, y_norm / 0.48)
				else:
					col = bg_mid.lerp(bg_bot, (y_norm - 0.48) / 0.52)
				# Subtle 45-degree brushed-steel micro-grain
				if (x + y) % 6 == 0:
					col = col.lightened(0.025)
				if edge < 6.4 and y < h / 2:
					col = col.lightened(0.09)
				col.a = fill_alpha
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func make_panel_box(bg: Color = Color(0.07, 0.06, 0.07, 0.96), border: Color = Color(0.76, 0.60, 0.28, 0.95), radius: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	if radius > 0:
		sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	return sb

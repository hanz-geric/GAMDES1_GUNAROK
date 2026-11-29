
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


static func _style_aaa_button(button: Button, font_size: int = 22) -> void:
	# Handcrafted forged-iron & antique-bronze arcade button (zero rounded AI-card look!)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.93, 0.90, 0.84))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.62))
	button.add_theme_color_override("font_focus_color", Color(1.0, 0.92, 0.62))
	button.add_theme_color_override("font_pressed_color", Color(0.96, 0.78, 0.34))
	button.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.04, 1.0))
	button.add_theme_constant_override("outline_size", 4)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.09, 0.08, 0.09, 0.96)
	normal.border_color = Color(0.58, 0.45, 0.22, 0.95)
	normal.set_border_width_all(2)
	normal.border_width_bottom = 4
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 3)
	normal.content_margin_left = 20.0
	normal.content_margin_right = 20.0
	normal.content_margin_top = 8.0
	normal.content_margin_bottom = 8.0

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.18, 0.14, 0.11, 0.98)
	hover.border_color = Color(0.92, 0.74, 0.34, 1.0)
	hover.border_width_left = 4
	hover.border_width_bottom = 4
	hover.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	hover.shadow_size = 6

	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.24, 0.16, 0.10, 0.98)
	pressed.border_color = Color(0.98, 0.86, 0.46, 1.0)
	pressed.shadow_offset = Vector2(0, 1)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)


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

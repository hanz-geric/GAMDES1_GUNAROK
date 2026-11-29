class_name HudElements
extends RefCounted
## Custom-drawn AAA fighting-game HUD micro-widgets (no flat debug boxes!):
## - RoundGem: faceted crimson-gold diamond round-win emblem
## - SkillPip: chamfered obsidian-and-gold tactical skill badge with countdown
## - ComboPlate: slanted crimson-and-gold fighting-game combo slash banner


class RoundGem extends Control:
	var won := false

	func _init() -> void:
		custom_minimum_size = Vector2(22.0, 20.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_won(value: bool) -> void:
		if won != value:
			won = value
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
			# Bright top specular facet glint
			var glint := PackedVector2Array([
				Vector2(cx, cy - ry + 3.2), Vector2(cx + 3.4, cy - 1.0),
				Vector2(cx, cy + 0.5), Vector2(cx - 3.4, cy - 1.0),
			])
			draw_colored_polygon(glint, Color(1.0, 0.96, 0.80, 0.72))
		else:
			draw_polygon(inner, PackedColorArray([
				Color(0.14, 0.15, 0.20, 0.96), Color(0.08, 0.09, 0.12, 0.96),
				Color(0.05, 0.055, 0.08, 0.96), Color(0.08, 0.09, 0.12, 0.96),
			]))


class SkillPip extends Control:
	var ready_state := true
	var label_node: Label

	func _init(tag_text: String) -> void:
		custom_minimum_size = Vector2(52.0, 22.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		label_node = Label.new()
		label_node.set_anchors_preset(Control.PRESET_FULL_RECT)
		label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label_node.add_theme_font_size_override("font_size", 11)
		label_node.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04, 1.0))
		label_node.add_theme_constant_override("outline_size", 3)
		label_node.text = tag_text
		add_child(label_node)

	func set_state(is_ready: bool, display_text: String) -> void:
		ready_state = is_ready
		label_node.text = display_text
		label_node.add_theme_color_override("font_color",
			Color(0.98, 0.93, 0.78) if is_ready else Color(0.56, 0.58, 0.64))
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
			draw_polyline(loop, Color(0.88, 0.66, 0.24, 0.96), 1.5, true)
			draw_line(Vector2(c + 2.0, b + 1.0), Vector2(w - c - 2.0, b + 1.0), Color(1.0, 0.95, 0.74, 0.65), 1.0)
		else:
			draw_colored_polygon(inner, Color(0.06, 0.065, 0.085, 0.88))
			var loop := inner.duplicate()
			loop.append(inner[0])
			draw_polyline(loop, Color(0.32, 0.30, 0.34, 0.72), 1.2, true)


class ComboPlate extends Control:
	var is_right := false
	var tier_color := Color(0.95, 0.74, 0.22)
	var num_label: Label
	var sub_label: Label

	func _init(right_aligned: bool) -> void:
		is_right = right_aligned
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(228.0, 74.0)
		pivot_offset = Vector2(228.0 if right_aligned else 0.0, 37.0)

		num_label = Label.new()
		num_label.offset_left = 14.0
		num_label.offset_right = 214.0
		num_label.offset_top = 2.0
		num_label.offset_bottom = 48.0
		num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right_aligned else HORIZONTAL_ALIGNMENT_LEFT
		num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_label.add_theme_font_size_override("font_size", 38)
		num_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
		num_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.03, 1.0))
		num_label.add_theme_constant_override("outline_size", 9)
		add_child(num_label)

		sub_label = Label.new()
		sub_label.offset_left = 16.0
		sub_label.offset_right = 212.0
		sub_label.offset_top = 46.0
		sub_label.offset_bottom = 68.0
		sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right_aligned else HORIZONTAL_ALIGNMENT_LEFT
		sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sub_label.add_theme_font_size_override("font_size", 14)
		sub_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.86))
		sub_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.03, 1.0))
		sub_label.add_theme_constant_override("outline_size", 4)
		add_child(sub_label)

	func set_combo(count: int) -> void:
		num_label.text = "%d HITS" % count
		if count >= 6:
			sub_label.text = "GODLIKE COMBO"
			tier_color = Color(1.0, 0.30, 0.20)
		elif count >= 4:
			sub_label.text = "SUPER COMBO"
			tier_color = Color(1.0, 0.62, 0.18)
		elif count >= 3:
			sub_label.text = "GREAT COMBO"
			tier_color = Color(0.98, 0.82, 0.28)
		else:
			sub_label.text = "CHAIN"
			tier_color = Color(0.86, 0.72, 0.34)
		num_label.add_theme_color_override("font_color", tier_color.lerp(Color(1.0, 0.98, 0.84), 0.35))
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var slant := 14.0
		var poly: PackedVector2Array
		if is_right:
			poly = PackedVector2Array([
				Vector2(slant, 8), Vector2(w, 8), Vector2(w, h - 4), Vector2(0, h - 4),
			])
			draw_polygon(poly, PackedColorArray([
				Color(0.05, 0.04, 0.06, 0.10), Color(0.05, 0.04, 0.06, 0.88),
				Color(0.05, 0.04, 0.06, 0.88), Color(0.05, 0.04, 0.06, 0.10),
			]))
			draw_line(Vector2(slant, 8), Vector2(w, 8), tier_color, 2.5, true)
			draw_rect(Rect2(w - 5.0, 8.0, 5.0, h - 12.0), tier_color)
		else:
			poly = PackedVector2Array([
				Vector2(0, 8), Vector2(w - slant, 8), Vector2(w, h - 4), Vector2(0, h - 4),
			])
			draw_polygon(poly, PackedColorArray([
				Color(0.05, 0.04, 0.06, 0.88), Color(0.05, 0.04, 0.06, 0.10),
				Color(0.05, 0.04, 0.06, 0.10), Color(0.05, 0.04, 0.06, 0.88),
			]))
			draw_line(Vector2(0, 8), Vector2(w - slant, 8), tier_color, 2.5, true)
			draw_rect(Rect2(0.0, 8.0, 5.0, h - 12.0), tier_color)

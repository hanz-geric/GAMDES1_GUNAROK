class_name WarriorCard
extends Control
## Sleek AAA Tekken 8 / SFxT Forged Obsidian Roster Tile
## - Deep charcoal-obsidian studio backdrop with smooth bottom vignette fade (no harsh bars)
## - Crisp 1px brushed silver rim resting; animated illuminated Gold/Crimson rim + diagonal sheen on focus
## - Zero clunky corner brackets; tiny unobtrusive top-corner P1 / P2 chips
## - Scales cleanly for both 2-row (13-18 fighters) and 3-row (23 fighters w/ dev unlock) layouts

signal card_hovered(card: WarriorCard)
signal card_clicked(card: WarriorCard)

const LOCK_CREST_TEX := preload("res://assets/sprites/ui/lock_crest_pixel.png")

var warrior: WarriorData
var is_unlocked := true
var _p1_state := 0 # 0=none, 1=hover, 2=locked
var _p2_state := 0
var _time := 0.0
var _shake := 0.0
var _hover_t := 0.0
var _sheen_t := -1.0
var _clip: Control
var _portrait_rect: TextureRect
var _vignette: _CardVignette
var _lock_icon: TextureRect
var _name_lbl: Label
var _tag_p1: Label
var _tag_p2: Label


func _ready() -> void:
	custom_minimum_size = Vector2(110.0, 82.0)
	pivot_offset = Vector2(55.0, 41.0)
	clip_contents = false

	_clip = Control.new()
	_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clip.offset_left = 2.0; _clip.offset_top = 2.0
	_clip.offset_right = -2.0; _clip.offset_bottom = -2.0
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)

	_portrait_rect = TextureRect.new()
	_portrait_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_rect.offset_bottom = 6.0
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_portrait_rect)

	_vignette = _CardVignette.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_vignette)

	_name_lbl = Label.new()
	_name_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_name_lbl.offset_left = 4.0; _name_lbl.offset_right = -4.0
	_name_lbl.offset_top = -18.0; _name_lbl.offset_bottom = -2.0
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	SfxtUi.style_label(_name_lbl, SfxtUi.font_header(), 11, SfxtUi.BONE, 3, Vector2i(0, 1))
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_name_lbl)

	_lock_icon = TextureRect.new()
	_lock_icon.texture = LOCK_CREST_TEX
	_lock_icon.visible = false
	_lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lock_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lock_icon)

	_tag_p1 = Label.new()
	_tag_p1.visible = false
	_tag_p1.offset_left = 3.0; _tag_p1.offset_top = 3.0
	_tag_p1.offset_right = 31.0; _tag_p1.offset_bottom = 17.0
	_tag_p1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_p1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var p1_sb := StyleBoxFlat.new()
	p1_sb.bg_color = SfxtUi.GOLD
	p1_sb.corner_radius_bottom_right = 3
	_tag_p1.add_theme_stylebox_override("normal", p1_sb)
	SfxtUi.style_label(_tag_p1, SfxtUi.font_header(), 10, SfxtUi.INK, 0, Vector2i.ZERO)
	_tag_p1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag_p1)

	_tag_p2 = Label.new()
	_tag_p2.visible = false
	_tag_p2.offset_top = 3.0; _tag_p2.offset_bottom = 17.0
	_tag_p2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_p2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var p2_sb := StyleBoxFlat.new()
	p2_sb.bg_color = SfxtUi.CRIMSON
	p2_sb.corner_radius_bottom_left = 3
	_tag_p2.add_theme_stylebox_override("normal", p2_sb)
	SfxtUi.style_label(_tag_p2, SfxtUi.font_header(), 10, SfxtUi.BONE, 0, Vector2i.ZERO)
	_tag_p2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag_p2)

	resized.connect(_sync_geometry)
	mouse_entered.connect(func(): card_hovered.emit(self))
	_sync_geometry()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_clicked.emit(self)


func _sync_geometry() -> void:
	var w := maxf(size.x, custom_minimum_size.x)
	var h := maxf(size.y, custom_minimum_size.y)
	pivot_offset = Vector2(w * 0.5, h * 0.5)
	if _lock_icon == null:
		return
	var compact := h < 68.0
	var lsz := minf(w, h) * (0.44 if compact else 0.48)
	_lock_icon.position = Vector2((w - lsz) * 0.5, (h - lsz) * 0.5 - 3.0)
	_lock_icon.size = Vector2(lsz, lsz)
	_name_lbl.offset_top = -16.0 if compact else -19.0
	_name_lbl.offset_bottom = -1.0 if compact else -2.0
	var p1_w := 34.0 if _p1_state == 2 else 26.0
	var p2_w := 34.0 if _p2_state == 2 else 26.0
	_tag_p1.offset_right = 3.0 + p1_w
	_tag_p2.offset_left = w - 3.0 - p2_w
	_tag_p2.offset_right = w - 3.0
	if warrior != null:
		_fit_name(w, compact)


func _fit_name(w: float, compact: bool = false) -> void:
	var max_w := maxf(w - 10.0, 56.0)
	var max_px := 10 if compact else 11
	if warrior.is_boss and not is_unlocked:
		SfxtUi.fit_text(_name_lbl, "LOCKED", max_w, max_px, 8)
	else:
		SfxtUi.fit_text(_name_lbl, warrior.display_name.to_upper(), max_w, max_px, 8)


func setup(new_warrior: WarriorData, unlocked: bool = true) -> void:
	warrior = new_warrior
	is_unlocked = unlocked
	if new_warrior.cutin_texture != null:
		_portrait_rect.texture = new_warrior.cutin_texture
	elif new_warrior.sprite_frames != null and new_warrior.sprite_frames.has_animation(&"idle"):
		_portrait_rect.texture = new_warrior.sprite_frames.get_frame_texture(&"idle", 0)

	var w := maxf(size.x, custom_minimum_size.x)
	var h := maxf(size.y, custom_minimum_size.y)
	_fit_name(w, h < 68.0)
	if new_warrior.is_boss and not is_unlocked:
		_name_lbl.add_theme_color_override("font_color", Color(0.55, 0.52, 0.48))
		_portrait_rect.modulate = Color(0.08, 0.07, 0.10, 0.92)
		_lock_icon.visible = true
	else:
		_refresh_name_color()
		_portrait_rect.modulate = Color(0.88, 0.87, 0.85, 1.0)
		_lock_icon.visible = false
	queue_redraw()


func _refresh_name_color() -> void:
	if warrior == null:
		return
	var active := (_p1_state > 0 or _p2_state > 0)
	if warrior.is_boss and not is_unlocked:
		_name_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if active else Color(0.54, 0.50, 0.46))
	elif active:
		_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	elif warrior.is_dev:
		_name_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
	elif warrior.is_boss:
		_name_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
	else:
		_name_lbl.add_theme_color_override("font_color", Color(0.86, 0.85, 0.82))


func trigger_deny_shake() -> void:
	_shake = 1.0


func set_cursor(p1: int, p2: int) -> void:
	var was_active := (_p1_state > 0 or _p2_state > 0)
	var newly_locked := (p1 == 2 and _p1_state != 2) or (p2 == 2 and _p2_state != 2)
	_p1_state = p1
	_p2_state = p2
	var active := (p1 > 0 or p2 > 0)
	_tag_p1.visible = p1 > 0
	_tag_p2.visible = p2 > 0
	_tag_p1.text = "P1" if p1 == 1 else "P1 OK"
	_tag_p2.text = "P2" if p2 == 1 else "P2 OK"
	_sync_geometry()
	_refresh_name_color()
	if is_unlocked:
		_portrait_rect.modulate = Color.WHITE if active else Color(0.86, 0.85, 0.83, 1.0)
	z_index = 4 if active else 0
	if active and not was_active:
		_sheen_t = 0.0
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.055, 1.055), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif newly_locked:
		_sheen_t = 0.0
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2(1.045, 1.045), 0.10)
	elif not active and was_active:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.09)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var active := (_p1_state > 0 or _p2_state > 0)
	var target_h := 1.0 if active else 0.0
	var need_draw := false
	if absf(_hover_t - target_h) > 0.005:
		_hover_t = move_toward(_hover_t, target_h, delta * 8.0)
		need_draw = true
	if _sheen_t >= 0.0:
		_sheen_t += delta * 3.2
		if _sheen_t > 1.2:
			_sheen_t = -1.0
		need_draw = true
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 4.5)
		rotation_degrees = sin(_time * 60.0) * _shake * 4.5
	else:
		rotation_degrees = 0.0
	if active or need_draw:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var is_god := warrior != null and warrior.is_boss
	var is_dev := warrior != null and warrior.is_dev
	var active := (_p1_state > 0 or _p2_state > 0)
	var both := (_p1_state > 0 and _p2_state > 0)
	var pulse := 0.5 + 0.5 * sin(_time * 5.2)

	# 1. Deep obsidian studio plate + subtle top-to-bottom machined tone
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.032, 0.032, 0.042, 0.96))
	var top_bg := Color(0.14, 0.055, 0.06, 0.92) if is_dev else (Color(0.14, 0.11, 0.05, 0.92) if is_god else Color(0.095, 0.096, 0.112, 0.92))
	var bot_bg := Color(0.038, 0.028, 0.032, 0.96) if is_dev else (Color(0.042, 0.036, 0.025, 0.96) if is_god else Color(0.036, 0.036, 0.044, 0.96))
	draw_polygon(
		PackedVector2Array([Vector2(2.0, 2.0), Vector2(w - 2.0, 2.0), Vector2(w - 2.0, h - 2.0), Vector2(2.0, h - 2.0)]),
		PackedColorArray([top_bg, top_bg, bot_bg, bot_bg])
	)

	# 2. Subtle outer glow halo on active tile (pure Gold/Crimson/Silver)
	var rim_col := Color(0.42, 0.42, 0.46, 0.55)
	if is_dev:
		rim_col = Color(0.72, 0.22, 0.22, 0.82)
	elif is_god:
		rim_col = Color(0.80, 0.62, 0.24, 0.82) if is_unlocked else Color(0.32, 0.28, 0.26, 0.62)

	if active:
		if not is_unlocked:
			rim_col = SfxtUi.CRIMSON_HI
		elif both:
			rim_col = SfxtUi.CHROME_HI
		elif _p1_state > 0:
			rim_col = SfxtUi.GOLD.lerp(SfxtUi.GOLD_HI, 0.42 * pulse)
		else:
			rim_col = SfxtUi.CRIMSON.lerp(SfxtUi.CRIMSON_HI, 0.42 * pulse)
		draw_rect(Rect2(-1.5, -1.5, w + 3.0, h + 3.0), Color(rim_col.r, rim_col.g, rim_col.b, 0.22 + 0.14 * pulse), false, 3.0)

	# 3. Clean forged bevel border (zero clunky white L-brackets!)
	draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), rim_col, false, 2.2 if active else 1.2)

	# 4. Crisp top highlight edge (splits Gold | Crimson if both players hover same fighter!)
	if both:
		draw_rect(Rect2(1.0, 0.5, (w - 2.0) * 0.5, 2.6), SfxtUi.GOLD_HI)
		draw_rect(Rect2(1.0 + (w - 2.0) * 0.5, 0.5, (w - 2.0) * 0.5, 2.6), SfxtUi.CRIMSON_HI)
	elif active:
		draw_rect(Rect2(1.0, 0.5, w - 2.0, 2.4), rim_col.lerp(Color.WHITE, 0.35))
	else:
		draw_line(Vector2(2.0, 2.0), Vector2(w - 2.0, 2.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.20), 1.0)

	# 5. Traveling diagonal metallic sheen sweep on focus / lock
	if _sheen_t >= 0.0 and _sheen_t <= 1.0:
		var sx := lerpf(-w * 0.35, w * 1.25, _sheen_t)
		var sw := 18.0
		var sa := sin(_sheen_t * PI) * 0.32
		draw_polygon(
			PackedVector2Array([
				Vector2(clampf(sx, 2.0, w - 2.0), 2.0),
				Vector2(clampf(sx + sw, 2.0, w - 2.0), 2.0),
				Vector2(clampf(sx + sw - 16.0, 2.0, w - 2.0), h - 2.0),
				Vector2(clampf(sx - 16.0, 2.0, w - 2.0), h - 2.0),
			]),
			PackedColorArray([Color(1, 1, 1, sa), Color(1, 1, 1, sa), Color(1, 1, 1, sa * 0.4), Color(1, 1, 1, sa * 0.4)])
		)


class _CardVignette extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var fade_top := h * 0.52
		# Smooth natural bottom gradient so portraits melt cleanly into the name
		draw_polygon(
			PackedVector2Array([Vector2(0.0, fade_top), Vector2(w, fade_top), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.025, 0.025, 0.035, 0.0),
				Color(0.025, 0.025, 0.035, 0.0),
				Color(0.025, 0.025, 0.035, 0.88),
				Color(0.025, 0.025, 0.035, 0.88),
			])
		)

class_name WarriorCard
extends Control
## Sleek chamfered AAA roster tile (SF6 / Guilty Gear style):
## - High-contrast cropped portrait (cut-in or animated sprite fallback)
## - Forged bronze padlock crest (lock_crest_pixel.png) on locked Gods (zero wall-of-text!)
## - Animated pulsing P1 (cyan-gold) / P2 (ember-crimson) corner brackets & traveling gold sheen

const LOCK_CREST_TEX := preload("res://assets/sprites/ui/lock_crest_pixel.png")
const P1_COLOR := Color(0.32, 0.86, 1.0)
const P2_COLOR := Color(1.0, 0.42, 0.22)
const GOLD := Color(1.0, 0.84, 0.30)

var warrior: WarriorData
var is_unlocked := true
var _p1_state := 0 # 0=none, 1=hover, 2=locked
var _p2_state := 0
var _time := 0.0
var _shake := 0.0
var _portrait_rect: TextureRect
## Card is 118 px wide; 3 px clip inset each side + the 3 px text outline leave ~104 px for the name.
const CARD_NAME_MAX_W := 104.0
var _lock_icon: TextureRect
var _name_lbl: Label
var _tag_p1: Label
var _tag_p2: Label


func _ready() -> void:
	custom_minimum_size = Vector2(118.0, 70.0)
	pivot_offset = Vector2(59.0, 35.0)
	clip_contents = false

	# Clip container for crisp portrait crop inside chamfered frame
	var clip := Control.new()
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.offset_left = 3.0
	clip.offset_top = 3.0
	clip.offset_right = -3.0
	clip.offset_bottom = -3.0
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)

	_portrait_rect = TextureRect.new()
	_portrait_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_rect.offset_bottom = 14.0
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_portrait_rect)

	# Bottom dark gradient strip inside clip so short name stays razor-crisp
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -20.0
	shade.color = Color(0.02, 0.02, 0.035, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(shade)

	_name_lbl = Label.new()
	_name_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_name_lbl.offset_top = -19.0
	_name_lbl.offset_bottom = -1.0
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HudElements.apply_aaa_style(_name_lbl, HudElements.studio_caps(), 10, 3, Vector2(1, 1))
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_name_lbl)

	_lock_icon = TextureRect.new()
	_lock_icon.texture = LOCK_CREST_TEX
	_lock_icon.visible = false
	_lock_icon.offset_left = 39.0
	_lock_icon.offset_top = 8.0
	_lock_icon.offset_right = 79.0
	_lock_icon.offset_bottom = 48.0
	_lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lock_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lock_icon)

	_tag_p1 = Label.new()
	_tag_p1.visible = false
	_tag_p1.offset_left = 4.0
	_tag_p1.offset_top = 1.0
	_tag_p1.offset_right = 56.0
	_tag_p1.offset_bottom = 18.0
	HudElements.apply_aaa_style(_tag_p1, HudElements.kinetic_name(), 12, 4, Vector2(1, 1))
	_tag_p1.add_theme_color_override("font_color", P1_COLOR)
	add_child(_tag_p1)

	_tag_p2 = Label.new()
	_tag_p2.visible = false
	_tag_p2.offset_left = 62.0
	_tag_p2.offset_top = 1.0
	_tag_p2.offset_right = 114.0
	_tag_p2.offset_bottom = 18.0
	_tag_p2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	HudElements.apply_aaa_style(_tag_p2, HudElements.kinetic_name(), 12, 4, Vector2(1, 1))
	_tag_p2.add_theme_color_override("font_color", P2_COLOR)
	add_child(_tag_p2)


func setup(new_warrior: WarriorData, unlocked: bool = true) -> void:
	warrior = new_warrior
	is_unlocked = unlocked
	if new_warrior.cutin_texture != null:
		_portrait_rect.texture = new_warrior.cutin_texture
	elif new_warrior.sprite_frames != null and new_warrior.sprite_frames.has_animation(&"idle"):
		_portrait_rect.texture = new_warrior.sprite_frames.get_frame_texture(&"idle", 0)

	if new_warrior.is_boss and not is_unlocked:
		HudElements.fit_label_text(_name_lbl, "LOCKED", CARD_NAME_MAX_W, 10, 7)
		_name_lbl.add_theme_color_override("font_color", Color(0.62, 0.56, 0.48))
		_portrait_rect.modulate = Color(0.08, 0.07, 0.12, 0.92)
		_lock_icon.visible = true
	else:
		HudElements.fit_label_text(_name_lbl, new_warrior.display_name.to_upper(), CARD_NAME_MAX_W, 10, 7)
		_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54) if new_warrior.is_boss else Color(0.96, 0.93, 0.85))
		_portrait_rect.modulate = Color.WHITE
		_lock_icon.visible = false
	queue_redraw()


func trigger_deny_shake() -> void:
	_shake = 1.0


func set_cursor(p1: int, p2: int) -> void:
	var was_active := (_p1_state > 0 or _p2_state > 0)
	_p1_state = p1
	_p2_state = p2
	var active := (p1 > 0 or p2 > 0)
	_tag_p1.visible = p1 > 0
	_tag_p2.visible = p2 > 0
	_tag_p1.text = "P1" if p1 == 1 else "P1 OK"
	_tag_p2.text = "P2" if p2 == 1 else "P2 OK"
	z_index = 4 if active else 0
	if active and not was_active:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.07, 1.07), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif not active and was_active:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.10)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 4.5)
		rotation_degrees = sin(_time * 60.0) * _shake * 5.0
	else:
		rotation_degrees = 0.0
	if _p1_state > 0 or _p2_state > 0 or _lock_icon.visible:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var is_god := warrior != null and warrior.is_boss
	var active := (_p1_state > 0 or _p2_state > 0)
	var pulse := 0.5 + 0.5 * sin(_time * 7.0)

	# Outer obsidian plate
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.025, 0.025, 0.04, 0.96))
	# Inner subtle warrior accent wash behind portrait
	var bg_col := Color(0.09, 0.06, 0.04, 0.92) if is_god else Color(0.06, 0.075, 0.12, 0.92)
	draw_rect(Rect2(3.0, 3.0, w - 6.0, h - 6.0), bg_col)

	# Border rim
	var rim_col := Color(0.46, 0.36, 0.22, 0.85)
	if is_god:
		rim_col = Color(0.88, 0.68, 0.22, 0.95) if is_unlocked else Color(0.32, 0.26, 0.24, 0.85)
	if active:
		if not is_unlocked:
			rim_col = Color(0.96, 0.28, 0.22)
		elif _p1_state > 0 and _p2_state > 0:
			rim_col = GOLD
		elif _p1_state > 0:
			rim_col = P1_COLOR.lerp(GOLD, 0.35 * pulse)
		else:
			rim_col = P2_COLOR.lerp(GOLD, 0.35 * pulse)
	draw_rect(Rect2(1.5, 1.5, w - 3.0, h - 3.0), rim_col, false, 3.0 if active else 1.8)

	# Animated pulsing corner targeting brackets on active cards!
	if active:
		var br_col := Color(1.0, 0.96, 0.82, 0.78 + 0.22 * pulse) if is_unlocked else Color(1.0, 0.34, 0.26, 0.95)
		var b := 12.0
		var o := -2.0 - pulse * 2.0
		# Top-Left
		draw_line(Vector2(o, o), Vector2(o + b, o), br_col, 2.8)
		draw_line(Vector2(o, o), Vector2(o, o + b), br_col, 2.8)
		# Top-Right
		draw_line(Vector2(w - o, o), Vector2(w - o - b, o), br_col, 2.8)
		draw_line(Vector2(w - o, o), Vector2(w - o, o + b), br_col, 2.8)
		# Bottom-Left
		draw_line(Vector2(o, h - o), Vector2(o + b, h - o), br_col, 2.8)
		draw_line(Vector2(o, h - o), Vector2(o, h - o - b), br_col, 2.8)
		# Bottom-Right
		draw_line(Vector2(w - o, h - o), Vector2(w - o - b, h - o), br_col, 2.8)
		draw_line(Vector2(w - o, h - o), Vector2(w - o, h - o - b), br_col, 2.8)

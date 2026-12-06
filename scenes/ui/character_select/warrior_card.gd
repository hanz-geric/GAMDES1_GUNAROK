class_name WarriorCard
extends Control
## Authentic AAA Arcade Machined Portrait Card (Tekken 8 / SF6 craft — ZERO wireframe glow / AI gradients)
## - Deep dark ink casing with subtle recessed inner bezel shadow so portraits feel physically inset
## - Tight face-focused portrait crop + clean solid matte dark name footer
## - Quiet dark steel resting edge; crisp machined bottom metallic bar + brushed trim + P1/P2 tab on focus

signal card_hovered(card: WarriorCard)
signal card_clicked(card: WarriorCard)

const LOCK_CREST_TEX := preload("res://assets/sprites/ui/lock_crest_pixel.png")

var warrior: WarriorData
var is_unlocked := true
var is_banned := false
var is_random := false
var _p1_state := 0 # 0=none, 1=hover, 2=locked
var _p2_state := 0
var _time := 0.0
var _shake := 0.0
var _clip: Control
var _portrait_rect: TextureRect
var _name_bar: ColorRect
var _lock_icon: TextureRect
var _name_lbl: Label
var _tag_p1: Label
var _tag_p2: Label
var _ban_lbl: Label
var _random_lbl: Label
var _frame_overlay: _CardFrameOverlay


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

	# Neutral dark studio portrait backing
	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.082, 0.084, 0.098, 1.0)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(back)

	# Upper-bust / face-focused portrait crop (zoomed cleanly so faces read clearly!)
	_portrait_rect = TextureRect.new()
	_portrait_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_rect.offset_top = -3.0
	_portrait_rect.offset_bottom = 18.0
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_portrait_rect)

	# Crisp matte obsidian nameplate bar along bottom edge (clean solid studio contrast!)
	_name_bar = ColorRect.new()
	_name_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_name_bar.offset_top = -18.0
	_name_bar.color = Color(0.04, 0.042, 0.052, 0.92)
	_name_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_name_bar)

	_name_lbl = Label.new()
	_name_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_name_lbl.offset_left = 4.0; _name_lbl.offset_right = -4.0
	_name_lbl.offset_top = -18.0; _name_lbl.offset_bottom = -1.0
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	SfxtUi.style_label(_name_lbl, SfxtUi.font_header(), 10, SfxtUi.BONE, 2, Vector2i(0, 1))
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_name_lbl)

	# Foreground machined bezel overlay (drawn OVER the clipped portrait for recessed physical depth!)
	_frame_overlay = _CardFrameOverlay.new(self)
	_frame_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame_overlay)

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
	_tag_p1.offset_left = 2.0; _tag_p1.offset_top = 2.0
	_tag_p1.offset_right = 26.0; _tag_p1.offset_bottom = 16.0
	_tag_p1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_p1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var p1_sb := StyleBoxFlat.new()
	p1_sb.bg_color = SfxtUi.GOLD
	_tag_p1.add_theme_stylebox_override("normal", p1_sb)
	SfxtUi.style_label(_tag_p1, SfxtUi.font_header(), 9, SfxtUi.INK, 0, Vector2i.ZERO)
	_tag_p1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag_p1)

	_tag_p2 = Label.new()
	_tag_p2.visible = false
	_tag_p2.offset_top = 2.0; _tag_p2.offset_bottom = 16.0
	_tag_p2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_p2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var p2_sb := StyleBoxFlat.new()
	p2_sb.bg_color = SfxtUi.CRIMSON
	_tag_p2.add_theme_stylebox_override("normal", p2_sb)
	SfxtUi.style_label(_tag_p2, SfxtUi.font_header(), 9, SfxtUi.BONE, 0, Vector2i.ZERO)
	_tag_p2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag_p2)

	_ban_lbl = Label.new()
	_ban_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ban_lbl.offset_bottom = -14.0
	_ban_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ban_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ban_lbl.text = "BANNED"
	_ban_lbl.visible = false
	_ban_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_ban_lbl, SfxtUi.font_display(), 18, SfxtUi.CRIMSON_HI, 4, Vector2i(1, 2))
	add_child(_ban_lbl)

	_random_lbl = Label.new()
	_random_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_random_lbl.offset_bottom = -16.0
	_random_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_random_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_random_lbl.text = "?"
	_random_lbl.visible = false
	_random_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SfxtUi.style_label(_random_lbl, SfxtUi.font_display(), 36, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
	_clip.add_child(_random_lbl)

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
	var bar_h := 15.0 if compact else 18.0
	_name_bar.offset_top = -bar_h
	_name_lbl.offset_top = -bar_h
	_name_lbl.offset_bottom = -1.0
	var lsz := minf(w, h) * (0.40 if compact else 0.44)
	_lock_icon.position = Vector2((w - lsz) * 0.5, (h - bar_h - lsz) * 0.5)
	_lock_icon.size = Vector2(lsz, lsz)
	var p1_w := 34.0 if _p1_state == 2 else 22.0
	var p2_w := 34.0 if _p2_state == 2 else 22.0
	_tag_p1.offset_right = 2.0 + p1_w
	_tag_p2.offset_left = w - 2.0 - p2_w
	_tag_p2.offset_right = w - 2.0
	if is_random:
		_fit_name(w, compact)
		if _random_lbl != null:
			_random_lbl.offset_bottom = -bar_h
			_random_lbl.add_theme_font_size_override("font_size", 28 if compact else 38)
	elif warrior != null:
		_fit_name(w, compact)


func _fit_name(w: float, compact: bool = false) -> void:
	var max_w := maxf(w - 10.0, 56.0)
	var max_px := 9 if compact else 10
	if is_random:
		SfxtUi.fit_text(_name_lbl, "RANDOM", max_w, max_px, 8)
	elif warrior.is_boss and not is_unlocked:
		SfxtUi.fit_text(_name_lbl, "LOCKED", max_w, max_px, 8)
	else:
		SfxtUi.fit_text(_name_lbl, warrior.display_name.to_upper(), max_w, max_px, 8)


func setup_random() -> void:
	warrior = null
	is_random = true
	is_unlocked = true
	is_banned = false
	_portrait_rect.texture = null
	_lock_icon.visible = false
	if _random_lbl != null:
		_random_lbl.visible = true
		HudElements.apply_metallic_sheen(_random_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.8, 0.65, 0.0, 36.0, 2.0)
	var w := maxf(size.x, custom_minimum_size.x)
	var h := maxf(size.y, custom_minimum_size.y)
	_fit_name(w, h < 68.0)
	_refresh_name_color()
	_redraw_all()


func setup(new_warrior: WarriorData, unlocked: bool = true) -> void:
	warrior = new_warrior
	is_random = false
	is_unlocked = unlocked
	if _random_lbl != null:
		_random_lbl.visible = false
	if new_warrior.cutin_texture != null:
		_portrait_rect.texture = new_warrior.cutin_texture
	elif new_warrior.sprite_frames != null and new_warrior.sprite_frames.has_animation(&"idle"):
		_portrait_rect.texture = new_warrior.sprite_frames.get_frame_texture(&"idle", 0)

	var w := maxf(size.x, custom_minimum_size.x)
	var h := maxf(size.y, custom_minimum_size.y)
	_fit_name(w, h < 68.0)
	if new_warrior.is_boss and not is_unlocked:
		_name_lbl.add_theme_color_override("font_color", Color(0.54, 0.52, 0.48))
		_portrait_rect.modulate = Color(0.08, 0.07, 0.10, 0.92)
		_lock_icon.visible = true
	else:
		_refresh_name_color()
		_portrait_rect.modulate = Color(0.82, 0.82, 0.84, 1.0)
		_lock_icon.visible = false
	_redraw_all()


func _refresh_name_color() -> void:
	var active := (_p1_state > 0 or _p2_state > 0)
	if is_random:
		_name_lbl.add_theme_color_override("font_color", Color.WHITE if active else SfxtUi.GOLD_HI)
		return
	if warrior == null:
		return
	if warrior.is_boss and not is_unlocked:
		_name_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if active else Color(0.54, 0.50, 0.46))
	elif active:
		_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	elif warrior.is_dev:
		_name_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI)
	elif warrior.is_boss:
		_name_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
	else:
		_name_lbl.add_theme_color_override("font_color", Color(0.84, 0.84, 0.86))


func trigger_deny_shake() -> void:
	_shake = 1.0


func set_banned(val: bool) -> void:
	is_banned = val
	if _ban_lbl != null:
		_ban_lbl.visible = val
	if _portrait_rect != null:
		_portrait_rect.modulate = Color(0.24, 0.16, 0.18, 0.90) if val else (Color.WHITE if (_p1_state > 0 or _p2_state > 0) else Color(0.80, 0.80, 0.82, 1.0))
	if val:
		trigger_deny_shake()
	_redraw_all()


func set_cursor(p1: int, p2: int) -> void:
	var was_active := (_p1_state > 0 or _p2_state > 0)
	_p1_state = p1
	_p2_state = p2
	var active := (p1 > 0 or p2 > 0)
	_tag_p1.visible = p1 > 0
	_tag_p2.visible = p2 > 0
	_tag_p1.text = "1P" if p1 == 1 else "1P OK"
	_tag_p2.text = "2P" if p2 == 1 else "2P OK"
	_sync_geometry()
	_refresh_name_color()
	if is_banned:
		_portrait_rect.modulate = Color(0.24, 0.16, 0.18, 0.90)
	elif is_unlocked:
		_portrait_rect.modulate = Color.WHITE if active else Color(0.80, 0.80, 0.82, 1.0)
	_name_bar.color = Color(0.06, 0.055, 0.048, 0.96) if active else Color(0.04, 0.042, 0.052, 0.92)
	z_index = 4 if active else 0
	if active and not was_active:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.045, 1.045), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif not active and was_active:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.08)
	_redraw_all()


func _redraw_all() -> void:
	queue_redraw()
	if _frame_overlay != null:
		_frame_overlay.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 4.5)
		rotation_degrees = sin(_time * 60.0) * _shake * 4.5
	else:
		rotation_degrees = 0.0


func _draw() -> void:
	# Deep solid ink outer casing + subtle drop shadow underneath card
	var w := size.x
	var h := size.y
	draw_rect(Rect2(2.0, 3.0, w, h), Color(0.0, 0.0, 0.0, 0.65))
	draw_rect(Rect2(0.0, 0.0, w, h), SfxtUi.INK)


class _CardFrameOverlay extends Control:
	var _card: WarriorCard

	func _init(owner_card: WarriorCard) -> void:
		_card = owner_card

	func _draw() -> void:
		if _card == null:
			return
		var w := size.x
		var h := size.y
		var is_god := _card.warrior != null and _card.warrior.is_boss
		var is_dev := _card.warrior != null and _card.warrior.is_dev
		var p1 := _card._p1_state
		var p2 := _card._p2_state
		var active := (p1 > 0 or p2 > 0)
		var both := (p1 > 0 and p2 > 0)

		# Subtle physical inner recessed shadow along top & sides so portrait feels inset in dark metal
		draw_rect(Rect2(2.0, 2.0, w - 4.0, 3.0), Color(0.0, 0.0, 0.0, 0.42))
		draw_rect(Rect2(2.0, 2.0, 2.0, h - 4.0), Color(0.0, 0.0, 0.0, 0.30))
		draw_rect(Rect2(w - 4.0, 2.0, 2.0, h - 4.0), Color(0.0, 0.0, 0.0, 0.30))

		if _card.is_banned:
			draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color(0.18, 0.02, 0.03, 0.42))
			draw_line(Vector2(6.0, 6.0), Vector2(w - 6.0, h - 20.0), Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, 0.82), 2.5, true)
			draw_line(Vector2(w - 6.0, 6.0), Vector2(6.0, h - 20.0), Color(SfxtUi.CRIMSON_HI.r, SfxtUi.CRIMSON_HI.g, SfxtUi.CRIMSON_HI.b, 0.82), 2.5, true)
			draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), SfxtUi.CRIMSON, false, 2.0)
			return

		if active:
			var col := SfxtUi.CRIMSON_HI if (not _card.is_unlocked or (p2 > 0 and p1 == 0)) else SfxtUi.GOLD_HI
			# Sleek machined 2px metallic outer trim + bold 3.5px weighted bottom anchor bar
			if both:
				draw_line(Vector2(1.0, 1.0), Vector2(w * 0.5, 1.0), SfxtUi.GOLD_HI, 2.0)
				draw_line(Vector2(1.0, 1.0), Vector2(1.0, h - 1.0), SfxtUi.GOLD_HI, 2.0)
				draw_rect(Rect2(0.0, h - 3.5, w * 0.5, 3.5), SfxtUi.GOLD)
				draw_line(Vector2(w * 0.5, 1.0), Vector2(w - 1.0, 1.0), SfxtUi.CRIMSON_HI, 2.0)
				draw_line(Vector2(w - 1.0, 1.0), Vector2(w - 1.0, h - 1.0), SfxtUi.CRIMSON_HI, 2.0)
				draw_rect(Rect2(w * 0.5, h - 3.5, w * 0.5, 3.5), SfxtUi.CRIMSON)
			else:
				draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), col, false, 2.0)
				draw_rect(Rect2(0.0, h - 3.5, w, 3.5), col)
				# Crisp subtle brushed-silver top catchlight
				draw_line(Vector2(2.0, 2.0), Vector2(w - 2.0, 2.0), Color(1.0, 1.0, 1.0, 0.45), 1.0)
		else:
			# Quiet machined dark-steel bezel resting (subtle tier bar on bottom for Gods/Devs)
			draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.24), false, 1.0)
			if is_dev:
				draw_rect(Rect2(1.0, h - 2.5, w - 2.0, 2.0), Color(SfxtUi.CRIMSON.r, SfxtUi.CRIMSON.g, SfxtUi.CRIMSON.b, 0.72))
			elif _card.is_random or (is_god and _card.is_unlocked):
				draw_rect(Rect2(1.0, h - 2.5, w - 2.0, 2.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.78))

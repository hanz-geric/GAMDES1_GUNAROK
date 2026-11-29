extends Node
## Main scene (GDD Figure 5). Shows one screen at a time inside ScreenHolder,
## owns pausing (GDD Section 8.5), and drives AAA fighting-game diagonal slash
## transitions plus the full Tekken/SF6 VS Loading Screen before every battle.

signal pause_pressed

const SCREENS := {
	&"main_menu": preload("res://scenes/ui/main_menu/main_menu.tscn"),
	&"character_select": preload("res://scenes/ui/character_select/character_select.tscn"),
	&"match": preload("res://scenes/match/match.tscn"),
	&"result": preload("res://scenes/ui/result_screen/result_screen.tscn"),
	&"ending": preload("res://scenes/ui/ending_screen/ending_screen.tscn"),
	&"game_over": preload("res://scenes/ui/game_over_screen/game_over_screen.tscn"),
}

const STAGE_BG_PATHS := {
	&"ancient_arena": "res://assets/sprites/stages/stage_1_ancient_arena.png",
	&"battlefield": "res://assets/sprites/stages/stage_2_battlefield.png",
	&"mythic_summit": "res://assets/sprites/stages/stage_3_mythic_summit.png",
	&"mactan_shore": "res://assets/sprites/stages/stage_mactan_shore.png",
	&"winter_forest": "res://assets/sprites/stages/stage_winter_forest.png",
	&"viking_fjord": "res://assets/sprites/stages/stage_viking_fjord.png",
	&"kyoto_shrine": "res://assets/sprites/stages/stage_kyoto_shrine.png",
	&"great_plains": "res://assets/sprites/stages/stage_great_plains.png",
	&"ayutthaya_ring": "res://assets/sprites/stages/stage_ayutthaya_ring.png",
	&"duat_temple": "res://assets/sprites/stages/stage_duat_temple.png",
}

var _current: Node
var _current_key: StringName = &""
var _transitioning := false
var _transition_layer: TransitionOverlay

@onready var screen_holder: Node = $ScreenHolder
@onready var pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	GameState.screen_requested.connect(_on_screen_requested)
	GameState.run_completed.connect(_on_run_completed)
	GameState.game_over.connect(_on_game_over)
	pause_pressed.connect(pause_menu.open)
	pause_pressed.connect(_on_pause_pressed)
	pause_menu.resume_chosen.connect(_resume)
	pause_menu.restart_chosen.connect(_on_restart_chosen)
	pause_menu.menu_chosen.connect(_on_menu_chosen)

	_transition_layer = TransitionOverlay.new()
	add_child(_transition_layer)

	_swap_screen_immediate(&"main_menu")


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		if event.is_pressed() and not event.is_echo():
			if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p2_light"):
				_transition_layer.request_skip()
		return
	if event.is_action_pressed(&"pause") and _current_key == &"match" and not get_tree().paused:
		get_viewport().set_input_as_handled()
		pause_pressed.emit()


## Connected to GameState.screen_requested. Deferred so the old screen is
## never freed in the middle of its own input or signal handling.
func _on_screen_requested(screen: StringName) -> void:
	_transition_to_screen.call_deferred(screen)


## Connected to GameState.run_completed (GDD 8.5).
func _on_run_completed(_score: int) -> void:
	_transition_to_screen.call_deferred(&"ending")


## Connected to GameState.game_over (GDD 8.5).
func _on_game_over() -> void:
	_transition_to_screen.call_deferred(&"game_over")


func _transition_to_screen(screen: StringName) -> void:
	if _transitioning:
		return
	_transitioning = true
	if screen == &"match":
		# Full Tekken/SF6 VS Loading Screen before every battle!
		var stage_id: StringName = GameState.current_stage()
		var p1: WarriorData = GameState.picks[0]
		var opp: WarriorData = GameState.current_opponent()
		await _transition_layer.play_vs_loading_enter(stage_id, p1, opp, STAGE_BG_PATHS.get(stage_id, ""))
		_swap_screen_immediate(&"match")
		await _transition_layer.play_vs_loading_hold_and_exit()
		_transitioning = false
		GameState.begin_active_match()
	else:
		# Snappy fighting-game diagonal blade slash wipe between UI screens
		await _transition_layer.play_slash_close()
		_swap_screen_immediate(screen)
		await _transition_layer.play_slash_open()
		_transitioning = false


func _swap_screen_immediate(screen: StringName) -> void:
	if _current != null:
		screen_holder.remove_child(_current)
		_current.queue_free()
	var packed: PackedScene = SCREENS[screen]
	_current = packed.instantiate()
	_current_key = screen
	screen_holder.add_child(_current)
	if screen != &"match":
		AudioManager.play_music(&"menu")


## Connected to pause_pressed (GDD 8.5: PauseMenu and the SceneTree).
func _on_pause_pressed() -> void:
	get_tree().paused = true


func _resume() -> void:
	pause_menu.close()
	get_tree().paused = false


func _on_restart_chosen() -> void:
	_resume()
	GameState.restart_match()


func _on_menu_chosen() -> void:
	_resume()
	GameState.go_to_main_menu()


class TransitionOverlay extends CanvasLayer:
	var _root: Control
	var _shutter: SlashShutter
	var _vs_root: Control
	var _vs_bg: TextureRect
	var _vs_fx: VsBackdropFx
	var _p1_bust: TextureRect
	var _p2_bust: TextureRect
	var _vs_label: Label
	var _stage_banner: Label
	var _turf_banner: Label
	var _p1_name: Label
	var _p1_origin: Label
	var _p2_name: Label
	var _p2_origin: Label
	var _load_label: Label
	var _skip_requested := false
	var _vs_elapsed := 0.0
	var _vs_active := false

	func _init() -> void:
		layer = 50
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_root = Control.new()
		_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_root)

		_build_vs_loading_screen()

		_shutter = SlashShutter.new()
		_shutter.set_anchors_preset(Control.PRESET_FULL_RECT)
		_shutter.visible = false
		_root.add_child(_shutter)

	func _build_vs_loading_screen() -> void:
		_vs_root = Control.new()
		_vs_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_vs_root.visible = false
		_vs_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_vs_root)

		_vs_bg = TextureRect.new()
		_vs_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_vs_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_vs_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_vs_bg.pivot_offset = Vector2(640.0, 360.0)
		_vs_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_vs_bg.modulate = Color(0.45, 0.44, 0.50, 1.0)
		_vs_root.add_child(_vs_bg)

		_vs_fx = VsBackdropFx.new()
		_vs_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
		_vs_root.add_child(_vs_fx)

		_p1_bust = TextureRect.new()
		_p1_bust.offset_left = -30.0
		_p1_bust.offset_top = 80.0
		_p1_bust.offset_right = 630.0
		_p1_bust.offset_bottom = 600.0
		_p1_bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_p1_bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_p1_bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_vs_root.add_child(_p1_bust)

		_p2_bust = TextureRect.new()
		_p2_bust.offset_left = 650.0
		_p2_bust.offset_top = 80.0
		_p2_bust.offset_right = 1310.0
		_p2_bust.offset_bottom = 600.0
		_p2_bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_p2_bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_p2_bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_p2_bust.flip_h = true
		_vs_root.add_child(_p2_bust)

		# Top battlefield & match banner
		_stage_banner = Label.new()
		_stage_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_stage_banner.offset_top = 26.0
		_stage_banner.offset_bottom = 62.0
		_stage_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_stage_banner, HudElements.studio_caps(), 18, 6, Vector2(2, 2))
		_stage_banner.add_theme_color_override("font_color", Color(0.98, 0.90, 0.66))
		_vs_root.add_child(_stage_banner)

		_turf_banner = Label.new()
		_turf_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_turf_banner.offset_top = 60.0
		_turf_banner.offset_bottom = 86.0
		_turf_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_turf_banner, HudElements.studio_caps(), 12, 5, Vector2(1, 1))
		_turf_banner.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
		_vs_root.add_child(_turf_banner)

		# Massive forged metallic VS emblem in center
		_vs_label = Label.new()
		_vs_label.text = "VS"
		_vs_label.offset_left = 510.0
		_vs_label.offset_right = 770.0
		_vs_label.offset_top = 278.0
		_vs_label.offset_bottom = 414.0
		_vs_label.pivot_offset = Vector2(130.0, 68.0)
		_vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		HudElements.apply_aaa_style(_vs_label, HudElements.kinetic_display(), 110, 16, Vector2(5, 7))
		HudElements.apply_metallic_sheen(_vs_label, Color(1.0, 0.99, 0.86), Color(1.0, 0.56, 0.16), Color(0.76, 0.12, 0.08), 2.8, 0.85, 0.06, 114.0)
		_vs_root.add_child(_vs_label)

		# Lower-left P1 identity
		_p1_name = Label.new()
		_p1_name.offset_left = 44.0
		_p1_name.offset_right = 590.0
		_p1_name.offset_top = 566.0
		_p1_name.offset_bottom = 626.0
		HudElements.apply_aaa_style(_p1_name, HudElements.kinetic_display(), 46, 11, Vector2(3, 4))
		HudElements.apply_metallic_sheen(_p1_name, Color(1.0, 0.99, 0.90), Color(1.0, 0.84, 0.34), Color(0.78, 0.44, 0.12), 1.8, 0.60, 0.0, 50.0)
		_vs_root.add_child(_p1_name)

		_p1_origin = Label.new()
		_p1_origin.offset_left = 46.0
		_p1_origin.offset_right = 590.0
		_p1_origin.offset_top = 624.0
		_p1_origin.offset_bottom = 650.0
		HudElements.apply_aaa_style(_p1_origin, HudElements.studio_caps(), 13, 5, Vector2(1, 2))
		_p1_origin.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		_vs_root.add_child(_p1_origin)

		# Lower-right Opponent identity
		_p2_name = Label.new()
		_p2_name.offset_left = 690.0
		_p2_name.offset_right = 1236.0
		_p2_name.offset_top = 566.0
		_p2_name.offset_bottom = 626.0
		_p2_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		HudElements.apply_aaa_style(_p2_name, HudElements.kinetic_display(), 46, 11, Vector2(3, 4))
		HudElements.apply_metallic_sheen(_p2_name, Color(1.0, 0.99, 0.90), Color(1.0, 0.84, 0.34), Color(0.78, 0.44, 0.12), 1.8, 0.60, 0.0, 50.0)
		_vs_root.add_child(_p2_name)

		_p2_origin = Label.new()
		_p2_origin.offset_left = 690.0
		_p2_origin.offset_right = 1234.0
		_p2_origin.offset_top = 624.0
		_p2_origin.offset_bottom = 650.0
		_p2_origin.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		HudElements.apply_aaa_style(_p2_origin, HudElements.studio_caps(), 13, 5, Vector2(1, 2))
		_p2_origin.add_theme_color_override("font_color", Color(0.96, 0.84, 0.80))
		_vs_root.add_child(_p2_origin)

		_load_label = Label.new()
		_load_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_load_label.offset_top = -34.0
		_load_label.offset_bottom = -12.0
		_load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_load_label.text = "PREPARING BATTLEFIELD"
		HudElements.apply_aaa_style(_load_label, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
		_load_label.add_theme_color_override("font_color", Color(0.88, 0.82, 0.66, 0.90))
		_vs_root.add_child(_load_label)

	func request_skip() -> void:
		if _vs_active and _vs_elapsed >= 0.55:
			_skip_requested = true

	func _process(delta: float) -> void:
		if _vs_active:
			_vs_elapsed += delta
			var s := 1.04 + _vs_elapsed * 0.025
			_vs_bg.scale = Vector2(s, s)
			_vs_fx.load_progress = clampf(_vs_elapsed / 1.45, 0.0, 1.0)

	func play_slash_close() -> void:
		_shutter.visible = true
		_shutter.progress = 0.0
		_shutter.opening = false
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_method(func(v: float) -> void:
			_shutter.progress = v
			_shutter.queue_redraw()
		, 0.0, 1.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		await tw.finished

	func play_slash_open() -> void:
		_shutter.visible = true
		_shutter.opening = true
		_shutter.progress = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_method(func(v: float) -> void:
			_shutter.progress = v
			_shutter.queue_redraw()
		, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		await tw.finished
		_shutter.visible = false

	func play_vs_loading_enter(stage_id: StringName, p1: WarriorData, opp: WarriorData, bg_path: String) -> void:
		await play_slash_close()
		_skip_requested = false
		_vs_elapsed = 0.0
		_vs_active = true
		_vs_root.visible = true
		_vs_root.modulate.a = 1.0
		_vs_bg.scale = Vector2(1.04, 1.04)
		if bg_path != "" and ResourceLoader.exists(bg_path):
			_vs_bg.texture = load(bg_path) as Texture2D

		if p1 != null:
			_p1_bust.texture = p1.cutin_texture
			_p1_name.text = p1.display_name.to_upper()
			_p1_origin.text = "%s   •   %s" % [p1.homeland.to_upper(), p1.special_name.to_upper()]
			_vs_fx.p1_color = p1.accent_color
		if opp != null:
			_p2_bust.texture = opp.cutin_texture
			_p2_name.text = opp.display_name.to_upper()
			_p2_origin.text = "%s   •   %s" % [opp.homeland.to_upper(), opp.special_name.to_upper()]
			_vs_fx.p2_color = opp.accent_color

		_stage_banner.text = GameState.match_label()
		var turf_notes: Array[String] = []
		if p1 != null:
			var t1 := Balance.home_turf_for(stage_id, p1.id)
			if not t1.is_empty():
				turf_notes.append("%s HOME TURF (%s)" % [p1.display_name.to_upper(), String(t1.get("desc", "")).to_upper()])
		if opp != null and not (GameState.is_arcade() and opp.is_boss):
			var t2 := Balance.home_turf_for(stage_id, opp.id)
			if not t2.is_empty():
				turf_notes.append("%s HOME TURF (%s)" % [opp.display_name.to_upper(), String(t2.get("desc", "")).to_upper()])
		_turf_banner.text = "   |   ".join(turf_notes)
		_turf_banner.visible = not turf_notes.is_empty()

		# Kinetic slam-in for both fighter busts and VS emblem!
		_p1_bust.offset_left = -260.0
		_p1_bust.offset_right = 400.0
		_p2_bust.offset_left = 880.0
		_p2_bust.offset_right = 1540.0
		_vs_label.scale = Vector2(2.4, 2.4)
		_vs_label.modulate.a = 0.0
		_vs_fx.flash = 1.0
		AudioManager.play_sfx(&"intro", -2.0)

		var open_tw := create_tween()
		open_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		open_tw.tween_property(_p1_bust, "offset_left", -30.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p1_bust, "offset_right", 630.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p2_bust, "offset_left", 650.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_p2_bust, "offset_right", 1310.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_vs_label, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		open_tw.parallel().tween_property(_vs_label, "modulate:a", 1.0, 0.16)

		await play_slash_open()

	func play_vs_loading_hold_and_exit() -> void:
		while _vs_elapsed < 1.55 and not _skip_requested:
			await get_tree().process_frame
		await play_slash_close()
		_vs_active = false
		_vs_root.visible = false
		await play_slash_open()


class SlashShutter extends Control:
	var progress := 0.0
	var opening := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var slant := 150.0
		var obsidian := Color(0.02, 0.02, 0.032, 1.0)
		var gold := Color(0.96, 0.76, 0.26, 0.95)
		var crimson := Color(0.86, 0.20, 0.16, 0.95)

		if not opening:
			# Two diagonal blades slam shut from opposite sides to cover screen cleanly
			var reach := (w * 0.5 + slant) * progress
			var lx_top := reach
			var lx_bot := reach - slant
			draw_colored_polygon(PackedVector2Array([
				Vector2(-slant, 0.0), Vector2(lx_top, 0.0), Vector2(lx_bot, h), Vector2(-slant, h),
			]), obsidian)
			draw_line(Vector2(lx_top, 0.0), Vector2(lx_bot, h), gold, 4.0)

			var rx_top := w - reach + slant
			var rx_bot := w - reach
			draw_colored_polygon(PackedVector2Array([
				Vector2(rx_top, 0.0), Vector2(w + slant, 0.0), Vector2(w + slant, h), Vector2(rx_bot, h),
			]), obsidian)
			draw_line(Vector2(rx_top, 0.0), Vector2(rx_bot, h), crimson, 4.0)
		else:
			# Diagonal blades slice open from center out to reveal the new screen
			var gap := (w * 0.5 + slant) * progress
			var lx_top := w * 0.5 + slant * 0.5 - gap
			var lx_bot := w * 0.5 - slant * 0.5 - gap
			if lx_top > -slant:
				draw_colored_polygon(PackedVector2Array([
					Vector2(-slant, 0.0), Vector2(lx_top, 0.0), Vector2(lx_bot, h), Vector2(-slant, h),
				]), obsidian)
				draw_line(Vector2(lx_top, 0.0), Vector2(lx_bot, h), gold, 3.5)

			var rx_top := w * 0.5 + slant * 0.5 + gap
			var rx_bot := w * 0.5 - slant * 0.5 + gap
			if rx_bot < w + slant:
				draw_colored_polygon(PackedVector2Array([
					Vector2(rx_top, 0.0), Vector2(w + slant, 0.0), Vector2(w + slant, h), Vector2(rx_bot, h),
				]), obsidian)
				draw_line(Vector2(rx_top, 0.0), Vector2(rx_bot, h), crimson, 3.5)


class VsBackdropFx extends Control:
	var p1_color := Color(0.32, 0.82, 1.0)
	var p2_color := Color(1.0, 0.42, 0.22)
	var load_progress := 0.0
	var flash := 0.0
	var _time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		flash = maxf(0.0, flash - delta * 3.8)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Diagonal color-split studio clash lighting
		var left_poly := PackedVector2Array([Vector2(0.0, 0.0), Vector2(w * 0.5 + 70.0, 0.0), Vector2(w * 0.5 - 70.0, h), Vector2(0.0, h)])
		var right_poly := PackedVector2Array([Vector2(w * 0.5 + 70.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(w * 0.5 - 70.0, h)])
		draw_polygon(left_poly, PackedColorArray([
			Color(p1_color.r * 0.35, p1_color.g * 0.35, p1_color.b * 0.42, 0.58),
			Color(0.03, 0.03, 0.05, 0.36),
			Color(0.03, 0.03, 0.05, 0.52),
			Color(p1_color.r * 0.25, p1_color.g * 0.25, p1_color.b * 0.32, 0.72),
		]))
		draw_polygon(right_poly, PackedColorArray([
			Color(0.03, 0.03, 0.05, 0.36),
			Color(p2_color.r * 0.38, p2_color.g * 0.32, p2_color.b * 0.30, 0.58),
			Color(p2_color.r * 0.28, p2_color.g * 0.22, p2_color.b * 0.20, 0.72),
			Color(0.03, 0.03, 0.05, 0.52),
		]))

		# Crisp diagonal crimson-gold clash seam down the center
		draw_line(Vector2(w * 0.5 + 70.0, 0.0), Vector2(w * 0.5 - 70.0, h), Color(1.0, 0.84, 0.34, 0.88), 3.5, true)
		draw_line(Vector2(w * 0.5 + 76.0, 0.0), Vector2(w * 0.5 - 64.0, h), Color(1.0, 0.38, 0.18, 0.45), 2.0, true)

		# Cinema letterbox bars top & bottom
		draw_rect(Rect2(0.0, 0.0, w, 92.0), Color(0.02, 0.02, 0.03, 0.78))
		draw_rect(Rect2(0.0, h - 168.0, w, 168.0), Color(0.02, 0.02, 0.03, 0.82))
		draw_line(Vector2(0.0, 92.0), Vector2(w, 92.0), Color(0.92, 0.74, 0.28, 0.42), 1.5)
		draw_line(Vector2(0.0, h - 168.0), Vector2(w, h - 168.0), Color(0.92, 0.74, 0.28, 0.42), 1.5)

		# Sleek forged-gold loading progress bar along the very bottom edge
		draw_rect(Rect2(0.0, h - 6.0, w, 6.0), Color(0.08, 0.08, 0.11, 0.95))
		draw_rect(Rect2(0.0, h - 6.0, w * load_progress, 6.0), Color(0.98, 0.78, 0.26, 1.0))
		draw_rect(Rect2(maxf(0.0, w * load_progress - 24.0), h - 6.0, 24.0, 6.0), Color(1.0, 0.98, 0.88, 1.0))

		if flash > 0.0:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(1.0, 0.96, 0.84, flash * 0.36))

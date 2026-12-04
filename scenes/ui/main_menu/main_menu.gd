extends Control
## Editorial AAA Fighting-Game Main Menu (Tekken 8 / Guilty Gear Strive craft):
## - Uncluttered asymmetric left command column leaving 65% of the screen open for the pixel-art worlds
## - Starts on the iconic Mount Olympus background and smoothly crossfades across all 10 stage maps
## - Subtle cinema Ken Burns camera drift, fine atmospheric motes/weather, and metallic logo sheen
## - Clean slanted Tekken-style command blades with kinetic slide-on-focus (zero boxy AI brackets/widgets!)

const STAGE_CYCLE := [
	{"name": "MOUNT OLYMPUS", "path": "res://assets/background/background.png", "mood": &"olympus", "tint": Color(1.0, 0.84, 0.42)},
	{"name": "ANCIENT ARENA", "path": "res://assets/sprites/stages/stage_1_ancient_arena.png", "mood": &"embers", "tint": Color(1.0, 0.62, 0.28)},
	{"name": "MACTAN SHORELINE", "path": "res://assets/sprites/stages/stage_mactan_shore.png", "mood": &"ocean", "tint": Color(1.0, 0.80, 0.42)},
	{"name": "GANRYUJIMA SHRINE", "path": "res://assets/sprites/stages/stage_kyoto_shrine.png", "mood": &"sakura", "tint": Color(1.0, 0.72, 0.82)},
	{"name": "KATTEGAT FJORD", "path": "res://assets/sprites/stages/stage_viking_fjord.png", "mood": &"snow", "tint": Color(0.78, 0.90, 1.0)},
	{"name": "BLACK HILLS PLAINS", "path": "res://assets/sprites/stages/stage_great_plains.png", "mood": &"sand", "tint": Color(1.0, 0.76, 0.36)},
	{"name": "AYUTTHAYA RING", "path": "res://assets/sprites/stages/stage_ayutthaya_ring.png", "mood": &"sand", "tint": Color(1.0, 0.82, 0.36)},
	{"name": "KARELIAN SNOWFIELDS", "path": "res://assets/sprites/stages/stage_winter_forest.png", "mood": &"snow", "tint": Color(0.86, 0.95, 1.0)},
	{"name": "HALLS OF DUAT", "path": "res://assets/sprites/stages/stage_duat_temple.png", "mood": &"sand", "tint": Color(0.98, 0.78, 0.30)},
	{"name": "SCORCHED BATTLEFIELD", "path": "res://assets/sprites/stages/stage_2_battlefield.png", "mood": &"embers", "tint": Color(1.0, 0.46, 0.22)},
	{"name": "MYTHIC SUMMIT", "path": "res://assets/sprites/stages/stage_3_mythic_summit.png", "mood": &"olympus", "tint": Color(0.74, 0.88, 1.0)},
]

const MODE_DESCS := [
	"8-STAGE GAUNTLET  •  DEFEAT & UNLOCK THE MYTHIC GODS",
	"LOCAL 1V1 DUEL  •  CUSTOM FIGHTER & STAGE SELECT",
	"TEKKEN 3V3 TAG  •  SWITCH FIGHTERS MID-MATCH (Q / \\)",
	"4 MYTHIC GODS BACK-TO-BACK  •  ANUBIS, SUSANOO, THOR, ZEUS",
	"ONE CONTINUOUS LIFE  •  DEFEAT AS MANY CHALLENGERS AS YOU CAN",
	"INFINITE HP & METER  •  CUSTOM DUMMY & COMBO LAB",
	"REMAP P1 & P2 KEYBINDS, CONTROLLERS & FIGHTSTICKS",
	"RETURN TO DESKTOP",
]

const CYCLE_HOLD_TIME := 9.0
const CROSSFADE_TIME := 1.5

const _LOGO_SHEEN_SHADER := """shader_type canvas_item;
uniform float sheen_speed = 0.58;
uniform float sheen_strength = 0.34;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.02) {
		discard;
	}
	float sweep = mod(TIME * sheen_speed, 3.8) - 0.6;
	float diag = UV.x - UV.y * 0.42;
	float band = exp(-pow((diag - sweep) * 7.5, 2.0));
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float mask = smoothstep(0.18, 0.44, lum);
	vec3 col = tex.rgb + vec3(1.0, 0.97, 0.88) * band * sheen_strength * mask;
	COLOR = vec4(col, tex.a) * COLOR;
}
"""

var _sounds_on := false
var _locked := false
var _time := 0.0
var _cycle_timer := 0.0
var _map_index := 0
var _bg_textures: Array[Texture2D] = []
var _bg_next: TextureRect
var _fade_tween: Tween
var _scrim: EditorialScrim
var _map_label: Label
var _desc_label: Label
var _buttons: Array[Button] = []
var _blades: Array[MenuBlade] = []
var _focused_idx := 0
var _default_footer := ""

@onready var background_tex: TextureRect = $Background
@onready var logo_tex: TextureRect = $"Gunarok Title"
@onready var tagline_lbl: Label = $Tagline
@onready var buttons_box: VBoxContainer = $Buttons
@onready var arcade_button: Button = $Buttons/ArcadeButton
@onready var versus_button: Button = $Buttons/VersusButton
@onready var tag_button: Button = $Buttons/TagButton
@onready var god_rush_button: Button = $Buttons/GodRushButton
@onready var survival_button: Button = $Buttons/SurvivalButton
@onready var training_button: Button = $Buttons/TrainingButton
@onready var controls_button: Button = $Buttons/ControlsButton
@onready var quit_button: Button = $Buttons/QuitButton
@onready var footer_lbl: Label = $Footer


func _ready() -> void:
	_default_footer = footer_lbl.text
	_load_stage_textures()
	_setup_background_and_scrim()
	_setup_editorial_typography()
	_setup_tekken_menu_blades()
	_play_intro_sweep()
	GameState.dual_keyboard_changed.connect(_on_dual_keyboard_changed)
	GameState.controls_changed.connect(_refresh_footer_status)
	_refresh_footer_status()
	arcade_button.grab_focus.call_deferred()
	_enable_sounds.call_deferred()


func _exit_tree() -> void:
	if GameState.dual_keyboard_changed.is_connected(_on_dual_keyboard_changed):
		GameState.dual_keyboard_changed.disconnect(_on_dual_keyboard_changed)
	if GameState.controls_changed.is_connected(_refresh_footer_status):
		GameState.controls_changed.disconnect(_refresh_footer_status)


func _on_dual_keyboard_changed(_active: bool) -> void:
	_refresh_footer_status()


func _refresh_footer_status() -> void:
	var pads := Input.get_connected_joypads()
	var pad_str := "   •   PADS: %d CONNECTED" % pads.size() if not pads.is_empty() else ""
	var active := GameState.is_dual_keyboard_active()
	if active:
		footer_lbl.text = "DUAL KEYBOARD ACTIVE   •   BOTH P1 & P2: WASD + U I O P 0   •   Q/E TAG"
		footer_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 0.96))
	else:
		footer_lbl.text = _default_footer + pad_str
		footer_lbl.add_theme_color_override("font_color", Color(0.76, 0.74, 0.70, 0.78))


func _load_stage_textures() -> void:
	for entry in STAGE_CYCLE:
		var path: String = entry["path"]
		var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else background_tex.texture
		_bg_textures.append(tex)


func _setup_background_and_scrim() -> void:
	background_tex.pivot_offset = Vector2(640.0, 360.0)
	background_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_bg_next = TextureRect.new()
	_bg_next.name = "BackgroundNext"
	_bg_next.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_next.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_next.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_next.pivot_offset = Vector2(640.0, 360.0)
	_bg_next.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_next.modulate.a = 0.0
	add_child(_bg_next)
	move_child(_bg_next, background_tex.get_index() + 1)

	# Filmic left-side editorial shadow + crisp subtle atmospheric motes (NO fake circles/clouds!)
	_scrim = EditorialScrim.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.set_mood(STAGE_CYCLE[0]["mood"], STAGE_CYCLE[0]["tint"])
	add_child(_scrim)
	move_child(_scrim, _bg_next.get_index() + 1)


func _setup_editorial_typography() -> void:
	logo_tex.pivot_offset = Vector2(255.0, 99.0)
	logo_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sh := Shader.new()
	sh.code = _LOGO_SHEEN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	logo_tex.material = mat

	HudElements.apply_aaa_style(tagline_lbl, HudElements.studio_caps(), 12, 4, Vector2(1, 2))
	tagline_lbl.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68, 0.90))

	HudElements.apply_aaa_style(footer_lbl, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	footer_lbl.add_theme_color_override("font_color", Color(0.76, 0.74, 0.70, 0.78))

	# Clean 1-line mode descriptor directly beneath the menu blades
	_desc_label = Label.new()
	_desc_label.offset_left = 72.0
	_desc_label.offset_top = 636.0
	_desc_label.offset_right = 860.0
	_desc_label.offset_bottom = 660.0
	_desc_label.clip_text = true
	_desc_label.text = MODE_DESCS[0]
	HudElements.apply_aaa_style(_desc_label, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	_desc_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.90))
	add_child(_desc_label)

	# Clean pure editorial stage title on bottom-right (zero box!)
	var stage_kicker := Label.new()
	stage_kicker.offset_left = 860.0
	stage_kicker.offset_right = 1236.0
	stage_kicker.offset_top = 630.0
	stage_kicker.offset_bottom = 648.0
	stage_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stage_kicker.text = "STAGE PREVIEW  [LEFT / RIGHT]"
	HudElements.apply_aaa_style(stage_kicker, HudElements.studio_caps(), 10, 2, Vector2(1, 1))
	stage_kicker.add_theme_color_override("font_color", Color(0.86, 0.74, 0.44, 0.88))
	add_child(stage_kicker)

	_map_label = Label.new()
	_map_label.offset_left = 860.0
	_map_label.offset_right = 1236.0
	_map_label.offset_top = 648.0
	_map_label.offset_bottom = 682.0
	_map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_map_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_map_label.text = STAGE_CYCLE[0]["name"]
	HudElements.apply_aaa_style(_map_label, HudElements.kinetic_name(), 22, 2, Vector2(2, 2))
	_map_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90, 0.96))
	add_child(_map_label)

func _setup_tekken_menu_blades() -> void:
	_buttons = [arcade_button, versus_button, tag_button, god_rush_button, survival_button, training_button, controls_button, quit_button]
	var titles: Array[String] = [
		"ARCADE", "2-PLAYER VERSUS", "3V3 TAG BATTLE",
		"GOD RUSH", "ENDLESS SURVIVAL", "TRAINING LAB", "CONTROLS & PADS", "QUIT",
	]
	var empty_sb := StyleBoxEmpty.new()

	for i in _buttons.size():
		var btn: Button = _buttons[i]
		btn.text = ""
		btn.flat = true
		btn.custom_minimum_size = Vector2(430.0, 40.0)
		btn.clip_contents = false
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", empty_sb)
		btn.add_theme_stylebox_override("pressed", empty_sb)
		btn.add_theme_stylebox_override("focus", empty_sb)
		btn.add_theme_stylebox_override("disabled", empty_sb)

		var blade := MenuBlade.new(titles[i], i == _buttons.size() - 1)
		blade.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(blade)
		_blades.append(blade)

		btn.focus_entered.connect(_on_button_focused.bind(i))
		btn.mouse_entered.connect(btn.grab_focus)

	arcade_button.pressed.connect(_confirm_mode.bind(GameState.ARCADE))
	versus_button.pressed.connect(_confirm_mode.bind(GameState.VERSUS))
	tag_button.pressed.connect(_confirm_mode.bind(GameState.TAG_TEAM))
	god_rush_button.pressed.connect(_confirm_mode.bind(GameState.GOD_RUSH))
	survival_button.pressed.connect(_confirm_mode.bind(GameState.SURVIVAL))
	training_button.pressed.connect(_confirm_mode.bind(GameState.TRAINING))
	controls_button.pressed.connect(_on_controls_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


func _play_intro_sweep() -> void:
	logo_tex.modulate.a = 0.0
	logo_tex.offset_left = 26.0
	logo_tex.offset_right = 536.0
	tagline_lbl.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(logo_tex, "modulate:a", 1.0, 0.28)
	tw.parallel().tween_property(logo_tex, "offset_left", 54.0, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(logo_tex, "offset_right", 564.0, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(tagline_lbl, "modulate:a", 1.0, 0.22)

	for i in _blades.size():
		var blade: MenuBlade = _blades[i]
		blade.modulate.a = 0.0
		blade.position.x = -36.0
		var btw := create_tween()
		btw.tween_interval(0.10 + float(i) * 0.06)
		btw.tween_property(blade, "modulate:a", 1.0, 0.22)
		btw.parallel().tween_property(blade, "position:x", 16.0 if i == 0 else 0.0, 0.26).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	_cycle_timer += delta

	# Slow, natural cinema Ken Burns drift across Mount Olympus & cycled stages
	var kb_s := 1.06 + 0.03 * sin(_time * 0.22)
	var kb_x := sin(_time * 0.16) * 18.0
	var kb_y := cos(_time * 0.13) * 6.0
	background_tex.scale = Vector2(kb_s, kb_s)
	background_tex.position = Vector2(kb_x, kb_y)
	if _bg_next.modulate.a > 0.001:
		var kb2_s := 1.08 - 0.025 * sin(_time * 0.20)
		_bg_next.scale = Vector2(kb2_s, kb2_s)
		_bg_next.position = Vector2(-kb_x * 0.7, -kb_y * 0.7)

	# Very subtle editorial logo breath (grounded, never bouncy!)
	var ls := 1.0 + 0.012 * sin(_time * 1.4)
	logo_tex.scale = Vector2(ls, ls)

	if _cycle_timer >= CYCLE_HOLD_TIME:
		_switch_map((_map_index + 1) % STAGE_CYCLE.size())


func _unhandled_input(event: InputEvent) -> void:
	if _locked or not (event.is_pressed() and not event.is_echo()):
		return
	if event.is_action_pressed(&"p1_jump") or (event is InputEventKey and event.keycode == KEY_W):
		get_viewport().set_input_as_handled()
		var prev_idx := (_focused_idx - 1 + _buttons.size()) % _buttons.size()
		_buttons[prev_idx].grab_focus()
	elif event.is_action_pressed(&"p1_crouch") or (event is InputEventKey and event.keycode == KEY_S):
		get_viewport().set_input_as_handled()
		var next_idx := (_focused_idx + 1) % _buttons.size()
		_buttons[next_idx].grab_focus()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"p1_left"):
		get_viewport().set_input_as_handled()
		_switch_map((_map_index - 1 + STAGE_CYCLE.size()) % STAGE_CYCLE.size())
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"p1_right"):
		get_viewport().set_input_as_handled()
		_switch_map((_map_index + 1) % STAGE_CYCLE.size())


func _switch_map(next_idx: int) -> void:
	_cycle_timer = 0.0
	_map_index = next_idx
	var info: Dictionary = STAGE_CYCLE[next_idx]
	var next_tex: Texture2D = _bg_textures[next_idx]
	if _fade_tween != null:
		_fade_tween.kill()
		if _bg_next.modulate.a > 0.45 and _bg_next.texture != null:
			background_tex.texture = _bg_next.texture
		_bg_next.modulate.a = 0.0

	_bg_next.texture = next_tex
	_bg_next.modulate.a = 0.0
	_scrim.set_mood(info["mood"], info["tint"])

	_map_label.text = String(info["name"])
	_map_label.modulate.a = 0.0
	var ltw := create_tween()
	ltw.tween_property(_map_label, "modulate:a", 1.0, 0.40)

	_fade_tween = create_tween()
	_fade_tween.tween_property(_bg_next, "modulate:a", 1.0, CROSSFADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(func() -> void:
		background_tex.texture = next_tex
		_bg_next.modulate.a = 0.0
	)


func _enable_sounds() -> void:
	_sounds_on = true


func _on_button_focused(idx: int) -> void:
	_focused_idx = idx
	_desc_label.text = MODE_DESCS[idx]
	for i in _blades.size():
		_blades[i].set_focused(i == idx)
	if _sounds_on:
		AudioManager.play_sfx(&"ui_move")


func _confirm_mode(mode: int) -> void:
	if _locked:
		return
	_locked = true
	AudioManager.play_sfx(&"ui_confirm")
	_blades[_focused_idx].trigger_confirm_flash()
	# Crisp 0.16s confirm beat before Main's diagonal slash transition cuts to Character Select!
	await get_tree().create_timer(0.16).timeout
	GameState.start_mode(mode)


func _on_arcade_pressed() -> void:
	_confirm_mode(GameState.ARCADE)


func _on_versus_pressed() -> void:
	_confirm_mode(GameState.VERSUS)


func _on_controls_pressed() -> void:
	if _locked:
		return
	_locked = true
	for b in _buttons:
		b.disabled = true
	AudioManager.play_sfx(&"ui_confirm")
	var cm := ControlsMenu.new()
	add_child(cm)
	cm.closed.connect(func():
		for b in _buttons:
			b.disabled = false
		_locked = false
		controls_button.grab_focus.call_deferred()
	)


func _on_quit_pressed() -> void:
	if _locked:
		return
	_locked = true
	AudioManager.play_sfx(&"ui_back")
	get_tree().quit()


class MenuBlade extends Control:
	var title_text := ""
	var is_quit := false
	var focused := false
	var _flash := 0.0
	var _lbl: Label
	var _slide_tw: Tween

	func _init(text: String, quit_style: bool = false) -> void:
		title_text = text
		is_quit = quit_style
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		_lbl = Label.new()
		_lbl.offset_left = 22.0
		_lbl.offset_right = 410.0
		_lbl.offset_top = 0.0
		_lbl.offset_bottom = 42.0
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.text = title_text
		HudElements.apply_aaa_style(_lbl, HudElements.kinetic_name(), 25, 2, Vector2(2, 3))
		_lbl.add_theme_color_override("font_color", Color(0.84, 0.85, 0.88, 0.78))
		add_child(_lbl)

	func set_focused(is_on: bool) -> void:
		focused = is_on
		if _slide_tw != null:
			_slide_tw.kill()
		_slide_tw = create_tween()
		_slide_tw.tween_property(self, "position:x", 14.0 if is_on else 0.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_lbl.material = null
		if is_on:
			_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.78) if is_quit else Color(1.0, 0.94, 0.72))
		else:
			_lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88, 0.74))
		queue_redraw()

	func trigger_confirm_flash() -> void:
		_flash = 1.0

	func _process(delta: float) -> void:
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 5.0)
			queue_redraw()

	func _draw() -> void:
		if not focused:
			return
		var w := 360.0
		var h := size.y
		var accent := Color(0.92, 0.34, 0.24, 1.0) if is_quit else Color(0.94, 0.76, 0.28, 1.0)
		# Clean flat subtle dark-iron backing + sharp vertical accent marker + crisp bottom rule
		draw_rect(Rect2(0.0, 2.0, w, h - 4.0), Color(0.05, 0.055, 0.075, 0.84).lerp(Color(1.0, 0.95, 0.80, 0.85), _flash * 0.6))
		draw_rect(Rect2(0.0, 2.0, 4.0, h - 4.0), accent)
		draw_line(Vector2(0.0, h - 2.0), Vector2(w, h - 2.0), Color(accent.r, accent.g, accent.b, 0.65), 1.5)


class EditorialScrim extends Control:
	var mood: StringName = &"olympus"
	var tint := Color(1.0, 0.84, 0.42)
	var _cur_tint := Color(1.0, 0.84, 0.42)
	var _time := 0.0
	var _motes: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 20261130
		for i in 44:
			_motes.append({
				"pos": Vector2(_rng.randf_range(0.0, 1280.0), _rng.randf_range(0.0, 720.0)),
				"spd": _rng.randf_range(16.0, 48.0),
				"sz": _rng.randf_range(1.8, 3.2),
				"ph": _rng.randf_range(0.0, TAU),
			})

	func set_mood(new_mood: StringName, new_tint: Color) -> void:
		mood = new_mood
		tint = new_tint

	func _process(delta: float) -> void:
		_time += delta
		_cur_tint = _cur_tint.lerp(tint, clampf(delta * 2.5, 0.0, 1.0))
		for m in _motes:
			var p: Vector2 = m["pos"]
			var spd: float = float(m["spd"])
			var ph: float = float(m["ph"])
			if mood == &"snow":
				p.y += spd * 0.9 * delta
				p.x += (sin(_time * 1.8 + ph) * 18.0 - 16.0) * delta
			elif mood == &"sakura":
				p.y += spd * 0.65 * delta
				p.x += (sin(_time * 2.2 + ph) * 28.0 + 22.0) * delta
			elif mood == &"sand":
				p.x += spd * 1.0 * delta
				p.y += sin(_time * 1.6 + ph) * 10.0 * delta
			else:
				p.y -= spd * 0.72 * delta
				p.x += sin(_time * 1.5 + ph) * 12.0 * delta
			if p.y < -8.0: p.y = 728.0; p.x = _rng.randf_range(0.0, 1280.0)
			elif p.y > 728.0: p.y = -8.0; p.x = _rng.randf_range(0.0, 1280.0)
			if p.x < -8.0: p.x = 1288.0
			elif p.x > 1288.0: p.x = -8.0
			m["pos"] = p
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Clean filmic left-edge editorial gradient (keeps Mount Olympus & stages bright & crisp on right 65%!)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(720.0, 0.0), Vector2(560.0, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.02, 0.022, 0.038, 0.80), Color(0.02, 0.022, 0.038, 0.0),
				Color(0.02, 0.022, 0.038, 0.0), Color(0.02, 0.022, 0.038, 0.86),
			])
		)
		# Subtle bottom cinema rail shadow for footer & stage name readability
		draw_polygon(
			PackedVector2Array([Vector2(0.0, h - 92.0), Vector2(w, h - 92.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.015, 0.015, 0.025, 0.0), Color(0.015, 0.015, 0.025, 0.0),
				Color(0.015, 0.015, 0.025, 0.68), Color(0.015, 0.015, 0.025, 0.68),
			])
		)
		# Fine crisp 2-3px pixel-art atmosphere motes (embers / snow / sakura / dust)
		for m in _motes:
			var p: Vector2 = m["pos"]
			var sz: float = float(m["sz"])
			var tw := 0.45 + 0.55 * sin(_time * 3.8 + float(m["ph"]))
			var col := Color(_cur_tint.r, _cur_tint.g, _cur_tint.b, 0.55 * tw)
			if mood == &"sakura":
				draw_rect(Rect2(floorf(p.x), floorf(p.y), sz * 1.6, sz * 0.85), Color(1.0, 0.76, 0.86, 0.72 * tw))
			elif mood == &"snow":
				draw_rect(Rect2(floorf(p.x), floorf(p.y), sz, sz), Color(0.95, 0.98, 1.0, 0.65 * tw))
			else:
				draw_rect(Rect2(floorf(p.x), floorf(p.y), sz, sz), col)

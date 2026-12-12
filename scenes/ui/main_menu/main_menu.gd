extends Control
## Clean Editorial AAA Main Menu (Tekken 8 / Street Fighter 6 / Victory Screen craft):
## - ZERO opaque black wall, ZERO boxes covering the map previews!
## - Full-bleed Mount Olympus + 10 cycling stage worlds with feather-soft left vignette only
## - Airy, bold open typography menu items with crisp gold/crimson focus glide
## - Clean floating stage preview name on bottom-right (clickable + Left/Right)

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
	{"name": "THERMOPYLAE PASS", "path": "res://assets/sprites/stages/stage_thermopylae_pass.png", "mood": &"embers", "tint": Color(1.0, 0.64, 0.28)},
	{"name": "STRAIT OF MAGELLAN", "path": "res://assets/sprites/stages/stage_magellan_strait.png", "mood": &"ocean", "tint": Color(0.74, 0.90, 1.0)},
	{"name": "MONGOL STEPPE", "path": "res://assets/sprites/stages/stage_mongol_steppe.png", "mood": &"sand", "tint": Color(1.0, 0.68, 0.30)},
	{"name": "WU WAR PAVILION", "path": "res://assets/sprites/stages/stage_wu_pavilion.png", "mood": &"sakura", "tint": Color(0.84, 0.96, 0.78)},
	{"name": "WHITECHAPEL ALLEY", "path": "res://assets/sprites/stages/stage_whitechapel_alley.png", "mood": &"snow", "tint": Color(0.68, 0.78, 0.92)},
	{"name": "ORLEANS RAMPARTS", "path": "res://assets/sprites/stages/stage_orleans_ramparts.png", "mood": &"olympus", "tint": Color(1.0, 0.82, 0.42)},
	{"name": "MONTE CASSINO", "path": "res://assets/sprites/stages/stage_monte_cassino.png", "mood": &"embers", "tint": Color(1.0, 0.54, 0.26)},
	{"name": "SUNKEN ATLANTIS", "path": "res://assets/sprites/stages/stage_sunken_atlantis.png", "mood": &"ocean", "tint": Color(0.42, 0.96, 0.94)},
	{"name": "ASGARD BIFROST", "path": "res://assets/sprites/stages/stage_asgard_bifrost.png", "mood": &"olympus", "tint": Color(0.62, 0.96, 0.86)},
	{"name": "TAKAMAGAHARA STORM", "path": "res://assets/sprites/stages/stage_takamagahara_storm.png", "mood": &"ocean", "tint": Color(0.54, 0.88, 1.0)},
]

const MODE_DESCS := [
	"8-STAGE GAUNTLET  •  DEFEAT & UNLOCK THE 5 MYTHIC GODS",
	"1P VS CPU OR LOCAL 2P DUEL  •  CUSTOM FIGHTER & STAGE SELECT",
	"3V3 TAG BATTLE  •  SWITCH FIGHTERS MID-MATCH (Q / \\)",
	"ONLINE & LAN ROLLBACK MULTIPLAYER  •  LAN, ROOM CODES & TOURNAMENT",
	"COMPETITIVE TOURNAMENT  •  DRAFT BANS, RACE TO 2-5, NO GODS OR HOME TURF",
	"5 MYTHIC GODS BACK-TO-BACK  •  ANUBIS, SUSANOO, POSEIDON, THOR, ZEUS",
	"ONE CONTINUOUS LIFE  •  CLIMB THE ALL-TIME STREAK",
	"INFINITE HP & METER  •  CUSTOM DUMMY & COMBO LAB",
	"REMAP P1 & P2 KEYBINDS, GAMEPADS & FIGHTSTICKS",
	"RETURN TO DESKTOP",
]

const CYCLE_HOLD_TIME := 9.0
const CROSSFADE_TIME := 1.4

const _LOGO_SHEEN_SHADER := """shader_type canvas_item;
uniform float sheen_speed = 0.52;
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
var _scrim: OpenScrim
var _map_kicker: Label
var _map_label: Label
var _desc_label: Label
var _buttons: Array[Button] = []
var _items: Array[MenuItem] = []
var _focused_idx := 0
var _default_footer := ""

@onready var background_tex: TextureRect = $Background
@onready var logo_tex: TextureRect = $"Gunarok Title"
@onready var tagline_lbl: Label = $Tagline
@onready var buttons_box: VBoxContainer = $Buttons
@onready var arcade_button: Button = $Buttons/ArcadeButton
@onready var versus_button: Button = $Buttons/VersusButton
@onready var tag_button: Button = $Buttons/TagButton
@onready var online_button: Button = $Buttons/OnlineButton
@onready var tournament_button: Button = $Buttons/TournamentButton
@onready var god_rush_button: Button = $Buttons/GodRushButton
@onready var survival_button: Button = $Buttons/SurvivalButton
@onready var training_button: Button = $Buttons/TrainingButton
@onready var controls_button: Button = $Buttons/ControlsButton
@onready var quit_button: Button = $Buttons/QuitButton
@onready var footer_lbl: Label = $Footer


func _ready() -> void:
	_default_footer = ""
	_load_stage_textures()
	_setup_background_and_scrim()
	_setup_editorial_layout()
	_setup_menu_items()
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
	if GameState.is_dual_keyboard_active():
		footer_lbl.text = "DUAL KEYBOARD ACTIVE"
		footer_lbl.add_theme_color_override("font_color", SfxtUi.GOLD_HI)
	elif not pads.is_empty():
		footer_lbl.text = "PADS: %d CONNECTED" % pads.size()
		footer_lbl.add_theme_color_override("font_color", Color(0.78, 0.76, 0.72, 0.80))
	else:
		footer_lbl.text = ""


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

	# Feather-soft transparent left vignette ONLY — leaves Mount Olympus & all stages bright and unobstructed!
	_scrim = OpenScrim.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.set_mood(STAGE_CYCLE[0]["mood"], STAGE_CYCLE[0]["tint"])
	add_child(_scrim)
	move_child(_scrim, _bg_next.get_index() + 1)


func _setup_editorial_layout() -> void:
	logo_tex.offset_left = 50.0
	logo_tex.offset_top = 34.0
	logo_tex.offset_right = 514.0
	logo_tex.offset_bottom = 210.0
	logo_tex.pivot_offset = Vector2(232.0, 88.0)
	logo_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sh := Shader.new()
	sh.code = _LOGO_SHEEN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	logo_tex.material = mat

	tagline_lbl.offset_left = 58.0
	tagline_lbl.offset_top = 208.0
	tagline_lbl.offset_right = 620.0
	tagline_lbl.offset_bottom = 232.0
	tagline_lbl.text = "HISTORY'S GREATEST WARRIORS  •  ONE ARENA"
	SfxtUi.style_label(tagline_lbl, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 3, Vector2i(1, 2))

	buttons_box.offset_left = 54.0
	buttons_box.offset_top = 236.0
	buttons_box.offset_right = 444.0
	buttons_box.offset_bottom = 618.0
	buttons_box.add_theme_constant_override("separation", 2)

	# Quiet 1px architectural brushed-silver rail behind the left edge of the menu list
	var rail := ColorRect.new()
	rail.offset_left = 54.0; rail.offset_right = 55.0
	rail.offset_top = 250.0; rail.offset_bottom = 602.0
	rail.color = Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.22)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)
	move_child(rail, buttons_box.get_index())

	# Keep left rail clean with zero explanatory mode blurb underneath
	_desc_label = null

	footer_lbl.offset_left = 56.0
	footer_lbl.offset_right = -390.0
	footer_lbl.offset_top = -38.0
	footer_lbl.offset_bottom = -14.0
	SfxtUi.style_label(footer_lbl, SfxtUi.font_meta(), 13, Color(0.84, 0.82, 0.78, 0.88), 3, Vector2i(1, 1))

	# Clean floating bottom-right Stage Preview indicator (clickable to cycle!)
	_map_kicker = Label.new()
	_map_kicker.offset_left = 840.0; _map_kicker.offset_right = 1228.0
	_map_kicker.offset_top = 622.0; _map_kicker.offset_bottom = 644.0
	_map_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_map_kicker.text = "STAGE 01 / %02d" % STAGE_CYCLE.size()
	SfxtUi.style_label(_map_kicker, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 3, Vector2i(1, 1))
	add_child(_map_kicker)

	_map_label = Label.new()
	_map_label.offset_left = 780.0; _map_label.offset_right = 1228.0
	_map_label.offset_top = 644.0; _map_label.offset_bottom = 686.0
	_map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_map_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_map_label.text = "‹  %s  ›" % String(STAGE_CYCLE[0]["name"])
	_map_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_map_label.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			AudioManager.play_sfx(&"ui_move")
			_switch_map((_map_index + 1) % STAGE_CYCLE.size())
	)
	SfxtUi.style_label(_map_label, SfxtUi.font_display(), 26, SfxtUi.BONE, 4, Vector2i(2, 3))
	add_child(_map_label)


func _setup_menu_items() -> void:
	_buttons = [arcade_button, versus_button, tag_button, online_button, tournament_button, god_rush_button, survival_button, training_button, controls_button, quit_button]
	var titles: Array[String] = [
		"ARCADE", "VERSUS MODE", "3V3 TAG BATTLE", "ONLINE / LAN", "TOURNAMENT",
		"GOD RUSH", "ENDLESS SURVIVAL", "TRAINING LAB", "CONTROLS & PADS", "QUIT",
	]
	var empty_sb := StyleBoxEmpty.new()

	for i in _buttons.size():
		var btn: Button = _buttons[i]
		btn.text = ""
		btn.flat = true
		btn.custom_minimum_size = Vector2(390.0, 36.0)
		btn.clip_contents = false
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(st, empty_sb)

		var item := MenuItem.new(i + 1, titles[i], i == _buttons.size() - 1)
		item.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(item)
		_items.append(item)

		btn.focus_entered.connect(_on_button_focused.bind(i))
		btn.mouse_entered.connect(btn.grab_focus)

	arcade_button.pressed.connect(_confirm_mode.bind(GameState.ARCADE))
	versus_button.pressed.connect(_confirm_mode.bind(GameState.VERSUS))
	tag_button.pressed.connect(_confirm_mode.bind(GameState.TAG_TEAM))
	online_button.pressed.connect(_on_online_pressed)
	tournament_button.pressed.connect(_on_tournament_pressed)
	god_rush_button.pressed.connect(_confirm_mode.bind(GameState.GOD_RUSH))
	survival_button.pressed.connect(_confirm_mode.bind(GameState.SURVIVAL))
	training_button.pressed.connect(_confirm_mode.bind(GameState.TRAINING))
	controls_button.pressed.connect(_on_controls_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	if OS.has_feature("web"):
		quit_button.visible = false
		quit_button.disabled = true
		quit_button.focus_mode = Control.FOCUS_NONE


func _play_intro_sweep() -> void:
	logo_tex.modulate.a = 0.0
	tagline_lbl.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(logo_tex, "modulate:a", 1.0, 0.28)
	tw.tween_property(tagline_lbl, "modulate:a", 1.0, 0.20)

	for i in _items.size():
		var item: MenuItem = _items[i]
		item.modulate.a = 0.0
		item.position.x = -26.0
		var btw := create_tween()
		btw.tween_interval(0.06 + float(i) * 0.04)
		btw.tween_property(item, "modulate:a", 1.0, 0.20)
		btw.parallel().tween_property(item, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	_cycle_timer += delta

	var kb_s := 1.05 + 0.025 * sin(_time * 0.22)
	var kb_x := sin(_time * 0.16) * 16.0
	var kb_y := cos(_time * 0.13) * 5.0
	background_tex.scale = Vector2(kb_s, kb_s)
	background_tex.position = Vector2(kb_x, kb_y)
	if _bg_next.modulate.a > 0.001:
		var kb2_s := 1.07 - 0.02 * sin(_time * 0.20)
		_bg_next.scale = Vector2(kb2_s, kb2_s)
		_bg_next.position = Vector2(-kb_x * 0.7, -kb_y * 0.7)

	var ls := 1.0 + 0.010 * sin(_time * 1.4)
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

	_map_kicker.text = "STAGE %02d / %02d" % [next_idx + 1, STAGE_CYCLE.size()]
	_map_label.text = "‹  %s  ›" % String(info["name"])
	_map_label.modulate.a = 0.0
	var ltw := create_tween()
	ltw.tween_property(_map_label, "modulate:a", 1.0, 0.35)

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
	if _desc_label != null:
		_desc_label.text = MODE_DESCS[idx]
	for i in _items.size():
		_items[i].set_focused(i == idx)
	if _sounds_on:
		AudioManager.play_sfx(&"ui_move")


func _confirm_mode(mode: int) -> void:
	if _locked:
		return
	_locked = true
	AudioManager.play_sfx(&"ui_confirm")
	_items[_focused_idx].trigger_confirm_flash()
	await get_tree().create_timer(0.15).timeout
	GameState.start_mode(mode)


func _on_arcade_pressed() -> void:
	_confirm_mode(GameState.ARCADE)


func _on_versus_pressed() -> void:
	_confirm_mode(GameState.VERSUS)


func _on_online_pressed() -> void:
	if _locked:
		return
	_locked = true
	AudioManager.play_sfx(&"ui_confirm")
	_items[_focused_idx].trigger_confirm_flash()
	await get_tree().create_timer(0.15).timeout
	GameState.start_online_lobby()


func _on_tournament_pressed() -> void:
	if _locked:
		return
	_locked = true
	AudioManager.play_sfx(&"ui_confirm")
	_items[_focused_idx].trigger_confirm_flash()
	await get_tree().create_timer(0.15).timeout
	GameState.start_tournament_setup()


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
	if _locked or OS.has_feature("web"):
		return
	_locked = true
	AudioManager.play_sfx(&"ui_back")
	get_tree().quit()


class MenuItem extends Control:
	var item_num := 1
	var title_text := ""
	var is_quit := false
	var focused := false
	var _flash := 0.0
	var _anim_t := 0.0
	var _idx_lbl: Label
	var _lbl: Label
	var _slide_tw: Tween

	func _init(num: int, text: String, quit_style: bool = false) -> void:
		item_num = num
		title_text = text
		is_quit = quit_style
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		# Crisp tactical index number (01..10) optically centered inside the 36px highlight strip
		_idx_lbl = Label.new()
		_idx_lbl.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		_idx_lbl.offset_left = 12.0
		_idx_lbl.offset_right = 36.0
		_idx_lbl.offset_top = 0.0
		_idx_lbl.offset_bottom = 0.0
		_idx_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_idx_lbl.text = "%02d" % item_num
		SfxtUi.style_label(_idx_lbl, SfxtUi.font_header(), 11, Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.52), 2, Vector2i(1, 1))
		add_child(_idx_lbl)

		# Sculpted bold fighting-game typography centered cleanly inside the 36px selection strip
		_lbl = Label.new()
		_lbl.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		_lbl.offset_left = 38.0
		_lbl.offset_right = 388.0
		_lbl.offset_top = 0.0
		_lbl.offset_bottom = 0.0
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.text = title_text
		SfxtUi.style_label(_lbl, SfxtUi.font_display(), 24, Color(0.92, 0.91, 0.88, 0.80), 4, Vector2i(2, 3))
		add_child(_lbl)

	func set_focused(is_on: bool) -> void:
		focused = is_on
		if is_on:
			_anim_t = 0.0
		if _slide_tw != null:
			_slide_tw.kill()
		_slide_tw = create_tween().set_parallel(true)
		_slide_tw.tween_property(_idx_lbl, "offset_left", 16.0 if is_on else 12.0, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_slide_tw.tween_property(_lbl, "offset_left", 46.0 if is_on else 38.0, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if is_on:
			_idx_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI if is_quit else SfxtUi.GOLD_HI)
			_lbl.add_theme_color_override("font_color", Color.WHITE)
			_lbl.add_theme_font_size_override("font_size", 28)
			_lbl.offset_top = 0.0
			_lbl.offset_bottom = 0.0
			_lbl.add_theme_constant_override("outline_size", 5)
			if is_quit:
				HudElements.apply_metallic_sheen(_lbl, Color(1.0, 0.94, 0.90), SfxtUi.CRIMSON_HI, SfxtUi.CRIMSON, 1.8, 0.55, 0.0, 30.0, 3.0)
			else:
				HudElements.apply_metallic_sheen(_lbl, Color.WHITE, SfxtUi.GOLD_HI, SfxtUi.GOLD, 1.6, 0.52, 0.0, 30.0, 3.0)
		else:
			_idx_lbl.add_theme_color_override("font_color", Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.52))
			_lbl.material = null
			_lbl.add_theme_color_override("font_color", Color(0.90, 0.89, 0.86, 0.78))
			_lbl.add_theme_font_size_override("font_size", 24)
			_lbl.offset_top = 0.0
			_lbl.offset_bottom = 0.0
			_lbl.add_theme_constant_override("outline_size", 4)
		queue_redraw()

	func trigger_confirm_flash() -> void:
		_flash = 1.0

	func _process(delta: float) -> void:
		if focused or _flash > 0.0:
			_anim_t += delta
			if _flash > 0.0:
				_flash = maxf(0.0, _flash - delta * 5.0)
			queue_redraw()

	func _draw() -> void:
		if not focused:
			return
		# Slick Tekken 8 / SF6 Active Rail Strip (right-fading smoked glass + razor 4px vertical blade + subtle silver hairline)
		var w := size.x
		var h := size.y
		var accent := SfxtUi.CRIMSON if is_quit else SfxtUi.GOLD
		var hi := SfxtUi.CRIMSON_HI if is_quit else SfxtUi.GOLD_HI
		var p := ease(clampf(_anim_t * 7.5, 0.0, 1.0), 0.25)
		var reach := w * (0.28 + 0.72 * p)

		# Soft dark obsidian glass wash fading cleanly to 0% alpha on the right (never blocks map preview!)
		var c_l := Color(0.035, 0.036, 0.048, 0.84).lerp(accent, 0.14 + _flash * 0.35)
		var c_r := Color(0.035, 0.036, 0.048, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 2.0), Vector2(reach, 2.0), Vector2(reach - 18.0, h - 2.0), Vector2(0.0, h - 2.0)]),
			PackedColorArray([c_l, c_r, c_r, c_l])
		)

		# One-shot sleek metallic sheen glide across the strip when newly focused
		var sheen_t := _anim_t * 2.8
		if sheen_t < 1.0:
			var sx := lerpf(4.0, reach * 0.78, sheen_t)
			var sa := sin(sheen_t * PI) * 0.20
			draw_polygon(
				PackedVector2Array([Vector2(sx, 2.0), Vector2(sx + 38.0, 2.0), Vector2(sx + 24.0, h - 2.0), Vector2(sx - 14.0, h - 2.0)]),
				PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, sa), Color(1, 1, 1, sa), Color(1, 1, 1, 0)])
			)

		# Razor 4px vertical anchor blade locked flush to the left architectural rail
		var pulse := 0.5 + 0.5 * sin(_anim_t * 4.5)
		var blade_c := accent.lerp(hi, 0.40 + 0.25 * pulse + _flash * 0.55)
		draw_rect(Rect2(0.0, 2.0, 4.0, h - 4.0), blade_c)

		# Whisper-thin top brushed-silver & bottom accent hairlines tapering cleanly to zero
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 2.0), Vector2(reach * 0.85, 2.0), Vector2(reach * 0.85, 3.2), Vector2(0.0, 3.2)]),
			PackedColorArray([Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.55), Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.55)])
		)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, h - 3.2), Vector2(reach * 0.75, h - 3.2), Vector2(reach * 0.75, h - 2.0), Vector2(0.0, h - 2.0)]),
			PackedColorArray([Color(accent.r, accent.g, accent.b, 0.75), Color(accent.r, accent.g, accent.b, 0), Color(accent.r, accent.g, accent.b, 0), Color(accent.r, accent.g, accent.b, 0.75)])
		)


class OpenScrim extends Control:
	var mood: StringName = &"olympus"
	var tint := Color(1.0, 0.84, 0.42)
	var _cur_tint := Color(1.0, 0.84, 0.42)
	var _time := 0.0
	var _motes: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rng.seed = 20261130
		for i in 36:
			_motes.append({
				"pos": Vector2(_rng.randf_range(0.0, 1280.0), _rng.randf_range(0.0, 720.0)),
				"spd": _rng.randf_range(16.0, 44.0),
				"sz": _rng.randf_range(1.8, 3.0),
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
				p.y += spd * 0.9 * delta; p.x += (sin(_time * 1.8 + ph) * 16.0 - 14.0) * delta
			elif mood == &"sakura":
				p.y += spd * 0.65 * delta; p.x += (sin(_time * 2.2 + ph) * 24.0 + 20.0) * delta
			elif mood == &"sand":
				p.x += spd * 0.95 * delta; p.y += sin(_time * 1.6 + ph) * 9.0 * delta
			else:
				p.y -= spd * 0.70 * delta; p.x += sin(_time * 1.5 + ph) * 10.0 * delta
			if p.y < -8.0: p.y = 728.0; p.x = _rng.randf_range(0.0, 1280.0)
			elif p.y > 728.0: p.y = -8.0; p.x = _rng.randf_range(0.0, 1280.0)
			if p.x < -8.0: p.x = 1288.0
			elif p.x > 1288.0: p.x = -8.0
			m["pos"] = p
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Soft feather-edge left vignette ONLY — right 65%+ is 100% clear, bright, untouched pixel-art!
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(620.0, 0.0), Vector2(490.0, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.02, 0.022, 0.034, 0.62), Color(0.02, 0.022, 0.034, 0.0),
				Color(0.02, 0.022, 0.034, 0.0), Color(0.02, 0.022, 0.034, 0.70),
			])
		)
		# Feather-soft bottom shadow for footer & stage name legibility
		draw_polygon(
			PackedVector2Array([Vector2(0.0, h - 104.0), Vector2(w, h - 104.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.015, 0.015, 0.025, 0.0), Color(0.015, 0.015, 0.025, 0.0),
				Color(0.015, 0.015, 0.025, 0.66), Color(0.015, 0.015, 0.025, 0.66),
			])
		)
		for m in _motes:
			var p: Vector2 = m["pos"]
			var sz: float = float(m["sz"])
			var tw := 0.45 + 0.55 * sin(_time * 3.6 + float(m["ph"]))
			if mood == &"sakura":
				draw_rect(Rect2(floorf(p.x), floorf(p.y), sz * 1.6, sz * 0.85), Color(1.0, 0.76, 0.86, 0.68 * tw))
			elif mood == &"snow":
				draw_rect(Rect2(floorf(p.x), floorf(p.y), sz, sz), Color(0.95, 0.98, 1.0, 0.60 * tw))
			else:
				draw_rect(Rect2(floorf(p.x), floorf(p.y), sz, sz), Color(_cur_tint.r, _cur_tint.g, _cur_tint.b, 0.50 * tw))

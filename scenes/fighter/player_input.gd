class_name PlayerInput
extends InputSource
## Reads keyboard InputMap actions AND assigned Joypad/Fightstick inputs once per
## 60 Hz tick into a compact bit-field. Fight logic never reads Input directly.

var player_index := 1
var _prefix := "p1_"
var _left: StringName
var _right: StringName
var _jump: StringName
var _crouch: StringName
var _light: StringName
var _heavy: StringName
var _seize: StringName
var _block: StringName
var _ultimate: StringName
var _tag: StringName


func _init(index: int = 1) -> void:
	player_index = index
	_prefix = "p%d_" % index
	_left = StringName(_prefix + "left")
	_right = StringName(_prefix + "right")
	_jump = StringName(_prefix + "jump")
	_crouch = StringName(_prefix + "crouch")
	_light = StringName(_prefix + "light")
	_heavy = StringName(_prefix + "heavy")
	_seize = StringName(_prefix + "seize")
	_block = StringName(_prefix + "block")
	_ultimate = StringName(_prefix + "ultimate")
	_tag = StringName(_prefix + "tag")


func sample_bits() -> int:
	var bits := 0
	# 1. Keyboard OR Zero-Drop Dual-Keyboard UDP Bridge (edge-latched at 60 Hz!)
	if GameState.is_dual_keyboard_active():
		bits |= GameState.consume_dual_kb_bits(player_index)
	else:
		if Input.is_action_pressed(_left):
			bits |= LEFT
		if Input.is_action_pressed(_right):
			bits |= RIGHT
		if Input.is_action_pressed(_jump):
			bits |= UP
		if Input.is_action_pressed(_crouch):
			bits |= DOWN
		if Input.is_action_pressed(_light):
			bits |= LIGHT
		if Input.is_action_pressed(_heavy):
			bits |= HEAVY
		if Input.is_action_pressed(_seize):
			bits |= SEIZE
		if Input.is_action_pressed(_block):
			bits |= BLOCK
		if Input.is_action_pressed(_ultimate):
			bits |= ULTIMATE
		if InputMap.has_action(_tag) and Input.is_action_pressed(_tag):
			bits |= TAG

		var skill_kb := StringName(_prefix + "skill_macro")
		if InputMap.has_action(skill_kb) and Input.is_action_pressed(skill_kb):
			bits |= LIGHT | HEAVY
		var burst_kb := StringName(_prefix + "burst_macro")
		if InputMap.has_action(burst_kb) and Input.is_action_pressed(burst_kb):
			bits |= LIGHT | HEAVY | SEIZE

	# 2. Assigned Controller / Arcade Fightstick (plug-and-play P1 & P2)
	var dev := GameState.joy_device_for_player(player_index)
	if dev >= 0:
		bits |= _sample_joypad(dev)
	return bits


func _sample_joypad(dev: int) -> int:
	var jbits := 0
	const DEADZONE := 0.38
	var ax_x := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
	var ax_y := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
	if ax_x <= -DEADZONE or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT):
		jbits |= LEFT
	if ax_x >= DEADZONE or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT):
		jbits |= RIGHT
	if ax_y <= -DEADZONE or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP):
		jbits |= UP
	if ax_y >= DEADZONE or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN):
		jbits |= DOWN

	if GameState.is_joy_action_pressed(player_index, dev, &"left"):
		jbits |= LEFT
	if GameState.is_joy_action_pressed(player_index, dev, &"right"):
		jbits |= RIGHT
	if GameState.is_joy_action_pressed(player_index, dev, &"jump"):
		jbits |= UP
	if GameState.is_joy_action_pressed(player_index, dev, &"crouch"):
		jbits |= DOWN
	if GameState.is_joy_action_pressed(player_index, dev, &"light"):
		jbits |= LIGHT
	if GameState.is_joy_action_pressed(player_index, dev, &"heavy"):
		jbits |= HEAVY
	if GameState.is_joy_action_pressed(player_index, dev, &"seize"):
		jbits |= SEIZE
	if GameState.is_joy_action_pressed(player_index, dev, &"block"):
		jbits |= BLOCK
	if GameState.is_joy_action_pressed(player_index, dev, &"ultimate"):
		jbits |= ULTIMATE
	if GameState.is_joy_action_pressed(player_index, dev, &"tag"):
		jbits |= TAG
	if GameState.is_joy_action_pressed(player_index, dev, &"skill_macro"):
		jbits |= LIGHT | HEAVY
	if GameState.is_joy_action_pressed(player_index, dev, &"burst_macro"):
		jbits |= LIGHT | HEAVY | SEIZE
	return jbits

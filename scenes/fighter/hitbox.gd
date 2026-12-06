class_name Hitbox
extends RefCounted
## Pure box-math attack hitbox (no Area2D physics dependency,
## Design Plan v3 Section 13.3). Evaluated symmetrically by Match each 60 Hz tick.

## Vertical centre (offset from feet y = 0) and vertical height per attack height.
## Calibrated 1:1 to 2x 192x128 pixel-art warriors (standing head y = -168, crouch head y = -112).
const HEIGHT_Y := {
	&"high": -126.0,
	&"mid": -92.0,
	&"low": -42.0,
	&"overhead": -68.0,
	&"anti_air": -148.0,
	&"grab": -90.0,
}
const HEIGHT_SIZE := {
	&"high": 78.0,
	&"mid": 136.0,
	&"low": 84.0,
	&"overhead": 188.0,
	&"anti_air": 192.0,
	&"grab": 116.0,
}
## Clean inner overlap so point-blank strikes & close clinches never whiff without hitting far behind the back.
const INNER_OFFSET := -14.0

var active := false
var has_hit := false
var attack_name: StringName = &""
var height: StringName = &"high"
var facing := 1
var length := 64.0
var damage := 0.0
var parriable := true
var is_grab := false
var knockdown := false
var launcher := false
var hitstun_frames := 0
var hitstop_frames := Balance.HITSTOP_LIGHT
var meter_gain := 0.0
var chip_ratio := Balance.CHIP_RATIO
var monster_hand_mode := false


func prepare(
	move_name: StringName,
	move_height: StringName,
	dir: int,
	reach: float,
	move_damage: float,
	move_parriable: bool,
	move_is_grab: bool,
	move_knockdown: bool,
	move_launcher: bool,
	move_hitstun: int,
	move_hitstop: int,
	move_meter_gain: float,
	move_chip_ratio: float
) -> void:
	attack_name = move_name
	height = move_height
	facing = dir
	length = reach
	damage = move_damage
	parriable = move_parriable
	is_grab = move_is_grab
	knockdown = move_knockdown
	launcher = move_launcher
	hitstun_frames = move_hitstun
	hitstop_frames = move_hitstop
	meter_gain = move_meter_gain
	chip_ratio = move_chip_ratio
	active = false
	has_hit = false


func activate() -> void:
	active = true
	has_hit = false


func deactivate() -> void:
	active = false


func get_rect(origin: Vector2) -> Rect2:
	if attack_name == &"grab_air":
		# Tight, honest mid-air clinch catch box (no full-screen vacuum grabs or behind-the-back snatches!).
		var ag_inner := -10.0
		var ag_span := clampf((Balance.BODY_HALF_WIDTH - ag_inner) + length, 108.0, 132.0)
		var ag_size_y := 136.0
		var ag_centre_y := -98.0
		var ag_left := origin.x + ag_inner if facing >= 0 else origin.x - ag_inner - ag_span
		return Rect2(ag_left, origin.y + ag_centre_y - ag_size_y * 0.5, ag_span, ag_size_y)
	if monster_hand_mode:
		# Monster Kei's whole point is that you can just SPAM him: one huge claw-swipe box that starts a bit
		# BEHIND his origin (point-blank never whiffs), reaches far forward, and spans floor-to-above-head so it
		# connects on standing, crouching and airborne foes alike, whatever the move's nominal height.
		var hand_start := -40.0
		var hand_span := maxf(length * 1.5, 340.0)
		var m_size_y := 340.0
		var m_centre_y := -150.0
		var m_left := origin.x + hand_start if facing >= 0 else origin.x - hand_start - hand_span
		return Rect2(m_left, origin.y + m_centre_y - m_size_y * 0.5, hand_span, m_size_y)
	var size_y: float = HEIGHT_SIZE[height]
	var centre_y: float = HEIGHT_Y[height]
	if attack_name == &"skill_air":
		# Diving air skills cover slightly lower below the caster's feet so visually-touching dives never whiff over grounded/crouching foes.
		size_y = 216.0
		centre_y = -52.0
	var is_skill := Balance.SKILL_COOLDOWNS.has(attack_name)
	var inner_off := -8.0 if is_grab else (-28.0 if is_skill else (-24.0 if attack_name == &"jump_seize" else INNER_OFFSET))
	var span := (Balance.BODY_HALF_WIDTH - inner_off) + length
	var left := origin.x + inner_off if facing >= 0 else origin.x - inner_off - span
	return Rect2(left, origin.y + centre_y - size_y * 0.5, span, size_y)


func export_state() -> Dictionary:
	return {
		"active": active,
		"has_hit": has_hit,
		"attack_name": attack_name,
		"height": height,
		"facing": facing,
		"length": length,
		"damage": damage,
		"parriable": parriable,
		"is_grab": is_grab,
		"knockdown": knockdown,
		"launcher": launcher,
		"hitstun_frames": hitstun_frames,
		"hitstop_frames": hitstop_frames,
		"meter_gain": meter_gain,
		"chip_ratio": chip_ratio,
		"monster_hand_mode": monster_hand_mode,
	}


func import_state(data: Dictionary) -> void:
	active = data["active"]
	has_hit = data["has_hit"]
	attack_name = data["attack_name"]
	height = data["height"]
	facing = data["facing"]
	length = data["length"]
	damage = data["damage"]
	parriable = data["parriable"]
	is_grab = data["is_grab"]
	knockdown = data["knockdown"]
	launcher = data["launcher"]
	hitstun_frames = data["hitstun_frames"]
	hitstop_frames = data["hitstop_frames"]
	meter_gain = data["meter_gain"]
	chip_ratio = data["chip_ratio"]
	monster_hand_mode = bool(data.get("monster_hand_mode", false))

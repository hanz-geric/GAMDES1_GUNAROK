class_name Hitbox
extends RefCounted
## Pure box-math attack hitbox (no Area2D physics dependency,
## Design Plan v3 Section 13.3). Evaluated symmetrically by Match each 60 Hz tick.

## Vertical centre (offset from feet y = 0) and vertical height per attack height.
## Calibrated 1:1 to 2x 192x128 pixel-art warriors (standing head y = -168, crouch head y = -112).
const HEIGHT_Y := {
	&"high": -132.0,
	&"mid": -102.0,
	&"low": -38.0,
	&"overhead": -92.0,
	&"anti_air": -164.0,
	&"grab": -92.0,
}
const HEIGHT_SIZE := {
	&"high": 64.0,
	&"mid": 108.0,
	&"low": 68.0,
	&"overhead": 148.0,
	&"anti_air": 160.0,
	&"grab": 112.0,
}
## Tiny inner overlap so point-blank strikes never whiff without hitting behind the fighter's back.
const INNER_OFFSET := -6.0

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
		# Generous mid-air clinch catch box: covers slightly behind origin (no cross-up whiff)
		# and spans wide vertically so air-juggled opponents slightly above/below connect smoothly!
		var ag_inner := -28.0
		var ag_span := maxf(length * 1.25, 205.0)
		var ag_size_y := 220.0
		var ag_centre_y := -112.0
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
	var span := (Balance.BODY_HALF_WIDTH - INNER_OFFSET) + length
	var left := origin.x + INNER_OFFSET if facing >= 0 else origin.x - INNER_OFFSET - span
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

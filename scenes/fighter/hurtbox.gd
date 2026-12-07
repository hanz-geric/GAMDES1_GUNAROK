class_name Hurtbox
extends RefCounted
## Pure box-math hurtbox for a fighter (no Area2D physics dependency,
## Design Plan v3 Section 13.3). Shrinks vertically while crouching.

var crouching := false
var heavy_bear_mode := false


func set_crouching(value: bool) -> void:
	crouching = value


func get_rect(origin: Vector2) -> Rect2:
	var size := Balance.HURTBOX_CROUCH_SIZE if crouching else Balance.HURTBOX_STAND_SIZE
	if heavy_bear_mode:
		size = Vector2(94.0, 122.0) if crouching else Vector2(94.0, 180.0)
	return Rect2(origin.x - size.x * 0.5, origin.y - size.y, size.x, size.y)


func export_state() -> Dictionary:
	return {"crouching": crouching, "heavy_bear_mode": heavy_bear_mode}


func import_state(data: Dictionary) -> void:
	crouching = bool(data.get("crouching", false))
	heavy_bear_mode = bool(data.get("heavy_bear_mode", false))

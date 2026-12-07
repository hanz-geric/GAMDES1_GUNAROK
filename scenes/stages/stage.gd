class_name Stage
extends Node2D
## A fixed-width arena with solid walls on both sides and no hazards
## (GDD Section II Boundaries). Stage art also carries the setting (GDD 7.2).

@export var stage_name := "Stage"
@export var music: StringName = &"ancient_arena"
@export var arena_width := 1600.0
@export var enable_bg_shader := true

const BG_ANIM_SHADER := preload("res://scenes/stages/stage_bg_anim.gdshader")

var _atmosphere: StageAtmosphere
var _sky_node: Sprite2D
var _sky_base_x := 0.0
var _sky_time := 0.0


func _ready() -> void:
	_atmosphere = StageAtmosphere.new()
	_atmosphere.name = "Atmosphere"
	add_child(_atmosphere)
	_atmosphere.setup(stage_name, arena_width)
	_sky_node = get_node_or_null("Sky") as Sprite2D
	if _sky_node != null:
		_sky_base_x = _sky_node.position.x
	if enable_bg_shader:
		_apply_bg_anim_shader()


func _apply_bg_anim_shader() -> void:
	var bg := get_node_or_null("Background") as Sprite2D
	if bg == null or BG_ANIM_SHADER == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = BG_ANIM_SHADER
	var n := stage_name.to_lower()

	# Keep all architecture, cliffs, and air 100% still (wind_amp = 0.0).
	# Apply only a subtle, crisp pixel-snapped ripple strictly on water bands + gentle sky glow.
	mat.set_shader_parameter("wind_amp", 0.0)
	mat.set_shader_parameter("water_amp", 0.0)
	mat.set_shader_parameter("water_shimmer", 0.0)
	mat.set_shader_parameter("pulse_strength", 0.0)

	if n.contains("takamagahara"):
		mat.set_shader_parameter("floor_lock_y", 0.76)
		mat.set_shader_parameter("water_y_min", 0.56)
		mat.set_shader_parameter("water_y_max", 0.75)
		mat.set_shader_parameter("water_amp", 1.6)
		mat.set_shader_parameter("water_speed", 1.4)
		mat.set_shader_parameter("water_shimmer", 0.08)
		mat.set_shader_parameter("sky_y_max", 0.50)
		mat.set_shader_parameter("pulse_strength", 0.12)
		mat.set_shader_parameter("pulse_speed", 1.6)
		mat.set_shader_parameter("pulse_color", Vector3(0.45, 0.88, 1.0))
	elif n.contains("atlantis"):
		mat.set_shader_parameter("floor_lock_y", 0.77)
		mat.set_shader_parameter("water_y_min", 0.12)
		mat.set_shader_parameter("water_y_max", 0.76)
		mat.set_shader_parameter("water_amp", 1.4)
		mat.set_shader_parameter("water_speed", 1.1)
		mat.set_shader_parameter("water_shimmer", 0.09)
		mat.set_shader_parameter("sky_y_max", 0.52)
		mat.set_shader_parameter("pulse_strength", 0.08)
		mat.set_shader_parameter("pulse_speed", 1.0)
		mat.set_shader_parameter("pulse_color", Vector3(0.30, 0.95, 0.95))
	elif n.contains("bifrost") or n.contains("asgard"):
		mat.set_shader_parameter("floor_lock_y", 0.79)
		mat.set_shader_parameter("sky_y_max", 0.62)
		mat.set_shader_parameter("pulse_strength", 0.12)
		mat.set_shader_parameter("pulse_speed", 1.2)
		mat.set_shader_parameter("pulse_color", Vector3(0.45, 0.95, 0.78))
	elif n.contains("mactan") or n.contains("shore"):
		mat.set_shader_parameter("floor_lock_y", 0.77)
		mat.set_shader_parameter("water_y_min", 0.54)
		mat.set_shader_parameter("water_y_max", 0.76)
		mat.set_shader_parameter("water_amp", 1.5)
		mat.set_shader_parameter("water_speed", 1.2)
		mat.set_shader_parameter("water_shimmer", 0.08)
	elif n.contains("magellan"):
		mat.set_shader_parameter("floor_lock_y", 0.76)
		mat.set_shader_parameter("water_y_min", 0.50)
		mat.set_shader_parameter("water_y_max", 0.67)
		mat.set_shader_parameter("water_amp", 1.6)
		mat.set_shader_parameter("water_speed", 1.4)
		mat.set_shader_parameter("water_shimmer", 0.07)
	elif n.contains("ganryu") or n.contains("kyoto") or n.contains("shrine") or n.contains("wu ") or n.contains("pavilion"):
		mat.set_shader_parameter("floor_lock_y", 0.79)
		mat.set_shader_parameter("water_y_min", 0.54)
		mat.set_shader_parameter("water_y_max", 0.78)
		mat.set_shader_parameter("water_amp", 1.2)
		mat.set_shader_parameter("water_speed", 0.9)
		mat.set_shader_parameter("water_shimmer", 0.07)
	elif n.contains("kattegat") or n.contains("fjord"):
		mat.set_shader_parameter("floor_lock_y", 0.78)
		mat.set_shader_parameter("water_y_min", 0.54)
		mat.set_shader_parameter("water_y_max", 0.76)
		mat.set_shader_parameter("water_amp", 1.3)
		mat.set_shader_parameter("water_speed", 1.0)
		mat.set_shader_parameter("water_shimmer", 0.07)
	elif n.contains("summit") or n.contains("olympus") or n.contains("mythic"):
		mat.set_shader_parameter("floor_lock_y", 0.75)
		mat.set_shader_parameter("sky_y_max", 0.50)
		mat.set_shader_parameter("pulse_strength", 0.12)
		mat.set_shader_parameter("pulse_speed", 1.5)
		mat.set_shader_parameter("pulse_color", Vector3(1.0, 0.90, 0.55))
	elif n.contains("battlefield") or n.contains("cassino"):
		mat.set_shader_parameter("floor_lock_y", 0.78)
		mat.set_shader_parameter("sky_y_max", 0.52)
		mat.set_shader_parameter("pulse_strength", 0.06)
		mat.set_shader_parameter("pulse_speed", 1.0)
		mat.set_shader_parameter("pulse_color", Vector3(1.0, 0.52, 0.22))
	else:
		# Non-water stages rely on StageAtmosphere particles with zero wavy distortion
		bg.material = null
		return

	bg.material = mat


func _process(delta: float) -> void:
	if _sky_node != null:
		_sky_time += delta
		_sky_node.position.x = _sky_base_x + sin(_sky_time * 0.25) * 28.0


## Called by Match before the fight. ladder_step is 0 for M1 to 5 for M6.
func configure(_ladder_step: int) -> void:
	pass

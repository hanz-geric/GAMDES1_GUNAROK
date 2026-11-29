class_name Stage
extends Node2D
## A fixed-width arena with solid walls on both sides and no hazards
## (GDD Section II Boundaries). Stage art also carries the setting (GDD 7.2).

@export var stage_name := "Stage"
@export var music: StringName = &"ancient_arena"
@export var arena_width := 1600.0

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


func _process(delta: float) -> void:
	if _sky_node != null:
		_sky_time += delta
		_sky_node.position.x = _sky_base_x + sin(_sky_time * 0.25) * 28.0


## Called by Match before the fight. ladder_step is 0 for M1 to 5 for M6.
func configure(_ladder_step: int) -> void:
	pass

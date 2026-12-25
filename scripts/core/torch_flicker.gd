extends Node3D

@export var base_energy: float = 3.4
@export var flicker_amplitude: float = 0.55
@export var flicker_speed: float = 8.5

var _time: float = 0.0
var _phase: float = 0.0

@onready var flame_light: OmniLight3D = get_node_or_null("FlameLight")
@onready var flame_core: MeshInstance3D = get_node_or_null("FlameCore")


func _ready() -> void:
	_phase = randf() * TAU


func _process(dt: float) -> void:
	_time += dt
	var n := sin(_time * flicker_speed + _phase) * 0.55 + sin(_time * (flicker_speed * 1.73) + _phase * 2.1) * 0.45
	if flame_light:
		flame_light.light_energy = maxf(0.8, base_energy + n * flicker_amplitude)
	if flame_core:
		var s := 1.0 + n * 0.14
		flame_core.scale = Vector3(s, 1.0 + n * 0.22, s)

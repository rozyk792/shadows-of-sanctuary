class_name IsometricCamera
extends Camera3D

@export var target_path: NodePath = NodePath("../Player_Warrior")
@export var offset: Vector3 = Vector3(0.0, 14.0, -11.0)
@export var yaw_degrees: float = 45.0
@export var smooth_speed: float = 8.0

var _target: Node3D
var _rotated_offset: Vector3
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.0


func _ready() -> void:
	add_to_group("isometric_camera")
	_rotated_offset = offset.rotated(Vector3.UP, deg_to_rad(yaw_degrees))
	_target = get_node_or_null(target_path)
	if _target:
		global_position = _target.global_position + _rotated_offset
		look_at(_target.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func add_shake(intensity: float = 0.5, duration: float = 0.75) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(_shake_duration, duration)
	_shake_timer = maxf(_shake_timer, duration)


func _physics_process(dt: float) -> void:
	if _target == null:
		_target = get_node_or_null(target_path)
		if _target == null:
			return
	var desired := _target.global_position + _rotated_offset
	var base_pos := global_position.lerp(desired, clampf(smooth_speed * dt, 0.0, 1.0))
	var shake_off := Vector3.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - dt)
		var falloff := _shake_timer / maxf(0.01, _shake_duration)
		var amp := _shake_intensity * falloff
		shake_off = Vector3(randf_range(-amp, amp), randf_range(-amp * 0.6, amp * 0.6), randf_range(-amp, amp))
		if _shake_timer <= 0.0:
			_shake_intensity = 0.0
	global_position = base_pos + shake_off
	look_at(_target.global_position + Vector3(0.0, 1.0, 0.0) + shake_off * 0.35, Vector3.UP)

class_name Rocket
extends RigidBody3D

const SPEED := 80.0
const LIFE_TIME := 5.0
const HIT_RADIUS := 0.5
const TURN_MIN_SPEED := 4.0
const CORRECTION_SPEED := 12.0

var rocket_id := 0
var owner_id := 0
var last_position := Vector3.ZERO

var _life_left := LIFE_TIME
var _simulated := false
var _velocity := Vector3.ZERO
var _target := Vector3.ZERO

@onready var _visual: Node3D = $Visual


func launch(id: int, shooter_id: int, start: Vector3, direction: Vector3, simulated: bool) -> void:
	rocket_id = id
	owner_id = shooter_id
	position = start
	last_position = start
	_target = start
	_simulated = simulated
	_velocity = direction * SPEED
	freeze = not simulated
	if simulated:
		linear_velocity = _velocity
	else:
		collision_layer = 0
		collision_mask = 0
	_visual.look_at(global_position + direction)
	reset_physics_interpolation()


func current_velocity() -> Vector3:
	return linear_velocity if _simulated else _velocity


func apply_remote(new_position: Vector3, new_velocity: Vector3) -> void:
	_target = new_position
	_velocity = new_velocity


func swept_distance(point: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(point, last_position, global_position).distance_to(point)


func _physics_process(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return
	if not _simulated:
		_target += _velocity * delta
		position = (position + _velocity * delta).lerp(_target, 1.0 - exp(-CORRECTION_SPEED * delta))
	var velocity := current_velocity()
	if velocity.length() > TURN_MIN_SPEED and absf(velocity.normalized().y) < 0.98:
		_visual.global_basis = Basis.looking_at(velocity)

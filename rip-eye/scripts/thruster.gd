class_name Thruster
extends Node3D

const FLICKER_MIN := 0.75
const FLICKER_MAX := 1.3
const RETURN_SPEED := 9.0

var _burn_left := 0.0

@onready var _rest := quaternion
@onready var _flame: Node3D = $Flame
@onready var _trail: CPUParticles3D = $Trail


func burn(time: float, direction: Vector3) -> void:
	var up := Vector3.UP if absf(direction.y) < 0.98 else Vector3.BACK
	quaternion = Basis.looking_at(direction, up).get_rotation_quaternion()
	_burn_left = time
	_trail.restart()
	_flame.show()


func stop() -> void:
	_burn_left = 0.0
	_flame.hide()
	_trail.emitting = false


func _process(delta: float) -> void:
	if _burn_left <= 0.0:
		quaternion = quaternion.slerp(_rest, 1.0 - exp(-RETURN_SPEED * delta))
		return
	_burn_left -= delta
	_flame.scale = Vector3(1.0, 1.0, randf_range(FLICKER_MIN, FLICKER_MAX))
	if _burn_left <= 0.0:
		stop()

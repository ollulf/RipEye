class_name Thruster
extends Node3D

const FLICKER_MIN := 0.75
const FLICKER_MAX := 1.3

var _burn_left := 0.0

@onready var _flame: Node3D = $Flame
@onready var _trail: CPUParticles3D = $Trail


func burn(time: float) -> void:
	_burn_left = time
	_trail.restart()
	_flame.show()


func stop() -> void:
	_burn_left = 0.0
	_flame.hide()
	_trail.emitting = false


func _process(delta: float) -> void:
	if _burn_left <= 0.0:
		return
	_burn_left -= delta
	_flame.scale = Vector3(1.0, 1.0, randf_range(FLICKER_MIN, FLICKER_MAX))
	if _burn_left <= 0.0:
		stop()

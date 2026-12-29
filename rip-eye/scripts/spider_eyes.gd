class_name SpiderEyes
extends Node3D

const PAUSE_MIN := 1.6
const PAUSE_MAX := 5.5
const CLOSE_TIME := 0.06
const SHUT_TIME := 0.05
const OPEN_TIME := 0.11
const DOUBLE_CHANCE := 0.2
const DOUBLE_PAUSE := 0.12

var _pause := 0.0
var _asleep := false
var _tween: Tween
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	for eye: MeshInstance3D in get_children():
		var material: ShaderMaterial = eye.material_override.duplicate()
		eye.material_override = material
		_materials.append(material)
	_pause = randf_range(0.0, PAUSE_MAX)


func _process(delta: float) -> void:
	if _asleep:
		return
	_pause -= delta
	if _pause <= 0.0:
		blink()


func set_lid(color: Color) -> void:
	for eye: MeshInstance3D in get_children():
		eye.material_override.set_shader_parameter(&"lid", color)


func set_asleep(asleep: bool) -> void:
	_asleep = asleep
	if _tween:
		_tween.kill()
	_close(1.0 if asleep else 0.0)


func blink() -> void:
	var twice := randf() < DOUBLE_CHANCE
	_pause = randf_range(PAUSE_MIN, PAUSE_MAX)
	_tween = create_tween()
	_add_blink(_tween)
	if twice:
		_tween.tween_interval(DOUBLE_PAUSE)
		_add_blink(_tween)


func _add_blink(tween: Tween) -> void:
	tween.tween_method(_close, 0.0, 1.0, CLOSE_TIME)
	tween.tween_interval(SHUT_TIME)
	tween.tween_method(_close, 1.0, 0.0, OPEN_TIME)


func _close(amount: float) -> void:
	for material in _materials:
		material.set_shader_parameter(&"closed", amount)

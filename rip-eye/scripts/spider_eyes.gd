class_name SpiderEyes
extends Node3D

const PAUSE_MIN := 1.6
const PAUSE_MAX := 5.5
const CLOSE_TIME := 0.06
const SHUT_TIME := 0.05
const OPEN_TIME := 0.11
const DOUBLE_CHANCE := 0.2
const DOUBLE_PAUSE := 0.12
const WATCH_RANGE := 70.0
const WATCH_ANGLE := deg_to_rad(110.0)
const SEARCH_TIME := 0.2
const TURN_LIMIT := deg_to_rad(38.0)
const TURN_SPEED := 14.0
const GLANCE_MIN := 0.6
const GLANCE_MAX := 2.6
const GLANCE_SIDE := deg_to_rad(32.0)
const GLANCE_HEIGHT := deg_to_rad(16.0)
const REST_CHANCE := 0.35

var watcher: Spider

var _pause := 0.0
var _asleep := false
var _tween: Tween
var _materials: Array[ShaderMaterial] = []
var _eyes: Array[MeshInstance3D] = []
var _rest: Array[Vector3] = []
var _gaze: Array[Vector3] = []
var _glance := Basis.IDENTITY
var _glance_left := 0.0
var _search_left := 0.0
var _enemy: Spider


func _ready() -> void:
	for eye: MeshInstance3D in get_children():
		var material: ShaderMaterial = eye.material_override.duplicate()
		eye.material_override = material
		_materials.append(material)
		_eyes.append(eye)
		_rest.append((material.get_shader_parameter(&"gaze") as Vector3).normalized())
	_gaze = _rest.duplicate()
	_pause = randf_range(0.0, PAUSE_MAX)


func _process(delta: float) -> void:
	if _asleep:
		return
	_look(delta)
	_pause -= delta
	if _pause <= 0.0:
		blink()


func _look(delta: float) -> void:
	_search_left -= delta
	if _search_left <= 0.0:
		_search_left = SEARCH_TIME
		_enemy = _closest_enemy()
	_glance_left -= delta
	if _glance_left <= 0.0:
		_glance_left = randf_range(GLANCE_MIN, GLANCE_MAX)
		_glance = Basis.IDENTITY
		if randf() > REST_CHANCE:
			_glance = Basis.from_euler(Vector3(randf_range(-GLANCE_HEIGHT, GLANCE_HEIGHT), randf_range(-GLANCE_SIDE, GLANCE_SIDE), 0.0))
	var watching := is_instance_valid(_enemy) and not _enemy.dead
	var weight := 1.0 - exp(-TURN_SPEED * delta)
	for i in _eyes.size():
		var wanted := _glance * _rest[i]
		if watching:
			var toward := (to_local(_enemy.shown_position()) - _eyes[i].position).normalized()
			var angle := _rest[i].angle_to(toward)
			wanted = _rest[i].slerp(toward, minf(TURN_LIMIT / angle, 1.0)) if angle > 0.01 and angle < PI - 0.01 else _rest[i]
		_gaze[i] = _gaze[i].slerp(wanted, weight).normalized()
		_materials[i].set_shader_parameter(&"gaze", _gaze[i])


func _closest_enemy() -> Spider:
	if watcher == null:
		return null
	var closest: Spider
	var best := WATCH_RANGE
	for spider: Spider in get_tree().get_nodes_in_group(Spider.GROUP):
		if spider == watcher or spider.dead:
			continue
		var distance := global_position.distance_to(spider.global_position)
		if distance < best and to_local(spider.global_position).angle_to(Vector3.FORWARD) < WATCH_ANGLE:
			best = distance
			closest = spider
	return closest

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

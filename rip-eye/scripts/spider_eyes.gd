class_name SpiderEyes
extends Node3D

const PAUSE_MIN := 1.6
const PAUSE_MAX := 5.5
const CLOSE_TIME := 0.06
const SHUT_TIME := 0.05
const OPEN_TIME := 0.11
const WAVE_STEP := 0.028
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
const DIZZY_TIME := 1.5
const DIZZY_FAST := 30.0
const DIZZY_SLOW := 7.0
const DIZZY_TILT := deg_to_rad(33.0)
const DIZZY_PUPIL := 0.62
const DROOP_TIME := 0.45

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
var _order: Array[int] = []
var _pupils: Array[float] = []
var _dizzy_left := 0.0
var _dizzy_turn := 0.0


func _ready() -> void:
	for eye: MeshInstance3D in get_children():
		var material: ShaderMaterial = eye.material_override.duplicate()
		eye.material_override = material
		_materials.append(material)
		_eyes.append(eye)
		_pupils.append(material.get_shader_parameter(&"pupil"))
		_rest.append((material.get_shader_parameter(&"gaze") as Vector3).normalized())
	_gaze = _rest.duplicate()
	_order.assign(range(_eyes.size()))
	_order.sort_custom(func(a: int, b: int) -> bool: return _eyes[a].position.x < _eyes[b].position.x)
	_pause = randf_range(0.0, PAUSE_MAX)


func _process(delta: float) -> void:
	if _dizzy_left > 0.0:
		_spin(delta)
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
		_gaze[i] = _gaze[i].lerp(wanted, weight).normalized()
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
	_dizzy_left = 0.0
	for i in _materials.size():
		_materials[i].set_shader_parameter(&"pupil", _pupils[i])
	if _tween:
		_tween.kill()
	_close(1.0 if asleep else 0.0)


func knock_out() -> void:
	set_asleep(true)
	_close(0.0)
	_dizzy_left = DIZZY_TIME
	_dizzy_turn = randf() * TAU
	for i in _materials.size():
		_materials[i].set_shader_parameter(&"pupil", _pupils[i] * DIZZY_PUPIL)
	_tween = create_tween()
	_tween.tween_interval(DIZZY_TIME - DROOP_TIME)
	_tween.tween_method(_close, 0.0, 1.0, DROOP_TIME)


func _spin(delta: float) -> void:
	_dizzy_left -= delta
	_dizzy_turn += lerpf(DIZZY_SLOW, DIZZY_FAST, clampf(_dizzy_left / DIZZY_TIME, 0.0, 1.0)) * delta
	for i in _eyes.size():
		var side := _rest[i].cross(Vector3.UP).normalized()
		var turn := _dizzy_turn if i % 2 == 0 else PI - _dizzy_turn
		var around := side * cos(turn) + side.cross(_rest[i]) * sin(turn)
		_gaze[i] = _rest[i] * cos(DIZZY_TILT) + around * sin(DIZZY_TILT)
		_materials[i].set_shader_parameter(&"gaze", _gaze[i])


func blink() -> void:
	var twice := randf() < DOUBLE_CHANCE
	_pause = randf_range(PAUSE_MIN, PAUSE_MAX)
	if randf() < 0.5:
		_order.reverse()
	_tween = create_tween()
	_add_blink(_tween)
	if twice:
		_tween.tween_interval(DOUBLE_PAUSE)
		_add_blink(_tween)


func _add_blink(tween: Tween) -> void:
	var length := CLOSE_TIME + SHUT_TIME + OPEN_TIME + WAVE_STEP * (_order.size() - 1)
	tween.tween_method(_close_wave, 0.0, length, length)


func _close_wave(time: float) -> void:
	for place in _order.size():
		var own := time - place * WAVE_STEP
		var closing := clampf(own / CLOSE_TIME, 0.0, 1.0)
		var opening := clampf((own - CLOSE_TIME - SHUT_TIME) / OPEN_TIME, 0.0, 1.0)
		_materials[_order[place]].set_shader_parameter(&"closed", closing - opening)


func _close(amount: float) -> void:
	for material in _materials:
		material.set_shader_parameter(&"closed", amount)

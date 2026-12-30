class_name SpiderLineup
extends Node3D

const FOV := 45.0
const FAR := 2000.0
const ROW_SIZE := 4
const SPACING := 6.8
const BACK_DEPTH := 7.0
const BACK_SHIFT := 0.7
const TURN_IN := 0.07
const FRONT_HEIGHT := 0.5
const BACK_HEIGHT := 5.8
const BLOCK := Vector2(6.0, 5.4)
const BLOCK_FOOT := 4.0
const BLOCK_TONE := 0.12
const NAME_HEIGHT := 2.7
const ENERGY := 0.75
const MOVE_SPEED := 7.0
const POP_TIME := 0.35
const CAMERA_SPEED := 4.0
const CAMERA_DISTANCES := [17.0, 17.0, 19.5, 22.5, 26.0, 27.0, 28.0, 28.0, 28.0]
const CAMERA_HEIGHT := 0.28
const LOOK_HEIGHTS := [2.6, 2.6, 2.6, 2.6, 2.6, 5.2, 5.2, 5.2, 5.2]
const SWAY := 0.8
const TURN_PER_PIXEL := 0.011
const GRAB_HEIGHT := 0.4
const GRAB_RADIUS := 2.9
const SWAY_SPEED := 0.3

var camera := Camera3D.new()

var _places: Dictionary[int, Node3D] = {}
var _figures: Dictionary[int, SpiderFigure] = {}
var _goals: Dictionary[int, Vector3] = {}
var _turns: Dictionary[int, float] = {}
var _time := 0.0
var _distance := 0.0
var _look := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = FOV
	camera.far = FAR
	add_child(camera)


func show_players(players: Array) -> void:
	var line := players.duplicate()
	line.sort_custom(func(a: PlayerInfo, b: PlayerInfo) -> bool: return a.slot < b.slot)
	var fresh := _places.is_empty()
	var present := line.map(func(info: PlayerInfo) -> int: return info.id)
	for id: int in _places.keys():
		if not present.has(id):
			_drop(id)
	for i in line.size():
		var info: PlayerInfo = line[i]
		_goals[info.id] = _spot(i, line.size())
		if not _places.has(info.id):
			_add(info, fresh)
		_figures[info.id].show_spider(info.colors, info.ability, info.weapon)
	if fresh:
		_distance = CAMERA_DISTANCES[line.size()]
		_look = LOOK_HEIGHTS[line.size()]
		_place_camera()


func name_position(id: int) -> Vector2:
	return camera.unproject_position(_figures[id].global_position + Vector3.UP * NAME_HEIGHT)


func player_at(point: Vector2) -> int:
	var from := camera.project_ray_origin(point)
	var along := camera.project_ray_normal(point)
	var found := 0
	var nearest := INF
	for id in _figures:
		var offset := _figures[id].global_position + Vector3.UP * GRAB_HEIGHT - from
		var distance := offset.dot(along)
		if distance > 0.0 and distance < nearest and (offset - along * distance).length() < GRAB_RADIUS:
			nearest = distance
			found = id
	return found


func turn(id: int, pixels: float) -> void:
	if _figures.has(id):
		_turns[id] = wrapf(_turns.get(id, 0.0) + pixels * TURN_PER_PIXEL, -PI, PI)


func _process(delta: float) -> void:
	if not visible or _places.is_empty():
		return
	_time += delta
	var weight := 1.0 - exp(-MOVE_SPEED * delta)
	for id in _places:
		var place := _places[id]
		place.position = place.position.lerp(_goals[id], weight)
		_figures[id].rotation.y = PI + place.position.x * TURN_IN / SPACING + _turns.get(id, 0.0)
		_figures[id].dance(delta)
	weight = 1.0 - exp(-CAMERA_SPEED * delta)
	_distance = lerpf(_distance, CAMERA_DISTANCES[_places.size()], weight)
	_look = lerpf(_look, LOOK_HEIGHTS[_places.size()], weight)
	_place_camera()


func _place_camera() -> void:
	var from := Vector3(sin(_time * SWAY_SPEED) * SWAY, _look + (_distance - 10.0) * CAMERA_HEIGHT, _distance)
	camera.transform = Transform3D(Basis.looking_at(Vector3(0.0, _look, 0.0) - from), from)


func _spot(index: int, count: int) -> Vector3:
	var front := mini(count, ROW_SIZE)
	if index < front:
		return Vector3((index - (front - 1) * 0.5) * SPACING, FRONT_HEIGHT, 0.0)
	var back := count - front
	return Vector3((index - front - (back - 1) * 0.5 + (BACK_SHIFT / SPACING if back == ROW_SIZE else 0.0)) * SPACING, BACK_HEIGHT, -BACK_DEPTH)


func _add(info: PlayerInfo, at_once: bool) -> void:
	var place := Node3D.new()
	place.position = _goals[info.id]
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(BLOCK.x, BLOCK_FOOT + BACK_HEIGHT, BLOCK.y)
	var material := StandardMaterial3D.new()
	material.albedo_color = info.color().darkened(BLOCK_TONE)
	material.roughness = 1.0
	box.material = material
	block.mesh = box
	block.position.y = -box.size.y * 0.5
	place.add_child(block)
	var figure := SpiderFigure.new()
	figure.position.y = SpiderFigure.STAND_HEIGHT
	figure.energy = ENERGY
	figure.loosen()
	place.add_child(figure)
	add_child(place)
	_places[info.id] = place
	_figures[info.id] = figure
	if at_once:
		return
	figure.scale = Vector3.ONE * 0.01
	var tween := figure.create_tween()
	tween.tween_property(figure, "scale", Vector3.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _drop(id: int) -> void:
	_places[id].queue_free()
	_places.erase(id)
	_figures.erase(id)
	_goals.erase(id)
	_turns.erase(id)

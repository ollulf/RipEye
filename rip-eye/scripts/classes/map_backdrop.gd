class_name MapBackdrop
extends Node3D

signal changed

const FOV := 65.0
const FAR := 2000.0
const DRIFT := 5.0
const DRIFT_SPEED := 0.35

static var _kept: PackedScene
static var _kept_index := -1

var _camera := Camera3D.new()
var _map: Node3D
var _shown := -1
var _wanted := -1
var _requested := -1
var _time := 0.0


func _ready() -> void:
	_camera.fov = FOV
	_camera.far = FAR
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)


func open(index: int) -> void:
	_wanted = index
	if _shown == index or _kept_index == index or _requested == index:
		return
	_requested = index
	ResourceLoader.load_threaded_request(Level.MAPS[index].scene)


func update() -> void:
	if _wanted < 0 or _wanted == _shown:
		return
	if _kept_index != _wanted:
		var path: String = Level.MAPS[_wanted].scene
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_kept = ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED else load(path)
		_kept_index = _wanted
		_requested = -1
	_build()
	changed.emit()


func shown_map() -> int:
	return _shown


func is_open() -> bool:
	return _map != null


func look() -> void:
	_camera.make_current()


func _process(delta: float) -> void:
	update()
	if _map == null:
		return
	_time += delta
	var view: Dictionary = Level.MAPS[_shown].view
	var from: Vector3 = view.from
	var to: Vector3 = view.to
	var side := (to - from).cross(Vector3.UP).normalized()
	_camera.look_at_from_position(from + side * sin(_time * DRIFT_SPEED) * DRIFT, to)


func _build() -> void:
	if _map:
		_map.free()
	_shown = _wanted
	_map = _kept.instantiate()
	_map.set_script(null)
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	for prop: RigidBody3D in _map.get_node("Props").get_children():
		prop.freeze = true
	add_child(_map)
	Level.clear_stage(_map, _shown)

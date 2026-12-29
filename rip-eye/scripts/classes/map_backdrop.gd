class_name MapBackdrop
extends Node3D

const FOV := 65.0
const FAR := 2000.0
const DRIFT := 5.0
const DRIFT_SPEED := 0.35

var _camera := Camera3D.new()
var _map: Node3D
var _shown := -1
var _wanted := -1
var _requested := -1
var _time := 0.0


func _ready() -> void:
	_camera.fov = FOV
	_camera.far = FAR
	add_child(_camera)


func prepare(index: int) -> void:
	if _requested == index:
		return
	_requested = index
	ResourceLoader.load_threaded_request(Level.MAPS[index].scene)


func open(index: int) -> void:
	prepare(index)
	_wanted = index


func close() -> void:
	_wanted = -1
	_shown = -1
	if _map:
		_map.queue_free()
		_map = null


func is_open() -> bool:
	return _map != null


func _process(delta: float) -> void:
	if _wanted >= 0 and _wanted != _shown:
		var status := ResourceLoader.load_threaded_get_status(Level.MAPS[_wanted].scene)
		if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_build()
	if _map == null:
		return
	_time += delta
	var view: Dictionary = Level.MAPS[_shown].view
	var from: Vector3 = view.from
	var to: Vector3 = view.to
	var side := (to - from).cross(Vector3.UP).normalized()
	_camera.look_at_from_position(from + side * sin(_time * DRIFT_SPEED) * DRIFT, to)


func _build() -> void:
	var index := _wanted
	close()
	_wanted = index
	_shown = index
	var scene: PackedScene = load(Level.MAPS[index].scene)
	_map = scene.instantiate()
	_map.set_script(null)
	_map.process_mode = Node.PROCESS_MODE_DISABLED
	for prop: RigidBody3D in _map.get_node("Props").get_children():
		prop.freeze = true
	add_child(_map)
	_camera.make_current()

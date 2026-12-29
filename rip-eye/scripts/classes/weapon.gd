class_name Weapon
extends RefCounted

enum Kind { NORMAL, DOUBLE, BIG }

static var LIST: Array[Weapon] = [
	Weapon.new({
		"kind": Kind.NORMAL, "name": "Standard", "text": "8 rockets",
		"launcher": "res://scenes/launchers/normal.tscn", "rocket": "res://scenes/rocket.tscn",
		"tubes": 8, "reload_time": 2.0, "bot_reload_below": 4, "bot_salvo_min": 3, "bot_salvo_max": 4, "speed": 80.0, "recoil": 3.0,
		"kill_radius": 4.0, "push_radius": 13.0, "push": 30.0, "prop_push": 38.0, "explosion": "res://scenes/explosion.tscn", "blast_size": 1.0,
		"tube_scale": 0.45, "fire_sound": &"rocket_fire", "fire_db": -2.0, "fire_size": 20.0,
		"explosion_sound": &"explosion", "explosion_db": 3.0, "explosion_size": 38.0,
	}),
	Weapon.new({
		"kind": Kind.DOUBLE, "name": "Double", "text": "2 fast rockets",
		"launcher": "res://scenes/launchers/double.tscn", "rocket": "res://scenes/rocket_fast.tscn",
		"tubes": 2, "reload_time": 1.3, "bot_reload_below": 2, "speed": 200.0, "recoil": 4.0,
		"kill_radius": 3.0, "push_radius": 13.0, "push": 30.0, "prop_push": 38.0, "explosion": "res://scenes/explosion.tscn", "blast_size": 0.8,
		"tube_scale": 0.45, "fire_sound": &"rocket_fire_fast", "fire_db": -2.0, "fire_size": 18.0,
		"explosion_sound": &"explosion", "explosion_db": 3.0, "explosion_size": 38.0,
	}),
	Weapon.new({
		"kind": Kind.BIG, "name": "Big", "text": "1 huge blast",
		"launcher": "res://scenes/launchers/big.tscn", "rocket": "res://scenes/rocket_big.tscn",
		"tubes": 1, "reload_time": 2.5, "bot_reload_below": 1, "speed": 55.0, "recoil": 12.0,
		"kill_radius": 12.0, "push_radius": 28.0, "push": 45.0, "prop_push": 57.0, "explosion": "res://scenes/explosion_big.tscn", "blast_size": 1.5,
		"tube_scale": 0.75, "fire_sound": &"rocket_fire_big", "fire_db": 0.0, "fire_size": 26.0,
		"explosion_sound": &"explosion_big", "explosion_db": 2.0, "explosion_size": 50.0,
	}),
]

static var _scenes: Dictionary[String, PackedScene] = {}

var kind := Kind.NORMAL
var name := ""
var text := ""
var launcher := ""
var rocket := ""
var tubes := 1
var reload_time := 1.0
var bot_reload_below := 1
var bot_salvo_min := 1
var bot_salvo_max := 1
var speed := 1.0
var recoil := 0.0
var kill_radius := 1.0
var push_radius := 1.0
var push := 1.0
var prop_push := 1.0
var explosion := ""
var blast_size := 1.0
var tube_scale := 1.0
var fire_sound := &""
var fire_db := 0.0
var fire_size := 1.0
var explosion_sound := &""
var explosion_db := 0.0
var explosion_size := 1.0


func _init(values: Dictionary) -> void:
	for key: String in values:
		set(key, values[key])


static func is_valid(index: int) -> bool:
	return index >= 0 and index < LIST.size()


static func of(index: int) -> Weapon:
	return LIST[index if is_valid(index) else 0]


static func load_scenes() -> void:
	for weapon in LIST:
		_scene(weapon.launcher)
		_scene(weapon.rocket)
		_scene(weapon.explosion)


func make_rocket() -> Rocket:
	var made: Rocket = _scene(rocket).instantiate()
	made.weapon = self
	made.speed = speed
	made.tube_scale = tube_scale
	return made


func make_explosion() -> Explosion:
	var made: Explosion = _scene(explosion).instantiate()
	made.weapon = self
	return made


func mount(parent: Node3D) -> MeshInstance3D:
	var old := parent.get_node_or_null("Pod")
	if old:
		parent.remove_child(old)
		old.queue_free()
	var pod: MeshInstance3D = _scene(launcher).instantiate()
	pod.name = "Pod"
	parent.add_child(pod)
	return pod


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]

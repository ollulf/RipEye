extends Node3D

const SPIDER_SCENE := preload("res://scenes/spider.tscn")
const ROCKET_SCENE := preload("res://scenes/rocket.tscn")
const SNAPSHOT_EVERY := 2
const FULL_SNAPSHOT_EVERY := 60
const FIRE_INTERVAL_MSEC := 100
const ROCKETS_PER_PACKET := 45
const PROP_FOLLOW_SPEED := 15.0
const PROP_SNAP_DISTANCE := 20.0

var _spiders: Dictionary[int, Spider] = {}
var _rockets: Dictionary[int, Rocket] = {}
var _props: Array[RigidBody3D] = []
var _prop_targets: Array[Transform3D] = []
var _last_fire: Dictionary[int, int] = {}
var _next_rocket := 1
var _tick := 0

@onready var _level: Level = $Level
@onready var _spider_root: Node3D = $Spiders
@onready var _rocket_root: Node3D = $Rockets


func _ready() -> void:
	for prop: RigidBody3D in _level.props.get_children():
		_props.append(prop)
		_prop_targets.append(prop.transform)
		prop.freeze = not NetworkManager.is_host()
	for info: PlayerInfo in NetworkManager.players.values():
		_add_spider(info)
	NetworkManager.players_changed.connect(_remove_missing)
	GameManager.match_began.connect(_on_match_began)
	GameManager.snapshot_received.connect(_on_snapshot)
	GameManager.rockets_received.connect(_on_rockets)
	GameManager.fire_requested.connect(_on_fire_requested)
	GameManager.rocket_fired.connect(_on_rocket_fired)
	GameManager.spider_hit.connect(_on_spider_hit)
	GameManager.spider_moved.connect(_on_spider_moved)
	GameManager.report_arena_loaded()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	var wanted := Input.MOUSE_MODE_VISIBLE if PauseMenu.is_open() else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != wanted and get_window().has_focus():
		Input.mouse_mode = wanted


func _physics_process(delta: float) -> void:
	if not NetworkManager.in_session():
		return
	if not NetworkManager.is_host():
		_follow_props(delta)
	if GameManager.state != GameManager.State.PLAYING:
		return
	_tick += 1
	if NetworkManager.is_host():
		_check_hits()
		if _tick % SNAPSHOT_EVERY == 0:
			_send_snapshot()
	elif _tick % SNAPSHOT_EVERY == 0:
		var me: Spider = _spiders.get(NetworkManager.my_id())
		if me:
			GameManager.send_spider(me.life, me.global_position, me.yaw)


func _check_hits() -> void:
	for id: int in _rockets.keys():
		var rocket := _rockets[id]
		if not is_instance_valid(rocket) or rocket.is_queued_for_deletion():
			_rockets.erase(id)
			continue
		for spider: Spider in _spiders.values():
			if spider.player_id == rocket.owner_id or spider.is_safe() or rocket.swept_distance(spider.global_position) > Spider.HIT_RADIUS + Rocket.HIT_RADIUS:
				continue
			GameManager.score_hit(rocket.owner_id, spider.player_id, spider.life + 1)
			if GameManager.state != GameManager.State.PLAYING:
				return
		rocket.last_position = rocket.global_position


func _send_snapshot() -> void:
	var spiders := PackedFloat32Array()
	for spider: Spider in _spiders.values():
		var at := spider.global_position
		spiders.append_array([spider.slot, spider.life, at.x, at.y, at.z, spider.yaw])
	var props := PackedFloat32Array()
	var full := _tick % FULL_SNAPSHOT_EVERY == 0
	for i in _props.size():
		if _props[i].sleeping and not full:
			continue
		var at := _props[i].position
		var turn := _props[i].quaternion
		props.append_array([i, at.x, at.y, at.z, turn.x, turn.y, turn.z, turn.w])
	GameManager.send_snapshot(spiders, props)
	var rockets := PackedFloat32Array()
	for rocket: Rocket in _rockets.values():
		if not is_instance_valid(rocket):
			continue
		var at := rocket.global_position
		var velocity := rocket.current_velocity()
		rockets.append_array([rocket.rocket_id, at.x, at.y, at.z, velocity.x, velocity.y, velocity.z])
		if rockets.size() >= ROCKETS_PER_PACKET * 7:
			GameManager.send_rockets(rockets)
			rockets = PackedFloat32Array()
	if not rockets.is_empty():
		GameManager.send_rockets(rockets)


func _follow_props(delta: float) -> void:
	var weight := 1.0 - exp(-PROP_FOLLOW_SPEED * delta)
	for i in _props.size():
		var prop := _props[i]
		if prop.position.distance_to(_prop_targets[i].origin) > PROP_SNAP_DISTANCE:
			prop.transform = _prop_targets[i]
			prop.reset_physics_interpolation()
		else:
			prop.transform = prop.transform.interpolate_with(_prop_targets[i], weight)


func _on_match_began() -> void:
	for spider: Spider in _spiders.values():
		spider.begin()


func _on_spider_moved(id: int, life: int, at: Vector3, yaw: float) -> void:
	var spider: Spider = _spiders.get(id)
	if spider and spider.life == life:
		spider.apply_remote(at, yaw)


func _on_snapshot(spiders: PackedFloat32Array, props: PackedFloat32Array) -> void:
	for i in range(0, spiders.size() - 5, 6):
		for spider: Spider in _spiders.values():
			if spider.slot == int(spiders[i]) and not spider.is_local and spider.life == int(spiders[i + 1]):
				spider.apply_remote(Vector3(spiders[i + 2], spiders[i + 3], spiders[i + 4]), spiders[i + 5])
	for i in range(0, props.size() - 7, 8):
		var turn := Quaternion(props[i + 4], props[i + 5], props[i + 6], props[i + 7]).normalized()
		_prop_targets[int(props[i])] = Transform3D(Basis(turn), Vector3(props[i + 1], props[i + 2], props[i + 3]))


func _on_rockets(data: PackedFloat32Array) -> void:
	for i in range(0, data.size() - 6, 7):
		var id := int(data[i])
		if _rockets.has(id) and is_instance_valid(_rockets[id]):
			_rockets[id].apply_remote(Vector3(data[i + 1], data[i + 2], data[i + 3]), Vector3(data[i + 4], data[i + 5], data[i + 6]))


func _on_fire_requested(id: int, left: bool) -> void:
	var spider: Spider = _spiders.get(id)
	var now := Time.get_ticks_msec()
	if spider == null or now - _last_fire.get(id, -FIRE_INTERVAL_MSEC) < FIRE_INTERVAL_MSEC:
		return
	_last_fire[id] = now
	GameManager.fire_rocket(_next_rocket, id, spider.barrel(left), spider.yaw)
	_next_rocket += 1


func _on_rocket_fired(id: int, shooter_id: int, start: Vector3, yaw: float) -> void:
	var rocket: Rocket = ROCKET_SCENE.instantiate()
	_rocket_root.add_child(rocket)
	rocket.launch(id, shooter_id, start, Basis(Vector3.UP, yaw) * Vector3.FORWARD, NetworkManager.is_host())
	rocket.tree_exited.connect(func() -> void: _rockets.erase(id))
	_rockets[id] = rocket


func _on_spider_hit(_attacker_id: int, victim_id: int, life: int) -> void:
	if _spiders.has(victim_id):
		_spiders[victim_id].respawn(life)


func _add_spider(info: PlayerInfo) -> void:
	var spider: Spider = SPIDER_SCENE.instantiate()
	_spider_root.add_child(spider)
	spider.setup(info, _level.spawn_point(info.slot))
	_spiders[info.id] = spider


func _remove_missing() -> void:
	for id: int in _spiders.keys():
		if not NetworkManager.players.has(id):
			_spiders[id].queue_free()
			_spiders.erase(id)

extends Node3D

const SPIDER_SCENE := preload("res://scenes/spider.tscn")
const SNAPSHOT_EVERY := 2
const FULL_SNAPSHOT_EVERY := 60
const FRAMES_BEFORE_READY := 3
const FIRE_INTERVAL_MSEC := 100
const WEB_SCENE := preload("res://scenes/web_ball.tscn")
const SPLAT_SCENE := preload("res://scenes/web_splat.tscn")
const PROP_PUSH_SPEED := 1.2
const PROP_SOUND_RADIUS := 9.0
const PROP_FOLLOW_SPEED := 15.0
const PROP_SNAP_DISTANCE := 20.0

var _spiders: Dictionary[int, Spider] = {}
var _rockets: Dictionary[int, Rocket] = {}
var _props: Array[RigidBody3D] = []
var _prop_radii: Array[float] = []
var _prop_targets: Array[Transform3D] = []
var _last_fire: Dictionary[int, int] = {}
var _next_rocket := 1
var _tick := 0

@onready var _level: Level = _load_level()
@onready var _spider_root: Node3D = $Spiders
@onready var _rocket_root: Node3D = $Rockets


func _ready() -> void:
	Weapon.load_scenes()
	for prop: RigidBody3D in _level.props.get_children():
		_props.append(prop)
		_prop_targets.append(prop.transform)
		var mesh: MeshInstance3D = prop.get_node("Mesh")
		_prop_radii.append((mesh.transform * mesh.get_aabb()).size.length() * 0.28)
		prop.freeze = not NetworkManager.is_host()
	for info: PlayerInfo in NetworkManager.players.values():
		_add_spider(info)
	_give_crown()
	NetworkManager.players_changed.connect(_remove_missing)
	NetworkManager.players_changed.connect(_give_crown)
	GameManager.match_began.connect(_on_match_began)
	GameManager.snapshot_received.connect(_on_snapshot)
	GameManager.rocket_exploded.connect(_on_rocket_exploded)
	GameManager.fire_requested.connect(_on_fire_requested)
	GameManager.rocket_fired.connect(_on_rocket_fired)
	GameManager.web_requested.connect(_on_web_requested)
	GameManager.web_landed.connect(_on_web_landed)
	GameManager.hook_changed.connect(_on_hook_changed)
	GameManager.spider_dashed.connect(_on_spider_dashed)
	GameManager.reload_requested.connect(_on_reload_requested)
	GameManager.reload_started.connect(_on_reload_started)
	GameManager.spider_freed.connect(_on_spider_freed)
	GameManager.spider_hit.connect(_on_spider_hit)
	GameManager.spider_respawned.connect(_on_spider_respawned)
	GameManager.spider_moved.connect(_on_spider_moved)
	GameManager.late_arrival.connect(_on_late_arrival)
	GameManager.match_caught_up.connect(_on_match_caught_up)
	for i in FRAMES_BEFORE_READY:
		await get_tree().process_frame
	GameManager.report_arena_loaded()


func _load_level() -> Level:
	var level: Level = load(Level.MAPS[NetworkManager.map].scene).instantiate()
	add_child(level)
	move_child(level, 0)
	return level


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	var choosing := Spider.local != null and Spider.local.dead and GameManager.state == GameManager.State.PLAYING
	var wanted := Input.MOUSE_MODE_VISIBLE if PauseMenu.is_open() or choosing else Input.MOUSE_MODE_CAPTURED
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
		_advance_rockets(delta)
		_push_props()
		_respawn_waiting()
		if _tick % SNAPSHOT_EVERY == 0:
			_send_snapshot()
	else:
		_advance_rockets(delta)
		if _tick % SNAPSHOT_EVERY == 0:
			_send_own_spider()


func _send_own_spider() -> void:
	var me: Spider = _spiders.get(NetworkManager.my_id())
	if me and not me.dead:
		GameManager.send_spider(me.life, me.global_position, me.orientation.get_rotation_quaternion(), me.air_state(), me.aim)


func _living() -> Array:
	return _spiders.values().filter(func(spider: Spider) -> bool: return not spider.dead)


func _respawn_waiting() -> void:
	for spider: Spider in _spiders.values():
		if spider.dead and spider.respawn_left <= 0.0:
			GameManager.respawn_spider(spider.player_id)


func _advance_rockets(delta: float) -> void:
	for rocket: Rocket in _rockets.values():
		var impact := rocket.advance(delta, _living())
		if impact.is_empty():
			continue
		if NetworkManager.is_host():
			if rocket is WebBall:
				_land_web(rocket, impact)
			else:
				_explode(rocket, impact)
			if GameManager.state != GameManager.State.PLAYING:
				return
		else:
			rocket.stop()


func _explode(rocket: Rocket, impact: Dictionary) -> void:
	var center: Vector3 = impact.position
	var shooter := rocket.owner_id
	var victims: Array[Spider] = []
	for spider: Spider in _spiders.values():
		if spider.player_id == shooter or spider.is_safe() or GameManager.is_loading(spider.player_id):
			continue
		if spider.player_id == impact.victim or spider.global_position.distance_to(center) <= rocket.weapon.kill_radius:
			victims.append(spider)
	GameManager.explode_rocket(rocket.rocket_id, center, rocket.weapon.kind)
	var points := victims.map(func(victim: Spider) -> int: return GameManager.points_for(victim.player_id))
	for i in victims.size():
		GameManager.score_hit(shooter, victims[i].player_id, victims[i].life + 1, points[i])


func _land_web(ball: Rocket, impact: Dictionary) -> void:
	var victim: Spider = _spiders.get(impact.victim)
	var victim_id := victim.player_id if victim and victim.can_be_stuck() and not GameManager.is_loading(victim.player_id) else 0
	GameManager.land_web(ball.rocket_id, impact.position, impact.normal, victim_id)


func _push_props() -> void:
	for spider: Spider in _living():
		for i in _props.size():
			var offset := _props[i].global_position - spider.global_position
			if offset.length() > _prop_radii[i] + Spider.PUSH_RADIUS:
				continue
			var direction := (offset.normalized() + Vector3.UP * 0.2).normalized()
			var wanted := maxf(spider.motion.dot(direction) * PROP_PUSH_SPEED, 2.0)
			var current := _props[i].linear_velocity.dot(direction)
			if current < wanted:
				_props[i].linear_velocity += direction * (wanted - current)


func _send_snapshot() -> void:
	var spiders := PackedFloat32Array()
	for spider: Spider in _living():
		var at := spider.global_position
		var turn := spider.orientation.get_rotation_quaternion()
		spiders.append_array([spider.slot, spider.life, at.x, at.y, at.z, turn.x, turn.y, turn.z, turn.w, spider.air_state(), spider.aim.x, spider.aim.y, spider.aim.z])
	GameManager.send_snapshot(spiders, _prop_data(_tick % FULL_SNAPSHOT_EVERY == 0))


func _prop_data(full: bool) -> PackedFloat32Array:
	var props := PackedFloat32Array()
	for i in _props.size():
		if _props[i].sleeping and not full:
			continue
		var at := _props[i].position
		var turn := _props[i].quaternion
		props.append_array([i, at.x, at.y, at.z, turn.x, turn.y, turn.z, turn.w])
	return props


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


func _on_late_arrival(id: int) -> void:
	var spiders := {}
	for spider: Spider in _spiders.values():
		spiders[spider.player_id] = spider.pack_state()
	GameManager.catch_up(id, spiders, _prop_data(true))


func _on_match_caught_up(spiders: Dictionary, props: PackedFloat32Array) -> void:
	for id: int in spiders:
		if _spiders.has(id):
			_spiders[id].apply_state(spiders[id])
	_on_snapshot(PackedFloat32Array(), props)


func _on_spider_moved(id: int, life: int, at: Vector3, turn: Quaternion, air: int, aim: Vector3) -> void:
	var spider: Spider = _spiders.get(id)
	if spider and spider.life == life:
		spider.apply_remote(at, turn, air, aim)


func _on_snapshot(spiders: PackedFloat32Array, props: PackedFloat32Array) -> void:
	for i in range(0, spiders.size() - 12, 13):
		for spider: Spider in _spiders.values():
			if spider.slot == int(spiders[i]) and not spider.is_local and spider.life == int(spiders[i + 1]):
				var turn := Quaternion(spiders[i + 5], spiders[i + 6], spiders[i + 7], spiders[i + 8])
				spider.apply_remote(Vector3(spiders[i + 2], spiders[i + 3], spiders[i + 4]), turn, int(spiders[i + 9]), Vector3(spiders[i + 10], spiders[i + 11], spiders[i + 12]))
	for i in range(0, props.size() - 7, 8):
		var turn := Quaternion(props[i + 4], props[i + 5], props[i + 6], props[i + 7]).normalized()
		_prop_targets[int(props[i])] = Transform3D(Basis(turn), Vector3(props[i + 1], props[i + 2], props[i + 3]))


func _on_fire_requested(id: int, left: bool, aim: Vector3) -> void:
	var spider: Spider = _spiders.get(id)
	var now := Time.get_ticks_msec()
	if spider == null or not spider.can_fire() or now - _last_fire.get(id, -FIRE_INTERVAL_MSEC) < FIRE_INTERVAL_MSEC:
		return
	_last_fire[id] = now
	var tube := spider.next_tube(left)
	var start := spider.muzzle(tube)
	var block := PhysicsRayQueryParameters3D.create(spider.global_position, start, Rocket.BLOCK_MASK)
	if get_world_3d().direct_space_state.intersect_ray(block):
		start = spider.global_position
	var direction := (aim - start).normalized()
	if direction.is_zero_approx():
		return
	GameManager.fire_rocket(_next_rocket, id, start, direction, tube, spider.weapon.kind)
	_next_rocket += 1


func _on_web_requested(id: int, aim: Vector3) -> void:
	var spider: Spider = _spiders.get(id)
	if spider == null or spider.dead or spider.web_left > 0.0 or spider.ability != PlayerInfo.Ability.WEB:
		return
	var start := spider.web_start()
	var block := PhysicsRayQueryParameters3D.create(spider.global_position, start, Rocket.BLOCK_MASK)
	if get_world_3d().direct_space_state.intersect_ray(block):
		start = spider.global_position
	var direction := (aim - start).normalized()
	if direction.is_zero_approx():
		return
	GameManager.fire_rocket(_next_rocket, id, start, direction, Spider.NO_TUBE)
	_next_rocket += 1


func _on_hook_changed(id: int, life: int, on: bool, at: Vector3, kind: int, index: int) -> void:
	var spider: Spider = _spiders.get(id)
	if spider == null or spider.is_simulated or spider.ability != PlayerInfo.Ability.HOOK:
		return
	if spider.life != life or spider.dead or spider.stuck:
		return
	if not on:
		spider.grapple.let_go()
		return
	var target: Node3D
	if kind == Grapple.Kind.SPIDER:
		target = _spiders.get(index)
	elif kind == Grapple.Kind.PROP and index >= 0 and index < _props.size():
		target = _props[index]
	spider.grapple.fire(at, kind as Grapple.Kind, target)


func _on_spider_dashed(id: int, direction: Vector3) -> void:
	var spider: Spider = _spiders.get(id)
	if spider and not spider.is_simulated and not spider.dead and spider.ability == PlayerInfo.Ability.THRUSTERS:
		spider.start_dash(direction)


func _on_rocket_fired(id: int, shooter_id: int, start: Vector3, direction: Vector3, tube: int, weapon: int) -> void:
	var web := tube == Spider.NO_TUBE
	var rocket: Rocket = WEB_SCENE.instantiate() if web else Weapon.of(weapon).make_rocket()
	_rocket_root.add_child(rocket)
	rocket.launch(id, shooter_id, start, direction)
	_rockets[id] = rocket
	var shooter: Spider = _spiders.get(shooter_id)
	if shooter == null:
		return
	if web:
		shooter.use_web()
	else:
		shooter.use_rocket(tube)
		if shooter.is_simulated:
			shooter.recoil(-direction * rocket.weapon.recoil)


func _on_web_landed(id: int, at: Vector3, normal: Vector3, victim_id: int) -> void:
	if _rockets.has(id):
		_rockets[id].finish()
		_rockets.erase(id)
	if _spiders.has(victim_id):
		_spiders[victim_id].stick()
	elif not normal.is_zero_approx():
		var splat: WebSplat = SPLAT_SCENE.instantiate()
		_rocket_root.add_child(splat)
		splat.place(at, normal)


func _on_reload_requested(id: int) -> void:
	var spider: Spider = _spiders.get(id)
	if spider and not spider.dead and spider.reload_left <= 0.0 and spider.ammo < spider.weapon.tubes:
		GameManager.start_reload(id)


func _on_reload_started(id: int) -> void:
	if _spiders.has(id):
		_spiders[id].start_reload()


func _on_spider_freed(id: int) -> void:
	if _spiders.has(id):
		_spiders[id].release()


func _on_rocket_exploded(id: int, at: Vector3, index: int) -> void:
	var weapon := Weapon.of(index)
	if _rockets.has(id):
		_rockets[id].finish()
		_rockets.erase(id)
	var explosion: Explosion = weapon.make_explosion()
	explosion.position = at
	_rocket_root.add_child(explosion)
	for spider: Spider in _spiders.values():
		if spider.is_simulated:
			spider.knock(Explosion.push_at(at, spider.global_position, weapon.push, weapon.push_radius))
	for prop in _props:
		if prop.global_position.distance_to(at) < PROP_SOUND_RADIUS:
			Sfx.play_at(&"pumpkin", prop.global_position, -4.0)
	if not NetworkManager.is_host():
		return
	for prop in _props:
		var push := Explosion.push_at(at, prop.global_position, weapon.prop_push, weapon.push_radius)
		if push.length() > 0.5:
			prop.linear_velocity += push
			prop.angular_velocity += push.cross(Vector3.UP) * 0.2


func _on_spider_hit(attacker_id: int, victim_id: int, life: int) -> void:
	if _spiders.has(attacker_id):
		Sfx.play_at(&"voice_score", _spiders[attacker_id].global_position, -2.0)
	if attacker_id == NetworkManager.my_id():
		Sfx.play(&"hit_confirm", 0.02, -6.0)
	if _spiders.has(victim_id):
		_spiders[victim_id].die(life, _spiders.get(attacker_id))


func _on_spider_respawned(id: int) -> void:
	if _spiders.has(id):
		_spiders[id].respawn()


func _add_spider(info: PlayerInfo) -> void:
	var spider: Spider = SPIDER_SCENE.instantiate()
	_spider_root.add_child(spider)
	spider.setup(info, _level.spawn_point(info.slot))
	_spiders[info.id] = spider
	if info.is_bot() and NetworkManager.is_host():
		var brain := BotBrain.new()
		brain.setup(spider, _spiders, info.level)
		spider.add_child(brain)


func _give_crown() -> void:
	var crown := GameManager.crown_id()
	for spider: Spider in _spiders.values():
		spider.wear_crown(spider.player_id == crown)


func _remove_missing() -> void:
	for id: int in _spiders.keys():
		if not NetworkManager.players.has(id):
			_spiders[id].queue_free()
			_spiders.erase(id)

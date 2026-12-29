class_name Spider
extends CharacterBody3D

enum Air { NONE, FALL, JUMP }

const RUN_SPEED := 24.0
const RUN_ACCELERATION := 110.0
const GRAVITY := 22.0
const AIR_ACCELERATION := 14.0
const MAX_FALL_SPEED := 70.0
const RIDE_HEIGHT := 1.55
const RIDE_STIFFNESS := 14.0
const PROBE_LENGTH := 3.4
const EDGE_REACH := 1.8
const GRIP_SLACK := 1.75
const GRIP_MIN_SPEED := 0.1
const ATTACH_DISTANCE := 2.1
const JUMP_SPEED := 25.0
const JUMP_WORLD_LIFT := 0.35
const DETACH_TIME := 0.15
const ALIGN_SPEED := 11.0
const AIR_ALIGN_SPEED := 5.0
const LANDING_LOOKAHEAD := 0.45
const STEP_INTERVAL_MSEC := 45
const LAND_LOUD_SPEED := 30.0
const CROUCH_DEPTH := 0.6
const TURN_PER_PIXEL := 0.003
const PITCH_DOWN_LIMIT := deg_to_rad(-70.0)
const PITCH_UP_LIMIT := deg_to_rad(55.0)
const HIT_RADIUS := 1.9
const PUSH_RADIUS := 1.8
const FOLLOW_SPEED := 22.0
const SNAP_DISTANCE := 25.0
const SNAP_TICKS := 2
const SAFE_MSEC := 2000
const FALL_LIMIT := -50.0
const AIM_DISTANCE := 1000.0
const AIM_CLEARANCE := 1.5
const AIM_SPEED := 20.0
const LAUNCHER_DOWN_LIMIT := deg_to_rad(-35.0)
const LAUNCHER_UP_LIMIT := deg_to_rad(75.0)
const NO_TUBE := -1
const MUZZLE_OFFSET := Vector3(0.0, 0.0, -0.3)
const KICK_DISTANCE := 0.3
const KICK_RECOVERY := 9.0
const WEB_COOLDOWN := 3.0
const WEB_START := Vector3(0.0, 2.1, 1.5)
const RAISE_ANGLE := deg_to_rad(-44.0)
const RAISE_LIFT := 0.55
const RAISE_TIME := 0.07
const RAISE_HOLD := 0.16
const RAISE_LOWER_TIME := 0.34
const DASH_SPEED := 80.0
const DASH_TIME := 0.2
const DASH_LEAVE_SPEED := 30.0
const THRUSTER_SHARE := 0.4
const DASH_COOLDOWN := 2.5
const DASH_LIFT := 0.45
const DASH_GLANCE := 0.7
const DASH_LEAN := deg_to_rad(24.0)
const LEAN_SPEED := 16.0
const RECOIL_FADE := 6.0
const RECOIL_HOP_SPEED := 6.0
const TIPS_BACK_AT := 0.9
const RESPAWN_TIME := 5.0
const CROWN_SCENE := "res://scenes/crown.tscn"
const CROWN_AT := Vector3(-0.44, 1.1, -1.0)
const CROWN_TILT := Vector3(deg_to_rad(4.0), 0.0, deg_to_rad(18.0))
const OWN_CROWN_AT := Vector3(0.0, 0.85, 2.0)
const OWN_CROWN_TILT := Vector3(deg_to_rad(24.0), 0.0, deg_to_rad(-9.0))
const BODY_LAYER := 2
const CORPSE_HEIGHT := 0.95
const CORPSE_HOP := 7.0
const CORPSE_DRIFT := 0.35
const CORPSE_MAX_DRIFT := 12.0
const CORPSE_TURN_SPEED := 9.0
const DEAD_TURN_SPEED := 0.12
const WATCH_DELAY := 0.9
const WATCH_LOST_TIME := 0.4
const LOOK_TURN_SPEED := 4.0
const LOOK_START := 2.2
const LOOK_BACK_SPEED := 4.0
const LOOK_FOV_MIN := 28.0
const LOOK_FRAME := 12.0
const LOOK_HEAD := 1.2
const WATCH_GLIDE_SPEED := 110.0
const WATCH_GLIDE_MIN := 0.8
const WATCH_GLIDE_MAX := 1.5
const WATCH_TURN_SPEED := 3.0
const WATCH_PITCH := deg_to_rad(-8.0)
const WATCH_TILT := deg_to_rad(-22.0)
const PULL_STALL_TIME := 0.3
const HOOK_LEAVE_SPEED := 42.0
const HOOK_ARRIVE_SPEED := 16.0
const WEB_THROW_SCALE := Vector3(1.45, 1.25, 1.45)
const WEB_LOOSE := 0.9
const STRING_START := Vector3(1.35, 0.35, -1.0)
const STUCK_TIME := 6.0
const STRUGGLES_TO_FREE := 6
const WEB_IMMUNE_MSEC := 1500
const GROUP := &"spiders"
const STUCK_FALL_DAMPING := 6.0
const WORLD_MASK := 1
const AIM_MASK := 7
const CAMERA_MARGIN := 0.4
const CAMERA_OFFSET := Vector3(0.0, 3.3, 7.8)
const CAMERA_CLOSE_LIFT := 0.6
const CAMERA_MIN_REACH := 0.36
const CAMERA_MASK := 5
const CAMERA_FOV := 65.0
const CAMERA_UP_FOV := 88.0
const ORBIT_FREE_PITCH := deg_to_rad(5.0)
const ORBIT_UP_SHARE := 0.75
const LEVEL_ANGLE := deg_to_rad(35.0)
const TILT_ANGLE := deg_to_rad(65.0)
const CAMERA_PULL_SPEED := 18.0
const CAMERA_RETURN_SPEED := 2.5
const CAMERA_MAX_LAG := 0.8
const CAMERA_SIDE_SPEED := 22.0
const CAMERA_HEIGHT_SPEED := 7.0
const VIEW_CALM_ANGLE := deg_to_rad(6.0)
const VIEW_FAST_ANGLE := deg_to_rad(50.0)
const VIEW_SLOW_SPEED := 1.5
const VIEW_FAST_SPEED := 9.0

static var local: Spider

var player_id := 0
var slot := 0
var life := 0
var spawn := Vector3.ZERO
var is_local := false
var is_simulated := false
var ability := PlayerInfo.Ability.WEB
var weapon: Weapon
var steering := Vector2.ZERO
var active := false
var orientation := Basis.IDENTITY
var airborne := true
var jumped := false
var aim := Vector3.FORWARD
var ammo := 0
var reload_left := 0.0
var web_left := 0.0
var stuck := false
var struggles_left := 0
var dead := false
var dash_cooldown := 0.0
var respawn_left := 0.0
var motion := Vector3.ZERO

var _pitch := 0.0
var _up := Vector3.UP
var _air_time := 0.0
var _landing_dip := 0.0
var _raise := 0.0
var _dip := 0.0
var _dash_left := 0.0
var _dash_direction := Vector3.ZERO
var _lean := Vector2.ZERO
var _recoil := Vector3.ZERO
var _raise_tween: Tween
var _loaded: Array[bool] = []
var _kick := 0.0
var _filled := 0
var _colors := SpiderColors.default_colors()
var _pod: MeshInstance3D
var _tips: Node3D
var _blast: CPUParticles3D
var _own_launcher: OwnLauncher
var _last_step := 0
var _snap_tick := -SNAP_TICKS
var _safe_until := 0
var _web_immune_until := 0
var _stuck_left := 0.0
var _target := Vector3.ZERO
var _target_orientation := Basis.IDENTITY
var _view := Basis.IDENTITY
var _focus := Vector3.ZERO
var _camera_reach := 1.0
var _camera_cut := true
var _killer: Spider
var _crown: Node3D
var _crowned := false
var _corpse_velocity := Vector3.ZERO
var _corpse_turn := Basis.IDENTITY
var _corpse_landed := false
var _watching := false
var _looking := false
var _look_at := Vector3.ZERO
var _look_from := Vector3.ZERO
var _look_basis := Basis.IDENTITY
var _look_offset := Vector2.ZERO
var _hidden_for := 0.0
var _watch_center := Vector3.ZERO
var _watch_yaw := 0.0
var _watch_tilt := 0.0
var _watch_dragging := false
var _glide := 1.0
var _glide_time := WATCH_GLIDE_MIN
var _glide_from := Transform3D.IDENTITY
var _glide_fov := CAMERA_FOV
var _pull_best := INF
var _pull_stalled := 0.0
var _thread_anchor := Vector3.ZERO
var _grip_shape := SphereShape3D.new()

@onready var grapple: Grapple = $Grapple

@onready var _pivot: Node3D = $Pivot
@onready var _body: Node3D = $Pivot/Body
@onready var _legs: SpiderLegs = $Pivot/Body/Legs
@onready var _eyes: SpiderEyes = $Pivot/Body/Eyes
@onready var _mount: Node3D = $Pivot/Body/Mount
@onready var _launcher: Node3D = $Pivot/Body/Launcher
@onready var _thrusters: Node3D = $Pivot/Body/Thrusters
@onready var _left_thruster: Thruster = $Pivot/Body/Thrusters/Left
@onready var _right_thruster: Thruster = $Pivot/Body/Thrusters/Right
@onready var _web: Node3D = $Pivot/Web
@onready var _camera: Camera3D = $Pivot/Camera
@onready var _name_label: Label3D = $Pivot/NameLabel
@onready var _thread: MeshInstance3D = $Thread


func setup(info: PlayerInfo, spawn_position: Vector3) -> void:
	_grip_shape.radius = PROBE_LENGTH
	player_id = info.id
	add_to_group(GROUP)
	_eyes.watcher = self
	slot = info.slot
	ability = info.ability
	_colors = info.colors
	_equip(info.weapon)
	SpiderColors.apply(_body, _colors)
	_thrusters.visible = ability == PlayerInfo.Ability.THRUSTERS
	is_local = info.id == NetworkManager.my_id()
	is_simulated = is_local or (info.is_bot() and NetworkManager.is_host())
	spawn = spawn_position
	if is_local:
		local = self
		_own_launcher = OwnLauncher.new(self)
		_own_launcher.dress(_pod)
	_legs.stepped.connect(_on_step)
	_fill_magazine()
	_name_label.text = info.name
	_name_label.modulate = info.color()
	_name_label.visible = not is_local
	_camera.current = is_local
	_reset_to_spawn()


func begin() -> void:
	active = true


func die(new_life: int, killer: Spider, silent := false) -> void:
	life = new_life
	_killer = killer
	_looking = false
	_hidden_for = 0.0
	_look_offset = Vector2.ZERO
	_watch_center = _pivot.global_position
	if not silent:
		Sfx.play_at(&"voice_hit", global_position, 2.0, 20.0)
	release()
	grapple.clear()
	dead = true
	_corpse_velocity = (motion * CORPSE_DRIFT).limit_length(CORPSE_MAX_DRIFT) + Vector3.UP * CORPSE_HOP
	_corpse_landed = false
	_corpse_turn = _on_back(Vector3.UP)
	active = false
	_stop_dash()
	dash_cooldown = 0.0
	reload_left = 0.0
	respawn_left = RESPAWN_TIME
	velocity = Vector3.ZERO
	motion = Vector3.ZERO
	steering = Vector2.ZERO
	_target = position
	_show_alive(false)
	_body.visible = not silent
	if not silent:
		_eyes.knock_out()
		FurPuff.burst(self, _colors)


func respawn() -> void:
	dead = false
	respawn_left = 0.0
	var info: PlayerInfo = NetworkManager.players.get(player_id)
	if info:
		ability = info.ability
		_equip(info.weapon)
	_thrusters.visible = ability == PlayerInfo.Ability.THRUSTERS
	_fill_magazine()
	reload_left = 0.0
	web_left = 0.0
	_safe_until = Time.get_ticks_msec() + SAFE_MSEC
	_stop_watching()
	grapple.clear()
	_reset_to_spawn()
	_show_alive(true)
	active = true


func wear_crown(on: bool) -> void:
	_crowned = on
	_show_crown()


func pack_state() -> Dictionary:
	return {
		"life": life, "dead": dead, "respawn_left": respawn_left, "ability": ability, "weapon": weapon.kind, "stuck": stuck,
		"position": global_position, "turn": orientation.get_rotation_quaternion(), "air": air_state(), "aim": aim,
		"loaded": _loaded, "reload_left": reload_left,
	}


func apply_state(state: Dictionary) -> void:
	if state.dead:
		if not dead:
			die(state.life, null, true)
		life = state.life
		respawn_left = state.respawn_left
		return
	if dead or life != state.life:
		respawn()
	life = state.life
	ability = state.ability
	_equip(state.weapon)
	_thrusters.visible = ability == PlayerInfo.Ability.THRUSTERS
	active = true
	if is_local:
		return
	_loaded.assign(state.loaded)
	ammo = _loaded.count(true)
	reload_left = state.reload_left
	_filled = 0
	for i in weapon.tubes:
		_tips.get_child(i).visible = _loaded[i]
	if reload_left > 0.0:
		_put_tips_back(false)
	apply_remote(state.position, state.turn, state.air, state.aim)
	orientation = _target_orientation
	_snap()
	if state.stuck and not stuck:
		stick()


func is_safe() -> bool:
	return dead or Time.get_ticks_msec() < _safe_until


func next_tube(left: bool) -> int:
	var half := floori(weapon.tubes / 2.0)
	for i in weapon.tubes:
		var tube := i if left else (i + half) % weapon.tubes
		if _loaded[tube]:
			return tube
	return NO_TUBE


func muzzle(tube: int) -> Vector3:
	var tip: Node3D = _tips.get_child(tube)
	return global_position + orientation * (_launcher.transform * (tip.position + MUZZLE_OFFSET))


func apply_remote(new_position: Vector3, turn: Quaternion, air: int, new_aim: Vector3) -> void:
	if dead:
		return
	_target = new_position
	_target_orientation = Basis(turn.normalized())
	var now_airborne := air != Air.NONE
	if now_airborne and not airborne:
		_thread_anchor = global_position
	if airborne and not now_airborne:
		_land_sound(motion.length())
		_landing_dip = 0.6
	if air == Air.JUMP and not jumped:
		_jump_voice()
	airborne = now_airborne
	jumped = air == Air.JUMP
	if new_aim.length() > 0.5:
		aim = new_aim.normalized()


func air_state() -> int:
	if not airborne:
		return Air.NONE
	return Air.JUMP if jumped else Air.FALL


func face(direction: Vector3) -> void:
	var flat := direction.slide(_view.y)
	if flat.length() < 0.01:
		return
	_view = _basis_facing(flat.normalized(), _view.y)
	_pitch = clampf(PI * 0.5 - direction.angle_to(_view.y), PITCH_DOWN_LIMIT, PITCH_UP_LIMIT)
	_follow_view()


func jump() -> void:
	if stuck:
		_struggle()
		return
	if not active or airborne:
		return
	var direction := (_up + Vector3.UP * JUMP_WORLD_LIFT).normalized()
	var run := velocity.slide(_up)
	_leave_surface()
	jumped = true
	velocity = run + direction * JUMP_SPEED
	_jump_voice()


func web_start() -> Vector3:
	return global_position + orientation * WEB_START


func can_fire() -> bool:
	return ammo > 0 and reload_left <= 0.0 and not dead and not grapple.is_busy()


func use_rocket(tube: int) -> void:
	if tube >= weapon.tubes:
		return
	_loaded[tube] = false
	_tips.get_child(tube).hide()
	_kick = KICK_DISTANCE
	_blast.restart()
	Sfx.play_at(weapon.fire_sound, _launcher.global_position, weapon.fire_db, weapon.fire_size)
	ammo = _loaded.count(true)
	if ammo == 0:
		start_reload()


func start_reload() -> void:
	if reload_left > 0.0 or ammo == weapon.tubes:
		return
	reload_left = weapon.reload_time
	_filled = 0


func use_web() -> void:
	web_left = WEB_COOLDOWN
	Sfx.play_at(&"web_shot", global_position)
	if _raise_tween:
		_raise_tween.kill()
	_raise_tween = create_tween()
	_raise_tween.tween_property(self, "_raise", 1.0, RAISE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_raise_tween.tween_interval(RAISE_HOLD)
	_raise_tween.tween_property(self, "_raise", 0.0, RAISE_LOWER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func string_start() -> Vector3:
	return _pivot.global_transform * STRING_START


func fire_hook(at: Vector3) -> void:
	if ability != PlayerInfo.Ability.HOOK or stuck or not active or GameManager.state != GameManager.State.PLAYING:
		return
	if grapple.is_busy():
		_drop_hook(HOOK_LEAVE_SPEED)
		return
	if not grapple.is_ready():
		return
	var direction := (at - global_position).normalized()
	var end := global_position + direction * Grapple.RANGE
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, end, AIM_MASK, [get_rid()]))
	var kind := Grapple.Kind.NOTHING
	var index := 0
	var target: Node3D
	if hit:
		end = hit.position
		kind = Grapple.Kind.WORLD
		if hit.collider is Spider:
			kind = Grapple.Kind.SPIDER
			target = hit.collider
			index = hit.collider.player_id
		elif hit.collider is RigidBody3D:
			kind = Grapple.Kind.PROP
			target = hit.collider
			index = hit.collider.get_index()
	_pull_best = INF
	_pull_stalled = 0.0
	grapple.fire(end, kind, target)
	GameManager.send_hook(player_id, life, true, end, kind, index)


func hook_reaches() -> bool:
	return global_position.distance_to(aim_point()) <= Grapple.RANGE


func recoil(push: Vector3) -> void:
	if not active or stuck:
		return
	if not airborne and push.dot(_up) > RECOIL_HOP_SPEED:
		_leave_surface()
	if airborne:
		velocity += push
		return
	var along := push.slide(_up)
	velocity += along
	_recoil += along


func dash(direction: Vector3) -> void:
	if ability != PlayerInfo.Ability.THRUSTERS or dash_cooldown > 0.0 or stuck or not active or GameManager.state != GameManager.State.PLAYING:
		return
	if not airborne:
		if direction.normalized().dot(_up) > DASH_LIFT:
			_leave_surface()
		else:
			direction = direction.slide(_up)
	if direction.length() < 0.05:
		direction = -orientation.z
	start_dash(direction.normalized())
	GameManager.send_dash(player_id, _dash_direction)


func start_dash(direction: Vector3) -> void:
	_dash_direction = direction
	_dash_left = DASH_TIME
	dash_cooldown = DASH_COOLDOWN
	var local := orientation.inverse() * direction
	if local.x > -THRUSTER_SHARE:
		_left_thruster.burn(DASH_TIME, local)
	if local.x < THRUSTER_SHARE:
		_right_thruster.burn(DASH_TIME, local)
	Sfx.play_at(&"dash", global_position, 0.0, 18.0)


func can_be_stuck() -> bool:
	return not stuck and not is_safe() and Time.get_ticks_msec() >= _web_immune_until


func stick() -> void:
	stuck = true
	struggles_left = STRUGGLES_TO_FREE
	_stuck_left = STUCK_TIME
	_web.show()
	_web.scale = WEB_THROW_SCALE
	_stop_dash()
	grapple.clear()
	Sfx.play_at(&"web_hit", global_position)
	Sfx.play_at(&"struggle", global_position)


func release() -> void:
	if not stuck:
		return
	stuck = false
	_web_immune_until = Time.get_ticks_msec() + WEB_IMMUNE_MSEC
	_web.hide()
	Sfx.play_at(&"web_free", global_position)


func knock(push: Vector3) -> void:
	if not active or stuck or push.length() < 1.0:
		return
	_leave_surface()
	velocity += push


func look_direction() -> Vector3:
	return -(_view * Basis(Vector3.RIGHT, _pitch)).z


func dash_direction(keys: Vector2) -> Vector3:
	var steps := Vector3(keys.x, 0.0, keys.y) if keys.length() > 0.1 else Vector3.FORWARD
	var direction := _view * Basis(Vector3.RIGHT, _pitch) * steps
	if not airborne and (steps.z >= 0.0 or direction.normalized().dot(_up) <= DASH_LIFT):
		direction = orientation * steps
	return direction.normalized()


func shown_position() -> Vector3:
	if Engine.get_physics_frames() - _snap_tick < SNAP_TICKS:
		return global_position
	return get_global_transform_interpolated().origin


func heading() -> Basis:
	var up := _level_up()
	var flat := (-orientation.z).slide(up)
	return _basis_facing(flat.normalized(), up) if flat.length() > 0.05 else orientation


func muzzle_shift() -> Vector3:
	return _own_launcher.muzzle_shift() if _own_launcher else Vector3.ZERO


func launcher_position() -> Vector3:
	return _launcher.global_position


func aim_point() -> Vector3:
	var from := _camera.global_position
	var direction := look_direction()
	var near := from.distance_to(_pivot.global_position) + AIM_CLEARANCE
	var query := PhysicsRayQueryParameters3D.create(from + direction * near, from + direction * AIM_DISTANCE, AIM_MASK, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else from + direction * AIM_DISTANCE


func _exit_tree() -> void:
	if local == self:
		local = null


func _input(event: InputEvent) -> void:
	if not is_local or not dead or PauseMenu.is_open():
		return
	if event is InputEventMouseButton and not event.pressed:
		_watch_dragging = false
	elif event is InputEventMouseMotion and (_watch_dragging or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		if _looking:
			_look_offset -= event.relative * TURN_PER_PIXEL
			_look_offset.y = clampf(_look_offset.y, PITCH_DOWN_LIMIT, PITCH_UP_LIMIT)
			return
		var turn: float = -event.relative.x * TURN_PER_PIXEL
		_watch_yaw = wrapf(_watch_yaw + turn, -PI, PI)
		_view = Basis(_view.y, turn) * _view
		_pitch = clampf(_pitch - event.relative.y * TURN_PER_PIXEL, PITCH_DOWN_LIMIT, PITCH_UP_LIMIT)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or PauseMenu.is_open():
		return
	if dead:
		if event.is_action_pressed("fire_left") or event.is_action_pressed("fire_right"):
			_watch_dragging = true
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_view = Basis(_view.y, -event.relative.x * TURN_PER_PIXEL) * _view
		_pitch = clampf(_pitch - event.relative.y * TURN_PER_PIXEL, PITCH_DOWN_LIMIT, PITCH_UP_LIMIT)
	elif event.is_action_pressed("fire_left"):
		_pull_trigger(true)
	elif event.is_action_pressed("fire_right"):
		_pull_trigger(false)
	elif event.is_action_pressed("jump"):
		jump()
	elif event.is_action_pressed("reload"):
		GameManager.request_reload()
	elif event.is_action_pressed("web"):
		match ability:
			PlayerInfo.Ability.HOOK:
				fire_hook(aim_point())
			PlayerInfo.Ability.THRUSTERS:
				dash(dash_direction(Input.get_vector("move_left", "move_right", "move_up", "move_down")))
			_:
				GameManager.request_web(aim_point())


func _process(delta: float) -> void:
	if dead:
		orientation = orientation.slerp(_corpse_turn, 1.0 - exp(-CORPSE_TURN_SPEED * delta)).orthonormalized()
	elif is_simulated:
		_align(delta)
	else:
		orientation = orientation.slerp(_target_orientation, 1.0 - exp(-FOLLOW_SPEED * delta)).orthonormalized()
	_landing_dip = move_toward(_landing_dip, 0.0, delta * 2.5)
	_update_pivot()
	_dip = lerpf(_dip, -CROUCH_DEPTH * _landing_dip, 1.0 - exp(-20.0 * delta))
	_body.position.y = _dip + RAISE_LIFT * _raise
	var lean := Vector2.ZERO
	if _dash_left > 0.0:
		var local := orientation.inverse() * _dash_direction
		lean = Vector2(local.z, -local.x) * DASH_LEAN
	_lean = _lean.lerp(lean, 1.0 - exp(-LEAN_SPEED * delta))
	_body.rotation = Vector3(RAISE_ANGLE * _raise + _lean.x, 0.0, _lean.y)
	var pull := (grapple.anchor() - global_position).normalized() if grapple.is_pulling() else Vector3.ZERO
	if dead:
		_legs.curl(delta)
	else:
		_legs.animate(delta, motion, airborne, pull)
	_update_thread()
	if is_local:
		if dead:
			_watch(delta)
		if _looking:
			_look(delta)
		else:
			_update_camera(delta)
		if not dead:
			_own_launcher.update(delta, _camera, _camera_reach)
			aim = (aim_point() - _launcher.global_position).normalized()
	_turn_launcher(delta)
	if stuck:
		var tightness := WEB_LOOSE + (1.0 - WEB_LOOSE) * struggles_left / STRUGGLES_TO_FREE
		_web.scale = _web.scale.lerp(Vector3.ONE * tightness, 1.0 - exp(-14.0 * delta))


func _physics_process(delta: float) -> void:
	_count_down(delta)
	if dead:
		_tumble(delta)
		return
	if not is_simulated:
		var before := position
		if position.distance_to(_target) > SNAP_DISTANCE:
			_snap()
		else:
			position = position.lerp(_target, 1.0 - exp(-FOLLOW_SPEED * delta))
			motion = motion.lerp((position - before) / delta, 0.3)
		return
	if not active:
		return
	if global_position.y < FALL_LIMIT:
		_reset_to_spawn()
		return
	var move := Vector2.ZERO
	if not is_local:
		move = steering
	elif not PauseMenu.is_open() and GameManager.state == GameManager.State.PLAYING:
		move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stuck:
		move = Vector2.ZERO
	if grapple.is_pulling():
		_pull(delta)
	elif airborne:
		_fly(delta, move)
	else:
		_crawl(delta, move)
	motion = velocity


func _pull_trigger(left: bool) -> void:
	if not can_fire():
		Sfx.play(&"empty", 0.05, -8.0)
	GameManager.request_fire(left, aim_point())


func _jump_voice() -> void:
	Sfx.play_at(&"jump", global_position, -3.0)
	Sfx.play_at(&"voice_jump", global_position, -5.0)


func _land_sound(speed: float) -> void:
	var strength := clampf(speed / LAND_LOUD_SPEED, 0.15, 1.0)
	Sfx.play_at(&"land", global_position, linear_to_db(strength))


func _on_step(at: Vector3, surface: StringName) -> void:
	var now := Time.get_ticks_msec()
	if not active or now - _last_step < STEP_INTERVAL_MSEC:
		return
	_last_step = now
	Sfx.play_step(surface, at, 0.0 if is_local else -3.0)


func _count_down(delta: float) -> void:
	web_left = maxf(web_left - delta, 0.0)
	respawn_left = maxf(respawn_left - delta, 0.0)
	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	if _dash_left > 0.0:
		_dash_left -= delta
		if _dash_left <= 0.0 and is_simulated:
			velocity = velocity.limit_length(DASH_LEAVE_SPEED)
	if reload_left > 0.0:
		reload_left = maxf(reload_left - delta, 0.0)
		_put_tips_back(true)
		if reload_left == 0.0:
			_fill_magazine()
			Sfx.play_at(&"reload_done", _launcher.global_position, -4.0, 9.0)
	if stuck and is_simulated:
		_stuck_left -= delta
		if _stuck_left <= 0.0:
			_break_free()


func _equip(index: int) -> void:
	if weapon == Weapon.of(index):
		return
	weapon = Weapon.of(index)
	_pod = weapon.mount(_launcher)
	_tips = _pod.get_node("Tips")
	_blast = _pod.get_node("Blast")
	SpiderColors.paint_launcher(_body, _colors)
	if _own_launcher:
		_own_launcher.dress(_pod)
	reload_left = 0.0
	_fill_magazine()


func _fill_magazine() -> void:
	ammo = weapon.tubes
	_loaded.resize(weapon.tubes)
	_loaded.fill(true)
	for tip: Node3D in _tips.get_children():
		tip.show()


func _put_tips_back(loud: bool) -> void:
	var empty := range(weapon.tubes).filter(func(tube: int) -> bool: return not _loaded[tube])
	var done := (1.0 - reload_left / weapon.reload_time) / TIPS_BACK_AT
	var filled := mini(floori(done * empty.size()), empty.size())
	while _filled < filled:
		_tips.get_child(empty[_filled]).show()
		if loud:
			Sfx.play_at(&"reload_tube", _launcher.global_position, 1.0, 9.0, 0.85 + 0.05 * _filled)
		_filled += 1


func _struggle() -> void:
	struggles_left -= 1
	_landing_dip = 0.7
	Sfx.play_at(&"struggle", global_position)
	if struggles_left <= 0:
		_break_free()


func _break_free() -> void:
	release()
	if is_local:
		GameManager.request_free()
	else:
		GameManager.free_bot(player_id)


func _crawl(delta: float, move: Vector2) -> void:
	var frame := _turn_between(orientation.y, _up, orientation.x) * orientation
	var wish := frame * Vector3(move.x, 0.0, move.y)
	if _dash_left > 0.0:
		wish = _dash_direction.slide(_up).normalized()
	var surface := _probe(wish, frame)
	if surface.is_empty():
		_leave_surface()
		return
	var turn := _turn_between(_up, surface.normal, frame.x)
	_up = surface.normal
	wish = (turn * wish).slide(_up).normalized() * wish.length()
	_recoil = (turn * _recoil).slide(_up) * exp(-RECOIL_FADE * delta)
	var reach := float(surface.nearest)
	var grip := clampf(remap(reach, GRIP_SLACK, PROBE_LENGTH * 0.8, 1.0, GRIP_MIN_SPEED), GRIP_MIN_SPEED, 1.0)
	var along := (turn * velocity).slide(_up).move_toward(wish * RUN_SPEED + _recoil, RUN_ACCELERATION * delta)
	if _dash_left > 0.0:
		_dash_direction = wish
		along = wish * DASH_SPEED
	var correction := clampf((RIDE_HEIGHT - surface.height) * RIDE_STIFFNESS, -RIDE_STIFFNESS, RIDE_STIFFNESS)
	velocity = along * grip + _up * correction
	if reach > GRIP_SLACK:
		velocity += (surface.closest - global_position).normalized() * (reach - RIDE_HEIGHT) * RIDE_STIFFNESS
	move_and_slide()
	velocity = velocity.slide(_up)


func _fly(delta: float, move: Vector2) -> void:
	_air_time += delta
	velocity += Vector3.DOWN * GRAVITY * delta
	velocity += orientation * Vector3(move.x, 0.0, move.y) * AIR_ACCELERATION * delta
	if stuck:
		var fall := Vector3(0.0, velocity.y, 0.0)
		velocity = fall + (velocity - fall) * exp(-STUCK_FALL_DAMPING * delta)
	velocity = velocity.limit_length(MAX_FALL_SPEED)
	if _dash_left > 0.0:
		velocity = _dash_direction * DASH_SPEED
	var incoming := velocity
	move_and_slide()
	if _air_time < DETACH_TIME:
		return
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_collider() is StaticBody3D:
			_land(collision.get_normal(), incoming)
			return
	var surface := _probe(incoming.normalized(), orientation)
	if not surface.is_empty() and surface.nearest < ATTACH_DISTANCE and incoming.dot(surface.normal) < 1.0:
		_land(surface.normal, incoming)
		return
	var ahead := _ray(global_position, incoming * LANDING_LOOKAHEAD)
	_up = ahead.normal if ahead else Vector3.UP


func _pull(delta: float) -> void:
	var offset := grapple.anchor() - global_position
	var distance := offset.length()
	if distance < _pull_best - 0.05:
		_pull_best = distance
		_pull_stalled = 0.0
	else:
		_pull_stalled += delta
	if distance <= grapple.arrive_distance() or _pull_stalled > PULL_STALL_TIME or grapple.lost_target():
		_drop_hook(HOOK_ARRIVE_SPEED)
		return
	if not airborne:
		_leave_surface()
	velocity = velocity.move_toward(offset / distance * Grapple.PULL_SPEED, Grapple.PULL_ACCELERATION * delta)
	move_and_slide()
	var ahead := _ray(global_position, velocity * LANDING_LOOKAHEAD)
	_up = ahead.normal if ahead else Vector3.UP


func _drop_hook(speed: float) -> void:
	velocity = velocity.limit_length(speed)
	if airborne:
		_air_time = DETACH_TIME
	grapple.let_go()
	GameManager.send_hook(player_id, life, false)


func _stop_dash() -> void:
	_dash_left = 0.0
	_left_thruster.stop()
	_right_thruster.stop()


func _land(normal: Vector3, incoming: Vector3) -> void:
	_recoil = Vector3.ZERO
	_up = normal
	airborne = false
	_land_sound(-incoming.dot(normal))
	jumped = false
	velocity = incoming.slide(normal).limit_length(RUN_SPEED)
	if _dash_left > 0.0 and absf(_dash_direction.dot(normal)) < DASH_GLANCE:
		_dash_direction = _dash_direction.slide(normal).normalized()
		velocity = _dash_direction * DASH_SPEED
	else:
		_dash_left = 0.0
	_landing_dip = clampf(-incoming.dot(normal) / 30.0, 0.0, 1.0)


func _leave_surface() -> void:
	if not airborne:
		_thread_anchor = global_position - _up * RIDE_HEIGHT
	airborne = true
	_air_time = 0.0
	jumped = false
	_recoil = Vector3.ZERO


func _probe(wish: Vector3, frame: Basis) -> Dictionary:
	var down := -frame.y
	var center := global_position
	var hits: Array[Dictionary] = []
	hits.append(_ray(center, down * PROBE_LENGTH))
	for i in 8:
		var side := frame * Vector3(cos(TAU * i / 8.0), 0.0, sin(TAU * i / 8.0))
		hits.append(_ray(center, (down + side).normalized() * PROBE_LENGTH))
	if wish.length() > 0.1:
		var ahead := wish.normalized()
		hits.append(_ray(center, ahead * PROBE_LENGTH))
		hits.append(_ray(center, ahead * PROBE_LENGTH))
		hits.append(_ray(center + ahead * EDGE_REACH, (down - ahead * 0.8).normalized() * PROBE_LENGTH))
	var touch := _closest_point(center)
	if touch != center:
		hits.append({"position": touch, "normal": (center - touch).normalized()})
	var normal := Vector3.ZERO
	var point := Vector3.ZERO
	var total := 0.0
	var nearest := INF
	var closest := center
	for hit in hits:
		if hit.is_empty():
			continue
		var distance := center.distance_to(hit.position)
		var weight := pow(clampf(1.0 - distance / PROBE_LENGTH, 0.01, 1.0), 2.0)
		normal += hit.normal * weight
		point += hit.position * weight
		total += weight
		if distance < nearest:
			nearest = distance
			closest = hit.position
	if total <= 0.0 or normal.length() < 0.001:
		return {}
	normal = normal.normalized()
	return {"normal": normal, "height": (center - point / total).dot(normal), "nearest": nearest, "closest": closest}


func _closest_point(center: Vector3) -> Vector3:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _grip_shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = WORLD_MASK
	var info := get_world_3d().direct_space_state.get_rest_info(query)
	return info.point if info else center


func _ray(from: Vector3, offset: Vector3, mask := WORLD_MASK) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + offset, mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.normal.dot(offset) > 0.0:
		hit.normal = -hit.normal
	return hit


func _align(delta: float) -> void:
	var speed := AIR_ALIGN_SPEED if airborne else ALIGN_SPEED
	var turn := Quaternion(_turn_between(orientation.y, _up, orientation.x))
	orientation = Basis(Quaternion.IDENTITY.slerp(turn, 1.0 - exp(-speed * delta))) * orientation
	var view_up := _level_up()
	var tilt := _view.y.angle_to(view_up)
	var view_speed := lerpf(VIEW_SLOW_SPEED, VIEW_FAST_SPEED, smoothstep(VIEW_CALM_ANGLE, VIEW_FAST_ANGLE, tilt))
	var swing := Quaternion(_turn_between(_view.y, view_up, _view.x))
	_view = (Basis(Quaternion.IDENTITY.slerp(swing, 1.0 - exp(-view_speed * delta))) * _view).orthonormalized()
	_follow_view()


func _level_up() -> Vector3:
	var follow := smoothstep(LEVEL_ANGLE, TILT_ANGLE, orientation.y.angle_to(Vector3.UP))
	var level := Quaternion(_turn_between(Vector3.UP, orientation.y, orientation.x))
	return Basis(Quaternion.IDENTITY.slerp(level, follow)) * Vector3.UP


func _follow_view() -> void:
	orientation = (_turn_between(_view.y, orientation.y, _view.x) * _view).orthonormalized()


func _turn_launcher(delta: float) -> void:
	var frame := orientation * _body.basis
	var local := frame.inverse() * aim
	var pitch := clampf(asin(clampf(local.y, -1.0, 1.0)), LAUNCHER_DOWN_LIMIT, LAUNCHER_UP_LIMIT)
	var yaw := atan2(-local.x, -local.z) if Vector2(local.x, local.z).length() > 0.05 else 0.0
	var forward := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch) * Vector3.FORWARD
	var upright := frame.inverse() * _level_up()
	var goal := Quaternion.IDENTITY
	if forward.cross(upright).length() > 0.05:
		goal = Basis.looking_at(forward, upright).get_rotation_quaternion()
	_kick = _kick * exp(-KICK_RECOVERY * delta)
	_launcher.quaternion = _launcher.quaternion.slerp(goal, 1.0 - exp(-AIM_SPEED * delta))
	if _own_launcher:
		_own_launcher.place(_kick)
	else:
		_pod.position.z = _kick


func _update_pivot() -> void:
	var held := _camera.global_transform
	_pivot.global_transform = Transform3D(orientation, shown_position())
	if dead:
		_camera.global_transform = held


func _watch(delta: float) -> void:
	var present := is_instance_valid(_killer)
	var gone := not present or _killer.dead
	if not _watching:
		if _looking and not present:
			_looking = false
			_start_glide(_watch_center)
		elif _looking and gone:
			_look_at = _killer.shown_position()
		elif present and _hidden_for < WATCH_DELAY:
			_check_sight(delta)
		if _looking:
			return
	if gone or not _watching and _hidden_for < WATCH_DELAY:
		if _watching and present:
			_watch_center = _killer.shown_position()
		else:
			_watching = false
		_view = Basis(_view.y, DEAD_TURN_SPEED * delta) * _view
		return
	_watch_center = _killer.shown_position()
	if not _watching:
		_watching = true
		_watch_yaw = 0.0
		_pitch = WATCH_PITCH
		_watch_tilt = WATCH_TILT
		_killer._name_label.hide()
		_view = _killer.heading()
		_start_glide(_watch_center)
	var frame := _killer.heading()
	var behind := Basis(frame.y, _watch_yaw) * frame
	_view = _view.slerp(behind, 1.0 - exp(-WATCH_TURN_SPEED * delta)).orthonormalized()


func _start_glide(to: Vector3) -> void:
	_glide = 0.0
	_glide_time = clampf(_camera.global_position.distance_to(to) / WATCH_GLIDE_SPEED, WATCH_GLIDE_MIN, WATCH_GLIDE_MAX)
	_glide_from = _camera.global_transform
	_glide_fov = _camera.fov
	_camera_cut = true


func _check_sight(delta: float) -> void:
	var at := _killer.shown_position()
	var places: Array[Vector3] = [_look_from]
	if not _looking:
		places = [_free_spot(_camera.global_position), _free_spot(_watch_center + orientation.y * LOOK_START)]
	var seen := places.filter(_sees_killer)
	_hidden_for = _hidden_for + delta if seen.is_empty() else 0.0
	if not _looking and not seen.is_empty():
		_looking = true
		_look_from = seen[0]
		_look_basis = _camera.global_basis.orthonormalized()
	if _looking and _hidden_for >= WATCH_LOST_TIME:
		_looking = false
		_hidden_for = WATCH_DELAY
		return
	_look_at = at


func _sees_killer(from: Vector3) -> bool:
	var at := _killer.shown_position() - from
	return _ray(from, at, CAMERA_MASK).is_empty() or _ray(from, at + _killer.orientation.y * LOOK_HEAD, CAMERA_MASK).is_empty()


func _free_spot(wanted: Vector3) -> Vector3:
	var offset := wanted - _watch_center
	var hit := _ray(_watch_center, offset, CAMERA_MASK)
	var spot := wanted
	if hit:
		spot = _watch_center + offset.normalized() * maxf(_watch_center.distance_to(hit.position) - CAMERA_MARGIN, 0.0)
	var touch := _closest_point(spot)
	var gap := spot.distance_to(touch)
	if touch != spot and gap < CAMERA_MARGIN:
		spot += (spot - touch) / gap * (CAMERA_MARGIN - gap)
	return spot


func _look(delta: float) -> void:
	if not _watch_dragging:
		_look_offset *= exp(-LOOK_BACK_SPEED * delta)
	_camera.global_position = _camera.global_position.lerp(_look_from, 1.0 - exp(-LOOK_TURN_SPEED * delta))
	var offset := _look_at - _camera.global_position
	var distance := offset.length()
	if distance > 0.1:
		var direction := offset / distance
		var up := Vector3.UP if absf(direction.y) < 0.98 else _look_basis.y.slide(direction).normalized()
		_look_basis = _look_basis.slerp(Basis.looking_at(direction, up), 1.0 - exp(-LOOK_TURN_SPEED * delta)).orthonormalized()
	_camera.global_basis = Basis(Vector3.UP, _look_offset.x) * _look_basis * Basis(Vector3.RIGHT, _look_offset.y)
	var fov := clampf(rad_to_deg(2.0 * atan(LOOK_FRAME / maxf(distance, 0.1))), LOOK_FOV_MIN, CAMERA_FOV)
	_camera.fov = lerpf(_camera.fov, fov, 1.0 - exp(-LOOK_TURN_SPEED * delta))


func _stop_watching() -> void:
	if _watching and is_instance_valid(_killer):
		_killer._name_label.visible = not _killer.dead
	_killer = null
	_watching = false
	_looking = false
	_watch_dragging = false
	_watch_tilt = 0.0
	_glide = 1.0


func _glide_to(goal: Transform3D, delta: float) -> Transform3D:
	if _glide >= 1.0:
		return goal
	if _glide == 0.0 and _ray(_glide_from.origin, goal.origin - _glide_from.origin, CAMERA_MASK):
		_glide = 1.0
		return goal
	_glide = minf(_glide + delta / _glide_time, 1.0)
	var next := _glide_from.interpolate_with(goal, smoothstep(0.0, 1.0, _glide))
	if _ray(_camera.global_position, next.origin - _camera.global_position, CAMERA_MASK):
		_glide = 1.0
		return goal
	return next


func _update_camera(delta: float) -> void:
	var center := _watch_center if dead else _pivot.global_position
	if _camera_cut:
		_focus = center
	var lag := _focus - center
	var height := _view.y * lag.dot(_view.y)
	lag = (lag - height) * exp(-CAMERA_SIDE_SPEED * delta) + height * exp(-CAMERA_HEIGHT_SPEED * delta)
	_focus = center + lag.limit_length(CAMERA_MAX_LAG)
	var frame := _view * Basis(Vector3.RIGHT, _pitch + _watch_tilt)
	var above := maxf(_pitch - ORBIT_FREE_PITCH, 0.0)
	var orbit := _view * Basis(Vector3.RIGHT, _pitch - above * (1.0 - ORBIT_UP_SHARE))
	var full := orbit * CAMERA_OFFSET
	var hit := _ray(center, _focus + full - center, CAMERA_MASK)
	var reach := 1.0
	if hit:
		reach = clampf((center.distance_to(hit.position) - CAMERA_MARGIN) / full.length(), CAMERA_MIN_REACH, 1.0)
	if _camera_cut:
		_camera_reach = reach
		_camera_cut = false
	elif reach < _camera_reach:
		_camera_reach = lerpf(_camera_reach, reach, 1.0 - exp(-CAMERA_PULL_SPEED * delta))
	else:
		_camera_reach = minf(reach, _camera_reach + delta * CAMERA_RETURN_SPEED)
	var offset := CAMERA_OFFSET * _camera_reach + Vector3.UP * CAMERA_CLOSE_LIFT * (1.0 - _camera_reach)
	var goal := Transform3D(frame, center.lerp(_focus, _camera_reach * _camera_reach) + orbit * offset)
	_camera.global_transform = _glide_to(goal, delta)
	var fov := lerpf(CAMERA_FOV, CAMERA_UP_FOV, above / (PITCH_UP_LIMIT - ORBIT_FREE_PITCH))
	_camera.fov = lerpf(_glide_fov, fov, smoothstep(0.0, 1.0, _glide))


func _update_thread() -> void:
	_thread.visible = airborne and active and motion.length() > 1.0 and not grapple.is_busy()
	if not _thread.visible:
		return
	var tail := _pivot.global_transform * Vector3(0.0, 0.0, 1.9)
	var length := tail.distance_to(_thread_anchor)
	if length < 0.5 or length > 120.0:
		_thread.visible = false
		return
	var along := (tail - _thread_anchor) / length
	var side := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
	_thread.global_transform = Transform3D(Basis(side, along * length, side.cross(along)), (tail + _thread_anchor) * 0.5)


func _show_alive(alive: bool) -> void:
	collision_layer = BODY_LAYER if alive else 0
	_body.visible = true
	_launcher.visible = alive
	_mount.visible = alive
	_eyes.set_asleep(not alive)
	_legs.start_curl()
	_name_label.visible = alive and not is_local
	_show_crown()


func _show_crown() -> void:
	if _crowned and _crown == null:
		_crown = load(CROWN_SCENE).instantiate()
		_crown.position = OWN_CROWN_AT if is_local else CROWN_AT
		_crown.rotation = OWN_CROWN_TILT if is_local else CROWN_TILT
		_body.add_child(_crown)
	if _crown:
		_crown.visible = _crowned and not dead


func _on_back(ground: Vector3) -> Basis:
	var forward := (-orientation.z).slide(ground)
	if forward.length() < 0.05:
		forward = orientation.x.slide(ground)
	return _basis_facing(forward.normalized(), -ground)


func _tumble(delta: float) -> void:
	if _corpse_landed or global_position.y < FALL_LIMIT:
		return
	_corpse_velocity += Vector3.DOWN * GRAVITY * delta
	var step := _corpse_velocity * delta
	var hit := _ray(global_position, step + step.normalized() * CORPSE_HEIGHT)
	if hit.is_empty():
		global_position += step
		return
	if hit.normal.y < 0.5:
		_corpse_velocity = _corpse_velocity.slide(hit.normal) * 0.5 + hit.normal
		return
	global_position = hit.position + hit.normal * CORPSE_HEIGHT
	_corpse_turn = _on_back(hit.normal)
	_corpse_landed = true
	Sfx.play_at(&"land", global_position, -4.0)


func _reset_to_spawn() -> void:
	position = spawn
	_target = spawn
	velocity = Vector3.ZERO
	motion = Vector3.ZERO
	var inward := Vector3(-spawn.x, 0.0, -spawn.z)
	orientation = _basis_facing(inward.normalized() if inward.length() > 0.1 else Vector3.FORWARD, Vector3.UP)
	_target_orientation = orientation
	_up = Vector3.UP
	_pitch = 0.0
	_view = orientation
	_camera_cut = true
	aim = -orientation.z
	jumped = false
	airborne = true
	_air_time = 0.0
	_thread_anchor = spawn
	_snap()
	_update_pivot()
	_legs.snap()


func _snap() -> void:
	_snap_tick = Engine.get_physics_frames()
	position = _target
	reset_physics_interpolation()


static func _basis_facing(forward: Vector3, up: Vector3) -> Basis:
	return Basis(forward.cross(up).normalized(), up, -forward).orthonormalized()


static func _turn_between(from: Vector3, to: Vector3, fallback_axis: Vector3) -> Basis:
	if from.dot(to) < -0.999:
		return Basis(fallback_axis.normalized(), PI)
	if from.dot(to) > 0.99999:
		return Basis.IDENTITY
	return Basis(from.cross(to).normalized(), from.angle_to(to))

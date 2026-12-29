class_name Spider
extends RigidBody3D

const MOVE_FORCE := 100.0
const MAX_SPEED := 100.0
const JUMP_IMPULSE := 30.0
const JUMP_COOLDOWN := 3.0
const TURN_PER_PIXEL := 0.003
const PITCH_LIMIT := deg_to_rad(60.0)
const HIT_RADIUS := 2.4
const FOLLOW_SPEED := 22.0
const SNAP_DISTANCE := 25.0
const SAFE_MSEC := 2000
const FALL_LIMIT := -50.0
const WORLD_AND_PROPS := 7
const WORLD_AND_SPIDERS := 3

var player_id := 0
var slot := 0
var life := 0
var yaw := 0.0
var spawn := Vector3.ZERO
var is_local := false

var _safe_until := 0
var _pitch := 0.0
var _jump_left := 0.0
var _target := Vector3.ZERO

@onready var _pivot: Node3D = $Pivot
@onready var _camera: Camera3D = $Pivot/Camera
@onready var _name_label: Label3D = $Pivot/NameLabel


func setup(info: PlayerInfo, spawn_position: Vector3) -> void:
	player_id = info.id
	slot = info.slot
	is_local = info.id == NetworkManager.my_id()
	spawn = spawn_position
	position = spawn_position
	_target = spawn_position
	yaw = atan2(spawn_position.x, spawn_position.z)
	_name_label.text = info.name
	_name_label.modulate = info.color()
	_name_label.visible = not is_local
	_camera.current = is_local
	freeze = true
	collision_mask = WORLD_AND_PROPS if NetworkManager.is_host() else WORLD_AND_SPIDERS
	_update_pivot()


func begin() -> void:
	freeze = not is_local


func respawn(new_life: int) -> void:
	life = new_life
	_safe_until = Time.get_ticks_msec() + SAFE_MSEC
	_target = spawn
	_snap()
	linear_velocity = Vector3.ZERO


func is_safe() -> bool:
	return Time.get_ticks_msec() < _safe_until


func barrel(left: bool) -> Vector3:
	var marker: Marker3D = $Pivot/BarrelLeft if left else $Pivot/BarrelRight
	return global_position + Basis(Vector3.UP, yaw) * marker.position


func apply_remote(new_position: Vector3, new_yaw: float) -> void:
	_target = new_position
	yaw = new_yaw


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or PauseMenu.is_open():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - event.relative.x * TURN_PER_PIXEL, -PI, PI)
		_pitch = clampf(_pitch - event.relative.y * TURN_PER_PIXEL, -PITCH_LIMIT, PITCH_LIMIT)
	elif event.is_action_pressed("fire_left"):
		GameManager.request_fire(true)
	elif event.is_action_pressed("fire_right"):
		GameManager.request_fire(false)


func _process(_delta: float) -> void:
	_update_pivot()


func _physics_process(delta: float) -> void:
	if not is_local:
		if position.distance_to(_target) > SNAP_DISTANCE:
			_snap()
		else:
			position = position.lerp(_target, 1.0 - exp(-FOLLOW_SPEED * delta))
		return
	if freeze:
		return
	_jump_left = maxf(_jump_left - delta, 0.0)
	if global_position.y < FALL_LIMIT:
		respawn(life)
		return
	if PauseMenu.is_open() or GameManager.state != GameManager.State.PLAYING:
		return
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	apply_central_force(Basis(Vector3.UP, yaw) * Vector3(move.x, 0.0, move.y) * MOVE_FORCE)
	if Input.is_action_pressed("jump") and _jump_left <= 0.0:
		_jump_left = JUMP_COOLDOWN
		apply_central_impulse(Vector3.UP * JUMP_IMPULSE)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not is_local:
		return
	state.transform.basis = Basis(Vector3.UP, yaw)
	state.linear_velocity = state.linear_velocity.limit_length(MAX_SPEED)


func _snap() -> void:
	position = _target
	reset_physics_interpolation()


func _update_pivot() -> void:
	_pivot.global_transform = Transform3D(Basis(Vector3.UP, yaw), get_global_transform_interpolated().origin)
	_camera.rotation.x = _pitch

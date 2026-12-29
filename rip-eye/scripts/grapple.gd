class_name Grapple
extends Node3D

enum State { IDLE, FLYING, PULLING, RETRACTING }
enum Kind { NOTHING, WORLD, SPIDER, PROP }

const RANGE := 100.0
const STRING_SPEED := 420.0
const PULL_SPEED := 130.0
const PULL_ACCELERATION := 650.0
const COOLDOWN := 4.0
const MISS_COOLDOWN := 1.0
const ARRIVE_DISTANCE := 3.0
const ARRIVE_SPIDER_DISTANCE := 4.5
const SLACK := 0.45
const TIP_LENGTH := 0.5
const REEL_DB := -5.0
const TIP_SCALE := 0.4
const TIP_SPIN := 9.0
const SPLAT_SCALE := 0.65
const SPLAT_LIFT := 0.18
const SPLAT_SPEED := 9.0

var state := State.IDLE
var cooldown_left := 0.0

var _spider: Spider
var _kind := Kind.NOTHING
var _target: Node3D
var _target_life := 0
var _point := Vector3.ZERO
var _reached := 0.0
var _slack := 0.0
var _spin := 0.0
var _splat_size := 0.0
var _normal := Vector3.UP
var _rope_material: ShaderMaterial
var _reel := AudioStreamPlayer3D.new()

@onready var _rope: MeshInstance3D = $Rope
@onready var _tip: Node3D = $Tip
@onready var _splat: Node3D = $Splat


func _ready() -> void:
	_spider = owner
	_rope_material = _rope.material_override.duplicate()
	_rope.material_override = _rope_material
	_reel.stream = Sfx.looped(&"hook_reel")
	_reel.bus = Sfx.WORLD_BUS
	_reel.unit_size = 12.0
	_reel.volume_db = REEL_DB
	add_child(_reel)
	hide()


func is_busy() -> bool:
	return state == State.FLYING or state == State.PULLING


func is_pulling() -> bool:
	return state == State.PULLING


func is_ready() -> bool:
	return state == State.IDLE and cooldown_left <= 0.0


func fire(at: Vector3, kind: Kind, target: Node3D) -> void:
	state = State.FLYING
	_kind = kind
	_target = target if kind == Kind.SPIDER or kind == Kind.PROP else null
	_target_life = target.life if target is Spider else 0
	_point = _target.to_local(at) if _target else at
	_reached = 0.0
	_slack = SLACK
	Sfx.play_at(&"hook_shot", _spider.global_position, -1.0)


func let_go() -> void:
	if not is_busy():
		return
	cooldown_left = COOLDOWN if state == State.PULLING else MISS_COOLDOWN
	state = State.RETRACTING
	_point = anchor()
	_target = null
	_reached = minf(_reached, _spider.global_position.distance_to(_point))
	_slack = SLACK
	_reel.stop()
	Sfx.play_at(&"hook_free", _spider.global_position, -4.0)


func clear() -> void:
	state = State.IDLE
	_target = null
	_reel.stop()
	hide()


func anchor() -> Vector3:
	return _target.to_global(_point) if is_instance_valid(_target) else _point


func arrive_distance() -> float:
	return ARRIVE_SPIDER_DISTANCE if _kind == Kind.SPIDER else ARRIVE_DISTANCE


func lost_target() -> bool:
	if _kind != Kind.SPIDER and _kind != Kind.PROP:
		return false
	return not is_instance_valid(_target) or (_target is Spider and _target.life != _target_life)


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	match state:
		State.FLYING:
			_reached += STRING_SPEED * delta
			if _reached >= _spider.global_position.distance_to(anchor()):
				_arrive()
		State.RETRACTING:
			_reached -= STRING_SPEED * delta
			if _reached <= 0.0:
				clear()


func _process(delta: float) -> void:
	visible = state != State.IDLE
	if not visible:
		return
	var start := _spider.string_start()
	var offset := anchor() - start
	if offset.length() < 0.1:
		return
	var direction := offset.normalized()
	var length := offset.length() if state == State.PULLING else minf(_reached, offset.length())
	length = maxf(length, 0.1)
	_slack = lerpf(_slack, 0.0 if state == State.PULLING else SLACK, 1.0 - exp(-14.0 * delta))
	var side := direction.cross(Vector3.RIGHT if absf(direction.x) < 0.9 else Vector3.UP).normalized()
	var string_length := maxf(length - TIP_LENGTH, 0.05)
	_rope.global_transform = Transform3D(Basis(side, direction * string_length, side.cross(direction)), start + direction * string_length * 0.5)
	_spin += TIP_SPIN * delta
	_tip.visible = state != State.PULLING
	_tip.global_transform = Transform3D(Basis.looking_at(direction, side).rotated(direction, _spin).scaled(Vector3.ONE * TIP_SCALE), start + direction * length)
	_splat.visible = state == State.PULLING
	if _splat.visible:
		_place_splat(delta)
	_rope_material.set_shader_parameter("slack", _slack)
	_rope_material.set_shader_parameter("rope_length", string_length)


func _arrive() -> void:
	if _kind == Kind.NOTHING:
		let_go()
		return
	state = State.PULLING
	_splat_size = 0.0
	_normal = _surface_normal()
	_reel.play()
	Sfx.play_at(&"hook_hit", anchor(), 2.0, 22.0)


func _surface_normal() -> Vector3:
	var back := (_spider.global_position - anchor()).normalized()
	if is_instance_valid(_target):
		return _target.global_basis.inverse() * back
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(anchor() + back, anchor() - back, Spider.WORLD_MASK))
	return hit.normal if hit else back


func _place_splat(delta: float) -> void:
	_splat_size = move_toward(_splat_size, SPLAT_SCALE, SPLAT_SPEED * SPLAT_SCALE * delta)
	var up := _normal
	if is_instance_valid(_target):
		up = (_target.global_basis * _normal).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	_splat.global_transform = Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * maxf(_splat_size, 0.01)), anchor() + up * SPLAT_LIFT)

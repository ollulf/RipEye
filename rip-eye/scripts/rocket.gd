class_name Rocket
extends Node3D

const LIFE_TIME := 5.0
const HIT_RADIUS := 0.5
const BLOCK_MASK := 5
const TUBE_SCALE := 0.45
const FLIGHT_SCALE := 1.2
const TRAIL_TIME := 1.5
const LOOP_DB := -4.0
const GROW_TIME := 0.25
const SHIFT_TIME := 0.3
const OWN_SMOKE := preload("res://materials/rocket_puff_own.tres")
const OWN_SMOKE_SIZE := 0.5

var rocket_id := 0
var owner_id := 0

var weapon: Weapon
var speed := 0.0
var tube_scale := TUBE_SCALE
var hit_radius := HIT_RADIUS

var _velocity := Vector3.ZERO
var _life_left := LIFE_TIME
var _stopped := false
var _shift := Vector3.ZERO
var _shift_left := 0.0
var _rest: Dictionary[Node3D, Vector3] = {}

@onready var _flame: Node3D = get_node_or_null("Flame")
@onready var _trail: CPUParticles3D = get_node_or_null("Trail")


func _ready() -> void:
	scale = Vector3.ONE * tube_scale
	create_tween().tween_property(self, "scale", Vector3.ONE * FLIGHT_SCALE, GROW_TIME)
	var loop := AudioStreamPlayer3D.new()
	loop.stream = Sfx.looped(&"rocket_loop")
	loop.bus = Sfx.WORLD_BUS
	loop.unit_size = 9.0
	loop.max_distance = 150.0
	loop.volume_db = LOOP_DB
	loop.pitch_scale = randf_range(0.9, 1.15)
	loop.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(loop)
	loop.play()


func _process(delta: float) -> void:
	_settle(delta)
	_flame.scale = Vector3(1.0, 1.0, 1.0) * randf_range(0.75, 1.25)


func launch(id: int, shooter_id: int, start: Vector3, direction: Vector3) -> void:
	rocket_id = id
	owner_id = shooter_id
	position = start
	_velocity = direction * speed
	var up := Vector3.UP if absf(direction.y) < 0.98 else Vector3.RIGHT
	basis = Basis.looking_at(direction, up).scaled(scale)
	if _flame and shooter_id == NetworkManager.my_id() and Spider.local:
		_show_as_own(Spider.local.muzzle_shift())
	reset_physics_interpolation()


func _show_as_own(shift: Vector3) -> void:
	_shift = shift
	_shift_left = SHIFT_TIME
	for part: Node3D in [$Mesh, _flame, _trail]:
		_rest[part] = part.position
	_trail.material_override = OWN_SMOKE
	_trail.scale_amount_min *= OWN_SMOKE_SIZE
	_trail.scale_amount_max *= OWN_SMOKE_SIZE
	_settle(0.0)


func _settle(delta: float) -> void:
	if _rest.is_empty():
		return
	_shift_left = maxf(_shift_left - delta, 0.0)
	var offset := basis.inverse() * _shift * smoothstep(0.0, 1.0, _shift_left / SHIFT_TIME)
	for part: Node3D in _rest:
		part.position = _rest[part] + offset
	if _shift_left == 0.0:
		_rest.clear()


func advance(delta: float, spiders: Array, from := position) -> Dictionary:
	if _stopped:
		return {}
	_life_left -= delta
	var next := position + _velocity * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, next, BLOCK_MASK))
	var end: Vector3 = hit.position if hit else next
	var impact := {}
	if hit:
		impact = {"position": end, "normal": hit.normal, "victim": 0}
	var best := INF
	for spider: Spider in spiders:
		if spider.player_id == owner_id:
			continue
		var closest := Geometry3D.get_closest_point_to_segment(spider.global_position, from, end)
		var along := from.distance_to(closest)
		if closest.distance_to(spider.global_position) <= Spider.HIT_RADIUS + hit_radius and along < best:
			best = along
			impact = {"position": closest, "normal": Vector3.ZERO, "victim": spider.player_id}
	if impact.is_empty() and _life_left <= 0.0:
		impact = {"position": next, "normal": Vector3.ZERO, "victim": 0}
	position = end
	return impact


func stop() -> void:
	_stopped = true
	hide()


func finish() -> void:
	if _trail:
		var at := _trail.global_transform
		remove_child(_trail)
		get_parent().add_child(_trail)
		_trail.global_transform = at
		_trail.emitting = false
		get_tree().create_timer(TRAIL_TIME).timeout.connect(_trail.queue_free)
	queue_free()

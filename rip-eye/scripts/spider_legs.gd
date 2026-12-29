class_name SpiderLegs
extends Skeleton3D

signal stepped(at: Vector3, surface: StringName)

const HIPS := [Vector3(0.65, -0.58, -0.65), Vector3(0.65, -0.54, -0.22), Vector3(0.65, -0.49, 0.26), Vector3(0.65, -0.41, 0.77)]
const KNEES := [Vector3(1.52, -0.06, -1.26), Vector3(1.85, 0.0, -0.39), Vector3(1.8, 0.0, 0.34), Vector3(1.59, -0.06, 1.34)]
const FEET := [Vector3(2.04, -1.65, -1.54), Vector3(2.52, -1.51, -0.58), Vector3(2.52, -1.51, 0.39), Vector3(2.16, -1.6, 2.3)]
const AIR_OFFSETS := [Vector3(-0.5, 1.5, -1.5), Vector3(-0.1, 1.0, -0.9), Vector3(-0.4, 0.3, 0.9), Vector3(-0.7, 0.2, 0.8)]
const LEG_COUNT := 8
const WORLD_MASK := 1
const STEP_TRIGGER := 0.55
const FORCE_STEP := 1.7
const SNAP_DISTANCE := 8.0
const STEP_TIME_SLOW := 0.16
const STEP_TIME_FAST := 0.055
const FAST_SPEED := 24.0
const STEP_HEIGHT := 0.55
const LEAD_TIME := 0.06
const MAX_LEAD := 1.1
const AIR_FOLLOW_SPEED := 14.0
const PULL_FOLLOW_SPEED := 30.0
const PULL_BLEND_SPEED := 7.0
const PULL_REACH := 2.75
const PULL_SPREAD := [0.62, 0.42, 0.26, 0.12]
const PULL_LIFT := [0.3, 0.05, -0.12, 0.12]
const FLUTTER := 0.13
const FLUTTER_SPEED := 34.0
const CURL_FEET := [Vector3(0.45, -1.75, -0.75), Vector3(0.35, -1.95, -0.3), Vector3(0.35, -1.95, 0.25), Vector3(0.45, -1.8, 0.85)]
const CURL_SPEED := 5.0
const KICK_TIME := 1.1
const KICK_SPEED := 30.0
const KICK_SIZE := 0.7

var _feet: Array[Vector3] = []
var _from: Array[Vector3] = []
var _progress: Array[float] = []
var _surface := &"sand"
var _drag := 0.0
var _drag_back := Vector3.BACK
var _time := 0.0
var _curl_time := 0.0


func _init() -> void:
	for i in LEG_COUNT:
		_feet.append(Vector3.ZERO)
		_from.append(Vector3.ZERO)
		_progress.append(1.0)


func snap() -> void:
	for i in LEG_COUNT:
		_feet[i] = global_transform * _air_pose(i)
		_progress[i] = 1.0


func animate(delta: float, velocity: Vector3, airborne: bool, pull := Vector3.ZERO) -> void:
	_time += delta
	var pulled := not pull.is_zero_approx()
	_drag = move_toward(_drag, 1.0 if pulled else 0.0, PULL_BLEND_SPEED * delta)
	if pulled:
		_drag_back = global_basis.orthonormalized().inverse() * -pull
	var up := global_basis.y.normalized()
	var speed := velocity.length()
	var step_time := lerpf(STEP_TIME_SLOW, STEP_TIME_FAST, clampf(speed / FAST_SPEED, 0.0, 1.0))
	var lead := (velocity * LEAD_TIME).limit_length(MAX_LEAD)
	var busy := [_group_busy(0), _group_busy(1)]
	for i in LEG_COUNT:
		if airborne:
			_progress[i] = 1.0
			_feet[i] += velocity * delta
			var pose := _air_pose(i).lerp(_drag_pose(i), _drag)
			_feet[i] = _feet[i].lerp(global_transform * pose, 1.0 - exp(-lerpf(AIR_FOLLOW_SPEED, PULL_FOLLOW_SPEED, _drag) * delta))
		else:
			_walk_leg(i, delta, up, lead, step_time, busy[1 - _group(i)])
		if _feet[i].distance_to(global_position) > SNAP_DISTANCE:
			_feet[i] = global_transform * leg_point(FEET, i)
		_pose_leg(i)


func start_curl() -> void:
	_curl_time = 0.0


func curl(delta: float) -> void:
	if _curl_time == 0.0:
		for i in LEG_COUNT:
			_from[i] = to_local(_feet[i])
	_curl_time += delta
	var kick := clampf(1.0 - _curl_time / KICK_TIME, 0.0, 1.0) * KICK_SIZE
	var curled := smoothstep(0.15, 1.0, clampf(_curl_time / KICK_TIME, 0.0, 1.0))
	for i in LEG_COUNT:
		var pose := _air_pose(i).lerp(leg_point(CURL_FEET, i), curled)
		pose += Vector3(0.0, sin(_curl_time * KICK_SPEED + i * 2.1), cos(_curl_time * KICK_SPEED * 0.8 + i * 1.3)) * kick
		_from[i] = _from[i].lerp(pose, 1.0 - exp(-CURL_SPEED * (1.0 + 2.0 * kick) * delta))
		_feet[i] = to_global(_from[i])
		_progress[i] = 1.0
		_pose_leg(i)


func stand(places: Array[Vector3]) -> void:
	for i in LEG_COUNT:
		_feet[i] = places[i]
		_pose_leg(i)


static func leg_point(points: Array, leg: int) -> Vector3:
	var point: Vector3 = points[leg % 4]
	return point if leg < 4 else Vector3(-point.x, point.y, point.z)


func _walk_leg(i: int, delta: float, up: Vector3, lead: Vector3, step_time: float, other_busy: bool) -> void:
	var goal := _foothold(leg_point(FEET, i), up, lead)
	if _progress[i] >= 1.0:
		var stretch := _feet[i].distance_to(goal)
		if stretch > FORCE_STEP or (stretch > STEP_TRIGGER and not other_busy):
			_from[i] = _feet[i]
			_progress[i] = 0.0
	if _progress[i] < 1.0:
		_progress[i] = minf(_progress[i] + delta / step_time, 1.0)
		var t := smoothstep(0.0, 1.0, _progress[i])
		_feet[i] = _from[i].lerp(goal, t) + up * sin(PI * t) * STEP_HEIGHT
		if _progress[i] >= 1.0:
			stepped.emit(goal, _surface)


func _foothold(rest: Vector3, up: Vector3, lead: Vector3) -> Vector3:
	var home: Vector3 = get_parent().get_parent().global_transform * rest + lead
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(home + up * 1.9, home - up * 1.6, WORLD_MASK))
	if hit:
		_surface = Level.surface_of(hit)
		return hit.position
	var inward := (global_position + lead - up * 1.9) - (home - up * 0.6)
	hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(home - up * 0.6, home - up * 0.6 + inward, WORLD_MASK))
	return hit.position if hit else home - up * 0.3 + inward * 0.25


func _air_pose(i: int) -> Vector3:
	var pose := leg_point(FEET, i)
	var offset := leg_point(AIR_OFFSETS, i)
	return pose + offset


func _drag_pose(i: int) -> Vector3:
	var hip := leg_point(HIPS, i)
	var pair := i % 4
	var direction := _drag_back + Vector3(signf(hip.x) * PULL_SPREAD[pair], PULL_LIFT[pair], 0.0)
	var flutter := Vector3(sin(_time * FLUTTER_SPEED + i * 1.7), cos(_time * FLUTTER_SPEED * 0.8 + i * 2.3), 0.0) * FLUTTER
	return hip + direction.normalized() * PULL_REACH + flutter


func _group(i: int) -> int:
	return (i % 4 + floori(i / 4.0)) % 2


func _group_busy(group: int) -> bool:
	for i in LEG_COUNT:
		if _group(i) == group and _progress[i] < 0.7:
			return true
	return false


func _pose_leg(i: int) -> void:
	var hip := leg_point(HIPS, i)
	var rest_knee := leg_point(KNEES, i)
	var rest_foot := leg_point(FEET, i)
	var upper := hip.distance_to(rest_knee)
	var lower := rest_knee.distance_to(rest_foot)
	var target := to_local(_feet[i])
	var pole := Vector3(signf(hip.x) * 0.5, 1.0, 0.0).normalized()
	var reach := target - hip
	var distance := clampf(reach.length(), absf(upper - lower) + 0.05, (upper + lower) * 0.995)
	var direction := reach.normalized()
	var bend := pole.slide(direction).normalized()
	var along := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var height := sqrt(maxf(upper * upper - along * along, 0.0))
	var knee := hip + direction * along + bend * height
	var foot := hip + direction * distance
	_pose_bone(1 + i * 2, hip, rest_knee - hip, knee - hip, (rest_foot - hip).cross(pole), direction.cross(pole))
	_pose_bone(2 + i * 2, knee, rest_foot - rest_knee, foot - knee, (rest_foot - hip).cross(pole), direction.cross(pole))


func _pose_bone(bone: int, origin: Vector3, rest_direction: Vector3, new_direction: Vector3, rest_side: Vector3, new_side: Vector3) -> void:
	var turn := _frame(new_direction, new_side) * _frame(rest_direction, rest_side).inverse()
	set_bone_pose_position(bone, origin)
	set_bone_pose_rotation(bone, turn.get_rotation_quaternion())


static func _frame(direction: Vector3, side: Vector3) -> Basis:
	var x := direction.normalized()
	var z := side.slide(x).normalized()
	return Basis(x, z.cross(x), z)

class_name OwnLauncher
extends RefCounted

const DROP := Vector3(0.0, -0.42, 0.0)
const SIZE := 0.82
const POD_ALPHA := 0.16
const TIP_ALPHA := 0.6
const FADE_SPEED := 14.0
const CHECK_TIME := 0.08
const SCREEN_MARGIN := 0.02
const REACH_CLOSE := 0.45
const REACH_FREE := 0.75
const BLAST_SIZE := 0.45
const BLAST_ALPHA := 0.4
const TUBE := Vector3(0.0, 0.7, -1.2)
const WORLD_MASK := 1

var _owner: Spider
var _pod: MeshInstance3D
var _parts: Array[MeshInstance3D] = []
var _solid: Array[Material] = []
var _ghost: Array[StandardMaterial3D] = []
var _fade := 0.0
var _covers := false
var _check_left := 0.0
var _shown_ghost := false


func _init(spider: Spider) -> void:
	_owner = spider


func dress(pod: MeshInstance3D) -> void:
	_pod = pod
	_pod.scale = Vector3.ONE * SIZE
	_parts.clear()
	_solid.clear()
	_ghost.clear()
	_shown_ghost = false
	_parts.append(pod)
	for tip: MeshInstance3D in pod.get_node("Tips").get_children():
		_parts.append(tip)
	for part in _parts:
		for surface in part.mesh.get_surface_count():
			var solid: StandardMaterial3D = part.get_active_material(surface)
			var ghost: StandardMaterial3D = solid.duplicate()
			ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_solid.append(solid)
			_ghost.append(ghost)
	var blast: CPUParticles3D = pod.get_node("Blast")
	blast.scale_amount_min *= BLAST_SIZE
	blast.scale_amount_max *= BLAST_SIZE
	var puff: StandardMaterial3D = (blast.mesh as QuadMesh).material.duplicate()
	puff.albedo_color.a = BLAST_ALPHA
	blast.material_override = puff


func place(kick: float) -> void:
	_pod.position = (_pod.get_parent() as Node3D).basis.inverse() * DROP + Vector3(0.0, 0.0, kick)


func muzzle_shift() -> Vector3:
	return _pod.global_basis * TUBE + _pod.global_position - (_pod.get_parent() as Node3D).global_transform * TUBE


func update(delta: float, camera: Camera3D, reach: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_TIME
		_covers = _covers_enemy(camera)
	var wanted := 1.0 if _covers else 1.0 - smoothstep(REACH_CLOSE, REACH_FREE, reach)
	_fade = lerpf(_fade, wanted, 1.0 - exp(-FADE_SPEED * delta))
	_show_fade()


func _show_fade() -> void:
	var see_through := _fade > 0.02
	if not see_through and not _shown_ghost:
		return
	var i := 0
	for part in _parts:
		var alpha := lerpf(1.0, POD_ALPHA if part == _pod else TIP_ALPHA, _fade)
		for surface in part.mesh.get_surface_count():
			_ghost[i].albedo_color.a = alpha
			if see_through != _shown_ghost:
				part.set_surface_override_material(surface, _ghost[i] if see_through else _solid[i])
			i += 1
	_shown_ghost = see_through


func _covers_enemy(camera: Camera3D) -> bool:
	var area := _screen_area(camera)
	for spider: Spider in _owner.get_tree().get_nodes_in_group(Spider.GROUP):
		if spider == _owner or spider.dead:
			continue
		var at := spider.shown_position()
		if camera.is_position_behind(at):
			continue
		var size := camera.unproject_position(at).distance_to(camera.unproject_position(at + camera.global_basis.x * Spider.HIT_RADIUS))
		if area.grow(size).has_point(camera.unproject_position(at)) and _in_sight(camera.global_position, at):
			return true
	return false


func _in_sight(from: Vector3, to: Vector3) -> bool:
	return _owner.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)).is_empty()


func _screen_area(camera: Camera3D) -> Rect2:
	var box := _pod.get_aabb()
	var area := Rect2(camera.unproject_position(_pod.global_transform * box.get_center()), Vector2.ZERO)
	for i in 8:
		var corner := _pod.global_transform * box.get_endpoint(i)
		if not camera.is_position_behind(corner):
			area = area.expand(camera.unproject_position(corner))
	return area.grow(camera.get_viewport().get_visible_rect().size.y * SCREEN_MARGIN)

class_name Marks
extends Node3D

const SCORCH := preload("res://materials/scorch.tres")
const WEB := preload("res://materials/web_scrap.tres")
const LIMIT := 48
const STAY_TIME := 30.0
const STAY_CROWDED := 12.0
const SCORCH_SHARE := 0.5
const WEB_SIZE := 1.9
const FREED_SIZE := 1.6
const FREED_REACH := 3.6
const MERGE_SHARE := 0.4
const CELL := 0.35
const MIN_CELLS := 12
const MAX_CELLS := 16
const LIFT := 0.06
const STEP_LIMIT := 1.6
const WORLD_MASK := 1
const RAYS_PER_FRAME := 48

var _marks: Array[MeshInstance3D] = []
var _clock := 0.0
var _rays_left := RAYS_PER_FRAME
var _query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_query.collision_mask = WORLD_MASK
	GameManager.rocket_exploded.connect(_on_rocket_exploded)
	GameManager.web_landed.connect(_on_web_landed)
	GameManager.spider_freed.connect(_on_spider_freed)
	for material: Material in [SCORCH, WEB]:
		_warm_up(material)


func _process(delta: float) -> void:
	_clock += delta
	_rays_left = RAYS_PER_FRAME
	SCORCH.set_shader_parameter(&"clock", _clock)
	WEB.set_shader_parameter(&"clock", _clock)
	while not _marks.is_empty() and _clock > _marks[0].get_meta(&"end"):
		_marks.pop_front().queue_free()


func add(material: Material, at: Vector3, size: float, reach: float) -> void:
	var ground := _find_ground(at, reach)
	if ground.is_empty():
		return
	var stay := lerpf(STAY_TIME, STAY_CROWDED, float(_marks.size()) / LIMIT)
	var mesh := await _wrap(ground.position, ground.normal, size, stay)
	if mesh == null:
		return
	for mark in _marks:
		if mark.material_override == material and mark.get_meta(&"size") >= size * 0.9 and mark.position.distance_to(ground.position) < size * MERGE_SHARE:
			_marks.erase(mark)
			mark.queue_free()
			break
	if _marks.size() >= LIMIT:
		_marks.pop_front().queue_free()
	var mark := MeshInstance3D.new()
	mark.mesh = mesh
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position = ground.position
	mark.set_meta(&"size", size)
	mark.set_meta(&"end", _clock + stay)
	add_child(mark)
	_marks.append(mark)
	_marks.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return a.get_meta(&"end") < b.get_meta(&"end"))


func _on_rocket_exploded(_id: int, at: Vector3, index: int) -> void:
	var size := Weapon.of(index).kill_radius * SCORCH_SHARE
	add(SCORCH, at, size, size * 0.8)


func _on_web_landed(_id: int, at: Vector3, normal: Vector3, _victim_id: int) -> void:
	if not normal.is_zero_approx():
		add(WEB, at, WEB_SIZE, 1.0)


func _on_spider_freed(id: int) -> void:
	for spider: Spider in get_tree().get_nodes_in_group(Spider.GROUP):
		if spider.player_id == id:
			add(WEB, spider.global_position, FREED_SIZE, FREED_REACH)


func _find_ground(at: Vector3, reach: float) -> Dictionary:
	var best := {}
	var best_score := INF
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x == 0 and y == 0 and z == 0:
					continue
				var away := Vector3(x, y, z).normalized()
				var hit := _ray(at + away * 0.4, at - away * reach)
				if hit.is_empty():
					continue
				var score: float = at.distance_to(hit.position) + (1.0 - hit.normal.dot(away)) * 0.3
				if score < best_score:
					best_score = score
					best = hit
	return best


func _wrap(center: Vector3, normal: Vector3, size: float, stay: float) -> ArrayMesh:
	var cells := clampi(ceili(size * 2.0 / CELL), MIN_CELLS, MAX_CELLS)
	var step := size * 2.0 / cells
	var side := normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.UP).normalized().rotated(normal, randf() * TAU)
	var front := side.cross(normal)
	var above := normal * (size * 0.35 + 0.2)
	var below := normal * (size * 0.7 + 0.2)
	var points: Array[Dictionary] = []
	for row in cells + 1:
		while _rays_left <= 0:
			await get_tree().process_frame
		for column in cells + 1:
			var uv := Vector2(column, row) * 2.0 / cells - Vector2.ONE
			var from := center + (side * uv.x + front * uv.y) * size
			var hit := _ray(from + above, from - below) if uv.length() < 1.0 + step / size else {}
			if hit:
				hit.uv = uv
			points.append(hit)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint := Color(randf(), 0.0, 0.0)
	var life := Vector2(_clock, stay)
	var filled := false
	for row in cells:
		for column in cells:
			var corner := row * (cells + 1) + column
			for triangle: Array in [[corner, corner + 1, corner + cells + 1], [corner + 1, corner + cells + 2, corner + cells + 1]]:
				if not _joined(points, triangle, step):
					continue
				filled = true
				for i: int in triangle:
					builder.set_normal(points[i].normal)
					builder.set_uv(points[i].uv)
					builder.set_uv2(life)
					builder.set_color(tint)
					builder.add_vertex(points[i].position + points[i].normal * LIFT - center)
	return builder.commit() if filled else null


func _joined(points: Array[Dictionary], triangle: Array, step: float) -> bool:
	for i in 3:
		var a := points[triangle[i]]
		var b := points[triangle[(i + 1) % 3]]
		if a.is_empty() or b.is_empty() or a.position.distance_to(b.position) > step * (1.0 + STEP_LIMIT):
			return false
	return true


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	_rays_left -= 1
	_query.from = from
	_query.to = to
	var hit := get_world_3d().direct_space_state.intersect_ray(_query)
	if hit and hit.normal.dot(to - from) > 0.0:
		hit.normal = -hit.normal
	return hit


func _warm_up(material: Material) -> void:
	var sample := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.001
	sample.mesh = quad
	sample.material_override = material
	sample.extra_cull_margin = 16384.0
	add_child(sample)
	await get_tree().create_timer(1.0).timeout
	sample.queue_free()

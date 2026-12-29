class_name Level
extends Node3D

const WORLD_LAYER := 1
const MAPS := [
	{"name": "Box", "scene": "res://scenes/level.tscn", "view": {"from": Vector3(-29.0, 16.0, 79.0), "to": Vector3(8.7, 14.0, -33.0)}, "stage": Vector3(-20.0, 4.4, 58.0), "stage_turn": 0.0},
	{"name": "Workshop", "scene": "res://scenes/workshop.tscn", "view": {"from": Vector3(-40.0, 12.0, -36.0), "to": Vector3(80.0, 20.0, 32.0)}, "stage": Vector3(38.0, 64.4, -58.0), "stage_turn": 90.0},
]
const STAGE_CLEARANCE := 32.0
const FRICTION := 0.6
const SURFACES_META := &"surfaces"
const DEFAULT_SURFACE := &"sand"
const SURFACES := {"TreeGroup": &"wood", "DeadTreeGroup": &"wood", "GoalGroup": &"wood", "PumpkinGroup": &"wood", "BoxGroup": &"cardboard", "WoodGroup": &"wood", "LeafGroup": &"sand", "MushroomGroup": &"cardboard", "ToyGroup": &"wood"}

static var is_outdoor := true

@export var outdoor := true

@onready var props: Node3D = $Props

@onready var _static: Node3D = $Static
@onready var _spawns: Node3D = $Spawns


func _ready() -> void:
	is_outdoor = outdoor
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = FRICTION
	var surfaces: Array[StringName] = []
	for node: MeshInstance3D in _static.find_children("*", "MeshInstance3D"):
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(node.global_transform * node.mesh.get_faces())
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		surfaces.append(SURFACES.get(String(node.get_parent().name), &"rock"))
	body.set_meta(SURFACES_META, surfaces)
	add_child(body)


static func surface_of(hit: Dictionary) -> StringName:
	var surfaces: Array = hit.collider.get_meta(SURFACES_META, [])
	return surfaces[hit.shape] if hit.shape < surfaces.size() else DEFAULT_SURFACE


func spawn_point(slot: int) -> Vector3:
	var marker: Marker3D = _spawns.get_child(slot % _spawns.get_child_count())
	return marker.global_position


static func stage_transform(index: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(MAPS[index].stage_turn)), MAPS[index].stage)


static func clear_stage(map: Node3D, index: int) -> void:
	for prop: Node3D in map.get_node("Props").get_children():
		if prop.global_position.distance_to(MAPS[index].stage) < STAGE_CLEARANCE:
			prop.hide()

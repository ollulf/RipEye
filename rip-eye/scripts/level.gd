class_name Level
extends Node3D

const WORLD_LAYER := 1
const FRICTION := 0.6

@onready var props: Node3D = $Props

@onready var _static: Node3D = $Static
@onready var _spawns: Node3D = $Spawns


func _ready() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = FRICTION
	for node: MeshInstance3D in _static.find_children("*", "MeshInstance3D"):
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(node.global_transform * node.mesh.get_faces())
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
	add_child(body)


func spawn_point(slot: int) -> Vector3:
	var marker: Marker3D = _spawns.get_child(slot % _spawns.get_child_count())
	return marker.global_position

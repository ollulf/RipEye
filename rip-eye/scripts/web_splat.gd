class_name WebSplat
extends Node3D

const SHOW_TIME := 3.0
const SHRINK_TIME := 0.5


func place(at: Vector3, normal: Vector3) -> void:
	var side := normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.UP).normalized()
	global_transform = Transform3D(Basis(side, normal, side.cross(normal)), at + normal * 0.18)
	Sfx.play_at(&"web_hit", at)
	var tween := create_tween()
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, SHRINK_TIME)
	tween.tween_callback(queue_free)

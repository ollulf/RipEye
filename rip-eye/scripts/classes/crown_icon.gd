class_name CrownIcon
extends Control

const COLOR := Color("ffcf4a")
const OUTLINE := Color(0, 0, 0, 0.8)
const SHAPE := [Vector2(0.0, 0.18), Vector2(0.27, 0.45), Vector2(0.5, 0.0), Vector2(0.73, 0.45), Vector2(1.0, 0.18), Vector2(0.9, 0.8), Vector2(0.1, 0.8)]


func _init(width := 24.0) -> void:
	custom_minimum_size = Vector2(width, width * 0.8)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var points := PackedVector2Array()
	for point: Vector2 in SHAPE:
		points.append(point * custom_minimum_size.x)
	var closed := points + PackedVector2Array([points[0], points[1]])
	draw_polyline(closed, OUTLINE, 5.0, true)
	draw_colored_polygon(points, COLOR)

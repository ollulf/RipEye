extends Control

const GAP := 5.0
const LENGTH := 8.0
const WIDTH := 2.0
const COLOR := Color(1, 1, 1, 0.85)
const SHADOW := Color(0, 0, 0, 0.5)


func _draw() -> void:
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(direction * (GAP - 1.0), direction * (GAP + LENGTH + 1.0), SHADOW, WIDTH + 2.0)
		draw_line(direction * GAP, direction * (GAP + LENGTH), COLOR, WIDTH)

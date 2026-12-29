class_name ColorChips
extends Control

const CHIP := Vector2(16, 12)
const EDGE := Color(0.05, 0.05, 0.08)

var colors := SpiderColors.default_colors()


func _init() -> void:
	custom_minimum_size = Vector2(CHIP.x * SpiderColors.PALETTES.size() + 2.0, CHIP.y + 2.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), EDGE)
	for part: SpiderColors.Part in SpiderColors.Part.values():
		draw_rect(Rect2(Vector2(1.0 + CHIP.x * part, 1.0), CHIP), SpiderColors.color(colors, part))

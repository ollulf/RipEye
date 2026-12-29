extends Control

const GAP := 5.0
const LENGTH := 8.0
const WIDTH := 2.0
const COLOR := Color(1, 1, 1, 0.85)
const SHADOW := Color(0, 0, 0, 0.5)
const HIT_COLOR := Color("ff5a4a")
const HIT_START := 10.0
const HIT_LENGTH := 11.0
const HIT_WIDTH := 3.5
const HIT_TIME := 0.4

var _hit_left := 0.0


func show_hit() -> void:
	_hit_left = HIT_TIME


func _process(delta: float) -> void:
	if _hit_left > 0.0:
		_hit_left = maxf(_hit_left - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(direction * (GAP - 1.0), direction * (GAP + LENGTH + 1.0), SHADOW, WIDTH + 2.0)
		draw_line(direction * GAP, direction * (GAP + LENGTH), COLOR, WIDTH)
	if _hit_left <= 0.0:
		return
	var fresh := _hit_left / HIT_TIME
	var start := HIT_START + 5.0 * fresh
	for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var direction := corner.normalized()
		draw_line(direction * (start - 1.0), direction * (start + HIT_LENGTH + 1.0), Color(SHADOW, SHADOW.a * fresh), HIT_WIDTH + 2.5)
		draw_line(direction * start, direction * (start + HIT_LENGTH), Color(HIT_COLOR, minf(fresh * 1.6, 1.0)), HIT_WIDTH)

class_name WebBall
extends Rocket

const WEB_SPEED := 130.0
const WEB_HIT_RADIUS := 1.5
const FOLDED_SCALE := Vector3(0.2, 0.2, 1.7)
const OPEN_TIME := 0.22
const SPIN_SPEED := 7.0

@onready var _web: Node3D = $Web


func _init() -> void:
	speed = WEB_SPEED
	hit_radius = WEB_HIT_RADIUS


func _ready() -> void:
	_web.scale = FOLDED_SCALE
	create_tween().tween_property(_web, "scale", Vector3.ONE, OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_web.rotate_object_local(Vector3.BACK, SPIN_SPEED * delta)

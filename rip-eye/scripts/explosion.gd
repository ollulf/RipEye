class_name Explosion
extends Node3D

const KILL_RADIUS := 4.0
const PUSH_RADIUS := 13.0
const SPIDER_PUSH := 30.0
const PROP_PUSH := 38.0
const LIFE_TIME := 2.5
const FLASH_TIME := 0.35
const FLASH_ENERGY := 9.0
const BALL_SIZE := 3.5

@onready var _light: OmniLight3D = $Light
@onready var _ball: MeshInstance3D = $Ball


func _ready() -> void:
	for particles: CPUParticles3D in [$Fire, $Smoke, $Sparks]:
		particles.emitting = true
	Sfx.play_at(&"explosion", global_position, 3.0, 38.0)
	_light.light_energy = FLASH_ENERGY
	_ball.scale = Vector3.ONE * 0.5
	var tween := create_tween().set_parallel()
	tween.tween_property(_light, "light_energy", 0.0, FLASH_TIME)
	tween.tween_property(_ball, "scale", Vector3.ONE * BALL_SIZE, FLASH_TIME * 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.chain().tween_property(_ball, "scale", Vector3.ONE * 0.01, FLASH_TIME * 0.4)
	tween.chain().tween_callback(_ball.hide)
	get_tree().create_timer(LIFE_TIME).timeout.connect(queue_free)


static func push_at(center: Vector3, target: Vector3, strength: float) -> Vector3:
	var offset := target - center
	var falloff := clampf(1.0 - offset.length() / PUSH_RADIUS, 0.0, 1.0)
	var direction := offset.normalized() if offset.length() > 0.1 else Vector3.UP
	return (direction + Vector3.UP * 0.35).normalized() * strength * falloff

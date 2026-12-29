class_name Explosion
extends Node3D

const LIFE_TIME := 2.5
const FLASH_TIME := 0.35
const FLASH_ENERGY := 9.0
const BALL_SIZE := 3.5

var weapon: Weapon

@onready var _light: OmniLight3D = $Light
@onready var _ball: MeshInstance3D = $Ball


func _ready() -> void:
	scale = Vector3.ONE * weapon.blast_size
	_light.omni_range *= weapon.blast_size
	for particles: CPUParticles3D in find_children("*", "CPUParticles3D"):
		particles.local_coords = true
		particles.emitting = true
	Sfx.play_at(weapon.explosion_sound, global_position, weapon.explosion_db, weapon.explosion_size)
	_light.light_energy = FLASH_ENERGY
	_ball.scale = Vector3.ONE * 0.5
	var tween := create_tween().set_parallel()
	tween.tween_property(_light, "light_energy", 0.0, FLASH_TIME)
	tween.tween_property(_ball, "scale", Vector3.ONE * BALL_SIZE, FLASH_TIME * 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.chain().tween_property(_ball, "scale", Vector3.ONE * 0.01, FLASH_TIME * 0.4)
	tween.chain().tween_callback(_ball.hide)
	get_tree().create_timer(LIFE_TIME).timeout.connect(queue_free)


static func push_at(center: Vector3, target: Vector3, strength: float, radius: float) -> Vector3:
	var offset := target - center
	var falloff := clampf(1.0 - offset.length() / radius, 0.0, 1.0)
	var direction := offset.normalized() if offset.length() > 0.1 else Vector3.UP
	return (direction + Vector3.UP * 0.35).normalized() * strength * falloff

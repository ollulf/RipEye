class_name FurPuff
extends Node3D

const SCENE := preload("res://scenes/fur_puff.tscn")
const LIFE_TIME := 2.4
const SOUND := &"fur_puff"
const SOUND_RANGE := 20.0
const STRIPE_SHARE := 0.4
const CLOUD_LIGHTER := 0.25


static func burst(spider: Spider, colors: PackedInt32Array) -> void:
	var puff: FurPuff = SCENE.instantiate()
	puff.position = spider.global_position
	puff._paint(SpiderColors.color(colors, SpiderColors.Part.FUR), SpiderColors.color(colors, SpiderColors.Part.STRIPES))
	spider.get_parent().add_child(puff)


func _ready() -> void:
	for particles: CPUParticles3D in get_children():
		particles.emitting = true
	if Sfx.VARIANTS.has(SOUND):
		Sfx.play_at(SOUND, global_position, 0.0, SOUND_RANGE)
	get_tree().create_timer(LIFE_TIME).timeout.connect(queue_free)


func _paint(fur: Color, stripes: Color) -> void:
	var mix := Gradient.new()
	mix.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	mix.offsets = PackedFloat32Array([0.0, 1.0 - STRIPE_SHARE])
	mix.colors = PackedColorArray([fur, stripes])
	var tufts: CPUParticles3D = $Tufts
	tufts.color_initial_ramp = mix
	var cloud: CPUParticles3D = $Cloud
	cloud.color = fur.lerp(stripes, STRIPE_SHARE).lightened(CLOUD_LIGHTER)

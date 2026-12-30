class_name SpiderFigure
extends Node3D

const SPIDER_SCENE := preload("res://scenes/spider.tscn")
const STAND_HEIGHT := 1.72
const PHRASE := 16.0
const BAR := 4.0
const BEAT_FOLLOW := 2.0
const BOB := 0.1
const SWAY := 0.13
const TILT := deg_to_rad(5.0)
const NOD := deg_to_rad(2.0)
const LEAN_BACK := deg_to_rad(1.5)
const LAUNCHER_LAG := 0.35
const LAUNCHER_TILT := deg_to_rad(7.0)
const LAUNCHER_NOD := deg_to_rad(3.0)
const LIFT_BEATS := 2.6
const LIFTS := [[4.7, [0]], [8.7, [4]], [12.7, [0, 4]]]
const RAISED_FOOT := Vector3(1.4, 0.6, -1.95)
const WAVE := 0.16
const LOOSE_BEAT := 0.3
const LOOSE_DRIFT := 0.14
const LOOSE_DRIFT_SPEED := 0.45
const LOOSE_SIZE := 0.25

var energy := 1.0
var hop := 0.0

var _body: Node3D
var _legs: SpiderLegs
var _launcher: Node3D
var _thrusters: Node3D
var _crown: Node3D
var _weapon := -1
var _colors := PackedInt32Array()
var _beat := 0.0
var _shift := 0.0
var _drift := 0.0
var _drift_time := 0.0
var _size := 1.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var spider := SPIDER_SCENE.instantiate()
	_body = spider.get_node("Pivot/Body")
	_body.owner = null
	_body.get_parent().remove_child(_body)
	spider.free()
	_thrusters = _body.get_node("Thrusters")
	_legs = _body.get_node("Legs")
	_launcher = _body.get_node("Launcher")
	add_child(_body)


func show_spider(colors: PackedInt32Array, ability: int, weapon: int) -> void:
	if _weapon != weapon:
		_weapon = weapon
		Weapon.of(weapon).mount(_launcher)
		_colors = PackedInt32Array()
	if _colors != colors:
		_colors = colors.duplicate()
		SpiderColors.apply(_body, colors)
	_thrusters.visible = ability == PlayerInfo.Ability.THRUSTERS


func wear_crown() -> void:
	if _crown:
		return
	_crown = load(Spider.CROWN_SCENE).instantiate()
	_crown.position = Spider.CROWN_AT
	_crown.rotation = Spider.CROWN_TILT
	_body.add_child(_crown)


func loosen() -> void:
	_shift = randi_range(0, int(PHRASE / BAR * 2.0) - 1) * BAR * 0.5 + randf_range(-LOOSE_BEAT, LOOSE_BEAT)
	_drift = LOOSE_DRIFT
	_drift_time = randf() * TAU
	_size = randf_range(1.0 - LOOSE_SIZE, 1.0 + LOOSE_SIZE)


func dance(delta: float) -> void:
	_follow_beat(delta)
	_drift_time += delta * LOOSE_DRIFT_SPEED
	var beat := _beat + _shift + sin(_drift_time) * _drift
	var strength := energy * _size
	var phrase := fposmod(beat, PHRASE)
	var side := sin(beat * TAU / BAR)
	var late := sin((beat - LAUNCHER_LAG) * TAU / BAR)
	var lifted := {0: 0.0, 4: 0.0}
	for lift: Array in LIFTS:
		var along := clampf((phrase - lift[0]) / LIFT_BEATS, 0.0, 1.0)
		for leg: int in lift[1]:
			lifted[leg] += smoothstep(0.0, 0.25, along) * (1.0 - smoothstep(0.75, 1.0, along)) * minf(energy, 1.0)
	var raised := maxf(lifted[0], lifted[4])
	var jump := absf(sin(beat * PI)) * hop
	_body.position = Vector3(side * SWAY * strength, jump - cos(beat * TAU) * BOB * strength, 0.0)
	_body.rotation = Vector3(sin(beat * TAU) * NOD * strength + raised * LEAN_BACK, 0.0, -side * TILT * strength)
	_launcher.rotation = Vector3(sin((beat - LAUNCHER_LAG) * TAU) * LAUNCHER_NOD, 0.0, -late * LAUNCHER_TILT) * strength
	var places: Array[Vector3] = []
	for leg in SpiderLegs.LEG_COUNT:
		var foot := SpiderLegs.leg_point(SpiderLegs.FEET, leg) + Vector3.UP * jump
		if lifted.get(leg, 0.0) > 0.0:
			var high := RAISED_FOOT + Vector3(0.6, 1.0, 0.0) * sin(beat * TAU) * WAVE + Vector3.UP * jump
			foot = foot.lerp(high if leg < 4 else high * Vector3(-1.0, 1.0, 1.0), lifted[leg])
		places.append(global_transform * foot)
	_legs.stand(places)


func _follow_beat(delta: float) -> void:
	_beat += delta * Music.MENU_BPM / 60.0
	var heard := Music.menu_beat()
	if heard >= 0.0:
		_beat += wrapf(heard - _beat, -BAR * 0.5, BAR * 0.5) * (1.0 - exp(-BEAT_FOLLOW * delta))

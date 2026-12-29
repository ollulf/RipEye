class_name SpiderPreview
extends SubViewportContainer

const SPIDER_SCENE := preload("res://scenes/spider.tscn")
const BACKGROUND := Color("5a4a63")
const FLOOR_COLOR := Color("8a6a63")
const FLOOR_HEIGHT := -1.72
const CAMERA_AT := Vector3(0.0, 2.7, -9.9)
const CAMERA_LOOK := Vector3(0.0, 0.45, 0.0)
const OPEN_CAMERA_LOOK := Vector3(0.0, -0.05, 0.0)
const CAMERA_FOV := 42.0
const SWAY_ANGLE := deg_to_rad(38.0)
const SWAY_SPEED := 0.55
const TURN_PER_PIXEL := 0.011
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

var _stage := Node3D.new()
var _body: Node3D
var _legs: SpiderLegs
var _launcher: Node3D
var _beat := 0.0
var _thrusters: Node3D
var _weapon := -1
var _time := 0.0
var _dragged := false


var _see_through := false


func _init(see_through := false) -> void:
	_see_through = see_through
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = see_through
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.handle_input_locally = false
	add_child(viewport)
	viewport.add_child(_make_environment())
	viewport.add_child(_make_sun())
	viewport.add_child(_make_floor())
	var camera := Camera3D.new()
	camera.fov = CAMERA_FOV
	camera.look_at_from_position(CAMERA_AT, OPEN_CAMERA_LOOK if see_through else CAMERA_LOOK)
	viewport.add_child(camera)
	var spider := SPIDER_SCENE.instantiate()
	_body = spider.get_node("Pivot/Body")
	_body.owner = null
	_body.get_parent().remove_child(_body)
	spider.free()
	_thrusters = _body.get_node("Thrusters")
	_legs = _body.get_node("Legs")
	_launcher = _body.get_node("Launcher")
	viewport.add_child(_stage)
	_stage.add_child(_body)


func show_spider(colors: PackedInt32Array, ability: int, weapon: int) -> void:
	if _weapon != weapon:
		_weapon = weapon
		Weapon.of(weapon).mount(_launcher)
	SpiderColors.apply(_body, colors)
	_thrusters.visible = ability == PlayerInfo.Ability.THRUSTERS


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_follow_beat(delta)
	_dance()
	if _dragged:
		return
	_time += delta
	_stage.rotation.y = sin(_time * SWAY_SPEED + 0.8) * SWAY_ANGLE


func _follow_beat(delta: float) -> void:
	_beat += delta * Music.MENU_BPM / 60.0
	var heard := Music.menu_beat()
	if heard >= 0.0:
		_beat += wrapf(heard - _beat, -BAR * 0.5, BAR * 0.5) * (1.0 - exp(-BEAT_FOLLOW * delta))


func _dance() -> void:
	var phrase := fposmod(_beat, PHRASE)
	var side := sin(_beat * TAU / BAR)
	var late := sin((_beat - LAUNCHER_LAG) * TAU / BAR)
	var lifted := {0: 0.0, 4: 0.0}
	for lift: Array in LIFTS:
		var along := clampf((phrase - lift[0]) / LIFT_BEATS, 0.0, 1.0)
		for leg: int in lift[1]:
			lifted[leg] += smoothstep(0.0, 0.25, along) * (1.0 - smoothstep(0.75, 1.0, along))
	var raised := maxf(lifted[0], lifted[4])
	_body.position = Vector3(side * SWAY, -cos(_beat * TAU) * BOB, 0.0)
	_body.rotation = Vector3(sin(_beat * TAU) * NOD + raised * LEAN_BACK, 0.0, -side * TILT)
	_launcher.rotation = Vector3(sin((_beat - LAUNCHER_LAG) * TAU) * LAUNCHER_NOD, 0.0, -late * LAUNCHER_TILT)
	var places: Array[Vector3] = []
	for leg in SpiderLegs.LEG_COUNT:
		var foot := SpiderLegs.leg_point(SpiderLegs.FEET, leg)
		if lifted.get(leg, 0.0) > 0.0:
			var high := RAISED_FOOT + Vector3(0.6, 1.0, 0.0) * sin(_beat * TAU) * WAVE
			foot = foot.lerp(high if leg < 4 else high * Vector3(-1.0, 1.0, 1.0), lifted[leg])
		places.append(_stage.global_transform * foot)
	_legs.stand(places)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragged = true
		_stage.rotation.y += event.relative.x * TURN_PER_PIXEL
		accept_event()


func _make_environment() -> WorldEnvironment:
	var node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR if _see_through else Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.66, 0.64, 0.92)
	environment.ambient_light_energy = 0.92
	node.environment = environment
	return node


func _make_sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.87, 0.66)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 25.0
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(148.0), 0.0)
	return sun


func _make_floor() -> MeshInstance3D:
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 3.7
	disc.bottom_radius = 3.7
	disc.height = 0.3
	disc.radial_segments = 48
	var material := StandardMaterial3D.new()
	material.albedo_color = FLOOR_COLOR
	material.roughness = 1.0
	material.metallic_specular = 0.0
	disc.material = material
	ground.mesh = disc
	ground.position.y = FLOOR_HEIGHT - disc.height * 0.5
	return ground

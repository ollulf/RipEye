class_name SpiderPreview
extends SubViewportContainer

const SPIDER_SCENE := preload("res://scenes/spider.tscn")
const BACKGROUND := Color("5a4a63")
const FLOOR_COLOR := Color("8a6a63")
const FLOOR_HEIGHT := -1.72
const CAMERA_AT := Vector3(0.0, 2.7, -9.4)
const CAMERA_LOOK := Vector3(0.0, 0.55, 0.0)
const CAMERA_FOV := 42.0
const SWAY_ANGLE := deg_to_rad(38.0)
const SWAY_SPEED := 0.55
const TURN_PER_PIXEL := 0.011

var _body: Node3D
var _thrusters: Node3D
var _weapon := -1
var _time := 0.0
var _dragged := false


func _init() -> void:
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.handle_input_locally = false
	add_child(viewport)
	viewport.add_child(_make_environment())
	viewport.add_child(_make_sun())
	viewport.add_child(_make_floor())
	var camera := Camera3D.new()
	camera.fov = CAMERA_FOV
	camera.look_at_from_position(CAMERA_AT, CAMERA_LOOK)
	viewport.add_child(camera)
	var spider := SPIDER_SCENE.instantiate()
	_body = spider.get_node("Pivot/Body")
	_body.owner = null
	_body.get_parent().remove_child(_body)
	spider.free()
	_thrusters = _body.get_node("Thrusters")
	viewport.add_child(_body)


func show_spider(colors: PackedInt32Array, ability: int, weapon: int) -> void:
	if _weapon != weapon:
		_weapon = weapon
		Weapon.of(weapon).mount(_body.get_node("Launcher"))
	SpiderColors.apply(_body, colors)
	_thrusters.visible = ability == PlayerInfo.Ability.THRUSTERS


func _process(delta: float) -> void:
	if _dragged:
		return
	_time += delta
	_body.rotation.y = sin(_time * SWAY_SPEED + 0.8) * SWAY_ANGLE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragged = true
		_body.rotation.y += event.relative.x * TURN_PER_PIXEL
		accept_event()


func _make_environment() -> WorldEnvironment:
	var node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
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

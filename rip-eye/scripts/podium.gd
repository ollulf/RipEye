extends Node3D

const WIN_TIME := 2.0
const SOUND_DB := -5.0
const CONFETTI_DELAY := 0.75
const FOV := 45.0
const FAR := 2000.0
const MAX_ON_STAGE := 3
const BLOCK := Vector2(6.0, 5.6)
const BLOCK_FOOT := 4.0
const SPOTS := [Vector3(0.0, 0.0, 0.0), Vector3(-6.4, 0.0, 0.6), Vector3(6.4, 0.0, 0.6)]
const HEIGHTS := [5.6, 4.0, 2.9]
const METALS := [Color("ffcf6e"), Color("cfd6e4"), Color("d9935a")]
const ENERGIES := [1.5, 0.7, 0.35]
const HOPS := [0.75, 0.12, 0.0]
const PLACES := ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th"]
const OWN_COLOR := Color("ffcf6e")
const TEXT_EDGE := Color(0.05, 0.05, 0.08, 0.85)
const PANEL_COLOR := Color(0.09, 0.085, 0.11, 0.78)
const FADE_COLOR := Color("fff4d6")
const FADE_TIME := 0.45
const CAMERA_FROM := Vector3(7.0, 9.5, 27.0)
const CAMERA_TO := Vector3(1.5, 7.2, 23.0)
const CAMERA_LOOK := Vector3(0.0, 5.8, 0.0)
const CAMERA_TIME := 5.0
const MARK_HEIGHT := 3.7
const MARK_BOB := 0.25
const CONFETTI_COLORS := [Color("ffcf6e"), Color("ff6b5a"), Color("5ab0ff"), Color("7ddb6b"), Color("d58bff")]
const CONFETTI_COUNT := 220
const BURST_COUNT := 110
const BURST_SPOTS := [Vector3(-10.5, 1.0, 1.5), Vector3(10.5, 1.0, 1.5)]
const CONFETTI_TIME := 6.0

var _results: Array[PlayerInfo] = []
var _wait := -1.0
var _time := 0.0
var _figures: Array[SpiderFigure] = []
var _mark: Label3D
var _camera: Camera3D
var _confetti: Array[CPUParticles3D] = []


func _ready() -> void:
	set_process(false)
	GameManager.match_finished.connect(_on_match_finished)
	if GameManager.state == GameManager.State.FINISHED:
		_on_match_finished(GameManager.winner_id)


func is_open() -> bool:
	return _camera != null


static func rank(players: Array, winner: int) -> Array[PlayerInfo]:
	var order: Array[PlayerInfo] = []
	for info: PlayerInfo in players:
		order.append(PlayerInfo.from_array(info.to_array()))
	order.sort_custom(func(a: PlayerInfo, b: PlayerInfo) -> bool:
		if a.score != b.score:
			return a.score > b.score
		if (a.id == winner) != (b.id == winner):
			return a.id == winner
		return a.slot < b.slot)
	return order


static func place_of(order: Array[PlayerInfo], index: int) -> int:
	var score := order[index].score
	return order.filter(func(info: PlayerInfo) -> bool: return info.score > score).size()


func _on_match_finished(winner: int) -> void:
	_results = rank(NetworkManager.players.values(), winner)
	_wait = WIN_TIME
	set_process(true)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_open()
		return
	_time += delta
	if _time >= CONFETTI_DELAY and not _confetti.is_empty():
		for confetti in _confetti:
			confetti.emitting = true
		_confetti.clear()
	for figure in _figures:
		figure.dance(delta)
	if _mark:
		_mark.position.y = SpiderFigure.STAND_HEIGHT + MARK_HEIGHT + sin(_time * 4.0) * MARK_BOB
	var weight := ease(clampf(_time / CAMERA_TIME, 0.0, 1.0), 0.35)
	var from := CAMERA_FROM.lerp(CAMERA_TO, weight)
	_camera.transform = Transform3D(Basis.looking_at(CAMERA_LOOK - from), from)


func _open() -> void:
	_clear_match()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Level.stage_transform(NetworkManager.map)
	for i in mini(_results.size(), MAX_ON_STAGE):
		_build_place(i)
	_build_confetti()
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.far = FAR
	add_child(_camera)
	_camera.make_current()
	_build_screen()
	_process(0.0)
	if Sfx.VARIANTS.has(&"podium"):
		Sfx.play(&"podium", 0.0, SOUND_DB)


func _clear_match() -> void:
	for node in get_parent().get_children():
		if node is Level:
			Level.clear_stage(node, NetworkManager.map)
		elif node != self:
			node.process_mode = Node.PROCESS_MODE_DISABLED
			if node is Node3D or node is CanvasLayer:
				node.hide()


func _build_place(index: int) -> void:
	var info := _results[index]
	var place := place_of(_results, index)
	var height: float = HEIGHTS[place]
	var spot := Node3D.new()
	spot.position = SPOTS[index] + Vector3.UP * height
	add_child(spot)
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(BLOCK.x, height + BLOCK_FOOT, BLOCK.y)
	var material := StandardMaterial3D.new()
	material.albedo_color = METALS[place]
	material.roughness = 1.0
	box.material = material
	block.mesh = box
	block.position.y = -box.size.y * 0.5
	spot.add_child(block)
	var figure := SpiderFigure.new()
	figure.position.y = SpiderFigure.STAND_HEIGHT
	figure.rotation.y = PI
	figure.energy = ENERGIES[place]
	figure.hop = HOPS[place]
	figure.loosen()
	spot.add_child(figure)
	figure.show_spider(info.colors, info.ability, info.weapon)
	if place == 0:
		figure.wear_crown()
	_figures.append(figure)
	var own := info.id == NetworkManager.my_id()
	var front := BLOCK.y * 0.5 + 0.05
	_add_text(spot, info.name, Vector3(0.0, -0.85, front), 0.011, OWN_COLOR if own else Color.WHITE)
	_add_text(spot, _points(info.score), Vector3(0.0, -1.8, front), 0.0065, Color.WHITE)
	if own:
		_mark = _add_text(spot, "You\n▼", Vector3.ZERO, 0.0085, OWN_COLOR)
		_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mark.no_depth_test = true


func _add_text(parent: Node3D, text: String, at: Vector3, size: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 28
	label.line_spacing = -30.0
	label.pixel_size = size
	label.modulate = color
	label.outline_modulate = TEXT_EDGE
	label.position = at
	parent.add_child(label)
	var width := label.get_aabb().size.x
	if width > BLOCK.x - 0.4:
		label.pixel_size *= (BLOCK.x - 0.4) / width
	return label


func _build_confetti() -> void:
	var paper := QuadMesh.new()
	paper.size = Vector2(0.26, 0.42)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.material = material
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array(range(CONFETTI_COLORS.size()).map(func(i: int) -> float: return i / float(CONFETTI_COLORS.size())))
	ramp.colors = PackedColorArray(CONFETTI_COLORS)
	var rain := _make_confetti(paper, ramp, CONFETTI_COUNT)
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(15.0, 2.0, 7.0)
	rain.position = Vector3(0.0, 17.0, 2.0)
	rain.direction = Vector3.DOWN
	rain.spread = 40.0
	rain.initial_velocity_min = 1.5
	rain.initial_velocity_max = 4.0
	rain.gravity = Vector3(0.0, -0.4, 0.0)
	for spot: Vector3 in BURST_SPOTS:
		var burst := _make_confetti(paper, ramp, BURST_COUNT)
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.position = spot
		burst.direction = Vector3(-signf(spot.x) * 0.35, 1.0, 0.0)
		burst.spread = 24.0
		burst.initial_velocity_min = 14.0
		burst.initial_velocity_max = 30.0
		burst.damping_min = 9.0
		burst.damping_max = 13.0
		burst.gravity = Vector3(0.0, -6.0, 0.0)


func _make_confetti(paper: Mesh, ramp: Gradient, count: int) -> CPUParticles3D:
	var confetti := CPUParticles3D.new()
	confetti.emitting = false
	confetti.mesh = paper
	confetti.amount = count
	confetti.lifetime = CONFETTI_TIME
	confetti.particle_flag_rotate_y = true
	confetti.angle_max = 360.0
	confetti.angular_velocity_min = -320.0
	confetti.angular_velocity_max = 320.0
	confetti.color_initial_ramp = ramp
	confetti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(confetti)
	_confetti.append(confetti)
	return confetti


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := _make_label("%s wins!" % _results[0].name, 52, _results[0].color())
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 18.0
	layer.add_child(title)
	if _results.size() > MAX_ON_STAGE:
		_build_list(layer)
	var mine := _results.map(func(info: PlayerInfo) -> int: return info.id).find(NetworkManager.my_id())
	if mine >= 0:
		var place := place_of(_results, mine)
		var own := _make_label("You won!" if place == 0 else "You came %s" % PLACES[place], 30, OWN_COLOR)
		own.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		own.grow_vertical = Control.GROW_DIRECTION_BEGIN
		own.offset_bottom = -18.0
		layer.add_child(own)
	var fade := ColorRect.new()
	fade.color = FADE_COLOR
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	fade.create_tween().tween_property(fade, "modulate:a", 0.0, FADE_TIME)


func _build_list(layer: CanvasLayer) -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_right = -20.0
	layer.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	panel.add_child(grid)
	for i in range(MAX_ON_STAGE, _results.size()):
		var info := _results[i]
		var own := info.id == NetworkManager.my_id()
		for text: String in [PLACES[place_of(_results, i)], info.name + ("  (you)" if own else ""), str(info.score)]:
			var label := _make_label(text, 20, OWN_COLOR if own else Color.WHITE)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			grid.add_child(label)


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", TEXT_EDGE)
	label.add_theme_constant_override("outline_size", roundi(size * 0.28))
	return label


func _points(score: int) -> String:
	return "%d point" % score if score == 1 else "%d points" % score

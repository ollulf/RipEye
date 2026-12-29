class_name ColorPanel
extends ColorRect

const DIM := Color(0.03, 0.03, 0.05, 0.8)
const PREVIEW_SIZE := Vector2(400, 440)
const SWATCH_SIZE := Vector2(33, 33)
const SCHEME_SIZE := Vector2(98, 52)
const SCHEME_COLUMNS := 5
const RADIUS := 6
const MARK := Color.WHITE
const CHOSEN_TEXT := Color("17161c")
const EDGE := Color(0.31, 0.29, 0.41)

var _preview: SpiderPreview
var _swatches: Array[Array] = []
var _schemes: Array[Button] = []
var _scheme_labels: Array[Label] = []
var _done: Button


func _init() -> void:
	color = DIM
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	panel.add_child(columns)
	_preview = SpiderPreview.new()
	_preview.custom_minimum_size = PREVIEW_SIZE
	columns.add_child(_preview)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)
	var title := HeadlineLabel.new()
	title.text = "Your spider"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(title)
	_build_schemes(right)
	for part in SpiderColors.PALETTES.size():
		_build_swatches(right, part)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(gap)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	right.add_child(buttons)
	var random := _add_button(buttons, "Random")
	random.pressed.connect(func() -> void: _choose(SpiderColors.random()))
	_done = _add_button(buttons, "Done")
	_done.theme_type_variation = &"ButtonPrimary"
	_done.pressed.connect(hide)
	_refresh()


func open() -> void:
	_refresh()
	show()
	_done.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and not PauseMenu.is_open() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		hide()


func _choose(colors: PackedInt32Array) -> void:
	NetworkManager.choose_colors(colors)
	_refresh()


func _choose_part(part: int, index: int) -> void:
	var colors := Settings.colors.duplicate()
	colors[part] = index
	_choose(colors)


func _refresh() -> void:
	_preview.show_spider(Settings.colors, Settings.ability, Settings.weapon)
	for part in _swatches.size():
		for i in _swatches[part].size():
			_style_swatch(_swatches[part][i], SpiderColors.PALETTES[part][i], Settings.colors[part] == i)
	for i in _schemes.size():
		var chosen := PackedInt32Array(SpiderColors.SCHEMES[i][1]) == Settings.colors
		_schemes[i].theme_type_variation = &"ButtonPrimary" if chosen else &""
		_scheme_labels[i].add_theme_color_override("font_color", CHOSEN_TEXT if chosen else Color.WHITE)


func _build_schemes(parent: Container) -> void:
	_add_caption(parent, "SCHEMES")
	var grid := GridContainer.new()
	grid.columns = SCHEME_COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	parent.add_child(grid)
	for scheme: Array in SpiderColors.SCHEMES:
		var button := Button.new()
		button.custom_minimum_size = SCHEME_SIZE
		button.pressed.connect(_choose.bind(PackedInt32Array(scheme[1])))
		grid.add_child(button)
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 4)
		button.add_child(box)
		var label := Label.new()
		label.text = scheme[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 14)
		box.add_child(label)
		var chips := ColorChips.new()
		chips.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		chips.colors = PackedInt32Array(scheme[1])
		box.add_child(chips)
		_schemes.append(button)
		_scheme_labels.append(label)


func _build_swatches(parent: Container, part: int) -> void:
	_add_caption(parent, SpiderColors.PART_NAMES[part].to_upper())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	parent.add_child(row)
	var buttons := []
	for i in SpiderColors.PALETTES[part].size():
		var button := Button.new()
		button.custom_minimum_size = SWATCH_SIZE
		button.pressed.connect(_choose_part.bind(part, i))
		row.add_child(button)
		buttons.append(button)
	_swatches.append(buttons)


func _style_swatch(button: Button, fill: Color, chosen: bool) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = fill if state == &"normal" else fill.lightened(0.15)
		box.set_corner_radius_all(RADIUS)
		box.set_border_width_all(4 if chosen else 1)
		box.border_color = MARK if chosen else EDGE
		button.add_theme_stylebox_override(state, box)


func _add_caption(parent: Container, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"CapsLabel"
	parent.add_child(label)


func _add_button(parent: Container, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 40)
	parent.add_child(button)
	return button

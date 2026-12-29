extends Control

const PANEL_WIDTH := 420.0
const CONTROLS_TEXT := "WASD move   Mouse look   Space jump\nLeft and right click fire rockets"

var _list: VBoxContainer
var _status: Label
var _start_button: Button


func _ready() -> void:
	_build()
	NetworkManager.players_changed.connect(_refresh)
	_refresh()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := HeadlineLabel.new()
	title.text = "Lobby"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	if NetworkManager.is_host():
		var address := Label.new()
		address.text = "Your address: %s" % ", ".join(NetworkManager.local_addresses())
		address.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		address.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(address)
	_list = VBoxContainer.new()
	box.add_child(_list)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)
	var controls := Label.new()
	controls.text = CONTROLS_TEXT
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.theme_type_variation = &"CapsLabel"
	box.add_child(controls)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_start_button = Button.new()
	_start_button.text = "Start"
	_start_button.theme_type_variation = &"ButtonPrimary"
	_start_button.custom_minimum_size = Vector2(150, 40)
	_start_button.pressed.connect(GameManager.start_match)
	buttons.add_child(_start_button)
	var leave := Button.new()
	leave.text = "Leave"
	leave.custom_minimum_size = Vector2(150, 40)
	leave.pressed.connect(GameManager.leave_session)
	buttons.add_child(leave)


func _refresh() -> void:
	for child in _list.get_children():
		child.queue_free()
	for info: PlayerInfo in NetworkManager.players.values():
		var row := Label.new()
		row.text = info.name
		if info.id == 1:
			row.text += "  (host)"
		if info.id == NetworkManager.my_id():
			row.text += "  (you)"
		row.add_theme_color_override("font_color", info.color())
		_list.add_child(row)
	var count := NetworkManager.players.size()
	_start_button.visible = NetworkManager.is_host()
	_start_button.disabled = count < GameManager.MIN_PLAYERS
	if count < GameManager.MIN_PLAYERS:
		_status.text = "Waiting for more players..."
	elif NetworkManager.is_host():
		_status.text = "%d players are ready" % count
	else:
		_status.text = "Waiting for the host to start..."

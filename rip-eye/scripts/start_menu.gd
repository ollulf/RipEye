extends Control

const FIELD_WIDTH := 300.0

var _name_edit: LineEdit
var _address_edit: LineEdit
var _status: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	_build()
	_status.text = GameManager.message
	NetworkManager.join_failed.connect(_on_join_failed)


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(FIELD_WIDTH, 0)
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var title := HeadlineLabel.new()
	title.text = "RipEye"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	box.add_child(title)
	_name_edit = _add_field(box, "Your name", Settings.player_name)
	_name_edit.max_length = NetworkManager.NAME_MAX
	_add_button(box, "Host game", _on_host_pressed, true)
	_address_edit = _add_field(box, "Host address", Settings.last_address)
	_address_edit.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	_add_button(box, "Join game", _on_join_pressed)
	_add_button(box, "Options", PauseMenu.open)
	_add_button(box, "Quit", get_tree().quit)
	_status = Label.new()
	_status.custom_minimum_size = Vector2(FIELD_WIDTH, 48)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)
	_build_version()


func _build_version() -> void:
	var label := Label.new()
	label.text = "Version " + NetworkManager.version
	label.modulate.a = 0.6
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)


func _add_field(box: Container, caption: String, value: String) -> LineEdit:
	var label := Label.new()
	label.text = caption.to_upper()
	label.theme_type_variation = &"CapsLabel"
	box.add_child(label)
	var edit := LineEdit.new()
	edit.text = value
	box.add_child(edit)
	return edit


func _add_button(box: Container, text: String, action: Callable, primary := false) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 40)
	if primary:
		button.theme_type_variation = &"ButtonPrimary"
	button.pressed.connect(action)
	box.add_child(button)
	_buttons.append(button)


func _set_busy(busy: bool) -> void:
	for button in _buttons:
		button.disabled = busy


func _save_fields() -> void:
	Settings.player_name = _name_edit.text.strip_edges()
	Settings.last_address = _address_edit.text.strip_edges()
	Settings.save_settings()


func _on_host_pressed() -> void:
	_save_fields()
	_set_busy(true)
	NetworkManager.host(_name_edit.text)


func _on_join_pressed() -> void:
	_save_fields()
	_set_busy(true)
	_status.text = "Connecting..."
	NetworkManager.join(_address_edit.text, _name_edit.text)


func _on_join_failed(reason: String) -> void:
	_set_busy(false)
	_status.text = reason

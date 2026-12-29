class_name LoadoutPanel
extends CenterContainer

const PREVIEW_SIZE := Vector2(560, 452)
const BUTTON_SIZE := Vector2(170, 40)
const CLOCK_SIZE := 34
const CLOCK_COLOR := Color("ffcf6e")
const TICKS := 3

var _preview: SpiderPreview
var _pickers: Array[ChoicePicker] = []
var _clock: Label
var _cancel: Button
var _shown := -1


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	var panel := PanelContainer.new()
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := HeadlineLabel.new()
	title.text = "Select your loadout"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_clock = Label.new()
	_clock.add_theme_font_size_override("font_size", CLOCK_SIZE)
	_clock.add_theme_color_override("font_color", CLOCK_COLOR)
	head.add_child(_clock)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	box.add_child(columns)
	_preview = SpiderPreview.new()
	_preview.custom_minimum_size = PREVIEW_SIZE
	columns.add_child(_preview)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)
	_add_picker(right, "ABILITY", ChoicePicker.abilities(false))
	_add_picker(right, "LAUNCHER", ChoicePicker.weapons(false))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_cancel = _add_button(buttons, "Back to lobby")
	_cancel.pressed.connect(GameManager.cancel_loadout)
	_add_button(buttons, "Leave").pressed.connect(GameManager.leave_session)
	NetworkManager.players_changed.connect(_refresh)


func open() -> void:
	show()
	_shown = -1
	_cancel.visible = NetworkManager.is_host()
	for picker in _pickers:
		picker.set_locked(GameManager.loadout_locked)
	_refresh()


func _process(_delta: float) -> void:
	if not visible:
		return
	var seconds := ceili(GameManager.loadout_left)
	if seconds == _shown:
		return
	_shown = seconds
	_clock.text = "Match starts in %d" % seconds if seconds > 0 else "Match starts now"
	if seconds > 0 and seconds <= TICKS:
		Sfx.play(&"reload_tube", 0.0, -4.0)


func _refresh() -> void:
	var me: PlayerInfo = NetworkManager.players.get(NetworkManager.my_id())
	if visible and me:
		_preview.show_spider(me.colors, Settings.ability, Settings.weapon)


func _add_picker(parent: Container, text: String, picker: ChoicePicker) -> void:
	var caption := Label.new()
	caption.text = text
	caption.theme_type_variation = &"CapsLabel"
	parent.add_child(caption)
	picker.picked.connect(_refresh)
	parent.add_child(picker)
	_pickers.append(picker)


func _add_button(parent: Container, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button

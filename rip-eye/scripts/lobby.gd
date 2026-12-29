extends Control

const LIST_WIDTH := 460.0
const SIDE_WIDTH := 250.0
const CONTROLS_TEXT := "WASD move   Mouse look   Space jump\nLeft and right click fire rockets   R reload   E use ability"

var _list: VBoxContainer
var _maps: Array[Button] = []
var _status: Label
var _bot_button: Button
var _start_button: Button
var _color_panel: ColorPanel
var _main: Control
var _loadout: LoadoutPanel
var _backdrop: MapBackdrop

@onready var _background: ColorRect = $Background


func _ready() -> void:
	_backdrop = MapBackdrop.new()
	add_child(_backdrop)
	_build()
	_color_panel = ColorPanel.new()
	add_child(_color_panel)
	_loadout = LoadoutPanel.new()
	add_child(_loadout)
	GameManager.loadout_changed.connect(_show_state)
	NetworkManager.players_changed.connect(_refresh)
	_refresh()
	_show_state()


func _show_state() -> void:
	var choosing := GameManager.state in [GameManager.State.LOADOUT, GameManager.State.LOADING]
	_main.visible = not choosing
	if choosing:
		_color_panel.hide()
		_backdrop.open(NetworkManager.map)
		_loadout.open()
	else:
		_loadout.hide()
		_backdrop.close()
		_refresh()


func _process(_delta: float) -> void:
	_background.visible = not _backdrop.is_open()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_main = center
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := HeadlineLabel.new()
	title.text = "Lobby"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	if NetworkManager.is_host():
		_build_addresses(box)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	box.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	left.add_theme_constant_override("separation", 12)
	columns.add_child(left)
	_list = VBoxContainer.new()
	left.add_child(_list)
	_bot_button = Button.new()
	_bot_button.text = "Add bot"
	_bot_button.custom_minimum_size = Vector2(150, 34)
	_bot_button.pressed.connect(NetworkManager.add_bot)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	left.add_child(actions)
	actions.add_child(_bot_button)
	_build_side(columns)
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


func _build_side(columns: HBoxContainer) -> void:
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)
	_add_caption(right, "MAP")
	for i in Level.MAPS.size():
		var button := Button.new()
		button.text = Level.MAPS[i].name
		button.custom_minimum_size = Vector2(0, 42)
		button.pressed.connect(NetworkManager.choose_map.bind(i))
		right.add_child(button)
		_maps.append(button)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	right.add_child(gap)
	_add_caption(right, "YOUR SPIDER")
	var customize := Button.new()
	customize.text = "Customize spider"
	customize.custom_minimum_size = Vector2(0, 42)
	customize.pressed.connect(_open_colors)
	right.add_child(customize)


func _add_caption(parent: Container, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"CapsLabel"
	parent.add_child(label)


func _open_colors() -> void:
	_color_panel.open()


func _refresh() -> void:
	_backdrop.prepare(NetworkManager.map)
	for child in _list.get_children():
		child.queue_free()
	for info: PlayerInfo in NetworkManager.players.values():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var chips := ColorChips.new()
		chips.colors = info.colors
		row.add_child(chips)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text = info.name
		if info.id == 1:
			label.text += "  (host)"
		if info.id == NetworkManager.my_id():
			label.text += "  (you)"
		if info.is_bot():
			label.text += "  (bot)"
		label.add_theme_color_override("font_color", info.color())
		row.add_child(label)
		if info.is_bot() and NetworkManager.is_host():
			var remove := Button.new()
			remove.text = "Remove"
			remove.pressed.connect(NetworkManager.remove_bot.bind(info.id))
			row.add_child(remove)
		_list.add_child(row)
	for i in _maps.size():
		_maps[i].theme_type_variation = &"ButtonPrimary" if NetworkManager.map == i else &""
		_maps[i].disabled = not NetworkManager.is_host() and NetworkManager.map != i
	var count := NetworkManager.players.size()
	_bot_button.visible = NetworkManager.is_host()
	_bot_button.disabled = not NetworkManager.can_add_bot()
	_start_button.visible = NetworkManager.is_host()
	_start_button.disabled = count < GameManager.MIN_PLAYERS
	if count < GameManager.MIN_PLAYERS:
		_status.text = "Add a bot or wait for more players" if NetworkManager.is_host() else "Waiting for more players..."
	elif NetworkManager.is_host():
		_status.text = "%d players are ready" % count
	else:
		_status.text = "Waiting for the host to start..."


func _build_addresses(box: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var tailscale := NetworkManager.tailscale_address()
	var home := ", ".join(NetworkManager.local_addresses())
	var label := Label.new()
	label.text = "Your address: %s" % home if tailscale == "" else "Tailscale: %s" % tailscale
	row.add_child(label)
	if tailscale == "":
		return
	var copy := Button.new()
	copy.text = "Copy"
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(tailscale)
		copy.text = "Copied")
	row.add_child(copy)
	var home_label := Label.new()
	home_label.text = "Home: %s" % home
	row.add_child(home_label)

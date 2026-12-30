extends Control

const MARGIN := 18.0
const PANEL_COLOR := Color(0.09, 0.085, 0.11, 0.62)
const PANEL_RADIUS := 8
const PANEL_PADDING := 12.0
const OWN_COLOR := Color("ffcf6e")
const TEXT_EDGE := Color(0.05, 0.05, 0.08, 0.9)
const TAG_WIDTH := 160.0
const TAG_FONT := 20
const FADE_TIME := 0.35
const CONTROLS_TEXT := "WASD move   Mouse look   Space jump\nLeft and right click fire rockets\nR reload   E use ability"

var _tags: Dictionary[int, Control] = {}
var _tag_root: Control
var _maps: Array[Button] = []
var _levels: Array[Button] = []
var _turned := 0
var _status: Label
var _bot_button: Button
var _start_button: Button
var _color_panel: ColorPanel
var _main: Control
var _loadout: LoadoutPanel
var _backdrop: MapBackdrop
var _lineup: SpiderLineup
var _fade: TextureRect
var _fade_tween: Tween
var _choosing := false

@onready var _background: ColorRect = $Background


func _ready() -> void:
	process_priority = 1
	_backdrop = MapBackdrop.new()
	add_child(_backdrop)
	_lineup = SpiderLineup.new()
	add_child(_lineup)
	_build()
	_loadout = LoadoutPanel.new()
	add_child(_loadout)
	_fade = TextureRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.hide()
	add_child(_fade)
	_color_panel = ColorPanel.new()
	add_child(_color_panel)
	_backdrop.changed.connect(_on_map_shown)
	GameManager.loadout_changed.connect(_show_state)
	NetworkManager.players_changed.connect(_refresh)
	_refresh()
	_backdrop.update()
	_show_state()


func _show_state() -> void:
	var choosing := GameManager.state in [GameManager.State.LOADOUT, GameManager.State.LOADING]
	if choosing != _choosing:
		_cross_fade()
	_choosing = choosing
	_main.visible = not choosing
	_lineup.visible = not choosing
	if choosing:
		_color_panel.hide()
		_backdrop.look()
		_loadout.open()
	else:
		_loadout.hide()
		_lineup.camera.make_current()
		_refresh()


func _process(_delta: float) -> void:
	if not _main.visible:
		return
	for id in _tags:
		var tag := _tags[id]
		tag.position = (_lineup.name_position(id) - Vector2(tag.size.x * 0.5, tag.size.y)).round()


func _gui_input(event: InputEvent) -> void:
	if not _main.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_turned = _lineup.player_at(event.position) if event.pressed else 0
	elif event is InputEventMouseMotion:
		if _turned != 0:
			_lineup.turn(_turned, event.relative.x)
		var over := _turned != 0 or _lineup.player_at(event.position) != 0
		mouse_default_cursor_shape = Control.CURSOR_DRAG if over else Control.CURSOR_ARROW


func _on_map_shown() -> void:
	_lineup.transform = Level.stage_transform(_backdrop.shown_map())
	if _background.visible and SceneTransition.is_running():
		_background.hide()
		return
	_cross_fade()
	_background.hide()


func _cross_fade() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	_fade.texture = ImageTexture.create_from_image(image)
	_fade.modulate.a = 1.0
	_fade.show()
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "modulate:a", 0.0, FADE_TIME)
	_fade_tween.tween_callback(_fade.hide)


func _build() -> void:
	_main = Control.new()
	_main.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_main)
	_tag_root = Control.new()
	_tag_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tag_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.add_child(_tag_root)
	_build_session(_add_panel(Control.PRESET_TOP_LEFT))
	_build_choices(_add_panel(Control.PRESET_TOP_RIGHT))
	_build_start(_add_panel(Control.PRESET_CENTER_BOTTOM))
	var controls := Label.new()
	controls.text = CONTROLS_TEXT
	controls.theme_type_variation = &"CapsLabel"
	_add_panel(Control.PRESET_BOTTOM_LEFT).add_child(controls)


func _add_panel(corner: Control.LayoutPreset) -> VBoxContainer:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.set_corner_radius_all(PANEL_RADIUS)
	style.set_content_margin_all(PANEL_PADDING)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH if corner == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BEGIN if corner == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if corner in [Control.PRESET_CENTER_BOTTOM, Control.PRESET_BOTTOM_LEFT] else Control.GROW_DIRECTION_END
	_main.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	return box


func _build_session(box: VBoxContainer) -> void:
	var title := HeadlineLabel.new()
	title.text = "Lobby"
	box.add_child(title)
	if not NetworkManager.is_host():
		return
	var tailscale := NetworkManager.tailscale_address()
	var home := ", ".join(NetworkManager.local_addresses())
	if tailscale == "":
		_add_caption(box, "Your address: %s" % home)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var label := Label.new()
	label.text = "Tailscale: %s" % tailscale
	row.add_child(label)
	var copy := Button.new()
	copy.text = "Copy"
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(tailscale)
		copy.text = "Copied")
	row.add_child(copy)
	_add_caption(box, "Home: %s" % home)


func _build_choices(box: VBoxContainer) -> void:
	_add_caption(box, "MAP")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for i in Level.MAPS.size():
		var button := _add_button(row, Level.MAPS[i].name, Vector2(110, 36))
		button.pressed.connect(NetworkManager.choose_map.bind(i))
		_maps.append(button)
	_add_button(box, "Customize spider", Vector2(0, 36)).pressed.connect(_open_colors)
	if NetworkManager.is_host():
		_add_caption(box, "BOTS")
		var levels := HBoxContainer.new()
		levels.add_theme_constant_override("separation", 8)
		box.add_child(levels)
		for i in PlayerInfo.LEVEL_NAMES.size():
			var button := _add_button(levels, PlayerInfo.LEVEL_NAMES[i], Vector2(0, 36))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(NetworkManager.choose_bot_level.bind(i))
			_levels.append(button)
	_bot_button = _add_button(box, "Add bot", Vector2(0, 36))
	_bot_button.pressed.connect(NetworkManager.add_bot)


func _build_start(box: VBoxContainer) -> void:
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_start_button = _add_button(row, "Start", Vector2(150, 40))
	_start_button.theme_type_variation = &"ButtonPrimary"
	_start_button.pressed.connect(GameManager.start_match)
	_add_button(row, "Leave", Vector2(150, 40)).pressed.connect(GameManager.leave_session)


func _add_button(parent: Container, text: String, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = minimum
	parent.add_child(button)
	return button


func _add_caption(parent: Container, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"CapsLabel"
	parent.add_child(label)


func _open_colors() -> void:
	_color_panel.open()


func _refresh() -> void:
	_backdrop.open(NetworkManager.map)
	_lineup.show_players(NetworkManager.players.values())
	_build_tags()
	for i in _maps.size():
		_maps[i].theme_type_variation = &"ButtonPrimary" if NetworkManager.map == i else &""
		_maps[i].disabled = not NetworkManager.is_host() and NetworkManager.map != i
	for i in _levels.size():
		_levels[i].theme_type_variation = &"ButtonPrimary" if Settings.bot_level == i else &""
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


func _build_tags() -> void:
	for tag: Control in _tags.values():
		tag.queue_free()
	_tags.clear()
	for info: PlayerInfo in NetworkManager.players.values():
		var tag := VBoxContainer.new()
		tag.alignment = BoxContainer.ALIGNMENT_END
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_constant_override("separation", 0)
		_tag_root.add_child(tag)
		_tags[info.id] = tag
		var own := info.id == NetworkManager.my_id()
		var label := _add_tag_text(tag, info.name, TAG_FONT, OWN_COLOR if own else Color.WHITE)
		label.custom_minimum_size.x = TAG_WIDTH
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if info.is_bot() and NetworkManager.is_host():
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_theme_constant_override("separation", 4)
			tag.add_child(row)
			_add_small_button(row, PlayerInfo.LEVEL_NAMES[info.level]).pressed.connect(NetworkManager.change_bot_level.bind(info.id))
			var remove := _add_small_button(row, "X")
			remove.tooltip_text = "Remove bot"
			remove.pressed.connect(NetworkManager.remove_bot.bind(info.id))
			continue
		var roles := PackedStringArray()
		if info.id == 1:
			roles.append("host")
		if own:
			roles.append("you")
		if info.is_bot():
			roles.append("%s bot" % PlayerInfo.LEVEL_NAMES[info.level].to_lower())
		_add_tag_text(tag, ", ".join(roles), 14, OWN_COLOR if own else Color.WHITE)


func _add_small_button(parent: Container, text: String) -> Button:
	var button := _add_button(parent, text, Vector2.ZERO)
	button.add_theme_font_size_override("font_size", 13)
	return button


func _add_tag_text(parent: Container, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", TEXT_EDGE)
	label.add_theme_constant_override("outline_size", 7)
	parent.add_child(label)
	return label

extends Node

signal fullscreen_changed(on: bool)

const SETTINGS_PATH := "user://settings.cfg"
const BUSES := ["Master", "Music", "Ambience", "SFX"]
const DEFAULT_VOLUME := 1.0
const SILENT_LINEAR := 0.001

var volumes := {}
var muted := false
var fullscreen := false
var player_name := ""
var ability := 0
var weapon := 0
var colors := SpiderColors.default_colors()
var map := 0
var bot_level := PlayerInfo.Level.NORMAL as int
var last_address := "127.0.0.1"
var enabled := Engine.get_write_movie_path() == "" and DisplayServer.get_name() != "headless"

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	for bus in BUSES:
		volumes[bus] = DEFAULT_VOLUME
	load_settings()
	apply_all()

func load_settings() -> void:
	if not enabled:
		return
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for bus in BUSES:
		volumes[bus] = clampf(float(cfg.get_value("audio", bus, DEFAULT_VOLUME)), 0.0, 1.0)
	muted = cfg.get_value("audio", "muted", false) == true
	fullscreen = cfg.get_value("display", "fullscreen", false) == true
	player_name = str(cfg.get_value("player", "name", ""))
	ability = clampi(int(cfg.get_value("player", "ability", 0)), 0, PlayerInfo.ABILITY_NAMES.size() - 1)
	weapon = clampi(int(cfg.get_value("player", "weapon", 0)), 0, Weapon.LIST.size() - 1)
	var saved_colors: Variant = cfg.get_value("player", "colors", colors)
	if SpiderColors.is_valid(saved_colors):
		colors = saved_colors
	map = clampi(int(cfg.get_value("player", "map", 0)), 0, Level.MAPS.size() - 1)
	bot_level = clampi(int(cfg.get_value("player", "bot_level", bot_level)), 0, PlayerInfo.LEVEL_NAMES.size() - 1)
	last_address = str(cfg.get_value("player", "last_address", "127.0.0.1"))

func save_settings() -> void:
	if not enabled:
		return
	fullscreen = is_fullscreen()
	var cfg := ConfigFile.new()
	for bus in BUSES:
		cfg.set_value("audio", bus, volumes[bus])
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "ability", ability)
	cfg.set_value("player", "weapon", weapon)
	cfg.set_value("player", "colors", colors)
	cfg.set_value("player", "map", map)
	cfg.set_value("player", "bot_level", bot_level)
	cfg.set_value("player", "last_address", last_address)
	cfg.save(SETTINGS_PATH)

func apply_all() -> void:
	for bus in BUSES:
		_apply_volume(bus)
	_apply_mute()
	if enabled and fullscreen != is_fullscreen():
		_apply_fullscreen()

func get_volume(bus: String) -> float:
	return float(volumes.get(bus, DEFAULT_VOLUME))

func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply_volume(bus)

func set_muted(value: bool) -> void:
	muted = value
	_apply_mute()

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_fullscreen()

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _apply_volume(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var value := get_volume(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, SILENT_LINEAR)))
	if bus != "Master":
		AudioServer.set_bus_mute(index, value <= 0.0)
	else:
		_apply_mute()

func _apply_mute() -> void:
	var index := AudioServer.get_bus_index("Master")
	if index >= 0:
		AudioServer.set_bus_mute(index, muted or get_volume("Master") <= 0.0)

func _apply_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	fullscreen_changed.emit(fullscreen)

func can_fullscreen() -> bool:
	return not OS.has_feature("web_ios")

func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())
	save_settings()

func _unhandled_input(event: InputEvent) -> void:
	if not enabled or not can_fullscreen():
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11 or (event.alt_pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER)):
		get_viewport().set_input_as_handled()
		toggle_fullscreen()


extends Node

const MUSIC_BUS := &"Music"
const MENU_TRACK := "res://music/menu.ogg"
const MATCH_TRACK := "res://music/match.ogg"
const MENU_BPM := 130.0
const MENU_DB := -5.5
const MATCH_DB := -12.5
const RESULT_DB := -9.0
const FADE_TIME := 1.5
const DUCK_TIME := 0.25
const MAX_STEP := 0.05

var enabled := Settings.enabled

var _menu: AudioStreamPlayer
var _match: AudioStreamPlayer
var _current: AudioStreamPlayer
var _levels: Dictionary[AudioStreamPlayer, float] = {}
var _duck := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu = _make_player(MENU_TRACK)
	_match = _make_player(MATCH_TRACK)
	get_tree().scene_changed.connect(_follow_scene)
	_follow_scene.call_deferred()


func _process(delta: float) -> void:
	var step := minf(delta, MAX_STEP)
	var finished := GameManager.state == GameManager.State.FINISHED
	if finished:
		_duck = move_toward(_duck, db_to_linear(RESULT_DB), step / DUCK_TIME)
	elif _current == _menu and _levels[_match] == 0.0 or GameManager.state != GameManager.State.LOBBY:
		_duck = move_toward(_duck, 1.0, step / DUCK_TIME)
	for player in _levels:
		_levels[player] = move_toward(_levels[player], 1.0 if player == _current else 0.0, step / FADE_TIME)
		if player.playing and player != _current and _levels[player] == 0.0:
			player.stop()
	_menu.volume_linear = db_to_linear(MENU_DB) * sin(_levels[_menu] * PI * 0.5)
	_match.volume_linear = db_to_linear(MATCH_DB) * sin(_levels[_match] * PI * 0.5) * _duck


func menu_beat() -> float:
	return _menu.get_playback_position() * MENU_BPM / 60.0 if _menu.playing else -1.0


func _follow_scene() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	match scene.scene_file_path:
		GameManager.MENU_SCENE, GameManager.LOBBY_SCENE:
			_switch_to(_menu)
		GameManager.ARENA_SCENE:
			_switch_to(_match)


func _switch_to(player: AudioStreamPlayer) -> void:
	if not enabled or player == _current:
		return
	if _current == null:
		_levels[player] = 1.0
	_current = player
	if not player.playing:
		player.play()


func _make_player(track: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(track)
	player.bus = MUSIC_BUS
	player.volume_linear = 0.0
	add_child(player)
	_levels[player] = 0.0
	return player

extends Node

signal match_began
signal snapshot_received(spiders: PackedFloat32Array, props: PackedFloat32Array)
signal rockets_received(rockets: PackedFloat32Array)
signal spider_moved(id: int, life: int, position: Vector3, yaw: float)
signal fire_requested(id: int, left: bool)
signal rocket_fired(rocket_id: int, shooter_id: int, start: Vector3, yaw: float)
signal spider_hit(attacker_id: int, victim_id: int, life: int)
signal match_finished(winner_id: int)

enum State { LOBBY, LOADING, PLAYING, FINISHED }

const MENU_SCENE := "res://scenes/start_menu.tscn"
const LOBBY_SCENE := "res://scenes/lobby.tscn"
const ARENA_SCENE := "res://scenes/arena.tscn"
const MIN_PLAYERS := 2
const SCORE_TO_WIN := 5
const LOAD_TIMEOUT := 10.0
const RESULT_TIME := 4.0

var state := State.LOBBY
var score_to_win := SCORE_TO_WIN
var winner_id := 0
var message := ""

var _loaded: Dictionary[int, bool] = {}
var _match_number := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	NetworkManager.joined.connect(_on_joined)
	NetworkManager.session_ended.connect(_on_session_ended)
	NetworkManager.players_changed.connect(_on_players_changed)


func can_start() -> bool:
	return NetworkManager.is_host() and state == State.LOBBY and NetworkManager.players.size() >= MIN_PLAYERS


func start_match() -> void:
	if not can_start():
		return
	for info: PlayerInfo in NetworkManager.players.values():
		info.score = 0
	NetworkManager.sync_players()
	_loaded.clear()
	_match_number += 1
	_load_arena.rpc()
	var number := _match_number
	await get_tree().create_timer(LOAD_TIMEOUT).timeout
	if number == _match_number and state == State.LOADING:
		_begin_match.rpc()


func leave_session() -> void:
	NetworkManager.leave()
	_end_session("")


func report_arena_loaded() -> void:
	if NetworkManager.is_host():
		_mark_loaded(1)
	else:
		_arena_loaded.rpc_id(1)


func send_spider(life: int, position: Vector3, yaw: float) -> void:
	_receive_spider.rpc_id(1, life, position, yaw)


func request_fire(left: bool) -> void:
	if state != State.PLAYING:
		return
	if NetworkManager.is_host():
		fire_requested.emit(1, left)
	else:
		_request_fire.rpc_id(1, left)


func fire_rocket(rocket_id: int, shooter_id: int, start: Vector3, yaw: float) -> void:
	_fire_rocket.rpc(rocket_id, shooter_id, start, yaw)


func send_snapshot(spiders: PackedFloat32Array, props: PackedFloat32Array) -> void:
	_receive_snapshot.rpc(spiders, props)


func send_rockets(rockets: PackedFloat32Array) -> void:
	_receive_rockets.rpc(rockets)


func score_hit(attacker_id: int, victim_id: int, life: int) -> void:
	if not NetworkManager.is_host() or state != State.PLAYING:
		return
	if not NetworkManager.players.has(attacker_id):
		return
	var attacker := NetworkManager.players[attacker_id]
	attacker.score += 1
	NetworkManager.sync_players()
	_show_hit.rpc(attacker_id, victim_id, life)
	if attacker.score >= score_to_win:
		_finish_match(attacker_id)


func _finish_match(id: int) -> void:
	_show_result.rpc(id)
	var number := _match_number
	await get_tree().create_timer(RESULT_TIME).timeout
	if number == _match_number and state == State.FINISHED:
		_return_to_lobby.rpc()


func _end_session(reason: String) -> void:
	_match_number += 1
	state = State.LOBBY
	message = reason
	SceneTransition.change_scene(MENU_SCENE)


func _on_joined() -> void:
	state = State.LOBBY
	message = ""
	SceneTransition.change_scene(LOBBY_SCENE)


func _on_session_ended(reason: String) -> void:
	PauseMenu.close()
	_end_session(reason)


func _on_players_changed() -> void:
	if not NetworkManager.is_host():
		return
	if state in [State.LOADING, State.PLAYING] and NetworkManager.players.size() < MIN_PLAYERS:
		_match_number += 1
		_return_to_lobby.rpc()
	elif state == State.LOADING:
		_begin_when_loaded()


func _mark_loaded(id: int) -> void:
	if state != State.LOADING:
		return
	_loaded[id] = true
	_begin_when_loaded()


func _begin_when_loaded() -> void:
	for id in NetworkManager.players:
		if not _loaded.has(id):
			return
	_begin_match.rpc()


@rpc("any_peer", "call_remote", "reliable")
func _arena_loaded() -> void:
	if NetworkManager.is_host():
		_mark_loaded(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _receive_spider(life: int, position: Vector3, yaw: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and position.is_finite() and is_finite(yaw):
		spider_moved.emit(id, life, position, yaw)


@rpc("any_peer", "call_remote", "reliable")
func _request_fire(left: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and state == State.PLAYING:
		fire_requested.emit(id, left)


@rpc("authority", "call_local", "reliable")
func _fire_rocket(rocket_id: int, shooter_id: int, start: Vector3, yaw: float) -> void:
	rocket_fired.emit(rocket_id, shooter_id, start, yaw)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _receive_snapshot(spiders: PackedFloat32Array, props: PackedFloat32Array) -> void:
	if state == State.PLAYING:
		snapshot_received.emit(spiders, props)


@rpc("authority", "call_remote", "unreliable")
func _receive_rockets(rockets: PackedFloat32Array) -> void:
	if state == State.PLAYING:
		rockets_received.emit(rockets)


@rpc("authority", "call_local", "reliable")
func _load_arena() -> void:
	if not NetworkManager.in_session():
		return
	state = State.LOADING
	winner_id = 0
	SceneTransition.change_scene(ARENA_SCENE)


@rpc("authority", "call_local", "reliable")
func _begin_match() -> void:
	if not NetworkManager.in_session():
		return
	state = State.PLAYING
	match_began.emit()


@rpc("authority", "call_local", "reliable")
func _show_hit(attacker_id: int, victim_id: int, life: int) -> void:
	spider_hit.emit(attacker_id, victim_id, life)


@rpc("authority", "call_local", "reliable")
func _show_result(id: int) -> void:
	if not NetworkManager.in_session():
		return
	state = State.FINISHED
	winner_id = id
	match_finished.emit(id)


@rpc("authority", "call_local", "reliable")
func _return_to_lobby() -> void:
	if not NetworkManager.in_session():
		return
	state = State.LOBBY
	SceneTransition.change_scene(LOBBY_SCENE)

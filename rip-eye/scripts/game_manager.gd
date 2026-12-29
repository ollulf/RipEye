extends Node

signal loadout_changed
signal match_began
signal late_arrival(id: int)
signal match_caught_up(spiders: Dictionary, props: PackedFloat32Array)
signal snapshot_received(spiders: PackedFloat32Array, props: PackedFloat32Array)
signal rocket_exploded(rocket_id: int, position: Vector3, weapon: int)
signal spider_moved(id: int, life: int, position: Vector3, turn: Quaternion, air: int, aim: Vector3)
signal fire_requested(id: int, left: bool, aim: Vector3)
signal rocket_fired(rocket_id: int, shooter_id: int, start: Vector3, direction: Vector3, tube: int, weapon: int)
signal web_requested(id: int, aim: Vector3)
signal web_landed(rocket_id: int, position: Vector3, normal: Vector3, victim_id: int)
signal hook_changed(id: int, life: int, on: bool, at: Vector3, kind: int, index: int)
signal spider_dashed(id: int, direction: Vector3)
signal reload_requested(id: int)
signal reload_started(id: int)
signal spider_freed(id: int)
signal spider_hit(attacker_id: int, victim_id: int, life: int)
signal hit_scored(attacker_id: int, victim_id: int, points: int, streak: int, ended_streak: int)
signal spider_respawned(id: int)
signal match_finished(winner_id: int)

enum State { LOBBY, LOADOUT, LOADING, PLAYING, FINISHED }

const MENU_SCENE := "res://scenes/start_menu.tscn"
const LOBBY_SCENE := "res://scenes/lobby.tscn"
const ARENA_SCENE := "res://scenes/arena.tscn"
const MIN_PLAYERS := 2
const LOADOUT_TIME := 10.0
const LOCK_TIMEOUT := 1.0
const MATCH_TIME := 180.0
const LOAD_TIMEOUT := 10.0
const RESULT_TIME := 8.0
const HIT_POINTS := 1
const CROWN_POINTS := 2

var state := State.LOBBY
var loadout_time := LOADOUT_TIME
var loadout_left := 0.0
var loadout_locked := false
var match_time := MATCH_TIME
var time_left := 0.0
var winner_id := 0
var message := ""

var _lock_number := 0
var _loadout_end := 0
var _unlocked: Dictionary[int, bool] = {}
var _loading: Dictionary[int, bool] = {}
var _load_time_over := false
var _arena_number := 0
var _match_number := 0
var _waiting: Dictionary[int, bool] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	NetworkManager.joined.connect(_on_joined)
	NetworkManager.session_ended.connect(_on_session_ended)
	NetworkManager.players_changed.connect(_on_players_changed)


func _process(delta: float) -> void:
	if state == State.LOADOUT:
		loadout_left = maxf((_loadout_end - Time.get_ticks_msec()) / 1000.0, 0.0)
		if loadout_left == 0.0 and not loadout_locked:
			if NetworkManager.is_host():
				_lock_loadouts()
			elif _lock_number > 0:
				_close_loadout()
				_loadout_ready.rpc_id(1, _lock_number)
	if state != State.PLAYING:
		return
	time_left = maxf(time_left - delta, 0.0)
	if NetworkManager.is_host() and time_left == 0.0 and leaders().size() == 1:
		_finish_match(leaders()[0])


func leaders() -> Array[int]:
	var best := 0
	var ids: Array[int] = []
	for info: PlayerInfo in NetworkManager.players.values():
		if info.score > best:
			best = info.score
			ids.clear()
		if info.score == best:
			ids.append(info.id)
	return ids


func crown_id() -> int:
	var ids := leaders()
	return ids[0] if ids.size() == 1 and NetworkManager.players[ids[0]].score > 0 else 0


func points_for(victim_id: int) -> int:
	return CROWN_POINTS if victim_id == crown_id() else HIT_POINTS


func is_overtime() -> bool:
	return state == State.PLAYING and time_left == 0.0 and leaders().size() > 1


func can_start() -> bool:
	return NetworkManager.is_host() and state == State.LOBBY and NetworkManager.players.size() >= MIN_PLAYERS


func start_match() -> void:
	if not can_start():
		return
	_match_number += 1
	_show_loadout.rpc(loadout_time)


func cancel_loadout() -> void:
	if not NetworkManager.is_host() or state != State.LOADOUT:
		return
	_match_number += 1
	_unlocked.clear()
	_hide_loadout.rpc()


func can_join() -> bool:
	return state == State.LOBBY or state == State.LOADOUT and not loadout_locked


func is_choice_locked() -> bool:
	return state == State.LOADING or state == State.LOADOUT and loadout_locked


func welcome(id: int) -> void:
	if state == State.LOADOUT:
		_show_loadout.rpc_id(id, loadout_left)


func _lock_loadouts() -> void:
	_unlocked.clear()
	for id in NetworkManager.players:
		if id > 1:
			_unlocked[id] = true
	var number := _match_number
	_close_loadout()
	_lock_loadout.rpc(number)
	_load_when_locked()
	await get_tree().create_timer(LOCK_TIMEOUT).timeout
	if number == _match_number and state == State.LOADOUT:
		_load_match()


func _close_loadout() -> void:
	loadout_locked = true
	loadout_changed.emit()


func _load_when_locked() -> void:
	if not NetworkManager.players.keys().any(func(id: int) -> bool: return _unlocked.has(id)):
		_load_match()


func _load_match() -> void:
	_unlocked.clear()
	for info: PlayerInfo in NetworkManager.players.values():
		info.score = 0
		info.streak = 0
	NetworkManager.sync_players()
	_loading.clear()
	for id in NetworkManager.players:
		if id > 0:
			_loading[id] = true
	_load_time_over = false
	_waiting.clear()
	_match_number += 1
	_load_arena.rpc(_arena_number + 1)
	var number := _match_number
	await get_tree().create_timer(LOAD_TIMEOUT).timeout
	if number == _match_number and state == State.LOADING:
		_load_time_over = true
		_begin_when_loaded()


func is_loading(id: int) -> bool:
	return _loading.has(id)


func is_waiting(id: int) -> bool:
	return state == State.PLAYING and _waiting.has(id)


func respawn_spider(id: int) -> void:
	if NetworkManager.is_host() and state == State.PLAYING:
		_waiting.erase(id)
		_respawn_spider.rpc(id)


func leave_session() -> void:
	NetworkManager.leave()
	_end_session("")


func report_arena_loaded() -> void:
	if NetworkManager.is_host():
		_mark_loaded(1)
	elif NetworkManager.in_session():
		_arena_loaded.rpc_id(1, _arena_number)


func catch_up(id: int, spiders: Dictionary, props: PackedFloat32Array) -> void:
	_catch_up.rpc_id(id, time_left, spiders, props)


func send_spider(life: int, position: Vector3, turn: Quaternion, air: int, aim: Vector3) -> void:
	_receive_spider.rpc_id(1, life, position, turn, air, aim)


func request_fire(left: bool, aim: Vector3) -> void:
	if state != State.PLAYING:
		return
	if NetworkManager.is_host():
		fire_requested.emit(1, left, aim)
	else:
		_request_fire.rpc_id(1, left, aim)


func fire_rocket(rocket_id: int, shooter_id: int, start: Vector3, direction: Vector3, tube: int, weapon := 0) -> void:
	_fire_rocket.rpc(rocket_id, shooter_id, start, direction, tube, weapon)


func request_web(aim: Vector3) -> void:
	if state != State.PLAYING:
		return
	if NetworkManager.is_host():
		web_requested.emit(1, aim)
	else:
		_request_web.rpc_id(1, aim)


func send_hook(id: int, life: int, on: bool, at := Vector3.ZERO, kind := 0, index := 0) -> void:
	if NetworkManager.is_host():
		_show_hook.rpc(id, life, on, at, kind, index)
	elif NetworkManager.in_session():
		_request_hook.rpc_id(1, life, on, at, kind, index)


func send_dash(id: int, direction: Vector3) -> void:
	if NetworkManager.is_host():
		_show_dash.rpc(id, direction)
	elif NetworkManager.in_session():
		_request_dash.rpc_id(1, direction)


func land_web(rocket_id: int, position: Vector3, normal: Vector3, victim_id: int) -> void:
	_land_web.rpc(rocket_id, position, normal, victim_id)


func request_reload() -> void:
	if state != State.PLAYING:
		return
	if NetworkManager.is_host():
		reload_requested.emit(1)
	else:
		_request_reload.rpc_id(1)


func start_reload(id: int) -> void:
	_start_reload.rpc(id)


func request_free() -> void:
	if state != State.PLAYING:
		return
	if NetworkManager.is_host():
		_free_spider.rpc(1)
	else:
		_request_free.rpc_id(1)


func free_bot(id: int) -> void:
	if NetworkManager.is_host() and state == State.PLAYING:
		_free_spider.rpc(id)


func send_snapshot(spiders: PackedFloat32Array, props: PackedFloat32Array) -> void:
	_receive_snapshot.rpc(spiders, props)


func explode_rocket(rocket_id: int, position: Vector3, weapon: int) -> void:
	_explode_rocket.rpc(rocket_id, position, weapon)


func score_hit(attacker_id: int, victim_id: int, life: int, points: int) -> void:
	if not NetworkManager.is_host() or state != State.PLAYING:
		return
	if not NetworkManager.players.has(attacker_id):
		return
	var attacker := NetworkManager.players[attacker_id]
	attacker.score += points
	if not _waiting.has(attacker_id):
		attacker.streak += 1
	var ended_streak := 0
	if NetworkManager.players.has(victim_id):
		ended_streak = NetworkManager.players[victim_id].streak
		NetworkManager.players[victim_id].streak = 0
	_waiting[victim_id] = true
	NetworkManager.sync_players()
	_show_hit.rpc(attacker_id, victim_id, life, points, attacker.streak, ended_streak)


func _finish_match(id: int) -> void:
	_show_result.rpc(id)
	var number := _match_number
	await get_tree().create_timer(RESULT_TIME).timeout
	if number == _match_number and state == State.FINISHED:
		_return_to_lobby.rpc()


func _end_session(reason: String) -> void:
	_match_number += 1
	_loading.clear()
	_unlocked.clear()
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
	elif state == State.LOADOUT and NetworkManager.players.size() < MIN_PLAYERS:
		cancel_loadout()
	elif state == State.LOADOUT and not _unlocked.is_empty():
		_load_when_locked()
	elif state == State.LOADING:
		_begin_when_loaded()


func _mark_loaded(id: int) -> void:
	if not _loading.erase(id):
		return
	if state == State.LOADING:
		_begin_when_loaded()
	elif state == State.PLAYING:
		late_arrival.emit(id)


func _begin_when_loaded() -> void:
	if _loading.has(1):
		return
	if not _load_time_over and NetworkManager.players.keys().any(is_loading):
		return
	_begin_match.rpc(match_time)


@rpc("authority", "call_local", "reliable")
func _show_loadout(seconds: float) -> void:
	if not NetworkManager.in_session():
		return
	state = State.LOADOUT
	loadout_left = seconds
	_loadout_end = Time.get_ticks_msec() + roundi(seconds * 1000.0)
	loadout_locked = false
	_lock_number = 0
	loadout_changed.emit()


@rpc("authority", "call_local", "reliable")
func _hide_loadout() -> void:
	if not NetworkManager.in_session():
		return
	state = State.LOBBY
	loadout_locked = false
	loadout_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _lock_loadout(number: int) -> void:
	_lock_number = number


@rpc("any_peer", "call_remote", "reliable")
func _loadout_ready(number: int) -> void:
	if not NetworkManager.is_host() or state != State.LOADOUT or number != _match_number:
		return
	if _unlocked.erase(multiplayer.get_remote_sender_id()):
		_load_when_locked()


@rpc("any_peer", "call_remote", "reliable")
func _arena_loaded(number: int) -> void:
	if NetworkManager.is_host() and number == _arena_number:
		_mark_loaded(multiplayer.get_remote_sender_id())


@rpc("authority", "call_remote", "reliable")
func _catch_up(seconds: float, spiders: Dictionary, props: PackedFloat32Array) -> void:
	if state == State.PLAYING:
		time_left = seconds
		match_caught_up.emit(spiders, props)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _receive_spider(life: int, position: Vector3, turn: Quaternion, air: int, aim: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and position.is_finite() and turn.is_finite() and turn.length() > 0.5 and aim.is_finite():
		spider_moved.emit(id, life, position, turn, air, aim)


@rpc("any_peer", "call_remote", "reliable")
func _request_fire(left: bool, aim: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and state == State.PLAYING and aim.is_finite():
		fire_requested.emit(id, left, aim)


@rpc("authority", "call_local", "reliable")
func _fire_rocket(rocket_id: int, shooter_id: int, start: Vector3, direction: Vector3, tube: int, weapon: int) -> void:
	rocket_fired.emit(rocket_id, shooter_id, start, direction, tube, weapon)


@rpc("any_peer", "call_remote", "reliable")
func _request_web(aim: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and state == State.PLAYING and aim.is_finite():
		web_requested.emit(id, aim)


@rpc("any_peer", "call_remote", "reliable")
func _request_hook(life: int, on: bool, at: Vector3, kind: int, index: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and state == State.PLAYING and at.is_finite():
		_show_hook.rpc(id, life, on, at, kind, index)


@rpc("authority", "call_local", "reliable")
func _show_hook(id: int, life: int, on: bool, at: Vector3, kind: int, index: int) -> void:
	hook_changed.emit(id, life, on, at, kind, index)


@rpc("any_peer", "call_remote", "reliable")
func _request_dash(direction: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and state == State.PLAYING and direction.is_finite() and direction.length() > 0.5:
		_show_dash.rpc(id, direction.normalized())


@rpc("authority", "call_local", "reliable")
func _show_dash(id: int, direction: Vector3) -> void:
	spider_dashed.emit(id, direction)


@rpc("authority", "call_local", "reliable")
func _land_web(rocket_id: int, position: Vector3, normal: Vector3, victim_id: int) -> void:
	if state == State.PLAYING:
		web_landed.emit(rocket_id, position, normal, victim_id)


@rpc("any_peer", "call_remote", "reliable")
func _request_reload() -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and state == State.PLAYING:
		reload_requested.emit(id)


@rpc("authority", "call_local", "reliable")
func _start_reload(id: int) -> void:
	reload_started.emit(id)


@rpc("any_peer", "call_remote", "reliable")
func _request_free() -> void:
	var id := multiplayer.get_remote_sender_id()
	if NetworkManager.is_host() and NetworkManager.players.has(id) and state == State.PLAYING:
		_free_spider.rpc(id)


@rpc("authority", "call_local", "reliable")
func _free_spider(id: int) -> void:
	spider_freed.emit(id)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _receive_snapshot(spiders: PackedFloat32Array, props: PackedFloat32Array) -> void:
	if state == State.PLAYING:
		snapshot_received.emit(spiders, props)


@rpc("authority", "call_local", "reliable")
func _explode_rocket(rocket_id: int, position: Vector3, weapon: int) -> void:
	if state == State.PLAYING:
		rocket_exploded.emit(rocket_id, position, weapon)


@rpc("authority", "call_local", "reliable")
func _load_arena(number: int) -> void:
	if not NetworkManager.in_session():
		return
	_arena_number = number
	state = State.LOADING
	winner_id = 0
	SceneTransition.change_scene(ARENA_SCENE)


@rpc("authority", "call_local", "reliable")
func _begin_match(seconds: float) -> void:
	if not NetworkManager.in_session():
		return
	state = State.PLAYING
	time_left = seconds
	match_began.emit()


@rpc("authority", "call_local", "reliable")
func _show_hit(attacker_id: int, victim_id: int, life: int, points: int, streak: int, ended_streak: int) -> void:
	spider_hit.emit(attacker_id, victim_id, life)
	hit_scored.emit(attacker_id, victim_id, points, streak, ended_streak)


@rpc("authority", "call_local", "reliable")
func _respawn_spider(id: int) -> void:
	spider_respawned.emit(id)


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

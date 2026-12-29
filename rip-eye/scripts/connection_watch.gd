extends Node

const PING_INTERVAL := 0.5
const SILENCE_LIMIT := 6.0
const LOADING_LIMIT := 60.0
const LONGEST_FRAME := 0.25

var _silence: Dictionary[int, float] = {}
var _loading_time: Dictionary[int, float] = {}
var _ping_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if not NetworkManager.in_session():
		_silence.clear()
		_loading_time.clear()
		return
	var watched := _watched()
	_ping_left -= delta
	if _ping_left <= 0.0:
		_ping_left = PING_INTERVAL
		for id in watched:
			_ping.rpc_id(id)
	for id: int in _silence.keys():
		if not watched.has(id):
			_silence.erase(id)
			_loading_time.erase(id)
	for id in watched:
		var step := minf(delta, LONGEST_FRAME)
		var loading := _is_loading(id)
		_silence[id] = 0.0 if loading else _silence.get(id, 0.0) + step
		_loading_time[id] = _loading_time.get(id, 0.0) + step if loading else 0.0
		if _silence[id] > SILENCE_LIMIT or _loading_time[id] > LOADING_LIMIT:
			if NetworkManager.is_host():
				NetworkManager.drop_player(id)
			else:
				NetworkManager.lose_host()
				return


func _watched() -> Array[int]:
	if not NetworkManager.is_host():
		return [1]
	var ids: Array[int] = []
	for info: PlayerInfo in NetworkManager.players.values():
		if info.id != 1 and not info.is_bot():
			ids.append(info.id)
	return ids


func _is_loading(id: int) -> bool:
	return GameManager.is_loading(id) if NetworkManager.is_host() else GameManager.state == GameManager.State.LOADING


@rpc("any_peer", "call_remote", "unreliable")
func _ping() -> void:
	var id := multiplayer.get_remote_sender_id()
	_silence[id] = 0.0
	_loading_time[id] = 0.0

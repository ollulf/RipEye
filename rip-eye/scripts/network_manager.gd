extends Node

signal players_changed
signal joined
signal join_failed(reason: String)
signal session_ended(reason: String)

const PORT := 24565
const MAX_PLAYERS := 8
const NAME_MAX := 16
const DEFAULT_NAME := "Player"
const CONNECT_TIMEOUT := 8.0
const REJECT_GRACE := 1.0
const PROTOCOL_VERSION := 2

var players: Dictionary[int, PlayerInfo] = {}

var _attempt := 0
var _connecting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func in_session() -> bool:
	return players.has(my_id())


func is_host() -> bool:
	return in_session() and multiplayer.is_server()


func my_id() -> int:
	return multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0


func host(player_name: String) -> void:
	_reset()
	var peer := _create_host_peer()
	if peer == null:
		join_failed.emit("Could not host. Is port %d already in use?" % PORT)
		return
	multiplayer.multiplayer_peer = peer
	players[1] = PlayerInfo.create(1, clean_name(player_name), 0)
	joined.emit()
	players_changed.emit()


func join(address: String, player_name: String) -> void:
	_reset()
	var peer := _create_client_peer(address.strip_edges())
	if peer == null:
		join_failed.emit("That address does not work")
		return
	Settings.player_name = clean_name(player_name)
	_connecting = true
	multiplayer.multiplayer_peer = peer
	var attempt := _attempt
	await get_tree().create_timer(CONNECT_TIMEOUT).timeout
	if attempt == _attempt and _connecting:
		_fail("No answer from the host")


func cancel_join() -> void:
	if _connecting:
		_reset()


func leave() -> void:
	_reset()


func local_addresses() -> Array[String]:
	var result: Array[String] = []
	for address in IP.get_local_addresses():
		if address.count(".") != 3:
			continue
		var second := int(address.get_slice(".", 1))
		if address.begins_with("192.168.") or address.begins_with("10.") or (address.begins_with("172.") and second >= 16 and second <= 31):
			result.append(address)
	return result


func sync_players() -> void:
	var data := []
	for info: PlayerInfo in players.values():
		data.append(info.to_array())
	_receive_players.rpc(data)
	players_changed.emit()


static func clean_name(text: String) -> String:
	var cleaned := text.strip_escapes().strip_edges().left(NAME_MAX)
	return cleaned if cleaned != "" else DEFAULT_NAME


func _create_host_peer() -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	return peer if peer.create_server(PORT, MAX_PLAYERS) == OK else null


func _create_client_peer(address: String) -> MultiplayerPeer:
	if address == "":
		return null
	var peer := ENetMultiplayerPeer.new()
	return peer if peer.create_client(address, PORT) == OK else null


func _reset() -> void:
	_attempt += 1
	_connecting = false
	players.clear()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _fail(reason: String) -> void:
	_reset()
	join_failed.emit(reason)


func _free_slot() -> int:
	var used := players.values().map(func(info: PlayerInfo) -> int: return info.slot)
	for slot in MAX_PLAYERS:
		if not used.has(slot):
			return slot
	return 0


func _on_connected_to_server() -> void:
	_register.rpc_id(1, Settings.player_name, PROTOCOL_VERSION)


func _on_connection_failed() -> void:
	_fail("Could not connect to the host")


func _on_server_disconnected() -> void:
	if _connecting:
		_fail("The host closed the connection")
		return
	_reset()
	session_ended.emit("The host left the game")


func _on_peer_disconnected(id: int) -> void:
	if not multiplayer.is_server() or not players.has(id):
		return
	players.erase(id)
	sync_players()


@rpc("any_peer", "call_remote", "reliable")
func _register(player_name: String, version: int) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		return
	var reason := ""
	if version != PROTOCOL_VERSION:
		reason = "You and the host have different game versions"
	elif players.size() >= MAX_PLAYERS:
		reason = "The game is full"
	elif GameManager.state != GameManager.State.LOBBY:
		reason = "The match is already running"
	if reason != "":
		_reject.rpc_id(id, reason)
		_drop_later(id)
		return
	players[id] = PlayerInfo.create(id, clean_name(player_name), _free_slot())
	sync_players()


func _drop_later(id: int) -> void:
	var attempt := _attempt
	await get_tree().create_timer(REJECT_GRACE).timeout
	if attempt == _attempt and multiplayer.get_peers().has(id) and not players.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)


@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void:
	_fail.call_deferred(reason)


@rpc("authority", "call_remote", "reliable")
func _receive_players(data: Array) -> void:
	players.clear()
	for entry: Array in data:
		var info := PlayerInfo.from_array(entry)
		players[info.id] = info
	if not in_session():
		return
	if _connecting:
		_connecting = false
		joined.emit()
	players_changed.emit()

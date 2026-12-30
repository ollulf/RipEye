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
const OLDEST_VERSION := 100
const ENET_ATTEMPTS := 32
const ENET_TIMEOUT_MSEC := 75000
const BOT_NAMES := ["Webster", "Fluffy", "Itsy", "Bitsy", "Tickles", "Fang", "Silky", "Boris"]

var port := PORT
var players: Dictionary[int, PlayerInfo] = {}
var map := 0
var version: String = ProjectSettings.get_setting("application/config/version")

var _attempt := 0
var _connecting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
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
		join_failed.emit("Could not host. Is port %d already in use?" % port)
		return
	multiplayer.multiplayer_peer = peer
	players[1] = PlayerInfo.create(1, clean_name(player_name), 0)
	players[1].ability = Settings.ability as PlayerInfo.Ability
	players[1].weapon = Settings.weapon
	players[1].colors = Settings.colors
	map = Settings.map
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


func drop_player(id: int) -> void:
	if not is_host() or not players.has(id):
		return
	(multiplayer as SceneMultiplayer).disconnect_peer(id)
	_on_peer_disconnected(id)


func lose_host() -> void:
	_reset()
	session_ended.emit("Lost the connection to the host")


func choose_ability(ability: PlayerInfo.Ability) -> void:
	if GameManager.is_choice_locked():
		return
	Settings.ability = ability
	Settings.save_settings()
	if is_host():
		_set_ability(1, ability)
	elif in_session():
		_request_ability.rpc_id(1, ability)


func choose_weapon(weapon: int) -> void:
	if GameManager.is_choice_locked():
		return
	Settings.weapon = weapon
	Settings.save_settings()
	if is_host():
		_set_weapon(1, weapon)
	elif in_session():
		_request_weapon.rpc_id(1, weapon)


func choose_colors(colors: PackedInt32Array) -> void:
	if not SpiderColors.is_valid(colors):
		return
	Settings.colors = colors
	Settings.save_settings()
	if is_host():
		_set_colors(1, colors)
	elif in_session():
		_request_colors.rpc_id(1, colors)


func choose_map(index: int) -> void:
	if not is_host() or GameManager.state != GameManager.State.LOBBY or index < 0 or index >= Level.MAPS.size():
		return
	map = index
	Settings.map = index
	Settings.save_settings()
	sync_players()


func can_add_bot() -> bool:
	return is_host() and GameManager.state == GameManager.State.LOBBY and players.size() < MAX_PLAYERS


func add_bot() -> void:
	if not can_add_bot():
		return
	var id := -1
	while players.has(id):
		id -= 1
	players[id] = PlayerInfo.create(id, _free_bot_name(), _free_slot())
	players[id].ability = PlayerInfo.Ability.values().pick_random()
	players[id].weapon = randi() % Weapon.LIST.size()
	players[id].level = Settings.bot_level as PlayerInfo.Level
	players[id].colors = _free_colors(id)
	sync_players()


func swap_bot_loadout(id: int) -> bool:
	if not is_host() or not GameManager.is_waiting(id) or not players[id].is_bot():
		return false
	var info := players[id]
	var ability := info.ability
	var weapon := info.weapon
	while info.ability == ability and info.weapon == weapon:
		info.ability = PlayerInfo.Ability.values().pick_random()
		info.weapon = randi() % Weapon.LIST.size()
	sync_players()
	return true


func remove_bot(id: int) -> void:
	if not is_host() or GameManager.state != GameManager.State.LOBBY or not players.has(id) or not players[id].is_bot():
		return
	players.erase(id)
	sync_players()


func choose_bot_level(level: int) -> void:
	if not is_host() or GameManager.state != GameManager.State.LOBBY or not PlayerInfo.Level.values().has(level):
		return
	Settings.bot_level = level
	Settings.save_settings()
	for info: PlayerInfo in players.values():
		if info.is_bot():
			info.level = level as PlayerInfo.Level
	sync_players()


func change_bot_level(id: int) -> void:
	if not is_host() or GameManager.state != GameManager.State.LOBBY or not players.has(id) or not players[id].is_bot():
		return
	players[id].level = (players[id].level + 1) % PlayerInfo.Level.size() as PlayerInfo.Level
	sync_players()


func local_addresses() -> Array[String]:
	var result: Array[String] = []
	for address in IP.get_local_addresses():
		if address.count(".") != 3:
			continue
		var second := int(address.get_slice(".", 1))
		if address.begins_with("192.168.") or address.begins_with("10.") or (address.begins_with("172.") and second >= 16 and second <= 31):
			result.append(address)
	return result


func tailscale_address() -> String:
	for address in IP.get_local_addresses():
		var second := int(address.get_slice(".", 1))
		if address.count(".") == 3 and address.begins_with("100.") and second >= 64 and second <= 127:
			return address
	return ""


func sync_players() -> void:
	var data := []
	for info: PlayerInfo in players.values():
		data.append(info.to_array())
	_receive_players.rpc(data, map)
	players_changed.emit()


static func clean_name(text: String) -> String:
	var cleaned := text.strip_escapes().strip_edges().left(NAME_MAX)
	return cleaned if cleaned != "" else DEFAULT_NAME


static func _version_number(text: String) -> int:
	var number := 0
	for i in 3:
		number = number * 100 + int(text.get_slice(".", i))
	return number


static func _version_text(number: int) -> String:
	if number < OLDEST_VERSION:
		return "an older one"
	return "%d.%d.%d" % [number / 10000, number / 100 % 100, number % 100]


func _create_host_peer() -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	return peer if peer.create_server(port, MAX_PLAYERS) == OK else null


func _create_client_peer(address: String) -> MultiplayerPeer:
	if address == "":
		return null
	var peer := ENetMultiplayerPeer.new()
	return peer if peer.create_client(address, port) == OK else null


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


func _set_ability(id: int, ability: int) -> void:
	if not _can_choose(id) or not PlayerInfo.Ability.values().has(ability):
		return
	players[id].ability = ability as PlayerInfo.Ability
	sync_players()


func _set_weapon(id: int, weapon: int) -> void:
	if not _can_choose(id) or not Weapon.is_valid(weapon):
		return
	players[id].weapon = weapon
	sync_players()


func _can_choose(id: int) -> bool:
	return players.has(id) and (GameManager.state in [GameManager.State.LOBBY, GameManager.State.LOADOUT] or GameManager.is_waiting(id))


func _set_colors(id: int, colors: PackedInt32Array) -> void:
	if GameManager.state != GameManager.State.LOBBY or not players.has(id) or not SpiderColors.is_valid(colors):
		return
	players[id].colors = colors
	_recolor_bots(id)
	sync_players()


func _recolor_bots(id: int) -> void:
	for info: PlayerInfo in players.values():
		if info.is_bot() and info.colors[SpiderColors.Part.FUR] == players[id].colors[SpiderColors.Part.FUR]:
			info.colors = _free_colors(info.id)


func _free_colors(id: int) -> PackedInt32Array:
	var others := players.values().filter(func(info: PlayerInfo) -> bool: return info.id != id)
	return SpiderColors.free_scheme(others.map(func(info: PlayerInfo) -> PackedInt32Array: return info.colors))


func _free_bot_name() -> String:
	var used := players.values().map(func(info: PlayerInfo) -> String: return info.name)
	var free := BOT_NAMES.filter(func(bot_name: String) -> bool: return not used.has(bot_name))
	return free.pick_random() if not free.is_empty() else "Bot"


func _last_bot() -> int:
	var ids := players.keys().filter(func(id: int) -> bool: return players[id].is_bot())
	return ids.back() if not ids.is_empty() else 0


func _on_connected_to_server() -> void:
	_register.rpc_id(1, Settings.player_name, _version_number(version), Settings.colors)


func _on_connection_failed() -> void:
	_fail("Could not connect to the host")


func _on_server_disconnected() -> void:
	if _connecting:
		_fail("The host closed the connection")
		return
	_reset()
	session_ended.emit("The host left the game")


func _on_peer_connected(id: int) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer and (id == 1 or multiplayer.is_server()):
		peer.get_peer(id).set_timeout(ENET_ATTEMPTS, ENET_TIMEOUT_MSEC, ENET_TIMEOUT_MSEC)


func _on_peer_disconnected(id: int) -> void:
	if not multiplayer.is_server() or not players.has(id):
		return
	players.erase(id)
	sync_players()


@rpc("any_peer", "call_remote", "reliable")
func _register(player_name: String, number: int, colors := PackedInt32Array()) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		return
	var reason := ""
	if number != _version_number(version):
		reason = "The host has version %s, you have %s. Everyone needs the same version." % [version, _version_text(number)]
	elif players.size() >= MAX_PLAYERS and _last_bot() == 0:
		reason = "The game is full"
	elif not GameManager.can_join():
		reason = "The match is already running"
	if reason != "":
		_reject.rpc_id(id, reason)
		_drop_later(id)
		return
	if players.size() >= MAX_PLAYERS:
		players.erase(_last_bot())
	players[id] = PlayerInfo.create(id, clean_name(player_name), _free_slot())
	if SpiderColors.is_valid(colors):
		players[id].colors = colors
	_recolor_bots(id)
	sync_players()
	GameManager.welcome(id)


@rpc("any_peer", "call_remote", "reliable")
func _request_ability(ability: int) -> void:
	if is_host():
		_set_ability(multiplayer.get_remote_sender_id(), ability)


@rpc("any_peer", "call_remote", "reliable")
func _request_weapon(weapon: int) -> void:
	if is_host():
		_set_weapon(multiplayer.get_remote_sender_id(), weapon)


@rpc("any_peer", "call_remote", "reliable")
func _request_colors(colors: PackedInt32Array) -> void:
	if is_host():
		_set_colors(multiplayer.get_remote_sender_id(), colors)


func _drop_later(id: int) -> void:
	var attempt := _attempt
	await get_tree().create_timer(REJECT_GRACE).timeout
	if attempt == _attempt and multiplayer.get_peers().has(id) and not players.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)


@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void:
	_fail.call_deferred(reason)


@rpc("authority", "call_remote", "reliable")
func _receive_players(data: Array, new_map: int) -> void:
	map = clampi(new_map, 0, Level.MAPS.size() - 1)
	players.clear()
	for entry: Array in data:
		var info := PlayerInfo.from_array(entry)
		players[info.id] = info
	if not in_session():
		return
	if _connecting:
		_connecting = false
		_request_ability.rpc_id(1, Settings.ability)
		_request_weapon.rpc_id(1, Settings.weapon)
		joined.emit()
	players_changed.emit()

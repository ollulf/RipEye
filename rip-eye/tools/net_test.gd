extends Node

const TIME_LIMIT := 50.0

var _role := "join"
var _bot_name := "Bot"
var _expected := 2
var _rounds := 0
var _shots := 0
var _next_log := 0.0
var _elapsed := 0.0
var _leave_after := -1.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			_role = "host"
			GameManager.score_to_win = 2
		elif arg.begins_with("--name="):
			_bot_name = arg.get_slice("=", 1)
		elif arg.begins_with("--leave-after="):
			_leave_after = float(arg.get_slice("=", 1))
		elif arg.begins_with("--players="):
			_expected = int(arg.get_slice("=", 1))
	GameManager.match_began.connect(func() -> void: _log("match began"))
	GameManager.match_finished.connect(_on_match_finished)
	GameManager.spider_hit.connect(func(attacker: int, victim: int, _life: int) -> void: _log("%s hit %s" % [NetworkManager.players[attacker].name, NetworkManager.players[victim].name]))
	NetworkManager.joined.connect(func() -> void: _log("joined"))
	NetworkManager.join_failed.connect(_on_failed)
	NetworkManager.session_ended.connect(_on_failed)
	_start.call_deferred()


func _start() -> void:
	var tree := get_tree()
	tree.current_scene = null
	if _role == "host":
		NetworkManager.host(_bot_name)
	else:
		NetworkManager.join("127.0.0.1", _bot_name)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed > TIME_LIMIT:
		_log("RESULT timeout")
		get_tree().quit(1)
		return
	if _rounds > 0:
		if GameManager.state == GameManager.State.LOBBY and not SceneTransition.is_running():
			_log("RESULT ok, back in %s" % get_tree().current_scene.name)
			_rounds = -1
			await get_tree().create_timer(1.0 if _role == "join" else 2.0).timeout
			get_tree().quit()
		return
	if _rounds == 0 and _role == "host" and NetworkManager.players.size() >= _expected and not SceneTransition.is_running():
		GameManager.start_match()
	if GameManager.state == GameManager.State.PLAYING:
		if _leave_after >= 0.0:
			_leave_after -= delta
			if _leave_after < 0.0:
				_leave()
				return
		_drive()


func _drive() -> void:
	var spiders := get_tree().root.find_children("*", "Spider", true, false)
	var me: Spider
	var target: Spider
	for spider: Spider in spiders:
		if spider.is_local:
			me = spider
	if me == null:
		return
	for spider: Spider in spiders:
		if spider != me and (target == null or me.position.distance_to(spider.position) < me.position.distance_to(target.position)):
			target = spider
	if target == null:
		return
	var offset := target.position - me.position
	if _elapsed > _next_log:
		_next_log = _elapsed + 5.0
		_log("at %s, nearest %.0f m, speed %.0f, shots %d" % [me.position.round(), offset.length(), me.linear_velocity.length(), _shots])
	me.yaw = atan2(-offset.x, -offset.z) + randf_range(-0.04, 0.04)
	Input.action_press("move_up", 1.0 if offset.length() > 25.0 else 0.2)
	Input.action_press("jump")
	if offset.length() < 90.0 and randf() < 0.08:
		_shots += 1
		GameManager.request_fire(randf() < 0.5)


func _on_match_finished(winner_id: int) -> void:
	_rounds += 1
	var scores := NetworkManager.players.values().map(func(info: PlayerInfo) -> String: return "%s=%d" % [info.name, info.score])
	_log("finished, shots %d, winner %s, scores %s" % [_shots, NetworkManager.players[winner_id].name, ", ".join(scores)])


func _on_failed(reason: String) -> void:
	if _rounds >= 0:
		_log("RESULT failed: " + reason)
		get_tree().quit(1)


func _log(text: String) -> void:
	print("[%s] %s" % [_bot_name, text])


func _leave() -> void:
	_log("RESULT left on purpose")
	_rounds = -1
	GameManager.leave_session()
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()

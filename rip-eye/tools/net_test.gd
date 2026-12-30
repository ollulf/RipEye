extends Node

const EXTRA_TIME := 65.0
const CROWN_STEPS := [[0, 1, 1, 0], [2, 0, 2, 2], [0, 2, 2, 0], [1, 0, 2, 0], [2, 1, 1, -1], [1, 2, 1, -1], [2, 0, 1, 2]]

var _role := "join"
var _bot_name := "Bot"
var _address := "127.0.0.1"
var _expected := 2
var _bots := 0
var _bot_shots := 0
var _bot_hits := 0
var _rounds := 0
var _shots := 0
var _rockets := 0
var _webs := 0
var _freed := 0
var _hooks := 0
var _dashes := 0
var _hook_top_speed := 0.0
var _next_log := 0.0
var _died_at := -1.0
var _swapped := false
var _hooked_shots := 0
var _elapsed := 0.0
var _leave_after := -1.0
var _load_delay := 0.0
var _began_at := 0.0
var _cancel_after := -1.0
var _leave_loadout := -1.0
var _late_choice := false
var _crown_test := false
var _double_points := 0


func _ready() -> void:
	GameManager.loadout_time = 1.0
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			_role = "host"
			GameManager.match_time = 25.0
		elif arg.begins_with("--address="):
			_address = arg.get_slice("=", 1)
		elif arg.begins_with("--version="):
			NetworkManager.version = arg.get_slice("=", 1)
		elif arg.begins_with("--port="):
			NetworkManager.port = int(arg.get_slice("=", 1))
		elif arg.begins_with("--name="):
			_bot_name = arg.get_slice("=", 1)
		elif arg.begins_with("--load-delay="):
			_load_delay = float(arg.get_slice("=", 1))
		elif arg.begins_with("--loadout="):
			GameManager.loadout_time = float(arg.get_slice("=", 1))
		elif arg.begins_with("--cancel-after="):
			_cancel_after = float(arg.get_slice("=", 1))
		elif arg.begins_with("--leave-loadout="):
			_leave_loadout = float(arg.get_slice("=", 1))
		elif arg == "--crown":
			_crown_test = true
		elif arg == "--late-choice":
			_late_choice = true
		elif arg.begins_with("--leave-after="):
			_leave_after = float(arg.get_slice("=", 1))
		elif arg == "--hook":
			Settings.ability = PlayerInfo.Ability.HOOK
		elif arg.begins_with("--weapon="):
			Settings.weapon = int(arg.get_slice("=", 1))
		elif arg.begins_with("--map="):
			Settings.map = int(arg.get_slice("=", 1))
		elif arg.begins_with("--colors="):
			Settings.colors = PackedInt32Array(Array(arg.get_slice("=", 1).split(",")).map(func(part: String) -> int: return int(part)))
		elif arg == "--thrusters":
			Settings.ability = PlayerInfo.Ability.THRUSTERS
		elif arg.begins_with("--bots="):
			_bots = int(arg.get_slice("=", 1))
		elif arg.begins_with("--level="):
			Settings.bot_level = int(arg.get_slice("=", 1))
		elif arg.begins_with("--time="):
			GameManager.match_time = float(arg.get_slice("=", 1))
		elif arg.begins_with("--players="):
			_expected = int(arg.get_slice("=", 1))
	GameManager.loadout_changed.connect(_on_loadout_changed)
	GameManager.match_began.connect(_on_match_began)
	GameManager.match_finished.connect(_on_match_finished)
	GameManager.match_caught_up.connect(func(_spiders: Dictionary, _props: PackedFloat32Array) -> void: _log_launchers.call_deferred("caught up"))
	GameManager.spider_respawned.connect(func(id: int) -> void: _log_launchers.call_deferred("%s respawned" % NetworkManager.players[id].name))
	GameManager.spider_hit.connect(func(attacker: int, victim: int, _life: int) -> void: _log("%s hit %s" % [NetworkManager.players[attacker].name, NetworkManager.players[victim].name]))
	GameManager.hit_scored.connect(_on_hit_scored)
	NetworkManager.joined.connect(func() -> void: _log("joined"))
	NetworkManager.join_failed.connect(_on_failed)
	NetworkManager.session_ended.connect(_on_failed)
	GameManager.web_landed.connect(func(_id: int, _at: Vector3, _normal: Vector3, victim: int) -> void: _webs += int(victim != 0))
	GameManager.spider_freed.connect(func(_id: int) -> void: _freed += 1)
	GameManager.rocket_fired.connect(func(_id: int, _by: int, _start: Vector3, _dir: Vector3, tube: int, _weapon: int) -> void: _rockets += int(tube >= 0))
	GameManager.rocket_fired.connect(func(_id: int, by: int, _start: Vector3, _dir: Vector3, _tube: int, _weapon: int) -> void: _bot_shots += int(by < 0))
	GameManager.spider_hit.connect(func(by: int, _victim: int, _life: int) -> void: _bot_hits += int(by < 0))
	GameManager.hook_changed.connect(func(_id: int, _life: int, on: bool, _at: Vector3, _kind: int, _index: int) -> void: _hooks += int(on))
	GameManager.rocket_fired.connect(_on_rocket_fired)
	GameManager.spider_dashed.connect(func(_id: int, _direction: Vector3) -> void: _dashes += 1)
	_start.call_deferred()


func _start() -> void:
	var tree := get_tree()
	tree.current_scene = null
	if _role == "host":
		NetworkManager.host(_bot_name)
		for i in _bots:
			NetworkManager.add_bot()
	else:
		NetworkManager.join(_address, _bot_name)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed > GameManager.match_time + EXTRA_TIME:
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
	if _rounds == 0 and _role == "host" and NetworkManager.players.size() >= _expected + _bots and not SceneTransition.is_running():
		GameManager.start_match()
	if GameManager.state == GameManager.State.LOADOUT:
		_drive_loadout(delta)
	if GameManager.state == GameManager.State.LOADING and _load_delay > 0.0:
		OS.delay_msec(int(_load_delay * 1000.0))
		_load_delay = 0.0
	if GameManager.state == GameManager.State.PLAYING:
		if _leave_after >= 0.0:
			_leave_after -= delta
			if _leave_after < 0.0:
				_leave()
				return
		if not _crown_test:
			_drive()


func _drive_loadout(delta: float) -> void:
	if _cancel_after >= 0.0:
		_cancel_after -= delta
		if _cancel_after < 0.0:
			GameManager.cancel_loadout()
			return
	if _leave_loadout >= 0.0:
		_leave_loadout -= delta
		if _leave_loadout < 0.0:
			_leave()
			return
	if _late_choice and GameManager.loadout_left < 0.15 and not GameManager.loadout_locked:
		_late_choice = false
		NetworkManager.choose_ability((Settings.ability + 1) % PlayerInfo.Ability.size() as PlayerInfo.Ability)
		NetworkManager.choose_weapon((Settings.weapon + 1) % Weapon.LIST.size())
		_log("late choice %s, %s with %.3f s left" % [PlayerInfo.ABILITY_NAMES[Settings.ability], Weapon.of(Settings.weapon).name, GameManager.loadout_left])


func _on_loadout_changed() -> void:
	if GameManager.state == GameManager.State.LOADOUT:
		_log("loadout %s, %.1f s left, %d players" % ["locked" if GameManager.loadout_locked else "open", GameManager.loadout_left, NetworkManager.players.size()])
	else:
		_log("loadout cancelled, %d players" % NetworkManager.players.size())


func _drive() -> void:
	var spiders := get_tree().root.find_children("*", "Spider", true, false)
	var me: Spider
	var target: Spider
	for spider: Spider in spiders:
		if spider.is_local:
			me = spider
	if me == null:
		return
	if me.dead:
		if _died_at < 0.0:
			_died_at = _elapsed
			_swapped = false
		elif not _swapped and _elapsed - _died_at > 2.0:
			_swapped = true
			NetworkManager.choose_ability((me.ability + 1) % PlayerInfo.Ability.size() as PlayerInfo.Ability)
			NetworkManager.choose_weapon((me.weapon.kind + 1) % Weapon.LIST.size())
		return
	if _died_at >= 0.0:
		_log("respawned after %.1f s with %s" % [_elapsed - _died_at, PlayerInfo.ABILITY_NAMES[me.ability]])
		_died_at = -1.0
	for spider: Spider in spiders:
		if spider != me and not spider.dead and (target == null or me.position.distance_to(spider.position) < me.position.distance_to(target.position)):
			target = spider
	if target == null:
		return
	var offset := target.position - me.position
	if _elapsed > _next_log:
		_next_log = _elapsed + 5.0
		_log("at %s, nearest %.0f m, speed %.0f, shots %d, clock %.1f" % [me.position.round(), offset.length(), me.velocity.length(), _shots, GameManager.time_left])
	me.face((offset + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * offset.length() * 0.03).normalized())
	Input.action_press("move_up", 1.0 if offset.length() > 25.0 else 0.2)
	if randf() < 0.02:
		me.jump()
	if me.stuck and randf() < 0.1:
		me.jump()
	if me.grapple.is_pulling():
		_hook_top_speed = maxf(_hook_top_speed, me.velocity.length())
	if me.ability == PlayerInfo.Ability.HOOK and randf() < 0.02:
		me.fire_hook(target.global_position + Vector3.UP * randf_range(0.0, 6.0))
	if me.ability == PlayerInfo.Ability.THRUSTERS and randf() < 0.03:
		me.dash(me.dash_direction([Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(0.7, -0.7)].pick_random()))
	if offset.length() < 70.0 and randf() < 0.05:
		GameManager.request_web(target.global_position)
	if offset.length() < 90.0 and randf() < 0.08:
		_shots += 1
		GameManager.request_fire(randf() < 0.5, me.aim_point())


func _on_rocket_fired(_id: int, by: int, _from: Vector3, _dir: Vector3, tube: int, _weapon: int) -> void:
	if tube == Spider.NO_TUBE:
		return
	for spider: Spider in get_tree().root.find_children("*", "Spider", true, false):
		if spider.player_id == by and spider.grapple.is_busy():
			_hooked_shots += 1


func _on_match_began() -> void:
	_began_at = _elapsed
	_log("match began")
	var looks := []
	for spider: Spider in get_tree().root.find_children("*", "Spider", true, false):
		var fur: ShaderMaterial = spider.get_node("Pivot/Body/Legs/Fur").material_override
		var main: Color = fur.get_shader_parameter(&"main_color")
		var info := NetworkManager.players[spider.player_id]
		looks.append("%s %s fur %s" % [info.name, info.colors, main.to_html(false)])
	looks.sort()
	_log("colors seen: %s" % " | ".join(looks))
	_log_launchers("match began")
	if _crown_test and _role == "host":
		_play_crown_steps()


func _spider_of(id: int) -> Spider:
	for spider: Spider in get_tree().root.find_children("*", "Spider", true, false):
		if spider.player_id == id:
			return spider
	return null


func _crown_seen() -> String:
	var seen := []
	for spider: Spider in get_tree().root.find_children("*", "Spider", true, false):
		var crown := spider.get_node_or_null("Pivot/Body/Crown")
		if crown and crown.visible != (spider.player_id == GameManager.crown_id() and not spider.dead):
			seen.append("WRONG")
		if crown and crown.visible:
			seen.append(NetworkManager.players[spider.player_id].name)
	return ", ".join(seen) if seen else "nobody"


func _on_hit_scored(attacker: int, victim: int, points: int, streak: int, ended_streak: int) -> void:
	_double_points += int(points == GameManager.CROWN_POINTS)
	await get_tree().process_frame
	var scores := NetworkManager.players.values().map(func(info: PlayerInfo) -> String: return "%s=%d" % [info.name, info.score])
	if NetworkManager.players.has(attacker) and NetworkManager.players.has(victim):
		_log("scored: %s on %s +%d, streak %d, ended %d, crown on %s, %s" % [NetworkManager.players[attacker].name, NetworkManager.players[victim].name, points, streak, ended_streak, _crown_seen(), " ".join(scores)])


func _play_crown_steps() -> void:
	var ids := NetworkManager.players.keys()
	for i in CROWN_STEPS.size():
		var step: Array = CROWN_STEPS[i]
		var victim := _spider_of(ids[step[1]])
		if i == CROWN_STEPS.size() - 1:
			GameManager.time_left = 0.0
			await get_tree().create_timer(1.0).timeout
			if not GameManager.is_overtime():
				_on_failed("no overtime on a tie")
		while victim.dead or victim.is_safe():
			await get_tree().process_frame
		var before := NetworkManager.players[ids[step[0]]].score
		GameManager.score_hit(ids[step[0]], ids[step[1]], victim.life + 1, GameManager.points_for(ids[step[1]]))
		var crown: int = 0 if step[3] < 0 else ids[step[3]]
		if NetworkManager.players[ids[step[0]]].score - before != step[2] or GameManager.crown_id() != crown:
			_on_failed("crown step %d" % i)
		await get_tree().create_timer(0.5).timeout


func _log_launchers(title: String) -> void:
	var seen := []
	for spider: Spider in get_tree().root.find_children("*", "Spider", true, false):
		var tips := spider.get_node("Pivot/Body/Launcher/Pod/Tips").get_children()
		var shown := tips.filter(func(tip: Node3D) -> bool: return tip.visible).size()
		seen.append("%s %s %s %d/%d" % [NetworkManager.players[spider.player_id].name, PlayerInfo.ABILITY_NAMES[spider.ability], spider.weapon.name, shown, tips.size()])
	seen.sort()
	_log("launchers, %s: %s" % [title, " | ".join(seen)])


func _on_match_finished(winner_id: int) -> void:
	_log("match took %.1f s, clock at %.1f" % [_elapsed - _began_at, GameManager.time_left])
	_log("rockets fired while hooked %d" % _hooked_shots)
	_rounds += 1
	var scores := NetworkManager.players.values().map(func(info: PlayerInfo) -> String: return "%s=%d" % [info.name, info.score])
	_log("hits on the crown %d, crown on %s" % [_double_points, _crown_seen()])
	_log("dashes seen %d" % _dashes)
	_log("hooks seen %d, own pull top speed %.0f" % [_hooks, _hook_top_speed])
	_log("bots shot %d, hit %d" % [_bot_shots, _bot_hits])
	_log("finished, rockets %d, webs stuck %d, freed %d, winner %s, scores %s" % [_rockets, _webs, _freed, NetworkManager.players[winner_id].name, ", ".join(scores)])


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

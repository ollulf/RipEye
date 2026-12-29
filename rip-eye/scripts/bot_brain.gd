class_name BotBrain
extends Node

enum Mood { HUNT, STROLL, REST }

const HUNT_TIME_MIN := 7.0
const HUNT_TIME_MAX := 14.0
const CALM_TIME_MIN := 4.0
const CALM_TIME_MAX := 9.0
const REST_CHANCE := 0.35
const STROLL_SPEED := 0.5
const STROLL_REACHED := 15.0
const DISTURB_DISTANCE := 20.0
const THINK_TIME := 0.35
const VIEW_RANGE := 130.0
const FIRE_RANGE := 85.0
const WEB_RANGE := 45.0
const CHASE_DISTANCE := 38.0
const RETREAT_DISTANCE := 14.0
const SWITCH_BONUS := 12.0
const HIDDEN_PENALTY := 45.0
const REACTION_TIME := 1.0
const FIRE_PAUSE_MIN := 1.0
const FIRE_PAUSE_MAX := 2.4
const SALVO_GAP := 0.16
const SALVO_REST := 0.4
const SALVO_SPREAD := 1.2
const AIM_ERROR := 0.095
const AIM_ERROR_MIN := 1.4
const LEAD_SHARE := 0.6
const TURN_SPEED := 4.0
const WEB_CHANCE := 0.15
const HOOK_MIN_DISTANCE := 30.0
const HOOK_PAUSE_MIN := 5.0
const HOOK_PAUSE_MAX := 11.0
const HOOK_SPREAD := 9.0
const DASH_RANGE := 70.0
const DASH_PAUSE_MIN := 3.0
const DASH_PAUSE_MAX := 7.0
const JUMP_PAUSE_MIN := 2.0
const JUMP_PAUSE_MAX := 6.0
const STRUGGLE_PAUSE_MIN := 0.2
const STRUGGLE_PAUSE_MAX := 0.45
const BLOCKED_TIME := 1.2
const BLOCKED_DISTANCE := 3.0
const DETOUR_TIME := 1.4
const DETOUR_ANGLE_MIN := 0.9
const DETOUR_ANGLE_MAX := 1.9

var _mood := Mood.HUNT
var _mood_left := 0.0
var _stroll_goal := Vector3.ZERO
var _spider: Spider
var _rivals: Dictionary[int, Spider]
var _target: Spider
var _sees_target := false
var _seen_for := 0.0
var _think_left := 0.0
var _fire_left := 0.0
var _salvo_left := 0
var _salvo_gap := 0.0
var _jump_left := 0.0
var _hook_left := randf_range(1.0, HOOK_PAUSE_MAX)
var _struggle_left := 0.0
var _dash_left := randf_range(1.0, DASH_PAUSE_MAX)
var _blocked_left := BLOCKED_TIME
var _blocked_from := Vector3.ZERO
var _detour_left := 0.0
var _detour_angle := 0.0
var _side := 1.0
var _aim_error := Vector3.ZERO


func setup(spider: Spider, rivals: Dictionary[int, Spider]) -> void:
	_spider = spider
	_rivals = rivals
	_think_left = randf_range(0.0, THINK_TIME)
	_jump_left = randf_range(JUMP_PAUSE_MIN, JUMP_PAUSE_MAX)
	_miss_again()
	if randf() < 0.5:
		_calm_down()
	else:
		_hunt()
	GameManager.rocket_exploded.connect(_on_rocket_exploded)


func _physics_process(delta: float) -> void:
	_spider.steering = Vector2.ZERO
	if GameManager.state != GameManager.State.PLAYING:
		return
	if _spider.dead:
		_target = null
		_salvo_left = 0
		return
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = THINK_TIME
		_think()
	if not is_instance_valid(_target) or _target.dead:
		_wait_for_rivals(delta)
		return
	_seen_for = _seen_for + delta if _sees_target else 0.0
	_change_mood(delta)
	if _mood == Mood.HUNT:
		_look(_aim_point(), delta)
	elif _mood == Mood.STROLL:
		_look(_stroll_goal, delta)
	if _spider.stuck:
		_struggle(delta)
	elif _mood == Mood.STROLL:
		_stroll(delta)
	elif _mood == Mood.HUNT:
		_move(delta)
	if _mood == Mood.HUNT:
		_attack(delta)


func _wait_for_rivals(delta: float) -> void:
	if _spider.stuck:
		_struggle(delta)
		return
	_look(_stroll_goal, delta)
	_stroll(delta)


func _hunt() -> void:
	_mood = Mood.HUNT
	_mood_left = randf_range(HUNT_TIME_MIN, HUNT_TIME_MAX)
	_seen_for = 0.0


func _calm_down() -> void:
	_salvo_left = 0
	_mood = Mood.REST if randf() < REST_CHANCE else Mood.STROLL
	_mood_left = randf_range(CALM_TIME_MIN, CALM_TIME_MAX)
	_pick_stroll_goal()


func _change_mood(delta: float) -> void:
	_mood_left -= delta
	if _mood == Mood.HUNT:
		if _mood_left <= 0.0:
			_calm_down()
		return
	var disturbed := _sees_target and _spider.global_position.distance_to(_target.global_position) < DISTURB_DISTANCE
	if _mood_left <= 0.0 or disturbed or _spider.stuck:
		_hunt()


func _pick_stroll_goal() -> void:
	if not _rivals.is_empty():
		_stroll_goal = _rivals.values().pick_random().spawn


func _stroll(delta: float) -> void:
	var offset := _stroll_goal - _spider.global_position
	if Vector2(offset.x, offset.z).length() < STROLL_REACHED:
		_pick_stroll_goal()
	_walk(offset.normalized(), STROLL_SPEED, delta)


func _on_rocket_exploded(_id: int, at: Vector3, _weapon: int) -> void:
	if _mood != Mood.HUNT and at.distance_to(_spider.global_position) < DISTURB_DISTANCE:
		_hunt()


func _think() -> void:
	var previous := _target if is_instance_valid(_target) else null
	_target = null
	_sees_target = false
	var best := INF
	for rival: Spider in _rivals.values():
		if rival == _spider or rival.dead:
			continue
		var visible := _can_see(rival)
		var cost := _spider.global_position.distance_to(rival.global_position)
		if not visible or rival.is_safe():
			cost += HIDDEN_PENALTY
		if rival == previous:
			cost -= SWITCH_BONUS
		if cost < best:
			best = cost
			_target = rival
			_sees_target = visible
	if _target != previous:
		_seen_for = 0.0
		_salvo_left = 0
	if randf() < 0.12:
		_side = -_side


func _can_see(rival: Spider) -> bool:
	if _spider.global_position.distance_to(rival.global_position) > VIEW_RANGE:
		return false
	var query := PhysicsRayQueryParameters3D.create(_spider.global_position, rival.global_position, Rocket.BLOCK_MASK)
	return _spider.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _look(at: Vector3, delta: float) -> void:
	var goal := at - _spider.global_position
	if goal.length() < 0.1:
		return
	var weight := 1.0 - exp(-TURN_SPEED * delta)
	var look := _spider.look_direction()
	if look.dot(goal.normalized()) > -0.99:
		look = look.slerp(goal.normalized(), weight)
	else:
		look = look.rotated(_spider.orientation.y, weight)
	_spider.face(look)
	_spider.aim = (at - _spider.launcher_position()).normalized()


func _aim_point(speed := _spider.weapon.speed) -> Vector3:
	var at := _target.global_position
	var flight := _spider.global_position.distance_to(at) / speed
	return at + _target.motion * flight * LEAD_SHARE + _aim_error


func _move(delta: float) -> void:
	var offset := _target.global_position - _spider.global_position
	var toward := offset.normalized()
	var across := _spider.orientation.y.cross(toward) * _side
	var wish := toward
	if _sees_target and offset.length() < RETREAT_DISTANCE:
		wish = across - toward
	elif _sees_target and offset.length() < CHASE_DISTANCE:
		wish = across + toward * 0.3
	_walk(wish, 1.0, delta)
	_try_hook(offset.length(), delta)
	_try_dash(offset.length(), delta)
	_jump_left -= delta
	if _jump_left <= 0.0 and not _spider.airborne:
		_jump_left = randf_range(JUMP_PAUSE_MIN, JUMP_PAUSE_MAX)
		_spider.jump()


func _try_hook(distance: float, delta: float) -> void:
	_hook_left -= delta
	if _spider.ability != PlayerInfo.Ability.HOOK or _hook_left > 0.0 or distance < HOOK_MIN_DISTANCE or distance > Grapple.RANGE or not _spider.grapple.is_ready():
		return
	_hook_left = randf_range(HOOK_PAUSE_MIN, HOOK_PAUSE_MAX)
	var beside := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.0), randf_range(-1.0, 1.0)) * HOOK_SPREAD
	_spider.fire_hook(_target.global_position + beside)


func _try_dash(distance: float, delta: float) -> void:
	_dash_left -= delta
	if _spider.ability != PlayerInfo.Ability.THRUSTERS or _dash_left > 0.0 or distance > DASH_RANGE or not _sees_target:
		return
	_dash_left = randf_range(DASH_PAUSE_MIN, DASH_PAUSE_MAX)
	var toward := (_target.global_position - _spider.global_position).normalized()
	var across := _spider.orientation.x * (1.0 if randf() < 0.5 else -1.0)
	var ahead := toward if distance > CHASE_DISTANCE else -toward if distance < RETREAT_DISTANCE else Vector3.ZERO
	_spider.dash((across + ahead * randf()).normalized())


func _walk(wish: Vector3, speed: float, delta: float) -> void:
	if _detour_left > 0.0:
		_detour_left -= delta
		wish = wish.rotated(_spider.orientation.y, _detour_angle)
	var steps := _spider.orientation.inverse() * wish
	_spider.steering = Vector2(steps.x, steps.z).normalized() * speed
	_blocked_left -= delta
	if _blocked_left <= 0.0:
		_blocked_left = BLOCKED_TIME
		if _spider.global_position.distance_to(_blocked_from) < BLOCKED_DISTANCE:
			_side = -_side
			_detour_left = DETOUR_TIME
			_detour_angle = randf_range(DETOUR_ANGLE_MIN, DETOUR_ANGLE_MAX) * _side
			_spider.jump()
		_blocked_from = _spider.global_position


func _struggle(delta: float) -> void:
	_struggle_left -= delta
	if _struggle_left <= 0.0:
		_struggle_left = randf_range(STRUGGLE_PAUSE_MIN, STRUGGLE_PAUSE_MAX)
		_spider.jump()


func _attack(delta: float) -> void:
	_fire_left -= delta
	if _salvo_left > 0:
		_continue_salvo(delta)
		return
	if not _sees_target:
		if _spider.ammo < _spider.weapon.bot_reload_below:
			GameManager.reload_requested.emit(_spider.player_id)
		return
	if _seen_for < REACTION_TIME or _fire_left > 0.0 or _target.is_safe():
		return
	var distance := _spider.global_position.distance_to(_target.global_position)
	if distance > FIRE_RANGE:
		return
	if _spider.ammo < _spider.weapon.bot_salvo_min and _spider.reload_left <= 0.0:
		GameManager.reload_requested.emit(_spider.player_id)
		return
	_fire_left = randf_range(FIRE_PAUSE_MIN, FIRE_PAUSE_MAX)
	if distance < WEB_RANGE and _spider.ability == PlayerInfo.Ability.WEB and _spider.web_left <= 0.0 and not _target.stuck and randf() < WEB_CHANCE:
		GameManager.web_requested.emit(_spider.player_id, _aim_point(WebBall.WEB_SPEED))
	elif _spider.can_fire():
		_salvo_left = randi_range(_spider.weapon.bot_salvo_min, _spider.weapon.bot_salvo_max)
		_fire_left += (_salvo_left - 1) * SALVO_REST
		_salvo_gap = 0.0
		_continue_salvo(delta)
		return
	_miss_again()


func _continue_salvo(delta: float) -> void:
	_salvo_gap -= delta
	if _salvo_gap > 0.0:
		return
	if not _sees_target or _target.is_safe() or not _spider.can_fire():
		_salvo_left = 0
	else:
		var scatter := Vector3(randfn(0.0, 1.0), randfn(0.0, 0.5), randfn(0.0, 1.0)) * SALVO_SPREAD if _spider.weapon.bot_salvo_max > 1 else Vector3.ZERO
		GameManager.fire_requested.emit(_spider.player_id, randf() < 0.5, _aim_point() + scatter)
		_salvo_left -= 1
		_salvo_gap = SALVO_GAP
	if _salvo_left == 0:
		_miss_again()


func _miss_again() -> void:
	var distance := _spider.global_position.distance_to(_target.global_position) if is_instance_valid(_target) else 0.0
	var spread := AIM_ERROR_MIN + distance * AIM_ERROR
	_aim_error = Vector3(randfn(0.0, 1.0), randfn(0.0, 0.5), randfn(0.0, 1.0)) * spread

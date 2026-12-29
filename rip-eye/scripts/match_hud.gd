extends CanvasLayer

const BLOCKED_ALPHA := 0.35
const LAST_SECONDS := 10.0
const WARNING_SECOND := 15
const LAST_TICK_PITCHES := [1.498, 1.335, 1.26, 1.122, 1.0]
const HURRY_COLOR := Color(1.0, 0.45, 0.3)

var _respawn: Control
var _last_second := -1
var _respawn_time: Label
var _killer: Label
var _feed := HitFeed.new()
var _crown: HBoxContainer
var _crowned := false

@onready var _clock: Label = %Clock
@onready var _scores: HBoxContainer = %Scores
@onready var _banner: Label = %Banner
@onready var _ammo: Label = %Ammo
@onready var _web: Label = %Web
@onready var _stuck: Label = %Stuck
@onready var _crosshair: Control = $Crosshair


func _ready() -> void:
	_build_respawn()
	_build_crown()
	add_child(_feed)
	_crowned = GameManager.crown_id() == NetworkManager.my_id()
	NetworkManager.players_changed.connect(_refresh)
	GameManager.match_began.connect(_on_match_began)
	GameManager.match_finished.connect(_on_match_finished)
	GameManager.spider_hit.connect(_on_spider_hit)
	GameManager.hit_scored.connect(_on_hit_scored)
	_banner.text = "Waiting for players..."
	_banner.visible = GameManager.state == GameManager.State.LOADING
	_refresh()


func _process(_delta: float) -> void:
	_update_clock()
	var me := Spider.local
	var alive := me != null and not me.dead
	_ammo.visible = alive
	_web.visible = alive
	_crosshair.visible = alive
	_crown.visible = alive and _crowned
	_respawn.visible = me != null and me.dead and GameManager.state == GameManager.State.PLAYING
	_killer.visible = _respawn.visible
	_stuck.visible = me != null and me.stuck
	if me == null:
		return
	_respawn_time.text = "Respawn in %d" % ceili(me.respawn_left)
	_ammo.modulate.a = BLOCKED_ALPHA if me.grapple.is_busy() else 1.0
	if me.reload_left > 0.0:
		_ammo.text = "Reloading %.1f" % me.reload_left
	else:
		_ammo.text = "Rockets %d / %d" % [me.ammo, me.weapon.tubes]
	_web.text = _ability_text(me)
	_stuck.text = "Stuck in a web!\nPress Space %d times" % me.struggles_left


func _update_clock() -> void:
	_clock.visible = GameManager.state in [GameManager.State.PLAYING, GameManager.State.FINISHED]
	if _clock.visible:
		_count_seconds()
	_clock.modulate = HURRY_COLOR if GameManager.time_left <= LAST_SECONDS else Color.WHITE
	if GameManager.is_overtime():
		_clock.text = "Tie! Take the lead to win"
		return
	var seconds := ceili(GameManager.time_left)
	_clock.text = "%d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _count_seconds() -> void:
	var second := 0 if GameManager.state == GameManager.State.FINISHED else ceili(GameManager.time_left)
	if second == _last_second:
		return
	_last_second = second
	if second == WARNING_SECOND:
		Sfx.play(&"time_warning", 0.0, -5.0)
	elif second == 0:
		Sfx.play(&"time_up", 0.0, -4.0)
	elif second <= LAST_TICK_PITCHES.size():
		Sfx.play(&"time_tick_last", 0.0, -4.0, LAST_TICK_PITCHES[second - 1])
	elif second < WARNING_SECOND:
		Sfx.play(&"time_tick", 0.0, -8.0)


func _build_respawn() -> void:
	_respawn = CenterContainer.new()
	_respawn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_respawn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_respawn.offset_bottom = -20.0
	_respawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_respawn.hide()
	add_child(_respawn)
	var panel := PanelContainer.new()
	_respawn.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_respawn_time = Label.new()
	_respawn_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn_time.add_theme_font_size_override("font_size", 34)
	box.add_child(_respawn_time)
	box.add_child(ChoicePicker.abilities(true))
	box.add_child(ChoicePicker.weapons(true))
	var hint := Label.new()
	hint.text = "Hold a mouse button to look around"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	_killer = Label.new()
	_killer.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_killer.offset_top = 88.0
	_killer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_killer.add_theme_font_size_override("font_size", 46)
	_killer.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_killer.add_theme_constant_override("outline_size", 12)
	_killer.hide()
	add_child(_killer)


func _build_crown() -> void:
	_crown = HBoxContainer.new()
	_crown.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_crown.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_crown.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_crown.offset_right = -36.0
	_crown.offset_bottom = -104.0
	_crown.add_theme_constant_override("separation", 10)
	_crown.add_child(CrownIcon.new(30.0))
	_crown.add_child(HitFeed.make_label("You have the crown", 24, CrownIcon.COLOR))
	_crown.hide()
	add_child(_crown)


func _ability_text(me: Spider) -> String:
	match me.ability:
		PlayerInfo.Ability.HOOK:
			return _hook_text(me)
		PlayerInfo.Ability.THRUSTERS:
			return "Thrusters ready [E]" if me.dash_cooldown <= 0.0 else "Thrusters %.1f" % me.dash_cooldown
	return _web_text(me)


func _web_text(me: Spider) -> String:
	return "Web ready [E]" if me.web_left <= 0.0 else "Web %.1f" % me.web_left


func _hook_text(me: Spider) -> String:
	if me.grapple.is_busy():
		return "Let go [E]"
	if not me.grapple.is_ready():
		return "Hook %.1f" % me.grapple.cooldown_left
	return "Hook ready [E]" if me.hook_reaches() else "Too far to hook"


func _refresh() -> void:
	for child in _scores.get_children():
		child.queue_free()
	var crown := GameManager.crown_id()
	_follow_crown(crown == NetworkManager.my_id())
	for info: PlayerInfo in NetworkManager.players.values():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		if info.id == crown:
			row.add_child(CrownIcon.new(24.0))
		var label := Label.new()
		label.text = "%s  %d" % [info.name, info.score]
		label.add_theme_color_override("font_color", info.color())
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 8)
		row.add_child(label)
		_scores.add_child(row)


func _follow_crown(mine: bool) -> void:
	if mine == _crowned:
		return
	_crowned = mine
	if GameManager.state == GameManager.State.PLAYING:
		_feed.show_crown(mine)


func _on_match_began() -> void:
	_banner.hide()
	Sfx.play(&"match_start", 0.0, -8.0)


func _on_spider_hit(attacker_id: int, victim_id: int, _life: int) -> void:
	if victim_id != NetworkManager.my_id():
		return
	var attacker: PlayerInfo = NetworkManager.players.get(attacker_id)
	_killer.text = "%s got you" % (attacker.name if attacker else "Somebody")
	_killer.add_theme_color_override("font_color", attacker.color() if attacker else Color.WHITE)


func _on_hit_scored(attacker_id: int, victim_id: int, points: int, streak: int, ended_streak: int) -> void:
	if attacker_id != NetworkManager.my_id():
		return
	_crosshair.show_hit()
	_feed.show_hit(NetworkManager.players.get(victim_id), points, streak, ended_streak)


func _on_match_finished(winner_id: int) -> void:
	Sfx.play(&"match_win" if winner_id == NetworkManager.my_id() else &"match_lose", 0.0, -6.0)
	var winner: PlayerInfo = NetworkManager.players.get(winner_id)
	_banner.text = "%s wins!" % (winner.name if winner else "Nobody")
	_banner.show()

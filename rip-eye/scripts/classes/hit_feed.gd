class_name HitFeed
extends VBoxContainer

const MULTI_TIME := 4.0
const SHOW_TIME := 2.2
const FADE_TIME := 0.35
const MAX_HITS := 3
const ABOVE_CROSSHAIR := 44.0
const AREA_HEIGHT := 170.0
const FIRST_STREAK := 3
const STREAK_STEP := 5
const MULTI_TEXTS := ["", "", "Double hit!", "Triple hit!"]
const SOUND_ORDER := [&"", &"hit_double", &"hit_streak", &"crown_gain"]
const SOUND_DB := {&"hit_double": -7.0, &"hit_streak": -6.0, &"crown_gain": -5.0, &"crown_lost": -8.0}
const MIDDLE_PITCH := 1.122
const HIGH_PITCH := 1.335
const MULTI_COLOR := Color("ff9248")
const STREAK_COLOR := Color("4fe0d0")
const LOST_COLOR := Color("ff8a7a")

var _callouts := HBoxContainer.new()
var _hits := VBoxContainer.new()
var _multi := 0
var _last_hit := -MULTI_TIME
var _time := 0.0
var _sound := &""
var _pitch := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 0)
	_callouts.alignment = BoxContainer.ALIGNMENT_CENTER
	_callouts.add_theme_constant_override("separation", 28)
	_hits.add_theme_constant_override("separation", -4)
	for box: Control in [_callouts, _hits]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	offset_top = -ABOVE_CROSSHAIR - AREA_HEIGHT
	offset_bottom = -ABOVE_CROSSHAIR
	grow_vertical = Control.GROW_DIRECTION_BEGIN


func _process(delta: float) -> void:
	_time += delta


func show_hit(victim: PlayerInfo, points: int, streak: int, ended_streak: int) -> void:
	_multi = _multi + 1 if _time - _last_hit <= MULTI_TIME else 1
	_last_hit = _time
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	row.add_child(make_label("You got", 26, Color.WHITE))
	row.add_child(make_label((victim.name if victim else "Somebody") + "!", 26, victim.color() if victim else Color.WHITE))
	row.add_child(make_label("+%d" % points, 30, CrownIcon.COLOR if points > 1 else Color.WHITE))
	while _hits.get_child_count() >= MAX_HITS:
		var oldest := _hits.get_child(0)
		_hits.remove_child(oldest)
		oldest.queue_free()
	_hits.add_child(row)
	_fade(row)
	if _multi > 1:
		_call_out(&"multi", MULTI_TEXTS[_multi] if _multi < MULTI_TEXTS.size() else "%d quick hits!" % _multi, MULTI_COLOR)
		_want_sound(&"hit_double", HIGH_PITCH if _multi > 2 else 1.0)
	if ended_streak >= FIRST_STREAK:
		_call_out(&"ended", "Streak ended!", STREAK_COLOR)
		_want_sound(&"hit_streak", 1.0)
	if streak == FIRST_STREAK or streak > 0 and streak % STREAK_STEP == 0:
		_call_out(&"streak", "%d in a row!" % streak, STREAK_COLOR)
		_want_sound(&"hit_streak", HIGH_PITCH if streak > STREAK_STEP else MIDDLE_PITCH if streak == STREAK_STEP else 1.0)


func show_crown(won: bool) -> void:
	_call_out(&"crown", "The crown is yours!" if won else "Crown lost!", CrownIcon.COLOR if won else LOST_COLOR)
	if won:
		_want_sound(&"crown_gain", 1.0)
	else:
		_play(&"crown_lost", 1.0)


static func make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 10)
	return label


func _call_out(kind: StringName, text: String, color: Color) -> void:
	for child in _callouts.get_children():
		if child.get_meta(&"kind") == kind:
			_callouts.remove_child(child)
			child.queue_free()
	var label := make_label(text, 32, color)
	label.set_meta(&"kind", kind)
	_callouts.add_child(label)
	_fade(label)


func _fade(control: Control) -> void:
	var tween := control.create_tween()
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(control, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(control.queue_free)


func _want_sound(sound: StringName, pitch: float) -> void:
	if _sound == &"":
		_play_wanted.call_deferred()
	var gain := SOUND_ORDER.find(sound) - SOUND_ORDER.find(_sound)
	if gain > 0:
		_sound = sound
		_pitch = pitch
	elif gain == 0:
		_pitch = maxf(_pitch, pitch)


func _play_wanted() -> void:
	_play(_sound, _pitch)
	_sound = &""


func _play(sound: StringName, pitch: float) -> void:
	if Sfx.VARIANTS.has(sound):
		Sfx.play(sound, 0.0, SOUND_DB[sound], pitch)

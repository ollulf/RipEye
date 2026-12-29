extends Node

const AMBIENCE_BUS := &"Ambience"
const CALM_DB := -24.0
const HIGH_DB := -13.0
const LOW_HEIGHT := 5.0
const HIGH_HEIGHT := 90.0
const SILENT_DB := -60.0
const RUSH_DB := -12.0
const RUSH_START := 22.0
const RUSH_FULL := 60.0
const FOLLOW_SPEED := 5.0

var _wind := AudioStreamPlayer.new()
var _rush := AudioStreamPlayer.new()


func _ready() -> void:
	_wind.stream = Sfx.looped(&"wind_loop")
	_wind.volume_db = CALM_DB
	_rush.stream = Sfx.looped(&"rush_loop")
	_rush.volume_db = SILENT_DB
	for player in [_wind, _rush]:
		player.bus = AMBIENCE_BUS
		add_child(player)
		player.play()


func _process(delta: float) -> void:
	var me := Spider.local
	if me == null:
		return
	var weight := 1.0 - exp(-FOLLOW_SPEED * delta)
	var height := clampf(inverse_lerp(LOW_HEIGHT, HIGH_HEIGHT, me.global_position.y), 0.0, 1.0)
	_wind.volume_db = lerpf(_wind.volume_db, lerpf(CALM_DB, HIGH_DB, height) if Level.is_outdoor else SILENT_DB, weight)
	var speed := me.motion.length() if me.airborne else 0.0
	var rush := smoothstep(RUSH_START, RUSH_FULL, speed)
	_rush.volume_db = linear_to_db(lerpf(db_to_linear(_rush.volume_db), rush * db_to_linear(RUSH_DB), weight) + 0.0001)
	_rush.pitch_scale = 0.8 + rush * 0.5

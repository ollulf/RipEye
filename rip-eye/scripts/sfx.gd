extends Node

const POOL_SIZE := 8
const WORLD_POOL_SIZE := 28
const STEP_POOL_SIZE := 12
const SFX_BUS := &"SFX"
const WORLD_BUS := &"World"
const BUTTON_DB := -14.0
const STEP_DB := 0.0
const STEP_RANGE := 60.0
const VARIANTS := {
	&"step_sand": 4, &"step_wood": 4, &"step_rock": 4, &"step_cardboard": 4,
	&"jump": 3, &"land": 3, &"voice_jump": 4, &"voice_hit": 3, &"voice_score": 3, &"struggle": 3,
	&"rocket_fire": 3, &"rocket_fire_big": 3, &"rocket_fire_fast": 3, &"explosion": 3, &"explosion_big": 3, &"pumpkin": 3, &"reload_tube": 3, &"web_shot": 3, &"web_hit": 3,
	&"dash": 3, &"reload_done": 0, &"hook_shot": 0, &"hook_hit": 0, &"hook_free": 0, &"hook_reel": 0, &"empty": 0, &"web_free": 0, &"hit_confirm": 0, &"button_press": 0,
	&"match_start": 0, &"match_win": 0, &"match_lose": 0, &"wind_loop": 0, &"rush_loop": 0, &"rocket_loop": 0,
	&"time_warning": 0, &"time_tick": 0, &"time_tick_last": 0, &"time_up": 0,
	&"hit_double": 0, &"hit_streak": 0, &"crown_gain": 0, &"crown_lost": 0, &"podium": 0, &"fur_puff": 3,
}

var _streams: Dictionary[StringName, Array] = {}
var _last_variant: Dictionary[StringName, int] = {}
var _players: Array[AudioStreamPlayer] = []
var _world_players: Array[AudioStreamPlayer3D] = []
var _step_players: Array[AudioStreamPlayer3D] = []
var _next := 0
var _next_world := 0
var _next_step := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound: StringName in VARIANTS:
		var streams := []
		if VARIANTS[sound] == 0:
			streams.append(load("res://sounds/%s.wav" % sound))
		for i in VARIANTS[sound]:
			streams.append(load("res://sounds/%s_%d.wav" % [sound, i + 1]))
		_streams[sound] = streams
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_players.append(player)
	for i in WORLD_POOL_SIZE:
		_world_players.append(_make_world_player(400.0))
	for i in STEP_POOL_SIZE:
		_step_players.append(_make_world_player(STEP_RANGE))
	get_tree().node_added.connect(_hook_node)


func play(sound: StringName, pitch_variation := 0.0, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = _pick(sound)
	player.pitch_scale = pitch + randf_range(-pitch_variation, pitch_variation)
	player.volume_db = volume_db
	player.play()


func play_at(sound: StringName, at: Vector3, volume_db := 0.0, unit_size := 14.0, pitch := 1.0) -> void:
	var player := _world_players[_next_world]
	_next_world = (_next_world + 1) % WORLD_POOL_SIZE
	_start(player, sound, at, volume_db, unit_size, pitch)


func play_step(surface: StringName, at: Vector3, volume_db := 0.0) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(at) > STEP_RANGE:
		return
	var player := _step_players[_next_step]
	_next_step = (_next_step + 1) % STEP_POOL_SIZE
	_start(player, StringName("step_" + surface), at, STEP_DB + volume_db, 9.0, 1.0)


func looped(sound: StringName) -> AudioStreamWAV:
	var stream: AudioStreamWAV = _streams[sound][0]
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


func play_button() -> void:
	play(&"button_press", 0.05, BUTTON_DB)


func _start(player: AudioStreamPlayer3D, sound: StringName, at: Vector3, volume_db: float, unit_size: float, pitch: float) -> void:
	player.stream = _pick(sound)
	player.position = at
	player.volume_db = volume_db
	player.unit_size = unit_size
	player.pitch_scale = pitch * randf_range(0.93, 1.07)
	player.play()


func _pick(sound: StringName) -> AudioStream:
	var streams: Array = _streams[sound]
	if streams.size() == 1:
		return streams[0]
	var index: int = (_last_variant.get(sound, 0) + randi_range(1, streams.size() - 1)) % streams.size()
	_last_variant[sound] = index
	return streams[index]


func _make_world_player(reach: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = WORLD_BUS
	player.max_distance = reach
	player.max_db = 3.0
	player.attenuation_filter_cutoff_hz = 4500.0
	player.panning_strength = 0.8
	player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(player)
	return player


func _hook_node(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(play_button):
		node.pressed.connect(play_button)

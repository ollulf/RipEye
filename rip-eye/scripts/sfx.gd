extends Node

const POOL_SIZE := 8
const SFX_BUS := &"SFX"
const BUTTON_SOUND := preload("res://sounds/button_press.wav")
const BUTTON_DB := -16.0

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_players.append(player)
	get_tree().node_added.connect(_hook_node)


func play(stream: AudioStream, pitch_variation := 0.0, volume_db := 0.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.volume_db = volume_db
	player.play()


func play_button() -> void:
	play(BUTTON_SOUND, 0.05, BUTTON_DB)


func _hook_node(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(play_button):
		node.pressed.connect(play_button)

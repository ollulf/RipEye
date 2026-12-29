extends CanvasLayer

@onready var _scores: HBoxContainer = %Scores
@onready var _banner: Label = %Banner


func _ready() -> void:
	NetworkManager.players_changed.connect(_refresh)
	GameManager.match_began.connect(_banner.hide)
	GameManager.match_finished.connect(_on_match_finished)
	_banner.text = "Waiting for players..."
	_banner.visible = GameManager.state == GameManager.State.LOADING
	_refresh()


func _refresh() -> void:
	for child in _scores.get_children():
		child.queue_free()
	for info: PlayerInfo in NetworkManager.players.values():
		var label := Label.new()
		label.text = "%s  %d" % [info.name, info.score]
		label.add_theme_color_override("font_color", info.color())
		_scores.add_child(label)


func _on_match_finished(winner_id: int) -> void:
	var winner: PlayerInfo = NetworkManager.players.get(winner_id)
	_banner.text = "%s wins!" % (winner.name if winner else "Nobody")
	_banner.show()

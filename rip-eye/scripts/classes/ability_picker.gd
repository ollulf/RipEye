class_name AbilityPicker
extends BoxContainer

const BUTTON_SIZE := Vector2(230, 62)
const TEXTS := ["Traps a spider", "Pulls you to a target", "Dash to the side"]

var _buttons: Array[Button] = []
var _use_keys := false


func setup(use_keys: bool) -> void:
	_use_keys = use_keys
	add_theme_constant_override("separation", 10)
	for ability: PlayerInfo.Ability in PlayerInfo.Ability.values():
		var title: String = PlayerInfo.ABILITY_NAMES[ability]
		if use_keys:
			title += " [%d]" % (ability + 1)
		var button := Button.new()
		button.text = "%s\n%s" % [title, TEXTS[ability]]
		button.custom_minimum_size = BUTTON_SIZE
		if use_keys:
			button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(NetworkManager.choose_ability.bind(ability))
		add_child(button)
		_buttons.append(button)
	NetworkManager.players_changed.connect(_refresh)
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _use_keys or not is_visible_in_tree() or PauseMenu.is_open() or not event.pressed or event.echo:
		return
	var index: int = event.physical_keycode - KEY_1
	if index >= 0 and index < _buttons.size():
		get_viewport().set_input_as_handled()
		NetworkManager.choose_ability(index as PlayerInfo.Ability)


func _refresh() -> void:
	var me: PlayerInfo = NetworkManager.players.get(NetworkManager.my_id())
	for i in _buttons.size():
		_buttons[i].theme_type_variation = &"ButtonPrimary" if me and me.ability == i else &""

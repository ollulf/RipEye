class_name ChoicePicker
extends BoxContainer

signal picked

const BUTTON_SIZE := Vector2(350, 62)
const SMALL_SIZE := Vector2(230, 38)
const ABILITY_TEXTS := ["Traps a spider", "Pulls you to a target", "Dash in any direction"]

var _buttons: Array[Button] = []
var _first_key := 0
var _choose: Callable
var _chosen: Callable


static func abilities(small: bool) -> ChoicePicker:
	var picker := ChoicePicker.new()
	picker._choose = NetworkManager.choose_ability
	picker._chosen = func(info: PlayerInfo) -> int: return info.ability
	picker._build(PlayerInfo.ABILITY_NAMES, ABILITY_TEXTS, KEY_1, small)
	return picker


static func weapons(small: bool) -> ChoicePicker:
	var picker := ChoicePicker.new()
	picker._choose = NetworkManager.choose_weapon
	picker._chosen = func(info: PlayerInfo) -> int: return info.weapon
	var names := Weapon.LIST.map(func(weapon: Weapon) -> String: return weapon.name)
	var texts := Weapon.LIST.map(func(weapon: Weapon) -> String: return weapon.text)
	picker._build(names, texts, KEY_4, small)
	return picker


func _build(names: Array, texts: Array, first_key: int, small: bool) -> void:
	_first_key = first_key
	add_theme_constant_override("separation", 10 if small else 8)
	vertical = not small
	for i in names.size():
		var button := Button.new()
		button.text = "%s [%s]" % [names[i], OS.get_keycode_string(first_key + i)]
		if not small:
			button.text += "\n%s" % texts[i]
		button.custom_minimum_size = SMALL_SIZE if small else BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_pick.bind(i))
		add_child(button)
		_buttons.append(button)
	NetworkManager.players_changed.connect(_refresh)
	_refresh()


func set_locked(locked: bool) -> void:
	for button in _buttons:
		button.disabled = locked


func _pick(index: int) -> void:
	_choose.call(index)
	picked.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or PauseMenu.is_open() or not event.pressed or event.echo:
		return
	var index: int = event.physical_keycode - _first_key
	if index >= 0 and index < _buttons.size() and not _buttons[index].disabled:
		get_viewport().set_input_as_handled()
		_pick(index)


func _refresh() -> void:
	var me: PlayerInfo = NetworkManager.players.get(NetworkManager.my_id())
	for i in _buttons.size():
		_buttons[i].theme_type_variation = &"ButtonPrimary" if me and _chosen.call(me) == i else &""

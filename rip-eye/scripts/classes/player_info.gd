class_name PlayerInfo
extends RefCounted

enum Ability { WEB, HOOK, THRUSTERS }
enum Level { EASY, NORMAL, HARD }

const ABILITY_NAMES := ["Web", "Grappling hook", "Thrusters"]
const LEVEL_NAMES := ["Easy", "Normal", "Hard"]
const COLORS := [
	Color("ff5a5a"), Color("4aa8ff"), Color("5fd068"), Color("ffcf6e"),
	Color("c77dff"), Color("ff9248"), Color("4fe0d0"), Color("ff8ac4"),
]

var id := 0
var name := ""
var slot := 0
var score := 0
var streak := 0
var ability := Ability.WEB
var weapon := 0
var level := Level.NORMAL
var colors := SpiderColors.default_colors()


static func create(player_id: int, player_name: String, player_slot: int) -> PlayerInfo:
	var info := PlayerInfo.new()
	info.id = player_id
	info.name = player_name
	info.slot = player_slot
	return info


static func from_array(data: Array) -> PlayerInfo:
	var info := create(data[0], data[1], data[2])
	info.score = data[3]
	info.ability = data[4]
	info.colors = data[5]
	info.weapon = data[6]
	info.level = data[7]
	return info


func to_array() -> Array:
	return [id, name, slot, score, ability, colors, weapon, level]


func is_bot() -> bool:
	return id < 0


func color() -> Color:
	return COLORS[slot % COLORS.size()]

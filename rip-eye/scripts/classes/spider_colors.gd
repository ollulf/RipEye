class_name SpiderColors
extends RefCounted

enum Part { FUR, STRIPES, LAUNCHER }

const PART_NAMES := ["Fur", "Stripes", "Launcher"]
const FUR := [
	Color(0.47, 0.28, 0.16), Color("33313c"), Color("8d909e"), Color("f0e6d6"),
	Color("cc3a2c"), Color("ee8126"), Color("f2c032"), Color("55a346"),
	Color("1d9c98"), Color("3a72d8"), Color("7b4ac4"), Color("ee7db2"),
]
const STRIPES := [
	Color(0.96, 0.84, 0.66), Color("26242e"), Color("a6a9b6"), Color("fbf7f0"),
	Color("e0402f"), Color("ff9736"), Color("ffd447"), Color("8fd45a"),
	Color("4fd6c8"), Color("6fb1ff"), Color("ab7bf0"), Color("ffa3cf"),
]
const LAUNCHER := [
	Color(0.4, 0.42, 0.27), Color("35343f"), Color("8f93a3"), Color("ece4d6"),
	Color("c23527"), Color("e57a22"), Color("eebb30"), Color("3f8f4c"),
	Color("1f8f8f"), Color("3566c4"), Color("6d43b0"), Color("e070a4"),
]
const PALETTES := [FUR, STRIPES, LAUNCHER]
const SCHEMES := [
	["Classic", [0, 0, 0]],
	["Tiger", [5, 1, 1]],
	["Frost", [9, 3, 2]],
	["Skeleton", [1, 3, 4]],
	["Candy", [11, 3, 8]],
	["Bumblebee", [6, 1, 9]],
	["Swamp", [7, 6, 10]],
	["Royal", [10, 6, 6]],
	["Ladybug", [4, 1, 3]],
	["Lagoon", [8, 5, 5]],
]
const TOE_SHADE := 0.64
const LID_SHADE := 0.12
const MIN_CONTRAST := 0.22
const POD_SURFACE := 1
const MOUNT_SURFACE := 2
const FUR_MATERIAL := preload("res://materials/fur.tres")


static func default_colors() -> PackedInt32Array:
	return PackedInt32Array(SCHEMES[0][1])


static func is_valid(value: Variant) -> bool:
	if not value is PackedInt32Array or value.size() != PALETTES.size():
		return false
	for part in PALETTES.size():
		if value[part] < 0 or value[part] >= PALETTES[part].size():
			return false
	return true


static func color(colors: PackedInt32Array, part: Part) -> Color:
	return PALETTES[part][colors[part]]


static func random() -> PackedInt32Array:
	var fur := randi() % FUR.size()
	var stripes := range(STRIPES.size()).filter(func(i: int) -> bool: return absf(STRIPES[i].get_luminance() - FUR[fur].get_luminance()) > MIN_CONTRAST)
	return PackedInt32Array([fur, stripes.pick_random(), randi() % LAUNCHER.size()])


static func free_scheme(used: Array) -> PackedInt32Array:
	var taken := used.map(func(colors: PackedInt32Array) -> int: return colors[Part.FUR])
	var free := SCHEMES.filter(func(scheme: Array) -> bool: return not taken.has(scheme[1][Part.FUR]))
	return PackedInt32Array(free.pick_random()[1]) if not free.is_empty() else random()


static func apply(body: Node3D, colors: PackedInt32Array) -> void:
	var fur := color(colors, Part.FUR)
	var material: ShaderMaterial = FUR_MATERIAL.duplicate()
	material.set_shader_parameter(&"main_color", fur)
	material.set_shader_parameter(&"light_color", color(colors, Part.STRIPES))
	material.set_shader_parameter(&"dark_color", fur.darkened(TOE_SHADE))
	body.get_node("Legs/Mesh").material_override = material
	body.get_node("Legs/Fur").material_override = material
	body.get_node("Eyes").set_lid(fur.darkened(LID_SHADE))
	paint_launcher(body, colors)


static func paint_launcher(body: Node3D, colors: PackedInt32Array) -> void:
	_paint(body.get_node("Launcher/Pod"), POD_SURFACE, color(colors, Part.LAUNCHER))
	_paint(body.get_node("Mount"), MOUNT_SURFACE, color(colors, Part.LAUNCHER))


static func _paint(part: MeshInstance3D, surface: int, paint: Color) -> void:
	var material: StandardMaterial3D = part.mesh.surface_get_material(surface).duplicate()
	material.albedo_color = paint
	part.set_surface_override_material(surface, material)

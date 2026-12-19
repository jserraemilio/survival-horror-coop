extends RefCounted

const DEFINITIONS := [
	preload("res://game/inventory/items/pistol.tres"),
	preload("res://game/inventory/items/ammo.tres"),
	preload("res://game/inventory/items/medkit.tres"),
	preload("res://game/inventory/items/key.tres"),
	preload("res://game/inventory/items/note.tres"),
	preload("res://game/inventory/items/service_note.tres"),
	preload("res://game/inventory/items/fuse.tres"),
]

static var items: Dictionary = {}

static func _static_init() -> void:
	for definition in DEFINITIONS:
		items[definition.id] = definition

static func get_item(id: String) -> ItemDefinition:
	return items.get(id)

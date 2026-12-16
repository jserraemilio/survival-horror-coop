class_name ItemDefinition
extends Resource

@export var id: String
@export var title: String
@export_multiline var description: String
@export var icon: Texture2D
@export_enum("weapon", "ammo", "medicine", "key", "document") var category: String
@export_range(1, 12) var width := 1
@export_range(1, 12) var height := 1
@export var rotatable := true
@export_range(1, 999) var stack_limit := 1
@export var actions: PackedStringArray

func footprint(rotated: bool) -> Vector2i:
	return Vector2i(height, width) if rotated else Vector2i(width, height)

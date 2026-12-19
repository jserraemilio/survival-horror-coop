extends RefCounted
## Generado por tools/art/render_furniture.py. Las medidas del .blend están en metros.

enum Facing { POS_V, POS_U, NEG_V, NEG_U }
const ATLAS := preload("res://art/furniture/mansion.png")
const CELL := 160
const PIVOT := Vector2(80, 108)

const CLOCK := {
	"row": 0,
	"footprint": Vector2(0.64, 0.37),
	"occluder": Vector2(0.52, 0.295),
	"wall_sort": true,
}
const ARMCHAIR := {
	"row": 1,
	"footprint": Vector2(0.89, 0.89),
	"occluder": Vector2.ZERO,
	"wall_sort": false,
}
const DRESSER := {
	"row": 2,
	"footprint": Vector2(1.15, 0.535),
	"occluder": Vector2.ZERO,
	"wall_sort": false,
}
const BOOKCASE := {
	"row": 3,
	"footprint": Vector2(1.63, 0.45),
	"occluder": Vector2(1.49, 0.385),
	"wall_sort": true,
}

extends RefCounted
## Superficies en baldosas de Ground. Las cotas verticales están en metros.
const BOARDS := preload("res://art/calibration/boards.png")
const PAPER := preload("res://art/calibration/paper.png")
const GRAIN := preload("res://art/calibration/grain.png")
const RUG := preload("res://art/calibration/weave.png")
const WINDOW := preload("res://art/calibration/glass.png")
const PICTURE := preload("res://art/calibration/coast.png")
const LEAF := preload("res://art/calibration/leaf.png")
const SCONCE := preload("res://art/calibration/sconce.png")
const STONE := preload("res://art/mansion/stone.png")
const STAIR_OPENING := preload("res://art/mansion/stair-opening.png")
const WOOD := Color("75533b")
const TRIM := Color("4c372d")


static func project(tile: Vector2, height := 0.0) -> Vector2:
	return Ground.TILES * tile + Ground.UP_PER_METER * height


static func corners(rect: Rect2, height := 0.0) -> PackedVector2Array:
	return PackedVector2Array([
		project(rect.position, height), project(Vector2(rect.end.x, rect.position.y), height),
		project(rect.end, height), project(Vector2(rect.position.x, rect.end.y), height),
	])


static func quad(canvas: Node2D, points: PackedVector2Array, texture: Texture2D,
		uv := Rect2(0, 0, 1, 1), tint := Color.WHITE) -> void:
	canvas.draw_polygon(points, PackedColorArray([tint]), PackedVector2Array([
		uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y),
	]), texture)


static func face(canvas: Node2D, start: Vector2, axis: Vector2, length: float, top: float,
		bottom: float, texture: Texture2D, uv := Rect2(0, 0, 1, 1), tint := Color.WHITE) -> void:
	var end := start + axis * length
	quad(canvas, PackedVector2Array([project(start, top), project(end, top),
		project(end, bottom), project(start, bottom)]), texture, uv, tint)


static func box(canvas: Node2D, rect: Rect2, bottom: float, top: float, tint: Color) -> void:
	var a := corners(rect, bottom)
	var b := corners(rect, top)
	for i in [1, 2]:
		var points := PackedVector2Array([b[i], b[i + 1], a[i + 1], a[i]])
		quad(canvas, points, GRAIN, Rect2(0, 0, rect.size[2 - i] / 2.8, (top - bottom) / 2.4),
			tint.darkened(0.12 if i == 1 else 0.28))
	quad(canvas, b, GRAIN, Rect2(Vector2.ZERO, rect.size / 2.8), tint.lightened(0.15))
	if rect.size.x + rect.size.y > 0.4:
		canvas.draw_polyline(PackedVector2Array([b[1], b[2], b[3]]), Color("bd97645e"), 0.8)

extends RefCounted
## Planta de autor. Cada muro compartido se coloca una vez y cada vano tiene dos lados caminables.
const ART := preload("res://game/mansion/surfaces.gd")
const FLOOR := preload("res://game/mansion/floor.gd")
const FURNITURE := preload("res://game/mansion/furniture_catalog.gd")
const FACING := FURNITURE.Facing
const U := Vector2.RIGHT
const V := Vector2.DOWN
const TABLE := preload("res://art/table.png")
const SERVICE_PANEL := Vector2(13.93, 6.32)
const UPPER_SWITCH := Vector2(0.28, 1.55)
const FUSE_TILE := Vector2(13.58, -2.96)


static func ground(floor: FLOOR, doors: Array[StaticBody2D]) -> StaticBody2D:
	floor.room("Vestíbulo", Rect2(0, 0, 9, 8), ART.BOARDS)
	floor.room("Pasillo", Rect2(9, 2, 7, 3), ART.STONE)
	floor.room("Biblioteca", Rect2(9, -5, 7, 7), ART.BOARDS, Color("ab9681"))
	floor.room("Cuarto de servicio", Rect2(12, 5, 4, 5), ART.STONE, Color("97a9a4"))
	_entrance(floor, doors)
	_corridor(floor, doors)
	_library(floor)
	return _service(floor, doors)


static func _entrance(floor: FLOOR, doors: Array[StaticBody2D]) -> void:
	floor.rug(Rect2(1.7, 2.1, 3.65, 5.2))
	floor.wall(Vector2.ZERO, U, 5.4, [[1.05, 2.1, 1.03, 2.39, ART.WINDOW],
		[4.45, 0.0, 1.94, 1.94, ART.SCONCE]], 3.52, Color.WHITE, false, true, -4)
	floor.wall(Vector2(5.4, 0), U, 3.6, [[2.62, 0.0, 1.94, 1.94, ART.SCONCE]],
		2.8, Color.WHITE, false, true, -4)
	floor.wall(Vector2.ZERO, V, 8, [[2.55, 1.44, 1.10, 2.35, ART.PICTURE],
		[5.72, 0.0, 1.98, 1.98, ART.SCONCE]], 3.52, Color.WHITE, false, true)
	floor.corner(Vector2.ZERO, 3.52)
	floor.wall(Vector2(0, 8), U, 9, [], 2.8, Color.WHITE, true)
	floor.wall(Vector2(9, 0), V, 2.65)
	doors.append(floor.door(Vector2(9, 2.65), V, 1.70, true))
	floor.wall(Vector2(9, 4.35), V, 3.65, [], 2.8, Color.WHITE, true)
	floor.place_furniture("Clock", Vector2(0.46, 1.48), FURNITURE.CLOCK, FACING.POS_U)
	floor.place_furniture("Armchair", Vector2(1.45, 6.45), FURNITURE.ARMCHAIR, FACING.POS_U)
	floor.place_furniture("Dresser", Vector2(3.47, 1.12), FURNITURE.DRESSER, FACING.POS_V)
	floor.light(Vector2(4.45, 0.48), 1.96, 188, 1.36)
	floor.light(Vector2(8.02, 0.62), 1.96, 142, 0.92)
	floor.light(Vector2(0.48, 5.72), 1.98, 167, 1.62)
	floor.light(Vector2(2.13, 0.58), 1.76, 182, 1.48, Color("8baeda"))
	floor.light(Vector2(3.55, 4.5), 1.0, 180, 0.33, Color("d9b7a0"))


static func _corridor(floor: FLOOR, doors: Array[StaticBody2D]) -> void:
	floor.wall(Vector2(9, 2), U, 2.1, [[0.92, 0.0, 1.94, 1.94, ART.SCONCE]])
	doors.append(floor.door(Vector2(11.10, 2), U, 1.75, false))
	floor.wall(Vector2(12.85, 2), U, 3.15, [[1.30, 1.35, 1.06, 2.19, ART.PICTURE]])
	floor.wall(Vector2(16, 2), V, 3, [], 2.8, Color.WHITE, true)
	floor.wall(Vector2(9, 5), U, 4.93, [], 2.8, Color.WHITE, true)
	floor.arch(Vector2(13.93, 5), U, 1.72)
	floor.wall(Vector2(15.65, 5), U, 0.35)
	floor.light(Vector2(9.92, 2.50), 1.94, 155, 1.28)
	floor.light(Vector2(14.6, 2.8), 1.63, 117, 0.77, Color("9ab0d4"))


static func _library(floor: FLOOR) -> void:
	var paper := Color("bdc5a4")
	floor.wall(Vector2(9, -5), U, 7, [[1.18, 2.05, 1.05, 2.40, ART.WINDOW],
		[5.7, 0.0, 1.94, 1.94, ART.SCONCE]], 2.8, paper, false, true)
	floor.wall(Vector2(9, -5), V, 5, [[3.65, 0.0, 1.94, 1.94, ART.SCONCE]], 2.8, paper, false, true)
	floor.corner(Vector2(9, -5))
	floor.wall(Vector2(16, -5), V, 7, [], 2.8, paper, true)
	floor.rug(Rect2(11.65, -3.64, 3.25, 4.75), Color("a68773"))
	floor.place_furniture("Shelf", Vector2(9.61, -3.30), FURNITURE.BOOKCASE, FACING.POS_U)
	floor.place_furniture("Shelf", Vector2(9.61, -0.72), FURNITURE.BOOKCASE, FACING.POS_U)
	floor.furniture("ReadingTable", Rect2(12.53, -2.29, 1.52, 1.3), 0.8, TABLE, Vector2(0, -52))
	floor.place_furniture("ReadingChair", Vector2(15.03, -1.48), FURNITURE.ARMCHAIR, FACING.NEG_U)
	floor.light(Vector2(11.25, -4.4), 1.67, 158, 1.46, Color("8baeda"))
	floor.light(Vector2(14.7, -4.42), 1.92, 155, 1.45)
	floor.light(Vector2(9.48, -1.35), 1.92, 140, 1.30)


static func _service(floor: FLOOR, doors: Array[StaticBody2D]) -> StaticBody2D:
	var tint := Color("a1aca4")
	floor.wall(Vector2(12, 5), V, 5, [[2.6, 0.0, 1.94, 1.94, ART.SCONCE]], 2.8, tint)
	floor.wall(Vector2(16, 5), V, 5, [], 2.8, tint, true)
	floor.wall(Vector2(12, 10), U, 4, [], 2.8, tint, true)
	floor.wall(Vector2(13.65, 5), V, 2.12, [], 2.8, tint)
	var gate := floor.door(Vector2(13.65, 7.12), V, 1.60, true)
	gate.needs_power = true
	doors.append(gate)
	floor.wall(Vector2(13.65, 8.72), V, 1.28, [], 2.8, tint)
	floor.crates(Rect2(12.38, 6.05, 0.91, 1.08), true)
	floor.crates(Rect2(12.45, 8.33, 1.03, 1.08), false)
	floor.crates(Rect2(14.42, 8.55, 1.07, 0.95), true)
	floor.light(Vector2(12.42, 7.60), 1.93, 150, 1.52)
	floor.light(Vector2(15.15, 6.4), 1.35, 115, 0.50, Color("99b8dc"))
	return gate


static func upper(floor: FLOOR, landing: Vector2, stair_width: float) -> void:
	floor.room("Rellano alto", Rect2(0, 0, 6, 4.5), ART.BOARDS, Color("b4a1a1"))
	floor.rug(Rect2(2.75, 0.65, 2.60, 3.4), Color("a6989c"))
	floor.wall(Vector2.ZERO, U, 6, [[1.55, 2.2, 0.92, 2.36, ART.WINDOW]], 2.8, Color.WHITE, false, true)
	floor.wall(Vector2.ZERO, V, 4.5, [[2.65, 0.0, 1.94, 1.94, ART.SCONCE]], 2.8, Color.WHITE, false, true)
	floor.corner(Vector2.ZERO)
	floor.wall(Vector2(6, 0), V, 4.5, [], 2.8, Color.WHITE, true)
	var left := landing.x - stair_width / 2.0
	var right := landing.x + stair_width / 2.0
	floor.wall(Vector2(0, landing.y), U, left, [], 2.8, Color.WHITE, true)
	floor.wall(Vector2(right, landing.y), U, 6.0 - right, [], 2.8, Color.WHITE, true)
	floor.place_furniture("LandingArmchair", Vector2(5.36, 0.85), FURNITURE.ARMCHAIR, FACING.POS_V)
	floor.light(Vector2(2.65, 0.49), 1.68, 173, 1.41, Color("93b6e3"))
	floor.light(Vector2(0.46, 2.65), 1.94, 138, 1.55)

extends Node2D

const ART := preload("res://game/mansion/surfaces.gd")
const REACH := 43.0
const OFF := Color("b76249")
const READY := Color("f5b657")
const ON := Color("aedc9a")

var floor_id: int
var lift: Vector2
var service := false
var thrown := false
var pilot := Polygon2D.new()


func _ready() -> void:
	pilot.position = lift + _pilot_position()
	pilot.polygon = PackedVector2Array([Vector2(-1, -1), Vector2(2, -1), Vector2(2, 2), Vector2(-1, 2)])
	pilot.color = OFF
	var material := CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	pilot.material = material
	add_child(pilot)


func _pilot_position() -> Vector2:
	return ART.project(Vector2.DOWN * (-0.17 if service else -0.12), 1.48 if service else 1.39)


func in_reach(actor: SurvivorPlayer) -> bool:
	if actor.floor_id != floor_id or not Ground.within(actor.position, global_position, REACH):
		return false
	if actor.position.is_equal_approx(global_position):
		return true
	var ray := PhysicsRayQueryParameters2D.create(actor.position, global_position,
			Ground.solid_mask(floor_id), [actor.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _draw() -> void:
	draw_set_transform(lift)
	var width := 0.58 if service else 0.40
	var top := 1.57 if service else 1.48
	var bottom := 1.04 if service else 1.14
	var back := -Vector2.RIGHT * 0.19
	var bounds := Rect2(back - Vector2.DOWN * width / 2.0, Vector2(0.19, width))
	var low := ART.corners(bounds, bottom)
	var high := ART.corners(bounds, top)
	draw_colored_polygon(PackedVector2Array([high[1], high[2], low[2], low[1]]), Color("555853"))
	draw_colored_polygon(PackedVector2Array([high[2], high[3], low[3], low[2]]), Color("3b403b"))
	draw_colored_polygon(high, Color("83887e"))
	draw_line(high[1], high[2], Color("a6a99a"), 1)
	var middle := ART.project(Vector2.ZERO, (top + bottom) / 2.0)
	draw_rect(Rect2(middle + Vector2(-4, -7), Vector2(7, 13)), Color("302e28"))
	var tip := middle + (Vector2(2, 4) if thrown else Vector2(2, -6))
	draw_line(middle, tip, Color("bcac81"), 2)
	draw_rect(Rect2(tip - Vector2(2, 1), Vector2(5, 3)), Color("c2a678"))
	draw_rect(Rect2(_pilot_position() - Vector2(2, 2), Vector2(5, 5)), Color("292821"))

extends Node2D

const CATALOG := preload("res://game/inventory/item_catalog.gd")

var kind: String
var highlighted := false
var lift := Vector2.ZERO

func _draw() -> void:
	var tint := Color("e4c990") if highlighted else Color("afa18a")
	draw_set_transform(lift, 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 14.0, Color(0.05, 0.04, 0.03, 0.6))
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, tint, 1.0, true)
	draw_set_transform(lift)
	var icon := CATALOG.get_item(kind).icon
	var size := icon.get_size() * (22.0 / icon.get_width())
	draw_texture_rect(icon, Rect2(Vector2(-size.x / 2.0, -size.y - 3.0), size), false)

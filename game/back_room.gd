extends Node2D

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-135,-355), Vector2(135,-355), Vector2(135,-215), Vector2(32,-215), Vector2(32,-160), Vector2(-32,-160), Vector2(-32,-215), Vector2(-135,-215)]), Color("433f3a"))
	for y in range(-350, -215, 16):
		for x in range(-128, 128, 16):
			var color := Color("55544f") if (x / 16 + y / 16) % 2 == 0 else Color("363935")
			draw_rect(Rect2(x, y, 15, 15), color)
	draw_rect(Rect2(-141, -390, 282, 35), Color("332c27"))
	draw_rect(Rect2(-141, -355, 6, 140), Color("332c27"))
	draw_rect(Rect2(135, -355, 6, 140), Color("332c27"))

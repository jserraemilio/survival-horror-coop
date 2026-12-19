extends "res://game/door.gd"

const ART := preload("res://game/mansion/surfaces.gd")
const HEIGHT := 2.14
var axis: Vector2
var width: float
var cut := false
var has_leaf := true
var lift := Vector2.ZERO


func configure(along: Vector2, clear_width: float, hand_shadow: Vector2) -> void:
	axis = along
	width = clear_width
	var footprint := ART.corners(Rect2(-axis * width / 2.0 - normal() * 0.08,
		axis * width + normal() * 0.16))
	var collider := CollisionShape2D.new()
	collider.name = "Collision"
	var shape := ConvexPolygonShape2D.new()
	shape.points = footprint
	collider.shape = shape
	add_child(collider)
	var shadow := LightOccluder2D.new()
	shadow.name = "Occluder"
	shadow.position = hand_shadow + lift
	shadow.occluder_light_mask = 1 << floor_id
	shadow.occluder = OccluderPolygon2D.new()
	shadow.occluder.polygon = footprint
	add_child(shadow)


func normal() -> Vector2:
	return Vector2(axis.y, axis.x)


func _blocks_feet(at: Vector2) -> bool:
	var ray := Ground.TILES * axis * width / 2.0
	var nearest := Geometry2D.get_closest_point_to_segment(Ground.unproject(at),
		Ground.unproject(-ray), Ground.unproject(ray))
	return nearest.distance_to(Ground.unproject(at)) <= Ground.FEET_RADIUS + 4.0


func _pose_leaf() -> void:
	queue_redraw()


func show_cutaway(value: bool) -> void:
	if cut != value:
		cut = value
		queue_redraw()


func _draw() -> void:
	draw_set_transform(lift)
	for side in [-1, 1]:
		var post: Vector2 = axis * (side * width / 2.0 - 0.07) - normal() * 0.17
		var rect := Rect2(post, axis * 0.14 + normal() * 0.34)
		ART.box(self, rect, 0, 0.22, ART.WOOD)
		if not cut:
			ART.box(self, rect.grow(-0.02), 0.22, HEIGHT, ART.TRIM)
	if cut:
		if not is_open:
			ART.box(self, Rect2(-axis * width / 2.0 - normal() * 0.07, axis * width + normal() * 0.14),
				0, 0.19, ART.WOOD)
		return
	ART.box(self, Rect2(-axis * (width / 2.0 + 0.13) - normal() * 0.18,
		axis * (width + 0.26) + normal() * 0.36), HEIGHT, HEIGHT + 0.14, ART.WOOD)
	if not has_leaf:
		return
	var from := -axis * width / 2.0
	var span := axis
	if is_open:
		from = axis * width / 2.0
		span = normal()
	ART.face(self, from, span, width, HEIGHT, 0, ART.LEAF)

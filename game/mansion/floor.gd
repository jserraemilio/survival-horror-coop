extends Node2D
## Piezas de una planta. El padre aporta solo una traslación al espacio 2D.
const ART := preload("res://game/mansion/surfaces.gd")
const DOOR := preload("res://game/mansion/door_module.gd")
const FURNITURE := preload("res://game/mansion/furniture_catalog.gd")
const HALO := preload("res://art/halo.png")
const THICK := 0.20
const WALL_HEIGHT := 2.8
const FRONT_DIRECTIONS := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]

var floor_id := 0
var lift := Vector2.ZERO
var rooms: Array[Rect2] = []
var room_names: Array[String] = []
var regions: Array[PackedVector2Array] = []
var cuts: Array[Dictionary] = []
var lamps: Array[PointLight2D] = []
var objects: Node2D
var room_art: Dictionary[CanvasItem, PackedInt32Array] = {}
var lamp_rooms: Dictionary[PointLight2D, int] = {}


func _ready() -> void:
	objects = Node2D.new()
	objects.name = "Objects"
	objects.y_sort_enabled = true
	texture_repeat = TEXTURE_REPEAT_ENABLED
	add_child(objects)


func world(tile: Vector2) -> Vector2:
	return position + ART.project(tile)


func tile_at(at: Vector2) -> Vector2:
	return Ground.TILES.affine_inverse() * (at - position)


func room_at(tile: Vector2, inset := 0.0) -> int:
	for i in rooms.size():
		if rooms[i].grow(-inset).has_point(tile):
			return i
	return -1


func _assign_boundary(item: CanvasItem, at: Vector2, span := Vector2.ZERO) -> void:
	# Cada tramo entero pertenece a las estancias que toca, por ambos lados del vano.
	var axis := span.normalized()
	var bounds := Rect2(at + axis * 0.04, span - axis * 0.08).grow(0.02)
	var adjacent := PackedInt32Array()
	for i in rooms.size():
		if rooms[i].intersects(bounds):
			adjacent.append(i)
	room_art[item] = adjacent


func room(title: String, rect: Rect2, material: Texture2D, tint := Color.WHITE) -> void:
	rooms.append(rect)
	room_names.append(title)
	var region := ART.corners(rect)
	for i in region.size():
		region[i] += position
	regions.append(region)
	var period := 4.0 if material == ART.STONE else 8.0
	var surface := _ground_surface(rect, material, Rect2(rect.position / period, rect.size / period), tint, -5)
	room_art[surface] = PackedInt32Array([rooms.size() - 1])


func rug(rect: Rect2, tint := Color.WHITE) -> void:
	var surface := _ground_surface(rect, ART.RUG, Rect2(0, 0, 1, 1), tint, -4)
	room_art[surface] = PackedInt32Array([room_at(rect.get_center())])


func _ground_surface(rect: Rect2, material: Texture2D, uv: Rect2, tint: Color, depth: int) -> Node2D:
	var surface := Node2D.new()
	# Ambas tarimas quedan detrás del mobiliario y de los actores que comparten Y-sort.
	surface.z_index = depth + 2 * floor_id
	surface.position = lift
	add_child(surface)
	surface.draw.connect(func():
		if floor_id == 1 and depth == -5:
			ART.box(surface, rect, -0.18, 0.0, ART.WOOD)
		ART.quad(surface, ART.corners(rect), material, uv, tint)
	)
	return surface


func wall(at: Vector2, axis: Vector2, length: float, fixtures := [], height := WALL_HEIGHT,
		tint := Color.WHITE, parapet := false, backdrop := false, backdrop_depth := -1) -> void:
	var normal := Vector2(axis.y, axis.x)
	var rect := Rect2(at - normal * THICK / 2.0, axis * length + normal * THICK)
	var body := solid("Wall", rect, height)
	_assign_boundary(body, at, axis * length)
	if backdrop:
		body.z_index = backdrop_depth
	cuts.append({"node": body, "at": at, "axis": axis, "length": length, "cut": parapet, "fixed": parapet})
	var cut: Dictionary = cuts[-1]
	body.draw.connect(func():
		body.draw_set_transform(lift - body.position)
		if cut.cut:
			ART.box(body, rect, -0.07, 0.14, ART.TRIM)
			return
		ART.box(body, rect, 0, height, ART.TRIM)
		var front := at + normal * THICK / 2.0
		ART.face(body, front, axis, length, height, 0, ART.PAPER,
			Rect2(at.dot(axis) / 9.0, 0, length / 9.0, 1), tint)
		ART.box(body, rect.grow(0.018), height - 0.045, height, ART.TRIM)
		for fixture in fixtures:
			var start: Vector2 = front + axis * float(fixture[0]) + normal * 0.028
			var texture: Texture2D = fixture[4]
			if texture == ART.SCONCE:
				body.draw_texture(texture, ART.project(start, fixture[2]) - Vector2(9, 3))
			else:
				ART.face(body, start, axis, fixture[1], fixture[3], fixture[2], texture)
				if texture == ART.WINDOW:
					var ledge := Rect2(start - axis * 0.06, axis * (fixture[1] + 0.12) + normal * 0.14)
					ART.box(body, ledge, fixture[2] - 0.06, fixture[2], ART.TRIM)
	)


func corner(at: Vector2, height := WALL_HEIGHT) -> void:
	var post := Rect2(at - Vector2.ONE * 0.125, Vector2.ONE * 0.25)
	var model := Node2D.new()
	model.position = ART.project(at) + lift
	model.z_index = -1
	objects.add_child(model)
	_assign_boundary(model, at)
	cuts.append({"node": model, "at": at, "axis": Vector2.RIGHT, "length": 0.25,
		"cut": false, "fixed": false})
	var cut: Dictionary = cuts[-1]
	model.draw.connect(func():
		model.draw_set_transform(lift - model.position)
		ART.box(model, post, 0, 0.14 if cut.cut else height + 0.015, ART.TRIM)
	)


func arch(at: Vector2, axis: Vector2, width: float) -> void:
	var model := DOOR.new()
	model.position = ART.project(at + axis * width / 2.0)
	model.lift = lift
	model.axis = axis
	model.width = width
	model.collision_layer = 0
	objects.add_child(model)
	_assign_boundary(model, at, axis * width)
	model.is_open = true
	model.has_leaf = false
	cuts.append({"node": model, "at": at, "axis": axis, "length": width, "cut": false, "fixed": false})


func door(at: Vector2, axis: Vector2, width: float, locked: bool) -> StaticBody2D:
	var model := DOOR.new()
	model.name = "Door"
	model.floor_id = floor_id
	model.collision_layer = Ground.solid_mask(floor_id)
	model.lift = lift
	model.position = ART.project(at + axis * width / 2.0)
	model.starts_locked = locked
	model.configure(axis, width, SurvivorPlayer.AIM_ORIGIN)
	objects.add_child(model, true)
	_assign_boundary(model, at, axis * width)
	model.reset_door()
	cuts.append({"node": model, "at": at, "axis": axis, "length": width, "cut": false, "fixed": false})
	return model


func cut_walls(at: Vector2, margin := 0.0) -> void:
	var player_tile := tile_at(at)
	for wall_piece in cuts:
		if wall_piece.fixed:
			continue
		var axis: Vector2 = wall_piece.axis
		var relative: Vector2 = player_tile - wall_piece.at
		var depth := -relative.dot(Vector2(axis.y, axis.x))
		var across := relative.dot(axis) + depth
		var near_edge := 0.04 + (-margin if wall_piece.cut else margin)
		var cut: bool = depth > near_edge and depth < 4.5 and across > -0.5 and across < wall_piece.length + 0.5
		if cut != wall_piece.cut:
			wall_piece.cut = cut
			if wall_piece.node.has_method("show_cutaway"):
				wall_piece.node.show_cutaway(cut)
			else:
				wall_piece.node.queue_redraw()


func solid(title: String, rect: Rect2, height: float, pivot := Vector2.INF) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = title
	body.position = ART.project(rect.get_center() if pivot == Vector2.INF else pivot)
	body.collision_layer = Ground.solid_mask(floor_id)
	objects.add_child(body, true)
	var shape := CollisionPolygon2D.new()
	var local := PackedVector2Array()
	for point in ART.corners(rect):
		local.append(point - body.position)
	shape.polygon = local
	body.add_child(shape)
	if height * -Ground.UP_PER_METER.y >= -SurvivorPlayer.AIM_ORIGIN.y:
		_add_occluder(body, local)
	return body


func _add_occluder(body: StaticBody2D, points: PackedVector2Array) -> void:
	var shadow := LightOccluder2D.new()
	shadow.position = SurvivorPlayer.AIM_ORIGIN + lift
	shadow.occluder_light_mask = 1 << floor_id
	shadow.occluder = OccluderPolygon2D.new()
	shadow.occluder.polygon = points
	body.add_child(shadow)


func place_furniture(title: String, center: Vector2, model: Dictionary, facing: FURNITURE.Facing) -> void:
	var front: Vector2 = FRONT_DIRECTIONS[facing]
	var size := _furniture_tiles(model.footprint, front)
	var footprint := Rect2(center - size / 2.0, size)
	var pivot := center - front * size / 2.0 if model.wall_sort else center
	var body := solid(title, footprint, 0.0, pivot)
	var room := PackedInt32Array([room_at(center)])
	var contact := Node2D.new()
	contact.z_index = -1
	contact.position = lift - body.position
	body.add_child(contact)
	contact.draw.connect(func():
		contact.draw_colored_polygon(ART.corners(footprint.grow(0.06)), Color(0.06, 0.04, 0.035, 0.10))
		contact.draw_colored_polygon(ART.corners(footprint), Color(0.06, 0.04, 0.035, 0.20))
	)
	room_art[contact] = room
	var shadow_size := _furniture_tiles(model.occluder, front)
	if shadow_size != Vector2.ZERO:
		var shadow := PackedVector2Array()
		for point in ART.corners(Rect2(center - shadow_size / 2.0, shadow_size)):
			shadow.append(point - body.position)
		_add_occluder(body, shadow)

	var sheet := AtlasTexture.new()
	sheet.atlas = FURNITURE.ATLAS
	sheet.region = Rect2(facing * FURNITURE.CELL, model.row * FURNITURE.CELL,
		FURNITURE.CELL, FURNITURE.CELL)
	sheet.filter_clip = true
	var sprite := Sprite2D.new()
	sprite.texture = sheet
	sprite.centered = false
	sprite.offset = -FURNITURE.PIVOT
	sprite.position = ART.project(center - pivot) + lift
	body.add_child(sprite)
	room_art[sprite] = room


func _furniture_tiles(size: Vector2, front: Vector2) -> Vector2:
	var tile_meters := Ground.unproject(Ground.TILE_U).length() / Ground.UNITS_PER_METER
	return (Vector2(size.y, size.x) if front.x != 0.0 else size) / tile_meters


func furniture(title: String, rect: Rect2, height: float, texture: Texture2D, offset: Vector2) -> void:
	var body := solid(title, rect, height)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.offset = offset
	sprite.position = lift
	body.add_child(sprite)
	room_art[sprite] = PackedInt32Array([room_at(rect.get_center())])


func crates(rect: Rect2, stacked: bool) -> void:
	var height := 1.32 if stacked else 0.67
	var body := solid("Crates", rect, height)
	room_art[body] = PackedInt32Array([room_at(rect.get_center())])
	body.draw.connect(func():
		body.draw_set_transform(lift - body.position)
		_crate(body, rect, 0, 0.67)
		if stacked:
			_crate(body, rect.grow(-0.10), 0.67, height)
	)


func _crate(canvas: Node2D, rect: Rect2, low: float, high: float) -> void:
	ART.box(canvas, rect, low, high, Color("8f7250"))
	for side in [0.07, 0.25, 0.89]:
		var board := Rect2(rect.position + Vector2(rect.size.x * side, 0.0),
			Vector2(rect.size.x * 0.095, rect.size.y + 0.018))
		ART.box(canvas, board, low + 0.045, high + 0.018, ART.TRIM.lightened(0.20))
	var stencil := ART.project(Vector2(rect.get_center().x, rect.end.y), high - 0.23)
	canvas.draw_line(stencil, stencil + Vector2(5, 2), Color("bfb18c"), 2.0)


func light(at: Vector2, height: float, radius: float, energy: float, tint := Color("ffb260")) -> void:
	var lamp := PointLight2D.new()
	lamp.texture = HALO
	lamp.texture_scale = radius / 128.0
	lamp.position = ART.project(at, height) + lift
	lamp.range_item_cull_mask = 3
	lamp.energy = energy
	lamp.set_meta("room_energy", energy)
	lamp.color = tint
	add_child(lamp)
	lamp_rooms[lamp] = room_at(at)
	if tint.r > tint.b:
		lamp.set_meta("base", energy)
		lamps.append(lamp)

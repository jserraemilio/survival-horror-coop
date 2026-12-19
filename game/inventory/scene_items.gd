extends Node

const MARKER := preload("res://game/inventory/pickup_marker.gd")
const CATALOG := preload("res://game/inventory/item_catalog.gd")
const REACH := 37.0

var hall: Node2D
var rows: Dictionary = {}
var markers: Dictionary = {}
var next_id := 1
var revision := 0

func reset() -> void:
	for id in markers.keys():
		_remove_marker(id)
	rows.clear()
	next_id = 1
	for row in hall.item_spawns():
		add(row[0], row[1], row[2], {}, row[3] if row.size() > 3 else 0)

func add(kind: String, amount: int, at: Vector2, state := {}, floor_id := 0) -> void:
	var row := {"id": next_id, "kind": kind, "count": amount, "at": at, "floor": floor_id, "state": state.duplicate(true)}
	rows[next_id] = row
	_add_marker(row)
	next_id += 1
	revision += 1

func _add_marker(row: Dictionary) -> void:
	var marker := MARKER.new()
	marker.kind = row.kind
	marker.visible = not is_instance_valid(hall.local_player) or hall.point_visible(row.at, row.floor)
	marker.position = row.at + hall.visual_offset(row.at, row.floor)
	marker.z_index = hall.visual_depth(row.floor)
	marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hall.get_node("Objects").add_child(marker)
	markers[row.id] = marker

func _remove_marker(id: int) -> void:
	var marker: Node2D = markers[id]
	marker.hide()
	marker.queue_free()
	markers.erase(id)

func apply(data: Array) -> void:
	for row in data:
		if not markers.has(row.id):
			_add_marker(row)
	var latest := {}
	for row in data:
		latest[row.id] = row
	for id in markers.keys():
		if not latest.has(id):
			_remove_marker(id)
	rows = latest

func refresh_visibility() -> void:
	for id in markers:
		markers[id].visible = hall.point_visible(rows[id].at, rows[id].floor)

func highlight(id: int) -> void:
	for key in markers:
		var marker = markers[key]
		if marker.highlighted != (key == id):
			marker.highlighted = key == id
			marker.queue_redraw()

func accessible(actor: CharacterBody2D, row: Dictionary) -> bool:
	return actor.floor_id == row.get("floor", 0) and Ground.within(actor.position, row.at, REACH) and _clear_line(actor, row.at)

func nearest(actor: CharacterBody2D) -> int:
	var best := REACH
	var result := 0
	for id in rows:
		var row: Dictionary = rows[id]
		var distance := Ground.distance(actor.position, row.at)
		if row.get("floor", 0) == actor.floor_id and Ground.in_range(distance, best) and _clear_line(actor, row.at):
			best = distance
			result = id
	return result

func prompt(id: int) -> String:
	var row: Dictionary = rows[id]
	var definition := CATALOG.get_item(row.kind)
	var quantity := " ×%d" % row.count if row.count > 1 else ""
	return "[E]   Recoger %s%s" % [definition.title.to_lower(), quantity]

func collect(actor: CharacterBody2D, id: int) -> Dictionary:
	var row: Dictionary = rows.get(id, {})
	if row.is_empty() or not accessible(actor, row):
		return {"taken": 0, "message": "El objeto ya no está al alcance."}
	var taken: int = actor.get_node("Combat").inventory.add(row.kind, row.count, row.state)
	if taken == 0:
		return {"taken": 0, "message": "No hay espacio en el inventario."}
	row.count -= taken
	revision += 1
	if row.count > 0:
		return {"taken": taken, "message": "Recogido: %d. Quedan %d en el suelo." % [taken, row.count]}
	_remove_marker(id)
	rows.erase(id)
	return {"taken": taken, "message": "Recogido: %s." % CATALOG.get_item(row.kind).title}

func drop_position(actor: CharacterBody2D) -> Vector2:
	var facing := Ground.unproject(actor.direction).normalized()
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = Ground.footprint(Ground.FEET_RADIUS)
	query.exclude = [actor.get_rid()]
	query.collision_mask = actor.collision_mask | 2
	var space := hall.get_world_2d().direct_space_state
	for distance in [24.0, 34.0]:
		for angle in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, PI, 3.0 * PI / 4.0, -3.0 * PI / 4.0]:
			var at: Vector2 = actor.position + Ground.project(facing.rotated(angle) * float(distance))
			if not hall.contains_floor(at, actor.floor_id) or not _clear_line(actor, at):
				continue
			query.transform = Transform2D(0.0, at)
			if not space.intersect_shape(query, 1).is_empty():
				continue
			var overlap := false
			for row in rows.values():
				if row.get("floor", 0) == actor.floor_id and Ground.distance(at, row.at) < Ground.FEET_RADIUS * 2.0:
					overlap = true
					break
			if not overlap:
				return at
	return Vector2.INF

func _clear_line(actor: CharacterBody2D, at: Vector2) -> bool:
	if at.is_equal_approx(actor.position):
		return true
	var query := PhysicsRayQueryParameters2D.create(actor.position, at, Ground.solid_mask(actor.floor_id), [actor.get_rid()])
	return hall.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

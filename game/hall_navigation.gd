extends Node2D

const CELL := 14.0
const CLEARANCE := 10.0
var floor_outline: PackedVector2Array
var door: StaticBody2D
var grids: Dictionary = {}
var probe := PhysicsShapeQueryParameters2D.new()

func setup(outline: PackedVector2Array, entrance: StaticBody2D) -> void:
	floor_outline = outline
	door = entrance
	var circle := CircleShape2D.new()
	circle.radius = CLEARANCE
	probe.shape = circle
	probe.collision_mask = 1

func update_player_exclusions(players: Array) -> void:
	var excluded: Array[RID] = []
	for actor in players:
		if is_instance_valid(actor):
			excluded.append(actor.get_rid())
	probe.exclude = excluded

func clear_path(from: Vector2, to: Vector2) -> bool:
	probe.transform = Transform2D(0.0, from)
	probe.motion = to - from
	return get_world_2d().direct_space_state.cast_motion(probe)[0] >= 0.999

func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var opened: bool = door.is_open
	if not grids.has(opened):
		grids[opened] = _build_grid()
	var grid: AStarGrid2D = grids[opened]
	var start := _nearest_cell(grid, from)
	var finish := _nearest_cell(grid, to)
	if not grid.region.has_point(start) or not grid.region.has_point(finish):
		return PackedVector2Array()
	return grid.get_point_path(start, finish, true)

func _build_grid() -> AStarGrid2D:
	var bounds := Rect2(floor_outline[0], Vector2.ZERO)
	for vertex in floor_outline:
		bounds = bounds.expand(vertex)
	var first := Vector2i((bounds.position / CELL).floor())
	var last := Vector2i((bounds.end / CELL).ceil())
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(first, last - first + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	probe.motion = Vector2.ZERO
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var id := Vector2i(x, y)
			var point := grid.get_point_position(id)
			probe.transform = Transform2D(0.0, point)
			var inside := Geometry2D.is_point_in_polygon(point, floor_outline)
			grid.set_point_solid(id, not inside or not get_world_2d().direct_space_state.intersect_shape(probe, 1).is_empty())
	return grid

func _nearest_cell(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var origin := Vector2i((point / CELL).round())
	var closest := grid.region.end
	var best := INF
	for y in range(-2, 3):
		for x in range(-2, 3):
			var id := origin + Vector2i(x, y)
			if not grid.region.has_point(id) or grid.is_point_solid(id):
				continue
			var center := grid.get_point_position(id)
			var distance := point.distance_squared_to(center)
			if distance < best and clear_path(point, center):
				best = distance
				closest = id
	return closest

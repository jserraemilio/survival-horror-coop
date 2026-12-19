extends Node2D

# Dos centros libres pueden encerrar una esquina que corta el barrido de los pies.
# Memorizar solo los tramos bloqueados que A* haya intentado usar en cada estado de puerta.
class FloorGrid extends AStarGrid2D:
	var blocked: Dictionary[Vector4i, bool] = {}

	func _compute_cost(a: Vector2i, b: Vector2i) -> float:
		if blocked.has(Vector4i(a.x, a.y, b.x, b.y)):
			return INF
		return Vector2(a).distance_to(Vector2(b))

const CELL := 14.0
const CLEARANCE := 10.0
var floor_regions: Array[PackedVector2Array] = []
var doors: Array[StaticBody2D] = []
var grid: FloorGrid
var grid_doors := ""
var probe := PhysicsShapeQueryParameters2D.new()

func setup(outline: PackedVector2Array, entrance: StaticBody2D) -> void:
	setup_regions([outline], [entrance])

func setup_regions(regions: Array[PackedVector2Array], entrances: Array[StaticBody2D]) -> void:
	floor_regions = regions
	doors = entrances
	probe.shape = Ground.footprint(CLEARANCE)
	probe.collision_mask = 1 | Ground.ENEMY_BARRIER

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

func door_state() -> String:
	var state := ""
	for entrance in doors:
		state += "1" if entrance.is_open else "0"
	return state

func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var state := door_state()
	if grid == null or state != grid_doors:
		grid = _build_grid()
		grid_doors = state
	var start := _nearest_cell(grid, from)
	var finish := _nearest_cell(grid, to)
	if not grid.region.has_point(start) or not grid.region.has_point(finish):
		return PackedVector2Array()
	while true:
		var ids := grid.get_id_path(start, finish, true)
		var path := PackedVector2Array()
		for id in ids:
			var point := grid.get_point_position(id)
			if not path.is_empty() and not clear_path(path[-1], point):
				var prev := ids[path.size() - 1]
				var edge := Vector4i(prev.x, prev.y, id.x, id.y)
				if grid.blocked.has(edge):
					return path
				grid.blocked[edge] = true
				grid.blocked[Vector4i(id.x, id.y, prev.x, prev.y)] = true
				break
			path.append(point)
		if path.size() == ids.size():
			return path
	return PackedVector2Array()

func _build_grid() -> FloorGrid:
	var bounds := Rect2(floor_regions[0][0], Vector2.ZERO)
	for region in floor_regions:
		for vertex in region:
			bounds = bounds.expand(vertex)
	var first := Vector2i((Ground.unproject(bounds.position) / CELL).floor())
	var last := Vector2i((Ground.unproject(bounds.end) / CELL).ceil())
	var grid := FloorGrid.new()
	grid.region = Rect2i(first, last - first + Vector2i.ONE)
	# AStarGrid2D calcula el coste por índices. Solo los puntos de salida se proyectan.
	grid.cell_size = Ground.project(Vector2.ONE * CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	probe.motion = Vector2.ZERO
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var id := Vector2i(x, y)
			var point := grid.get_point_position(id)
			probe.transform = Transform2D(0.0, point)
			var inside := false
			for region in floor_regions:
				if Geometry2D.is_point_in_polygon(point, region):
					inside = true
					break
			grid.set_point_solid(id, not inside or not get_world_2d().direct_space_state.intersect_shape(probe, 1).is_empty())
	return grid

func _nearest_cell(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var origin := Vector2i((Ground.unproject(point) / CELL).round())
	var closest := grid.region.end
	var best := INF
	for y in range(-2, 3):
		for x in range(-2, 3):
			var id := origin + Vector2i(x, y)
			if not grid.region.has_point(id) or grid.is_point_solid(id):
				continue
			var center := grid.get_point_position(id)
			var distance := Ground.distance(point, center)
			if distance < best and clear_path(point, center):
				best = distance
				closest = id
	return closest

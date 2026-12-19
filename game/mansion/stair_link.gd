extends RefCounted
## Un tramo bidireccional con dos zonas de aproximación y dos puntos de llegada.
const ART := preload("res://game/mansion/surfaces.gd")
const REACH := 38.0
const WIDTH := 1.65
const RUN := 3.46
const STEPS := 14
const RISE := 2.85

var from_floor: int
var to_floor: int
var foot: Vector2
var head: Vector2
var lower_arrival: Vector2
var upper_arrival: Vector2


func build(lower: Node2D, lower_edge: Vector2, uphill: Vector2, upper: Node2D,
		upper_edge: Vector2, downhill: Vector2) -> void:
	from_floor = lower.floor_id
	to_floor = upper.floor_id
	foot = lower.world(lower_edge - uphill * 0.21)
	head = upper.world(upper_edge - downhill * 0.21)
	lower_arrival = lower.world(lower_edge - uphill * 0.50)
	upper_arrival = upper.world(upper_edge - downhill * 0.50)
	_build_end(lower, lower_edge, uphill, false)
	_build_end(upper, upper_edge, downhill, true)


func in_reach(actor: SurvivorPlayer) -> bool:
	if actor.floor_id != from_floor and actor.floor_id != to_floor:
		return false
	var at := foot if actor.floor_id == from_floor else head
	if not Ground.within(actor.position, at, REACH):
		return false
	if actor.position.is_equal_approx(at):
		return true
	var query := PhysicsRayQueryParameters2D.create(actor.position, at, 1, [actor.get_rid()])
	return actor.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func prompt(actor: SurvivorPlayer) -> String:
	return "[E]   Subir la escalera" if actor.floor_id == from_floor else "[E]   Bajar la escalera"


func cross(actor: SurvivorPlayer) -> String:
	if not in_reach(actor):
		return ""
	var up := actor.floor_id == from_floor
	var at := upper_arrival if up else lower_arrival
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = Ground.footprint(Ground.FEET_RADIUS + 1)
	query.transform = Transform2D(0.0, at)
	query.collision_mask = 3
	query.exclude = [actor.get_rid()]
	if not actor.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		return "Despeja el desembarco de la escalera."
	actor.arrive(to_floor if up else from_floor, at)
	return ""


func _section(edge: Vector2, direction: Vector2, distance: float, length: float, width: float) -> Rect2:
	var across := Vector2(direction.y, direction.x).abs()
	return Rect2(edge + direction * distance - across * width / 2.0,
		direction * length + across * width).abs()


func _build_end(floor_module: Node2D, edge: Vector2, direction: Vector2, upper: bool) -> void:
	var tread := RUN / STEPS
	var count := 4 if upper else STEPS
	var rect := _section(edge, direction, 0, tread * count + (0.0 if upper else 0.43), WIDTH)
	var body: StaticBody2D = floor_module.solid("Staircase", rect, RISE if not upper else 0.8,
		edge + direction * (tread * count if direction.x + direction.y > 0 else 0))
	body.draw.connect(func():
		body.draw_set_transform(-body.position)
		if not upper:
			var platform := _section(edge, direction, RUN, 0.43, WIDTH)
			ART.box(body, platform, 0, RISE, ART.WOOD)
		for order in count:
			# Pintar de fondo a frente en el plano proyectado.
			var i := order if direction.x + direction.y > 0 else count - 1 - order
			var height := (-i - 1 if upper else i + 1) * RISE / STEPS
			var step := _section(edge, direction, i * tread, tread, WIDTH)
			var bottom := height - RISE / STEPS - 0.04 if upper else 0.0
			ART.box(body, step, bottom, height, Color("7d553a"))
			var carpet := _section(edge, direction, i * tread + 0.015, tread - 0.034, WIDTH * 0.70)
			ART.quad(body, ART.corners(carpet, height + 0.012), ART.RUG,
				Rect2(0, float(i) / count, 1, 1.0 / count), Color("b58072"))
		var across := Vector2(direction.y, direction.x).abs()
		for side in [-1, 1]:
			var rail_start: Vector2 = edge + across * (side * WIDTH / 2.0)
			var rail_end := rail_start + direction * (count * tread - 0.07)
			var first := 0.88
			var last := first + (-1.0 if upper else 1.0) * count * RISE / STEPS
			for i in range(0, count, 2):
				var t := float(i) / count
				var post := Rect2(rail_start.lerp(rail_end, t) - Vector2.ONE * 0.052, Vector2.ONE * 0.104)
				var rise := lerpf(0.0, last - first, t)
				ART.box(body, post, rise, rise + first, ART.WOOD)
			body.draw_line(ART.project(rail_start, first), ART.project(rail_end, last), Color("432e25"), 5.0)
			body.draw_line(ART.project(rail_start, first + 0.03), ART.project(rail_end, last + 0.03),
				Color("a47854"), 1.4)
	)

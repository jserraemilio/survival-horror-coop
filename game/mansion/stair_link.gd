extends RefCounted
## El tramo comparte coordenadas de planta con ambos desembarcos.
const ART := preload("res://game/mansion/surfaces.gd")
const WIDTH := 1.65
const RUN := 3.46
const STEPS := 14
const RISE := 2.85
const TREAD := RUN / STEPS

var foot: Vector2
var head: Vector2
var lower: Node2D
var edge: Vector2
var uphill: Vector2
var across: Vector2
var model: Node2D


func build(floor_module: Node2D, lower_edge: Vector2, axis: Vector2) -> void:
	lower = floor_module
	edge = lower_edge
	uphill = axis
	across = Vector2(axis.y, axis.x).abs()
	foot = lower.world(edge)
	head = lower.world(edge + uphill * RUN)
	model = Node2D.new()
	model.name = "Staircase"
	model.z_index = 1
	model.position = lower.position
	lower.get_parent().add_child(model)

	var steps := Node2D.new()
	model.add_child(steps)
	steps.draw.connect(func():
		for order in STEPS:
			var i := STEPS - 1 - order
			var height := RISE * float(i + 1) / STEPS
			var step := section(i * TREAD, TREAD, WIDTH)
			ART.box(steps, step, 0, height, Color("7d553a"))
			var carpet := section(i * TREAD + 0.015, TREAD - 0.034, WIDTH * 0.70)
			ART.quad(steps, ART.corners(carpet, height + 0.012), ART.RUG,
				Rect2(0, float(i) / STEPS, 1, 1.0 / STEPS), Color("b58072"))
	)

	for side in [-1, 1]:
		var shift: Vector2 = across * (side * WIDTH / 2.0)
		var rail := Node2D.new()
		rail.z_index = 3 if side > 0 else 0
		model.add_child(rail)
		# La barandilla se prolonga bajo el rellano en planta baja.
		var barrier: StaticBody2D = lower.solid("StairRail", section(0, RUN, 0.12, shift), 0.0)
		barrier.collision_layer = 1 | 4 | 8
		lower.solid("StairStringer", section(RUN, 0.64, 0.12, shift), 0.0)
		rail.draw.connect(_draw_rail.bind(rail, shift))
	lower.solid("UnderLanding", section(RUN + 0.22, 0.12, WIDTH), 0.0)
	var enemy_stop: StaticBody2D = lower.solid("StairEntrance", section(-0.02, 0.12, WIDTH), 0.0)
	enemy_stop.collision_layer = Ground.ENEMY_BARRIER


func section(start: float, length: float, width: float, shift := Vector2.ZERO) -> Rect2:
	return Rect2(edge + shift + uphill * start - across * width / 2.0,
		uphill * length + across * width).abs()


func along(at: Vector2) -> float:
	return (lower.tile_at(at) - edge).dot(uphill)


func in_lane(at: Vector2) -> bool:
	return absf((lower.tile_at(at) - edge).dot(across)) < WIDTH / 2.0


func progress(at: Vector2) -> float:
	return clampf(along(at) / RUN, 0.0, 1.0)


func surface(at: Vector2, previous: int) -> int:
	if not in_lane(at):
		return previous
	var distance := along(at)
	if previous == 0 and distance >= RUN:
		return 0
	if previous == 1 and distance <= 0.0:
		return 1
	if distance <= 0.0:
		return 0
	if distance >= RUN:
		return 1
	return Ground.STAIR_FLOOR


func tread_height(t: float) -> float:
	var step := minf(t * STEPS, STEPS - 0.001)
	return RISE / STEPS * (floorf(step) + smoothstep(0.0, 0.43, fposmod(step, 1.0)))


func _draw_rail(rail: Node2D, shift: Vector2) -> void:
	var start := edge + shift
	var end := start + uphill * RUN
	for i in range(0, STEPS + 1, 2):
		var t := float(i) / STEPS
		var point := start.lerp(end, t)
		var post := Rect2(point - Vector2.ONE * 0.055, Vector2.ONE * 0.11)
		var rise := tread_height(t)
		ART.box(rail, post, rise, t * RISE + 0.89, ART.WOOD)
	rail.draw_line(ART.project(start, 0.86), ART.project(end, RISE + 0.86), Color("432e25"), 5.0)
	rail.draw_line(ART.project(start, 0.89), ART.project(end, RISE + 0.89), Color("a47854"), 1.4)

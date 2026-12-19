extends RefCounted
## El tramo comparte coordenadas de planta con ambos desembarcos.
const ART := preload("res://game/mansion/surfaces.gd")
const WIDTH := 1.65
const RUN := 3.46
const STEPS := 14
const RISE := 2.85
const TREAD := RUN / STEPS
const RISER := RISE / (STEPS - 1)
const RAIL_HEIGHT := 0.86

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
	model.y_sort_enabled = true
	model.position = lower.position
	lower.get_parent().add_child(model)

	for i in STEPS:
		var start := i * TREAD
		var back_corner := edge + uphill * (start + TREAD) - across * WIDTH / 2.0
		var tread := _piece("Tread", back_corner)
		tread.draw.connect(_draw_tread.bind(tread, i))

	for side in [-1, 1]:
		var shift: Vector2 = across * (side * WIDTH / 2.0)
		for i in STEPS:
			var start := edge + shift + uphill * (i * TREAD)
			var rail := _piece("Rail", start + uphill * (TREAD * 0.5))
			rail.draw.connect(_draw_rail.bind(rail, start, i))
		var end := edge + shift + uphill * RUN
		var post := _piece("LandingPost", end)
		post.draw.connect(func():
			post.draw_set_transform(-post.position)
			_draw_post(post, end, RISE, RISE + RAIL_HEIGHT + 0.04)
		)
		# La barandilla se prolonga bajo el rellano en planta baja.
		var barrier: StaticBody2D = lower.solid("StairRail", section(0, RUN, 0.12, shift), 0.0)
		barrier.collision_layer = 1 | 4 | 8
		lower.solid("StairStringer", section(RUN, 0.64, 0.12, shift), 0.0)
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
	# El pie se asienta sobre la huella y salva el borde al cruzarlo en ambos sentidos.
	var step := clampf(t * STEPS - 0.8, 0.0, STEPS - 1.0)
	return RISER * (floorf(step) + smoothstep(0.0, 0.4, fposmod(step, 1.0)))


func _piece(title: String, pivot: Vector2) -> Node2D:
	var piece := Node2D.new()
	piece.name = title
	# Godot compara este apoyo en planta con los pies de los actores.
	piece.position = ART.project(pivot)
	model.add_child(piece, true)
	return piece


func _draw_tread(tread: Node2D, i: int) -> void:
	tread.draw_set_transform(-tread.position)
	var distance := i * TREAD
	var top := i * RISER
	ART.box(tread, section(distance, TREAD, WIDTH), maxf(top - RISER, -0.07), top, Color("7d553a"))
	var carpet := section(distance + 0.015, TREAD - 0.034, WIDTH * 0.70)
	ART.quad(tread, ART.corners(carpet, top + 0.012), ART.RUG,
		Rect2(0, float(i) / STEPS, 1, 1.0 / STEPS), Color("b58072"))


func _draw_rail(rail: Node2D, start: Vector2, i: int) -> void:
	rail.draw_set_transform(-rail.position)
	var end := start + uphill * TREAD
	var top := RAIL_HEIGHT + RISE * float(i) / STEPS
	var next_top := RAIL_HEIGHT + RISE * float(i + 1) / STEPS
	var stringer := i * RISER - 0.04
	var next_stringer := mini(i + 1, STEPS - 1) * RISER - 0.04
	rail.draw_colored_polygon(PackedVector2Array([
		ART.project(start, stringer), ART.project(end, next_stringer),
		ART.project(end, next_stringer - 0.10), ART.project(start, stringer - 0.10),
	]), ART.WOOD.darkened(0.18))
	if i % 2 == 0:
		_draw_post(rail, start, i * RISER, top + 0.04)
	rail.draw_line(ART.project(start, top), ART.project(end, next_top), Color("432e25"), 4.0)
	rail.draw_line(ART.project(start, top + 0.025), ART.project(end, next_top + 0.025), Color("a47854"), 1.2)


func _draw_post(rail: Node2D, at: Vector2, low: float, high: float) -> void:
	var rect := Rect2(at - Vector2.ONE * 0.055, Vector2.ONE * 0.11)
	ART.box(rail, rect, low, high, ART.WOOD)

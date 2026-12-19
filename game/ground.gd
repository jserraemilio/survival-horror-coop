class_name Ground
extends RefCounted
## Planta 2:1. Posiciones de nodos, entradas y mensajes ENet en píxeles lógicos.
## Longitudes y velocidades en planta, con los ejes alineados con la pantalla.

const UNITS_PER_METER := 43.0
const PROJECTION := Vector2(1.0, 0.5)
const FEET_RADIUS := 9.0
const TILE_U := Vector2(32, 32) * PROJECTION
const TILE_V := Vector2(-32, 32) * PROJECTION
const TILES := Transform2D(TILE_U, TILE_V, Vector2.ZERO)
const UP_PER_METER := Vector2.UP * (UNITS_PER_METER * cos(PI / 6))
const STAIR_FLOOR := 2
const ENEMY_BARRIER := 16


static func solid_mask(floor_id: int) -> int:
	# Cada superficie transitable tiene una capa de física.
	return 1 << (floor_id + 1) if floor_id > 0 else 1


static func project(world: Vector2) -> Vector2:
	return world * PROJECTION


static func unproject(screen: Vector2) -> Vector2:
	return screen / PROJECTION


static func distance(a: Vector2, b: Vector2) -> float:
	return unproject(b - a).length()


## Los Vector2 redondean al proyectar y restar posiciones, sobre todo en diagonales.
static func in_range(length: float, limit: float, inclusive := true) -> bool:
	return inclusive if is_equal_approx(length, limit) else length < limit


static func within(a: Vector2, b: Vector2, reach: float, inclusive := true) -> bool:
	return in_range(distance(a, b), reach, inclusive)


## Conserva el rumbo de pantalla y aplica la longitud en planta.
static func along(heading: Vector2, length: float) -> Vector2:
	return project(unproject(heading).normalized() * length)


## Un círculo en planta se proyecta como una elipse. Evita escalar CollisionShape2D.
static func footprint(radius: float) -> ConvexPolygonShape2D:
	var points := PackedVector2Array()
	for i in 32:
		points.append(project(Vector2.from_angle(TAU * i / 32.0) * radius))
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	return shape


## Godot barre la huella proyectada. Deslizar en pantalla sesgaría las paredes oblicuas.
static func move(body: CharacterBody2D, delta: float) -> Vector2:
	var start := body.position
	var motion := body.velocity * delta
	for i in body.max_slides:
		var hit := body.move_and_collide(motion, false, body.safe_margin)
		if hit == null:
			break
		# La normal se transforma con la traspuesta de la proyección.
		var normal := (hit.get_normal() * PROJECTION).normalized()
		var remainder := unproject(hit.get_remainder()).slide(normal)
		body.velocity = project(unproject(body.velocity).slide(normal))
		if remainder.is_zero_approx() or remainder.dot(unproject(motion)) <= 0.0:
			break
		motion = project(remainder)
	return body.position - start

extends SceneTree

const DT := 1.0 / 60.0
# Zona sin obstáculos fuera del decorado. Los rayos usan los cuerpos reales de la partida.
const ORIGIN := Vector2(1024, 0)
var hall
var player: SurvivorPlayer
var enemy
var failures := 0
var index := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("Dirección %d · %s" % [index, label])


func run() -> void:
	hall = preload("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	player = hall.local_player
	enemy = hall.enemy
	player.set_physics_process(false)
	hall.session.set_physics_process(false)
	await physics_frame
	check(Ground.UNITS_PER_METER == 43.0, "Escala de los atlas")
	for i in 8:
		index = i
		var axis := Vector2.from_angle(i * PI / 4.0)
		# Referencia independiente de la función que se está comprobando.
		var unit := axis * Vector2(1, 0.5)
		check(Ground.project(axis).is_equal_approx(unit) and Ground.unproject(unit).is_equal_approx(axis),
				"Proyección e inversa")
		check(absf(Ground.distance(ORIGIN, ORIGIN + unit * 43) - 43) < 0.001, "Un metro")
		await test_motion(unit)
		await test_combat(unit)
		test_interactions(unit)
		print("Dirección ", i, " · comprobada")
	test_navigation()
	await test_collisions()
	await test_wall_slide()
	print("Fallos de distancias: ", failures)
	hall.queue_free()
	await process_frame
	quit(1 if failures else 0)


func test_motion(unit: Vector2) -> void:
	var heading := unit.normalized()
	enemy.reset_encounter(ORIGIN)
	player.reset_encounter(ORIGIN + unit * 100, -heading)
	await physics_frame
	for tick in 15:
		enemy.step(DT, [player])
	check(enemy.position.distance_to(ORIGIN + unit * 42 * 0.25) < 0.002, "Persecución a 42 u/s")
	enemy.state = enemy.State.SWING
	enemy.attack_left = enemy.attack_active
	var start: Vector2 = enemy.position
	for tick in 6:
		enemy.step(DT, [player])
	check(enemy.position.distance_to(start + unit * 6.2) < 0.002, "Embestida a 62 u/s")
	for strength in [1.0, player.combat.aiming_speed]:
		player.velocity = Vector2.ZERO
		var intent := heading * float(strength)
		player.apply_motion(intent, heading, DT)
		check(player.velocity.distance_to(unit * player.ACCELERATION * DT) < 0.001, "Aceleración")
		for tick in 8:
			player.apply_motion(intent, heading, DT)
		start = player.position
		for tick in 15:
			player.apply_motion(intent, heading, DT)
		check(player.position.distance_to(start + unit * 114 * strength * 0.25) < 0.003,
				"Marcha normal o apuntando")
		for tick in 8:
			player.apply_motion(Vector2.ZERO, heading, DT)
		check(player.velocity.is_zero_approx(), "Frenado")


func test_combat(unit: Vector2) -> void:
	for side in [-1, 1]:
		player.reset_encounter(ORIGIN, unit)
		enemy.reset_encounter(ORIGIN + unit * (320 + 9 + side))
		await physics_frame
		hall.session._combat_action(player, true, false, unit)
		check((enemy.health < enemy.max_health) == (side < 0), "Extremo del rayo contra la huella")
	for side in [-1, 0, 1]:
		var inside: bool = side <= 0
		player.reset_encounter(ORIGIN, unit)
		enemy.reset_encounter(ORIGIN)
		enemy.hear(ORIGIN + unit * (340 + side))
		check((enemy.memory > 0) == (side < 0), "Oído")
		player.position = ORIGIN + unit * (170 + side)
		check(enemy.can_see(player) == inside, "Visión")
		player.position = ORIGIN + unit * (24 + side)
		await physics_frame
		enemy.step(DT, [player])
		check((enemy.state == enemy.State.WINDUP) == inside, "Inicio del ataque")
		enemy.position = ORIGIN
		enemy.facing = unit.normalized()
		enemy._try_hit([player])
		check(enemy.landed == inside, "Alcance del golpe")
		if inside:
			var arc: PackedVector2Array = enemy.warning_arc.points
			check(arc.size() == 13 and arc[6].distance_to(unit * 24) < 0.001, "El aviso marca el alcance físico")
		enemy.landed = false
		var axis := (unit * Vector2(1, 2)).rotated(deg_to_rad(60 + side))
		player.position = ORIGIN + axis * Vector2(1, 0.5) * 22
		enemy._try_hit([player])
		check(enemy.landed == inside, "Apertura del golpe en planta")


func test_interactions(unit: Vector2) -> void:
	player.reset_encounter(Vector2.ZERO, unit)
	var drop: Vector2 = hall.scene_items.drop_position(player)
	check(drop.distance_to(unit * 24) < 0.001, "Soltar en el rumbo elegido")
	var companion: SurvivorPlayer = hall.spawn_player(2, ORIGIN, false)
	companion.set_life(PlayerCombat.Life.INCAPACITATED, 40)
	for side in [-1, 0, 1]:
		var inside: bool = side <= 0
		player.position = hall.door.position + unit * (57 + side)
		check(hall.door.in_reach(player) == inside, "Puerta")
		player.position = ORIGIN + unit * (42 + side)
		check(hall.session.survival.can_revive(player, companion) == inside, "Reanimación")
		player.position = Vector2.ZERO
		check(hall.scene_items.accessible(player, {"at": unit * (37 + side)}) == inside, "Recogida")
	companion.free()


func test_navigation() -> void:
	var nav = enemy.navigation
	nav.update_player_exclusions([player])
	for i in 8:
		index = i
		var cell := Vector2.from_angle(i * PI / 4.0).round()
		var step := cell * Vector2(14, 7)
		var path: PackedVector2Array = nav.find_path(Vector2.ZERO, step * 3)
		check(path.size() == 4 and path[0] == Vector2.ZERO and path[-1] == step * 3,
				"Ruta recta de tres celdas")
		for n in range(1, path.size()):
			check(path[n] - path[n - 1] == step, "Paso de A* en planta")


func test_collisions() -> void:
	var obstacle: SurvivorPlayer = hall.spawn_player(2, ORIGIN, false)
	await physics_frame
	for i in 8:
		index = i
		var unit := Vector2.from_angle(i * PI / 4.0) * Vector2(1, 0.5)
		for actor in [player, enemy]:
			actor.position = ORIGIN + unit * 40
			var hit: KinematicCollision2D = actor.move_and_collide(-unit * 40, true)
			check(hit != null and hit.get_collider() == obstacle
					and absf(Ground.unproject(hit.get_travel()).length() - 22) < 0.35,
					"Contacto a dos radios de pies")
			actor.position = Vector2.ZERO
	obstacle.free()


func test_wall_slide() -> void:
	var wall := StaticBody2D.new()
	wall.position = ORIGIN
	var edge := SegmentShape2D.new()
	edge.a = Vector2(-60, -30)
	edge.b = Vector2(60, 30)
	var collider := CollisionShape2D.new()
	collider.shape = edge
	wall.add_child(collider)
	hall.add_child(wall)
	await physics_frame
	# Contra una pared a 45° en planta, la componente tangencial se conserva.
	for direction in [Vector2.RIGHT, Vector2.UP]:
		var normal := Vector2(-1, 1).normalized()
		player.position = ORIGIN + Ground.project(normal * 15)
		player.velocity = Ground.project(direction * 60)
		var travel := Ground.unproject(Ground.move(player, 0.5))
		check(absf(travel.dot(normal) + 6.0) < 0.35
				and travel.slide(normal).distance_to((direction * 30).slide(normal)) < 0.1,
				"Deslizamiento por una pared 2:1")

extends SceneTree
var failures := 0
var cues: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("OK ", message)

func run() -> void:
	var hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	hall.feedback_played.connect(func(kind): cues.append(kind))
	var session = hall.get_node("Session")
	var player = hall.local_player
	var enemy = hall.enemy
	player.set_physics_process(false)
	session.set_physics_process(false)
	await physics_frame
	var c = player.get_node("Combat")
	player.position = Vector2(0, -235)
	enemy.position = Vector2(0, -300)
	player.face(Vector2.UP)
	await physics_frame
	check(enemy.can_see(player), "Visión directa")
	hall.door.set_open(false)
	player.position = Vector2(0, -120)
	enemy.position = Vector2(0, -185)
	await physics_frame
	check(not enemy.can_see(player), "Puerta cerrada bloquea visión")
	player.face(Vector2.UP)
	session._combat_action(player, true, false)
	check(enemy.health == 100, "Puerta cerrada bloquea disparo")
	c.inventory.set_magazine(6)
	c.cooldown = 0.0
	player.position = Vector2(0, -235)
	enemy.position = Vector2(0, -300)
	await physics_frame
	player.face(Vector2.RIGHT)
	var aim: Vector2 = player.aim_from_cursor(enemy.global_position + enemy.BODY_HEIGHT).normalized()
	session._combat_action(player, true, false, aim)
	check(c.magazine == 5 and enemy.health == 65, "Disparo confirmado con trayectoria separada")
	check(player.direction == Vector2.RIGHT and player.body.action == SurvivorAnimation.Action.SHOOT,
		"El retroceso animado conserva la orientación del jugador")
	player.face(Vector2.UP)
	var flashes := 0
	for node in hall.combat_feedback.get_children():
		if node is Polygon2D:
			flashes += 1
	check(flashes >= 2, "Destellos de disparo e impacto")
	if DisplayServer.get_name() != "headless":
		var sounds := 0
		for node in hall.combat_feedback.get_children():
			if node is AudioStreamPlayer and node.playing:
				sounds += 1
		check(sounds >= 2, "Audio de disparo e impacto iniciado")
	session._combat_action(player, true, false)
	check(c.magazine == 5, "Cadencia")
	c.tick(0.7)
	session._combat_action(player, true, false)
	c.tick(0.7)
	session._combat_action(player, true, false)
	check(enemy.health == 0, "Muerte")
	session._combat_action(player, false, true)
	session._tick_combat(player, 2.1)
	check(c.magazine == 6 and c.reserve == 15, "Recarga con reserva")
	check(cues.count("reload_start") == 1 and cues.count("reload_done") == 1, "Inicio y fin de recarga se distinguen")
	c.inventory.set_magazine(0)
	c.inventory.consume("ammo", c.reserve)
	c.reload()
	check(not c.fire() and c.reload_left <= 0, "Munición agotada")
	check(session._combat_action(player, true, false) == "dry", "Clic de cargador vacío")
	enemy.reset_encounter(Vector2(0, -284))
	player.position = Vector2(0, -274)
	c.health = 100
	await physics_frame
	enemy.step(1.0 / 60.0, [player])
	check(enemy.state == enemy.State.WINDUP and c.health == 100, "El enemigo avisa antes de golpear")
	player.position = Vector2(54, -274)
	for i in 55:
		enemy.step(1.0 / 60.0, [player])
		await physics_frame
	check(enemy.state == enemy.State.RECOVERY and c.health == 100, "El movimiento esquiva el golpe y deja al enemigo recuperándose")
	enemy.reset_encounter(Vector2(0, -284))
	player.position = Vector2(0, -274)
	await physics_frame
	for i in 55:
		enemy.step(1.0 / 60.0, [player])
		await physics_frame
	check(c.health == 75, "El ataque acierta una vez si el jugador sigue en alcance")
	enemy.reset_encounter(Vector2(100, -300))
	enemy.hear(Vector2(-100, -300))
	check(enemy.state == enemy.State.INVESTIGATE, "Investigación por ruido")
	hall.door.set_open(true)
	enemy.reset_encounter(Vector2(0, -185))
	player.position = Vector2(0, -105)
	c.health = 100
	await physics_frame
	for i in 120:
		enemy.step(1.0 / 60.0, [player])
		await physics_frame
	check(enemy.position.y > -150, "Persecución a través de la puerta")
	enemy.reset_encounter(Vector2(72, -256))
	player.position = Vector2(72, -133)
	hall.door.set_open(false)
	await physics_frame
	enemy.hear(player.position)
	for i in 100:
		enemy.step(1.0 / 60.0, [player])
		await physics_frame
	check(enemy.position.y < -160, "El recorrido respeta el cierre de la puerta")
	hall.door.set_open(true)
	await physics_frame
	enemy.hear(player.position)
	for i in 330:
		enemy.step(1.0 / 60.0, [player])
		await physics_frame
	check(enemy.position.y > -151, "El enemigo encuentra el paso estrecho desde un lateral")
	enemy.reset_encounter(Vector2(80, 35))
	player.position = Vector2(203, 35)
	await physics_frame
	check(not enemy.can_see(player), "La mesa oculta al jugador")
	enemy.hear(player.position)
	for i in 235:
		enemy.step(1.0 / 60.0, [player])
		await physics_frame
	check(enemy.position.x > 155, "El enemigo rodea la mesa siguiendo el ruido")
	print("Fallos combate: ", failures)
	await create_timer(0.3).timeout
	hall.queue_free()
	await process_frame
	quit(1 if failures else 0)

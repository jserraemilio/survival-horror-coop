extends SceneTree
var failures := 0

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
	c.magazine = 6
	c.cooldown = 0.0
	player.position = Vector2(0, -235)
	enemy.position = Vector2(0, -300)
	await physics_frame
	session._combat_action(player, true, false)
	check(c.magazine == 5 and enemy.health == 65, "Disparo y daño")
	var flashes := 0
	for node in hall.get_node("Objects").get_children():
		if node is Polygon2D:
			flashes += 1
	check(flashes >= 2, "Destellos de disparo e impacto")
	if DisplayServer.get_name() != "headless":
		var sounds := 0
		for node in hall.get_children():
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
	c.reload()
	c.tick(2.1)
	check(c.magazine == 6 and c.reserve == 15, "Recarga con reserva")
	c.magazine = 0
	c.reserve = 0
	c.reload()
	check(not c.fire() and c.reload_left <= 0, "Munición agotada")
	enemy.health = 100
	enemy.collision_layer = 2
	enemy.collision_mask = 1
	enemy.position = player.position + Vector2(0, -20)
	enemy.step(0.1, [player])
	check(c.health == 75, "Ataque y daño al jugador")
	enemy.position = Vector2(100, -300)
	enemy.hear(Vector2(-100, -300))
	check(enemy.state == enemy.State.INVESTIGATE, "Investigación por ruido")
	hall.door.set_open(true)
	enemy.position = Vector2(0, -185)
	player.position = Vector2(0, -105)
	c.health = 100
	await physics_frame
	for i in 65:
		enemy.step(1.0 / 60.0, [player])
		await physics_frame
	check(enemy.position.y > -150, "Persecución a través de la puerta")
	print("Fallos combate: ", failures)
	await create_timer(0.3).timeout
	hall.queue_free()
	await process_frame
	quit(1 if failures else 0)

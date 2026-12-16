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
	var player = hall.local_player
	var enemy = hall.enemy
	var session = hall.get_node("Session")
	player.set_physics_process(false)
	session.set_physics_process(false)
	enemy.position = Vector2(0, -280)
	var offsets := [Vector2(70, 0), Vector2(-70, 0), Vector2(0, 60), Vector2(0, -60), Vector2(65, 50), Vector2(-65, 50), Vector2(65, -50), Vector2(-65, -50)]
	for offset in offsets:
		for height in [-42, -25, -5]:
			player.position = enemy.position + offset
			player.velocity = Vector2.ZERO
			enemy.health = 100
			enemy.collision_layer = 2
			var c = player.get_node("Combat")
			c.inventory.set_magazine(6)
			c.cooldown = 0.0
			await physics_frame
			var cursor: Vector2 = enemy.global_position + Vector2(0, height)
			player.face(player.aim_from_cursor(cursor))
			session._combat_action(player, true, false)
			check(enemy.health == 65, "Impacto desde %s al cuerpo %d" % [offset, height])
	player.position = Vector2(-70, -280)
	enemy.health = 100
	var c = player.get_node("Combat")
	c.cooldown = 0.0
	await physics_frame
	player.face(player.aim_from_cursor(enemy.global_position + Vector2(0, -70)))
	session._combat_action(player, true, false)
	check(enemy.health == 100, "Disparo fuera del cuerpo falla")
	hall.door.set_open(false)
	enemy.health = 100
	player.position = Vector2(0, -120)
	enemy.position = Vector2(0, -185)
	c.cooldown = 0.0
	await physics_frame
	player.face(player.aim_from_cursor(enemy.global_position + Vector2(0, -42)))
	session._combat_action(player, true, false)
	check(enemy.health == 100, "La puerta sigue bloqueando el disparo")
	print("Fallos de apuntado: ", failures)
	await create_timer(0.3).timeout
	hall.queue_free()
	await process_frame
	quit(1 if failures else 0)

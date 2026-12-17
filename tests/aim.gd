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
			enemy.reset_encounter(Vector2(0, -280))
			enemy.facing = offset.normalized()
			enemy._update_pose()
			var c = player.get_node("Combat")
			c.inventory.set_magazine(6)
			c.cooldown = 0.0
			await physics_frame
			var cursor := opaque_target(enemy.body, height)
			var aim: Vector2 = player.aim_from_cursor(cursor)
			check(aim.is_equal_approx(enemy.global_position - player.global_position),
				"La silueta visible redirige el apuntado desde %s a altura %d" % [offset, height])
			player.face(aim)
			session._combat_action(player, true, false)
			check(enemy.health == 65, "Impacto desde %s al cuerpo %d" % [offset, height])
	player.position = Vector2(-70, -280)
	enemy.health = 100
	var c = player.get_node("Combat")
	c.cooldown = 0.0
	await physics_frame
	player.face(player.aim_from_cursor(enemy.global_position + Vector2(0, -95)))
	session._combat_action(player, true, false)
	check(enemy.health == 100, "Disparo fuera del cuerpo falla")
	hall.door.set_open(false)
	enemy.health = 100
	player.position = Vector2(0, -120)
	enemy.position = Vector2(0, -185)
	c.cooldown = 0.0
	await physics_frame
	var target := opaque_target(enemy.body, -42)
	player.face(player.aim_from_cursor(target))
	session._combat_action(player, true, false)
	check(enemy.health == 100, "La puerta sigue bloqueando el disparo")
	print("Fallos de apuntado: ", failures)
	await create_timer(0.3).timeout
	hall.queue_free()
	await process_frame
	quit(1 if failures else 0)

func opaque_target(body: AnimatedSprite2D, height: int) -> Vector2:
	var frame: AtlasTexture = body.sprite_frames.get_frame_texture(body.animation, body.frame)
	var image := frame.atlas.get_image()
	var top_left := body.offset - frame.region.size * 0.5
	var preferred := Vector2i(frame.region.size.x / 2.0, height - top_left.y)
	var closest := Vector2i.ZERO
	var distance := INF
	for y in range(maxi(0, preferred.y - 5), mini(int(frame.region.size.y), preferred.y + 6)):
		for x in int(frame.region.size.x):
			var pixel := Vector2i(x, y)
			var source := Vector2i(frame.region.position) + pixel
			var d := Vector2(pixel - preferred).length_squared()
			if d < distance and image.get_pixelv(source).a >= 0.5:
				closest = pixel
				distance = d
	assert(distance < INF)
	return body.to_global(top_left + Vector2(closest) + Vector2(0.5, 0.5))

extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	AudioServer.set_bus_volume_linear(0, 0.5)
	var menu = load("res://game/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	assert(is_equal_approx(menu.volume.value, 50.0))
	menu.volume.value = 25
	assert(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.25))
	menu.mute.button_pressed = true
	assert(AudioServer.is_bus_mute(0))
	menu.mute.button_pressed = false
	assert(not AudioServer.is_bus_mute(0))
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/menu.png")
	menu.queue_free()
	await process_frame
	var room = load("res://game/hall.tscn").instantiate()
	root.add_child(room)
	await process_frame
	var options = room.get_node("Options")
	assert(is_equal_approx(options.slider.value, 25.0))
	print("OK volumen inicial, ajuste, silencio y transferencia a partida")
	var actor = room.local_player
	actor.set_physics_process(false)
	var combat = actor.get_node("Combat")
	actor.position = Vector2(30, 25)
	combat.health = 0
	combat.inventory.set_magazine(1)
	combat.inventory.consume("ammo", combat.reserve - 2)
	combat.reload_left = 1.0
	actor.torch.visible = false
	room.enemy.hurt(room.enemy.max_health)
	room.door.set_open(true)
	options.muted.button_pressed = true
	options.panel.show()
	var restart: Button = options.panel.find_child("RestartEncounter", true, false)
	assert(not restart.disabled)
	restart.pressed.emit()
	await physics_frame
	await physics_frame
	assert(actor.position == Vector2(-56, -6) and actor.torch.visible)
	assert(combat.health == combat.max_health and combat.magazine == combat.magazine_size)
	assert(combat.reserve == combat.reserve_start and combat.reload_left <= 0.0)
	assert(room.enemy.health == room.enemy.max_health and room.enemy.collision_layer == 2)
	assert(not room.door.is_open and not options.panel.visible)
	assert(AudioServer.is_bus_mute(0) and is_equal_approx(options.slider.value, 25.0))
	print("OK reinicio individual tras eliminar a la criatura, con sonido intacto")
	quit()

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
	assert(is_equal_approx(room.get_node("Options").slider.value, 25.0))
	print("OK volumen inicial, ajuste, silencio y transferencia a partida")
	quit()

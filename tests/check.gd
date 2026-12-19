extends SceneTree

var failures := 0
var room
var actor
var door


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("OK  ", label)


func walk(actions: Array, ticks: int) -> void:
	for action in actions:
		Input.action_press(action)
	for tick in ticks:
		await physics_frame
	for action in actions:
		Input.action_release(action)
	for tick in 9:
		await physics_frame


func capture(label: String, target: Vector2) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	actor.set_physics_process(false)
	actor.face(target * 100.0)
	actor.reset_physics_interpolation()
	for i in 4:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "res://.godot/%s.png" % label
	check(image.save_png(path) == OK, path)
	actor.set_physics_process(true)


func sample_light(point: Vector2) -> float:
	for i in 3:
		await RenderingServer.frame_post_draw
	var pixel := Vector2i(root.get_final_transform() * root.get_canvas_transform() * point)
	return root.get_texture().get_image().get_pixelv(pixel).get_luminance()


func check_shadow() -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	actor.set_physics_process(false)
	actor.position = Vector2(-254, 14)
	actor.reset_physics_interpolation()
	actor.torch.rotation = 0
	var blocker: LightOccluder2D = room.get_node("Objects/Chair/Shadow")
	var behind := Vector2(-111, -27)
	var shadowed := await sample_light(behind)
	blocker.visible = false
	var lit := await sample_light(behind)
	blocker.visible = true
	print("Luz tras el sillón con oclusión / sin oclusión: ", shadowed, " / ", lit)
	check(lit > shadowed + 0.08, "El sillón proyecta sombra")
	actor.set_physics_process(true)


func run() -> void:
	room = preload("res://game/hall.tscn").instantiate()
	root.add_child(room)
	actor = room.local_player
	door = room.door
	await physics_frame
	await physics_frame
	check(root.get_camera_2d() == actor.get_node("Camera"), "Cámara local")
	check(room.get_node("Objects").y_sort_enabled, "Orden por profundidad")
	actor.face(Vector2(-30, 45))
	check(actor.direction.is_equal_approx(Vector2(-30, 45).normalized()), "Apuntar en diagonal")
	for action in ["walk_up", "walk_left", "walk_down", "walk_right", "interact", "flashlight"]:
		check(not InputMap.action_get_events(action).is_empty(), "Tecla para " + action)
	await capture("start", Vector2(1, 0.26))
	var spawn: Vector2 = actor.position
	await walk(["walk_right", "walk_down"], 25)
	var offset: Vector2 = actor.position - spawn
	check(offset.x > 20 and absf(offset.x - offset.y) < 0.1, "Movimiento diagonal")
	check(actor.velocity.is_zero_approx(), "Frenado")
	check(door.prompt(actor).is_empty(), "Sin aviso fuera de alcance")
	await walk(["interact"], 2)
	check(not door.is_open, "Interacción fuera de alcance")
	await walk(["flashlight"], 2)
	check(not actor.torch.visible, "Apagar linterna")
	await walk(["flashlight"], 2)
	check(actor.torch.visible and actor.torch.shadow_enabled, "Luz con sombras")
	await check_shadow()
	actor.position = Vector2(0, 32)
	await walk(["walk_right"], 76)
	check(actor.position.x > 87 and actor.position.x < 99, "Bloqueo de la mesa")
	actor.position = Vector2(0, 90)
	await walk(["walk_down"], 85)
	check(absf(actor.position.y - 161.5) < 1, "Colisión con la pared")
	actor.position = Vector2(0, -90)
	await walk(["walk_up"], 76)
	check(absf(actor.position.y + 151.5) < 1, "Puerta cerrada sólida")
	check(not door.prompt(actor).is_empty(), "Aviso cerca de la puerta")
	actor.get_node("Combat").inventory.add("key", 1)
	await walk(["interact"], 2)
	check(door.is_open and door.get_node("Collision").disabled and not door.get_node("Occluder").visible, "Apertura y oclusión")
	await walk(["interact"], 2)
	check(door.is_open, "Impedir cierre en el umbral")
	await walk(["walk_up"], 30)
	check(actor.position.y < -175 and actor.position.y > -210, "Atravesar la puerta y llegar al rellano")
	await capture("landing", Vector2.DOWN)
	await walk(["interact"], 2)
	check(not door.is_open and door.get_node("Occluder").visible, "Cerrar desde el rellano")
	await walk(["interact"], 2)
	await walk(["walk_down"], 45)
	check(actor.position.y > -145, "Regresar al vestíbulo")
	var other = room.spawn_player(2, Vector2(0, -160), false)
	await walk(["interact"], 2)
	check(door.is_open and not other.get_node("Camera").enabled, "Segundo actor sin cámara local y umbral protegido")
	print("Fallos: ", failures)
	quit(1 if failures else 0)

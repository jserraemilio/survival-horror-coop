extends SceneTree

const MANSION := preload("res://game/mansion/mansion.tscn")
var hall
var session
var actor: SurvivorPlayer
var args := OS.get_cmdline_user_args()
var capture := "--capture" in args
var failures := 0
var child := 0


func _initialize() -> void:
	create_timer(42.0).timeout.connect(func():
		if child > 0 and OS.is_process_running(child):
			OS.kill(child)
		push_error("Tiempo agotado verificando la mansión")
		quit(1))
	run.call_deferred()


func check(ok: bool, subject: String) -> void:
	if ok:
		print("OK  ", subject)
	else:
		failures += 1
		push_error(subject)


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


func until(predicate: Callable, subject: String, limit := 240) -> bool:
	for i in limit:
		if predicate.call():
			check(true, subject)
			return true
		await physics_frame
	check(false, subject)
	return false


func run() -> void:
	root.add_child(MANSION.instantiate())
	hall = root.get_node("Hall")
	session = hall.session
	actor = hall.local_player
	actor.set_physics_process(false)
	await ticks(3)
	if session.hosting:
		await host()
	elif "--local-client" in args:
		await guest()
	elif capture:
		await gallery()
	else:
		await solo()
	print("Fallos mansión: ", failures)
	quit(1 if failures else 0)


func tile(uv: Vector2, floor_id := 0) -> Vector2:
	return hall.floors[floor_id].world(uv)


func walk(uv: Vector2) -> void:
	var target := tile(uv, actor.floor_id)
	for i in 200:
		var difference := target - actor.position
		if Ground.distance(target, actor.position) < 6.5:
			break
		actor.controls.emit(difference.normalized(), actor.direction, false, false)
		await physics_frame
	actor.controls.emit(Vector2.ZERO, actor.direction, false, false)
	check(Ground.distance(target, actor.position) < 11.0, "Caminar hasta " + str(uv))


func use() -> void:
	actor.controls.emit(Vector2.ZERO, actor.direction, false, true)


func solo() -> void:
	var entrance: StaticBody2D = hall.doors[0]
	var library: StaticBody2D = hall.doors[1]
	var enemy: CharacterBody2D = hall.enemy
	var nav: Node2D = enemy.navigation
	var path: PackedVector2Array = nav.find_path(tile(Vector2(11.9, 0.3)), tile(Vector2(13.9, 7.7)))
	check(path.is_empty() or Ground.distance(path[-1], tile(Vector2(13.9, 7.7))) > 25,
		"La puerta interior cerrada corta la ruta del infectado")
	library.set_open(true)
	await ticks(2)
	path = nav.find_path(tile(Vector2(11.9, 0.3)), tile(Vector2(13.9, 7.7)))
	check(not path.is_empty() and Ground.distance(path[-1], tile(Vector2(13.9, 7.7))) < 20,
		"A* conecta biblioteca, pasillo y servicio al abrir la puerta")
	enemy.reset_encounter(tile(Vector2(11.9, 0.4)))
	actor.arrive(0, tile(Vector2(13.9, 6.5)))
	enemy.hear(actor.position)
	await until(func(): return hall.floors[0].tile_at(enemy.position).y > 5.2,
		"El infectado rodea la esquina y cruza al cuarto de servicio", 350)
	hall.reset_encounter()
	enemy.hurt(enemy.max_health)
	actor.arrive(0, hall.start_position(1))
	await walk(Vector2(4.35, 3.05))
	use()
	check(actor.combat.inventory.count("key") == 1, "Recogida contextual de llave")
	await walk(Vector2(6.6, 4.8))
	await walk(Vector2(8.35, 4.8))
	await walk(Vector2(8.35, 3.52))
	check(entrance.locked and not entrance.get_node("Collision").disabled and entrance.get_node("Occluder").visible,
		"La puerta cerrada bloquea pies y linterna")
	use()
	check(entrance.is_open and not entrance.locked and not entrance.get_node("Occluder").visible
		and actor.combat.inventory.count("key") == 0, "Abrir con llave retira colisión y oclusión")
	await walk(Vector2(9.0, 3.52))
	use()
	check(entrance.is_open, "Un jugador protege el hueco de la puerta oblicua")
	await walk(Vector2(10.3, 3.52))
	await walk(Vector2(11.96, 2.80))
	use()
	check(library.is_open, "La segunda puerta se abre por su propio umbral")
	await walk(Vector2(11.96, 0.65))
	await walk(Vector2(11.96, 3.48))
	await walk(Vector2(14.03, 3.48))
	await walk(Vector2(14.03, 7.3))
	await walk(Vector2(14.03, 3.48))
	await walk(Vector2(8.35, 3.48))
	await walk(Vector2(8.35, 4.8))
	await walk(Vector2(6.60, 4.70))
	var lower_camera := actor.get_node("Camera") as Camera2D
	use()
	await ticks(2)
	check(actor.floor_id == 1 and hall.rendered_floor == 1 and not hall.floors[0].visible
		and not enemy.visible and lower_camera.limit_left > 3000,
		"Escalera, cámara y ocultación cambian en el mismo salto")
	var feet := actor.position
	check(hall.contains_floor(feet, 1) and not hall.contains_floor(feet, 0)
		and hall.scene_items.nearest(actor) == 0 and hall.nearest_door(actor) < 0,
		"Cada planta tiene suelo, objetos y puertas independientes")
	await walk(Vector2(3.0, 2.4))
	var inventory := actor.combat.inventory
	session.inventory_operation("drop", inventory.equipped, Vector2i.ZERO, false, 0)
	var loot: Dictionary = hall.scene_items.rows.values()[-1]
	check(loot.floor == 1 and hall.scene_items.markers[loot.id].visible, "Soltar en el suelo de arriba")
	await walk(Vector2(1.6, 3.20))
	use()
	await ticks(2)
	check(actor.floor_id == 0 and not hall.scene_items.markers[loot.id].visible and not hall.floors[1].visible,
		"Bajar oculta el rellano y sus objetos")
	# Mismas coordenadas para probar las barreras lógicas al margen de la separación espacial.
	enemy.reset_encounter(actor.position)
	actor.floor_id = 1
	enemy.hear(actor.position, 1)
	check(not enemy.can_see(actor) and enemy.memory == 0.0, "El enemigo no ve ni oye desde otro piso")
	actor.combat.inventory.add("pistol", 1, {"rounds": 6})
	for entry in actor.combat.inventory.entries:
		if entry.kind == "pistol":
			actor.combat.inventory.equip(entry.id)
			break
	var hp: int = enemy.health
	var shot: String = session._combat_action(actor, true, false, Vector2.RIGHT)
	check(shot == "shot" and enemy.health == hp and enemy.memory == 0.0, "El disparo entre plantas no causa daño ni alerta")
	var downed: SurvivorPlayer = hall.spawn_player(2, actor.position + Vector2(18, 12), false)
	downed.set_life(PlayerCombat.Life.INCAPACITATED, 35.0)
	check(not session.survival.can_revive(actor, downed), "El rescate exige compartir planta")
	actor.floor_id = 0
	downed.queue_free()


func host() -> void:
	var flags := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ".godot/mansion-guest.log", "--script", "res://tests/mansion.gd", "--", "--local-client"])
	for arg in args:
		if arg.begins_with("--port=") or arg == "--capture":
			flags.append(arg)
	if not capture:
		flags.insert(0, "--headless")
	child = OS.create_process(OS.get_executable_path(), flags)
	check(child > 0, "Abrir el invitado local de la mansión")
	if not await until(func(): return session.joined, "ENet conecta ambos clientes"):
		return
	hall.enemy.reset_encounter(hall.enemy.position + Vector2(6, 0))
	hall.doors[0].locked = false
	hall.doors[0].set_open(true)
	var stair = hall.stairs[0]
	session.other.arrive(0, stair.foot)
	if not await until(func(): return session.other.floor_id == 1, "El anfitrión confirma la subida de J2"):
		return
	await ticks(6)
	check(actor.floor_id == 0 and hall.rendered_floor == 0 and not session.other.visible
		and not session.other.get_node("Camera").enabled and root.get_camera_2d() == actor.get_node("Camera"),
		"J1 sigue abajo con cámara local y J2 oculto")
	if capture:
		await screenshot("coop-j1")
	if not await until(func(): return hall.scene_items.rows.values()[-1].floor == 1, "J2 suelta recursos arriba"):
		return
	var dropped: Dictionary = hall.scene_items.rows.values()[-1]
	check(not hall.scene_items.markers[dropped.id].visible, "El recurso de J2 está oculto para J1")
	actor.arrive(0, stair.lower_arrival)
	if not await until(func(): return not session.other.torch.visible, "J2 confirma el bloqueo de la salida inferior"):
		return
	actor.arrive(0, tile(Vector2(11.98, 2.85)))
	use()
	check(hall.doors[1].is_open, "J1 abre la segunda puerta mientras J2 está arriba")
	if not await until(func(): return session.other.floor_id == 0, "J2 regresa cuando la salida queda libre"):
		return
	await until(func(): return not OS.is_process_running(child), "El invitado termina la comprobación")
	if not OS.is_process_running(child):
		check(OS.get_process_exit_code(child) == 0, "El invitado termina sin fallos")


func guest() -> void:
	if not await until(func(): return (session.has_snapshot and session.inventory_synced
		and hall.doors[0].is_open and hall.stair_near(actor) == 0), "El invitado recibe escena, puerta y peldaños"):
		return
	use()
	if not await until(func(): return actor.floor_id == 1 and hall.rendered_floor == 1, "Cambio de planta replicado a J2"):
		return
	check(not session.other.visible and not hall.enemy.visible and root.get_camera_2d() == actor.get_node("Camera")
		and actor.position == actor.target, "Vista superior independiente y llegada sin interpolar entre plantas")
	if capture:
		await ticks(22)
		await screenshot("coop-j2")
	session.inventory_operation("drop", actor.combat.inventory.equipped, Vector2i.ZERO, false, 0)
	await until(func(): return hall.scene_items.rows.values()[-1].floor == 1, "El invitado recibe su objeto de planta 1")
	await ticks(20)
	use()
	await ticks(24)
	check(actor.floor_id == 1, "La escalera espera si J1 ocupa la salida inferior")
	actor.controls.emit(Vector2.ZERO, Vector2.RIGHT, true, false)
	if not await until(func(): return hall.doors[1].is_open, "La segunda puerta cambia también desde otra planta"):
		return
	use()
	await until(func(): return actor.floor_id == 0 and hall.rendered_floor == 0, "El invitado regresa a planta baja")
	await ticks(6)
	check(hall.enemy.visible and hall.enemy.health == hall.enemy.max_health
		and hall.enemy.position.distance_to(hall.enemy.replica_target) < 12.0, "La criatura de planta baja sigue replicada")
	await ticks(20)
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func gallery() -> void:
	root.size = Vector2i(1152, 648)
	var camera := actor.get_node("Camera") as Camera2D
	var views := [
		["vestibulo", 0, Vector2(4.55, 4.55), Vector2(1, -0.26)],
		["pasillo", 0, Vector2(13.06, 3.6), Vector2(1, -0.03)],
		["biblioteca", 0, Vector2(12.1, 0.25), Vector2(0.65, -0.45)],
		["servicio", 0, Vector2(14.4, 7.25), Vector2.LEFT],
		["rellano", 1, Vector2(1.6, 3.1), Vector2(1, -0.13)],
	]
	session.set_physics_process(false)
	hall.doors[0].locked = false
	hall.doors[0].set_open(true)
	hall.doors[1].set_open(true)
	for view in views:
		actor.arrive(view[1], tile(view[2], view[1]))
		actor.face(view[3])
		hall.refresh_view()
		camera.force_update_scroll()
		await ticks(23)
		await screenshot(view[0])
	await verify_rendered_shadows()
	await verify_depth()
	actor.arrive(0, tile(Vector2(8.7, 3.2)))
	hall.refresh_view()
	camera.zoom = Vector2.ONE * 0.73
	camera.force_update_scroll()
	await ticks(25)
	await screenshot("sector")


func verify_rendered_shadows() -> void:
	var entrance: StaticBody2D = hall.doors[1]
	var light_target := tile(Vector2(11.98, 0.65)) + SurvivorPlayer.AIM_ORIGIN
	actor.arrive(0, tile(Vector2(11.98, 3.38)))
	actor.face((light_target - actor.position - SurvivorPlayer.AIM_ORIGIN).normalized())
	hall.refresh_view()
	entrance.set_open(false)
	await ticks(22)
	await RenderingServer.frame_post_draw
	var with_shadow := root.get_texture().get_image()
	var occluder: LightOccluder2D = entrance.get_node("Occluder")
	occluder.hide()
	await ticks(3)
	await RenderingServer.frame_post_draw
	var without_shadow := root.get_texture().get_image()
	var center := Vector2i(root.get_final_transform() * root.get_canvas_transform() * light_target)
	var changed := 0
	for x in range(-18, 19):
		for y in range(-18, 19):
			var pixel := center + Vector2i(x, y)
			if without_shadow.get_pixelv(pixel).get_luminance() - with_shadow.get_pixelv(pixel).get_luminance() > 0.055:
				changed += 1
	check(changed > 100, "El oclusor de puerta reduce la luz de la linterna en la imagen (%d píxeles)" % changed)
	entrance.set_open(true)


func verify_depth() -> void:
	var chair: Node2D = hall.floors[0].objects.get_node("Settee")
	actor.torch.hide()
	hall.set_process(false) # Mantener fijas las intensidades durante las comparaciones de píxeles.
	for behind in [true, false]:
		actor.arrive(0, tile(Vector2(0.52, 5.78) if behind else Vector2(2.13, 7.39)))
		actor.face(Vector2.RIGHT)
		await ticks(6)
		var covered: int = await visible_actor_pixels()
		chair.hide()
		var uncovered: int = await visible_actor_pixels()
		chair.show()
		check(uncovered > 55 and (covered < uncovered * 0.65 if behind else covered > uncovered * 0.92),
			"Orden de los pies respecto al sillón (%s, %d/%d píxeles visibles)" %
			["detrás" if behind else "delante", covered, uncovered])
	hall.set_process(true)
	actor.torch.show()


func visible_actor_pixels() -> int:
	await ticks(2)
	await RenderingServer.frame_post_draw
	var with_actor := root.get_texture().get_image()
	actor.hide()
	await ticks(2)
	await RenderingServer.frame_post_draw
	var background := root.get_texture().get_image()
	actor.show()
	var body := actor.position + Vector2.UP * 21
	var center := Vector2i(root.get_final_transform() * root.get_canvas_transform() * body)
	var changed := 0
	for x in range(-10, 11):
		for y in range(-13, 14):
			var pixel := center + Vector2i(x, y)
			if with_actor.get_pixelv(pixel) != background.get_pixelv(pixel):
				changed += 1
	return changed


func screenshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_webp("res://.godot/mansion-" + name + ".webp") == OK, "Captura " + name)

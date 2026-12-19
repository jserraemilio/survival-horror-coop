extends SceneTree

const MANSION := preload("res://game/mansion/mansion.tscn")
const FURNITURE := preload("res://game/mansion/furniture_catalog.gd")
const FACING := FURNITURE.Facing
var hall
var session
var actor: SurvivorPlayer
var args := OS.get_cmdline_user_args()
var capture := "--capture" in args
var motion_capture := "--capture-motion" in args
var motion_frame := -1
const MOTION_FOLDER := "res://.godot/mansion-102-motion"
var failures := 0
var child := 0


func _initialize() -> void:
	create_timer(55.0).timeout.connect(func():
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
	else:
		verify_furniture()
		await solo()
		if capture:
			await verify_depth()
			await verify_furniture_shadows()
			await verify_stair_depth()
		if motion_capture:
			await record_stairs()
		await verify_room_view()
	print("Fallos mansión: ", failures)
	quit(1 if failures else 0)


func tile(uv: Vector2, floor_id := 0) -> Vector2:
	return hall.floors[floor_id].world(uv)


func walk(uv: Vector2) -> void:
	await walk_to(tile(uv, actor.floor_id))


func landing(distance: float) -> Vector2:
	return hall.stair.head - Ground.TILE_V * distance


func walk_to(target: Vector2) -> void:
	var camera := actor.get_node("Camera") as Camera2D
	var frame_distance := 0.0
	var camera_distance := 0.0
	for i in 200:
		var difference := target - actor.position
		if Ground.distance(target, actor.position) < 5.0:
			break
		var before := camera.global_position
		var feet := actor.position
		actor.controls.emit(difference.normalized(), actor.direction, false, false)
		await physics_frame
		frame_distance = maxf(frame_distance, Ground.distance(feet, actor.position))
		camera_distance = maxf(camera_distance, before.distance_to(camera.global_position))
		if motion_frame >= 0 and i % 4 == 0:
			await record_frame()
	actor.controls.emit(Vector2.ZERO, actor.direction, false, false)
	check(Ground.distance(target, actor.position) < 9.0, "Caminar hasta %s" % target)
	var margin := 0.4 if session.joined and not session.hosting else 0.0
	check(frame_distance < 3.0 + margin and camera_distance < 4.0 + margin,
		"Pies y cámara avanzan sin saltos (%.2f uds. / %.2f px por paso)" % [frame_distance, camera_distance])


func hold(motion: Vector2, frames: int) -> void:
	for i in frames:
		actor.controls.emit(motion.normalized(), motion.normalized(), false, false)
		await physics_frame
		if motion_frame >= 0 and i % 4 == 0:
			await record_frame()
	for i in 12:
		actor.controls.emit(Vector2.ZERO, actor.direction, false, false)
		await physics_frame


func use() -> void:
	actor.controls.emit(Vector2.ZERO, actor.direction, false, true)


func verify_furniture() -> void:
	for sample in [
		[0, "Clock", FURNITURE.CLOCK, FACING.POS_U],
		[0, "Armchair", FURNITURE.ARMCHAIR, FACING.POS_U],
		[0, "Dresser", FURNITURE.DRESSER, FACING.POS_V],
		[0, "Shelf", FURNITURE.BOOKCASE, FACING.POS_U],
		[0, "ReadingChair", FURNITURE.ARMCHAIR, FACING.NEG_U],
		[1, "LandingArmchair", FURNITURE.ARMCHAIR, FACING.POS_V],
	]:
		var floor_id: int = sample[0]
		var level = hall.floors[floor_id]
		var body: StaticBody2D = level.objects.get_node(sample[1])
		var model: Dictionary = sample[2]
		var facing: FURNITURE.Facing = sample[3]
		var collision: CollisionPolygon2D = body.find_children("*", "CollisionPolygon2D", false, false)[0]
		var sprite: Sprite2D = body.find_children("*", "Sprite2D", false, false)[0]
		var atlas: AtlasTexture = sprite.texture
		var hull := collision.polygon
		var width := Ground.distance(hull[0], hull[1]) / Ground.UNITS_PER_METER
		var depth := Ground.distance(hull[1], hull[2]) / Ground.UNITS_PER_METER
		var physical := Vector2(depth, width) if facing in [FACING.POS_U, FACING.NEG_U] else Vector2(width, depth)
		var center := (hull[0] + hull[2]) / 2.0
		var rear := (hull[0] + hull[3]) / 2.0 if facing == FACING.POS_U else (hull[0] + hull[1]) / 2.0
		var query := PhysicsPointQueryParameters2D.new()
		query.position = body.global_position + center
		query.collision_mask = Ground.solid_mask(floor_id)
		var hits := body.get_world_2d().direct_space_state.intersect_point(query)
		check(physical.is_equal_approx(model.footprint) and hits.any(func(hit): return hit.collider == body)
			and sprite.position.distance_to(center + level.lift) < 0.001 and sprite.offset == -FURNITURE.PIVOT
			and (rear if model.wall_sort else center).length() < 0.001
			and atlas.region.position == Vector2(facing, model.row) * FURNITURE.CELL,
			"Rumbo, apoyo, escala, huella y orden de %s" % sample[1])
		var shadows := body.find_children("*", "LightOccluder2D", false, false)
		if model.occluder == Vector2.ZERO:
			check(shadows.is_empty(), "La linterna pasa por encima de %s" % sample[1])
		else:
			var shadow: LightOccluder2D = shadows.front()
			check(shadow != null and shadow.position == SurvivorPlayer.AIM_ORIGIN + level.lift
				and shadow.occluder_light_mask == 1 << floor_id and shadow.occluder.polygon.size() == 4,
				"%s proyecta sombra a la altura de la mano" % sample[1])


func solo() -> void:
	var entrance: StaticBody2D = hall.doors[0]
	var library: StaticBody2D = hall.doors[1]
	var enemy: CharacterBody2D = hall.enemy
	check(not library.is_open and enemy.visible and hall.scene_items.markers[5].visible,
		"La puerta cerrada mantiene estable la vista de la biblioteca")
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
	use()
	check(actor.floor_id == 0, "E deja al actor en el pie de la escalera")
	await walk_to(tile(Vector2(6.60, 2.45)))
	await hold(Vector2.ZERO, 12)
	var stopped := actor.position
	var elevation := actor.render_offset
	await hold(Vector2.ZERO, 16)
	check(actor.floor_id == Ground.STAIR_FLOOR and actor.position == stopped and actor.render_offset == elevation,
		"Los pies se mantienen en el peldaño al soltar WASD")
	check(elevation.y < -30.0 and elevation.y > -65.0, "El primer tramo gana altura sobre Ground")
	if capture:
		await screenshot("102-escalera")
	await hold(hall.stair.foot - hall.stair.head, 21)
	check(actor.floor_id == Ground.STAIR_FLOOR and actor.render_offset.y > elevation.y + 8.0,
		"El jugador cambia de sentido antes de completar el tramo")
	await hold(Ground.TILE_U, 42)
	check(hall.stair.in_lane(actor.position) and hall.stair.along(actor.position) > 0.25,
		"La huella permanece dentro de la barandilla al empujar de lado")
	await hold(-Ground.TILE_U, 70)
	check(actor.floor_id == Ground.STAIR_FLOOR and hall.stair.in_lane(actor.position),
		"La barandilla opuesta también contiene la huella")
	await walk_to(tile(Vector2(6.60, 2.3)))
	await walk_to(landing(1.0))
	check(actor.floor_id == 1 and hall.floors[0].visible and hall.floors[1].visible,
		"El rellano enlaza físicamente con el último peldaño y ambos suelos permanecen dibujados")
	var feet := actor.position
	check(hall.contains_floor(feet, 1) and not hall.contains_floor(feet, 0)
		and hall.scene_items.nearest(actor) == 0 and hall.nearest_door(actor) < 0,
		"Cada planta tiene suelo, objetos y puertas independientes")
	await walk(Vector2(3.0, 2.4))
	var inventory := actor.combat.inventory
	session.inventory_operation("drop", inventory.equipped, Vector2i.ZERO, false, 0)
	await ticks(2)
	var loot: Dictionary = hall.scene_items.rows.values()[-1]
	var marker = hall.scene_items.markers[loot.id]
	check(loot.floor == 1 and marker.visible and marker.position == loot.at
		and marker.lift == hall.floors[1].lift, "El objeto soltado arriba conserva su huella y su altura de dibujo")
	await walk_to(landing(1.30))
	await walk_to(tile(Vector2(6.6, 4.62)))
	await ticks(3)
	check(actor.floor_id == 0 and hall.scene_items.markers[loot.id].visible and hall.scene_items.nearest(actor) == 0,
		"El objeto del rellano sigue dibujado y su recogida exige subir")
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
	actor.arrive(0, tile(Vector2(6.6, 4.63)))
	await hold(Vector2(1, -1), 117)
	check(actor.floor_id == 1, "W+D sube el tramo con el rumbo diagonal de teclado")
	await hold(Vector2(-1, 1), 126)
	check(actor.floor_id == 0, "S+A baja el tramo con el rumbo diagonal de teclado")


func host() -> void:
	check(hall.room_view.enabled, "J1 inicia con visibilidad por estancias")
	hall.set_room_visibility(false)
	var guest_log := ".godot/mansion-guest-visual.log" if capture else ".godot/mansion-guest.log"
	var flags := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"),
		"--log-file", guest_log, "--script", "res://tests/mansion.gd", "--", "--local-client"])
	for arg in args:
		if arg.begins_with("--port=") or arg == "--capture":
			flags.append(arg)
	if not capture:
		flags.insert(0, "--headless")
	child = OS.create_process(OS.get_executable_path(), flags)
	check(child > 0, "Abrir el invitado local de la mansión")
	if not await until(func(): return session.joined, "ENet conecta ambos clientes"):
		return
	hall.doors[0].locked = false
	hall.doors[0].set_open(true)
	actor.arrive(0, tile(Vector2(5.45, 4.65)))
	session.other.arrive(0, tile(Vector2(6.6, 4.65)))
	var stair = hall.stair
	if not await until(func(): return (session.other.floor_id == Ground.STAIR_FLOOR
		and stair.progress(session.other.position) > 0.28), "El anfitrión ve a J2 subir peldaños"):
		return
	check(session.other.visible and session.other.render_offset.y < -15.0,
		"J2 está visible y elevado desde el vestíbulo")
	if capture:
		await screenshot("102-coop-escalera")
	if not await until(func(): return session.other.floor_id == 1, "J2 llega andando a la planta alta"):
		return
	await ticks(6)
	check(actor.floor_id == 0 and session.other.visible and hall.floors[1].visible
		and not hall.room_view.enabled and session.other.modulate.a == 1.0
		and not session.other.get_node("Camera").enabled and root.get_camera_2d() == actor.get_node("Camera"),
		"J1 conserva su cámara y el dibujo completo con el fundido activo en J2")
	if not await until(func(): return hall.scene_items.rows.values()[-1].floor == 1, "J2 suelta recursos arriba"):
		return
	var dropped: Dictionary = hall.scene_items.rows.values()[-1]
	check(hall.scene_items.markers[dropped.id].visible and not hall.scene_items.accessible(actor, dropped),
		"J1 no puede recoger el recurso del rellano desde el vestíbulo")
	if not await until(func(): return (session.other.floor_id == Ground.STAIR_FLOOR
		and stair.progress(session.other.position) < 0.44), "J2 desciende hacia el desembarco inferior"):
		return
	var down_tile: Vector2 = hall.floors[0].tile_at(session.other.position)
	actor.arrive(0, tile(Vector2(down_tile.x, 4.16)))
	if not await until(func(): return (session.other.floor_id == Ground.STAIR_FLOOR
		and stair.progress(session.other.position) < 0.15), "J2 baja hasta el pie ocupado"):
		return
	await ticks(22)
	var blocked: Vector2 = session.other.position
	await ticks(12)
	check(session.other.floor_id == Ground.STAIR_FLOOR
		and stair.along(blocked) - stair.along(session.other.position) < 0.12
		and Ground.distance(actor.position, session.other.position) > 17.0,
		"El cuerpo de J1 bloquea el avance y las huellas siguen separadas")
	actor.arrive(0, tile(Vector2(11.98, 2.85)))
	hall.doors[0].set_open(false)
	use()
	hall.refresh_view()
	check(hall.doors[1].is_open and session.other.visible,
		"J1 abre la segunda puerta desde otra estancia sin cambiar el dibujo de J2")
	if not await until(func(): return session.other.floor_id == 0, "J2 regresa cuando la salida queda libre"):
		return
	await until(func(): return not OS.is_process_running(child), "El invitado termina la comprobación")
	if not OS.is_process_running(child):
		check(OS.get_process_exit_code(child) == 0, "El invitado termina sin fallos")


func guest() -> void:
	if not await until(func(): return (session.has_snapshot and session.inventory_synced
		and hall.doors[0].is_open), "J2 recibe escena, puerta e inventario"):
		return
	var spawn := tile(Vector2(6.6, 4.65))
	if not await until(func(): return Ground.distance(spawn, actor.position) < 1.0,
		"J2 ha interpolado la posición inicial antes de medir la marcha"):
		return
	check(hall.room_view.enabled, "J2 inicia con visibilidad por estancias")
	await walk_to(tile(Vector2(6.6, 2.45)))
	check(actor.floor_id == Ground.STAIR_FLOOR and actor.render_offset.y < -28.0
		and session.other.visible, "J2 ve a J1 desde los peldaños y replica su propia altura")
	await walk_to(landing(1.0))
	await ticks(28)
	check(actor.floor_id == 1 and is_zero_approx(session.other.modulate.a)
		and is_zero_approx(session.other.torch.energy) and session.other.torch.visible
		and is_zero_approx(hall.enemy.modulate.a) and root.get_camera_2d() == actor.get_node("Camera"),
		"J2 ve el rellano y oculta los actores de abajo sin cambiar el estado replicado de la linterna")
	if capture:
		await screenshot("102-coop-rellano")
	session.inventory_operation("drop", actor.combat.inventory.equipped, Vector2i.ZERO, false, 0)
	await until(func(): return hall.scene_items.rows.values()[-1].floor == 1, "J2 recibe su objeto de planta 1")
	await walk_to(landing(0.65))
	var motion: Vector2 = (hall.stair.foot - hall.stair.head).normalized()
	for i in 235:
		actor.controls.emit(motion, motion, false, false)
		await physics_frame
		if actor.floor_id == 0:
			break
	actor.controls.emit(Vector2.ZERO, motion, false, false)
	check(actor.floor_id == 0, "J2 vuelve a pie")
	await until(func(): return hall.doors[1].is_open, "J2 recibe el cambio de puerta")
	await ticks(20)
	check(hall.enemy.visible and hall.enemy.health == hall.enemy.max_health
		and hall.enemy.position.distance_to(hall.enemy.replica_target) < 12.0,
		"La criatura conserva su simulación y réplica")
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

func verify_depth() -> void:
	var chair: Node2D = hall.floors[0].objects.get_node("Armchair")
	actor.torch.hide()
	hall.set_process(false) # Mantener fijas las intensidades durante las comparaciones de píxeles.
	hall.set_room_visibility(true)
	for behind in [true, false]:
		actor.arrive(0, tile(Vector2(0.86, 5.86) if behind else Vector2(2.07, 7.07)))
		actor.face(Vector2.RIGHT)
		hall._process(0.0)
		await ticks(6)
		var covered: int = await visible_actor_pixels(true)
		chair.hide()
		var uncovered: int = await visible_actor_pixels(true)
		chair.show()
		check(uncovered > 120 and (covered < uncovered * 0.90 if behind else covered == uncovered),
			"Orden de los pies respecto al sillón (%s, %d/%d píxeles visibles)" %
			["detrás" if behind else "delante", covered, uncovered])
	hall.set_process(true)
	actor.torch.show()


func visible_actor_pixels(full_body := false) -> int:
	await ticks(2)
	await RenderingServer.frame_post_draw
	var with_actor := root.get_texture().get_image()
	actor.hide()
	await ticks(2)
	await RenderingServer.frame_post_draw
	var background := root.get_texture().get_image()
	actor.show()
	var body := actor.position + actor.render_offset + Vector2.UP * 35
	var center := Vector2i(root.get_final_transform() * root.get_canvas_transform() * body)
	var changed := 0
	for x in range(-16, 17) if full_body else range(-10, 11):
		for y in range(-42, 40) if full_body else range(-13, 14):
			var pixel := center + Vector2i(x, y)
			if with_actor.get_pixelv(pixel) != background.get_pixelv(pixel):
				changed += 1
	return changed


func verify_furniture_shadows() -> void:
	session.set_physics_process(false)
	hall.set_process(false)
	hall.enemy.set_process(false)
	for view in [["Clock", Vector2(1.69, 1.48)], ["Shelf", Vector2(11.02, -3.30)]]:
		var body: StaticBody2D = hall.floors[0].objects.get_node(view[0])
		var shadow: LightOccluder2D = body.find_children("*", "LightOccluder2D", false, false)[0]
		actor.arrive(0, tile(view[1]))
		actor.face(-Ground.TILE_U)
		hall.set_room_visibility(true)
		hall.refresh_view()
		hall._process(0.0)
		await ticks(8)
		await RenderingServer.frame_post_draw
		var center := Vector2i(root.get_final_transform() * root.get_canvas_transform() * shadow.global_position)
		var area := Rect2i(center - Vector2i(44, 44), Vector2i(88, 88))
		var blocked := root.get_texture().get_image().get_region(area).get_data()
		shadow.hide()
		await ticks(3)
		await RenderingServer.frame_post_draw
		var unblocked := root.get_texture().get_image().get_region(area).get_data()
		shadow.show()
		await ticks(3)
		await RenderingServer.frame_post_draw
		var restored := root.get_texture().get_image().get_region(area).get_data()
		check(blocked != unblocked and blocked == restored,
			"El oclusor de %s cambia el haz (%s) y restaura la sombra (%s)" %
			[view[0], blocked != unblocked, blocked == restored])
	hall.enemy.set_process(true)
	hall.set_process(true)


func verify_stair_depth() -> void:
	session.set_physics_process(false)
	hall.reset_encounter()
	actor.torch.hide()
	hall.set_process(false)
	for room_visibility in [false, true]:
		hall.set_room_visibility(room_visibility)
		for view in [
			[0, Vector2(8.10, 3.92), hall.stair.model, "102-lateral"],
			[Ground.STAIR_FLOOR, Vector2(6.6, 0.76), hall.floors[1], "102-union"],
		]:
			actor.arrive(view[0], tile(view[1]))
			actor.face(Vector2.RIGHT)
			hall.refresh_view()
			hall._process(0.0)
			await ticks(4)
			if not room_visibility:
				await screenshot(view[3])
			var covered: int = await visible_actor_pixels()
			view[2].hide()
			var uncovered: int = await visible_actor_pixels()
			view[2].show()
			check(uncovered > 55 and covered > uncovered * 0.90,
				"El torso conserva su orden junto a la escalera o al desembarco (%s, %d/%d píxeles)" %
				["por estancias" if room_visibility else "completo", covered, uncovered])
	hall.set_room_visibility(true)
	actor.torch.show()
	hall.set_process(true)


func verify_room_view() -> void:
	session.set_physics_process(false)
	hall.enemy.set_physics_process(false)
	hall.enemy.set_process(false)
	hall.set_process(false)
	var entrance: StaticBody2D = hall.doors[0]
	entrance.set_open(false)
	hall.enemy.reset_encounter(hall.enemy_spawn())
	actor.arrive(0, tile(Vector2(8.42, 3.55)))
	actor.face(Vector2.RIGHT)
	hall.set_room_visibility(false)
	hall._process(0.0)
	var baseline: Image
	if capture:
		await ticks(4)
		await RenderingServer.frame_post_draw
		baseline = root.get_texture().get_image()
		await screenshot("room-view-base")

	var options: Node = hall.get_node("Options")
	var toggle: CheckButton
	for node in options.find_children("*", "CheckButton", true, false):
		if node.text == "Visibilidad por estancias":
			toggle = node
	check(toggle != null and toggle.button_pressed, "Opciones inicia con la visibilidad por estancias marcada")
	if toggle == null:
		return
	toggle.button_pressed = false
	hall._process(0.0)
	toggle.button_pressed = true
	hall._process(0.0)
	var view = hall.room_view
	var library_loot := 5
	check(view.enabled and hall.enemy.modulate.a == 0.0
		and hall.scene_items.markers[library_loot].self_modulate.a == 0.0
		and entrance.self_modulate.a == 1.0 and entrance.get_node("Occluder").visible
		and not entrance.get_node("Collision").disabled, "Interior oculto y puerta cerrada con colisión y sombra")
	if capture:
		await screenshot("room-view-vestibulo")
	toggle.button_pressed = false
	hall._process(0.0)
	check(hall.enemy.modulate.a == 1.0 and hall.scene_items.markers[library_loot].self_modulate.a == 1.0,
		"Desactivar restaura actores y objetos dibujados")
	if capture:
		await ticks(3)
		await RenderingServer.frame_post_draw
		var restored := root.get_texture().get_image()
		var identical := restored.get_data() == baseline.get_data()
		check(identical, "Desactivar restaura los mismos píxeles a cámara fija")
		if not identical:
			baseline.save_png("res://.godot/room-view-before.png")
			restored.save_png("res://.godot/room-view-restored.png")

	entrance.locked = false
	entrance.set_open(true)
	toggle.button_pressed = true
	hall._process(0.0)
	var cut: bool = entrance.cut
	for x in [9.07, 8.93, 9.02, 8.97]:
		actor.arrive(0, tile(Vector2(x, 3.55)))
		hall._process(0.12)
		check(view.active == Vector2i(0, 0) and hall.location_label.text.begins_with("Vestíbulo")
			and entrance.cut == cut and entrance.self_modulate.a == 1.0,
			"El umbral conserva la estancia y el marco al oscilar en u=%.2f" % x)
	actor.arrive(0, tile(Vector2(9.23, 3.55)))
	hall._process(0.09)
	var incoming: float = view.opacity_at(tile(Vector2(10.2, 3.55)), 0)
	check(view.active == Vector2i(0, 1) and incoming > 0.0 and incoming < 0.5
		and is_equal_approx(entrance.self_modulate.a, 1.0), "Cruzar funde las estancias y mantiene opaco el marco")
	if capture:
		await ticks(3)
		await screenshot("room-view-fundido")
	hall._process(0.30)
	check(view.opacity_at(tile(Vector2(10.2, 3.55)), 0) == 1.0
		and view.opacity_at(tile(Vector2(8, 3.55)), 0) == 0.0 and entrance.self_modulate.a == 1.0,
		"Termina el fundido con el otro interior oculto y el umbral compartido visible")
	if capture:
		await screenshot("room-view-pasillo")
	for room in [Vector2(11.98, 1.50), Vector2(13.9, 6.05)]:
		actor.arrive(0, tile(room))
		hall._process(0.31)
		check(view.opacity_at(actor.position, 0) == 1.0, "El interior se dibuja al entrar en %s" % room)

	actor.arrive(0, tile(Vector2(6.60, 4.65)))
	hall._process(0.31)
	actor.arrive(Ground.STAIR_FLOOR, tile(Vector2(6.60, 2.12)))
	hall._process(0.31)
	check(view.active == view.STAIRS and hall.stair.model.modulate.a == 1.0
		and view.opacity_at(hall.stair.foot, 0) == 1.0 and view.opacity_at(landing(0.5), 1) == 1.0,
		"El tramo y ambos desembarcos se dibujan completos durante el cruce")
	if capture:
		await ticks(3)
		await screenshot("room-view-escalera")
	actor.arrive(1, landing(0.7))
	hall._process(0.31)
	check(view.active == Vector2i(1, 0) and hall.stair.model.modulate.a == 1.0
		and view.opacity_at(hall.stair.foot, 0) == 0.0,
		"Desde el rellano se mantiene la escalera y se oculta el vestíbulo")
	if capture:
		await ticks(3)
		await screenshot("room-view-rellano")


func screenshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_webp("res://.godot/mansion-" + name + ".webp", true, 0.90) == OK,
		"Captura " + name)


func record_stairs() -> void:
	session.set_physics_process(false)
	root.size = Vector2i(1152, 648)
	actor.arrive(0, tile(Vector2(8.10, 2.90)))
	hall.refresh_view()
	await ticks(6)
	DirAccess.make_dir_recursive_absolute(MOTION_FOLDER)
	motion_frame = 0
	await walk_to(tile(Vector2(8.10, 4.78)))
	await walk_to(tile(Vector2(6.60, 4.78)))
	await walk_to(tile(Vector2(6.60, 2.14)))
	actor.face(Vector2.LEFT)
	await hold(Vector2.ZERO, 12)
	actor.face(Vector2.RIGHT)
	await hold(Vector2.ZERO, 20)
	await walk_to(tile(Vector2(6.60, 2.90)))
	await walk_to(landing(0.85))
	check(actor.floor_id == 1, "La grabación alcanza el rellano")
	await hold(Vector2.ZERO, 16)
	await walk_to(tile(Vector2(6.60, 4.72)))
	await walk_to(tile(Vector2(5.35, 4.72)))
	await walk_to(tile(Vector2(5.35, 2.46)))
	check(motion_frame > 85 and actor.floor_id == 0, "Grabación de la subida, la bajada y ambos laterales")


func record_frame() -> void:
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	shot.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	if shot.save_png("%s/%04d.png" % [MOTION_FOLDER, motion_frame]) != OK:
		check(false, "Guardar fotograma animado")
		motion_frame = -1
		return
	motion_frame += 1

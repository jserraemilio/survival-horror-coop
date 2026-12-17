extends SceneTree

var failures := 0
var actor
var hall

func _initialize() -> void:
	create_timer(12.0).timeout.connect(func(): quit(1))
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK  ", label)
	else:
		failures += 1
		push_error(label)

func run() -> void:
	hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	actor = hall.local_player
	actor.set_physics_process(false)
	hall.get_node("Session").set_physics_process(false)
	await physics_frame
	var body: AnimatedSprite2D = actor.body
	var bank := body.sprite_frames
	var names := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
	check(bank.get_animation_names().size() == 168, "Ocho direcciones para las 21 variantes")
	actor.replica_armed = false
	var correct := true
	for i in names.size():
		var direction := Vector2.from_angle(i * TAU / 8.0)
		var heading: String = names[i]
		actor.face(direction)
		actor.visual_aiming = false
		actor.update_pose(Vector2.ZERO)
		correct = correct and body.animation == "idle_" + heading
		actor.update_pose(direction * 12)
		correct = correct and body.animation == "walk_" + heading
		actor.replica_armed = true
		actor.visual_aiming = true
		actor.update_pose(Vector2.ZERO)
		correct = correct and body.animation == "aim_" + heading
		actor.update_pose(direction * 12)
		correct = correct and body.animation == "aim_walk_" + heading
		correct = correct and bank.get_frame_count("walk_" + heading) == 8
		actor.replica_armed = false
	check(correct, "Reposo, marcha, apuntado y pasos apuntando seleccionan las vistas correctas")
	check(body.offset == Vector2(0, -28) and actor.get_node("Feet").position == Vector2.ZERO,
		"El fotograma mantiene el mismo origen que la colisión")
	actor.face(Vector2.RIGHT)
	actor.visual_aiming = false
	actor.update_pose(Vector2.RIGHT * 18)
	var step := body.frame
	actor.update_pose(Vector2.RIGHT * 15)
	check(body.frame != step, "La marcha avanza por distancia recorrida")
	actor.face(Vector2.DOWN)
	actor.update_pose(Vector2.ZERO)
	check(body.animation == "idle_s" and is_equal_approx(actor.torch.rotation, PI / 2.0),
		"La linterna se orienta de forma continua")
	if "--capture" in OS.get_cmdline_user_args():
		await snap("survivor-door", Vector2(1, -119), Vector2(-1, .95), true, false)
		await snap("survivor-table", Vector2(89, 49), Vector2(1, -.28), false, true)
	await check_actions()
	quit(1 if failures else 0)

func check_actions() -> void:
	var session = hall.get_node("Session")
	var combat = actor.get_node("Combat")
	actor.replica_armed = null
	actor.position = Vector2(90, 22)
	actor.face(Vector2.RIGHT)
	actor.visual_aiming = false
	actor.update_pose(Vector2.ZERO)
	check(str(actor.body.animation).begins_with("armed_idle_"), "Pistola baja visible al equipar")
	var pistol: int = combat.inventory.equipped
	session.inventory_operation("drop", pistol, Vector2i.ZERO, false, 0)
	actor.update_pose(Vector2.ZERO)
	check(str(actor.body.animation).begins_with("idle_") and combat.inventory.equipped == 0,
		"Manos libres al soltar la pistola")
	var dropped: int = hall.scene_items.next_id - 1
	session._actions(actor, false, true, dropped)
	check(actor.body.action == SurvivorAnimation.Action.PICKUP, "La recogida confirmada activa el gesto")
	var recovered: int = combat.inventory.next_id - 1
	session.inventory_operation("equip", recovered, Vector2i.ZERO, false, 0)
	actor.body.reset_pose()
	actor.face(Vector2.RIGHT)
	actor.visual_aiming = true
	check(session._combat_action(actor, true, false) == "shot" and actor.body.animation == &"shoot_e",
		"El disparo arranca la pose de retroceso")
	await capture_pose("survivor-shot-07")
	var shot_from: StringName = actor.body.animation
	actor.face(Vector2.UP)
	actor.update_pose(Vector2.ZERO)
	check(actor.body.animation == shot_from, "El destello conserva la dirección de inicio")
	actor.body._process(.30)
	actor.face(Vector2.RIGHT)
	session._combat_action(actor, false, true)
	actor.update_pose(Vector2.ZERO)
	check(actor.body.animation == &"reload_e" and actor.body.frame == 0, "Recarga con tiempo real")
	combat.tick(combat.reload_time / 2.0)
	actor.update_pose(Vector2.RIGHT)
	check(actor.body.animation == &"reload_walk_e" and actor.body.frame == 7, "Cambiar a marcha conserva la fase de recarga")
	combat.health -= 25
	session.actor_damaged(actor)
	check(str(actor.body.animation).begins_with("armed_hurt_"), "Daño tiene prioridad sobre la recarga")
	actor.body._process(.35)
	actor.update_pose(Vector2.ZERO)
	check(actor.body.animation == &"reload_e" and actor.body.frame == 7, "El gesto retoma la recarga pendiente")
	await capture_pose("survivor-reload-07")
	combat.tick(combat.reload_time)
	actor.update_pose(Vector2.ZERO)
	check(actor.body.animation == &"aim_e" and combat.magazine == combat.magazine_size, "La pose acaba al llenarse el cargador")

	actor.visual_aiming = false
	actor.position = Vector2(0, -135)
	combat.inventory.add("key", 1)
	session._actions(actor, false, true)
	check(actor.body.action == SurvivorAnimation.Action.INTERACT and hall.door.is_open,
		"La puerta abierta activa un gesto de interacción")
	actor.position = Vector2(30, 25)
	actor.reset_physics_interpolation()
	combat.health = 0
	session.actor_damaged(actor)
	var before: Vector2 = actor.position
	check(actor.body.action == SurvivorAnimation.Action.DEATH, "Daño letal cancela el gesto anterior")
	check(actor.body.sprite_frames.get_frame_texture(actor.body.animation, 0).get_size() == Vector2(160, 160),
		"La caída tiene margen alrededor del mismo pivote")
	actor.body._process(2.0)
	actor.face(Vector2.LEFT)
	actor.update_pose(Vector2.ZERO)
	var corpse: StringName = actor.body.animation
	check(actor.body.frame == 9 and corpse == &"armed_death_e" and actor.position == before,
		"El cadáver conserva el último fotograma, la dirección y el origen")
	await capture_pose("survivor-death-07")
	actor.reset_encounter(Vector2.ZERO, Vector2.UP)
	check(actor.body.action == SurvivorAnimation.Action.NONE and actor.body.animation == &"armed_idle_n",
		"El reinicio vuelve a la pose de pie")

func capture_pose(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	actor.reset_physics_interpolation()
	actor.get_node("Camera").force_update_scroll()
	for i in 3:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://.godot/%s.png" % label) == OK, "Captura " + label)

func snap(label: String, at: Vector2, facing: Vector2, aimed: bool, walking: bool) -> void:
	actor.position = at
	actor.reset_physics_interpolation()
	actor.face(facing)
	actor.visual_aiming = aimed
	actor.update_pose(facing * 19.0 if walking else Vector2.ZERO)
	actor.get_node("Camera").force_update_scroll()
	for i in 3:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://.godot/%s.png" % label) == OK, "Captura " + label)

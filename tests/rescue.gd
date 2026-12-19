extends SceneTree

const DT := 1.0 / 60.0
const Life := PlayerCombat.Life
const Defeat := EncounterSurvival.Defeat

var failures := 0


func _initialize() -> void:
	create_timer(12.0).timeout.connect(func(): push_error("Tiempo de prueba agotado"); quit(1))
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if condition:
		print("OK ", message)
	else:
		failures += 1
		push_error(message)


func run() -> void:
	var hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	current_scene = hall
	var session = hall.get_node("Session")
	var host: SurvivorPlayer = hall.local_player
	var rules: EncounterSurvival = session.survival
	host.set_physics_process(false)
	hall.enemy.reset_encounter(Vector2(100, -310))
	check(rules.rescue_window == 40.0 and rules.revive_duration == 3.0
		and rules.revive_health_ratio == 0.25, "Valores iniciales configurables del rescate")
	check(host.body.sprite_frames.get_frame_count("down_s") == 7
		and host.body.sprite_frames.get_frame_count("aid_e") == 11
		and host.body.sprite_frames.get_frame_count("down_death_nw") == 8,
		"Poses de caída, asistencia y muerte están disponibles")
	session.actor_damaged(host, host.combat.max_health)
	await process_frame
	await process_frame
	check(host.combat.life_state == Life.DEAD and rules.defeat == Defeat.SOLO
		and hall.defeat_screen.panel.visible and not hall.defeat_screen.restart.disabled,
		"Vida agotada en solitario: derrota y reinicio manual")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var captured := root.get_texture().get_image().save_png("res://.godot/art-pilot/v09-solo-defeat.png")
		check(captured == OK, "Captura de derrota individual")
	var frozen: Vector2 = hall.enemy.position
	await physics_frame
	check(session.encounter == 0 and hall.enemy.position == frozen, "La derrota detiene el encuentro")
	hall.defeat_screen.restart.pressed.emit()
	await physics_frame
	await physics_frame
	check(session.encounter == 1 and host.combat.is_active() and rules.defeat == Defeat.NONE,
		"Reinicio devuelve vida y limpia el estado")

	session.set_physics_process(false)
	session.coop_started = true
	var guest: SurvivorPlayer = hall.spawn_player(2, Vector2(0, -170), false)
	session.other = guest
	host.position = Vector2(0, -150)
	hall.door.set_open(false)
	await physics_frame
	session.actor_damaged(guest, guest.combat.health)
	check(guest.combat.life_state == Life.INCAPACITATED and guest.combat.rescue_left == 40.0,
		"La caída cooperativa abre una ventana de 40 segundos")
	check(not rules.can_revive(host, guest), "La puerta bloquea el rescate aunque el compañero esté cerca")
	var at := guest.position
	var ammo := guest.combat.magazine
	var medkit: int = guest.combat.inventory.next_id
	guest.combat.inventory.add("medkit", 1)
	guest.apply_motion(Vector2.RIGHT, Vector2.RIGHT, DT)
	session._combat_action(guest, true, true)
	session._apply_inventory(guest, "use", medkit, Vector2i.ZERO, false, 0, guest.combat.inventory.revision)
	check(guest.position == at and guest.combat.magazine == ammo and guest.combat.reload_left == 0.0
		and guest.combat.inventory.count("medkit") == 1 and not guest.torch.visible,
		"Incapacitado sin movimiento, combate ni uso de objetos")

	hall.door.set_open(true)
	await physics_frame
	var loot: int = hall.scene_items.next_id
	hall.scene_items.add("ammo", 2, host.position, {})
	session._actions(host, false, true, loot)
	check(hall.scene_items.rows.has(loot) and hall.door.is_open, "Reanimar tiene prioridad sobre puerta y recogida")
	rules.advance(1.0, host, guest, true, false)
	check(is_equal_approx(host.aid_progress, 1.0 / 3.0), "Progreso basado en tres segundos continuos")
	rules.advance(DT, host, guest, false, false)
	check(host.aid_progress < 0.0 and rules.progress == 0.0, "Soltar E cancela y borra el progreso")
	rules.advance(1.0, host, guest, true, false)
	host.position = Vector2(100, -115)
	rules.advance(DT, host, guest, true, false)
	check(host.aid_progress < 0.0, "Alejarse interrumpe el rescate")

	host.position = Vector2(0, -150)
	rules.advance(DT, host, guest, false, false)
	rules.advance(2.99, host, guest, true, false)
	check(not guest.combat.is_active(), "Antes del plazo, el compañero sigue incapacitado")
	rules.advance(DT, host, guest, true, false)
	guest.update_pose(Vector2.ZERO)
	check(guest.combat.is_active() and guest.combat.health == 25 and guest.combat.magazine == ammo
		and guest.combat.inventory.count("medkit") == 1 and str(guest.body.animation).begins_with("down_"),
		"Reanimación devuelve un cuarto de vida y muestra la recuperación")

	session.actor_damaged(guest, guest.combat.health)
	rules.advance(2.99, host, guest, true, false)
	session.actor_damaged(host, host.combat.health)
	rules.advance(DT, host, guest, true, false)
	check(rules.defeat == Defeat.BOTH_DOWN and guest.combat.life_state == Life.INCAPACITATED
		and host.combat.life_state == Life.INCAPACITATED and host.aid_progress < 0.0,
		"Si el rescatador cae antes de completar, los dos incapacitados pierden")

	session._reset_encounter()
	host.position = Vector2(0, -150)
	guest.position = Vector2(0, -170)
	hall.door.set_open(true)
	rules.rescue_window = 3.0
	await physics_frame
	session.actor_damaged(guest, guest.combat.health)
	rules.advance(3.0, host, guest, true, false)
	check(rules.defeat == Defeat.RESCUE_EXPIRED and guest.combat.life_state == Life.DEAD,
		"El plazo de rescate vence antes de una reanimación en el mismo paso")
	await process_frame
	hall.defeat_screen.menu.pressed.emit()
	await process_frame
	await process_frame
	check(is_instance_valid(current_scene) and current_scene.scene_file_path == "res://game/menu.tscn",
		"Volver al menú abandona el encuentro")
	quit(1 if failures else 0)

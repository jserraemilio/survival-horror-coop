extends SceneTree

const MANSION := preload("res://game/mansion/mansion.tscn")
const POWER := preload("res://game/mansion/power_puzzle.gd")
const Phase := POWER.Phase

var args := OS.get_cmdline_user_args()
var capture := "--capture" in args
var hall
var session
var power: POWER
var actor: SurvivorPlayer
var child := 0
var failures := 0
var cues: Array[String] = []


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func():
		check(false, "Tiempo agotado verificando el suministro")
		finish())
	run.call_deferred()


func run() -> void:
	root.add_child(MANSION.instantiate())
	hall = root.get_node("Hall")
	session = hall.session
	power = hall.power
	actor = hall.local_player
	actor.set_physics_process(false)
	hall.feedback_played.connect(func(kind: String): cues.append(kind))
	await ticks(3)
	if session.hosting:
		await host()
	elif "--local-client" in args:
		await guest()
	else:
		await solo()
	finish()


func finish() -> void:
	if child > 0 and OS.is_process_running(child):
		OS.kill(child)
	print("Fallos suministro: ", failures)
	quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	if ok:
		print("OK  ", label)
	else:
		failures += 1
		push_error(label)


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


func until(predicate: Callable, label: String, limit := 240) -> bool:
	for i in limit:
		if predicate.call():
			check(true, label)
			return true
		await physics_frame
	check(false, label)
	return false


func tile(uv: Vector2, deck := 0) -> Vector2:
	return hall.floors[deck].world(uv)


func walk(at: Vector2) -> void:
	for i in 310:
		var offset := at - actor.position
		if Ground.distance(at, actor.position) < 3.0:
			break
		actor.controls.emit(offset.normalized(), offset.normalized(), false, false)
		await physics_frame
	actor.controls.emit(Vector2.ZERO, actor.direction, false, false)
	await ticks(8)
	check(Ground.distance(at, actor.position) < 7.0, "Recorrido a pie hasta %s" % at)


func use() -> void:
	actor.controls.emit(Vector2.ZERO, actor.direction, false, true)


func hold(ticks_to_hold: int) -> void:
	Input.action_press("interact")
	for i in ticks_to_hold:
		actor.controls.emit(Vector2.ZERO, actor.direction, false, i == 0)
		await physics_frame
	Input.action_release("interact")
	actor.controls.emit(Vector2.ZERO, actor.direction, false, false)


func on_ground(kind: String) -> int:
	var total := 0
	for row in hall.scene_items.rows.values():
		if row.kind == kind:
			total += row.count
	return total


func pristine() -> bool:
	return (power.phase == Phase.EMPTY and power.gate.locked and not power.gate.is_open
			and not power.gate.get_node("Collision").disabled and power.gate.get_node("Occluder").visible
			and power.bypass_left == 0.0 and power.holder == null and power.switch_request == null
			and on_ground("fuse") == 1 and actor.combat.inventory.count("fuse") == 0)


func solo() -> void:
	check(pristine(), "El encuentro arranca sin corriente y con un único fusible")
	hall.enemy.health = 0
	await walk(tile(Vector2(3.0, 2.25)))
	use()
	check(actor.combat.inventory.count("service_note") == 1, "La pista se recoge como nota examinable")
	for item in actor.combat.inventory.entries:
		if item.kind == "service_note":
			hall.inventory_panel.toggle()
			hall.inventory_panel.selected = item.id
			hall.inventory_panel._choose("examine", item.id)
			await ticks(5)
			var details: Label = hall.inventory_panel.details
			var heading: Label = hall.inventory_panel.title_label
			var text_height := details.get_line_count() * details.get_line_height()
			var available_height: float = hall.inventory_panel.action_list.position.y - details.position.y
			check(heading.get_line_count() == 1 and details.text.contains("interruptor") and text_height <= available_height,
					"La pista completa cabe en el inventario (%d/%d px)" % [text_height, available_height])
			await shot("nota")
			hall.inventory_panel.toggle()
			await ticks(3)
			break
	await walk(tile(Vector2(4.35, 3.05)))
	use()
	await walk(tile(Vector2(5.55, 4.65)))
	await walk(tile(Vector2(7.25, 4.65)))
	await walk(tile(Vector2(8.35, 3.57)))
	use()
	await walk(tile(Vector2(9.60, 3.57)))
	await walk(tile(Vector2(11.98, 2.83)))
	use()
	await walk(tile(Vector2(11.98, -3.76)))
	await walk(tile(Vector2(13.58, -3.15)))
	await shot("fusible")
	use()
	check(on_ground("fuse") == 0 and actor.combat.inventory.count("fuse") == 1,
			"Hay paso a pie hasta el fusible y recogerlo retira la única copia del suelo")
	var fuse_id := 0
	for item in actor.combat.inventory.entries:
		if item.kind == POWER.FUSE:
			fuse_id = item.id
	session.inventory_operation("drop", fuse_id, Vector2i.ZERO, false, 0)
	check(on_ground("fuse") == 1 and actor.combat.inventory.count("fuse") == 0, "El fusible se puede compartir al soltarlo")
	use()
	await walk(tile(Vector2(11.98, -3.76)))
	await walk(tile(Vector2(11.98, 3.67)))
	await walk(tile(Vector2(14.73, 4.36)))
	await walk(tile(Vector2(14.73, 6.32)))
	await shot("cuadro")
	use()
	use()
	check(power.phase == Phase.INSTALLED and actor.combat.inventory.count("fuse") == 0 and on_ground("fuse") == 0,
			"Instalar dos veces solo consume un fusible y el cierre sigue bloqueado")
	await walk(tile(Vector2(14.35, 7.92)))
	actor.combat.inventory.add("key", 1)
	use()
	check(power.gate.locked and not power.gate.is_open and actor.combat.inventory.count("key") == 1,
			"La llave del vestíbulo no libera el cierre sin corriente")
	var reserve: Dictionary = hall.scene_items.rows[6]
	var ray := PhysicsRayQueryParameters2D.create(actor.position, reserve.at,
			Ground.solid_mask(0), [actor.get_rid()])
	check(actor.get_world_2d().direct_space_state.intersect_ray(ray).get("collider") == power.gate,
			"La hoja cerrada separa al jugador del botiquín")
	await shot("puerta")
	await walk(tile(Vector2(14.73, 6.32)))
	await hold(5)
	check(power.phase == Phase.CONTACT, "El puente en solitario permanece activo al soltar E")
	for i in 1820:
		await physics_frame
	check(power.phase == Phase.INSTALLED and power.bypass_left == 0.0, "El puente caduca y el fusible sigue instalado")
	await hold(5)
	await walk(tile(Vector2(14.73, 4.36)))
	await walk(tile(Vector2(9.54, 3.54)))
	await walk(tile(Vector2(8.36, 3.54)))
	await walk(tile(Vector2(7.50, 4.66)))
	await walk(tile(Vector2(6.6, 4.66)))
	await walk(hall.stair.head - Ground.TILE_V * 0.95)
	await walk(tile(Vector2(2.6, 2.60), 1))
	await walk(tile(Vector2(0.79, 1.55), 1))
	check(actor.floor_id == 1 and power.bypass_left > 10.0, "Hay tiempo para volver andando y subir al interruptor")
	await shot("rellano")
	use()
	await ticks(4)
	check(power.phase == Phase.POWERED and not power.gate.locked and not power.gate.is_open,
			"El interruptor alimenta la puerta y la hoja queda lista para abrirse")
	await shot("restablecido")
	actor.arrive(0, tile(Vector2(14.35, 7.92)))
	await ticks(4)
	use()
	check(power.gate.is_open and power.gate.get_node("Collision").disabled
			and not power.gate.get_node("Occluder").visible, "Abrir retira la colisión y la sombra de la hoja")
	await walk(tile(Vector2(12.74, 7.72)))
	use()
	check(actor.combat.inventory.count("medkit") == 1, "Se puede cruzar la puerta y recoger el botiquín")
	await shot("acceso")
	check(cues.count("power_fuse") == 1 and cues.count("power_contact") == 2 and cues.count("power_release") == 1
			and cues.count("power_on") == 1, "Cada transición significativa emite una sola señal sonora")
	for cue in ["power_fuse", "power_contact", "power_release", "power_on"]:
		var sound: AudioStreamWAV = hall.combat_feedback._make_sound(cue)
		check(sound.get_length() > 0.1 and sound.data.count(0) < sound.data.size() / 2,
				"Se genera audio con señal para %s" % cue)
	session.request_restart()
	await ticks(4)
	check(pristine() and hall.enemy.health == hall.enemy.max_health and actor.floor_id == 0,
			"Reiniciar restaura la puerta, el fusible, el infectado y el punto de partida")


func spawn_guest(attempt: int) -> void:
	var opts := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ".godot/power-guest-%d.log" % attempt, "--script", "res://tests/power.gd",
		"--", "--local-client", "--attempt=%d" % attempt])
	for arg in args:
		if arg.begins_with("--port="):
			opts.append(arg)
	child = OS.create_process(OS.get_executable_path(), opts)
	check(child > 0, "Arranca el invitado local %d" % attempt)


func host() -> void:
	hall.enemy.health = 0
	spawn_guest(1)
	if not await until(func(): return session.joined, "Conecta el primer invitado"):
		return
	session.other.arrive(0, power.fuse_spawn)
	if not await until(func(): return not session.joined and not OS.is_process_running(child),
			"El invitado se desconecta después de recoger el fusible"):
		return
	var saved := preload("res://game/inventory/inventory_model.gd").new()
	saved.restore(session.guest_inventory)
	check(OS.get_process_exit_code(child) == 0 and on_ground("fuse") == 1 and saved.count("fuse") == 0,
			"La desconexión devuelve un único fusible a la biblioteca")
	actor.arrive(0, power.fuse_spawn)
	await ticks(3)
	use()
	actor.arrive(0, tile(Vector2(14.73, 6.32)))
	await ticks(3)
	use()
	await ticks(3)
	await hold(5)
	check(power.phase == Phase.CONTACT, "El anfitrión puede activar el puente mientras está solo")
	spawn_guest(2)
	if not await until(func(): return session.joined, "Conecta el segundo invitado"):
		return
	check(power.phase == Phase.INSTALLED and power.bypass_left == 0.0, "La incorporación cancela el puente solitario")
	Input.action_press("interact")
	actor.controls.emit(Vector2.ZERO, actor.direction, false, true)
	await ticks(3)
	check(power.holder == actor and power.phase == Phase.CONTACT, "J1 mantiene el contacto en servicio")
	session.actor_damaged(actor, 1)
	await ticks(5)
	check(power.phase == Phase.INSTALLED and power.holder == null, "Un golpe corta el contacto aunque E siga pulsada")
	Input.action_release("interact")
	actor.controls.emit(Vector2.ZERO, actor.direction, false, false)
	await ticks(4)
	Input.action_press("interact")
	actor.controls.emit(Vector2.ZERO, actor.direction, false, true)
	await ticks(4)
	Input.action_release("interact")
	actor.controls.emit(Vector2.ZERO, actor.direction, false, false)
	await ticks(4)
	check(power.phase == Phase.INSTALLED, "Soltar la palanca corta el contacto en cooperativo")
	session.other.arrive(1, tile(Vector2(0.79, 1.55), 1))
	if not await until(func(): return not session.other.torch.visible, "J2 avisa desde el rellano tras probar el interruptor"):
		return
	check(power.gate.locked, "El interruptor remoto sin contacto no abre el cierre")
	Input.action_press("interact")
	actor.controls.emit(Vector2.ZERO, actor.direction, false, true)
	await ticks(3)
	check(power.phase in [Phase.CONTACT, Phase.POWERED], "El contacto de J1 vuelve a estar disponible al volver a pulsar E")
	var powered := await until(func(): return power.phase == Phase.POWERED, "El interruptor de J2 completa el contacto de J1")
	Input.action_release("interact")
	actor.controls.emit(Vector2.ZERO, actor.direction, false, false)
	if not powered:
		return
	actor.arrive(0, tile(Vector2(14.35, 7.92)))
	await ticks(4)
	use()
	if not await until(func(): return session.other.torch.visible, "J2 confirma que ha recibido la apertura"):
		return
	session.request_restart()
	await ticks(12)
	check(pristine() and session.joined, "J1 reinicia ambas ventanas con la conexión activa")
	hall.enemy.health = 0
	session.other.arrive(0, power.fuse_spawn)
	if not await until(func(): return session.other.combat.inventory.count("fuse") == 1, "J2 recoge el fusible tras reiniciar"):
		return
	session.other.arrive(0, tile(Vector2(14.73, 6.32)))
	if not await until(func(): return power.holder == session.other, "J2 instala el fusible y mantiene el contacto desde servicio"):
		return
	actor.arrive(1, tile(Vector2(0.79, 1.55), 1))
	await ticks(3)
	use()
	await until(func(): return not session.joined and not OS.is_process_running(child),
			"J2 recibe el cierre liberado por J1 y se desconecta")
	check(power.phase == Phase.POWERED and not power.gate.locked and on_ground("fuse") == 0
			and OS.get_process_exit_code(child) == 0, "El suministro persiste al salir J2 sin recuperar el fusible instalado")


func guest() -> void:
	if not await until(func(): return session.has_snapshot and session.inventory_synced, "J2 recibe el encuentro"):
		return
	if "--attempt=1" in args:
		if not await collect_remote_fuse():
			return
	else:
		if not await until(func(): return actor.floor_id == 1 and power.target(actor) == POWER.Target.SWITCH,
				"J2 alcanza el interruptor de arriba"):
			return
		use()
		if not await until(func(): return hall.notice.contains("contacto de servicio está abierto"),
				"J2 entiende por qué falta corriente"):
			return
		actor.controls.emit(Vector2.ZERO, actor.direction, true, false)
		if not await until(func(): return power.phase == Phase.CONTACT, "J2 recibe el contacto de J1"):
			return
		use()
		if not await until(func(): return power.phase == Phase.POWERED and power.gate.is_open,
				"J2 recibe suministro, cerradura y hoja abierta"):
			return
		check(cues.count("power_on") == 1, "El invitado recibe un único sonido de restablecimiento")
		actor.controls.emit(Vector2.ZERO, actor.direction, true, false)
		if not await until(func(): return session.encounter == 1 and session.inventory_synced and pristine(),
				"J2 recibe el reinicio completo"):
			return
		session._request.rpc_id(1, false, true, 7, false, 0, 0, -1, POWER.Target.NONE)
		if not await collect_remote_fuse():
			return
		if not await until(func(): return power.target(actor) == POWER.Target.SERVICE, "J2 llega al cuadro de servicio"):
			return
		use()
		if not await until(func(): return power.phase == Phase.INSTALLED and actor.combat.inventory.count("fuse") == 0,
				"J2 ve confirmada la instalación sin duplicar el fusible"):
			return
		Input.action_press("interact")
		for i in 150:
			actor.controls.emit(Vector2.ZERO, actor.direction, false, i == 0)
			await physics_frame
			if power.phase == Phase.POWERED:
				break
		Input.action_release("interact")
		check(power.phase == Phase.POWERED and not power.gate.locked, "J2 recibe el éxito con los papeles invertidos")
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func collect_remote_fuse() -> bool:
	if not await until(func(): return Ground.distance(actor.position, power.fuse_spawn) < 8.0,
			"J2 está al alcance del fusible"):
		return false
	use()
	return await until(func(): return actor.combat.inventory.count("fuse") == 1 and on_ground("fuse") == 0,
			"J2 recibe el único fusible y su retirada del suelo")


func shot(name: String) -> void:
	if capture:
		await ticks(22)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_webp("res://.godot/power-%s.webp" % name, true, 0.92) == OK,
				"Captura del juego · " + name)

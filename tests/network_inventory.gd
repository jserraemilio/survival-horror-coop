extends SceneTree

var args := OS.get_cmdline_user_args()
var capture := "--capture" in args
var hall
var session
var actor
var combat
var failures := 0

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): push_error("Tiempo ENet agotado"); quit(1))
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK  ", label)
	else:
		failures += 1
		push_error(label)

func wait_for(condition: Callable, label: String, ticks := 240) -> bool:
	for i in ticks:
		if condition.call():
			check(true, label)
			return true
		await physics_frame
	check(false, label)
	return false

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func capture_panel(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://.godot/%s.png" % label) == OK, "Captura " + label)

func run() -> void:
	hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	session = hall.get_node("Session")
	actor = hall.local_player
	actor.set_physics_process(false)
	combat = actor.get_node("Combat")
	await physics_frame
	if session.hosting:
		await host()
	else:
		await guest()
	quit(1 if failures else 0)

func spawn_guest(attempt: int) -> int:
	var opts := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ".godot/inventory-guest-%d.log" % attempt, "--script", "res://tests/network_inventory.gd",
		"--", "--local-client", "--attempt=%d" % attempt])
	for arg in args:
		if arg.begins_with("--port="):
			opts.append(arg)
	if capture and attempt == 1:
		opts.append("--capture")
	else:
		opts.insert(0, "--headless")
	return OS.create_process(OS.get_executable_path(), opts)

func host() -> void:
	hall.enemy.speed = 0.0
	actor.position = Vector2(46, 54)
	actor.face(Vector2.UP)
	var pid := spawn_guest(1)
	if not await wait_for(func(): return session.joined, "Invitado conectado"):
		return
	place_guest(Vector2(70, 42))
	var remote = session.other.get_node("Combat")
	await frames(9)
	# If the guest's request arrived first, this is a stale attempt at the same pickup.
	session._actions(actor, false, true, 3)
	if not await wait_for(func(): return session.joined and session.other.get_node("Combat").inventory.item(2).rotated, "Giro del invitado confirmado por el anfitrión"):
		return
	check(combat.reserve + remote.reserve == 54 and not hall.scene_items.rows.has(3),
		"La recogida disputada solo entrega 18 cartuchos en total")
	check(hall.scene_items.rows.has(1), "Petición remota fuera de alcance rechazada")
	if capture:
		hall.inventory_panel.toggle()
		await capture_panel("inventory-host")
		hall.inventory_panel.toggle()
	combat.inventory.set_magazine(4)
	session.inventory_operation("drop", combat.inventory.equipped, Vector2i.ZERO, false, 0)
	check(combat.inventory.equipped == 0 and not combat.can_fire(), "Soltar desarma al anfitrión")
	if not await wait_for(func(): return session.joined and session.other.get_node("Combat").inventory.equipped > 1, "El invitado equipa la pistola transferida"):
		return
	check(remote.magazine == 4 and not hall.scene_items.rows.has(7), "El cargador se conserva y el objeto desaparece del suelo")
	place_guest(Vector2(-4, -85))
	if not await wait_for(func(): return not hall.scene_items.rows.has(1), "Recogida de llave del invitado"):
		return
	place_guest(Vector2(6, -134))
	if not await wait_for(func(): return not hall.door.locked and hall.door.is_open, "La llave del invitado desbloquea el paso"):
		if is_instance_valid(session.other):
			print("Posición autoritativa del invitado en la cerradura: ", session.other.position)
		return
	check(remote.inventory.count("key") == 0, "Cerradura consume una única llave")
	place_guest(Vector2(-95, 29))
	remote.health = 32
	if not await wait_for(func(): return session.joined and session.other.get_node("Combat").health == 72, "El anfitrión valida la curación"):
		return
	check(remote.inventory.count("medkit") == 0, "El anfitrión consume el botiquín")
	var reserve_before: int = remote.reserve
	if not await wait_for(func(): return session.joined and session.other.get_node("Combat").magazine == 6, "El anfitrión completa la recarga"):
		return
	check(remote.reserve == reserve_before - 2, "El anfitrión descuenta la reserva")
	hall.scene_items.add("ammo", 200, Vector2(-70, 32))
	if not await wait_for(func(): return hall.scene_items.rows[8].count < 200, "Recogida parcial recibida por el anfitrión"):
		return
	var left: int = hall.scene_items.rows[8].count
	if not await wait_for(func(): return not OS.is_process_running(pid) and not session.joined, "Invitado salió"):
		return
	check(OS.get_process_exit_code(pid) == 0, "Resultado del primer invitado")
	var saved := preload("res://game/inventory/inventory_model.gd").new()
	saved.restore(session.guest_inventory)
	check(left > 0 and saved.count("ammo") + left == reserve_before - 2 + 200, "El suelo y el inventario conservan todos los cartuchos")
	pid = spawn_guest(2)
	if not await wait_for(func(): return session.joined, "Reconexión ENet"):
		return
	remote = session.other.get_node("Combat")
	check(remote.inventory.count("pistol") == 2 and remote.inventory.equipped > 1 and remote.health == 72,
		"El anfitrión recupera inventario, salud y equipamiento del mismo puesto")
	await frames(45)
	session.request_restart()
	await frames(2)
	check(session.joined and session.encounter == 1 and combat.inventory.count("pistol") == 1, "Reinicio sincronizado sin cerrar ENet")
	if await wait_for(func(): return not OS.is_process_running(pid) and not session.joined, "Finaliza la prueba de reconexión"):
		check(OS.get_process_exit_code(pid) == 0, "Resultado del invitado reconectado")
		check(session.guest_inventory[1].size() == 2, "La solicitud del encuentro antiguo no modificó el inventario restaurado")

func place_guest(at: Vector2) -> void:
	session.other.velocity = Vector2.ZERO
	session.other.position = at
	session.other.reset_physics_interpolation()

func guest() -> void:
	if not await wait_for(func(): return session.inventory_synced and session.has_snapshot, "Estado inicial de recursos y movimiento"):
		return
	if "--attempt=2" in args:
		check(combat.inventory.count("pistol") == 2 and combat.magazine == 6 and not hall.door.locked
			and combat.health == 72, "Recupera lo equipado, la vida y el cargador sin duplicarlos")
		if not await wait_for(func(): return session.encounter == 1 and session.inventory_synced, "El invitado recibe el reinicio"):
			return
		check(combat.inventory.count("pistol") == 1 and combat.reserve == 18 and hall.door.locked
			and hall.scene_items.rows.size() == 6 and combat.health == 100, "Recursos iniciales restaurados una sola vez")
		session._inventory_request.rpc_id(1, "drop", 1, Vector2i.ZERO, false, 0, combat.inventory.revision, 0)
		await frames(10)
		check(combat.inventory.count("pistol") == 1 and hall.scene_items.rows.size() == 6,
			"Una operación atrasada no modifica el nuevo encuentro")
		session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		return

	if not await wait_for(func(): return actor.target.distance_to(Vector2(70, 42)) < 1.0, "Invitado dentro de alcance de la pila"):
		return
	session._request.rpc_id(1, false, true, 1, false, session.encounter)
	session._request.rpc_id(1, false, true, 3, false, session.encounter)
	session._request.rpc_id(1, false, true, 3, false, session.encounter)
	if not await wait_for(func(): return not hall.scene_items.rows.has(3), "Desaparición de la pila replicada"):
		return
	var before: Array = combat.inventory.snapshot()
	session.inventory_operation("place", 2, Vector2i(-1, 0), true, 0)
	await frames(9)
	check(combat.inventory.snapshot() == before, "El anfitrión rechaza mover fuera de los límites")
	session.inventory_operation("place", 2, Vector2i(3, 2), true, 0)
	if not await wait_for(func(): return combat.inventory.item(2).rotated, "Rotación replicada al invitado"):
		return
	var rounds: int = combat.reserve
	var split_id: int = combat.inventory.next_id
	session.inventory_operation("split", 2, Vector2i.ZERO, false, 4)
	if not await wait_for(func(): return not combat.inventory.item(split_id).is_empty(), "División remota validada"):
		return
	session.inventory_operation("merge", split_id, Vector2i.ZERO, false, 2)
	if not await wait_for(func(): return combat.inventory.item(split_id).is_empty(), "Combinación remota validada"):
		return
	check(combat.reserve == rounds, "Las operaciones no cambian la cantidad de cartuchos")
	if not await wait_for(func(): return hall.scene_items.rows.has(7) and not session.partner_armed, "Pistola soltada y desarme del compañero replicados"):
		return
	if not await wait_for(func(): return str(session.other.body.animation).begins_with("idle_"),
			"El invitado ve al anfitrión con las manos libres"):
		return
	session._controls(Vector2.ZERO, Vector2.UP, false, true)
	if not await wait_for(func(): return combat.inventory.count("pistol") == 2, "Invitado recoge la pistola del compañero"):
		return
	check(actor.body.action == SurvivorAnimation.Action.PICKUP, "El gesto acompaña a la recogida confirmada")
	var transferred: int = combat.inventory.next_id - 1
	session.inventory_operation("equip", transferred, Vector2i.ZERO, false, 0)
	if not await wait_for(func(): return combat.inventory.equipped == transferred, "Equipamiento confirmado en el inventario remoto"):
		return
	check(combat.magazine == 4, "La pistola recibida muestra sus cuatro cartuchos")
	if capture:
		hall.inventory_panel.toggle()
		hall.inventory_panel.selected = transferred
		hall.inventory_panel.refresh()
		await capture_panel("inventory-guest")
		hall.inventory_panel.toggle()
	if not await wait_for(func(): return hall.scene_items.nearest(actor) == 1, "Invitado frente a la llave"):
		return
	session._controls(Vector2.ZERO, Vector2.UP, false, true)
	if not await wait_for(func(): return combat.inventory.count("key") == 1, "Llave visible en el inventario del invitado"):
		return
	if not await wait_for(func(): return hall.door.in_reach(actor) and actor.target.y < -122, "Invitado frente a la cerradura"):
		print("Posición del invitado en la cerradura: ", actor.position, " (objetivo: ", actor.target, ")")
		return
	session._controls(Vector2.ZERO, Vector2.UP, false, true)
	if not await wait_for(func(): return not hall.door.locked and hall.door.is_open, "Puerta y cerradura sincronizadas"):
		return
	if not await wait_for(func(): return actor.body.action == SurvivorAnimation.Action.INTERACT,
			"El gesto acompaña a la apertura confirmada"):
		return
	if not await wait_for(func(): return hall.scene_items.nearest(actor) == 2 and combat.health == 32, "Salud baja y botiquín alcanzable"):
		return
	session._controls(Vector2.ZERO, Vector2.UP, false, true)
	if not await wait_for(func(): return combat.inventory.count("medkit") == 1, "Botiquín recibido"):
		return
	var medkit: int = combat.inventory.next_id - 1
	session.inventory_operation("use", medkit, Vector2i.ZERO, false, 0)
	if not await wait_for(func(): return combat.health == 72 and combat.inventory.count("medkit") == 0, "Curación y consumo sincronizados"):
		return
	var reserve_before: int = combat.reserve
	session._send_guest_combat(false, false, true, Vector2.ZERO)
	if not await wait_for(func(): return combat.magazine == 6, "Recarga replicada desde el inventario"):
		return
	check(combat.reserve == reserve_before - 2, "La reserva baja en la misma actualización del cargador")
	if not await wait_for(func(): return hall.scene_items.rows.has(8), "Pila grande recibida en el invitado"):
		return
	session._controls(Vector2.ZERO, Vector2.UP, false, true)
	if not await wait_for(func(): return hall.scene_items.rows[8].count < 200, "El resto de la pila sigue visible"):
		return
	check(hall.scene_items.rows[8].count + combat.reserve == reserve_before - 2 + 200, "Recogida parcial conserva el total en ambos estados")
	await frames(5)
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

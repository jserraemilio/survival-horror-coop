extends SceneTree

const MODEL := preload("res://game/inventory/inventory_model.gd")

var failures := 0
var hall
var actor
var panel
var combat
var session

func _initialize() -> void:
	create_timer(12).timeout.connect(func(): push_error("Tiempo agotado"); quit(1))
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK  ", label)
	else:
		failures += 1
		push_error(label)

func model_checks() -> void:
	var bag := MODEL.new(Vector2i(1, 2))
	check(bag.add("ammo", 20) == 20 and bag.item(1).rotated, "Colocación automática en el único giro que cabe")
	var layout := bag.snapshot()
	check(not bag.place(1, Vector2i.ZERO, false) and not bag.place(1, Vector2i(-1, 0), true)
		and not bag.place(1, Vector2i(2147483647, 0), true)
		and bag.snapshot() == layout, "Rechaza fuera de la cuadrícula sin mover el original")
	check(bag.add("ammo", 10) == 4 and bag.count("ammo") == 24, "Llena primero la pila y devuelve la cantidad recogida")
	check(not bag.split(1, 6) and bag.count("ammo") == 24, "División sin espacio conserva la pila")
	var large := MODEL.new()
	large.add("pistol", 1, {"rounds": 3})
	large.add("ammo", 30)
	check(not large.place(1, Vector2i(2, 0), false), "Rechaza superposición")
	check(large.split(2, 8) and large.count("ammo") == 30, "Divide una cantidad concreta")
	check(large.merge(4, 3) and large.item(4).is_empty() and large.item(3).count == 14, "Combina pilas y elimina la vacía")
	check(large.merge(3, 2) and large.item(2).count == 24 and large.item(3).count == 6, "Combina parcialmente hasta el límite")
	check(not large.merge(1, 2) and not large.split(2, 0), "Rechaza cantidades y tipos incompatibles")
	large.equip(1)
	var copy := MODEL.new()
	copy.restore(large.snapshot())
	copy.set_magazine(1)
	check(large.magazine() == 3 and copy.magazine() == 1, "La copia no comparte el estado del arma")
	check(large.remove(1, 1) == 1 and large.equipped == 0, "Quitar la pistola libera el equipamiento")

func mouse(button: MouseButton, pressed: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = pressed
	root.push_input(event, true)

func move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)

func point(cell: Vector2) -> Vector2:
	return panel.panel_at + panel.GRID_OFFSET + (cell + Vector2(0.5, 0.5)) * panel._cell_size()

func capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://.godot/%s.png" % label) == OK, "Captura " + label)

func run() -> void:
	model_checks()
	hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	actor = hall.local_player
	panel = hall.inventory_panel
	combat = actor.get_node("Combat")
	session = hall.get_node("Session")
	await process_frame
	key(KEY_I)
	check(panel.visible and not paused, "I abre el inventario sin pausar")
	combat.cooldown = 1.0
	await physics_frame
	await physics_frame
	check(combat.cooldown < 1.0, "El tiempo del combate avanza con el inventario abierto")
	var saved: Vector2 = actor.position
	var direction: Vector2 = actor.direction
	actor.controls.emit(Vector2.RIGHT, Vector2.UP, true, true)
	check(actor.position == saved and actor.torch.visible and actor.direction == direction, "Bloquea movimiento y uso durante la interfaz")
	await capture("inventory-solo")
	var pistol := point(Vector2.ZERO)
	mouse(MOUSE_BUTTON_LEFT, true, pistol)
	move(point(Vector2(-2, 0)))
	mouse(MOUSE_BUTTON_LEFT, false, point(Vector2(-2, 0)))
	check(combat.inventory.item(1).cell == Vector2i.ZERO and not panel.dragging, "La IU devuelve un arrastre inválido")
	var stack := point(Vector2(3, 0))
	mouse(MOUSE_BUTTON_LEFT, true, stack)
	move(point(Vector2(5, 0)))
	key(KEY_R)
	check(panel.dragging and panel.rotated and combat.reload_left == 0.0, "R gira la vista previa")
	await capture("inventory-drag")
	mouse(MOUSE_BUTTON_LEFT, false, point(Vector2(5, 0)))
	check(combat.inventory.item(2).cell == Vector2i(5, 0) and combat.inventory.item(2).rotated, "La IU coloca la pila girada")
	mouse(MOUSE_BUTTON_LEFT, true, point(Vector2(5, 0)))
	move(point(Vector2(4, 2)))
	key(KEY_ESCAPE)
	mouse(MOUSE_BUTTON_LEFT, false, point(Vector2(4, 2)))
	check(panel.visible and combat.inventory.item(2).cell == Vector2i(5, 0), "Escape cancela el arrastre")
	mouse(MOUSE_BUTTON_RIGHT, true, point(Vector2(5, 0)))
	check(panel.context.visible and panel.selected == 2, "Clic derecho abre las acciones")
	for button in panel.context_box.get_children():
		if button.text == "Dividir pila":
			button.pressed.emit()
			break
	var amount: SpinBox = panel.context_box.get_child(0)
	amount.value = 4
	panel.context_box.get_child(1).pressed.emit()
	check(combat.inventory.item(3).count == 4, "El menú divide la cantidad elegida")
	key(KEY_I)
	check(not panel.visible and not hall.get_node("Options").panel.visible, "Cerrar devuelve al juego")
	await physics_frame
	await physics_frame

	# Use the actual nearest-object interaction before approaching the lock.
	actor.position = Vector2(0, -135)
	actor.controls.emit(Vector2.ZERO, Vector2.UP, false, true)
	check(hall.door.locked and not hall.door.is_open, "La puerta rechaza abrir sin llave")
	actor.position = Vector2(-4, -85)
	actor.controls.emit(Vector2.ZERO, Vector2.UP, false, true)
	check(combat.inventory.count("key") == 1 and not hall.scene_items.rows.has(1), "E recoge la llave del suelo")
	actor.position = Vector2(0, -135)
	actor.controls.emit(Vector2.ZERO, Vector2.UP, false, true)
	check(not hall.door.locked and hall.door.is_open and combat.inventory.count("key") == 0, "E consume la llave al desbloquear")

	actor.position = Vector2(68, 34)
	combat.inventory = MODEL.new(Vector2i(2, 1))
	combat.inventory.add("ammo", 19)
	actor.controls.emit(Vector2.ZERO, Vector2.UP, false, true)
	check(combat.reserve == 24 and hall.scene_items.rows[3].count == 13,
		"La recogida parcial conserva el resto en el escenario")
	actor.controls.emit(Vector2.ZERO, Vector2.UP, false, true)
	check(combat.reserve == 24 and hall.scene_items.rows[3].count == 13, "Inventario lleno conserva el objeto")
	session.request_restart()
	await physics_frame
	await physics_frame
	check(hall.door.locked and not hall.door.is_open and hall.scene_items.rows[3].count == 18
		and combat.inventory.equipped == 1 and combat.reserve == combat.reserve_start, "Reiniciar restaura inventarios y objetos")
	actor.position = Vector2(-52, 74)
	actor.controls.emit(Vector2.ZERO, Vector2.UP, false, true)
	var note: Dictionary = combat.inventory.item(3)
	check(note.get("kind") == "note", "La nota se puede recoger")
	if not note.is_empty():
		key(KEY_I)
		mouse(MOUSE_BUTTON_RIGHT, true, point(Vector2(note.cell)))
		check(not panel.details.text.contains("Dejé la llave"), "El contenido se reserva para examinar")
		panel.context_box.get_child(0).pressed.emit()
		check(panel.details.text.contains("Dejé la llave"), "Examinar muestra el texto de la nota")
	quit(1 if failures else 0)

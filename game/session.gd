extends Node

# Slots are stable in both windows. Only ENet assigns the guest's peer ID.
const PORT := 27841
const LOOPBACK := "127.0.0.1"
const START := Vector2(-56, -6)
const SECOND := Vector2(56, -6)

var hall
var local
var other
var peer: ENetMultiplayerPeer
var guest_id := 0
var hosting := false
var joined := false
var has_snapshot := false
var retry := false
var guest_motion := Vector2.ZERO
var guest_aim := Vector2.LEFT
var input_age := 0.0
var connecting_time := 0.0
var role := ""


func start(room: Node2D) -> void:
	hall = room
	var args := OS.get_cmdline_user_args()
	var pair := "--local-host" in args or "--local-client" in args
	hosting = "--host" in args or "--local-host" in args
	var address := LOOPBACK if "--local-client" in args else ""
	var port := PORT
	for arg in args:
		if arg.begins_with("--join="):
			address = arg.trim_prefix("--join=")
		if arg.begins_with("--port="):
			port = arg.trim_prefix("--port=").to_int()

	var client := not hosting and not address.is_empty()
	local = hall.spawn_player(2 if client else 1, SECOND if client else START, true)
	hall.local_player = local
	local.controls.connect(_controls)
	if not hosting and not client:
		set_physics_process(false)
		return

	role = "J1  ·  Anfitrión" if hosting else "J2  ·  Invitado"
	if DisplayServer.get_name() != "headless":
		get_window().title = "Survival Horror Coop  |  " + role
		if pair:
			_tile_window()
	_mark_local()
	peer = ENetMultiplayerPeer.new()
	var result: Error
	if hosting:
		if pair:
			peer.set_bind_ip(LOOPBACK)
		result = peer.create_server(port, 1)
		if result != OK:
			_fail("Puerto %d no disponible" % port)
			return
		multiplayer.peer_connected.connect(_add_guest)
		multiplayer.peer_disconnected.connect(_remove_guest)
		_status("1/2   ·   Esperando al invitado")
	else:
		result = peer.create_client(address, port)
		if result != OK:
			_fail("No se pudo iniciar la conexión")
			return
		multiplayer.connected_to_server.connect(_connected)
		multiplayer.connection_failed.connect(_fail.bind("No se pudo conectar"))
		multiplayer.server_disconnected.connect(_fail.bind("El anfitrión se ha desconectado"))
		_status("Conectando…")
	multiplayer.multiplayer_peer = peer


func _tile_window() -> void:
	var area := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	var half := area.size.x / 2
	var width := mini(half - 28, (area.size.y - 80) * 16 / 9)
	var size := Vector2i(width, width * 9 / 16)
	get_window().size = size
	get_window().position = area.position + Vector2i(
			(half - width) / 2 + (0 if hosting else half), (area.size.y - size.y) / 2)


func _mark_local() -> void:
	var mark := Polygon2D.new()
	mark.polygon = PackedVector2Array([Vector2(-4, -78), Vector2(4, -78), Vector2(0, -74)])
	mark.color = Color("ffdb91") if hosting else Color("acdfff")
	mark.material = CanvasItemMaterial.new()
	mark.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	local.add_child(mark)
	hall.get_node("Overlay/Connection").modulate = mark.color


func _status(message: String) -> void:
	hall.get_node("Overlay/Connection").text = role + "    " + message
	print(role, "   ", message)


func _add_guest(id: int) -> void:
	guest_id = id
	guest_motion = Vector2.ZERO
	guest_aim = Vector2(-1, -0.35).normalized()
	var spawn := SECOND if local.position.distance_to(SECOND) > 24 else START
	other = hall.spawn_player(2, spawn, false)
	joined = true
	_status("2/2   ·   Conectados")


func _remove_guest(id: int) -> void:
	if id != guest_id:
		return
	joined = false
	guest_id = 0
	other.queue_free()
	other = null
	_status("1/2   ·   Esperando al invitado")


func _connected() -> void:
	other = hall.spawn_player(1, START, false)
	joined = true
	_status("2/2   ·   Conectados")


func _fail(reason: String) -> void:
	if retry:
		return
	joined = false
	retry = true
	if is_instance_valid(other):
		other.queue_free()
		other = null
	_status(reason + "   ·   [R] Reintentar")
	set_physics_process(false)
	local.set_physics_process(false)
	peer.close()


func _unhandled_key_input(event: InputEvent) -> void:
	if retry and event is InputEventKey and event.pressed and event.keycode == KEY_R:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and joined:
		var remote := peer.get_peer(guest_id if hosting else 1)
		if remote != null:
			remote.peer_disconnect_now()


func _controls(motion: Vector2, aim: Vector2, light: bool, use: bool) -> void:
	if peer == null or hosting:
		local.apply_motion(motion, aim, get_physics_process_delta_time())
		_actions(local, light, use)
	elif joined:
		local.face(aim)
		_move.rpc_id(1, motion, aim)
		if light or use:
			_request.rpc_id(1, light, use, hall.door.is_open)


func _actions(actor: CharacterBody2D, light: bool, use: bool) -> void:
	if light:
		actor.torch.visible = not actor.torch.visible
	if use:
		hall.door.interact(actor)


# Motion is replaceable. Discrete actions must arrive once and in order.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _move(motion: Vector2, aim: Vector2) -> void:
	if not hosting or multiplayer.get_remote_sender_id() != guest_id:
		return
	if motion.is_finite() and aim.is_finite():
		guest_motion = motion.limit_length()
		guest_aim = aim.normalized()
		input_age = 0.0


@rpc("any_peer", "call_remote", "reliable")
func _request(light: bool, use: bool, was_open: bool) -> void:
	if hosting and joined and multiplayer.get_remote_sender_id() == guest_id:
		_actions(other, light, use and was_open == hall.door.is_open)


func _physics_process(delta: float) -> void:
	if not joined:
		if not hosting:
			connecting_time += delta
			if connecting_time > 8.0:
				_fail("Sin respuesta del anfitrión")
		return
	if hosting:
		input_age += delta
		if input_age > 0.25:
			guest_motion = Vector2.ZERO
		other.apply_motion(guest_motion, guest_aim, delta)
		_state.rpc_id(guest_id, local.position, local.direction, local.torch.visible,
				other.position, other.torch.visible, hall.door.is_open)
	elif has_snapshot:
		local.follow_snapshot(delta)
		other.follow_snapshot(delta)


@rpc("authority", "call_remote", "unreliable_ordered")
func _state(host_pos: Vector2, host_aim: Vector2, host_light: bool,
		guest_pos: Vector2, guest_light: bool, opened: bool) -> void:
	if hosting or not joined:
		return
	other.target = host_pos
	local.target = guest_pos
	if not has_snapshot:
		for actor in [local, other]:
			actor.position = actor.target
			actor.reset_physics_interpolation()
		has_snapshot = true
	other.face(host_aim)
	other.torch.visible = host_light
	local.torch.visible = guest_light
	if hall.door.is_open != opened:
		hall.door.set_open(opened)

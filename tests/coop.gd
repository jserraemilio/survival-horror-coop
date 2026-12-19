extends SceneTree

# The host starts a real guest twice. Both processes run on loopback.
var hall
var session
var actor
var errors := 0
var args := OS.get_cmdline_user_args()
var capture := "--capture" in args


func _initialize() -> void:
	create_timer(22.0).timeout.connect(func():
		push_error("Tiempo de espera agotado en la prueba ENet")
		quit(1))
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		print("OK  ", label)
	else:
		errors += 1
		push_error(label)


func wait_ticks(count: int) -> void:
	for i in count:
		await physics_frame


func run() -> void:
	hall = preload("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	session = hall.get_node("Session")
	actor = hall.local_player
	actor.set_physics_process(false)
	await physics_frame
	if session.hosting:
		await host()
	else:
		await guest()
	print("Fallos ENet: ", errors)
	quit(1 if errors else 0)


func host() -> void:
	# Leave the door open and the host's torch off before the first join.
	hall.door.locked = false
	actor.position = Vector2(-36, -139)
	actor.face(Vector2.DOWN)
	actor.controls.emit(Vector2.ZERO, Vector2.DOWN, true, true)
	check(hall.door.is_open, "Puerta abierta antes de conectar")
	for attempt in [1, 2]:
		var options := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"),
			"--log-file", ".godot/guest-%d.log" % attempt, "--script", "res://tests/coop.gd",
			"--", "--local-client", "--attempt=%d" % attempt])
		for arg in args:
			if arg.begins_with("--port="):
				options.append(arg)
		if capture and attempt == 1:
			options.append("--capture")
		else:
			options.insert(0, "--headless")
		var pid := OS.create_process(OS.get_executable_path(), options)
		check(pid > 0, "Iniciar el proceso del invitado")
		while not session.joined and OS.is_process_running(pid):
			await physics_frame
		check(session.joined, "Conexión %d" % attempt)
		if not session.joined:
			return
		check(root.get_camera_2d() == actor.get_node("Camera"), "Cámara del anfitrión")
		if attempt == 1:
			while session.joined and session.other.torch.visible:
				await physics_frame
			check(session.joined and session.other.direction.x < -0.9, "Orientación y luz del invitado")
			var peak := Vector2.ZERO
			while session.joined and hall.door.is_open:
				peak = peak.max(session.other.velocity.abs())
				await physics_frame
			check(peak.is_equal_approx(Vector2(114, 57)), "El anfitrión aplica la misma velocidad física a J2 en ambos ejes")
			check(session.joined and session.other.position.y < -175, "El invitado cruzó y cerró")
			actor.controls.emit(Vector2.DOWN, Vector2.DOWN, true, false)
			for i in 12:
				await physics_frame
				actor.controls.emit(Vector2.DOWN, Vector2.DOWN, false, false)
		else:
			await wait_ticks(30)
			session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
			session.joined = false
		while OS.is_process_running(pid):
			await physics_frame
		check(OS.get_process_exit_code(pid) == 0, "Resultado del invitado %d" % attempt)
		await wait_ticks(10)
		if attempt == 1:
			check(not session.joined and session.other == null, "Salida y retirada del invitado")


func guest() -> void:
	while not session.has_snapshot:
		await physics_frame
	check(root.get_camera_2d() == actor.get_node("Camera"), "Cámara del invitado")
	check(not session.other.get_node("Camera").enabled, "Cámara remota desactivada")
	if "--attempt=2" in args:
		check(not hall.door.is_open and session.other.torch.visible, "Estado tras volver a entrar")
		while not session.retry:
			await physics_frame
		check(session.other == null, "Pérdida del anfitrión")
		return
	check(hall.door.is_open and not session.other.torch.visible, "Puerta y luz iniciales")
	actor.controls.emit(Vector2.ZERO, Vector2.LEFT, false, false)
	if capture:
		await wait_ticks(12)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://.godot/coop.png") == OK, "Captura")
	actor.controls.emit(Vector2.ZERO, Vector2.LEFT, true, true)
	await wait_ticks(12)
	check(not actor.torch.visible and hall.door.is_open, "Apagar luz y rechazar puerta lejana")
	await walk_until(Vector2.LEFT, 0)
	await walk_until(Vector2.UP, -160)
	actor.controls.emit(Vector2.ZERO, Vector2.LEFT, false, true)
	await wait_ticks(12)
	check(hall.door.is_open and hall.door.occupied(), "Umbral protegido")
	await walk_until(Vector2.UP, -180)
	actor.controls.emit(Vector2.ZERO, Vector2.LEFT, false, true)
	await wait_ticks(30)
	check(not hall.door.is_open and session.other.torch.visible, "Cierre y luz replicados")
	check(session.other.position.y > -135, "Movimiento replicado del anfitrión")
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func walk_until(direction: Vector2, goal: float) -> void:
	for i in 210:
		var distance: float = actor.target.x if direction.x else actor.target.y
		if distance < goal + 5:
			break
		actor.controls.emit(direction, Vector2.LEFT, false, false)
		await physics_frame
	actor.controls.emit(Vector2.ZERO, Vector2.LEFT, false, false)
	await wait_ticks(18)
	check(Ground.distance(actor.position, actor.target) < 1, "Movimiento estabilizado")

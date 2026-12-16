extends SceneTree
var room
var session
var failed := false
var args := OS.get_cmdline_user_args()

func _initialize() -> void:
	create_timer(20).timeout.connect(func(): push_error("Tiempo agotado"); quit(1))
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)
	else:
		print("OK ", message)

func pause_frames(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	room = load("res://game/hall.tscn").instantiate()
	root.add_child(room)
	session = room.get_node("Session")
	room.local_player.set_physics_process(false)
	if session.hosting:
		room.enemy.position = Vector2(0, -300)
		room.enemy.speed = 0
		room.local_player.position = Vector2(-70, -300)
		room.local_player.face(room.local_player.aim_from_cursor(room.enemy.global_position + Vector2(0, -42)))
		var opt := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--log-file", ".godot/net-combat-guest.log", "--script", "res://tests/network_combat.gd", "--", "--local-client", "--port=27932"])
		if "--capture" in args:
			opt.append("--capture")
		else:
			opt.insert(0, "--headless")
		var pid := OS.create_process(OS.get_executable_path(), opt)
		while not session.joined:
			await physics_frame
		session.other.position = Vector2(70, -300)
		session.other.face(Vector2.LEFT)
		session.guest_aim = Vector2.LEFT
		await pause_frames(30)
		session._combat_action(room.local_player, true, false)
		await pause_frames(60)
		check(room.enemy.health == 30, "Ambos jugadores dañan al mismo enemigo")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/combat-host.png")
		while OS.is_process_running(pid):
			await physics_frame
		check(OS.get_process_exit_code(pid) == 0, "Resultado del invitado")
	else:
		while not session.has_snapshot:
			await physics_frame
		await pause_frames(30)
		var aim: Vector2 = room.local_player.aim_from_cursor(room.enemy.global_position + Vector2(0, -42)).normalized()
		session._move.rpc_id(1, Vector2.ZERO, aim)
		await pause_frames(5)
		session._combat_input.rpc_id(1, true, true, false, aim)
		await pause_frames(60)
		check(room.enemy.health == 30, "Daño replicado al invitado")
		check(room.local_player.get_node("Combat").magazine == 5, "Munición replicada al invitado")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/combat-guest.png")
		session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	print("Fallos red combate: ", int(failed))
	quit(1 if failed else 0)

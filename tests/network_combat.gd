extends SceneTree
var room
var session
var failed := false
var args := OS.get_cmdline_user_args()
var shots := 0
var impacts := 0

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
	room.feedback_played.connect(func(kind):
		if kind == "shot":
			shots += 1
		elif kind == "hit":
			impacts += 1)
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
		room.local_player.visual_aiming = true
		room.local_player.update_pose(Vector2.ZERO)
		await pause_frames(30)
		session._combat_action(room.local_player, true, false)
		await pause_frames(60)
		check(room.enemy.health == 30, "Ambos jugadores dañan al mismo enemigo")
		check(session.other.body.animation == &"aim_w", "El anfitrión ve la pose de apuntado del invitado")
		check(shots == 2 and impacts == 2, "Un destello y un impacto por cada disparo aceptado")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/combat-host.png")
		await pause_frames(20)
		room.enemy.hurt(room.enemy.max_health)
		room.door.set_open(true)
		session.other.get_node("Combat").health = 25
		var options = room.get_node("Options")
		options.panel.show()
		var restart: Button = options.panel.find_child("RestartEncounter", true, false)
		check(not restart.disabled, "El anfitrión puede reiniciar desde el menú")
		restart.pressed.emit()
		await pause_frames(2)
		check(session.joined and session.encounter == 1, "ENet sigue conectado al reiniciar")
		check(room.local_player.position == Vector2(-56, -6) and not room.door.is_open, "Escena restaurada en el anfitrión")
		while session.joined and session.other.get_node("Combat").magazine == 6:
			await physics_frame
		await pause_frames(18)
		if session.joined:
			room.enemy.position = session.other.position + Vector2(-19, -5)
			room.enemy.reset_physics_interpolation()
		while OS.is_process_running(pid):
			await physics_frame
		check(OS.get_process_exit_code(pid) == 0, "Resultado del invitado")
	else:
		while not session.has_snapshot:
			await physics_frame
		await pause_frames(30)
		check(str(session.other.body.animation).begins_with("aim_"), "El invitado ve la pose de apuntado del anfitrión")
		var aim: Vector2 = room.local_player.aim_from_cursor(room.enemy.global_position + Vector2(0, -42)).normalized()
		session._move.rpc_id(1, Vector2.ZERO, aim, session.encounter)
		await pause_frames(5)
		var before := shots
		var combat = room.local_player.get_node("Combat")
		room.local_player.visual_aiming = true
		room.local_player.update_pose(Vector2.ZERO)
		session._send_guest_combat(true, true, false, aim)
		check(shots == before + 1 and combat.magazine == 6, "Destello inmediato, munición pendiente del anfitrión")
		await pause_frames(60)
		check(room.enemy.health == 30, "Daño replicado al invitado")
		check(room.local_player.get_node("Combat").magazine == 5, "Munición replicada al invitado")
		check(shots == 2 and impacts == 2 and session.predicted_shots.is_empty(), "La confirmación no repite el disparo local")
		session._combat_input.rpc_id(1, true, true, false, aim, session.encounter, 1)
		await pause_frames(8)
		check(combat.magazine == 5 and room.enemy.health == 30 and shots == 2, "Un disparo repetido no consume munición ni hace daño")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/combat-guest.png")
		var restart: Button = room.get_node("Options").panel.find_child("RestartEncounter", true, false)
		check(restart.disabled, "El invitado ve que el reinicio corresponde al anfitrión")
		while session.encounter == 0:
			await physics_frame
		await pause_frames(5)
		check(session.joined and room.local_player.position == Vector2(56, -6), "El invitado regresa al inicio sin reconectar")
		check(room.enemy.health == room.enemy.max_health and not room.door.is_open, "Criatura y puerta restauradas en el invitado")
		check(combat.health == combat.max_health and combat.magazine == combat.magazine_size, "Vida y munición restauradas en el invitado")
		session._combat_input.rpc_id(1, true, true, false, aim, 0, 2)
		await pause_frames(10)
		check(combat.magazine == combat.magazine_size, "Se descarta un disparo enviado antes del reinicio")
		session._send_guest_combat(true, true, false, aim)
		await pause_frames(10)
		check(combat.magazine == combat.magazine_size - 1, "El invitado puede volver a disparar")
		while room.enemy.state != room.enemy.State.WINDUP:
			await physics_frame
		check(combat.health == combat.max_health, "El invitado recibe el aviso antes del daño")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/combat-windup.png")
		for i in 28:
			session._move.rpc_id(1, Vector2.RIGHT, Vector2.UP, session.encounter)
			await physics_frame
		session._move.rpc_id(1, Vector2.ZERO, Vector2.UP, session.encounter)
		while room.enemy.state != room.enemy.State.RECOVERY:
			await physics_frame
		check(combat.health == combat.max_health, "El invitado evita el golpe con movimiento normal")
		session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	print("Fallos red combate: ", int(failed))
	quit(1 if failed else 0)

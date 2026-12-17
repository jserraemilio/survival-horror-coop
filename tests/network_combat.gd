extends SceneTree
var room
var session
var failed := false
var args := OS.get_cmdline_user_args()
var shots := 0
var impacts := 0
var creature_reactions := 0
var local_fire_poses := 0
var remote_fire_poses := 0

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
			impacts += 1
			if str(room.enemy.body.animation).begins_with("hurt_"):
				creature_reactions += 1)
	session = room.get_node("Session")
	room.local_player.set_physics_process(false)
	room.local_player.body.action_started.connect(func(action):
		if action == SurvivorAnimation.Action.SHOOT:
			local_fire_poses += 1)
	if session.hosting:
		room.enemy.position = Vector2(0, -24)
		room.enemy.speed = 0
		room.local_player.position = Vector2(-70, -24)
		room.local_player.face(room.local_player.aim_from_cursor(room.enemy.global_position + room.enemy.BODY_HEIGHT))
		var opt := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--log-file", ".godot/net-combat-guest.log", "--script", "res://tests/network_combat.gd", "--", "--local-client", "--port=27932"])
		if "--capture" in args:
			opt.insert(0, "1152x648")
			opt.insert(0, "--resolution")
			opt.append("--capture")
		else:
			opt.insert(0, "--headless")
		var pid := OS.create_process(OS.get_executable_path(), opt)
		while not session.joined:
			await physics_frame
		session.other.position = Vector2(70, -24)
		session.other.face(Vector2.LEFT)
		session.guest_aim = Vector2.LEFT
		room.local_player.visual_aiming = true
		room.local_player.update_pose(Vector2.ZERO)
		await pause_frames(40)
		session._combat_action(room.local_player, true, false)
		await pause_frames(60)
		check(room.enemy.health == 30, "Ambos jugadores dañan al mismo enemigo")
		check(creature_reactions == 2, "El anfitrión ve la reacción a ambos impactos")
		check(session.other.body.animation == &"aim_w", "El anfitrión ve la pose de apuntado del invitado")
		check(shots == 2 and impacts == 2 and local_fire_poses == 1, "Un efecto y una pose por disparo aceptado")
		session._combat_action(room.local_player, false, true)
		room.local_player.update_pose(Vector2.ZERO)
		var other_combat = session.other.get_node("Combat")
		while other_combat.reload_left <= 0.0:
			await physics_frame
			room.local_player.update_pose(Vector2.ZERO)
		check(str(room.local_player.body.animation).begins_with("reload_"),
			"El anfitrión mantiene su recarga mientras llega la del invitado")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/survivor-net-host-07.png")
		while other_combat.reload_left > 0.0:
			await physics_frame
			room.local_player.update_pose(Vector2.ZERO)
		await pause_frames(12)
		room.local_player.update_pose(Vector2.ZERO)
		check(other_combat.magazine == other_combat.magazine_size, "La recarga del invitado termina en el anfitrión")
		other_combat.health = 75
		session.actor_damaged(session.other)
		await pause_frames(28)
		other_combat.health = 0
		session.actor_damaged(session.other)
		await pause_frames(79)
		check(session.other.body.action == SurvivorAnimation.Action.DEATH and session.other.body.frame == 9,
			"La muerte del invitado mantiene el último fotograma en el anfitrión")
		session.local.get_node("Combat").cooldown = 0.0
		var lethal_aim: Vector2 = room.enemy.position - session.local.position
		session._combat_action(session.local, true, false, lethal_aim.normalized())
		check(room.enemy.health == 0 and str(room.enemy.body.animation).begins_with("death_"),
			"El disparo letal inicia la caída en el anfitrión")
		await pause_frames(76)
		check(room.enemy.body.frame == 13, "El anfitrión conserva el cadáver")
		room.door.set_open(true)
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
			while room.enemy.state != room.enemy.State.WINDUP and session.joined:
				await physics_frame
			await pause_frames(26)
			check(room.enemy.warning_arc.visible, "El indicador del anfitrión sigue activo")
			if "--capture" in args:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/art-pilot/v08-net-host.png")
		while OS.is_process_running(pid):
			await physics_frame
		check(OS.get_process_exit_code(pid) == 0, "Resultado del invitado")
	else:
		while not session.has_snapshot:
			await physics_frame
		session.other.body.action_started.connect(func(action):
			if action == SurvivorAnimation.Action.SHOOT:
				remote_fire_poses += 1)
		await pause_frames(30)
		check(str(session.other.body.animation).begins_with("aim_"), "El invitado ve la pose de apuntado del anfitrión")
		var aim: Vector2 = room.local_player.aim_from_cursor(room.enemy.global_position + room.enemy.BODY_HEIGHT).normalized()
		session._move.rpc_id(1, Vector2.ZERO, aim, session.encounter)
		await pause_frames(5)
		var before := shots
		var combat = room.local_player.get_node("Combat")
		room.local_player.visual_aiming = true
		room.local_player.update_pose(Vector2.ZERO)
		session._send_guest_combat(true, true, false, aim)
		check(shots == before + 1 and combat.magazine == 6 and local_fire_poses == 1,
			"Destello y pose inmediatos, munición pendiente del anfitrión")
		await pause_frames(60)
		check(room.enemy.health == 30, "Daño replicado al invitado")
		check(creature_reactions == 2, "El invitado ve la reacción a ambos impactos")
		check(room.local_player.get_node("Combat").magazine == 5, "Munición replicada al invitado")
		check(shots == 2 and impacts == 2 and session.predicted_shots.is_empty()
			and local_fire_poses == 1 and remote_fire_poses == 1, "La confirmación no repite el disparo ni su pose")
		session._combat_input.rpc_id(1, true, true, false, aim, session.encounter, 1)
		await pause_frames(8)
		check(combat.magazine == 5 and room.enemy.health == 30 and shots == 2 and local_fire_poses == 1,
			"Un disparo repetido no consume munición, ni causa daño o reinicia la pose")
		session._send_guest_combat(false, false, true, Vector2.ZERO)
		while combat.reload_left <= 0.0:
			await physics_frame
		await pause_frames(4)
		check(str(room.local_player.body.animation).begins_with("reload_")
			and str(session.other.body.animation).begins_with("reload_"),
			"El invitado ve la recarga local y la del anfitrión")
		if "--capture" in args:
			await pause_frames(48)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/survivor-net-reload-07.png")
		while combat.reload_left > 0.0:
			await physics_frame
		await pause_frames(3)
		check(combat.magazine == combat.magazine_size and not str(room.local_player.body.animation).begins_with("reload_"),
			"La pose termina con la recarga confirmada")
		while combat.health == 100:
			await physics_frame
		await pause_frames(3)
		check(combat.health == 75 and room.local_player.body.action == SurvivorAnimation.Action.HURT,
			"El invitado ve la reacción al daño confirmada")
		while combat.health > 0:
			await physics_frame
		await pause_frames(68)
		check(room.local_player.body.action == SurvivorAnimation.Action.DEATH and room.local_player.body.frame == 9,
			"La caída replicada termina en la pose de cadáver")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/survivor-net-death-07.png")
		while room.enemy.health > 0:
			await physics_frame
		await process_frame
		check(str(room.enemy.body.animation).begins_with("death_"), "El invitado ve comenzar la caída")
		await pause_frames(71)
		check(room.enemy.body.frame == 13 and room.enemy.collision_layer == 0,
			"El invitado conserva el último fotograma del cadáver")
		if "--capture" in args:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/art-pilot/v08-net-death.png")
		var restart: Button = room.get_node("Options").panel.find_child("RestartEncounter", true, false)
		check(restart.disabled, "El invitado ve que el reinicio corresponde al anfitrión")
		while session.encounter == 0:
			await physics_frame
		await pause_frames(5)
		check(session.joined and room.local_player.position == Vector2(56, -6), "El invitado regresa al inicio sin reconectar")
		check(room.enemy.health == room.enemy.max_health and not room.door.is_open, "Criatura y puerta restauradas en el invitado")
		check(combat.health == combat.max_health and combat.magazine == combat.magazine_size
			and room.local_player.body.action == SurvivorAnimation.Action.NONE,
			"Vida, munición y pose restauradas en el invitado")
		session._combat_input.rpc_id(1, true, true, false, aim, 0, 2)
		await pause_frames(10)
		check(combat.magazine == combat.magazine_size, "Se descarta un disparo enviado antes del reinicio")
		session._send_guest_combat(true, true, false, aim)
		await pause_frames(10)
		check(combat.magazine == combat.magazine_size - 1, "El invitado puede volver a disparar")
		while room.enemy.state != room.enemy.State.WINDUP:
			await physics_frame
		room.get_node("Options").attack_indicator.button_pressed = false
		await process_frame
		check(combat.health == combat.max_health and str(room.enemy.body.animation).begins_with("windup_")
			and not room.enemy.warning_arc.visible, "El invitado ve la preparación antes del daño sin el arco")
		for i in 28:
			session._move.rpc_id(1, Vector2.RIGHT, Vector2.UP, session.encounter)
			if "--capture" in args and i == 26:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/art-pilot/v08-net-windup.png")
			await physics_frame
		session._move.rpc_id(1, Vector2.ZERO, Vector2.UP, session.encounter)
		while room.enemy.state == room.enemy.State.WINDUP:
			await physics_frame
		await process_frame
		check(str(room.enemy.body.animation).begins_with("swing_"), "El invitado ve la ejecución autoritativa")
		while room.enemy.state != room.enemy.State.RECOVERY:
			await physics_frame
		await process_frame
		check(combat.health == combat.max_health and str(room.enemy.body.animation).begins_with("recovery_"),
			"El invitado evita el golpe con movimiento normal y ve la recuperación")
		if "--capture" in args:
			await pause_frames(15)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/art-pilot/v08-net-recovery.png")
		session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	print("Fallos red combate: ", int(failed))
	quit(1 if failed else 0)

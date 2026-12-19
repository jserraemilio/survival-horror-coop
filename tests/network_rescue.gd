extends SceneTree

const Life := PlayerCombat.Life
const Defeat := EncounterSurvival.Defeat
const PORT := "27934"

var hall
var session
var args := OS.get_cmdline_user_args()
var failed := false


func _initialize() -> void:
	create_timer(35.0).timeout.connect(func(): push_error("Tiempo ENet agotado"); quit(1))
	run.call_deferred()


func check(condition: bool, message: String) -> void:
	if condition:
		print("OK ", message)
	else:
		failed = true
		push_error(message)


func wait_for(predicate: Callable, frames := 540) -> bool:
	for i in frames:
		if predicate.call():
			return true
		await physics_frame
	return false


func pause_frames(count: int) -> void:
	for i in count:
		await physics_frame


func capture(name: String) -> void:
	if "--capture" in args and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png("res://.godot/art-pilot/v09-" + name + ".png")
		check(error == OK, "Captura " + name)


func run() -> void:
	hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	current_scene = hall
	session = hall.get_node("Session")
	hall.local_player.set_physics_process(false)
	if session.hosting:
		await host_round()
	elif "--after-defeat" in args:
		await guest_after_defeat()
	elif "--rejoined" in args:
		await guest_rejoined()
	else:
		await guest_first()
	quit(1 if failed else 0)


func launch_guest(stage := "first") -> int:
	var flags := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ".godot/art-pilot/v09-guest-" + stage + ".log",
		"--script", "res://tests/network_rescue.gd", "--", "--local-client", "--port=" + PORT])
	if "--capture" in args:
		flags.append("--capture")
	else:
		flags.insert(0, "--headless")
	if stage != "first":
		flags.append("--" + stage)
	return OS.create_process(OS.get_executable_path(), flags)


func host_round() -> void:
	var rules: EncounterSurvival = session.survival
	var host: SurvivorPlayer = session.local
	var enemy = hall.enemy
	enemy.detection_range = 0.0
	var first := launch_guest()
	if not await wait_for(func(): return session.joined):
		check(false, "Se conecta el primer invitado")
		return
	var guest: SurvivorPlayer = session.other
	host.position = Vector2(40, 4)
	guest.position = Vector2(76, 11)
	host.face(Vector2(-1, .2))
	guest.face(Vector2.LEFT)
	for actor in [host, guest]:
		actor.reset_physics_interpolation()
	await pause_frames(10)
	session.actor_damaged(host, host.combat.health)
	if not await wait_for(func(): return rules.progress > 0.75):
		check(false, "El anfitrión recibe la intención de reanimar del invitado")
		return
	await capture("host-rescue")
	# Place the test in the last step of the hold while a real enemy swing lands.
	rules.progress = rules.revive_duration - 0.005
	enemy.position = guest.position + Ground.project(Vector2(0, -19))
	enemy.reset_physics_interpolation()
	enemy.facing = Vector2.DOWN
	enemy.state = enemy.State.SWING
	enemy.attack_left = enemy.attack_active
	enemy.landed = false
	await pause_frames(3)
	check(guest.combat.health == 75 and host.combat.life_state == Life.INCAPACITATED
		and rules.progress == 0.0, "El golpe real del infectado cancela el último paso de la reanimación")
	await pause_frames(12)
	check(rules.rescuer == null and rules.require_release == guest,
		"Mantener E tras el golpe no reanuda el rescate automáticamente")
	if not await wait_for(func(): return host.combat.is_active(), 420):
		check(false, "El invitado reanima al anfitrión tras soltar y volver a mantener E")
		return
	check(host.combat.health == 25 and host.torch.visible, "El anfitrión recupera vida y control")
	host.update_pose(Vector2.ZERO)
	await capture("host-recovery")

	rules.rescue_window = 6.0
	guest.combat.inventory.set_magazine(2)
	session.actor_damaged(guest, guest.combat.health)
	var down_at := guest.position
	if not await wait_for(func(): return not session.joined, 180):
		check(false, "El invitado sale incapacitado")
		return
	var remaining := guest.combat.rescue_left
	await pause_frames(45)
	check(OS.get_process_exit_code(first) == 0 and session.absent_guest == guest
		and guest.position == down_at and guest.combat.rescue_left < remaining - 0.5,
		"El cuerpo y el reloj permanecen en el anfitrión al desconectarse")
	var second := launch_guest("rejoined")
	if not await wait_for(func(): return session.joined, 180):
		check(false, "El invitado vuelve al mismo encuentro")
		return
	check(session.other == guest and guest.combat.life_state == Life.INCAPACITATED
		and guest.combat.inventory.magazine() == 2, "Reconexión conserva el puesto, estado y cargador")
	if not await wait_for(func(): return rules.defeat != Defeat.NONE, 440):
		check(false, "El rescate sigue agotándose tras reconectar")
		return
	check(guest.combat.life_state == Life.DEAD and rules.defeat == Defeat.RESCUE_EXPIRED,
		"El anfitrión confirma la muerte y la derrota al vencer el plazo")
	await pause_frames(55)
	check(hall.defeat_screen.panel.visible and not hall.defeat_screen.restart.disabled and session.encounter == 0,
		"El anfitrión elige cuándo reiniciar")
	await capture("host-defeat")
	await wait_for(func(): return not OS.is_process_running(second), 210)
	check(OS.get_process_exit_code(second) == 0 and not session.joined,
		"El invitado puede abandonar la derrota y regresar al menú")
	var third := launch_guest("after-defeat")
	if not await wait_for(func(): return session.joined, 180):
		check(false, "El invitado puede volver al encuentro derrotado")
		return
	check(session.other == guest and guest.combat.life_state == Life.DEAD and rules.defeat == Defeat.RESCUE_EXPIRED,
		"Reconectar tras la derrota conserva la muerte y el resultado")
	await pause_frames(42)
	hall.defeat_screen.restart.pressed.emit()
	await pause_frames(3)
	check(session.joined and session.encounter == 1 and host.combat.is_active()
		and guest.combat.is_active(), "Reiniciar conserva la conexión y restaura a ambos")
	await wait_for(func(): return not OS.is_process_running(third), 210)
	check(OS.get_process_exit_code(third) == 0, "El invitado confirma la derrota conservada y el reinicio")


func guest_first() -> void:
	if not await wait_for(func(): return session.has_snapshot and session.other.combat.life_state == Life.INCAPACITATED):
		check(false, "El invitado recibe el estado incapacitado del anfitrión")
		return
	var guest: SurvivorPlayer = session.local
	var partner: SurvivorPlayer = session.other
	for i in 145:
		session._move.rpc_id(1, Vector2.ZERO, Vector2.LEFT, session.encounter, true)
		if i == 30:
			check(guest.aid_progress > 0.0 and str(guest.body.animation).begins_with("aid_")
				and hall.get_node("Overlay/ReviveProgress").visible,
				"El invitado ve la pose de asistencia y el progreso durante la espera")
			await capture("guest-rescue")
		await physics_frame
		if guest.combat.health < 100:
			break
	check(guest.combat.health == 75 and partner.combat.life_state == Life.INCAPACITATED,
		"El invitado recibe el impacto sin levantar al anfitrión")
	for i in 30:
		session._move.rpc_id(1, Vector2.ZERO, Vector2.LEFT, session.encounter, true)
		await physics_frame
	check(guest.aid_progress < 0.0, "La cancelación por impacto llega al invitado")
	for i in 8:
		session._move.rpc_id(1, Vector2.ZERO, Vector2.LEFT, session.encounter, false)
		await physics_frame
	for i in 205:
		session._move.rpc_id(1, Vector2.ZERO, Vector2.LEFT, session.encounter, true)
		await physics_frame
		if partner.combat.is_active():
			break
	check(partner.combat.health == 25 and partner.combat.is_active(), "El invitado ve al anfitrión revivido al 25 %")
	if not await wait_for(func(): return guest.combat.life_state == Life.INCAPACITATED, 180):
		check(false, "El invitado recibe su propia incapacitación")
		return
	await pause_frames(24)
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func guest_rejoined() -> void:
	if not await wait_for(func(): return session.inventory_synced and session.local.combat.life_state == Life.INCAPACITATED):
		check(false, "El invitado vuelve incapacitado")
		return
	var guest: SurvivorPlayer = session.local
	check(guest.combat.rescue_left > 0.0 and guest.combat.rescue_left < 5.2
		and guest.combat.health == 0 and guest.combat.magazine == 2,
		"El plazo sigue consumido, y la salud y munición se conservan al volver")
	if not await wait_for(func(): return hall.defeat_screen.panel.visible):
		check(false, "El invitado recibe la derrota")
		return
	check(guest.combat.life_state == Life.DEAD and hall.defeat_screen.restart.disabled,
		"El invitado ve la muerte y el reinicio queda a cargo del anfitrión")
	await capture("guest-defeat")
	hall.defeat_screen.menu.pressed.emit()
	await process_frame
	await process_frame
	check(is_instance_valid(current_scene) and current_scene.scene_file_path == "res://game/menu.tscn",
		"Volver al menú desde ENet termina la conexión y permanece en el menú")


func guest_after_defeat() -> void:
	var guest: SurvivorPlayer = session.local
	if not await wait_for(func(): return session.inventory_synced and hall.defeat_screen.panel.visible):
		check(false, "El invitado reconecta después del agotarse el plazo")
		return
	check(guest.combat.life_state == Life.DEAD and guest.combat.health == 0 and guest.combat.magazine == 2,
		"Volver tras la muerte no restaura vida, tiempo ni munición")
	if not await wait_for(func(): return session.encounter == 1 and session.has_snapshot and session.inventory_synced):
		check(false, "El invitado recibe el reinicio")
		return
	check(guest.combat.health == guest.combat.max_health and guest.combat.is_active()
		and not hall.defeat_screen.panel.visible, "El reinicio limpia vida, pose y pantalla de derrota")
	await pause_frames(15)
	session.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

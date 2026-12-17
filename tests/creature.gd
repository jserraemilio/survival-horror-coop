extends SceneTree

var failures := 0

func _initialize() -> void:
	create_timer(12.0).timeout.connect(func(): push_error("Tiempo agotado"); quit(1))
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("OK ", message)

func run() -> void:
	var hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	var enemy = hall.enemy
	var player = hall.local_player
	var options = hall.get_node("Options")
	var session = hall.get_node("Session")
	var frames: SpriteFrames = enemy.body.sprite_frames
	var counts := {"idle": 8, "walk": 12, "windup": 10, "swing": 5, "recovery": 12, "hurt": 6, "death": 14}
	var valid := true
	for direction in enemy.DIRECTIONS:
		for clip in counts:
			var key := StringName(clip + "_" + direction)
			valid = valid and frames.has_animation(key) and frames.get_frame_count(key) == counts[clip]
	check(valid, "Sprites completos en ocho direcciones")
	player.set_physics_process(false)
	session.set_physics_process(false)
	var dt := 1.0 / 60.0
	enemy.reset_encounter(Vector2(15, -287))
	player.position = Vector2(-5, -290)
	player.face(Vector2.RIGHT)
	player.update_pose(Vector2.ZERO)
	player.get_node("Camera").reset_smoothing()
	await physics_frame
	enemy.attack_windup = 0.80
	enemy.attack_active = 0.25
	enemy.attack_recovery = 1.0
	enemy.step(dt, [player])
	check(enemy.body.animation == &"windup_w" and enemy.body.frame == 0 and enemy.warning_arc.visible,
		"La preparación se ve antes del daño y el arco está activo por defecto")
	options.attack_indicator.button_pressed = false
	check(not enemy.warning_arc.visible and enemy.body.animation == &"windup_w", "El ajuste local oculta solo el arco")
	for i in 24:
		enemy.step(dt, [player])
	check(enemy.body.frame in [4, 5] and player.get_node("Combat").health == 100,
		"La mitad de la preparación usa la mitad del clip con duración editada")
	enemy.show_hit()
	check(enemy.body.animation == &"windup_w", "El impacto no tapa el aviso de ataque")
	while enemy.state == enemy.State.WINDUP:
		enemy.step(dt, [player])
	check(enemy.body.animation == &"swing_w" and enemy.body.frame == 0, "El fotograma de contacto abre el golpe")
	enemy.step(dt, [player])
	check(player.get_node("Combat").health == 75, "El daño se aplica en el primer paso activo")
	while enemy.state == enemy.State.SWING:
		enemy.step(dt, [player])
	check(enemy.body.animation == &"recovery_w" and enemy.body.frame == 0 and not enemy.warning_arc.visible,
		"La recuperación tiene su propia pose y conserva el ajuste local")
	enemy.reset_encounter(Vector2(30, -292))
	enemy.show_hit()
	check(enemy.body.animation == &"hurt_s", "El impacto fuera de un ataque muestra la reacción")
	enemy.hurt(enemy.max_health)
	check(enemy.body.animation == &"death_s" and enemy.body.frame == 0 and enemy.collision_layer == 0,
		"La caída comienza con el daño letal y libera el paso")
	enemy.step(3.0, [player])
	enemy._update_pose()
	check(enemy.body.frame == 13 and not enemy.contains_cursor(enemy.global_position), "El cadáver conserva su pose y deja de atraer el apuntado")
	enemy.reset_encounter(Vector2(30, -299))
	check(enemy.body.animation == &"idle_s" and not enemy.show_attack_indicator and enemy.collision_layer == 2,
		"El reinicio restaura la pose y conserva el ajuste")

	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		session.set_physics_process(true)
		enemy.reset_encounter(Vector2(49, 25))
		player.get_node("Combat").health = 100
		player.position = Vector2(-57, 8)
		player.face(player.global_position.direction_to(enemy.global_position))
		player.visual_aiming = true
		player.update_pose(Vector2.ZERO)
		player.get_node("Camera").reset_smoothing()
		enemy.attack_windup = 0.58
		enemy.attack_active = 0.16
		enemy.attack_recovery = 0.76
		DirAccess.make_dir_recursive_absolute("res://.godot/art-pilot/v08-motion")
		await capture_cycle(enemy)

	quit(1 if failures else 0)

func capture_cycle(enemy) -> void:
	var shown: Dictionary = {}
	for i in 246:
		await physics_frame
		var stage := -1
		if enemy.state == enemy.State.CHASE and enemy.body.frame >= 3:
			stage = 0
		elif enemy.state == enemy.State.WINDUP and enemy.body.frame >= 8:
			stage = 1
		elif enemy.state == enemy.State.SWING and enemy.body.frame >= 1:
			stage = 2
		elif enemy.state == enemy.State.RECOVERY and enemy.body.frame >= 3:
			stage = 3
		var still := stage >= 0 and not shown.has(stage)
		if i % 4 != 0 and not still:
			continue
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if still:
			shown[stage] = true
			frame.save_png("res://.godot/art-pilot/v08-stage-%d.png" % stage)
		if i % 4 == 0:
			frame.save_png("res://.godot/art-pilot/v08-motion/%03d.png" % i)
	check(shown.size() == 4, "Capturas del ciclo completo con el indicador apagado")

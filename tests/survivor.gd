extends SceneTree

var failures := 0
var actor
var hall

func _initialize() -> void:
	create_timer(12.0).timeout.connect(func(): quit(1))
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK  ", label)
	else:
		failures += 1
		push_error(label)

func run() -> void:
	hall = load("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	actor = hall.local_player
	actor.set_physics_process(false)
	hall.get_node("Session").set_physics_process(false)
	await physics_frame
	var body: AnimatedSprite2D = actor.body
	var bank := body.sprite_frames
	var names := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
	check(bank.get_animation_names().size() == 32, "Ocho direcciones para las cuatro variantes de pose")
	var correct := true
	for i in names.size():
		var direction := Vector2.from_angle(i * TAU / 8.0)
		var heading: String = names[i]
		actor.face(direction)
		actor.visual_aiming = false
		actor.update_pose(Vector2.ZERO)
		correct = correct and body.animation == "idle_" + heading
		actor.update_pose(direction * 12)
		correct = correct and body.animation == "walk_" + heading
		actor.visual_aiming = true
		actor.update_pose(Vector2.ZERO)
		correct = correct and body.animation == "aim_" + heading
		actor.update_pose(direction * 12)
		correct = correct and body.animation == "aim_walk_" + heading
		correct = correct and bank.get_frame_count("walk_" + heading) == 8
	check(correct, "Reposo, marcha, apuntado y pasos apuntando seleccionan las vistas correctas")
	check(body.offset == Vector2(0, -28) and actor.get_node("Feet").position == Vector2.ZERO,
		"El fotograma mantiene el mismo origen que la colisión")
	actor.face(Vector2.RIGHT)
	actor.visual_aiming = false
	actor.update_pose(Vector2.RIGHT * 18)
	var step := body.frame
	actor.update_pose(Vector2.RIGHT * 15)
	check(body.frame != step, "La marcha avanza por distancia recorrida")
	actor.face(Vector2.DOWN)
	actor.update_pose(Vector2.ZERO)
	check(body.animation == "idle_s" and is_equal_approx(actor.torch.rotation, PI / 2.0),
		"La linterna se orienta de forma continua")
	if "--capture" in OS.get_cmdline_user_args():
		await snap("survivor-door", Vector2(1, -119), Vector2(-1, .95), true, false)
		await snap("survivor-table", Vector2(89, 49), Vector2(1, -.28), false, true)
	quit(1 if failures else 0)

func snap(label: String, at: Vector2, facing: Vector2, aimed: bool, walking: bool) -> void:
	actor.position = at
	actor.reset_physics_interpolation()
	actor.face(facing)
	actor.visual_aiming = aimed
	actor.update_pose(facing * 19.0 if walking else Vector2.ZERO)
	actor.get_node("Camera").force_update_scroll()
	for i in 3:
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://.godot/%s.png" % label) == OK, "Captura " + label)

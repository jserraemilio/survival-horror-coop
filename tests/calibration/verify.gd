extends SceneTree

const Room := preload("res://tests/calibration/room.gd")
var room: Room
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("OK  ", label)

func run() -> void:
	room = preload("res://tests/calibration/room.tscn").instantiate()
	root.add_child(room)
	var player := room.player
	player.set_physics_process(false)
	var spawn := player.position
	await physics_frame
	await physics_frame
	check(Room.U == Vector2(32, 16) and Room.V == Vector2(-32, 16)
			and Room.UP.is_equal_approx(Vector2(0,-37.239092)), "Ejes 2:1, vertical y escala")
	for kind in ["survivor", "creature"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/%s/%s.json" % [kind, kind]))
		check(data.pitch == 30 and data.pixels_per_meter == 43, kind + " · cámara Blender")
		for atlas in data.atlases.values():
			check(atlas.pivot[0] == atlas.cell[0]/2 and atlas.pivot[1] == atlas.cell[1]/2 + 28,
					kind + " · origen de los pies")
	check(player.body.offset == Vector2(0,-28) and room.creature.get_node("Body").offset == player.body.offset,
			"Anclas de los dos actores en Godot")
	for item in room.get_node("Objects").get_children():
		if item is not StaticBody2D:
			continue
		var points: PackedVector2Array = item.get_child(0).polygon
		var valid := true
		for i in points.size():
			var edge := points[i] - points[(i + 1) % points.size()]
			valid = valid and is_equal_approx(absf(edge.x), absf(edge.y * 2))
		var shadow := item.get_node_or_null("Shadow") as LightOccluder2D
		if shadow:
			valid = valid and shadow.occluder.polygon == points and shadow.position == player.AIM_ORIGIN
		else:
			valid = valid and (item.name == &"Table" or item.name.begins_with("Chair"))
		check(valid, "Huella y plano de luz de " + item.name)
	for side in ["U", "V"]:
		var door: StaticBody2D = room.get_node("Objects/Door" + side)
		var inward := Room.V if side == "U" else Room.U
		player.position = door.position + inward
		var hit := player.move_and_collide(-inward * 2, true)
		check(hit != null and hit.get_collider() == door, "Colisión con hoja " + side)
	player.position = Vector2(44.8, 105)
	player.velocity = Vector2.ZERO
	for tick in 42:
		await physics_frame
		player.apply_motion(Vector2.DOWN, Vector2.RIGHT, 1.0/60)
	var contact := player.move_and_collide(Vector2.DOWN, true)
	check(contact != null and contact.get_collider() == room.get_node("Objects/Table")
			and absf(player.position.y - (140.8 - Ground.FEET_RADIUS / 2)) < 0.3,
			"Movimiento y detención contra la mesa")
	player.reset_encounter(spawn, Vector2.RIGHT)
	room.set_light(false)
	var target := room.creature
	var aimed := false
	for x in range(-10, 11):
		var cursor := target.position + Vector2(x, -35)
		if target.contains_cursor(cursor):
			aimed = player.aim_from_cursor(cursor).is_equal_approx(target.position - spawn)
			break
	check(aimed, "Apuntado sobre el fotograma del infectado")
	var nav := preload("res://game/hall_navigation.gd").new()
	room.add_child(nav)
	nav.setup(Room.footprint(Rect2(0, 0, 9, 9)), room.get_node("Objects/DoorU"))
	nav.update_player_exclusions([player])
	var start := Vector2(-10, 165)
	var finish := Vector2(150, 165)
	var path := nav.find_path(start, finish)
	check(not nav.clear_path(start, finish) and path.size() > 2 and Ground.distance(path[-1], finish) < 14,
			"Ruta de navegación alrededor de la mesa")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await compare()
	print("Fallos de calibración: ", failures)
	quit(1 if failures else 0)

func frame(label := "") -> Image:
	for tick in 5:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not label.is_empty():
		check(image.save_png("res://.godot/%s.png" % label) == OK, label)
	return image

func sample(image: Image, where: Vector2) -> float:
	var pixel := Vector2i(root.get_final_transform() * root.get_canvas_transform() * where)
	return image.get_pixelv(pixel).get_luminance()

func compare() -> void:
	var player := room.player
	player.face(Vector2(1, 0.36))
	player.update_pose(Vector2.ZERO)
	await frame("calibration")
	player.hide()
	var empty := await frame()
	player.show()
	for back in [true, false]:
		player.position = Vector2(45, 127) if back else Vector2(82, 205)
		player.reset_physics_interpolation()
		var image := await frame("behind" if back else "in-front")
		var point := Vector2(45, 119) if back else Vector2(82, 156)
		var table := room.get_node("Objects/Table") as Node2D
		table.hide()
		var without_table := await frame()
		table.show()
		# Compara una región del tablero. Un píxel puede coincidir con la chaqueta.
		var changed := 0
		var covered := 0
		var foreground := 0
		for x in range(-4, 5):
			for y in range(-2, 3):
				var at := point + Vector2(x, y)
				if absf(sample(image, at) - sample(without_table, at)) > 0.06:
					covered += 1
				if absf(sample(image, at) - sample(empty, at)) > 0.06:
					changed += 1
					if absf(sample(image, at) - sample(without_table, at)) < 0.01:
						foreground += 1
		print("Muestras del tablero tapadas por el actor: ", changed, "/45")
		var correct := (changed == 0 and covered >= 10) if back else foreground >= 10
		check(correct, "Orden por los pies, detrás" if back else "Orden por los pies, delante")
	player.position = Room.project(Vector2(0.39, 4.0))
	player.reset_physics_interpolation()
	player.face(-Room.V)
	player.visual_aiming = true
	player.update_pose(Vector2.ZERO)
	room.set_light(true)
	var at := Room.project(Vector2(0.39, 0.55)) + player.AIM_ORIGIN
	var shadow := sample(await frame("beam"), at)
	room.get_node("Objects/Bookcase/Shadow").visible = false
	var lit := sample(await frame(), at)
	print("Luz con y sin estantería: ", shadow, " / ", lit)
	check(lit > shadow + 0.06, "Sombra proyectada a la altura de la mano")
	room.queue_free()
	await process_frame
	await process_frame
	var hall = preload("res://game/hall.tscn").instantiate()
	root.add_child(hall)
	hall.local_player.set_physics_process(false)
	hall.local_player.face(Vector2(1, 0.26))
	await frame("original-hall")

extends SceneTree

const Lab := preload("res://tests/calibration/atmosphere.gd")
const Navigation := preload("res://game/hall_navigation.gd")
var lab: Lab
var player: SurvivorPlayer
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
	lab = preload("res://tests/calibration/atmosphere.tscn").instantiate()
	root.add_child(lab)
	player = lab.player
	player.set_physics_process(false)
	await physics_frame
	await physics_frame
	check(root.get_camera_2d() == lab.camera and lab.camera.zoom == Vector2.ONE, "Cámara habitual a 1×")
	await measure_motion()
	await measure_attack()
	await crossing()
	check_keys()
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await compare()
		await resolutions()
	print("Fallos de ambiente: ", failures)
	quit(1 if failures else 0)

func check_keys() -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_G
	for expected in [Lab.View.GRID, Lab.View.MATERIALS, Lab.View.NIGHT]:
		lab._unhandled_key_input(key)
		check(lab.view == expected, "G alterna vista %d" % expected)
	key.physical_keycode = KEY_H
	lab._unhandled_key_input(key)
	check(lab.full_wall, "H fuerza el tabique completo")
	lab._unhandled_key_input(key)
	lab.set_light(false)
	player.controls.emit(Vector2.ZERO, Vector2.RIGHT, true, false)
	check(player.torch.visible and player.torch.shadow_enabled, "Linterna con sombras")
	lab.set_light(false)

func place(at: Vector2, facing := Vector2.RIGHT) -> void:
	player.position = at
	player.velocity = Vector2.ZERO
	player.face(facing)
	player.update_pose(Vector2.ZERO)
	player.reset_physics_interpolation()

func measure_motion() -> void:
	# La cámara mira a 30°. Por cada píxel en profundidad hay dos en el plano horizontal.
	for axis in [Vector2.RIGHT, Vector2.DOWN, Vector2(1, 1).normalized(), Lab.U.normalized()]:
		var start := Lab.project(Vector2(2.2, 5.3))
		place(start)
		player.velocity = axis * player.SPEED
		for i in 20:
			await physics_frame
			player.apply_motion(axis, axis, 1.0 / 60)
		var travel := player.position - start
		var mps := (travel * Vector2(1, 2)).length() * 3 / 43
		print("Dirección ", axis, " · ", travel.length(), " px en 1/3 s · ", mps, " m/s")
		check(absf(travel.length() * 3 - player.SPEED) < 0.1, "Velocidad proyectada")
	for distance in [lab.creature.attack_range, player.combat.range_pixels, Navigation.CELL]:
		print(distance, " px · horizontal / vertical en planta (m): ", distance / 43, " / ", distance * 2 / 43)

func measure_attack() -> void:
	# La criatura emite daño, pero este laboratorio no conecta la señal al combate.
	var enemy = lab.creature
	var spawn: Vector2 = enemy.position
	var facing: Vector2 = enemy.facing
	for direction in [Vector2.RIGHT, Vector2.DOWN]:
		enemy.reset_encounter(Lab.project(Vector2(2.5, 5.2)))
		enemy.facing = direction
		var delta: Vector2 = direction * Vector2(43, 21.5) * 0.9
		place(enemy.position + delta)
		await physics_frame
		check(enemy.can_see(player), "Objetivo despejado a 0,90 m")
		enemy._try_hit([player])
		print("Golpe a 0,90 m ", direction, " · ", delta.length(), " px · impacto ", enemy.landed)
		check(enemy.landed == (direction == Vector2.DOWN), "Sesgo del alcance en pantalla")
	enemy.reset_encounter(spawn)
	enemy.facing = facing

func crossing() -> void:
	var nav := Navigation.new()
	lab.add_child(nav)
	var outline := PackedVector2Array()
	for uv in [Vector2.ZERO, Vector2(9, 0), Vector2(9, 9), Vector2(-4, 9), Vector2(-4, 4), Vector2(0, 4)]:
		outline.append(Lab.project(uv))
	nav.setup(outline, lab.get_node("Objects/DoorU"))
	nav.update_player_exclusions([player])
	var hall := Lab.project(Vector2(2, 5))
	var annex := Lab.project(Vector2(-2, 5))
	var path := nav.find_path(hall, annex)
	print("Puntos de la ruta por el paso: ", path.size())
	var valid := path.size() > 2 and path[-1].distance_to(annex) < 15
	for i in range(1, path.size()):
		valid = valid and nav.clear_path(path[i - 1], path[i])
	check(not nav.clear_path(hall, annex) and valid, "Ruta entre estancias por el hueco")
	place(hall)
	check(player.move_and_collide(annex - hall, true) != null, "Pared compartida sólida")
	# W+A y S+D atraviesan la hoja ausente en ambas direcciones.
	var threshold := Lab.project(Vector2(-Lab.THICK / 2, 6.5))
	for sign_x in [-1, 1]:
		var direction := Vector2.ONE.normalized() * float(sign_x)
		place(threshold - direction * 38)
		for i in 44:
			await physics_frame
			player.apply_motion(direction, direction, 1.0 / 60)
		check(player.position.distance_to(threshold + direction * 39) < 3 and lab.behind == (sign_x < 0),
				"Paso continuo y cambio de lado %d" % sign_x)
	place(hall)
	await physics_frame

func frame(label := "") -> Image:
	for tick in 6:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not label.is_empty():
		check(image.save_png("res://.godot/atm-%s.png" % label) == OK, label)
	return image

func differences(a: Image, b: Image, world: Vector2, radius: int) -> int:
	var center := Vector2i(root.get_final_transform() * root.get_canvas_transform() * world)
	var count := 0
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			var p := center + Vector2i(x, y)
			if a.get_pixelv(p) != b.get_pixelv(p):
				count += 1
	return count

func compare() -> void:
	place(Lab.project(Vector2(3.2, 5.65)), Vector2(1, 0.35))
	var center := Vector2.ZERO
	check(player.get_node("Camera").position == Vector2(0, -63), "Encuadre original sobre los pies")
	for mode in [Lab.View.NIGHT, Lab.View.GRID, Lab.View.MATERIALS]:
		lab.set_view(mode)
		await frame(["grid", "materials", "night"][mode])
		if mode == Lab.View.NIGHT:
			center = lab.camera.get_screen_center_position()
		check(lab.camera.get_screen_center_position().distance_to(center) < 0.1, "Mismo encuadre")
	place(Lab.project(Vector2(-0.75, 4.85)), Vector2.DOWN)
	var clear := await frame("cut")
	check(lab.behind and (lab.camera.get_screen_center_position() - center).distance_to(
			player.position - Lab.project(Vector2(3.2, 5.65))) < 1.1, "Seguimiento hasta el anexo")
	lab.full_wall = true
	lab.partition.queue_redraw()
	var blocked := await frame("wall")
	player.hide()
	var wall := await frame()
	player.show()
	var body := player.position + Vector2.UP * 30
	check(differences(blocked, wall, body, 6) == 0 and differences(clear, wall, body, 6) > 60,
			"La partición tapa al actor y el recorte recupera la silueta")
	lab.full_wall = false
	lab.partition.queue_redraw()
	lab.set_view(Lab.View.NIGHT)
	place(Lab.project(Vector2(-2.0, 6.65)), Lab.U)
	lab.set_light(true)
	await frame("annex")
	lab.set_light(false)
	for rear in [true, false]:
		place(Vector2(45, 127) if rear else Vector2(82, 205))
		var image := await frame("behind" if rear else "front")
		player.hide()
		var background := await frame()
		player.show()
		var point := Vector2(45, 119) if rear else Vector2(82, 156)
		var changed := differences(image, background, point, 5)
		check(changed == 0 if rear else changed > 30, "Oclusión por mesa, detrás = " + str(rear))

func resolutions() -> void:
	# Un cuadrado de control revela deformaciones incluso en la imagen ya rasterizada.
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var square := ColorRect.new()
	square.color = Color.MAGENTA
	square.position = Vector2(20, 20)
	square.size = Vector2(96, 96)
	layer.add_child(square)
	for size in [Vector2i(1536, 864), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1400, 600), Vector2i(1137, 711)]:
		root.size = size
		var shot := await frame()
		var transform := root.get_final_transform()
		# La textura del viewport no contiene las bandas negras de la ventana.
		var pixel := Vector2i(transform.basis_xform(Vector2(68, 68)))
		var span := Vector2i.ZERO
		for x in shot.get_width():
			if shot.get_pixel(x, pixel.y).is_equal_approx(Color.MAGENTA):
				span.x += 1
		for y in shot.get_height():
			if shot.get_pixel(pixel.x, y).is_equal_approx(Color.MAGENTA):
				span.y += 1
		print("Ventana ", root.size, " · imagen ", shot.get_size(), " · escala ", transform.get_scale(), " · cuadrado ", span)
		check(root.size == size and span.x > 0 and absi(span.x - span.y) <= 1 \
				and absf(transform.x.x - transform.y.y) < 1.0 / 432.0, "Escala uniforme")

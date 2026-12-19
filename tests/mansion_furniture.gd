extends SceneTree
## Encuadres de comparación en la mansión a 1:1, con el superviviente en la misma marca.

const MANSION := preload("res://game/mansion/mansion.tscn")
const VIEWS := [
	["reloj", Vector2(0.52, 1.48), Vector2(1.48, 1.81)],
	["butaca", Vector2(1.45, 6.45), Vector2(2.40, 6.43)],
	["comoda", Vector2(3.47, 1.12), Vector2(3.27, 2.13)],
	["estanteria", Vector2(9.75, -3.30), Vector2(10.62, -3.23)],
]


func _initialize() -> void:
	capture.call_deferred()


func capture() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("La comparación de mobiliario requiere render gráfico.")
		quit(1)
		return
	root.size = Vector2i(768, 432)
	var hall := MANSION.instantiate()
	root.add_child(hall)
	var player: SurvivorPlayer = hall.local_player
	hall.session.set_physics_process(false)
	player.set_physics_process(false)
	player.torch.hide()
	hall.enemy.set_physics_process(false)
	hall.enemy.hide()
	hall.set_process(false)
	hall.set_room_visibility(true)
	var camera: Camera2D = player.get_node("Camera")
	var ground = hall.floors[0]
	var tag := "actual" if "--actual" in OS.get_cmdline_user_args() else "base"
	var failed := false
	for view in VIEWS:
		var anchor: Vector2 = ground.world(view[1])
		var feet: Vector2 = ground.world(view[2])
		player.arrive(0, feet)
		player.face((anchor - feet).normalized())
		hall.refresh_view()
		hall._process(0.0)
		camera.reset_smoothing()
		camera.force_update_scroll()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		var center := Vector2i(root.get_canvas_transform() * ((anchor + feet) / 2.0))
		var region := Rect2i(center - Vector2i(77, 120), Vector2i(154, 155))
		if not Rect2i(Vector2i.ZERO, frame.get_size()).encloses(region):
			push_error("El encuadre queda fuera de ventana: " + view[0])
			failed = true
			continue
		var path := "res://.godot/muebles-%s-%s.png" % [tag, view[0]]
		if frame.get_region(region).save_png(path) != OK:
			push_error("Falló la captura " + path)
			failed = true
	quit(1 if failed else 0)

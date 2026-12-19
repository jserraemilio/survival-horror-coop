extends SceneTree
# Run with --fixed-fps 144 so render frames and physics steps do not coincide.
var failed := false
var sample_pixels := "--pixels" in OS.get_cmdline_user_args()


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var room := preload("res://game/hall.tscn").instantiate()
	root.add_child(room)
	var actor: CharacterBody2D = room.local_player
	if sample_pixels:
		# A fixed world landmark isolates the camera from the walking animation.
		var mark := ColorRect.new()
		mark.size = Vector2(6, 6)
		mark.color = Color.MAGENTA
		mark.z_index = 10
		mark.material = CanvasItemMaterial.new()
		mark.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		room.add_child(mark)
	for keys in [["walk_right"], ["walk_down"], ["walk_right", "walk_down"]]:
		actor.position = Vector2(-60, -26)
		actor.velocity = Vector2.ZERO
		actor.reset_physics_interpolation()
		for action in keys:
			Input.action_press(action)
		for i in 30:
			await physics_frame
		var previous := root.get_canvas_transform().origin
		var low := INF
		var high := 0.0
		var samples := 0
		var axis := actor.velocity.normalized()
		var last_pixel := Vector2i.ZERO
		var largest := Vector2i.ZERO
		for i in 36:
			if sample_pixels:
				await RenderingServer.frame_post_draw
			else:
				await process_frame
			var current := root.get_canvas_transform().origin
			var step := previous - current
			if sample_pixels:
				var pixel := find_marker(root.get_final_transform() * current)
				if i > 1:
					var shift := last_pixel - pixel
					largest = largest.max(shift)
					# A 144 Hz un paso en profundidad puede ocupar menos de un píxel.
					var expected := root.get_final_transform().basis_xform(step)
					var error := (Vector2(shift) - expected).abs()
					if shift.x < 0 or shift.y < 0 or maxf(error.x, error.y) > 1.01:
						failed = true
				last_pixel = pixel
			if i > 1:
				low = minf(low, step.dot(axis))
				high = maxf(high, step.dot(axis))
				samples += 1
			previous = current
		for action in keys:
			Input.action_release(action)
		print(keys, " px/frame: %.4f .. %.4f (%d)" % [low, high, samples])
		if sample_pixels:
			print("Mayor paso en píxeles de pantalla a 144 Hz: ", largest)
			if largest.x > 2 or largest.y > 2:
				failed = true
		if low <= 0.0 or high - low > 0.02:
			failed = true
	quit(1 if failed else 0)


func find_marker(expected: Vector2) -> Vector2i:
	var image := root.get_texture().get_image()
	for y in range(-4, 5):
		for x in range(-4, 5):
			var p := Vector2i(expected) + Vector2i(x, y)
			var color := image.get_pixelv(p)
			if color.r > 0.8 and color.b > 0.8 and color.g < 0.1:
				return p
	failed = true
	return Vector2i.ZERO

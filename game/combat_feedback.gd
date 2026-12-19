extends Node2D

const RATE := 22050
var sounds: Dictionary = {}

func play(at: Vector2, kind: String, direction := Vector2.RIGHT, sight := Callable()) -> void:
	match kind:
		"shot":
			_flash(at, direction.angle(), [Vector2(-3,0), Vector2(9,-4), Vector2(17,0), Vector2(6,4)], Color("fff1bd"), 0.075, sight)
		"hit", "damage":
			_flash(at, 0.0, [Vector2(-7,-2), Vector2(0,-7), Vector2(6,-1), Vector2(2,5)], Color("da7856"), 0.14, sight)
	if DisplayServer.get_name() == "headless":
		return
	if not sounds.has(kind):
		sounds[kind] = _make_sound(kind)
	var voice := AudioStreamPlayer.new()
	voice.stream = sounds[kind]
	voice.volume_db = -3.0
	voice.add_to_group("combat_effects")
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func _flash(at: Vector2, angle: float, points: PackedVector2Array, tint: Color, duration: float, sight: Callable) -> void:
	var flash := Polygon2D.new()
	flash.position = to_local(at)
	flash.rotation = angle
	flash.polygon = points
	flash.color = tint
	flash.z_index = 20
	flash.material = CanvasItemMaterial.new()
	flash.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	flash.add_to_group("combat_effects")
	add_child(flash)
	if sight.is_valid():
		flash.visible = sight.call()
	var fade := flash.create_tween()
	fade.tween_property(flash, "modulate:a", 0.0, duration)
	if sight.is_valid():
		fade.parallel().tween_method(func(_t: float): flash.visible = sight.call(), 0.0, 1.0, duration)
	fade.tween_callback(flash.queue_free)

func _make_sound(kind: String) -> AudioStreamWAV:
	var duration := 0.12
	match kind:
		"shot": duration = 0.23
		"hit", "damage": duration = 0.16
		"windup": duration = 0.29
		"reload_start": duration = 0.20
	var rng := RandomNumberGenerator.new()
	rng.seed = 4197
	var data := PackedByteArray()
	data.resize(int(RATE * duration) * 2)
	var low_noise := 0.0
	for i in range(data.size() / 2):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		low_noise = lerpf(low_noise, noise, 0.14)
		var sample := 0.0
		match kind:
			"shot":
				sample = 0.74 * noise * exp(-48 * t) + 0.43 * sin(TAU * (110 - 150 * t) * t) * exp(-16 * t)
			"hit", "damage":
				sample = (0.50 * low_noise + 0.38 * sin(TAU * (68 - 100 * t) * t)) * exp(-28 * t)
			"windup":
				sample = (0.25 * sin(TAU * (64 + 36 * t) * t) + 0.38 * low_noise) * sin(PI * t / duration)
			"swing":
				sample = low_noise * 0.38 * sin(PI * t / duration)
			"reload_start":
				sample = _metal_click(t, noise, 910.0) + _metal_click(t - 0.095, noise, 540.0)
			"reload_done":
				sample = _metal_click(t, noise, 1150.0) + _metal_click(t - 0.032, noise, 715.0)
			"dry":
				sample = _metal_click(t, noise, 1750.0)
		data.encode_s16(i * 2, int(clampf(sample, -0.95, 0.95) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

func _metal_click(t: float, noise: float, pitch: float) -> float:
	if t < 0:
		return 0.0
	return (0.23 * noise + 0.15 * sin(TAU * pitch * t)) * exp(-145 * t)

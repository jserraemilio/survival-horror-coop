extends Node2D

const PLAYER := preload("res://game/player.tscn")
const HALO := preload("res://art/halo.png")
const ENEMY := preload("res://game/enemy.tscn")
const BACK_ROOM := preload("res://game/back_room.gd")
const OPTIONS := preload("res://game/options.gd")
const ENEMY_SPAWN := Vector2(45, -300)
# Screen-space boundary at foot level, including the little landing beyond the door.
const OUTLINE := [
	Vector2(-408, 0), Vector2(-88, -160), Vector2(-32, -160),
	Vector2(-32, -215), Vector2(-135, -215), Vector2(-135, -355),
	Vector2(135, -355), Vector2(135, -215), Vector2(32, -215), Vector2(32, -160),
	Vector2(88, -160), Vector2(408, 0), Vector2(68, 166), Vector2(-68, 166),
]

var local_player: CharacterBody2D
var flames: Array[PointLight2D] = []
var elapsed := 0.0
var enemy: CharacterBody2D

@onready var door := $Objects/Door


func _ready() -> void:
	var options := CanvasLayer.new()
	options.name = "Options"
	options.set_script(OPTIONS)
	add_child(options)
	options.restart_requested.connect($Session.request_restart)
	var back := Node2D.new()
	back.set_script(BACK_ROOM)
	back.z_index = -4
	add_child(back)
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", click)
	if not InputMap.has_action("reload"):
		InputMap.add_action("reload")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_R
		InputMap.action_add_event("reload", key)
	for i in OUTLINE.size():
		var a: Vector2 = OUTLINE[i]
		var b: Vector2 = OUTLINE[(i + 1) % OUTLINE.size()]
		var segment := SegmentShape2D.new()
		segment.a = a
		segment.b = b
		var collider := CollisionShape2D.new()
		collider.shape = segment
		$Walls.add_child(collider)
		if i >= 1 and i <= 9:
			_add_shadow($Walls, PackedVector2Array([a, b]), false)

	_furniture("library", Vector2(-221, -63), [-50, 12, 26, -26, 50, -14, -26, 24])
	_furniture("lamp", Vector2(-112, -116), [-48, 15, 14, -16, 31, -8, -31, 23])
	_furniture("chair", Vector2(-167, 14), [-37, 0, -4, -17, 37, 3, 4, 20])
	_furniture("clock", Vector2(110, -136), [-20, -3, -6, -10, 34, 10, 20, 17])
	_furniture("table", Vector2(148, 32), [-44, 0, -32, -18, 0, -23, 32, -18, 44, 0, 32, 18, 0, 23, -32, 18])
	_furniture("chair", Vector2(225, -24), [-37, 0, -4, -17, 37, 3, 4, 20], true)
	_furniture("chair", Vector2(113, 92), [-37, 0, -4, -17, 37, 3, 4, 20], true)

	for side in [-1, 1]:
		_light(Vector2(side * 62, -233), 115, 1.65)
		_light(Vector2(side * 330, -119), 113, 1.3)
	_light(Vector2(-100, -201), 144, 1.7)
	_light(Vector2(174, -11), 94, 1.65)
	_light(Vector2(176, -180), 163, 1.1, Color("94bbef"))
	enemy = ENEMY.instantiate()
	enemy.position = ENEMY_SPAWN
	$Objects.add_child(enemy)
	enemy.damaged_player.connect(_on_player_damaged)
	$Session.start(self)
	options.set_restart_available($Session.can_restart())

func reset_encounter() -> void:
	door.set_open(false)
	enemy.reset_encounter(ENEMY_SPAWN)
	for effect in get_tree().get_nodes_in_group("combat_effects"):
		if is_ancestor_of(effect):
			effect.queue_free()

func spawn_player(slot: int, where: Vector2, local: bool) -> CharacterBody2D:
	var actor := PLAYER.instantiate()
	actor.name = "Player_%d" % slot
	actor.position = where
	actor.is_local = local
	actor.add_to_group("players")
	$Objects.add_child(actor)
	if slot == 2:
		actor.body.modulate = Color("9cd4ff")
		actor.torch.color = Color("d3e6ff")
		actor.face(Vector2(-100, -35))
	return actor


func _process(delta: float) -> void:
	elapsed += delta
	for i in flames.size():
		var t := elapsed * 6 + i * 1.8
		flames[i].energy = flames[i].get_meta("base") + 0.045 * sin(t) + 0.023 * sin(2.7 * t)
	$Overlay/Prompt.text = door.prompt(local_player)
	var combat = local_player.get_node("Combat")
	$Overlay/Connection.text = $Session.display_status + "   VIDA %d   |   %d / %d%s" % [combat.health, combat.magazine, combat.reserve, "  RECARGANDO" if combat.reload_left > 0 else ""]
	# Keep the landing readable when standing behind the closed leaf.
	door.get_node("Leaf").modulate.a = 0.42 if local_player.position.y < -160 else 1.0

func _on_player_damaged(actor: CharacterBody2D) -> void:
	$Session.broadcast_feedback(actor.position, "damage")

func feedback(at: Vector2, kind: String) -> void:
	var flash := Polygon2D.new()
	flash.position = at + Vector2(0, -35)
	flash.polygon = PackedVector2Array([Vector2(-7, 0), Vector2(0, -11), Vector2(7, 0), Vector2(0, 7)])
	flash.color = Color("ffe9ab") if kind == "shot" else Color("e04a35")
	flash.z_index = 20
	flash.add_to_group("combat_effects")
	$Objects.add_child(flash)
	get_tree().create_timer(0.13).timeout.connect(flash.queue_free)
	if DisplayServer.get_name() == "headless":
		return
	var sound := AudioStreamPlayer.new()
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 22050
	var samples := PackedByteArray()
	var count := 2205 if kind == "shot" else 3308
	samples.resize(count)
	for i in count:
		var envelope := 1.0 - float(i) / count
		var frequency := 95.0 if kind == "shot" else 150.0
		samples[i] = int(65 * envelope * sin(TAU * frequency * i / 22050.0)) & 255
	stream.data = samples
	sound.stream = stream
	sound.add_to_group("combat_effects")
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _furniture(id: String, at: Vector2, points: Array, mirror := false) -> void:
	var item := StaticBody2D.new()
	item.name = id.capitalize()
	item.position = at
	$Objects.add_child(item, true)
	var shape := CollisionPolygon2D.new()
	var footprint := PackedVector2Array()
	for i in range(0, points.size(), 2):
		footprint.append(Vector2(-points[i] if mirror else points[i], points[i + 1]))
	shape.polygon = footprint
	item.add_child(shape)
	_add_shadow(item, shape.polygon)
	var sprite := Sprite2D.new()
	sprite.flip_h = mirror
	sprite.texture = load("res://art/%s.png" % id)
	sprite.offset = Vector2(0, -52)
	item.add_child(sprite)


func _add_shadow(parent: Node2D, footprint: PackedVector2Array, closed := true) -> void:
	var blocker := LightOccluder2D.new()
	blocker.name = "Shadow"
	var polygon := OccluderPolygon2D.new()
	polygon.polygon = footprint
	polygon.closed = closed
	blocker.occluder = polygon
	# Obstacles intercept the beam at the height of the player's hand.
	blocker.position.y = -41
	parent.add_child(blocker)


func _light(at: Vector2, radius: float, intensity: float, tint := Color("ffae61")) -> void:
	var light := PointLight2D.new()
	light.range_item_cull_mask = 3
	light.texture = HALO
	light.texture_scale = radius / 128.0
	light.position = at
	light.energy = intensity
	light.color = tint
	add_child(light)
	if tint.r > tint.b:
		light.set_meta("base", intensity)
		flames.append(light)
		var glow := Sprite2D.new()
		glow.texture = HALO
		glow.scale = Vector2.ONE * 0.25
		glow.position = at
		glow.modulate = Color(1.0, 0.56, 0.21, 0.4)
		glow.z_index = 2
		glow.material = CanvasItemMaterial.new()
		glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		add_child(glow)


func _draw() -> void:
	for item in $Objects.get_children():
		if item is StaticBody2D and item != door:
			draw_set_transform(item.position, 0, Vector2(1.0, 0.46))
			for radius in [51, 45, 37, 31]:
				draw_circle(Vector2.ZERO, radius, Color(0.035, 0.012, 0.01, 0.23))

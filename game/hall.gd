extends Node2D

const PLAYER := preload("res://game/player.tscn")
const HALO := preload("res://art/halo.png")
# Screen-space boundary at foot level, including the little landing beyond the door.
const OUTLINE := [
	Vector2(-408, 0), Vector2(-88, -160), Vector2(-32, -160),
	Vector2(-32, -206), Vector2(32, -206), Vector2(32, -160),
	Vector2(88, -160), Vector2(408, 0), Vector2(68, 166), Vector2(-68, 166),
]

var local_player: CharacterBody2D
var flames: Array[PointLight2D] = []
var elapsed := 0.0

@onready var door := $Objects/Door


func _ready() -> void:
	for i in OUTLINE.size():
		var a: Vector2 = OUTLINE[i]
		var b: Vector2 = OUTLINE[(i + 1) % OUTLINE.size()]
		var segment := SegmentShape2D.new()
		segment.a = a
		segment.b = b
		var collider := CollisionShape2D.new()
		collider.shape = segment
		$Walls.add_child(collider)
		if i >= 1 and i <= 5:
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
	$Session.start(self)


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
	# Keep the landing readable when standing behind the closed leaf.
	door.get_node("Leaf").modulate.a = 0.42 if local_player.position.y < -160 else 1.0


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

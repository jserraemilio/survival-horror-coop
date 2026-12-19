extends Node2D
## Laboratorio aislado. Coordenadas de planta en baldosas, alturas en metros.
const U := Vector2(32, 16)
const V := Vector2(-32, 16)
const UP := Vector2.UP * (43.0 * cos(PI / 6))
const SIDE := 9
const WALL := 2.8
const THICK := 0.1875
const DOOR := 1.25
const LINTEL := 2.15
const TABLE := Rect2(5.1, 3.7, 2.2, 1.05)
const SHELF := Rect2(0, 1.0, 0.48, 2.25)
const RUG := Rect2(4, 2.15, 4.35, 4.1)
const CHAIRS := [Vector2(5.55, 3.1), Vector2(6.85, 3.1), Vector2(6.2, 5.4)]
const WOOD := Color("83614a")
const TRIM := Color("544236")
const INK := Color("352e29")

@onready var player: SurvivorPlayer = $Objects/Player
@onready var creature: CharacterBody2D = $Objects/Creature

static func project(uv: Vector2, height := 0.0) -> Vector2:
	return U * uv.x + V * uv.y + UP * height

static func footprint(rect: Rect2, height := 0.0) -> PackedVector2Array:
	var a := project(rect.position, height)
	var c := project(rect.end, height)
	return PackedVector2Array([a, a + U * rect.size.x, c, a + V * rect.size.y])

class ClosedDoor extends StaticBody2D:
	var is_open := false

func _ready() -> void:
	player.position = project(Vector2(3.2, 5.65))
	player.is_local = true
	player.reset_physics_interpolation()
	player.controls.connect(_controls)
	creature.reset_encounter(project(Vector2(2.85, 2.3)))
	creature.facing = Vector2(-1, 1)
	set_light(false)
	# Cada variante decide qué hojas están cerradas.
	for swap in [false, true]:
		var start := 6.5 - DOOR / 2
		var end := start + DOOR
		var suffix := "V" if swap else "U"
		_body("WallA" + suffix, _axis_rect(-THICK if swap else 0.0, start, swap), WALL)
		if _closed_leaf(swap):
			_body("Door" + suffix, _axis_rect(start, end, swap), LINTEL)
		_body("WallB" + suffix, _axis_rect(end, SIDE, swap), WALL)
		_body("Cut" + suffix, _axis_rect(-THICK, SIDE + THICK, swap, SIDE), WALL)
	_body("Bookcase", SHELF, 2.12, _bookcase)
	_body("Table", TABLE, 0.78, _table)
	for i in CHAIRS.size():
		var seat := Rect2(CHAIRS[i] - Vector2.ONE * 0.29, Vector2.ONE * 0.58)
		_body("Chair%d" % i, seat, 0.99, _chair.bind(i < 2))

func _closed_leaf(_swap: bool) -> bool:
	return true

func blocks_world_input() -> bool:
	return false

func _controls(move: Vector2, aim: Vector2, light: bool, _use: bool) -> void:
	if light:
		set_light(not player.torch.visible)
	player.visual_aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var speed := player.combat.aiming_speed if player.visual_aiming else 1.0
	player.apply_motion(move * speed, aim, get_physics_process_delta_time())

func set_light(on: bool) -> void:
	player.torch.visible = on
	player.get_node("Bounce").visible = on
	$Ambient.color = Color("525252") if on else Color.WHITE

func _axis_rect(start: float, end: float, swap: bool, edge := -THICK) -> Rect2:
	if swap:
		return Rect2(edge, start, THICK, end - start)
	return Rect2(start, edge, end - start, THICK)

func _body(label: String, rect: Rect2, height: float, paint := Callable()) -> void:
	var body := ClosedDoor.new() if label.begins_with("Door") else StaticBody2D.new()
	body.name = label
	# La estantería está adosada al muro. No hay paso detrás de ella.
	var pivot := rect.position if label == "Bookcase" else rect.get_center()
	body.position = project(pivot)
	$Objects.add_child(body)
	var shape := CollisionPolygon2D.new()
	shape.polygon = footprint(Rect2(rect.position - pivot, rect.size))
	body.add_child(shape)
	# Solo corta el haz una superficie que alcanza el plano de la mano.
	if height * -UP.y >= -SurvivorPlayer.AIM_ORIGIN.y:
		var shadow := LightOccluder2D.new()
		shadow.name = "Shadow"
		shadow.position = SurvivorPlayer.AIM_ORIGIN
		shadow.occluder = OccluderPolygon2D.new()
		shadow.occluder.polygon = shape.polygon
		body.add_child(shadow)
	if paint.is_valid():
		body.draw.connect(_paint.bind(body, rect, paint))

func _paint(body: StaticBody2D, rect: Rect2, paint: Callable) -> void:
	body.draw_set_transform(-body.position)
	paint.call(body, rect)

func _draw() -> void:
	var floor_rect := Rect2(0, 0, SIDE, SIDE)
	draw_colored_polygon(footprint(floor_rect, -0.07), INK)
	draw_colored_polygon(footprint(floor_rect), Color("a39c8b"))
	for i in SIDE + 1:
		for axis in [U, V]:
			draw_line(axis * i, axis * i + (U + V - axis) * SIDE, Color("67645c"), 1)
	for u in range(1, SIDE):
		for v in range(1, SIDE):
			draw_colored_polygon(footprint(Rect2(u - 0.06, v - 0.06, 0.12, 0.12)), Color("47453e"))
	for trim in [[0.0, "543634"], [0.055, "a88759"], [0.10, "653838"], [0.23, "b79566"], [0.28, "794341"]]:
		draw_colored_polygon(footprint(RUG.grow(-trim[0])), Color(trim[1]))
	# La esquina maciza queda detrás de las dos caras interiores.
	var joint := Rect2(-THICK, -THICK, THICK, THICK)
	_box(self, joint, 2.67, WALL, TRIM)
	for swap in [false, true]:
		_wall(swap)
		_box(self, _axis_rect(-THICK, SIDE + THICK, swap, SIDE), -0.12, 0.065, TRIM)
	for rect in [TABLE, SHELF]:
		draw_colored_polygon(footprint(rect.grow(0.06)), Color("21191460"))
	for center in CHAIRS:
		draw_colored_polygon(footprint(Rect2(center - Vector2.ONE * 0.33, Vector2.ONE * 0.66)), Color("21191450"))

# Todas las caras se obtienen de dos cotas de la misma planta rectangular.
func _box(canvas: Node2D, rect: Rect2, base: float, top: float, tint: Color) -> void:
	var a := footprint(rect, base)
	var b := footprint(rect, top)
	for i in [1, 2]:
		var face := PackedVector2Array([a[i], a[i + 1], b[i + 1], b[i]])
		canvas.draw_colored_polygon(face, tint.darkened(0.12 if i == 1 else 0.31))
	canvas.draw_colored_polygon(b, tint.lightened(0.14))

func _wall(swap: bool) -> void:
	var plaster := Color("aaa999") if swap else Color("939788")
	var side := V if swap else U
	var normal := U if swap else V
	var edge := _axis_rect(0, SIDE, swap)
	_box(self, edge, 0, WALL, plaster)
	# El mismo marco local sirve para las dos orientaciones.
	for band in [[0, 0.86, Color("62574a")], [0, 0.12, TRIM], [0.84, 0.92, WOOD], [2.67, WALL, TRIM]]:
		_box(self, _axis_rect(0, SIDE, swap, -THICK + 0.04), band[0], band[1], band[2])
	for i in SIDE:
		_panel(side, normal, i + 0.07, i + 0.93, 0.16, 0.79, Color("807364"))
		_panel(side, normal, i + 0.13, i + 0.87, 0.22, 0.73, Color("55493e"))
	var left := 6.5 - DOOR / 2
	_panel(side, normal, left - 0.105, left + DOOR + 0.105, 0, LINTEL + 0.12, INK)
	_panel(side, normal, left, left + DOOR, 0, LINTEL, WOOD)
	for h in [0.14, 1.02]:
		var top := 0.86 if h < 1 else 2.02
		_panel(side, normal, left + 0.12, left + DOOR - 0.12, h, top, TRIM)
		_panel(side, normal, left + 0.18, left + DOOR - 0.18, h + 0.06, top - 0.06, Color("73513e"))
	draw_circle(side * (left + 0.15) + UP * 0.97 + normal * 0.05, 2.25, Color("d9b670"))
	if not swap:
		_panel(side, normal, 1.65, 4.1, 1.01, 2.4, INK)
		for i in 3:
			for j in 2:
				var x := 1.76 + i * 0.76
				var z := 1.12 + j * 0.61
				_panel(side, normal, x, x + 0.69, z, z + 0.55, Color("94adb3") if j else Color("7c9298"))
		_box(self, Rect2(1.6, 0, 2.55, 0.13), 0.96, 1.03, WOOD)

func _panel(side: Vector2, normal: Vector2, a: float, b: float, low: float, high: float, tint: Color) -> void:
	var p := side * a + normal * 0.04 + UP * low
	var w := side * (b - a)
	var h := UP * (high - low)
	draw_colored_polygon(PackedVector2Array([p, p + w, p + w + h, p + h]), tint)

func _legs(canvas: Node2D, rect: Rect2, top: float) -> void:
	for offset in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var corner: Vector2 = rect.position + offset * (rect.size - Vector2.ONE * 0.09)
		_box(canvas, Rect2(corner, Vector2.ONE * 0.09), 0, top, TRIM)

func _table(canvas: Node2D, rect: Rect2) -> void:
	_legs(canvas, rect.grow(-0.035), 0.7)
	_box(canvas, rect.grow(-0.03), 0.61, 0.72, TRIM)
	_box(canvas, rect, 0.71, 0.78, Color("946841"))
	for i in [1, 2]:
		var p := project(rect.position + Vector2(0, rect.size.y * i / 3), 0.78)
		canvas.draw_line(p, p + U * rect.size.x, Color("77533c"), 0.75)

func _chair(canvas: Node2D, rect: Rect2, far: bool) -> void:
	_legs(canvas, rect, 0.43)
	if not far:
		_box(canvas, rect, 0.42, 0.49, WOOD)
	var y := rect.position.y if far else rect.end.y - 0.08
	for x in [rect.position.x, rect.end.x - 0.08]:
		_box(canvas, Rect2(x, y, 0.08, 0.08), 0.43, 0.97, TRIM)
	_box(canvas, Rect2(rect.position.x, y, rect.size.x, 0.08), 0.77, 0.99, WOOD)
	if far:
		_box(canvas, rect, 0.42, 0.49, WOOD)

func _bookcase(canvas: Node2D, rect: Rect2) -> void:
	_box(canvas, rect, 0, 2.12, TRIM)
	var books := [Color("72534a"), Color("847150"), Color("515b54"), Color("a48a6f")]
	for i in 4:
		var z := 0.11 + 0.49 * i
		_box(canvas, Rect2(rect.end.x, rect.position.y, 0.05, rect.size.y), z - 0.055, z, WOOD)
		for j in 14:
			var start := rect.end + Vector2(0.01, -2.13 + j * 0.145)
			var book := Rect2(start, Vector2(0.02, 0.125))
			_box(canvas, book, z, z + 0.29 + (i + j * 3) % 5 * 0.03, books[(i + j * 3) % 4])
	_box(canvas, rect.grow(0.025), 2.05, 2.12, WOOD)

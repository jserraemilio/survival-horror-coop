extends "res://tests/calibration/room.gd"
## Comparación a cámara y escala constantes. Solo se usa en el laboratorio.
enum View { GRID, MATERIALS, NIGHT }
const BOARDS := preload("res://art/calibration/boards.png")
const PAPER := preload("res://art/calibration/paper.png")
const WEAVE := preload("res://art/calibration/weave.png")
const GLASS := preload("res://art/calibration/glass.png")
const LEAF := preload("res://art/calibration/leaf.png")
const GRAIN := preload("res://art/calibration/grain.png")
const COAST := preload("res://art/calibration/coast.png")
const SCONCE := preload("res://art/calibration/sconce.png")
const HALO := preload("res://art/halo.png")
const ANNEX := Rect2(-4, 4, 4, 5)
const LEFT := 6.5 - DOOR / 2.0
const RIGHT := 6.5 + DOOR / 2.0
const FIRE := Vector2(6.78, 4.12)
const GOLD := Color("ffb260")

var screen_to_floor := Transform2D(U, V, Vector2.ZERO).affine_inverse()
var view := View.NIGHT
var behind := false
var full_wall := false
var flashlight := false
@onready var partition: Node2D = $Partition
@onready var camera: Camera2D = $Objects/Player/Camera

func _closed_leaf(swap: bool) -> bool:
	return not swap

func _ready() -> void:
	super()
	texture_repeat = TEXTURE_REPEAT_ENABLED
	_body("AnnexBack", Rect2(-4 - THICK, 4 - THICK, THICK, 5 + THICK), WALL)
	_body("AnnexSide", Rect2(-4, 4 - THICK, 4, THICK), WALL)
	_body("AnnexCut", Rect2(-4 - THICK, 9, 4 + THICK, THICK), WALL)
	$Camera.enabled = false
	camera.limit_left = -805
	camera.limit_right = 677
	camera.limit_bottom = 451
	camera.enabled = true
	camera.make_current()
	move_child(partition, $Objects.get_index())
	partition.draw.connect(_draw_partition)
	_light(project(Vector2(0, 3.78), 1.92), GOLD, 132, 1.48)
	_light(project(Vector2(5.1, 0), 1.92), GOLD, 135, 1.48)
	_light(project(Vector2(-4, 7.72), 1.92), GOLD, 132, 1.55)
	_light(project(FIRE, 1.12), GOLD, 122, 1.5)
	_light(project(Vector2(2.84, 0.62), 1.43), Color("8baeda"), 169, 1.35)
	_light(project(Vector2(-2, 5), 1.0), Color("7a99ce"), 125, 0.9)
	_light(project(Vector2(2, 4), 0.75), Color("ffcf9c"), 162, 0.46)
	set_view(view)

func _light(at: Vector2, tint: Color, radius: float, power: float) -> void:
	var lamp := PointLight2D.new()
	lamp.texture = HALO
	lamp.texture_scale = radius / 128.0
	lamp.color = tint
	lamp.position = at
	lamp.energy = power
	lamp.range_item_cull_mask = 3
	$Lights.add_child(lamp)
	if tint == GOLD:
		var glow := Sprite2D.new()
		glow.position = at
		glow.texture = HALO
		glow.scale = Vector2.ONE * 0.21
		glow.modulate = Color(1.0, 0.48, 0.14, 0.6)
		glow.material = CanvasItemMaterial.new()
		glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow.z_index = 2
		$Lights.add_child(glow)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_G:
			set_view((view + 1) % View.size() as View)
		KEY_H:
			full_wall = not full_wall
			partition.queue_redraw()

func set_view(next: View) -> void:
	view = next
	$Lights.visible = view == View.NIGHT
	$Ambient.color = Color("51535f") if view == View.NIGHT else Color.WHITE
	set_light(flashlight)
	queue_redraw()
	partition.queue_redraw()
	for item in $Objects.get_children():
		if item is StaticBody2D:
			item.queue_redraw()

func set_light(on: bool) -> void:
	flashlight = on
	player.torch.visible = on and view == View.NIGHT
	player.get_node("Bounce").visible = player.torch.visible

func _controls(move: Vector2, aim: Vector2, light: bool, use: bool) -> void:
	if light and view != View.NIGHT:
		flashlight = false
		set_view(View.NIGHT)
	super(move, aim, light, use)

func _process(_delta: float) -> void:
	# La partición está sobre u = 0. El semiplano se calcula desde los pies.
	var far := (screen_to_floor * player.position).x < -THICK / 2.0
	if far != behind:
		behind = far
		partition.z_index = 1 if far else 0
		partition.queue_redraw()

func _surface(canvas: Node2D, points: PackedVector2Array, texture: Texture2D,
		uv := Rect2(0, 0, 1, 1), tint := Color.WHITE) -> void:
	var coords := PackedVector2Array([uv.position, Vector2(uv.end.x, uv.position.y),
			uv.end, Vector2(uv.position.x, uv.end.y)])
	canvas.draw_polygon(points, PackedColorArray([tint]), coords, texture)

func _draw() -> void:
	for area in [ANNEX, Rect2(0, 0, SIDE, SIDE)]:
		if view == View.GRID:
			draw_colored_polygon(footprint(area), Color("a39c8b"))
			for x in range(int(area.position.x), int(area.end.x) + 1):
				draw_line(project(Vector2(x, area.position.y)), project(Vector2(x, area.end.y)), TRIM)
			for y in range(int(area.position.y), int(area.end.y) + 1):
				draw_line(project(Vector2(area.position.x, y)), project(Vector2(area.end.x, y)), TRIM)
		else:
			# Mismo origen de las tablas en ambas habitaciones.
			_surface(self, footprint(area), BOARDS, Rect2(area.position / SIDE, area.size / SIDE))
	if view == View.GRID:
		draw_colored_polygon(footprint(RUG), Color("794341"))
	else:
		_surface(self, footprint(RUG), WEAVE)
		_wear()
	if view == View.NIGHT:
		for i in 8:
			var width := 0.09 * (i + 1)
			for strip in [Rect2(0, 0, SIDE, width), Rect2(0, 0, width, LEFT), Rect2(0, RIGHT, width, SIDE - RIGHT),
					Rect2(-4, 4, width, 5), Rect2(-4, 4, 4, width)]:
				draw_colored_polygon(footprint(strip), Color("100c0d13"))
		for i in 3:
			for j in 2:
				var pane := Rect2(1.7 + i * 0.81, 0.52 + j * 0.86, 0.73, 0.76)
				draw_colored_polygon(footprint(pane), Color("8baeda4c"))
	for rect in [TABLE, SHELF]:
		draw_colored_polygon(footprint(rect.grow(0.08)), Color("130e0b80"))
	for center in CHAIRS:
		draw_colored_polygon(footprint(Rect2(center - Vector2.ONE * 0.34, Vector2.ONE * 0.68)), Color("130e0b65"))
	# Los planos traseros se pintan de fondo a frente.
	for joint in [Vector2.ZERO, Vector2(-4, 4)]:
		_box(self, Rect2(joint - Vector2.ONE * THICK, Vector2.ONE * THICK), WALL - 0.14, WALL, TRIM)
	_span(self, Vector2(-4, 4), true, 5)
	_span(self, Vector2(-4, 4), false, 4)
	_span(self, Vector2.ZERO, true, 4)
	_span(self, Vector2.ZERO, false, SIDE)
	_opening(self, false, true)
	if view != View.GRID:
		_face(self, Vector2(-2.87, 4), false, 1.5, 1.13, 2.26, COAST)
		_face(self, Vector2(1.65, 0), false, 2.45, 1.01, 2.4, GLASS)
		for point in [Vector2(0, 3.78), Vector2(5.1, 0), Vector2(-4, 7.72)]:
			draw_texture(SCONCE, project(point, 1.92) - Vector2(9, 3))
	else:
		_panel(U, V, 1.65, 4.1, 1.01, 2.4, Color("7c9298"))
	_box(self, Rect2(1.6, 0, 2.55, 0.13), 0.96, 1.03, WOOD)
	_box(self, Rect2(-4 - THICK, SIDE, 13 + 2 * THICK, THICK), -0.13, 0.07, TRIM)
	_box(self, Rect2(SIDE, -THICK, THICK, SIDE + THICK), -0.13, 0.07, TRIM)

func _draw_partition() -> void:
	if behind and not full_wall:
		for rect in [_axis_rect(4, LEFT, true), _axis_rect(RIGHT, SIDE, true)]:
			_box(partition, rect, 0, 0.14, TRIM)
		return
	_span(partition, Vector2(0, 4), true, LEFT - 4)
	_span(partition, Vector2(0, RIGHT), true, SIDE - RIGHT)
	_opening(partition, true, false)

func _span(canvas: Node2D, start: Vector2, swap: bool, length: float) -> void:
	var edge := Rect2(start - Vector2(THICK, 0), Vector2(THICK, length)) if swap else \
			Rect2(start - Vector2(0, THICK), Vector2(length, THICK))
	_box(canvas, edge, 0, WALL, Color("aaa999") if view == View.GRID else TRIM)
	if view != View.GRID:
		var offset := start.y if swap else maxf(start.x, 0.0)
		_face(canvas, start, swap, length, 0, WALL, PAPER,
				Rect2(fposmod(offset, SIDE) / SIDE, 0, length / SIDE, 1))
	_box(canvas, edge, WALL - 0.08, WALL, TRIM)

func _face(canvas: Node2D, at: Vector2, swap: bool, width: float, low: float,
		high: float, texture: Texture2D, uv := Rect2(0, 0, 1, 1)) -> void:
	var a := project(at, high)
	var b := project(at, low)
	var side := (V if swap else U) * width
	_surface(canvas, PackedVector2Array([a, a + side, b + side, b]), texture, uv)

func _opening(canvas: Node2D, swap: bool, closed: bool) -> void:
	if not closed:
		_box(canvas, _axis_rect(LEFT, RIGHT, swap), LINTEL, WALL, TRIM)
		# La cara del dintel comparte exactamente la fase de la pared a ambos lados.
		if view != View.GRID:
			_face(canvas, Vector2(0, 4), true, 5, LINTEL, WALL, PAPER,
					Rect2(4.0 / SIDE, 0, 5.0 / SIDE, 1 - LINTEL / WALL))
		_box(canvas, _axis_rect(4, SIDE, true), WALL - 0.08, WALL, TRIM)
	_box(canvas, _axis_rect(LEFT - 0.15, RIGHT + 0.15, swap, -0.11), LINTEL, LINTEL + 0.14, WOOD)
	for x in [LEFT - 0.11, RIGHT]:
		var post := _axis_rect(x, x + 0.11, swap, -0.12)
		_box(canvas, post, 0, LINTEL, TRIM)
		_box(canvas, post.grow(0.025), 0, 0.22, WOOD)
	if closed and view != View.GRID:
		_face(canvas, Vector2(LEFT, 0), false, DOOR, 0, LINTEL, LEAF)
	elif closed:
		_box(canvas, _axis_rect(LEFT, RIGHT, swap), 0, LINTEL, WOOD)

func _wear() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 111
	for i in 430:
		var uv := Vector2(rng.randf_range(0.04, 8.95), rng.randf_range(0.04, 8.95))
		if i % 2:
			uv.x *= 0.16
		var c := Color("291f1aac") if i % 3 else Color("debb8870")
		draw_colored_polygon(footprint(Rect2(uv, Vector2(rng.randf_range(0.02, 0.11), 0.04))), c)
	for uv in [Vector2(2.1, 6), Vector2(2.25, 6.3), Vector2(0.9, 3.72), Vector2(6.11, 0.98)]:
		draw_colored_polygon(footprint(Rect2(uv, Vector2(0.32, 0.4))), Color("b1956f"))
		for i in 4:
			var a := project(uv + Vector2(0.05, 0.09 + i * 0.06))
			draw_line(a, a + U * 0.21, Color("5b4034"), 0.75)

func _box(canvas: Node2D, rect: Rect2, base: float, top: float, tint: Color) -> void:
	if view == View.GRID:
		super(canvas, rect, base, top, tint)
		return
	var a := footprint(rect, base)
	var b := footprint(rect, top)
	for i in [1, 2]:
		var face := PackedVector2Array([b[i], b[i + 1], a[i + 1], a[i]])
		_surface(canvas, face, GRAIN, Rect2(0, 0, rect.size[2 - i] / 3, (top - base) / 2.8),
				tint.darkened(0.10 if i == 1 else 0.26))
	_surface(canvas, b, GRAIN, Rect2(Vector2.ZERO, rect.size / 3), tint.lightened(0.11))
	if rect.size.x + rect.size.y > 0.42:
		canvas.draw_polyline(PackedVector2Array([b[1], b[2], b[3]]), Color("d7a67465"), 0.65)

func _bookcase(canvas: Node2D, rect: Rect2) -> void:
	super(canvas, rect)
	if view == View.GRID:
		return
	for i in 4:
		for j in 14:
			var p := project(rect.end + Vector2(0.03, -2.13 + j * 0.145), 0.31 + 0.49 * i)
			canvas.draw_line(p, p + V * 0.11, Color("d6af6888"), 0.8)
	for v in [rect.position.y, rect.get_center().y, rect.end.y - 0.075]:
		_box(canvas, Rect2(rect.end.x, v, 0.065, 0.075), 0.0, 2.07, TRIM)

func _table(canvas: Node2D, rect: Rect2) -> void:
	super(canvas, rect)
	if view == View.GRID:
		return
	_surface(canvas, footprint(rect, 0.78), BOARDS, Rect2(0.16, 0.2, 0.21, 0.08))
	_box(canvas, Rect2(5.36, 4.12, 0.36, 0.46), 0.78, 0.86, Color("493230"))
	_box(canvas, Rect2(5.39, 4.15, 0.36, 0.46), 0.86, 0.93, Color("4a4b3b"))
	var base := project(FIRE, 0.78)
	canvas.draw_line(base - Vector2(5, 0), base + Vector2(5, 0), WOOD, 3)
	canvas.draw_line(base, base + UP * 0.29, Color("ead29e"), 3)
	canvas.draw_circle(project(FIRE, 1.12), 1.8, Color("fff7a4"))

extends RefCounted
## Visibilidad local en planta. Las piezas conservan sus padres y su orden de dibujo.
const FLOOR := preload("res://game/mansion/floor.gd")
const STAIR := preload("res://game/mansion/stair_link.gd")
const NO_ROOM := Vector2i(-1, -1)
const STAIRS := Vector2i(Ground.STAIR_FLOOR, 0)
const THRESHOLD := 0.14 # Baldosas que hay que adentrarse antes de confirmar el cruce.
const FADE_SECONDS := 0.30

var enabled := false
var active := NO_ROOM
var levels: Dictionary[int, FLOOR]
var stair: STAIR
var approaches: Array[Vector2i] = []
var fades: Dictionary[Vector2i, float] = {}


func _init(floors: Dictionary[int, FLOOR], link: STAIR) -> void:
	levels = floors
	stair = link
	var uphill := (stair.head - stair.foot).normalized()
	approaches.assign([_room_at(stair.foot, 0), _room_at(stair.head + uphill, 1)])
	for level in levels.values():
		for i in level.rooms.size():
			fades[Vector2i(level.floor_id, i)] = 1.0


func _room_at(at: Vector2, deck: int, inset := 0.0) -> Vector2i:
	if deck == Ground.STAIR_FLOOR:
		var distance := stair.along(at)
		return STAIRS if distance >= inset and distance <= STAIR.RUN - inset else NO_ROOM
	var level := levels[deck]
	var index := level.room_at(level.tile_at(at), inset)
	return Vector2i(deck, index) if index >= 0 else NO_ROOM


func _select_room(at: Vector2, deck: int, reset: bool) -> void:
	if reset or active == NO_ROOM:
		active = _room_at(at, deck)
		return
	if active == STAIRS and stair.in_lane(at):
		var distance := stair.along(at)
		if distance > -THRESHOLD and distance < STAIR.RUN + THRESHOLD:
			return
	var next := _room_at(at, deck, THRESHOLD)
	if next != NO_ROOM:
		active = next


func update(at: Vector2, deck: int, delta: float, reset: bool) -> void:
	_select_room(at, deck, reset)
	for id in fades:
		var target := 1.0 if not enabled or active == id or (active == STAIRS and id in approaches) else 0.0
		fades[id] = target if reset else move_toward(fades[id], target, delta / FADE_SECONDS)

	for level in levels.values():
		for item in level.room_art:
			var adjacent: PackedInt32Array = level.room_art[item]
			var opacity := 1.0 if adjacent.is_empty() else 0.0
			for index in adjacent:
				opacity += _opacity(Vector2i(level.floor_id, index))
			# Solo se modula el dibujo del nodo. Sus oclusores siguen proyectando sombra.
			item.self_modulate.a = minf(opacity, 1.0)
		for lamp in level.lamp_rooms:
			var energy: float = lamp.energy if lamp.has_meta("base") else lamp.get_meta("room_energy")
			lamp.energy = energy * _opacity(Vector2i(level.floor_id, level.lamp_rooms[lamp]))

	stair.model.modulate.a = _stair_opacity()


func _opacity(id: Vector2i) -> float:
	return smoothstep(0.0, 1.0, fades.get(id, 1.0))


func _stair_opacity() -> float:
	return maxf(_opacity(approaches[0]), _opacity(approaches[1]))


func opacity_at(at: Vector2, deck: int) -> float:
	if not enabled:
		return 1.0
	if deck == Ground.STAIR_FLOOR:
		return _stair_opacity()
	return _opacity(_room_at(at, deck))


func present_actor(actor: Node2D, deck: int, delta: float, reset: bool) -> void:
	var opacity := opacity_at(actor.position, deck)
	if enabled and not reset and actor.has_meta("room_view_actor"):
		opacity = move_toward(actor.modulate.a, opacity, delta / FADE_SECONDS)
	actor.modulate.a = opacity
	actor.set_meta("room_view_actor", true)
	for light_name in ["Torch", "Bounce"]:
		var lamp := actor.get_node_or_null(light_name) as PointLight2D
		if lamp != null:
			if not lamp.has_meta("room_energy"):
				lamp.set_meta("room_energy", lamp.energy)
			# visible se usa para la orden F y se replica por ENet.
			lamp.energy = float(lamp.get_meta("room_energy")) * opacity

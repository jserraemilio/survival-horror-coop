extends "res://game/hall.gd"

const FLOOR := preload("res://game/mansion/floor.gd")
const LAYOUT := preload("res://game/mansion/layout.gd")
const STAIR := preload("res://game/mansion/stair_link.gd")
# Traslación 2D entre plantas, mayor que la extensión, los haces y los alcances del sector.
const UPPER_ORIGIN := Vector2(4096, 0)
var floors: Dictionary[int, FLOOR] = {}
var stairs: Array[STAIR] = []
var rendered_floor := -1
var transition: ColorRect
var transition_tween: Tween
var location_label: Label


func _build_stage(navigation: Node2D) -> void:
	$Ambient.color = Color("585863")
	var ground := _floor(0, Vector2.ZERO, "GroundFloor")
	var upper := _floor(1, UPPER_ORIGIN, "UpperFloor")
	LAYOUT.ground(ground, doors)
	LAYOUT.upper(upper)
	flames.append_array(ground.lamps)
	flames.append_array(upper.lamps)
	var staircase := STAIR.new()
	staircase.build(ground, Vector2(6.6, 3.98), Vector2.UP,
		upper, Vector2(1.6, 3.64), Vector2.DOWN)
	stairs.append(staircase)
	navigation.setup_regions(ground.regions, doors)
	transition = ColorRect.new()
	transition.color = Color("0d0b10")
	transition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition.modulate.a = 0.0
	$Overlay.add_child(transition)
	location_label = $Overlay/Connection.duplicate()
	location_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	location_label.offset_left = -256
	location_label.offset_right = -14
	location_label.offset_top = 10
	location_label.offset_bottom = 30
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	$Overlay.add_child(location_label)


func _floor(id: int, origin: Vector2, title: String) -> FLOOR:
	var level := FLOOR.new()
	level.name = title
	level.position = origin
	level.floor_id = id
	level.y_sort_enabled = true
	$Objects.add_child(level)
	floors[id] = level
	return level


func start_position(slot: int) -> Vector2:
	return floors[0].world(Vector2(4.15, 5.85) if slot == 1 else Vector2(5.65, 6.60))


func enemy_spawn() -> Vector2:
	return floors[0].world(Vector2(11.15, -3.30))


func item_spawns() -> Array:
	var lower := floors[0]
	return [
		["key", 1, lower.world(Vector2(4.35, 3.05))],
		["medkit", 1, lower.world(Vector2(2.14, 5.90))],
		["ammo", 18, lower.world(Vector2(5.5, 6.92))],
		["note", 1, lower.world(Vector2(3.0, 2.25))],
		["ammo", 24, lower.world(Vector2(14.53, -3.22))],
		["medkit", 1, lower.world(Vector2(13.9, 8.65))],
	]


func contains_floor(at: Vector2, floor_id: int) -> bool:
	var level := floors[floor_id]
	var tile := level.tile_at(at)
	for rect in level.rooms:
		if rect.has_point(tile):
			return true
	return false


func stair_near(actor: SurvivorPlayer) -> int:
	for i in stairs.size():
		if stairs[i].in_reach(actor):
			return i
	return -1


func stair_prompt(index: int, actor: SurvivorPlayer) -> String:
	return stairs[index].prompt(actor) if index >= 0 else ""


func use_stair(index: int, actor: SurvivorPlayer) -> String:
	return stairs[index].cross(actor)


func refresh_view() -> void:
	var id: int = local_player.floor_id
	for actor in [session.other, session.absent_guest, enemy]:
		if is_instance_valid(actor):
			actor.visible = actor.floor_id == id
	if id == rendered_floor:
		return
	var initial := rendered_floor < 0
	rendered_floor = id
	for level in floors.values():
		level.visible = level.floor_id == id
	scene_items.show_floor(id)
	var camera: Camera2D = local_player.get_node("Camera")
	var bounds := Rect2(floors[id].regions[0][0], Vector2.ZERO)
	for region in floors[id].regions:
		for point in region:
			bounds = bounds.expand(point)
	bounds = bounds.grow_individual(90, 194, 90, 125)
	var minimum := get_viewport_rect().size
	bounds = bounds.grow_individual(maxf((minimum.x - bounds.size.x) / 2.0, 0.0),
		maxf((minimum.y - bounds.size.y) / 2.0, 0.0),
		maxf((minimum.x - bounds.size.x) / 2.0, 0.0),
		maxf((minimum.y - bounds.size.y) / 2.0, 0.0))
	camera.limit_left = floori(bounds.position.x)
	camera.limit_top = floori(bounds.position.y)
	camera.limit_right = ceili(bounds.end.x)
	camera.limit_bottom = ceili(bounds.end.y)
	camera.reset_smoothing()
	camera.force_update_scroll()
	if not initial:
		if transition_tween:
			transition_tween.kill()
		transition.modulate.a = 1.0
		transition_tween = create_tween()
		transition_tween.tween_property(transition, "modulate:a", 0.0, 0.26)


func _update_view() -> void:
	refresh_view()
	var level := floors[rendered_floor]
	level.cut_walls(local_player.position)
	var tile := level.tile_at(local_player.position)
	for i in level.rooms.size():
		if level.rooms[i].has_point(tile):
			location_label.text = "%s  ·  Planta %d" % [level.room_names[i], rendered_floor]
			break


func _draw() -> void:
	pass

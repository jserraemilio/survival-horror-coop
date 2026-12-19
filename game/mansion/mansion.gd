extends "res://game/hall.gd"

const FLOOR := preload("res://game/mansion/floor.gd")
const LAYOUT := preload("res://game/mansion/layout.gd")
const STAIR := preload("res://game/mansion/stair_link.gd")
const LOWER_EDGE := Vector2(6.6, 3.98)
const UPPER_EDGE := Vector2(1.6, 4.5)
const UPPER_DEPTH := 12
var floors: Dictionary[int, FLOOR] = {}
var stair := STAIR.new()
var location_label: Label
var camera_bounds: Rect2


func _build_stage(navigation: Node2D) -> void:
	$Ambient.color = Color("585863")
	var ground := _floor(0, Vector2.ZERO, "GroundFloor")
	var upper_origin := ground.world(LOWER_EDGE + Vector2.UP * STAIR.RUN - UPPER_EDGE)
	var upper := _floor(1, upper_origin, "UpperFloor")
	LAYOUT.ground(ground, doors)
	LAYOUT.upper(upper)
	flames.append_array(ground.lamps)
	flames.append_array(upper.lamps)
	stair.build(ground, LOWER_EDGE, Vector2.UP)
	navigation.setup_regions(ground.regions, doors)

	for level in floors.values():
		for region in level.regions:
			for point in region:
				camera_bounds = camera_bounds.expand(point + level.lift)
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
	level.lift = Ground.UP_PER_METER * STAIR.RISE if id == 1 else Vector2.ZERO
	level.y_sort_enabled = true
	level.z_index = UPPER_DEPTH if id == 1 else 0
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
	if floor_id == Ground.STAIR_FLOOR:
		return stair.in_lane(at) and stair.along(at) > 0.0 and stair.along(at) < STAIR.RUN
	var level := floors[floor_id]
	var tile := level.tile_at(at)
	for rect in level.rooms:
		if rect.has_point(tile):
			return floor_id != 0 or not contains_floor(at, Ground.STAIR_FLOOR)
	return false


func advance_player(actor: SurvivorPlayer) -> void:
	actor.floor_id = stair.surface(actor.position, actor.floor_id)
	place_player(actor)


func place_player(actor: SurvivorPlayer) -> void:
	var mask := Ground.solid_mask(actor.floor_id)
	actor.collision_layer = mask
	# Los compañeros chocan también al compartir un umbral de la escalera.
	actor.collision_mask = (1 | 4 | 8) if mask == 8 else mask | 8
	var surface := stair.surface(actor.position, actor.floor_id)
	var elevation := visual_offset(actor.position, surface)
	var camera_lift := Ground.UP_PER_METER * STAIR.RISE * _progress(actor.position, surface)
	actor.set_elevation(elevation, camera_lift, visual_depth(surface))
	var bounce: PointLight2D = actor.get_node("Bounce")
	actor.torch.shadow_item_cull_mask = 3 if surface == Ground.STAIR_FLOOR else 1 << surface
	for lamp in [actor.torch, bounce]:
		lamp.range_z_min = 5 if surface == 1 else -1024
		lamp.range_z_max = 4 if surface == 0 else 1024


func _progress(at: Vector2, surface: int) -> float:
	if surface == Ground.STAIR_FLOOR:
		return stair.progress(at)
	return 1.0 if surface == 1 else 0.0


func visual_depth(surface: int) -> int:
	return UPPER_DEPTH if surface == 1 else (3 if surface == Ground.STAIR_FLOOR else 0)


func visual_offset(at: Vector2, floor_id: int) -> Vector2:
	return Ground.UP_PER_METER * stair.tread_height(_progress(at, floor_id))


func point_visible(at: Vector2, floor_id: int) -> bool:
	if floor_id == Ground.STAIR_FLOOR:
		return stair.model.visible and (floors[0].view_amount > 0.0 and floors[0].sight.sees(at)
			or floors[1].view_amount > 0.0 and floors[1].sight.sees(at))
	var level := floors[floor_id]
	return level.view_amount > 0.0 and level.sight.sees(at)


func refresh_view() -> void:
	var camera: Camera2D = local_player.get_node("Camera")
	var bounds := camera_bounds.grow_individual(90, 150, 90, 125)
	var padding := ((get_viewport_rect().size - bounds.size) / 2.0).max(Vector2.ZERO)
	camera.limit_left = floori(bounds.position.x - padding.x)
	camera.limit_top = floori(bounds.position.y - padding.y)
	camera.limit_right = ceili(bounds.end.x + padding.x)
	camera.limit_bottom = ceili(bounds.end.y + padding.y)
	_update_view(1.0)


func _update_view(delta: float) -> void:
	var at: Vector2 = local_player.position
	var surface := stair.surface(at, local_player.floor_id)
	var progress := _progress(at, surface)
	floors[0].reveal(at, 1.0 - smoothstep(0.52, 1.0, progress), delta)
	floors[1].reveal(at, smoothstep(0.13, 0.86, progress), delta)
	stair.model.visible = surface == Ground.STAIR_FLOOR or point_visible(stair.foot, 0) or point_visible(stair.head, 1)
	for level in floors.values():
		if level.visible:
			level.cut_walls(at)
	for actor in [session.other, session.absent_guest, enemy]:
		if is_instance_valid(actor):
			var deck: int = stair.surface(actor.position, actor.floor_id) if actor != enemy else actor.floor_id
			actor.visible = point_visible(actor.position, deck)
	scene_items.refresh_visibility()

	if surface == Ground.STAIR_FLOOR:
		location_label.text = "Escalera"
		return
	var current := floors[surface]
	var tile := current.tile_at(at)
	for i in current.rooms.size():
		if current.rooms[i].has_point(tile):
			location_label.text = "%s  ·  Planta %d" % [current.room_names[i], surface]
			break


func _draw() -> void:
	pass

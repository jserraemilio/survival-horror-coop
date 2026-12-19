extends "res://game/hall.gd"

const FLOOR := preload("res://game/mansion/floor.gd")
const LAYOUT := preload("res://game/mansion/layout.gd")
const STAIR := preload("res://game/mansion/stair_link.gd")
const ROOM_VIEW := preload("res://game/mansion/room_view.gd")
const LOWER_EDGE := Vector2(6.6, 3.98)
const UPPER_EDGE := Vector2(4.4, 4.5)
var floors: Dictionary[int, FLOOR] = {}
var stair := STAIR.new()
var location_label: Label
var camera_bounds: Rect2
var room_view: ROOM_VIEW
var reset_room_view := false
var bypass_label: Label


func _ready() -> void:
	super._ready()
	room_view = ROOM_VIEW.new(floors, stair)
	reset_room_view = true
	$Options.add_toggle("Visibilidad por estancias", set_room_visibility, room_view.enabled)


func set_room_visibility(enabled: bool) -> void:
	room_view.enabled = enabled
	reset_room_view = true


func _build_stage(navigation: Node2D) -> void:
	$Ambient.color = Color("585863")
	var ground := _floor(0, Vector2.ZERO, "GroundFloor")
	var upper_origin := ground.world(LOWER_EDGE + Vector2.UP * STAIR.RUN - UPPER_EDGE)
	var upper := _floor(1, upper_origin, "UpperFloor")
	var security_gate := LAYOUT.ground(ground, doors)
	LAYOUT.upper(upper, UPPER_EDGE, STAIR.WIDTH)
	power = POWER_PUZZLE.new()
	power.service = _power_panel(ground, LAYOUT.SERVICE_PANEL, true)
	power.upper_switch = _power_panel(upper, LAYOUT.UPPER_SWITCH, false)
	power.gate = security_gate
	power.fuse_spawn = ground.world(LAYOUT.FUSE_TILE)
	add_child(power)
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
	bypass_label = $Overlay/Prompt.duplicate()
	bypass_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bypass_label.offset_left = -192
	bypass_label.offset_right = 192
	bypass_label.offset_top = 30
	bypass_label.offset_bottom = 51
	bypass_label.hide()
	$Overlay.add_child(bypass_label)


func _power_panel(level: FLOOR, tile: Vector2, service: bool) -> POWER_PUZZLE.PANEL:
	var panel := POWER_PUZZLE.PANEL.new()
	panel.position = Ground.TILES * tile
	panel.floor_id = level.floor_id
	panel.lift = level.lift
	panel.service = service
	level.objects.add_child(panel)
	var rooms := PackedInt32Array([level.room_at(tile)])
	level.room_art[panel] = rooms
	level.room_art[panel.pilot] = rooms
	return panel


func _floor(id: int, origin: Vector2, title: String) -> FLOOR:
	var level := FLOOR.new()
	level.name = title
	level.position = origin
	level.floor_id = id
	level.lift = Ground.UP_PER_METER * STAIR.RISE if id == 1 else Vector2.ZERO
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
		["service_note", 1, lower.world(Vector2(3.0, 2.25))],
		["ammo", 24, lower.world(Vector2(14.53, -3.22))],
		["medkit", 1, lower.world(Vector2(12.74, 7.72))],
		[POWER_PUZZLE.FUSE, 1, power.fuse_spawn],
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
	actor.set_elevation(elevation, camera_lift)
	actor.torch.shadow_item_cull_mask = 3 if surface == Ground.STAIR_FLOOR else 1 << surface


func _progress(at: Vector2, surface: int) -> float:
	if surface == Ground.STAIR_FLOOR:
		return stair.progress(at)
	return 1.0 if surface == 1 else 0.0


func visual_offset(at: Vector2, floor_id: int) -> Vector2:
	return Ground.UP_PER_METER * stair.tread_height(_progress(at, floor_id))


func refresh_view() -> void:
	var camera: Camera2D = local_player.get_node("Camera")
	var bounds := camera_bounds.grow_individual(90, 150, 90, 125)
	var padding := ((get_viewport_rect().size - bounds.size) / 2.0).max(Vector2.ZERO)
	camera.limit_left = floori(bounds.position.x - padding.x)
	camera.limit_top = floori(bounds.position.y - padding.y)
	camera.limit_right = ceili(bounds.end.x + padding.x)
	camera.limit_bottom = ceili(bounds.end.y + padding.y)
	_update_view()
	if room_view != null and room_view.enabled:
		reset_room_view = true


func _process(delta: float) -> void:
	super._process(delta)
	bypass_label.visible = power.bypass_left > 0.0 and not blocks_world_input()
	if bypass_label.visible:
		bypass_label.text = "Puente de servicio · %d s" % ceili(power.bypass_left)
	if not room_view.enabled and not reset_room_view:
		return
	var surface := stair.surface(local_player.position, local_player.floor_id)
	room_view.update(local_player.position, surface, delta, reset_room_view)
	if room_view.enabled and room_view.active != ROOM_VIEW.NO_ROOM:
		_show_location(room_view.active.x, room_view.active.y)
	room_view.present_actor(enemy, enemy.floor_id, delta, reset_room_view)
	for actor in [session.other, session.absent_guest]:
		if is_instance_valid(actor):
			var deck := stair.surface(actor.position, actor.floor_id)
			room_view.present_actor(actor, deck, delta, reset_room_view)
	for id in scene_items.markers:
		var row: Dictionary = scene_items.rows[id]
		scene_items.markers[id].self_modulate.a = room_view.opacity_at(row.at, row.floor)
	reset_room_view = false


func feedback_opacity(at: Vector2, floor_id: int) -> float:
	return room_view.opacity_at(at, floor_id) if room_view != null else 1.0


func _update_view() -> void:
	var at: Vector2 = local_player.position
	var surface := stair.surface(at, local_player.floor_id)
	var margin := ROOM_VIEW.THRESHOLD if room_view != null and room_view.enabled else 0.0
	floors[0].cut_walls(at if surface == 0 else stair.foot, margin)
	floors[1].cut_walls(at if surface == 1 else stair.head, margin)
	if room_view != null and room_view.enabled:
		return

	if surface == Ground.STAIR_FLOOR:
		_show_location(surface, 0)
	else:
		var level := floors[surface]
		_show_location(surface, level.room_at(level.tile_at(at)))


func _show_location(deck: int, index: int) -> void:
	if deck == Ground.STAIR_FLOOR:
		location_label.text = "Escalera"
	elif index >= 0:
		location_label.text = "%s  ·  Planta %d" % [floors[deck].room_names[index], deck]


func _draw() -> void:
	pass

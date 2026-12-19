extends Node2D

const PLAYER := preload("res://game/player.tscn")
const HALO := preload("res://art/halo.png")
const ENEMY := preload("res://game/enemy.tscn")
const BACK_ROOM := preload("res://game/back_room.gd")
const OPTIONS := preload("res://game/options.gd")
const DEFEAT_SCREEN := preload("res://game/defeat_screen.gd")
const NAVIGATION := preload("res://game/hall_navigation.gd")
const COMBAT_FEEDBACK := preload("res://game/combat_feedback.gd")
const SCENE_ITEMS := preload("res://game/inventory/scene_items.gd")
const INVENTORY_PANEL := preload("res://game/inventory/inventory_panel.gd")

signal feedback_played(kind: String)
const ENEMY_SPAWN := Vector2(45, -300)
# Screen-space boundary at foot level, including the little landing beyond the door.
const OUTLINE := [
	Vector2(-408, 0), Vector2(-88, -160), Vector2(-32, -160),
	Vector2(-32, -215), Vector2(-135, -215), Vector2(-135, -355),
	Vector2(135, -355), Vector2(135, -215), Vector2(32, -215), Vector2(32, -160),
	Vector2(88, -160), Vector2(408, 0), Vector2(68, 166), Vector2(-68, 166),
]

const LEGACY_SPAWNS := [Vector2(-56, -6), Vector2(56, -6)]

var doors: Array[StaticBody2D] = []
var local_player: CharacterBody2D
var flames: Array[PointLight2D] = []
var elapsed := 0.0
var enemy: CharacterBody2D
var combat_feedback: Node2D
var scene_items := SCENE_ITEMS.new()
var inventory_panel := INVENTORY_PANEL.new()
var notice := ""
var notice_left := 0.0
var defeat_screen := DEFEAT_SCREEN.new()
@onready var session := $Session

@onready var door := get_node_or_null("Objects/Door")


func _ready() -> void:
	combat_feedback = COMBAT_FEEDBACK.new()
	add_child(combat_feedback)
	var options := CanvasLayer.new()
	options.name = "Options"
	options.set_script(OPTIONS)
	add_child(options)
	options.restart_requested.connect($Session.request_restart)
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
	var navigation := NAVIGATION.new()
	add_child(navigation)
	_build_stage(navigation)
	enemy = ENEMY.instantiate()
	enemy.position = enemy_spawn()
	enemy.navigation = navigation
	$Objects.add_child(enemy)
	options.attack_indicator.button_pressed = enemy.show_attack_indicator
	options.attack_indicator_toggled.connect(enemy.set_attack_indicator_visible)
	enemy.damaged_player.connect(_on_player_damaged)
	enemy.attack_prepared.connect(func(at): session.broadcast_feedback(at, "windup", enemy.floor_id))
	enemy.attack_swung.connect(func(at): session.broadcast_feedback(at, "swing", enemy.floor_id))
	scene_items.hall = self
	add_child(scene_items)
	scene_items.reset()
	session.start(self)
	var inventory_layer := CanvasLayer.new()
	inventory_layer.layer = 9
	add_child(inventory_layer)
	inventory_panel.combat = local_player.get_node("Combat")
	inventory_panel.options = options
	inventory_panel.operation.connect(session.inventory_operation)
	inventory_layer.add_child(inventory_panel)
	options.set_restart_available(session.can_restart())
	add_child(defeat_screen)
	defeat_screen.restart_requested.connect(session.request_restart)
	defeat_screen.menu_requested.connect(session.return_to_menu)
	refresh_view()


func _build_stage(navigation: Node2D) -> void:
	var back := Node2D.new()
	back.set_script(BACK_ROOM)
	back.z_index = -4
	add_child(back)
	doors.append(door)
	navigation.setup(PackedVector2Array(OUTLINE), door)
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

func start_position(slot: int) -> Vector2:
	return LEGACY_SPAWNS[slot - 1]


func enemy_spawn() -> Vector2:
	return ENEMY_SPAWN


func item_spawns() -> Array:
	return [
		["key", 1, Vector2(-4, -85)], ["medkit", 1, Vector2(-95, 29)],
		["ammo", 18, Vector2(68, 34)], ["note", 1, Vector2(-52, 74)],
		["ammo", 24, Vector2(83, -256)], ["medkit", 1, Vector2(-84, -272)],
	]


func contains_floor(at: Vector2, floor_id: int) -> bool:
	return floor_id == 0 and Geometry2D.is_point_in_polygon(at, PackedVector2Array(OUTLINE))


func nearest_door(actor: SurvivorPlayer) -> int:
	var nearest := -1
	var distance := INF
	for i in doors.size():
		if doors[i].in_reach(actor):
			var length := Ground.distance(actor.position, doors[i].position)
			if length < distance:
				distance = length
				nearest = i
	return nearest


func place_player(_actor: SurvivorPlayer) -> void:
	pass


func advance_player(_actor: SurvivorPlayer) -> void:
	pass


func visual_offset(_at: Vector2, _floor_id: int) -> Vector2:
	return Vector2.ZERO


func visual_depth(_floor_id: int) -> int:
	return 0


func point_visible(_at: Vector2, floor_id: int) -> bool:
	return local_player.floor_id == floor_id


func refresh_view() -> void:
	pass


func context_prompt(actor: SurvivorPlayer) -> String:
	var index := nearest_door(actor)
	if index >= 0 and point_visible(doors[index].position, actor.floor_id):
		return doors[index].prompt(actor)
	return ""


func blocks_world_input() -> bool:
	return inventory_panel.blocks_game() or $Options.panel.visible \
			or session.survival.defeat != EncounterSurvival.Defeat.NONE

func show_notice(message: String) -> void:
	notice = message
	notice_left = 2.8
	inventory_panel.show_notice(message)

func reset_encounter() -> void:
	for entrance in doors:
		entrance.reset_door()
	scene_items.reset()
	notice_left = 0.0
	enemy.reset_encounter(enemy_spawn())
	for effect in get_tree().get_nodes_in_group("combat_effects"):
		if is_ancestor_of(effect):
			effect.queue_free()

func spawn_player(slot: int, where: Vector2, local: bool) -> CharacterBody2D:
	var actor := PLAYER.instantiate()
	actor.name = "Player_%d" % slot
	actor.position = where
	actor.is_local = local
	actor.stage = self
	actor.add_to_group("players")
	$Objects.add_child(actor)
	if slot == 2:
		actor.body.modulate = Color("9cd4ff")
		actor.torch.color = Color("d3e6ff")
		actor.face(Vector2(-100, -35))
	return actor


func _process(delta: float) -> void:
	_update_view(delta)
	elapsed += delta
	for i in flames.size():
		var t := elapsed * 6 + i * 1.8
		var intensity: float = flames[i].get_meta("base") + 0.045 * sin(t) + 0.023 * sin(2.7 * t)
		flames[i].energy = intensity * float(flames[i].get_meta("visibility", 1.0))
	var defeated: bool = session.survival.defeat != EncounterSurvival.Defeat.NONE
	var combat: PlayerCombat = local_player.combat
	var companion: SurvivorPlayer = session.companion_of(local_player)
	if is_instance_valid(session.local_mark):
		var low: bool = combat.life_state == PlayerCombat.Life.INCAPACITATED or local_player.aid_progress >= 0.0
		session.local_mark.position = local_player.render_offset + Vector2(0, 31.0 if low else 0.0)
		session.local_mark.visible = combat.life_state != PlayerCombat.Life.DEAD
	if defeated and not defeat_screen.panel.visible:
		$Options.panel.hide()
	$Options.set_process_unhandled_key_input(not defeated)
	inventory_panel.set_available(combat.is_active() and not defeated)
	defeat_screen.present(session.survival.defeat, session.can_restart())

	var pickup := 0
	var prompt := ""
	var status := ""
	var progress := -1.0
	notice_left = maxf(0.0, notice_left - delta)
	if not defeated:
		if combat.life_state == PlayerCombat.Life.INCAPACITATED:
			status = "INCAPACITADO   ·   %d s para el rescate" % ceili(combat.rescue_left)
			if is_instance_valid(companion) and companion.aid_progress >= 0.0:
				prompt = "Tu compañero te está reanimando"
				progress = companion.aid_progress
		elif is_instance_valid(companion) and companion.combat.life_state == PlayerCombat.Life.INCAPACITATED:
			status = "Compañero incapacitado   ·   %d s" % ceili(companion.combat.rescue_left)

		if combat.is_active() and not blocks_world_input():
			if local_player.aid_progress >= 0.0:
				prompt = "Reanimando   ·   Suelta E para cancelar"
				progress = local_player.aid_progress
			elif session.survival.can_revive(local_player, companion):
				prompt = "[E]   Mantén para reanimar"
			else:
				pickup = scene_items.nearest(local_player)
				if pickup != 0 and not point_visible(scene_items.rows[pickup].at, local_player.floor_id):
					pickup = 0
				prompt = scene_items.prompt(pickup) if pickup != 0 else context_prompt(local_player)

	scene_items.highlight(pickup)
	$Overlay/Prompt.text = prompt
	$Overlay/RescueStatus.text = status
	$Overlay/ReviveProgress.visible = progress >= 0.0
	$Overlay/ReviveProgress.value = maxf(progress, 0.0)
	$Overlay/Notice.text = notice if notice_left > 0.0 and not blocks_world_input() and status.is_empty() else ""
	var weapon := "%d / %d" % [combat.magazine, combat.reserve]
	if combat.inventory.equipped == 0:
		weapon = "SIN ARMA"
	elif combat.reload_left > 0.0:
		weapon += "  RECARGANDO"
	elif combat.magazine == 0:
		weapon += "  [R] RECARGAR" if combat.reserve > 0 else "  SIN MUNICIÓN"
	$Overlay/Connection.text = $Session.display_status + "   VIDA %d   |   %s" % [combat.health, weapon]

func _update_view(_delta: float) -> void:
	# Keep the landing readable when standing behind the closed leaf.
	door.get_node("Leaf").modulate.a = 0.42 if local_player.position.y < -160 else 1.0

func _on_player_damaged(actor: CharacterBody2D, amount: int) -> void:
	$Session.actor_damaged(actor, amount)

func feedback(at: Vector2, kind: String, direction := Vector2.RIGHT, floor_id := 0, source := Vector2.INF) -> void:
	var point := at
	if kind == "hit":
		enemy.show_hit()
		point += enemy.BODY_HEIGHT
	elif kind == "damage":
		point += Vector2(0, -30)
	var anchor := source if source.is_finite() else at
	combat_feedback.play(point + visual_offset(anchor, floor_id), kind, direction,
		func(): return point_visible(anchor, floor_id))
	feedback_played.emit(kind)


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

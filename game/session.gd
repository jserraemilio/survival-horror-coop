extends Node

# Slots are stable in both windows. Only ENet assigns the guest's peer ID.
const PORT := 27841
const LOOPBACK := "127.0.0.1"
const SECOND_FACING := Vector2(-1, -0.35)
const POWER := preload("res://game/mansion/power_puzzle.gd")

var hall
var local: SurvivorPlayer
var other: SurvivorPlayer
var peer: ENetMultiplayerPeer
var guest_id := 0
var hosting := false
var joined := false
var has_snapshot := false
var has_life_snapshot := false
var retry := false
var guest_motion := Vector2.ZERO
var guest_aim := Vector2.LEFT
var input_age := 0.0
var connecting_time := 0.0
var role := ""
var display_status := ""
var guest_aiming := false
var sent_aiming := false
var encounter := 0
var restart_pending := false
var next_shot_id := 0
var last_guest_shot := 0
var predicted_shots: Dictionary = {}
var preview_cooldown := 0.0
const CATALOG := preload("res://game/inventory/item_catalog.gd")

var guest_inventory: Array = []
var guest_health := -1
var absent_guest: SurvivorPlayer
var coop_started := false
var local_holds_interact := false
var guest_holds_interact := false
var sent_inventory_revision := -1
var sent_scene_revision := -1
var sent_doors := PackedByteArray()
var sent_power_phase := -1
var inventory_synced := false
var partner_armed := true
var local_mark: Polygon2D

@onready var survival: EncounterSurvival = $Survival


func start(room: Node2D) -> void:
	hall = room
	var args := PackedStringArray() if get_tree().has_meta("returned_to_menu") else OS.get_cmdline_user_args()
	var pair := "--local-host" in args or "--local-client" in args
	hosting = "--host" in args or "--local-host" in args
	var address := LOOPBACK if "--local-client" in args else ""
	var port := PORT
	for arg in args:
		if arg.begins_with("--join="):
			address = arg.trim_prefix("--join=")
		if arg.begins_with("--port="):
			port = arg.trim_prefix("--port=").to_int()

	var client := not hosting and not address.is_empty()
	local = hall.spawn_player(2 if client else 1, hall.start_position(2 if client else 1), true)
	hall.local_player = local
	local.controls.connect(_controls)
	if not hosting and not client:
		return

	role = "J1  ·  Anfitrión" if hosting else "J2  ·  Invitado"
	if DisplayServer.get_name() != "headless":
		get_window().title = "Survival Horror Coop  |  " + role
		if pair:
			_tile_window()
	_mark_local()
	peer = ENetMultiplayerPeer.new()
	var result: Error
	if hosting:
		if pair:
			peer.set_bind_ip(LOOPBACK)
		result = peer.create_server(port, 1)
		if result != OK:
			_fail("Puerto %d no disponible" % port)
			return
		multiplayer.peer_connected.connect(_add_guest)
		multiplayer.peer_disconnected.connect(_remove_guest)
		_status("1/2   ·   Esperando al invitado")
	else:
		result = peer.create_client(address, port)
		if result != OK:
			_fail("No se pudo iniciar la conexión")
			return
		multiplayer.connected_to_server.connect(_connected)
		multiplayer.connection_failed.connect(_fail.bind("No se pudo conectar"))
		multiplayer.server_disconnected.connect(_fail.bind("El anfitrión se ha desconectado"))
		_status("Conectando…")
	multiplayer.multiplayer_peer = peer


func _tile_window() -> void:
	var area := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	var half := area.size.x / 2
	var width := mini(half - 28, (area.size.y - 80) * 16 / 9)
	var size := Vector2i(width, width * 9 / 16)
	get_window().size = size
	get_window().position = area.position + Vector2i(
			(half - width) / 2 + (0 if hosting else half), (area.size.y - size.y) / 2)


func _mark_local() -> void:
	local_mark = Polygon2D.new()
	local_mark.polygon = PackedVector2Array([Vector2(-4, -78), Vector2(4, -78), Vector2(0, -74)])
	local_mark.color = Color("ffdb91") if hosting else Color("acdfff")
	local_mark.material = CanvasItemMaterial.new()
	local_mark.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	local.add_child(local_mark)
	hall.get_node("Overlay/Connection").modulate = local_mark.color


func _status(message: String) -> void:
	display_status = role + "    " + message
	print(role, "   ", message)


func _add_guest(id: int) -> void:
	guest_id = id
	guest_motion = Vector2.ZERO
	guest_aim = SECOND_FACING.normalized()
	guest_aiming = false
	guest_holds_interact = false
	last_guest_shot = 0
	if is_instance_valid(absent_guest):
		other = absent_guest
		absent_guest = null
	else:
		var second: Vector2 = hall.start_position(2)
		var spawn: Vector2 = second if Ground.distance(local.position, second) > 24 else hall.start_position(1)
		other = hall.spawn_player(2, spawn, false)
		if not guest_inventory.is_empty():
			other.combat.inventory.restore(guest_inventory)
			other.combat.health = guest_health
	coop_started = true
	_power_crew_changed()
	sent_inventory_revision = -1
	sent_scene_revision = -1
	joined = true
	_status("2/2   ·   Conectados")


func _remove_guest(id: int) -> void:
	if id != guest_id:
		return
	var combat: PlayerCombat = other.combat
	if hall.power != null and hall.power.return_guest_fuse(other, hall.scene_items):
		hall.show_notice("El fusible de J2 ha vuelto a la biblioteca.")
	guest_inventory = combat.inventory.snapshot()
	guest_health = combat.health
	joined = false
	guest_id = 0
	guest_holds_interact = false
	_power_crew_changed()
	if survival.rescuer == other:
		survival.cancel()
	if combat.life_state == PlayerCombat.Life.ACTIVE:
		other.get_parent().remove_child(other)
		other.queue_free()
	else:
		absent_guest = other
	other = null
	_status("1/2   ·   Esperando al invitado")


func _connected() -> void:
	other = hall.spawn_player(1, hall.start_position(1), false)
	joined = true
	_status("2/2   ·   Conectados")


func _fail(reason: String) -> void:
	if retry:
		return
	joined = false
	inventory_synced = false
	has_life_snapshot = false
	retry = true
	if is_instance_valid(other):
		other.queue_free()
		other = null
	_status(reason + "   ·   [R] Reintentar")
	set_physics_process(false)
	local.set_physics_process(false)
	peer.close()
	hall.get_node("Options").set_restart_available(false)


func _unhandled_key_input(event: InputEvent) -> void:
	if retry and event is InputEventKey and event.pressed and event.keycode == KEY_R:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and joined:
		var remote := peer.get_peer(guest_id if hosting else 1)
		if remote != null:
			remote.peer_disconnect_now()

func return_to_menu() -> void:
	retry = true
	set_physics_process(false)
	local.set_physics_process(false)
	if peer != null:
		_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		joined = false
		peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().set_meta("returned_to_menu", true)
	get_tree().change_scene_to_file.call_deferred("res://game/menu.tscn")

func companion_of(actor: SurvivorPlayer) -> SurvivorPlayer:
	if actor == local:
		return other if is_instance_valid(other) else absent_guest
	return local

func can_act(actor: SurvivorPlayer) -> bool:
	return survival.defeat == EncounterSurvival.Defeat.NONE and actor.combat.is_active() \
			and (peer == null or hosting or has_life_snapshot)

func can_restart() -> bool:
	return not retry and (peer == null or hosting)

func request_restart() -> void:
	if can_restart():
		restart_pending = true

func _reset_encounter() -> void:
	survival.reset()
	local_holds_interact = false
	guest_holds_interact = false
	if is_instance_valid(absent_guest):
		absent_guest.get_parent().remove_child(absent_guest)
		absent_guest.queue_free()
		absent_guest = null
	hall.reset_encounter()
	var client := peer != null and not hosting
	local.reset_encounter(hall.start_position(2 if client else 1), SECOND_FACING if client else Vector2.RIGHT)
	if is_instance_valid(other):
		other.reset_encounter(hall.start_position(1 if client else 2), Vector2.RIGHT if client else SECOND_FACING)
	guest_motion = Vector2.ZERO
	guest_aim = SECOND_FACING.normalized()
	input_age = 0.0
	guest_aiming = false
	sent_aiming = false
	has_snapshot = false
	has_life_snapshot = false
	next_shot_id = 0
	last_guest_shot = 0
	predicted_shots.clear()
	preview_cooldown = 0.0
	guest_inventory.clear()
	guest_health = -1
	sent_inventory_revision = -1
	sent_scene_revision = -1
	sent_doors.clear()
	sent_power_phase = -1
	inventory_synced = false
	hall.inventory_panel.reset_inventory_ui()
	hall.refresh_view()


func _controls(motion: Vector2, aim: Vector2, light: bool, use: bool) -> void:
	var focused := DisplayServer.get_name() == "headless" or get_window().has_focus()
	var accepts_input: bool = can_act(local) and not hall.blocks_world_input()
	var held := focused and accepts_input and motion.is_zero_approx() and Input.is_action_pressed("interact")
	local_holds_interact = held
	if not accepts_input:
		motion = Vector2.ZERO
		aim = local.direction
		light = false
		use = false
	var weapon_controls := focused and accepts_input and local.aid_progress < 0.0 and local.combat.inventory.equipped != 0
	var aiming := weapon_controls and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	local.visual_aiming = aiming
	var shoot := aiming and Input.is_action_just_pressed("shoot")
	var reload := weapon_controls and Input.is_action_just_pressed("reload")
	var context_use := use and not survival.can_revive(local, companion_of(local))
	var pickup_id: int = hall.scene_items.nearest(local) if context_use else 0
	var fixture := POWER.Target.NONE
	if hall.power != null and context_use and pickup_id == 0:
		fixture = hall.power.target(local)
	var shot_aim := Vector2.ZERO
	if shoot:
		shot_aim = local.aim_from_cursor(local.get_global_mouse_position())
		shot_aim = aim if shot_aim.is_zero_approx() else shot_aim.normalized()
	if peer == null or hosting:
		if survival.defeat == EncounterSurvival.Defeat.NONE:
			local.apply_motion(motion * (local.combat.aiming_speed if aiming else 1.0), aim, get_physics_process_delta_time())
		_actions(local, light, context_use, pickup_id, fixture)
		_combat_action(local, shoot, reload, shot_aim)
	elif joined:
		if accepts_input and local.aid_progress < 0.0:
			local.face(aim)
		_move.rpc_id(1, motion, aim, encounter, held)
		if light or context_use:
			var entrance := -1
			if context_use and pickup_id == 0 and fixture == POWER.Target.NONE:
				entrance = hall.nearest_door(local)
			var opened: bool = entrance >= 0 and hall.doors[entrance].is_open
			_request.rpc_id(1, light, context_use and inventory_synced, pickup_id, opened, encounter,
					local.floor_id, entrance, fixture)
		if shoot or reload or aiming != sent_aiming:
			_send_guest_combat(aiming, shoot, reload, shot_aim)
			sent_aiming = aiming

func _send_guest_combat(aiming: bool, shoot: bool, reload: bool, shot_aim: Vector2) -> void:
	if not can_act(local) or local.aid_progress >= 0.0:
		_combat_input.rpc_id(1, false, false, false, Vector2.ZERO, encounter, 0, local.floor_id)
		return
	var shot_id := 0
	if shoot:
		next_shot_id += 1
		shot_id = next_shot_id
		var combat = local.get_node("Combat")
		if not reload and combat.can_fire() and preview_cooldown <= 0.0 and predicted_shots.is_empty():
			predicted_shots[shot_id] = true
			preview_cooldown = combat.shot_delay
			_present_shot(local, local.global_position, local.direction)
	_combat_input.rpc_id(1, aiming, shoot, reload, shot_aim, encounter, shot_id, local.floor_id)

func _combat_action(actor: SurvivorPlayer, shoot: bool, reload: bool, shot_aim := Vector2.ZERO) -> String:
	if not can_act(actor) or actor.aid_progress >= 0.0:
		return ""
	var c: PlayerCombat = actor.combat
	if reload:
		var was_reloading: bool = c.reload_left > 0.0
		c.reload()
		if not was_reloading and c.reload_left > 0.0:
			broadcast_feedback(actor.position, "reload_start", actor.floor_id)
	if not shoot:
		return ""
	if not c.fire():
		if c.health > 0 and c.inventory.equipped != 0 and c.magazine == 0 and c.reload_left <= 0.0 and c.cooldown <= 0.0:
			c.cooldown = c.empty_click_delay
			if actor.floor_id == local.floor_id:
				hall.feedback(actor.position, "dry")
			return "dry"
		return ""
	var visual_aim: Vector2 = actor.direction
	_present_shot(actor, actor.global_position, visual_aim)
	if hosting and joined and actor == local:
		_host_shot.rpc_id(guest_id, actor.global_position, visual_aim, encounter, actor.floor_id)
	if hall.enemy.floor_id != actor.floor_id:
		return "shot"
	hall.enemy.hear(actor.position, actor.floor_id)
	var origin: Vector2 = actor.global_position
	var direction := visual_aim if shot_aim.is_zero_approx() else shot_aim
	var end := origin + Ground.along(direction, c.shot_range)
	var ray := PhysicsRayQueryParameters2D.create(origin, end, 3, [actor.get_rid()])
	var hit: Dictionary = hall.get_world_2d().direct_space_state.intersect_ray(ray)
	if hit and hit.collider == hall.enemy:
		hall.enemy.hurt(c.shot_damage)
		broadcast_feedback(hall.enemy.position, "hit", hall.enemy.floor_id)
	return "shot"

func _present_shot(actor: SurvivorPlayer, at: Vector2, visual_aim: Vector2, floor_id := -1) -> void:
	var shot_floor := actor.floor_id if floor_id < 0 else floor_id
	if actor.floor_id == shot_floor:
		actor.play_action(SurvivorAnimation.Action.SHOOT, visual_aim, true)
	if local.floor_id == shot_floor:
		hall.feedback(at + actor.body.muzzle(visual_aim), "shot", visual_aim, shot_floor, at)

@rpc("authority", "call_remote", "reliable")
func _host_shot(at: Vector2, visual_aim: Vector2, round_id: int, floor_id: int) -> void:
	if joined and round_id == encounter:
		_present_shot(other, at, visual_aim, floor_id)

@rpc("authority", "call_remote", "reliable")
func _guest_shot_result(id: int, result: String, visual_aim: Vector2, round_id: int, floor_id: int) -> void:
	if not joined or round_id != encounter:
		return
	var was_predicted := predicted_shots.erase(id)
	if local.floor_id != floor_id:
		return
	if result == "shot" and not was_predicted:
		_present_shot(local, local.global_position, visual_aim)
	elif result == "dry":
		hall.feedback(local.position, "dry")

func broadcast_feedback(at: Vector2, kind: String, floor_id := 0) -> void:
	_feedback(at, kind, encounter, floor_id)
	if hosting and joined:
		_feedback.rpc_id(guest_id, at, kind, encounter, floor_id)

@rpc("authority", "call_remote", "reliable")
func _feedback(at: Vector2, kind: String, round_id: int, floor_id: int) -> void:
	if round_id == encounter and local.floor_id == floor_id:
		hall.feedback(at, kind, Vector2.RIGHT, floor_id)

@rpc("any_peer", "call_remote", "reliable")
func _combat_input(aiming: bool, shoot: bool, reload: bool, aim: Vector2, round_id: int, shot_id: int, floor_id := 0) -> void:
	if not hosting or not joined or multiplayer.get_remote_sender_id() != guest_id or round_id != encounter:
		return
	if other.floor_id != floor_id:
		if shoot:
			_guest_shot_result.rpc_id(guest_id, shot_id, "", other.direction, encounter, floor_id)
		return
	guest_aiming = aiming
	if shoot and shot_id <= last_guest_shot:
		return
	if shoot:
		last_guest_shot = shot_id
	var result := _combat_action(other, shoot and aiming and aim.is_finite() and not aim.is_zero_approx(), reload, aim)
	if shoot:
		_guest_shot_result.rpc_id(guest_id, shot_id, result, other.direction, encounter, floor_id)


func _actions(actor: SurvivorPlayer, light: bool, use: bool, pickup_id := 0, fixture := POWER.Target.NONE) -> void:
	if not can_act(actor) or actor.aid_progress >= 0.0:
		return
	if light:
		actor.torch.visible = not actor.torch.visible
	if use and not survival.can_revive(actor, companion_of(actor)):
		var message: String
		if pickup_id != 0:
			var row: Dictionary = hall.scene_items.rows.get(pickup_id, {})
			var pickup: Dictionary = hall.scene_items.collect(actor, pickup_id)
			message = pickup.message
			if pickup.taken > 0:
				_present_actor_action(actor, SurvivorAnimation.Action.PICKUP, row.at - actor.position)
		elif fixture != POWER.Target.NONE:
			if hall.power != null:
				var before: int = hall.power.phase
				message = hall.power.interact(actor, fixture)
				if hall.power.phase != before:
					_present_actor_action(actor, SurvivorAnimation.Action.INTERACT,
							hall.power.service.global_position - actor.position)
					_present_power_change(before)
		else:
			var index: int = hall.nearest_door(actor)
			if index >= 0:
				var entrance: StaticBody2D = hall.doors[index]
				var was_open: bool = entrance.is_open
				message = entrance.interact(actor)
				if was_open != entrance.is_open:
					_present_actor_action(actor, SurvivorAnimation.Action.INTERACT, entrance.position - actor.position)
		_send_notice(actor, message)

func actor_damaged(actor: SurvivorPlayer, amount := 0) -> void:
	if (peer != null and not hosting) or survival.defeat != EncounterSurvival.Defeat.NONE \
			or actor.combat.life_state != PlayerCombat.Life.ACTIVE:
		return
	actor.combat.health = maxi(0, actor.combat.health - amount)
	if hall.power != null:
		var before: int = hall.power.phase
		hall.power.on_damage(actor)
		_present_power_change(before)
	survival.on_damage(actor, companion_of(actor), coop_started)
	match actor.combat.life_state:
		PlayerCombat.Life.ACTIVE:
			_present_actor_action(actor, SurvivorAnimation.Action.HURT, actor.direction)
		PlayerCombat.Life.DEAD:
			_present_actor_action(actor, SurvivorAnimation.Action.DEATH, actor.direction)
		_:
			actor.update_pose(Vector2.ZERO)
	if survival.defeat != EncounterSurvival.Defeat.NONE:
		local.velocity = Vector2.ZERO
		if is_instance_valid(other):
			other.velocity = Vector2.ZERO
	broadcast_feedback(actor.position, "damage", actor.floor_id)

func _present_actor_action(actor: CharacterBody2D, kind: SurvivorAnimation.Action, facing: Vector2) -> void:
	var armed: bool = actor.get_node("Combat").inventory.equipped != 0
	actor.play_action(kind, facing, armed)
	if hosting and joined:
		_actor_action.rpc_id(guest_id, actor == local, kind, facing, armed, encounter)

@rpc("authority", "call_remote", "reliable")
func _actor_action(host_actor: bool, kind: SurvivorAnimation.Action, facing: Vector2,
		armed: bool, round_id: int) -> void:
	if not joined or round_id < encounter:
		return
	_accept_encounter(round_id)
	var actor: CharacterBody2D = other if host_actor else local
	actor.play_action(kind, facing, armed)

func _send_notice(actor: CharacterBody2D, message: String) -> void:
	if message.is_empty():
		return
	if actor == local:
		hall.show_notice(message)
	elif hosting and joined:
		_inventory_notice.rpc_id(guest_id, message, encounter)

@rpc("authority", "call_remote", "reliable")
func _inventory_notice(message: String, round_id: int) -> void:
	if joined and round_id == encounter:
		hall.show_notice(message)

func inventory_operation(verb: String, id: int, cell: Vector2i, rotated: bool, value: int) -> void:
	var revision: int = local.get_node("Combat").inventory.revision
	if peer == null or hosting:
		_apply_inventory(local, verb, id, cell, rotated, value, revision)
	elif joined and inventory_synced:
		_inventory_request.rpc_id(1, verb, id, cell, rotated, value, revision, encounter, local.floor_id)

@rpc("any_peer", "call_remote", "reliable")
func _inventory_request(verb: String, id: int, cell: Vector2i, rotated: bool,
		value: int, revision: int, round_id: int, floor_id := 0) -> void:
	if hosting and joined and multiplayer.get_remote_sender_id() == guest_id \
			and round_id == encounter and other.floor_id == floor_id:
		_apply_inventory(other, verb, id, cell, rotated, value, revision)

func _apply_inventory(actor: SurvivorPlayer, verb: String, id: int, cell: Vector2i,
		rotated: bool, value: int, revision: int) -> void:
	var combat = actor.get_node("Combat")
	var model = combat.inventory
	if not can_act(actor) or actor.aid_progress >= 0.0:
		_send_notice(actor, "El personaje no puede usar el inventario.")
		return
	if revision != model.revision:
		_send_notice(actor, "El inventario ha cambiado. Repite la acción.")
		return
	var entry: Dictionary = model.item(id)
	if entry.is_empty():
		return
	var definition := CATALOG.get_item(entry.kind)
	if verb not in ["place", "merge"] and verb not in definition.actions:
		return
	var ok := false
	match verb:
		"place":
			ok = model.place(id, cell, rotated)
		"merge":
			ok = model.merge(id, value)
		"split":
			ok = model.split(id, value)
		"equip":
			ok = model.equip(id)
			if ok:
				combat.reload_left = 0.0
		"use":
			ok = combat.heal(id)
			if ok:
				_send_notice(actor, "Botiquín usado. Vida: %d." % combat.health)
		"drop":
			var at: Vector2 = hall.scene_items.drop_position(actor)
			if at.is_finite():
				hall.scene_items.add(entry.kind, entry.count, at, entry.state, actor.floor_id)
				if id == model.equipped:
					combat.reload_left = 0.0
				model.remove(id, entry.count)
				if combat.reserve == 0:
					combat.reload_left = 0.0
				ok = true
	if not ok:
		var message := "El inventario no admite esa posición."
		match verb:
			"drop":
				message = "No hay suelo libre para soltar el objeto."
			"split":
				message = "No hay espacio para otra pila o la cantidad no es válida."
			"use":
				message = "El botiquín requiere un personaje herido."
		_send_notice(actor, message)

func _sync_inventory(inventory) -> void:
	var changed: bool = inventory.revision != sent_inventory_revision
	var scene_changed: bool = hall.scene_items.revision != sent_scene_revision
	var doors := PackedByteArray()
	for entrance in hall.doors:
		doors.append(int(entrance.is_open) | (int(entrance.locked) << 1))
	var phase: int = hall.power.phase if hall.power != null else -1
	if not changed and not scene_changed and doors == sent_doors and phase == sent_power_phase:
		return
	_inventory_state.rpc_id(guest_id, inventory.snapshot() if changed else [],
		hall.scene_items.rows.values() if scene_changed else [], scene_changed, doors, encounter, phase)
	sent_inventory_revision = inventory.revision
	sent_scene_revision = hall.scene_items.revision
	sent_doors = doors
	sent_power_phase = phase

@rpc("authority", "call_remote", "reliable")
func _inventory_state(data: Array, ground: Array, scene_changed: bool, doors: PackedByteArray,
		round_id: int, phase: int) -> void:
	if hosting or not joined or round_id < encounter:
		return
	_accept_encounter(round_id)
	var initial := not inventory_synced
	if not data.is_empty():
		local.get_node("Combat").inventory.restore(data)
		inventory_synced = true
	if scene_changed:
		hall.scene_items.apply(ground)
	for i in doors.size():
		var entrance: StaticBody2D = hall.doors[i]
		entrance.locked = (doors[i] & 2) != 0
		if entrance.is_open != ((doors[i] & 1) != 0):
			entrance.set_open((doors[i] & 1) != 0)
	if hall.power != null:
		var before: int = hall.power.phase
		hall.power.present(phase)
		if not initial:
			_present_power_change(before)


# Motion is replaceable. Discrete actions must arrive once and in order.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _move(motion: Vector2, aim: Vector2, round_id: int, held := false) -> void:
	if not hosting or not joined or multiplayer.get_remote_sender_id() != guest_id \
			or round_id != encounter:
		return
	if motion.is_finite() and aim.is_finite():
		guest_motion = motion.limit_length()
		guest_aim = aim.normalized()
		guest_holds_interact = held and guest_motion.is_zero_approx()
		input_age = 0.0


@rpc("any_peer", "call_remote", "reliable")
func _request(light: bool, use: bool, pickup_id: int, was_open: bool, round_id: int,
		floor_id := 0, entrance := 0, fixture := POWER.Target.NONE) -> void:
	if not hosting or not joined or multiplayer.get_remote_sender_id() != guest_id \
			or round_id != encounter or other.floor_id != floor_id:
		return
	if use and pickup_id == 0 and fixture == POWER.Target.NONE:
		use = entrance >= 0 and entrance == hall.nearest_door(other) and was_open == hall.doors[entrance].is_open
	_actions(other, light, use, pickup_id, fixture)


func _physics_process(delta: float) -> void:
	preview_cooldown = maxf(0.0, preview_cooldown - delta)
	if restart_pending:
		restart_pending = false
		encounter += 1
		_reset_encounter()
		hall.get_node("Options").panel.hide()
	if peer == null or hosting:
		_tick_authority(delta)
	if not joined:
		if peer != null and not hosting:
			connecting_time += delta
			if connecting_time > 8.0:
				_fail("Sin respuesta del anfitrión")
		return
	if hosting:
		var a: PlayerCombat = local.combat
		var b: PlayerCombat = other.combat
		_sync_inventory(b.inventory)
		_state.rpc_id(guest_id, local.position, local.direction, local.torch.visible,
				other.position, other.direction, other.torch.visible, local.visual_aiming, encounter,
				local.floor_id, other.floor_id)
		_combat_state.rpc_id(guest_id, hall.enemy.position, hall.enemy.health, hall.enemy.state,
				hall.enemy.facing, hall.enemy.visual_phase(), a.life_snapshot(), a.inventory.equipped != 0, a.reload_progress(),
				b.life_snapshot(), b.reload_left, b.reload_progress(), b.cooldown,
				local.aid_progress, other.aid_progress, survival.defeat, encounter)
	elif has_snapshot:
		local.follow_snapshot(delta)
		other.follow_snapshot(delta)
		hall.enemy.follow_snapshot(delta)

func _tick_authority(delta: float) -> void:
	var companion := companion_of(local)
	if survival.defeat == EncounterSurvival.Defeat.NONE:
		_tick_combat(local, delta)
		var players: Array = [local]
		if joined and is_instance_valid(other):
			_tick_combat(other, delta)
			players.append(other)
		# Damage is settled before rescue. A hit on the completion tick interrupts it.
		hall.enemy.step(delta, players)

	if joined and is_instance_valid(other):
		input_age += delta
		if input_age > 0.25:
			guest_motion = Vector2.ZERO
			guest_holds_interact = false
		if survival.defeat == EncounterSurvival.Defeat.NONE:
			var slow := guest_aiming and other.aid_progress < 0.0 and other.combat.inventory.equipped != 0 and can_act(other)
			other.visual_aiming = slow
			other.apply_motion(guest_motion * (other.combat.aiming_speed if slow else 1.0), guest_aim, delta)
	survival.advance(delta, local, companion, local_holds_interact, joined and guest_holds_interact)
	if hall.power != null:
		_tick_power(delta, companion)
	for actor in [local, companion]:
		if not is_instance_valid(actor):
			continue
		if survival.defeat != EncounterSurvival.Defeat.NONE or not actor.combat.is_active():
			actor.update_pose(Vector2.ZERO)


func _tick_power(delta: float, companion: SurvivorPlayer) -> void:
	if survival.defeat != EncounterSurvival.Defeat.NONE:
		if hall.power.phase == POWER.Phase.CONTACT:
			_power_crew_changed()
		return
	var before: int = hall.power.phase
	var operator: SurvivorPlayer = hall.power.switch_request
	var message: String = hall.power.advance(delta, local, other if joined else null,
			local_holds_interact and not survival.can_revive(local, companion),
			joined and guest_holds_interact and not survival.can_revive(other, local))
	if is_instance_valid(operator):
		_send_notice(operator, message)
		if before != POWER.Phase.POWERED and hall.power.phase == POWER.Phase.POWERED:
			_present_actor_action(operator, SurvivorAnimation.Action.INTERACT,
					hall.power.upper_switch.global_position - operator.position)
	_present_power_change(before)


func _power_crew_changed() -> void:
	if hall.power != null:
		var before: int = hall.power.phase
		hall.power.crew_changed()
		_present_power_change(before)


func _present_power_change(before: int) -> void:
	if before == hall.power.phase:
		return
	var panel: Node2D = hall.power.service
	var sound: String
	match hall.power.phase:
		POWER.Phase.INSTALLED:
			sound = "power_release" if before == POWER.Phase.CONTACT else "power_fuse"
		POWER.Phase.CONTACT:
			sound = "power_contact"
		POWER.Phase.POWERED:
			panel = hall.power.upper_switch
			sound = "power_on"
			hall.show_notice("Suministro restablecido · Cierre de seguridad liberado")
		_:
			return
	hall.feedback(panel.global_position, sound, Vector2.RIGHT, panel.floor_id)


func _tick_combat(actor: CharacterBody2D, delta: float) -> void:
	var combat = actor.get_node("Combat")
	var was_reloading: bool = combat.reload_left > 0.0
	combat.tick(delta)
	if was_reloading and combat.reload_left <= 0.0 and combat.health > 0:
		broadcast_feedback(actor.position, "reload_done", actor.floor_id)

@rpc("authority", "call_remote", "unreliable_ordered")
func _combat_state(enemy_pos: Vector2, enemy_hp: int, pose: int, facing: Vector2, phase: float,
		host_life: PackedFloat32Array, host_armed: bool, host_reload: float, guest_life: PackedFloat32Array,
		reloading: float, guest_reload: float, cooldown: float, host_aid: float, guest_aid: float,
		outcome: int, round_id: int) -> void:
	if joined and not hosting and round_id == encounter:
		hall.enemy.accept_snapshot(enemy_pos, enemy_hp, pose, facing, phase)
		other.combat.apply_life_snapshot(host_life)
		local.combat.apply_life_snapshot(guest_life)
		has_life_snapshot = true
		other.aid_progress = host_aid
		local.aid_progress = guest_aid
		survival.defeat = outcome as EncounterSurvival.Defeat
		partner_armed = host_armed
		other.replica_armed = host_armed
		other.replica_reload = host_reload
		other.replicated_combat = true
		local.replica_reload = guest_reload
		local.replicated_combat = true
		var c: PlayerCombat = local.combat
		c.reload_left = reloading
		c.cooldown = cooldown


@rpc("authority", "call_remote", "unreliable_ordered")
func _state(host_pos: Vector2, host_aim: Vector2, host_light: bool,
		guest_pos: Vector2, guest_direction: Vector2, guest_light: bool,
		host_aiming: bool, round_id: int, host_floor: int, guest_floor: int) -> void:
	if hosting or not joined or round_id < encounter:
		return
	_accept_encounter(round_id)
	other.target = host_pos
	local.target = guest_pos
	if not has_snapshot:
		other.arrive(host_floor, host_pos)
		local.arrive(guest_floor, guest_pos)
	other.floor_id = host_floor
	local.floor_id = guest_floor
	has_snapshot = true
	other.face(host_aim)
	if not local.combat.is_active() or local.aid_progress >= 0.0:
		local.face(guest_direction)
	other.visual_aiming = host_aiming
	other.torch.visible = host_light
	local.torch.visible = guest_light

func _accept_encounter(round_id: int) -> void:
	# Inputs and snapshots from the previous encounter can still be in flight.
	if round_id > encounter:
		encounter = round_id
		_reset_encounter()

extends StaticBody2D

const REACH := 57.0
var is_open := false
var locked := true
var starts_locked := true
var floor_id := 0
var needs_power := false


func in_reach(actor: Node2D) -> bool:
	return actor.floor_id == floor_id and Ground.within(global_position, actor.global_position, REACH)


func occupied() -> bool:
	var actors := get_tree().get_nodes_in_group("players")
	for creature in get_tree().get_nodes_in_group("creatures"):
		if creature.health > 0:
			actors.append(creature)
	for actor in actors:
		if actor.floor_id == floor_id and _blocks_feet(to_local(actor.global_position)):
			return true
	return false


func _blocks_feet(at: Vector2) -> bool:
	var half_size := Ground.unproject($Collision.shape.size) * 0.5
	var feet := Ground.unproject(at)
	return feet.distance_to(feet.clamp(-half_size, half_size)) <= Ground.FEET_RADIUS + 1.0


func reset_door() -> void:
	locked = starts_locked
	set_open(false)


func interact(actor: Node2D) -> String:
	if not in_reach(actor) or (is_open and occupied()):
		return ""
	if locked:
		if needs_power:
			return "El cierre de seguridad no tiene corriente."
		var inventory = actor.get_node("Combat").inventory
		if inventory.consume("key", 1) == 0:
			return "Hace falta la llave del vestíbulo."
		locked = false
	set_open(not is_open)
	return ""


func set_open(value: bool) -> void:
	is_open = value
	$Collision.disabled = value
	$Occluder.visible = not value
	_pose_leaf()


func _pose_leaf() -> void:
	var value := is_open
	# Fold the leaf against the right side of the recess.
	$Leaf.position = Vector2(30, -10) if value else Vector2.ZERO
	$Leaf.scale.x = 0.13 if value else 1.0
	$Leaf.skew = 0.06 if value else 0.0


func prompt(actor: Node2D) -> String:
	if not in_reach(actor):
		return ""
	if locked:
		if needs_power:
			return "[E]   Puerta de seguridad sin corriente"
		if actor.get_node("Combat").inventory.count("key") > 0:
			return "[E]   Desbloquear puerta"
		return "[E]   Puerta cerrada con llave"
	if needs_power and not is_open:
		return "[E]   Abrir puerta de seguridad"
	if is_open and occupied():
		return "Despeja el umbral para cerrar"
	return "[E]   Cerrar puerta" if is_open else "[E]   Abrir puerta"

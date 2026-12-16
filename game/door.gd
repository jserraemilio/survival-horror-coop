extends StaticBody2D

const REACH := 57.0
var is_open := false


func in_reach(actor: Node2D) -> bool:
	return global_position.distance_to(actor.global_position) <= REACH


func occupied() -> bool:
	var actors := get_tree().get_nodes_in_group("players")
	for creature in get_tree().get_nodes_in_group("creatures"):
		if creature.health > 0:
			actors.append(creature)
	for actor in actors:
		var feet := to_local(actor.global_position)
		if absf(feet.x) < 43 and absf(feet.y) <= 14:
			return true
	return false


func interact(actor: Node2D) -> void:
	if in_reach(actor) and not (is_open and occupied()):
		set_open(not is_open)


func set_open(value: bool) -> void:
	is_open = value
	$Collision.disabled = value
	$Occluder.visible = not value
	# Fold the leaf against the right side of the recess.
	$Leaf.position = Vector2(30, -10) if value else Vector2.ZERO
	$Leaf.scale.x = 0.13 if value else 1.0
	$Leaf.skew = 0.06 if value else 0.0


func prompt(actor: Node2D) -> String:
	if not in_reach(actor):
		return ""
	if is_open and occupied():
		return "Despeja el umbral para cerrar"
	return "[E]   Cerrar puerta" if is_open else "[E]   Abrir puerta"

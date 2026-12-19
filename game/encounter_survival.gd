class_name EncounterSurvival
extends Node

enum Defeat { NONE, SOLO, BOTH_DOWN, RESCUE_EXPIRED }

@export_range(1.0, 180.0, 0.1) var rescue_window := 40.0
@export_range(0.1, 15.0, 0.1) var revive_duration := 3.0
@export_range(12.0, 100.0, 1.0) var revive_reach := 42.0
@export_range(0.01, 1.0, 0.01) var revive_health_ratio := 0.25

var defeat := Defeat.NONE
var rescuer: SurvivorPlayer
var progress := 0.0
var require_release: SurvivorPlayer


func reset() -> void:
	cancel()
	require_release = null
	defeat = Defeat.NONE


func can_revive(actor: SurvivorPlayer, companion: SurvivorPlayer) -> bool:
	if defeat != Defeat.NONE or not is_instance_valid(companion) or not actor.combat.is_active():
		return false
	if companion.combat.life_state != PlayerCombat.Life.INCAPACITATED or companion.combat.rescue_left <= 0.0:
		return false
	if actor.floor_id != companion.floor_id or not Ground.within(actor.global_position, companion.global_position, revive_reach):
		return false
	var ray := PhysicsRayQueryParameters2D.create(actor.global_position, companion.global_position,
			Ground.solid_mask(actor.floor_id), [actor.get_rid(), companion.get_rid()])
	return actor.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func on_damage(actor: SurvivorPlayer, companion: SurvivorPlayer, cooperative: bool) -> void:
	if actor == rescuer:
		cancel(true)
	if actor.combat.health > 0:
		return
	if cooperative:
		actor.set_life(PlayerCombat.Life.INCAPACITATED, rescue_window)
		if is_instance_valid(companion) and companion.combat.life_state == PlayerCombat.Life.INCAPACITATED:
			finish(Defeat.BOTH_DOWN)
	else:
		actor.set_life(PlayerCombat.Life.DEAD)
		finish(Defeat.SOLO)


func advance(delta: float, first: SurvivorPlayer, second: SurvivorPlayer,
		first_held: bool, second_held: bool) -> void:
	for actor in [first, second]:
		if not is_instance_valid(actor):
			continue
		var combat: PlayerCombat = actor.combat
		combat.life_age = minf(combat.life_age + delta, 2.0)
		if defeat == Defeat.NONE and combat.life_state == PlayerCombat.Life.INCAPACITATED:
			combat.rescue_left = maxf(0.0, combat.rescue_left - delta)
			if combat.rescue_left <= 0.0:
				actor.set_life(PlayerCombat.Life.DEAD)
				finish(Defeat.RESCUE_EXPIRED)

	if defeat != Defeat.NONE:
		return
	if is_instance_valid(require_release) and not (first_held if require_release == first else second_held):
		require_release = null
	if is_instance_valid(rescuer):
		var target := second if rescuer == first else first
		var held := first_held if rescuer == first else second_held
		if not held or not can_revive(rescuer, target):
			cancel(held)
	if not is_instance_valid(rescuer):
		if first_held and first != require_release and can_revive(first, second):
			rescuer = first
		elif second_held and is_instance_valid(second) and second != require_release and can_revive(second, first):
			rescuer = second
	if not is_instance_valid(rescuer):
		return

	var companion := second if rescuer == first else first
	rescuer.combat.reload_left = 0.0
	rescuer.velocity = Vector2.ZERO
	rescuer.face(rescuer.position.direction_to(companion.position))
	progress += delta
	rescuer.aid_progress = clampf(progress / revive_duration, 0.0, 1.0)
	if progress + 0.00001 >= revive_duration:
		companion.combat.health = clampi(roundi(companion.combat.max_health * revive_health_ratio), 1,
				companion.combat.max_health)
		companion.set_life(PlayerCombat.Life.ACTIVE)
		cancel()


func cancel(wait_for_release := false) -> void:
	if is_instance_valid(rescuer):
		rescuer.aid_progress = -1.0
		if wait_for_release:
			require_release = rescuer
	rescuer = null
	progress = 0.0


func finish(reason: Defeat) -> void:
	if defeat == Defeat.NONE:
		defeat = reason
		cancel()

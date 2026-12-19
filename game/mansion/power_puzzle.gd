extends Node

enum Target { NONE, SERVICE, SWITCH }
enum Phase { EMPTY, INSTALLED, CONTACT, POWERED }

const PANEL := preload("res://game/mansion/power_panel.gd")
const FUSE := "fuse"
const BYPASS_SECONDS := 30.0

var service: PANEL
var upper_switch: PANEL
var gate: StaticBody2D
var fuse_spawn: Vector2
var phase := Phase.EMPTY
var holder: SurvivorPlayer
var release_required: SurvivorPlayer
var switch_request: SurvivorPlayer
var bypass_left := 0.0


func reset() -> void:
	holder = null
	release_required = null
	switch_request = null
	bypass_left = 0.0
	present(Phase.EMPTY)


func crew_changed() -> void:
	release_required = holder
	holder = null
	switch_request = null
	bypass_left = 0.0
	if phase == Phase.CONTACT:
		present(Phase.INSTALLED)


func return_guest_fuse(actor: SurvivorPlayer, scene_items: Node) -> bool:
	if phase != Phase.EMPTY or actor.combat.inventory.consume(FUSE, 1) == 0:
		return false
	scene_items.add(FUSE, 1, fuse_spawn)
	return true


func target(actor: SurvivorPlayer) -> Target:
	if service.in_reach(actor):
		return Target.SERVICE
	if upper_switch.in_reach(actor):
		return Target.SWITCH
	return Target.NONE


func prompt(actor: SurvivorPlayer, which: Target, cooperative: bool) -> String:
	if phase == Phase.POWERED:
		return "Cuadro en servicio" if which == Target.SERVICE else "Interruptor conectado"
	if which == Target.SWITCH:
		if phase == Phase.CONTACT:
			return "[E]   Dar corriente"
		if phase == Phase.EMPTY:
			return "Interruptor sin corriente · Falta el fusible"
		return ("Interruptor sin corriente · Espera la señal" if cooperative
				else "Interruptor sin corriente · Activa el puente abajo")
	match phase:
		Phase.EMPTY:
			return "[E]   Instalar fusible" if actor.combat.inventory.count(FUSE) > 0 else "Cuadro de servicio · Falta el fusible"
		Phase.CONTACT:
			return "Contacto mantenido · Suelta E para cancelar" if cooperative else "Puente activo · Sube al interruptor"
		_:
			return "[E]   Mantén la palanca" if cooperative else "[E]   Activa el puente de 30 s"


func interact(actor: SurvivorPlayer, which: Target) -> String:
	if phase == Phase.POWERED or target(actor) != which:
		return ""
	if which == Target.SWITCH:
		if phase == Phase.EMPTY:
			return "El cuadro de servicio sigue sin fusible."
		switch_request = actor
		return ""
	if phase != Phase.EMPTY:
		return ""
	if actor.combat.inventory.consume(FUSE, 1) == 0:
		return "El cuadro necesita un fusible."
	release_required = actor
	present(Phase.INSTALLED)
	return "Fusible instalado."


func on_damage(actor: SurvivorPlayer) -> void:
	if actor == holder:
		release_required = actor
		holder = null
		present(Phase.INSTALLED)
	if actor == switch_request:
		switch_request = null


func advance(delta: float, first: SurvivorPlayer, second: SurvivorPlayer,
		first_held: bool, second_held: bool) -> String:
	if phase == Phase.EMPTY or phase == Phase.POWERED:
		switch_request = null
		return ""
	if is_instance_valid(release_required) and not (first_held if release_required == first else second_held):
		release_required = null
	if is_instance_valid(second):
		if not _holding(holder, first_held if holder == first else second_held):
			holder = null
			if _holding(first, first_held):
				holder = first
			elif _holding(second, second_held):
				holder = second
		present(Phase.CONTACT if holder != null else Phase.INSTALLED)
	else:
		bypass_left = maxf(0.0, bypass_left - delta)
		if bypass_left == 0.0 and _holding(first, first_held):
			bypass_left = BYPASS_SECONDS
			release_required = first
		present(Phase.CONTACT if bypass_left > 0.0 else Phase.INSTALLED)
	var operator := switch_request
	switch_request = null
	if (not is_instance_valid(operator) or not operator.combat.is_active()
			or operator.aid_progress >= 0.0 or target(operator) != Target.SWITCH):
		return ""
	if phase != Phase.CONTACT or operator == holder:
		return "El contacto de servicio está abierto."
	holder = null
	bypass_left = 0.0
	present(Phase.POWERED)
	return ""


func _holding(actor: SurvivorPlayer, held: bool) -> bool:
	return (held and is_instance_valid(actor) and actor != release_required and actor.combat.is_active()
			and actor.aid_progress < 0.0 and service.in_reach(actor))


func present(value: Phase) -> void:
	if phase == value:
		return
	phase = value
	var signal_color := PANEL.ON if value == Phase.POWERED else PANEL.READY if value == Phase.CONTACT else PANEL.OFF
	service.pilot.color = Color("9b814f") if value == Phase.INSTALLED else signal_color
	service.thrown = value == Phase.CONTACT or value == Phase.POWERED
	upper_switch.pilot.color = signal_color
	upper_switch.thrown = value == Phase.POWERED
	gate.locked = value != Phase.POWERED
	service.queue_redraw()
	upper_switch.queue_redraw()
	gate.queue_redraw()

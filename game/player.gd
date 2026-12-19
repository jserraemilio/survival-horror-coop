class_name SurvivorPlayer
extends CharacterBody2D

signal controls(movement: Vector2, aim: Vector2, light: bool, use: bool)

const SPEED := 114.0
const REPLICA_CATCH_UP_SPEED := SPEED * 1.6
const ACCELERATION := 950.0
const AIM_ORIGIN := Vector2(0, -41)

var is_local := false
var floor_id := 0
var stage: Node2D
var render_offset := Vector2.ZERO
var direction := Vector2.RIGHT
var visual_aiming := false
var replica_armed: Variant = null
var replica_reload := -1.0
var replicated_combat := false
var target := Vector2.ZERO
var aid_progress := -1.0

@onready var combat: PlayerCombat = $Combat
@onready var body: SurvivorAnimation = $Body
@onready var torch: PointLight2D = $Torch


func _ready() -> void:
	$Feet.shape = Ground.footprint(Ground.FEET_RADIUS)
	$Camera.enabled = is_local
	torch.visibility_changed.connect(func(): $Bounce.visible = torch.visible)
	update_pose(Vector2.ZERO)
	reset_physics_interpolation()

func reset_encounter(spawn: Vector2, facing: Vector2) -> void:
	arrive(0, spawn)
	torch.visible = true
	combat.reset()
	aid_progress = -1.0
	face(facing)
	visual_aiming = false
	replica_armed = null
	replica_reload = -1.0
	replicated_combat = false
	body.reset_pose()
	update_pose(Vector2.ZERO)
	reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if not is_local:
		return
	var hall := get_parent().get_parent()
	if (DisplayServer.get_name() != "headless" and not get_window().has_focus()) or hall.blocks_world_input():
		controls.emit(Vector2.ZERO, direction, false, false)
		return
	var movement := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	var aim := get_global_mouse_position() - (global_position + render_offset + AIM_ORIGIN)
	aim = aim.normalized() if aim.length_squared() > 4.0 else direction
	controls.emit(movement, aim, Input.is_action_just_pressed("flashlight"),
			Input.is_action_just_pressed("interact"))

func arrive(floor: int, at: Vector2) -> void:
	floor_id = floor
	position = at
	target = at
	velocity = Vector2.ZERO
	if stage:
		stage.place_player(self)
	force_update_transform()
	reset_physics_interpolation()


func aim_from_cursor(cursor: Vector2) -> Vector2:
	var creature := get_parent().get_node_or_null("Creature")
	if creature != null and creature.floor_id == floor_id and creature.contains_cursor(cursor):
		return creature.global_position - global_position
	return cursor + Vector2(0, 30) - (global_position + render_offset)

func play_action(action: SurvivorAnimation.Action, facing: Vector2, armed: bool) -> void:
	body.start_action(action, direction if facing.is_zero_approx() else facing, armed)


# Only the host (or a solo game) runs collision physics.
func apply_motion(movement: Vector2, aim: Vector2, delta: float) -> void:
	if not combat.is_active():
		velocity = Vector2.ZERO
		update_pose(Vector2.ZERO)
		return
	var desired := Ground.unproject(movement).normalized() * minf(movement.length(), 1.0) * SPEED
	velocity = Ground.project(Ground.unproject(velocity).move_toward(desired, ACCELERATION * delta))
	var travel := Ground.move(self, delta)
	if stage:
		stage.advance_player(self)
	if aid_progress < 0.0:
		face(aim)
	update_pose(travel)


func follow_snapshot(delta: float) -> void:
	var before := position
	# Una entrega agrupada de ENet no debe producir un salto de pies ni de cámara.
	var correction := Ground.unproject(target - position) * (1.0 - exp(-32.0 * delta))
	position += Ground.project(correction.limit_length(REPLICA_CATCH_UP_SPEED * delta))
	if Ground.distance(position, target) < 0.1:
		position = target
	if stage:
		stage.place_player(self)
	update_pose(position - before)


func update_pose(travel: Vector2) -> void:
	var armed: bool = combat.inventory.equipped != 0 if replica_armed == null else replica_armed
	var reload: float = replica_reload if replicated_combat else combat.reload_progress()
	if not body.show_survival_pose(combat.life_state, combat.life_age, combat.from_down,
			aid_progress, direction, Ground.unproject(travel).length() > 0.05):
		body.update_pose(travel, direction, armed, visual_aiming and armed, reload, combat.is_active())

func set_life(next: PlayerCombat.Life, remaining := 0.0) -> void:
	combat.from_down = combat.life_state == PlayerCombat.Life.INCAPACITATED
	combat.life_state = next
	combat.rescue_left = remaining
	combat.life_age = 0.0
	if next != PlayerCombat.Life.ACTIVE:
		velocity = Vector2.ZERO
		visual_aiming = false
		combat.reload_left = 0.0
		torch.visible = false
	else:
		torch.visible = true


func face(aim: Vector2) -> void:
	if not aim.is_zero_approx():
		direction = aim.normalized()
	torch.rotation = direction.angle()


func set_elevation(height: Vector2, camera_height: Vector2) -> void:
	$Camera.position = Vector2(0, -63) + camera_height
	if render_offset.is_equal_approx(height):
		return
	render_offset = height
	body.position = height
	torch.position = AIM_ORIGIN + height
	$Bounce.position = Vector2(0, -39) + height
	queue_redraw()


func _draw() -> void:
	draw_set_transform(render_offset, 0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 15, Color(0.03, 0.02, 0.02, 0.6))

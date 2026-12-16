extends CharacterBody2D

signal controls(movement: Vector2, aim: Vector2, light: bool, use: bool)

const SPEED := 114.0
const ACCELERATION := 950.0
const AIM_ORIGIN := Vector2(0, -41)
@export_range(0.0, 10.0, 0.5) var recoil_pixels := 4.0
@export_range(0.05, 0.35, 0.01) var recoil_time := 0.13

var is_local := false
var direction := Vector2.RIGHT
var stride := 0.0
var target := Vector2.ZERO
var recoil_left := 0.0
var recoil_direction := Vector2.ZERO

@onready var body: Sprite2D = $Body
@onready var torch: PointLight2D = $Torch


func _ready() -> void:
	$Camera.enabled = is_local
	reset_physics_interpolation()

func reset_encounter(spawn: Vector2, facing: Vector2) -> void:
	position = spawn
	target = spawn
	velocity = Vector2.ZERO
	torch.visible = true
	$Combat.reset()
	face(facing)
	animate_walk(0.0)
	recoil_left = 0.0
	body.position = Vector2.ZERO
	reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if not is_local:
		return
	var options := get_parent().get_parent().get_node_or_null("Options")
	if (DisplayServer.get_name() != "headless" and not get_window().has_focus()) or (options != null and options.panel.visible):
		controls.emit(Vector2.ZERO, direction, false, false)
		return
	var movement := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	var aim := get_global_mouse_position() - (global_position + AIM_ORIGIN)
	aim = aim.normalized() if aim.length_squared() > 4.0 else direction
	controls.emit(movement, aim, Input.is_action_just_pressed("flashlight"),
			Input.is_action_just_pressed("interact"))

func aim_from_cursor(cursor: Vector2) -> Vector2:
	var creature := get_parent().get_node_or_null("Creature")
	if creature != null and creature.contains_cursor(cursor):
		return creature.global_position - global_position
	return cursor + Vector2(0, 30) - global_position

func play_recoil(visual_aim: Vector2) -> void:
	recoil_direction = -visual_aim
	recoil_left = recoil_time
	body.position = recoil_direction * recoil_pixels

func _process(delta: float) -> void:
	if recoil_left > 0.0:
		recoil_left = maxf(0.0, recoil_left - delta)
		body.position = recoil_direction * recoil_pixels * pow(recoil_left / recoil_time, 2.0)


# Only the host (or a solo game) runs collision physics.
func apply_motion(movement: Vector2, aim: Vector2, delta: float) -> void:
	if $Combat.health <= 0:
		movement = Vector2.ZERO
	velocity = velocity.move_toward(movement.limit_length() * SPEED, ACCELERATION * delta)
	move_and_slide()
	face(aim)
	animate_walk(get_position_delta().length())


func follow_snapshot(delta: float) -> void:
	var before := position
	position = position.lerp(target, 1.0 - exp(-32.0 * delta))
	if position.distance_squared_to(target) < 0.01:
		position = target
	animate_walk(position.distance_to(before))


func animate_walk(distance: float) -> void:
	stride = fmod(stride + distance / 8.0, 4.0) if distance > 0.05 else 0.0
	body.frame_coords = Vector2i(int(stride), body.frame_coords.y)


func face(aim: Vector2) -> void:
	if not aim.is_zero_approx():
		direction = aim.normalized()
	torch.rotation = direction.angle()
	var profile := absf(direction.x) > 0.5
	var row := 1 if profile else (2 if direction.y < 0 else 0)
	body.flip_h = direction.x < 0
	body.frame_coords = Vector2i(body.frame_coords.x, row)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 15, Color(0.03, 0.02, 0.02, 0.6))

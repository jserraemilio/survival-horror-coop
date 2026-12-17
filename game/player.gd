extends CharacterBody2D

signal controls(movement: Vector2, aim: Vector2, light: bool, use: bool)

const SPEED := 114.0
const ACCELERATION := 950.0
const AIM_ORIGIN := Vector2(0, -41)
const HEADINGS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const SECTOR := TAU / 8.0
const TURN_MARGIN := 0.045
const WALK_CYCLE := 66.0
const AIM_WALK_CYCLE := 53.0
@export_range(0.0, 10.0, 0.5) var recoil_pixels := 4.0
@export_range(0.05, 0.35, 0.01) var recoil_time := 0.13

var is_local := false
var direction := Vector2.RIGHT
var stride := 0.0
var heading := -1
var visual_aiming := false
var target := Vector2.ZERO
var recoil_left := 0.0
var recoil_direction := Vector2.ZERO

@onready var body: AnimatedSprite2D = $Body
@onready var torch: PointLight2D = $Torch


func _ready() -> void:
	$Camera.enabled = is_local
	update_pose(Vector2.ZERO)
	reset_physics_interpolation()

func reset_encounter(spawn: Vector2, facing: Vector2) -> void:
	position = spawn
	target = spawn
	velocity = Vector2.ZERO
	torch.visible = true
	$Combat.reset()
	face(facing)
	heading = -1
	stride = 0.0
	visual_aiming = false
	update_pose(Vector2.ZERO)
	recoil_left = 0.0
	body.position = Vector2.ZERO
	reset_physics_interpolation()


func _physics_process(_delta: float) -> void:
	if not is_local:
		return
	var hall := get_parent().get_parent()
	if (DisplayServer.get_name() != "headless" and not get_window().has_focus()) or hall.blocks_world_input():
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
	update_pose(get_position_delta())


func follow_snapshot(delta: float) -> void:
	var before := position
	position = position.lerp(target, 1.0 - exp(-32.0 * delta))
	if position.distance_squared_to(target) < 0.01:
		position = target
	update_pose(position - before)


func update_pose(travel: Vector2) -> void:
	var distance := travel.length()
	var moving := distance > 0.05
	var aiming: bool = visual_aiming and $Combat.health > 0
	var facing := travel if moving and not aiming else direction
	var angle := facing.angle()
	if heading < 0 or absf(wrapf(angle - heading * SECTOR, -PI, PI)) > SECTOR / 2.0 + TURN_MARGIN:
		heading = posmod(roundi(angle / SECTOR), HEADINGS.size())
	var stance := "aim" if aiming else "idle"
	if moving:
		stance = "aim_walk" if aiming else "walk"
	var animation := StringName("%s_%s" % [stance, HEADINGS[heading]])
	if moving:
		if animation != body.animation:
			body.animation = animation
		body.pause()
		var cycle := AIM_WALK_CYCLE if aiming else WALK_CYCLE
		stride = fposmod(stride + distance / cycle, 1.0)
		body.frame = int(stride * body.sprite_frames.get_frame_count(animation))
	else:
		stride = 0.0
		if animation != body.animation or not body.is_playing():
			body.play(animation)


func face(aim: Vector2) -> void:
	if not aim.is_zero_approx():
		direction = aim.normalized()
	torch.rotation = direction.angle()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 15, Color(0.03, 0.02, 0.02, 0.6))

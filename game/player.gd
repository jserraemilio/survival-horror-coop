extends CharacterBody2D

signal interaction_requested(actor: CharacterBody2D)

const SPEED := 114.0
const ACCELERATION := 950.0
const AIM_ORIGIN := Vector2(0, -41)

var is_local := false
var direction := Vector2.RIGHT
var stride := 0.0

@onready var body: Sprite2D = $Body
@onready var torch: PointLight2D = $Torch


func _ready() -> void:
	$Camera.enabled = is_local
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if not is_local:
		return
	var movement := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	var aim := get_global_mouse_position() - (global_position + AIM_ORIGIN)
	apply_motion(movement, aim, delta)
	if Input.is_action_just_pressed("flashlight"):
		torch.visible = not torch.visible
	if Input.is_action_just_pressed("interact"):
		interaction_requested.emit(self)


# The motion step can also be driven by a peer's input.
func apply_motion(movement: Vector2, aim: Vector2, delta: float) -> void:
	velocity = velocity.move_toward(movement.limit_length() * SPEED, ACCELERATION * delta)
	move_and_slide()
	face(aim)
	var distance := get_position_delta().length()
	stride = fmod(stride + distance / 8.0, 4.0) if distance > 0.05 else 0.0
	body.frame_coords = Vector2i(int(stride), body.frame_coords.y)


func face(aim: Vector2) -> void:
	if aim.length_squared() > 4.0:
		direction = aim.normalized()
	torch.rotation = direction.angle()
	var profile := absf(direction.x) > 0.5
	var row := 1 if profile else (2 if direction.y < 0 else 0)
	body.flip_h = direction.x < 0
	body.frame_coords = Vector2i(body.frame_coords.x, row)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 15, Color(0.03, 0.02, 0.02, 0.6))

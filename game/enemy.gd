extends CharacterBody2D

enum State { IDLE, INVESTIGATE, CHASE, ATTACK, DEAD }
@export var speed := 42.0
@export var detection_range := 170.0
@export var hearing_range := 340.0
@export var attack_range := 24.0
@export var attack_damage := 25
@export var attack_interval := 1.6
@export var max_health := 100
@export var memory_seconds := 5.0
var health := 100
var state := State.IDLE
var destination := Vector2.ZERO
var memory := 0.0
var attack_timer := 0.0
var target: CharacterBody2D
signal damaged_player(actor: CharacterBody2D)

func hurt(amount: int) -> void:
	health = maxi(0, health - amount)
	if health == 0:
		state = State.DEAD
		collision_layer = 0
		collision_mask = 0
	queue_redraw()

func _ready() -> void:
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = 9
	add_child(shape)
	reset_encounter(position)

func reset_encounter(spawn: Vector2) -> void:
	position = spawn
	velocity = Vector2.ZERO
	health = max_health
	state = State.IDLE
	destination = spawn
	memory = 0.0
	attack_timer = 0.0
	target = null
	collision_layer = 2
	collision_mask = 1
	reset_physics_interpolation()
	queue_redraw()

func hear(source: Vector2) -> void:
	if health > 0 and position.distance_to(source) < hearing_range:
		destination = source
		memory = memory_seconds
		state = State.INVESTIGATE

func can_see(actor: CharacterBody2D) -> bool:
	if actor.get_node("Combat").health <= 0 or position.distance_to(actor.position) > detection_range:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, actor.global_position, 1, [actor.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func step(delta: float, players: Array) -> void:
	if health <= 0:
		state = State.DEAD
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	target = null
	for actor in players:
		if is_instance_valid(actor) and can_see(actor):
			if target == null or position.distance_to(actor.position) < position.distance_to(target.position):
				target = actor
	if target:
		destination = target.position
		memory = memory_seconds
		state = State.CHASE
	else:
		memory -= delta
		if memory > 0:
			state = State.INVESTIGATE
		else:
			state = State.IDLE
	if target and position.distance_to(target.position) < attack_range:
		state = State.ATTACK
		velocity = Vector2.ZERO
		if attack_timer <= 0:
			target.get_node("Combat").health = maxi(0, target.get_node("Combat").health - attack_damage)
			damaged_player.emit(target)
			attack_timer = attack_interval
	elif state != State.IDLE and position.distance_to(destination) > 5:
		velocity = position.direction_to(destination) * speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()

func _draw() -> void:
	if health <= 0:
		draw_rect(Rect2(-16, -7, 32, 9), Color("4a2625"))
		return
	draw_circle(Vector2(0, -6), 10, Color("343a2b"))
	draw_rect(Rect2(-8, -36, 16, 25), Color("555b46"))
	draw_circle(Vector2(0, -42), 7, Color("a99d7b"))
	draw_line(Vector2(-5, -12), Vector2(-7, 0), Color("292b25"), 5)
	draw_line(Vector2(5, -12), Vector2(7, 0), Color("292b25"), 5)

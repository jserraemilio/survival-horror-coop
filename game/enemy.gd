extends CharacterBody2D

enum State { IDLE, INVESTIGATE, CHASE, WINDUP, SWING, RECOVERY, DEAD }

signal damaged_player(actor: CharacterBody2D)
signal attack_prepared(at: Vector2)
signal attack_swung(at: Vector2)

@export var speed := 42.0
@export var detection_range := 170.0
@export var hearing_range := 340.0
@export var attack_range := 24.0
@export var attack_damage := 25
@export_range(0.1, 2.0) var attack_windup := 0.58
@export_range(0.05, 0.5) var attack_active := 0.16
@export_range(0.1, 2.0) var attack_recovery := 0.76
@export var lunge_speed := 62.0
@export_range(0.0, 0.5) var hit_stagger := 0.17
@export var max_health := 100
@export var memory_seconds := 5.0

const HIT_FLASH_TIME := 0.22
const VISUAL_BOUNDS := Rect2(-11, -50, 22, 52)
const BODY_HEIGHT := Vector2(0, -30)
var health := 100
var state := State.IDLE
var destination := Vector2.ZERO
var memory := 0.0
var facing := Vector2.DOWN
var attack_left := 0.0
var landed := false
var stagger_left := 0.0
var hit_flash := 0.0
var stride := 0.0
var navigation
var route := PackedVector2Array()
var replan_left := 0.0
var route_door_open := false
var replica_target := Vector2.ZERO
var warning_arc: Line2D

func _ready() -> void:
	add_to_group("creatures")
	var shape := CollisionShape2D.new()
	var feet := CircleShape2D.new()
	feet.radius = 9
	shape.shape = feet
	add_child(shape)
	warning_arc = Line2D.new()
	warning_arc.width = 1.6
	warning_arc.z_index = 2
	warning_arc.material = CanvasItemMaterial.new()
	warning_arc.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(warning_arc)
	reset_encounter(position)

func reset_encounter(spawn: Vector2) -> void:
	position = spawn
	replica_target = spawn
	velocity = Vector2.ZERO
	health = max_health
	state = State.IDLE
	facing = Vector2.DOWN
	destination = spawn
	memory = 0.0
	attack_left = 0.0
	landed = false
	stagger_left = 0.0
	hit_flash = 0.0
	stride = 0.0
	route.clear()
	replan_left = 0.0
	_update_collision()
	reset_physics_interpolation()
	queue_redraw()

func _update_collision() -> void:
	collision_layer = 2 if health > 0 else 0
	collision_mask = 1 if health > 0 else 0

func contains_cursor(cursor: Vector2) -> bool:
	return health > 0 and VISUAL_BOUNDS.has_point(to_local(cursor))

func hurt(amount: int) -> void:
	health = maxi(0, health - amount)
	stagger_left = hit_stagger
	if health == 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		_update_collision()
	queue_redraw()

func show_hit() -> void:
	hit_flash = HIT_FLASH_TIME
	queue_redraw()

func hear(source: Vector2) -> void:
	if health > 0 and position.distance_to(source) < hearing_range:
		destination = source
		memory = memory_seconds
		if state < State.WINDUP:
			state = State.INVESTIGATE

func _line_clear(actor: CharacterBody2D) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position, actor.global_position, 1, [actor.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func can_see(actor: CharacterBody2D) -> bool:
	return actor.get_node("Combat").health > 0 and position.distance_to(actor.position) <= detection_range and _line_clear(actor)

func step(delta: float, players: Array) -> void:
	if state == State.DEAD:
		return
	stagger_left = maxf(0.0, stagger_left - delta)
	if state >= State.WINDUP:
		_step_attack(delta, players)
		return

	var target: CharacterBody2D
	for actor in players:
		if is_instance_valid(actor) and can_see(actor):
			if target == null or position.distance_to(actor.position) < position.distance_to(target.position):
				target = actor
	if target != null:
		destination = target.position
		memory = memory_seconds
		state = State.CHASE
		if stagger_left <= 0.0 and position.distance_to(destination) <= attack_range:
			state = State.WINDUP
			facing = position.direction_to(destination)
			attack_left = attack_windup
			landed = false
			velocity = Vector2.ZERO
			attack_prepared.emit(position)
			queue_redraw()
			return
	else:
		memory = maxf(0.0, memory - delta)
		state = State.INVESTIGATE if memory > 0.0 else State.IDLE

	if state == State.IDLE or stagger_left > 0.0 or position.distance_to(destination) < 5.0:
		velocity = Vector2.ZERO
	else:
		velocity = _route_direction(delta, players) * speed
		if not velocity.is_zero_approx():
			facing = velocity.normalized()
	move_and_slide()
	_animate(get_position_delta().length())

func _route_direction(delta: float, players: Array) -> Vector2:
	navigation.update_player_exclusions(players)
	if navigation.clear_path(position, destination):
		replan_left = 0.0
		return position.direction_to(destination)
	replan_left -= delta
	if replan_left <= 0.0 or route_door_open != navigation.door.is_open:
		route = navigation.find_path(position, destination)
		route_door_open = navigation.door.is_open
		replan_left = 0.30
	for i in range(route.size() - 1, -1, -1):
		var point := route[i]
		if position.distance_to(point) > 4.0 and navigation.clear_path(position, point):
			route = route.slice(i)
			return position.direction_to(point)
	# If the forward path is blocked, wait for the next replan or for the door to open.
	return Vector2.ZERO

func _step_attack(delta: float, players: Array) -> void:
	attack_left -= delta
	match state:
		State.WINDUP:
			if attack_left <= 0.0:
				state = State.SWING
				attack_left = attack_active
				attack_swung.emit(position)
		State.SWING:
			velocity = facing * lunge_speed
			move_and_slide()
			if not landed:
				_try_hit(players)
			if attack_left <= 0.0:
				state = State.RECOVERY
				velocity = Vector2.ZERO
				attack_left = attack_recovery
		State.RECOVERY:
			if attack_left <= 0.0:
				state = State.IDLE
	queue_redraw()

func _try_hit(players: Array) -> void:
	var victim: CharacterBody2D
	for actor in players:
		if not is_instance_valid(actor) or actor.get_node("Combat").health <= 0:
			continue
		var offset: Vector2 = actor.position - position
		if offset.length() <= attack_range and facing.dot(offset.normalized()) >= 0.50 and _line_clear(actor):
			if victim == null or offset.length_squared() < position.distance_squared_to(victim.position):
				victim = actor
	if victim == null:
		return
	var combat = victim.get_node("Combat")
	combat.health = maxi(0, combat.health - attack_damage)
	landed = true
	damaged_player.emit(victim)

func accept_snapshot(at: Vector2, hp: int, pose: int, direction: Vector2) -> void:
	replica_target = at
	if position.distance_to(at) > 70.0:
		position = at
		reset_physics_interpolation()
	health = hp
	state = pose as State
	facing = direction
	_update_collision()
	queue_redraw()

func follow_snapshot(delta: float) -> void:
	var previous := position
	position = position.lerp(replica_target, 1.0 - exp(-27.0 * delta))
	_animate(position.distance_to(previous))

func _animate(distance: float) -> void:
	stride = fmod(stride + distance * 0.28, TAU) if distance > 0.05 else 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		queue_redraw()

func _draw() -> void:
	_draw_warning_arc()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 13, Color(0.025, 0.021, 0.019, 0.65))
	draw_set_transform(Vector2.ZERO)
	if state == State.DEAD:
		draw_polygon(PackedVector2Array([Vector2(-16,-5), Vector2(-4,-10), Vector2(16,-5), Vector2(17,2), Vector2(-13,5)]), PackedColorArray([Color("573331")]))
		return
	var windup := state == State.WINDUP
	var swinging := state == State.SWING
	var recovering := state == State.RECOVERY
	var lean := facing.x * (-4.0 if windup else (8.0 if swinging else 2.0))
	var drop := 5.0 if recovering else 0.0
	var shoulder := Vector2(lean, -34 + drop)
	var head := Vector2(lean, -43 + drop)
	var cloth := Color("c1886e") if hit_flash > 0.0 else Color("626749")
	var skin := Color("c2aa81") if hit_flash <= 0.0 else Color("ffcf9c")
	var step_offset := sin(stride) * 4.0
	for side in [-1, 1]:
		var hip := Vector2(side * 4, -15)
		var foot := Vector2(side * (6 + step_offset * facing.x), -2 + side * step_offset * facing.y)
		draw_line(hip, foot, Color("2c3028"), 5)
		draw_line(foot, foot + Vector2(3, 0), Color("25251e"), 3)
	draw_colored_polygon(PackedVector2Array([shoulder + Vector2(-8,0), shoulder + Vector2(8,1),
		Vector2(6,-15), Vector2(-7,-14)]), cloth)
	for side in [-1, 1]:
		var arm := shoulder + Vector2(side * 8, 2)
		var hand := arm + Vector2(side * 2, 15)
		if windup:
			hand = arm - facing * 7 + Vector2(0,-9)
		elif swinging:
			hand = arm + facing * 12 + Vector2(0,8)
		draw_line(arm, hand, cloth.darkened(0.23), 4)
		draw_rect(Rect2(hand - Vector2(2,2), Vector2(4,4)), skin)
	draw_colored_polygon(PackedVector2Array([head + Vector2(-5,-4), head + Vector2(3,-6),
		head + Vector2(6,-2), head + Vector2(5,5), head + Vector2(-3,6), head + Vector2(-6,2)]), skin)
	draw_line(head + Vector2(-4,-2), head + Vector2(4,-3), Color("544537"), 2)

func _draw_warning_arc() -> void:
	warning_arc.visible = state == State.WINDUP or state == State.SWING
	if not warning_arc.visible:
		return
	warning_arc.default_color = Color("e6ad76d9") if state == State.WINDUP else Color("ba6047d9")
	var angle := Vector2(facing.x, facing.y / 0.62).angle()
	var points := PackedVector2Array()
	for i in 12:
		var ray := Vector2.from_angle(angle + lerpf(-0.88, 0.88, float(i) / 11))
		points.append(ray * Vector2(attack_range, attack_range * 0.62))
	warning_arc.points = points

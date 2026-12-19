extends CharacterBody2D

enum State { IDLE, INVESTIGATE, CHASE, WINDUP, SWING, RECOVERY, DEAD }

signal damaged_player(actor: CharacterBody2D, amount: int)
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
@export var show_attack_indicator := true

const HIT_FLASH_TIME := 0.22
const ATTACK_HALF_ANGLE := PI / 3.0
const DIRECTIONS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const WALK_CYCLE_DISTANCE := 49.0
const AIM_MARGIN := 2
const BODY_HEIGHT := Vector2(0, -30)
var floor_id := 0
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
var walking := false
var visual_age := 0.0
var death_age := 0.0
var replica_phase := -1.0
var aim_masks: Dictionary[Texture2D, BitMap] = {}
var navigation
var route := PackedVector2Array()
var replan_left := 0.0
var route_doors := ""
var replica_target := Vector2.ZERO
var warning_arc: Line2D
@onready var body: AnimatedSprite2D = $Body

func _ready() -> void:
	add_to_group("creatures")
	var shape := CollisionShape2D.new()
	shape.shape = Ground.footprint(Ground.FEET_RADIUS)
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
	walking = false
	visual_age = 0.0
	death_age = 0.0
	replica_phase = -1.0
	route.clear()
	replan_left = 0.0
	_update_collision()
	reset_physics_interpolation()
	_update_pose()

func _update_collision() -> void:
	collision_layer = 2 if health > 0 else 0
	collision_mask = 1 | Ground.ENEMY_BARRIER if health > 0 else 0

func contains_cursor(cursor: Vector2) -> bool:
	if health <= 0:
		return false
	var sprite: AtlasTexture = body.sprite_frames.get_frame_texture(body.animation, body.frame)
	var point := Vector2i((body.to_local(cursor) - body.offset + sprite.region.size * 0.5).floor())
	var cell := Rect2i(Vector2i.ZERO, Vector2i(sprite.region.size))
	if not cell.has_point(point):
		return false
	if not aim_masks.has(sprite.atlas):
		var mask := BitMap.new()
		mask.create_from_image_alpha(sprite.atlas.get_image(), 0.5)
		aim_masks[sprite.atlas] = mask
	var mask: BitMap = aim_masks[sprite.atlas]
	var region_origin := Vector2i(sprite.region.position)
	for y in range(-AIM_MARGIN, AIM_MARGIN + 1):
		for x in range(-AIM_MARGIN, AIM_MARGIN + 1):
			var probe := point + Vector2i(x, y)
			if cell.has_point(probe) and mask.get_bitv(region_origin + probe):
				return true
	return false

func hurt(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(0, health - amount)
	stagger_left = hit_stagger
	if health == 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		death_age = 0.0
		_update_collision()
	_update_pose()

func show_hit() -> void:
	hit_flash = HIT_FLASH_TIME
	_update_pose()

func hear(source: Vector2, source_floor := 0) -> void:
	if floor_id == source_floor and health > 0 and Ground.within(position, source, hearing_range, false):
		destination = source
		memory = memory_seconds
		if state < State.WINDUP:
			state = State.INVESTIGATE

func _line_clear(actor: CharacterBody2D) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position, actor.global_position, 1, [actor.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func can_see(actor: CharacterBody2D) -> bool:
	return actor.floor_id == floor_id and actor.get_node("Combat").is_active() \
			and Ground.within(position, actor.position, detection_range) and _line_clear(actor)

func step(delta: float, players: Array) -> void:
	if state == State.DEAD:
		death_age += delta
		return
	stagger_left = maxf(0.0, stagger_left - delta)
	if state >= State.WINDUP:
		_step_attack(delta, players)
		return

	var target: CharacterBody2D
	for actor in players:
		if is_instance_valid(actor) and can_see(actor):
			if target == null or Ground.distance(position, actor.position) < Ground.distance(position, target.position):
				target = actor
	if target != null:
		destination = target.position
		memory = memory_seconds
		state = State.CHASE
		if stagger_left <= 0.0 and Ground.within(position, destination, attack_range):
			state = State.WINDUP
			facing = position.direction_to(destination)
			attack_left = attack_windup
			landed = false
			velocity = Vector2.ZERO
			attack_prepared.emit(position)
			walking = false
			_update_pose()
			return
	else:
		memory = maxf(0.0, memory - delta)
		state = State.INVESTIGATE if memory > 0.0 else State.IDLE

	if state == State.IDLE or stagger_left > 0.0 or Ground.distance(position, destination) < 5.0:
		velocity = Vector2.ZERO
	else:
		velocity = Ground.along(_route_direction(delta, players), speed)
		if not velocity.is_zero_approx():
			facing = velocity.normalized()
	var travel := Ground.move(self, delta)
	_track_stride(Ground.unproject(travel).length())

func _route_direction(delta: float, players: Array) -> Vector2:
	navigation.update_player_exclusions(players)
	if navigation.clear_path(position, destination):
		replan_left = 0.0
		return position.direction_to(destination)
	replan_left -= delta
	var door_state: String = navigation.door_state()
	if replan_left <= 0.0 or route_doors != door_state:
		route = navigation.find_path(position, destination)
		route_doors = door_state
		replan_left = 0.30
	for i in range(route.size() - 1, -1, -1):
		var point := route[i]
		if Ground.distance(position, point) > 4.0 and navigation.clear_path(position, point):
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
			velocity = Ground.along(facing, lunge_speed)
			Ground.move(self, delta)
			if not landed:
				_try_hit(players)
			if attack_left <= 0.0:
				state = State.RECOVERY
				velocity = Vector2.ZERO
				attack_left = attack_recovery
		State.RECOVERY:
			if attack_left <= 0.0:
				state = State.IDLE
	_update_pose()

func _try_hit(players: Array) -> void:
	var victim: CharacterBody2D
	var forward := Ground.unproject(facing).normalized()
	var nearest := INF
	for actor in players:
		if not is_instance_valid(actor) or actor.floor_id != floor_id or not actor.get_node("Combat").is_active():
			continue
		var offset := Ground.unproject(actor.position - position)
		var distance := offset.length()
		if not Ground.in_range(distance, attack_range) or distance >= nearest:
			continue
		var angle := absf(forward.angle_to(offset))
		if Ground.in_range(angle, ATTACK_HALF_ANGLE) and _line_clear(actor):
			victim = actor
			nearest = distance
	if victim == null:
		return
	landed = true
	damaged_player.emit(victim, attack_damage)

func accept_snapshot(at: Vector2, hp: int, pose: int, direction: Vector2, phase: float) -> void:
	replica_target = at
	if Ground.distance(position, at) > 70.0:
		position = at
		reset_physics_interpolation()
	health = hp
	state = pose as State
	facing = direction
	replica_phase = phase
	_update_collision()

func follow_snapshot(delta: float) -> void:
	var previous := position
	position = position.lerp(replica_target, 1.0 - exp(-27.0 * delta))
	_track_stride(Ground.distance(position, previous))

func _track_stride(distance: float) -> void:
	walking = distance > 0.05 and (state == State.CHASE or state == State.INVESTIGATE)
	if walking:
		stride = fposmod(stride + distance / WALK_CYCLE_DISTANCE, 1.0)

func visual_phase() -> float:
	match state:
		State.WINDUP:
			return 1.0 - attack_left / attack_windup
		State.SWING:
			return 1.0 - attack_left / attack_active
		State.RECOVERY:
			return 1.0 - attack_left / attack_recovery
		State.DEAD:
			return death_age
	return 0.0

func set_attack_indicator_visible(enabled: bool) -> void:
	show_attack_indicator = enabled
	_update_warning_arc()

func _process(delta: float) -> void:
	hit_flash = maxf(0.0, hit_flash - delta)
	visual_age += delta
	_update_pose()

func _update_pose() -> void:
	var clip := "idle"
	var phase := 0.0
	var timed := false
	if state >= State.WINDUP:
		phase = replica_phase if replica_phase >= 0.0 else visual_phase()
	match state:
		State.WINDUP:
			clip = "windup"
		State.SWING:
			clip = "swing"
		State.RECOVERY:
			clip = "recovery"
		State.DEAD:
			clip = "death"
			timed = true
		_:
			if hit_flash > 0.0:
				clip = "hurt"
				phase = HIT_FLASH_TIME - hit_flash
				timed = true
			elif walking:
				clip = "walk"
				phase = stride
			else:
				timed = true
				phase = visual_age
	var sector := posmod(roundi(facing.angle() / (PI / 4.0)), DIRECTIONS.size())
	var animation := StringName(clip + "_" + DIRECTIONS[sector])
	var frames := body.sprite_frames.get_frame_count(animation)
	var frame := phase * body.sprite_frames.get_animation_speed(animation) if timed else phase * frames
	if clip == "idle":
		frame = fposmod(frame, frames)
	if body.animation != animation:
		body.animation = animation
	body.frame = clampi(floori(frame), 0, frames - 1)
	body.modulate = Color.WHITE.lerp(Color(1.0, 0.72, 0.63), hit_flash / HIT_FLASH_TIME)
	_update_warning_arc()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 13, Color(0.025, 0.021, 0.019, 0.65))
	draw_set_transform(Vector2.ZERO)

func _update_warning_arc() -> void:
	warning_arc.visible = show_attack_indicator and (state == State.WINDUP or state == State.SWING)
	if not warning_arc.visible:
		return
	warning_arc.default_color = Color("e6ad76d9") if state == State.WINDUP else Color("ba6047d9")
	var angle := Ground.unproject(facing).angle()
	var points := PackedVector2Array()
	for i in range(-6, 7):
		var ray := Vector2.from_angle(angle + ATTACK_HALF_ANGLE * i / 6.0)
		points.append(Ground.project(ray * attack_range))
	warning_arc.points = points

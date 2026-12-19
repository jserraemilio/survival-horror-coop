class_name SurvivorAnimation
extends AnimatedSprite2D

signal action_started(action: Action)

enum Action { NONE, INTERACT, PICKUP, SHOOT, HURT, DEATH }

const HEADINGS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const SECTOR := TAU / 8.0
const TURN_MARGIN := 0.045
const WALK_CYCLE := 66.0
const AIM_WALK_CYCLE := 53.0

var heading := -1
var stride := 0.0
var action := Action.NONE
var action_heading := 0
var action_armed := false
var elapsed := 0.0
var moving := false
var reload_progress := -1.0
var recovery_interrupted := false

func reset_pose() -> void:
	heading = -1
	stride = 0.0
	action = Action.NONE
	elapsed = 0.0
	moving = false
	reload_progress = -1.0
	recovery_interrupted = false
	stop()

func _process(delta: float) -> void:
	if action != Action.NONE:
		elapsed += delta

func start_action(kind: Action, facing: Vector2, armed: bool) -> void:
	# An accepted shot can follow a flinch. A hit can interrupt its recovery.
	if action == Action.DEATH or (action >= Action.SHOOT and kind < action and kind != Action.SHOOT):
		return
	if reload_progress >= 0.0 and kind <= Action.PICKUP:
		return
	action = kind
	action_heading = _sector(facing)
	action_armed = armed
	elapsed = 0.0
	if kind >= Action.SHOOT or reload_progress < 0.0:
		_show_action_frame()
	action_started.emit(kind)

func update_pose(travel: Vector2, facing: Vector2, armed: bool, aiming: bool,
		progress: float, alive: bool) -> void:
	var distance := Ground.unproject(travel).length()
	moving = distance > 0.05
	reload_progress = progress
	if not alive and action != Action.DEATH:
		start_action(Action.DEATH, facing, armed)
	if action >= Action.SHOOT and _show_action_frame():
		return

	var pose_direction := travel if moving and not aiming and progress < 0.0 else facing
	if heading < 0 or absf(wrapf(pose_direction.angle() - heading * SECTOR, -PI, PI)) > SECTOR / 2.0 + TURN_MARGIN:
		heading = _sector(pose_direction)
	if progress >= 0.0 and armed:
		# The combat timer is authoritative, including when a reaction covers part of it.
		var reload_animation := _variant("reload_walk" if moving else "reload", heading)
		var frames := sprite_frames.get_frame_count(reload_animation)
		_show_frame(reload_animation, mini(floori(progress * frames), frames - 1))
		if action == Action.INTERACT or action == Action.PICKUP:
			action = Action.NONE
		return
	if action != Action.NONE and _show_action_frame():
		return

	var stance := "aim" if aiming else ("armed_idle" if armed else "idle")
	if moving:
		stance = "aim_walk" if aiming else ("armed_walk" if armed else "walk")
	var pose := _variant(stance, heading)
	if moving:
		var cycle := AIM_WALK_CYCLE if aiming else WALK_CYCLE
		stride = fposmod(stride + distance / cycle, 1.0)
		_show_frame(pose, int(stride * sprite_frames.get_frame_count(pose)))
	else:
		stride = 0.0
		if animation != pose or not is_playing():
			play(pose)

func show_survival_pose(state: PlayerCombat.Life, age: float, from_down: bool,
		aid: float, facing: Vector2, moving_now: bool) -> bool:
	var sector := _sector(facing)
	if state == PlayerCombat.Life.DEAD and not from_down:
		return false
	if state != PlayerCombat.Life.ACTIVE:
		recovery_interrupted = false
		action = Action.NONE
		reload_progress = -1.0
		var falling := state == PlayerCombat.Life.DEAD
		var pose := _variant("down_death" if falling else "down", sector)
		var frames := sprite_frames.get_frame_count(pose)
		_show_frame(pose, mini(floori(age * sprite_frames.get_animation_speed(pose)), frames - 1))
		return true
	if aid >= 0.0:
		action = Action.NONE
		reload_progress = -1.0
		var pose := _variant("aid", sector)
		var frames := sprite_frames.get_frame_count(pose)
		# Enter the kneel quickly, then work close to the companion.
		var sample := remap(aid, 0.0, 0.16, 0.0, 4.0) if aid < 0.16 else remap(aid, 0.16, 1.0, 4.0, float(frames))
		_show_frame(pose, clampi(floori(sample), 0, frames - 1))
		return true
	if from_down:
		recovery_interrupted = recovery_interrupted or moving_now or action >= Action.SHOOT or reload_progress >= 0.0
		if not recovery_interrupted:
			var pose := _variant("down", sector)
			var frame := sprite_frames.get_frame_count(pose) - 1 - floori(age * 14.0)
			if frame >= 0:
				_show_frame(pose, frame)
				return true
	return false

func muzzle(facing: Vector2) -> Vector2:
	var clip := _variant("shoot_walk" if moving else "shoot", _sector(facing))
	var points: Dictionary = sprite_frames.get_meta("muzzle", {})
	return points.get(clip, Vector2(0, -41) + facing * 12.0)

func _show_action_frame() -> bool:
	var stance := ""
	match action:
		Action.INTERACT: stance = "interact"
		Action.PICKUP: stance = "pickup"
		Action.SHOOT: stance = "shoot_walk" if moving else "shoot"
		Action.HURT: stance = "hurt"
		Action.DEATH: stance = "death"
	if action_armed and action != Action.SHOOT:
		stance = "armed_" + stance
	var pose := _variant(stance, action_heading)
	var frames := sprite_frames.get_frame_count(pose)
	var at := floori(elapsed * sprite_frames.get_animation_speed(pose))
	if at >= frames and action != Action.DEATH:
		action = Action.NONE
		return false
	_show_frame(pose, mini(at, frames - 1))
	return true

func _show_frame(pose: StringName, at: int) -> void:
	if animation != pose:
		animation = pose
	if is_playing():
		pause()
	frame = at

func _sector(direction: Vector2) -> int:
	return posmod(roundi(direction.angle() / SECTOR), HEADINGS.size())

func _variant(stance: String, sector: int) -> StringName:
	return StringName("%s_%s" % [stance, HEADINGS[sector]])

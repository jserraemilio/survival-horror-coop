extends RefCounted
## Visión en planta desde los pies del observador. Los vanos abiertos dejan huecos
## entre los segmentos de pared. No se consultan cuerpos ni se cambia su estado.
const RAY_LENGTH := 1600.0
const ANGLE_MARGIN := 0.00015

var eye := Vector2.INF
var outline := PackedVector2Array()
var walls: Array[PackedVector2Array] = []
var doors: Array[Dictionary] = []
var edges: Array[PackedVector2Array] = []
var closed: Array[bool] = []


func segment(a: Vector2, b: Vector2, door: StaticBody2D = null) -> void:
	var edge := PackedVector2Array([a, b])
	if door:
		doors.append({"edge": edge, "door": door})
	else:
		walls.append(edge)


func update(at: Vector2) -> bool:
	var changed := closed.size() != doors.size() or not eye.is_finite() or eye.distance_squared_to(at) > 0.04
	for i in doors.size():
		if i >= closed.size() or closed[i] == doors[i].door.is_open:
			changed = true
	if not changed:
		return false

	eye = at
	closed.clear()
	edges.assign(walls)
	for entry in doors:
		var blocked: bool = not entry.door.is_open
		closed.append(blocked)
		if blocked:
			edges.append(entry.edge)

	var angles := PackedFloat32Array()
	for i in range(-4, 4):
		angles.append(float(i) * TAU / 8.0)
	for edge in edges:
		for endpoint in edge:
			var angle := (endpoint - eye).angle()
			for offset in [-ANGLE_MARGIN, 0.0, ANGLE_MARGIN]:
				angles.append(wrapf(angle + offset, -PI, PI))
	angles.sort()

	outline.clear()
	for angle in angles:
		var end := eye + Vector2.from_angle(angle) * RAY_LENGTH
		for edge in edges:
			var hit: Variant = Geometry2D.segment_intersects_segment(eye, end, edge[0], edge[1])
			if hit != null:
				end = hit
		if outline.is_empty() or outline[-1].distance_squared_to(end) > 0.0001:
			outline.append(end)
	return true


func sees(at: Vector2) -> bool:
	if not eye.is_finite():
		return false
	if at.distance_squared_to(eye) < 0.01:
		return true
	for edge in edges:
		var hit: Variant = Geometry2D.segment_intersects_segment(eye, at, edge[0], edge[1])
		if hit != null and at.distance_squared_to(hit) > 0.01:
			return false
	return true


func sees_wall(a: Vector2, b: Vector2) -> bool:
	for i in range(1, 8):
		var point := a.lerp(b, float(i) / 8.0)
		if sees(point.move_toward(eye, 0.18)):
			return true
	return false

extends RefCounted

const CATALOG := preload("res://game/inventory/item_catalog.gd")

var dimensions: Vector2i
var entries: Array[Dictionary] = []
var equipped := 0
var revision := 0
var next_id := 1

func _init(size := Vector2i(6, 4)) -> void:
	dimensions = size

func item(id: int) -> Dictionary:
	for entry in entries:
		if entry.id == id:
			return entry
	return {}

func area(entry: Dictionary) -> Rect2i:
	return Rect2i(entry.cell, CATALOG.get_item(entry.kind).footprint(entry.rotated))

func at(cell: Vector2i, ignore := 0) -> Dictionary:
	for entry in entries:
		if entry.id != ignore and area(entry).has_point(cell):
			return entry
	return {}

func occupied_cells() -> int:
	var total := 0
	for entry in entries:
		total += area(entry).get_area()
	return total

func count(kind: String) -> int:
	var total := 0
	for entry in entries:
		if entry.kind == kind:
			total += entry.count
	return total

func fits(definition: ItemDefinition, cell: Vector2i, rotated: bool, ignore := 0) -> bool:
	if rotated and not definition.rotatable:
		return false
	var extent := definition.footprint(rotated)
	if cell.x < 0 or cell.y < 0 or cell.x > dimensions.x - extent.x or cell.y > dimensions.y - extent.y:
		return false
	var footprint := Rect2i(cell, extent)
	for entry in entries:
		if entry.id != ignore and footprint.intersects(area(entry)):
			return false
	return true

func _free_space(definition: ItemDefinition) -> Dictionary:
	for y in dimensions.y:
		for x in dimensions.x:
			var cell := Vector2i(x, y)
			if fits(definition, cell, false):
				return {"cell": cell, "rotated": false}
			if definition.rotatable and definition.width != definition.height and fits(definition, cell, true):
				return {"cell": cell, "rotated": true}
	return {}

func _new_entry(kind: String, amount: int, placement: Dictionary, state: Dictionary) -> void:
	entries.append({"id": next_id, "kind": kind, "count": amount,
		"cell": placement.cell, "rotated": placement.rotated, "state": state.duplicate(true)})
	next_id += 1

func add(kind: String, amount: int, state := {}) -> int:
	var definition := CATALOG.get_item(kind)
	if definition == null or amount <= 0:
		return 0
	var left := amount
	for entry in entries:
		if compatible(entry, kind, state):
			var moved := mini(left, definition.stack_limit - int(entry.count))
			entry.count += moved
			left -= moved
			if left == 0:
				break
	while left > 0:
		var placement := _free_space(definition)
		if placement.is_empty():
			break
		var moved := mini(left, definition.stack_limit)
		_new_entry(kind, moved, placement, state)
		left -= moved
	if left != amount:
		revision += 1
	return amount - left

func compatible(entry: Dictionary, kind: String, state: Dictionary) -> bool:
	return entry.kind == kind and entry.state == state and CATALOG.get_item(kind).stack_limit > 1

func can_merge(source: Dictionary, target: Dictionary) -> bool:
	return not target.is_empty() and source.id != target.id and compatible(target, source.kind, source.state) \
		and target.count < CATALOG.get_item(source.kind).stack_limit

func place(id: int, cell: Vector2i, rotated: bool) -> bool:
	var entry := item(id)
	if entry.is_empty() or not fits(CATALOG.get_item(entry.kind), cell, rotated, id):
		return false
	if entry.cell == cell and entry.rotated == rotated:
		return false
	entry.cell = cell
	entry.rotated = rotated
	revision += 1
	return true

func merge(source_id: int, target_id: int) -> bool:
	var source := item(source_id)
	var target := item(target_id)
	if source.is_empty() or not can_merge(source, target):
		return false
	var moved := mini(int(source.count), CATALOG.get_item(source.kind).stack_limit - int(target.count))
	target.count += moved
	remove(source_id, moved)
	return true

func split(id: int, amount: int) -> bool:
	var source := item(id)
	if source.is_empty() or amount < 1 or amount >= source.count:
		return false
	var placement := _free_space(CATALOG.get_item(source.kind))
	if placement.is_empty():
		return false
	source.count -= amount
	_new_entry(source.kind, amount, placement, source.state)
	revision += 1
	return true

func remove(id: int, amount: int) -> int:
	var entry := item(id)
	if entry.is_empty() or amount <= 0:
		return 0
	var taken := mini(int(entry.count), amount)
	entry.count -= taken
	if entry.count == 0:
		entries.erase(entry)
		if equipped == id:
			equipped = 0
	revision += 1
	return taken

func consume(kind: String, amount: int) -> int:
	if amount <= 0:
		return 0
	var left := amount
	for entry in entries.duplicate():
		if entry.kind == kind:
			left -= remove(entry.id, left)
			if left == 0:
				break
	return amount - left

func equip(id: int) -> bool:
	var entry := item(id)
	if entry.is_empty() or CATALOG.get_item(entry.kind).category != "weapon" or id == equipped:
		return false
	equipped = id
	revision += 1
	return true

func magazine() -> int:
	var entry := item(equipped)
	return int(entry.get("state", {}).get("rounds", 0))

func set_magazine(rounds: int) -> void:
	var entry := item(equipped)
	if not entry.is_empty() and magazine() != rounds:
		entry.state.rounds = rounds
		revision += 1

func snapshot() -> Array:
	return [dimensions, entries.duplicate(true), equipped, next_id, revision]

func restore(data: Array) -> void:
	dimensions = data[0]
	entries.assign(data[1].duplicate(true))
	equipped = data[2]
	next_id = data[3]
	revision = data[4]

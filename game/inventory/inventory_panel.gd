extends Control

signal operation(verb: String, id: int, cell: Vector2i, rotated: bool, value: int)

const CATALOG := preload("res://game/inventory/item_catalog.gd")
const PANEL_SIZE := Vector2(606, 322)
const GRID_OFFSET := Vector2(22, 68)
const INK := Color("ddd4c3")
const MUTED := Color("a99f8d")
const AMBER := Color("e3c88e")
const ACTIONS := {"use": "Utilizar", "equip": "Equipar", "examine": "Examinar",
	"split": "Dividir pila", "drop": "Soltar"}

var combat: Node
var options: CanvasLayer
var available := true
var selected := 0
var held := 0
var rotated := false
var grab := Vector2i.ZERO
var press_at := Vector2.ZERO
var drag_at := Vector2.ZERO
var dragging := false
var inspected := false
var context: PanelContainer
var context_box: VBoxContainer
var title_label: Label
var details: Label
var action_list: Label
var hint_label: Label
var notice_label: Label
var close_button: Button
var notice := ""
var seen_revision := -1
var seen_health := -1
var blocked_until := -1
var controls_hint := ""
var panel_at := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Theme.new()
	theme.default_font_size = 13
	controls_hint = "%s  Cerrar  ·  %s  Girar al arrastrar  ·  Clic derecho  Acciones" % [
		_binding_label("inventory"), _binding_label("reload")]
	title_label = _label(Vector2(368, 69), Vector2(208, 25), 18, AMBER)
	details = _label(Vector2(368, 105), Vector2(209, 94), 13, INK)
	action_list = _label(Vector2(368, 222), Vector2(205, 43), 12, MUTED)
	notice_label = _label(Vector2(22, 265), Vector2(560, 24), 13, AMBER)
	hint_label = _label(Vector2(22, 294), Vector2(560, 20), 11, MUTED)
	close_button = Button.new()
	close_button.text = "Cerrar"
	close_button.pressed.connect(toggle)
	add_child(close_button)
	context = PanelContainer.new()
	var background := StyleBoxFlat.new()
	background.bg_color = Color("25211d")
	background.border_color = Color("847253")
	background.set_border_width_all(1)
	background.content_margin_left = 7
	background.content_margin_right = 7
	background.content_margin_top = 7
	background.content_margin_bottom = 7
	context.add_theme_stylebox_override("panel", background)
	add_child(context)
	context_box = VBoxContainer.new()
	context.add_child(context_box)
	context.hide()
	resized.connect(_layout)
	_layout()
	hide()

func _binding_label(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
			return OS.get_keycode_string(code)
	return "—"

func _label(at: Vector2, dimensions: Vector2, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.set_meta("offset", at)
	label.size = dimensions
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _layout() -> void:
	panel_at = (size - PANEL_SIZE) * 0.5
	for label in [title_label, details, action_list, notice_label, hint_label]:
		label.position = panel_at + label.get_meta("offset")
	close_button.position = panel_at + Vector2(518, 18)
	close_button.size = Vector2(66, 25)
	queue_redraw()

func blocks_game() -> bool:
	return visible or Engine.get_physics_frames() <= blocked_until

func set_available(value: bool) -> void:
	if available == value:
		return
	available = value
	if not available and visible:
		toggle()

func toggle() -> void:
	if not visible and (not available or not combat.is_active() or options.panel.visible):
		return
	blocked_until = Engine.get_physics_frames() + 1
	visible = not visible
	_cancel_drag()
	context.hide()
	if visible:
		notice = ""
		refresh()

func reset_inventory_ui() -> void:
	selected = 0
	inspected = false
	notice = ""
	_cancel_drag()
	if is_instance_valid(context):
		context.hide()
	if visible:
		refresh()

func show_notice(message: String) -> void:
	notice = message
	if visible:
		refresh()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory") and not event.is_echo():
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if held != 0:
			_cancel_drag()
		elif context.visible:
			context.hide()
		else:
			toggle()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reload") and held != 0:
		var entry: Dictionary = combat.inventory.item(held)
		if not entry.is_empty():
			var definition := CATALOG.get_item(entry.kind)
			if definition.rotatable:
				var previous := definition.footprint(rotated)
				grab = Vector2i(grab.y, previous.x - 1 - grab.x) if rotated else Vector2i(previous.y - 1 - grab.y, grab.x)
				rotated = not rotated
				dragging = true
				queue_redraw()
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if not visible:
		return
	if seen_revision != combat.inventory.revision:
		if combat.inventory.item(held).is_empty():
			_cancel_drag()
		context.hide()
	if seen_revision != combat.inventory.revision or seen_health != combat.health:
		refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and held != 0:
		_cancel_drag()
		queue_redraw()

func refresh() -> void:
	var model = combat.inventory
	seen_revision = model.revision
	seen_health = combat.health
	var entry: Dictionary = model.item(selected)
	title_label.text = "Sin selección"
	details.text = "Selecciona un objeto para ver sus detalles."
	action_list.text = ""
	if not entry.is_empty():
		var definition := CATALOG.get_item(entry.kind)
		title_label.text = definition.title
		if definition.category == "document" and not inspected:
			details.text = "Papel doblado. Examínalo para leer su contenido."
		else:
			details.text = definition.description
		if definition.category == "weapon":
			details.text += "\n\nCargador: %d / %d%s" % [entry.state.get("rounds", 0), combat.magazine_size,
				"  ·  Equipada" if selected == model.equipped else ""]
		elif definition.stack_limit > 1:
			details.text += "\n\nPila: %d / %d" % [entry.count, definition.stack_limit]
		elif definition.category == "medicine":
			details.text += "\n\nRecupera hasta %d de vida." % combat.medkit_heal
		var available: PackedStringArray = []
		for action in definition.actions:
			if _available(action, entry):
				available.append(ACTIONS[action])
		action_list.text = "  ·  ".join(available)
	hint_label.text = controls_hint
	notice_label.text = notice
	queue_redraw()

func _cell_size() -> float:
	var grid: Vector2i = combat.inventory.dimensions
	return floorf(minf(48.0, minf(319.0 / grid.x, 192.0 / grid.y)))

func _cell_at(at: Vector2) -> Vector2i:
	return Vector2i(((at - panel_at - GRID_OFFSET) / _cell_size()).floor())

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and held != 0:
		drag_at = event.position
		dragging = dragging or press_at.distance_squared_to(event.position) >= 16.0
		queue_redraw()
	if not event is InputEventMouseButton:
		return
	var model = combat.inventory
	var cell := _cell_at(event.position)
	var entry: Dictionary = model.at(cell)
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		context.hide()
		if not Rect2i(Vector2i.ZERO, model.dimensions).has_point(cell):
			return
		selected = entry.get("id", 0)
		inspected = false
		held = selected
		if held != 0:
			grab = cell - entry.cell
			rotated = entry.rotated
			press_at = event.position
			drag_at = event.position
		notice = ""
		refresh()
	elif event.button_index == MOUSE_BUTTON_LEFT and held != 0:
		var id := held
		var active := dragging
		var new_cell := cell - grab
		var source: Dictionary = model.item(id)
		var merge: bool = not source.is_empty() and model.can_merge(source, entry)
		_cancel_drag()
		if active and not source.is_empty():
			if merge:
				operation.emit("merge", id, Vector2i.ZERO, false, entry.id)
			elif new_cell != source.cell or rotated != source.rotated:
				if model.fits(CATALOG.get_item(source.kind), new_cell, rotated, id):
					operation.emit("place", id, new_cell, rotated, 0)
				else:
					show_notice("El objeto vuelve a su posición.")
		queue_redraw()
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_cancel_drag()
		context.hide()
		if not entry.is_empty():
			selected = entry.id
			inspected = false
			notice = ""
			refresh()
			_open_context(event.position, entry)

func _cancel_drag() -> void:
	held = 0
	dragging = false

func _available(action: String, entry: Dictionary) -> bool:
	match action:
		"split":
			return entry.count > 1
		"equip":
			return entry.id != combat.inventory.equipped
		"use":
			return combat.health > 0 and combat.health < combat.max_health
	return true

func _open_context(at: Vector2, entry: Dictionary) -> void:
	for child in context_box.get_children():
		context_box.remove_child(child)
		child.queue_free()
	var definition := CATALOG.get_item(entry.kind)
	for action in definition.actions:
		if not _available(action, entry):
			continue
		var button := Button.new()
		button.text = ACTIONS[action]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.x = 128
		button.pressed.connect(_choose.bind(action, entry.id))
		context_box.add_child(button)
	context.reset_size()
	var dimensions := context.get_combined_minimum_size()
	context.position = at.clamp(panel_at + Vector2(8, 8), panel_at + PANEL_SIZE - dimensions - Vector2(10, 10))
	context.show()

func _choose(action: String, id: int) -> void:
	context.hide()
	match action:
		"examine":
			inspected = true
			refresh()
		"split":
			var entry: Dictionary = combat.inventory.item(id)
			if entry.is_empty() or entry.count < 2:
				return
			for child in context_box.get_children():
				context_box.remove_child(child)
				child.queue_free()
			var amount := SpinBox.new()
			amount.min_value = 1
			amount.max_value = entry.count - 1
			amount.value = floorf(entry.count / 2.0)
			amount.custom_minimum_size.x = 128
			context_box.add_child(amount)
			var button := Button.new()
			button.text = "Separar cantidad"
			button.pressed.connect(func():
				context.hide()
				operation.emit("split", id, Vector2i.ZERO, false, int(amount.value)))
			context_box.add_child(button)
			context.reset_size()
			context.position = context.position.min(panel_at + PANEL_SIZE - context.get_combined_minimum_size() - Vector2(10, 10))
			context.show()
		_:
			operation.emit(action, id, Vector2i.ZERO, false, 0)

func _draw() -> void:
	if not is_instance_valid(combat):
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.031, 0.028, 0.58))
	var panel := Rect2(panel_at, PANEL_SIZE)
	draw_rect(Rect2(panel.position + Vector2(5, 6), panel.size), Color(0, 0, 0, 0.6))
	draw_rect(panel, Color("191714"))
	draw_rect(panel, Color("7c6b51"), false, 1)
	draw_line(panel_at + Vector2(22, 52), panel_at + Vector2(584, 52), Color("524739"), 1)
	draw_line(panel_at + Vector2(347, 68), panel_at + Vector2(347, 259), Color("524739"), 1)
	var font := get_theme_default_font()
	draw_string(font, panel_at + Vector2(22, 36), "Inventario", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, INK)
	var model = combat.inventory
	var dimensions: Vector2i = model.dimensions
	var capacity := "%d / %d celdas" % [model.occupied_cells(), dimensions.x * dimensions.y]
	draw_string(font, panel_at + Vector2(334, 34), capacity, HORIZONTAL_ALIGNMENT_RIGHT, 155, 12, MUTED)
	var side := _cell_size()
	for y in dimensions.y:
		for x in dimensions.x:
			var rect := Rect2(panel_at + GRID_OFFSET + Vector2(x, y) * side, Vector2.ONE * side)
			draw_rect(rect.grow(-1), Color("28241e"))
			draw_rect(rect.grow(-1), Color("453b2f"), false, 1)
	for entry in model.entries:
		var area: Rect2i = model.area(entry)
		var rect := Rect2(panel_at + GRID_OFFSET + Vector2(area.position) * side, Vector2(area.size) * side).grow(-2)
		_draw_item(entry, rect, entry.rotated, entry.id == held and dragging)
	if held != 0 and dragging:
		var entry: Dictionary = model.item(held)
		if entry.is_empty():
			return
		var mouse_cell := _cell_at(drag_at)
		var target: Dictionary = model.at(mouse_cell)
		var top := mouse_cell - grab
		var definition := CATALOG.get_item(entry.kind)
		var merging: bool = model.can_merge(entry, target)
		var valid: bool = merging or model.fits(definition, top, rotated, held)
		var rect := Rect2(panel_at + GRID_OFFSET + Vector2(top) * side, Vector2(definition.footprint(rotated)) * side).grow(-2)
		if merging:
			var area: Rect2i = model.area(target)
			rect = Rect2(panel_at + GRID_OFFSET + Vector2(area.position) * side, Vector2(area.size) * side).grow(-2)
		var tint := Color("9fac77") if valid else Color("be7065")
		draw_rect(rect, Color(tint, 0.34))
		draw_rect(rect, tint, false, 2)
		if not merging:
			_draw_icon(definition.icon, rect, rotated, Color(1, 1, 1, 0.86))

func _draw_item(entry: Dictionary, rect: Rect2, turned: bool, translucent: bool) -> void:
	var equipped: bool = entry.id == combat.inventory.equipped
	var edge := AMBER if entry.id == selected else Color("70614a")
	var alpha := 0.25 if translucent else 1.0
	draw_rect(rect, Color(0.25, 0.22, 0.17, alpha))
	draw_rect(rect, Color(edge, alpha), false, 1)
	var definition := CATALOG.get_item(entry.kind)
	_draw_icon(definition.icon, rect, turned, Color(1, 1, 1, alpha))
	if definition.stack_limit > 1:
		var font := get_theme_default_font()
		draw_string(font, rect.position + Vector2(2, rect.size.y - 3), str(entry.count),
			HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 6, 12, Color(INK, alpha))
	if equipped:
		draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(32, 13)), Color(0.13, 0.11, 0.08, alpha))
		draw_string(get_theme_default_font(), rect.position + Vector2(5, 13), "EN USO",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(AMBER, alpha))

func _draw_icon(icon: Texture2D, rect: Rect2, turned: bool, tint: Color) -> void:
	var space := rect.size - Vector2(12, 12)
	if turned:
		space = Vector2(space.y, space.x)
	var dimensions := icon.get_size()
	dimensions *= minf(space.x / dimensions.x, space.y / dimensions.y)
	draw_set_transform(rect.get_center(), PI / 2.0 if turned else 0.0)
	draw_texture_rect(icon, Rect2(-dimensions * 0.5, dimensions), false, tint)
	draw_set_transform(Vector2.ZERO)

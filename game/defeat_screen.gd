extends CanvasLayer

signal restart_requested
signal menu_requested

var panel: ColorRect
var description: Label
var restart: Button
var menu: Button


func _ready() -> void:
	layer = 12
	panel = ColorRect.new()
	panel.color = Color(0.021, 0.015, 0.014, 0.79)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 280
	box.add_theme_constant_override("separation", 13)
	center.add_child(box)

	var title := Label.new()
	title.text = "DERROTA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("e6caaa"))
	box.add_child(title)
	description = Label.new()
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 14)
	box.add_child(description)
	restart = Button.new()
	restart.pressed.connect(func(): restart_requested.emit())
	box.add_child(restart)
	menu = Button.new()
	menu.text = "Volver al menú"
	menu.pressed.connect(func(): menu_requested.emit())
	box.add_child(menu)
	panel.hide()


func present(result: EncounterSurvival.Defeat, can_restart: bool) -> void:
	if result == EncounterSurvival.Defeat.NONE:
		panel.hide()
		return
	match result:
		EncounterSurvival.Defeat.SOLO:
			description.text = "Has agotado tu vida."
		EncounterSurvival.Defeat.BOTH_DOWN:
			description.text = "Los dos supervivientes han caído."
		EncounterSurvival.Defeat.RESCUE_EXPIRED:
			description.text = "Se agotó el tiempo de rescate."
	restart.text = "Reiniciar encuentro" if can_restart else "Reinicio a cargo del anfitrión"
	restart.disabled = not can_restart
	if not panel.visible:
		panel.show()
		if can_restart:
			restart.grab_focus()
		else:
			menu.grab_focus()

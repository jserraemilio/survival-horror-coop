extends CanvasLayer

signal restart_requested
signal attack_indicator_toggled(visible: bool)

var panel: PanelContainer
var slider: HSlider
var label: Label
var muted: CheckButton
var attack_indicator: CheckButton
var restart: Button

func _ready() -> void:
	layer = 10
	panel = PanelContainer.new()
	panel.position = Vector2(220, 100)
	panel.custom_minimum_size = Vector2(300, 180)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "OPCIONES"
	box.add_child(title)
	label = Label.new()
	box.add_child(label)
	slider = HSlider.new()
	slider.max_value = 100
	slider.step = 1
	slider.value = AudioServer.get_bus_volume_linear(0) * 100
	slider.value_changed.connect(_change_volume)
	box.add_child(slider)
	muted = CheckButton.new()
	muted.text = "Silenciar"
	muted.button_pressed = AudioServer.is_bus_mute(0)
	muted.toggled.connect(func(value): AudioServer.set_bus_mute(0, value))
	box.add_child(muted)
	attack_indicator = CheckButton.new()
	attack_indicator.text = "Indicador de ataque"
	attack_indicator.toggled.connect(func(value): attack_indicator_toggled.emit(value))
	box.add_child(attack_indicator)
	restart = Button.new()
	restart.name = "RestartEncounter"
	restart.text = "Reiniciar encuentro"
	restart.pressed.connect(func(): restart_requested.emit())
	box.add_child(restart)
	var close := Button.new()
	close.text = "Volver"
	close.pressed.connect(func(): panel.hide())
	box.add_child(close)
	_change_volume(slider.value)
	panel.hide()

func add_toggle(title: String, on_toggled: Callable, pressed := false) -> void:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.set_pressed_no_signal(pressed)
	toggle.toggled.connect(on_toggled)
	var box := restart.get_parent()
	box.add_child(toggle)
	box.move_child(toggle, restart.get_index())

func set_restart_available(available: bool) -> void:
	restart.disabled = not available
	restart.text = "Reiniciar encuentro" if available else "Reinicio a cargo del anfitrión"

func _change_volume(value: float) -> void:
	AudioServer.set_bus_volume_linear(0, value / 100.0)
	label.text = "Volumen  %d %%" % int(value)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		panel.visible = not panel.visible
		get_viewport().set_input_as_handled()

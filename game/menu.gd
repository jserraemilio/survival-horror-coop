extends Control

const HALL := "res://game/mansion/mansion.tscn"
var volume: HSlider
var mute: CheckButton
var status: Label

func _ready() -> void:
	var args := PackedStringArray() if get_tree().has_meta("returned_to_menu") else OS.get_cmdline_user_args()
	for arg in args:
		if arg in ["--host", "--local-host", "--local-client"] or arg.begins_with("--join="):
			get_tree().change_scene_to_file.call_deferred(HALL)
			return
	var bg := ColorRect.new()
	bg.color = Color("101414")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(280, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := Label.new()
	title.text = "SURVIVAL HORROR COOP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var play := Button.new()
	play.text = "Jugar"
	play.pressed.connect(func(): get_tree().change_scene_to_file(HALL))
	box.add_child(play)
	status = Label.new()
	box.add_child(status)
	volume = HSlider.new()
	volume.min_value = 0
	volume.max_value = 100
	volume.step = 1
	volume.value = AudioServer.get_bus_volume_linear(0) * 100
	volume.value_changed.connect(_set_volume)
	box.add_child(volume)
	mute = CheckButton.new()
	mute.text = "Silenciar"
	mute.toggled.connect(func(value): AudioServer.set_bus_mute(0, value))
	box.add_child(mute)
	var quit_button := Button.new()
	quit_button.text = "Salir"
	quit_button.pressed.connect(get_tree().quit)
	box.add_child(quit_button)
	_set_volume(volume.value)

func _set_volume(value: float) -> void:
	AudioServer.set_bus_volume_linear(0, value / 100.0)
	status.text = "Volumen  %d %%" % int(value)

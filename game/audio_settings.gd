extends Node

func _ready() -> void:
	AudioServer.set_bus_volume_linear(0, 0.5)

extends Node

func _ready():
	var screen_size = DisplayServer.screen_get_size()
	DisplayServer.window_set_size(screen_size * 0.8)
	var pos = (screen_size - DisplayServer.window_get_size()) / 2
	DisplayServer.window_set_position(pos)

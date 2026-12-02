extends Node

signal help_requested

var help_open := false

func _ready() -> void:
	# Keep the help shortcuts usable while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_H or (help_open and event.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			help_requested.emit()

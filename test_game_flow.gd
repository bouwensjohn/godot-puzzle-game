extends SceneTree

# Run with: godot --headless --path . --script res://test_game_flow.gd
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _click(button: BaseButton) -> void:
	var pos := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.global_position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event)

func _find_button(parent: Node, text: String) -> BaseButton:
	for button in parent.find_children("*", "BaseButton", true, false):
		if button.text.begins_with(text):
			return button
	return null

func _test_start_menu(manager: Node) -> void:
	# Exercise actual mouse clicks through the overlays, not just callbacks.
	_click(_find_button(manager.menu_layer, "Help & Settings"))
	_check(manager.help_visible, "Start-screen Help click was blocked; hovered control: %s" % root.gui_get_hovered_control())
	if not manager.help_visible:
		return
	await process_frame
	_click(_find_button(manager.help_root, "Close"))
	_check(not paused, "Closing help must leave the start screen usable")

	_click(_find_button(manager.menu_layer, "New Game"))
	await process_frame
	await process_frame
	_check(is_instance_valid(manager.selection_layer), "New Game must open player selection")
	if not is_instance_valid(manager.selection_layer):
		return
	_click(_find_button(manager.selection_layer, "Back"))
	await process_frame
	await process_frame
	_check(is_instance_valid(manager.menu_layer), "Back must return to the start screen")

	_click(_find_button(manager.menu_layer, "Level Select"))
	await process_frame
	await process_frame
	_check(is_instance_valid(manager.selection_layer), "Level Select must open the assignments menu")
	if not is_instance_valid(manager.selection_layer):
		return
	_click(_find_button(manager.selection_layer, "Back"))
	await process_frame
	await process_frame
	_click(_find_button(manager.menu_layer, "Continue"))
	await process_frame
	await process_frame
	_check(is_instance_valid(manager.current_challenge_node), "Continue must start a level")

	manager.show_main_menu()
	await process_frame
	await process_frame
	_click(_find_button(manager.menu_layer, "New Game"))
	await process_frame
	await process_frame
	if not is_instance_valid(manager.selection_layer):
		_check(false, "New Game must still work after returning from a level")
		return
	_click(_find_button(manager.selection_layer, "One Player"))
	await process_frame
	await process_frame
	_check(is_instance_valid(manager.current_challenge_node), "One Player must start a new game")

func _screenshot(filename: String) -> void:
	if "--screenshots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + filename)

func _run() -> void:
	root.size = Vector2i(2000, 1280)
	# Keep test attempts, progression and audio changes out of the player's save.
	var save_manager = root.get_node("SaveManager")
	var test_save := "res://.godot/test_game_flow_save.json"
	save_manager.save_path = test_save
	var audio = root.get_node("AudioManager")
	audio.set_muted(false)
	var manager = load("res://scenes/GameManager.tscn").instantiate()
	root.add_child(manager)
	current_scene = manager
	manager.show_main_menu()
	await process_frame
	await process_frame
	await _screenshot("start_menu.png")
	await _test_start_menu(manager)
	manager.current_challenge_index = 0
	await manager.load_current_challenge()

	await _screenshot("gameplay.png")

	# Hold steering through a scene change, then verify normal control recovers.
	for idx in range(1, manager.challenges.size()):
		var old_forklift = manager.current_challenge_node.forklift
		var before: float = old_forklift.rotation
		_key(KEY_LEFT, true)
		old_forklift.update_move(0.1)
		_check(not is_equal_approx(before, old_forklift.rotation), "Steering must work before a level change")
		manager.jump_to_challenge(idx)
		await process_frame
		await process_frame
		var forklift = manager.current_challenge_node.forklift
		before = forklift.rotation
		forklift.update_move(0.1)
		_check(is_equal_approx(before, forklift.rotation), "Held steering leaked into level %d" % (idx + 1))
		_key(KEY_LEFT, false)
		_key(KEY_RIGHT, true)
		forklift.update_move(0.1)
		_check(not is_equal_approx(before, forklift.rotation), "Fresh steering must work in level %d" % (idx + 1))
		_key(KEY_RIGHT, false)

	var forklift = manager.current_challenge_node.forklift
	_key(KEY_LEFT, true)
	_key(KEY_UP, true)
	_key(KEY_H, true)
	_key(KEY_H, false)
	_check(manager.help_visible and paused, "H must open help and pause the game after level changes")
	var elapsed: float = manager.run_elapsed
	var level_elapsed: float = manager.current_challenge_node.elapsed_time
	var position: Vector2 = forklift.position
	var rotation: float = forklift.rotation
	await create_timer(0.1).timeout
	_check(is_equal_approx(elapsed, manager.run_elapsed), "Run timer must pause during help")
	_check(is_equal_approx(level_elapsed, manager.current_challenge_node.elapsed_time), "Level timer must pause during help")
	_check(position == forklift.position and rotation == forklift.rotation, "Forklift must not move during help")
	await _screenshot("help_settings.png")

	var help_mute: CheckButton
	var close_button: Button
	for button in manager.help_root.find_children("*", "BaseButton", true, false):
		if button is CheckButton:
			help_mute = button
		elif button.text == "Close":
			close_button = button
	_click(help_mute)
	_check(audio.is_muted() and AudioServer.is_bus_mute(0), "Settings mute must mute audio")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	_check(not manager.help_visible and not paused, "Escape must close help and resume")
	_check(not Input.is_action_pressed("ui_left") and not Input.is_action_pressed("ui_up"), "Closing help must clear movement input")
	_key(KEY_H, true)
	_key(KEY_H, false)
	_check(manager.help_visible and paused, "H must open help")
	_check(help_mute.button_pressed, "Settings must retain mute state when reopened")
	_click(help_mute)
	_check(not audio.is_muted() and not AudioServer.is_bus_mute(0), "Settings mute must also unmute audio")
	_key(KEY_H, true)
	_key(KEY_H, false)
	_check(not manager.help_visible and not paused, "H must also close help while paused")
	_key(KEY_H, true)
	_key(KEY_H, false)
	await process_frame
	_click(close_button)
	_check(not manager.help_visible and not paused, "Close button must resume gameplay")
	_key(KEY_LEFT, false)
	_key(KEY_UP, false)

	_key(KEY_RIGHT, true)
	manager.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(not Input.is_action_pressed("ui_right"), "Focus loss must clear steering")
	_key(KEY_RIGHT, false)
	_key(KEY_UP, true)
	root.focus_exited.emit()
	_check(not Input.is_action_pressed("ui_up"), "Window focus loss must clear throttle")
	_key(KEY_UP, false)

	# Also exercise automatic progression and the two-player handoff.
	manager.current_challenge_index = 0
	await manager.load_current_challenge()
	_key(KEY_LEFT, true)
	manager.on_challenge_completed()
	_check(not Input.is_action_pressed("ui_left"), "Completion must clear steering")
	manager.challenge_completed_timer.stop()
	manager._on_completion_timer_timeout()
	await process_frame
	await process_frame
	_check(manager.current_challenge_index == 1, "Completion must advance to the next level")
	manager.mode_two_players = true
	manager.current_player_idx = 0
	_key(KEY_LEFT, false)
	_key(KEY_LEFT, true)
	manager._on_completion_timer_timeout()
	await process_frame
	await process_frame
	await process_frame
	_check(manager.current_player_idx == 1 and not Input.is_action_pressed("ui_left"), "Player handoff must clear steering")
	_key(KEY_LEFT, false)

	paused = false
	manager.queue_free()
	await process_frame
	for player in audio.get_children():
		if player is AudioStreamPlayer:
			player.stop()
	# Let the audio server dispose of playbacks before the test process exits.
	await create_timer(0.1).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	print("Game flow checks: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	quit(0 if failures == 0 else 1)

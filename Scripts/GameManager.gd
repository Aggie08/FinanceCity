extends Node

signal scene_transitioned
signal interact
signal server_status(message: String)

var current_scene = null

func _ready():
	var root = get_tree().root
	current_scene = root.get_child(root.get_child_count() - 1)
	print("=== Starting Game ===")
	
	# Check if running as dedicated server
	if is_server_mode():
		print("Running in server mode")
		# Hide mouse cursor on server
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		Network.host_game()
	else:
		print("Running in client mode")
		Network._setup_discovery_listener()

func is_server_mode() -> bool:
	var args = OS.get_cmdline_args()
	return ("--server" in args) || ("--dedicated" in args) || ("--headless" in args)

func change_scene(path: String):
	call_deferred("_goto_scene", path)

func _goto_scene(path: String):
	current_scene.free()
	var new_scene = ResourceLoader.load(path)
	current_scene = new_scene.instantiate()
	get_tree().root.add_child(current_scene)
	get_tree().current_scene = current_scene
	
	scene_transitioned.emit()

func change_scene_with_transition(path: String):
	# Hide HUD during transition
	UiManager.hide_hud()
	
	# Show loading screen
	UiManager.show_loading_screen()
	
	# Change scene
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	
	# Hide loading, show HUD
	UiManager.hide_loading_screen()
	UiManager.show_hud()
	scene_transitioned.emit()

func join_game(address: String):
	UiManager.hide_hud()
	Network.join_game(address)

func start_game_setup():
	UiManager.show_hud()
	if OS.get_name() == "Android" || OS.get_name() == "iOS":
		UiManager.toggle_controller()

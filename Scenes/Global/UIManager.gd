extends CanvasLayer

@onready var hud: Control = $HUD
@onready var loading_screen: Control = $LoadingScreen
@onready var menu: Control = $Menu
@onready var controller: Control = $Controller

func _ready():
	# Make sure this layer is above game scenes
	layer = 100
	menu.visible = false
	hud.visible = false
	loading_screen.visible = false
	controller.visible = false

func _input(event):
	if event.is_action_pressed("menu"):
		toggle_menu()

func toggle_menu():
	menu.visible = !menu.visible

func show_hud():
	hud.visible = true

func hide_hud():
	hud.visible = false

func show_loading_screen():
	loading_screen.visible = true

func hide_loading_screen():
	loading_screen.visible = false

func toggle_controller():
	controller.visible = !controller.visible

func _on_interact_pressed() -> void:
	GameManager.interact.emit()

func _on_menu_pressed() -> void:
	toggle_menu()


func _on_exit_pressed() -> void:
	get_tree().quit()

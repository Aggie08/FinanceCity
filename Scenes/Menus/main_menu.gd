extends Control

@onready var name_input = $VBoxContainer/HBoxContainer/NameInput
@onready var error_label: Label = $VBoxContainer/ErrorLabel
@onready var server_status: Label = $VBoxContainer/HBoxContainer2/ServerStatus

func _ready() -> void:
	error_label.add_theme_color_override("font_color", Color.RED)
	server_status.add_theme_color_override("font_color", Color.BLUE)
	
	GameManager.server_status.connect(update_status)

func _on_join_pressed() -> void:
	if name_input.text.is_empty():
		display_error("You must input a name")
		return
	Network.player_name = name_input.text
	if !Network.auto_join_first_host():
		display_error("There was an issue connecting")

func update_status(msg: String):
	server_status.text = msg

func display_error(text: String):
	error_label.text=text

func _on_exit_pressed():
	get_tree().quit()

extends Control

@onready var name_input = $VBoxContainer/HBoxContainer/NameInput

func _ready():
	StockMarket._start()


func _on_exit_pressed():
	get_tree().quit()


func _on_button_pressed() -> void:
	print(StockMarket.get_market_summary())

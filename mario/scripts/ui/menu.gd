class_name PauseMenu
extends Control

@onready var continue_button: Button = %ContinueButton
@onready var main_menu_button: Button = %MainMenuButton
var main: Main

func _ready() -> void:
	continue_button.pressed.connect(_on_continue_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	visibility_changed.connect(_on_visibility_changed)


func _on_visibility_changed() -> void:
	if visible:
		continue_button.grab_focus()


func _on_continue_pressed() -> void:
	main.toggle_pause()


func _on_main_menu_pressed() -> void:
	main.return_to_main_menu()
	

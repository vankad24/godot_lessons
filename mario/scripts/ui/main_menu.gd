class_name MainMenu
extends Control

@onready var start_button: Button = %StartGameButton
@onready var quit_button: Button = %MainMenuQuitButton
var main: Main


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	visibility_changed.connect(_on_visibility_changed)
	if visible:
		start_button.grab_focus.call_deferred()


func _on_visibility_changed() -> void:
	if visible:
		start_button.grab_focus()


func _on_start_pressed() -> void:
	main.start_game()


func _on_quit_pressed() -> void:
	main.quit()

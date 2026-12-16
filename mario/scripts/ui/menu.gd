class_name PauseMenu
extends Control

@onready var continue_button: Button = %ContinueButton
@onready var quit_button: Button = %QuitButton
var main: Main

func _ready() -> void:
	continue_button.pressed.connect(_on_continue_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	visibility_changed.connect(_on_visibility_changed)


func _on_visibility_changed() -> void:
	if visible:
		continue_button.grab_focus()


func _on_continue_pressed() -> void:
	main.toggle_pause()


func _on_quit_pressed() -> void:
	main.quit()
	

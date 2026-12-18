class_name Main
extends Node2D

var current_level: Node2D = null
var levels: Dictionary = {
	"menu": preload("res://scenes/levels/menu.tscn"),
	"training": preload("res://scenes/levels/training.tscn"),
}

@onready var level = $Level
@onready var player = $Player
@onready var menu = $UI/Menu
@onready var main_menu = $UI/MainMenu
@onready var hud = $UI/Hud



func _ready() -> void:	
	hud._set_player(player)
	menu.main = self
	main_menu.main = self
	
	player.died.connect(return_to_main_menu)
	
	_open_main_menu()
	

func start_game() -> void:
	_close_main_menu()
	load_level("training")


func return_to_main_menu() -> void:
	get_tree().paused = false
	menu.visible = false
	_open_main_menu()


func _open_main_menu() -> void:
	main_menu.visible = true
	hud.visible = false
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	load_level("menu")


func _close_main_menu() -> void:
	main_menu.visible = false
	hud.visible = true
	player.visible = true
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	
	
func _process(delta: float) -> void:
	pass


func load_level(name):
	if current_level:
		current_level.queue_free()
	if name in levels:
		current_level = levels[name].instantiate()
		current_level.player = player
		level.add_child(current_level)
		
	
func toggle_pause():
	if main_menu.visible:
		return
	if not menu.visible:
		get_tree().paused = true
		menu.visible = true
	else:
		get_tree().paused = false
		menu.visible = false
	
func quit():
	get_tree().paused = false
	get_tree().quit()

	
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		
	if event.is_action_pressed("toggle_fullscreen") and not event.is_echo():
		toggle_fullscreen()

func toggle_fullscreen() -> void:
	var is_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

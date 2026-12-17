extends Node2D

var camera: Camera2D
var player: Player


func _ready() -> void:
	camera = player.camera
	camera.enabled = false


func _process(delta: float) -> void:
	pass
	
func _physics_process(delta: float) -> void:
	pass

extends Node2D

var camera: Camera2D
var player: CharacterBody2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var screen_size = get_viewport_rect().size
	var camera_pos = camera.global_position
	var half_w = screen_size.x / 2
	var left_edge = camera_pos.x - half_w
	var right_edge = camera_pos.x + half_w

extends Node2D

@export var destination: String = ""
@onready var sprite = $AnimatedSprite2D

var entered = false
var timer: SceneTreeTimer = null

func _ready() -> void:
	sprite.play("idle")
	


func _process(delta: float) -> void:
	if Input.is_action_pressed("action") and entered:
		sprite.play("open")
		if destination:
			timer = get_tree().create_timer(1.5)
			timer.timeout.connect(_teleport)


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		entered = true
	


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		if timer:
			pass
		entered = false
		sprite.play("idle")
		
		
func _teleport():
	GameWorld._load_level(destination)
	timer = null
	

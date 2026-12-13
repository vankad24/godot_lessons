extends Node2D



func _ready() -> void:
	pass


func _process(delta: float) -> void:
	pass


func activate(player: Player):
	player.jump_velocity.modify(&"jump_bonus", 2, StatModifier.Op.MULT, 5)
	queue_free()


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Player:
		activate(body)
		

extends State

func enter():
	actor.sprite.play("idle")
	actor.reset_jumps()
	
func physics_update(delta: float) -> void:
	if Input.is_action_just_pressed("up") and actor.is_on_floor():
		transition.emit(self, "jump")
		return

	var direction = Input.get_axis("left", "right")
	if direction != 0:
		transition.emit(self, "walk")
		return
	else:
		actor.stop_with_sliding()
		
	

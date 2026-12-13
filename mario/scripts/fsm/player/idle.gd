extends State

func enter():
	actor.play_animation("idle")
	actor.reset_jumps()
	
func physics_update(delta: float) -> void:
	if Input.is_action_just_pressed("up"):
		transition.emit(self, "jump")
		return

	var direction = Input.get_axis("left", "right")
	if direction != 0:
		transition.emit(self, "walk")
		return
	else:
		actor.stop_with_sliding()
	
	
	if not actor.is_on_floor():
		transition.emit(self, "fly")
		return
	

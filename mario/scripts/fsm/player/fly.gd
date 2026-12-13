extends State

func enter():
	actor.play_animation("fly")
		
func physics_update(delta: float):
	if Input.is_action_just_pressed("up") and actor.can_jump():
		transition.emit(self, "air_jump")
		return
	
	if actor.velocity.y >= 0:
		transition.emit(self, "fall")
		return
		
	var direction := Input.get_axis("left", "right")
	actor.move_with_lerp(direction)
	
		
func exit():
	pass

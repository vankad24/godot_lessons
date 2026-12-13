extends State

func enter():
	actor.play_animation("fall")

func physics_update(delta: float):
	var direction := Input.get_axis("left", "right")
	actor.move_with_lerp(direction)
	
	if Input.is_action_just_pressed("up") and actor.can_jump():
		transition.emit(self, "air_jump")
		return
	
	if actor.is_on_floor():
		transition.emit(self, "idle")
		actor.land_player.play()
		return
		
	if actor.is_on_wall():
		transition.emit(self, "slide")
		return
	
func exit():
	pass

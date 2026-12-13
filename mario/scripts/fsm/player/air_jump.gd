extends State

func enter():
	actor.air_jump()
	actor.jump_player.play()
	actor.play_animation("air_jump")
	transition.emit(self, "fly")
		
func physics_update(delta: float):
	pass
		
func exit():
	pass

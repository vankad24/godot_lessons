extends State

func enter():
	actor.jump()
	actor.jump_player.play()
	transition.emit(self, "fly")
		
func physics_update(delta: float):
	pass
		
func exit():
	pass

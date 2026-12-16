extends State

func enter():
	if actor.is_on_wall() and not actor.is_on_floor():
		actor.jump_from_wall()
	else:
		actor.jump()
	actor.jump_player.play()
	transition.emit(self, "fly")
		
func physics_update(delta: float):
	pass
		
func exit():
	pass

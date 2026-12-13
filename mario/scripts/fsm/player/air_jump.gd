extends State

func enter():
	actor.air_jump()
	actor.jump_player.play()
	actor.sprite.play("air_jump")
	transition.emit(self, "fly")
		
func physics_update(delta: float):
	pass
		
func exit():
	pass

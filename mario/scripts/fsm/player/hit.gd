extends State

func enter():
	actor.play_animation("hit")
	actor.hit_player.play()
	transition.emit(self, "idle")
	

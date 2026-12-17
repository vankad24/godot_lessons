extends State


func enter() -> void:
	actor.play_animation("die")
	actor.sprite.animation_finished.connect(actor.die, CONNECT_ONE_SHOT)

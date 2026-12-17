extends State

var _timer: float = 0.0
var activated = false

func enter() -> void:
	activated = false
	actor.play_animation("die")
	_timer = 2
	actor.stop_hard()
	#actor.sprite.animation_finished.connect(actor.die, CONNECT_ONE_SHOT)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0 and not activated:
		activated = true
		actor.die()

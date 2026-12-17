extends State

var _timer: float = 0.0


func enter() -> void:
	actor.play_animation("walk")
	_timer = actor.direction_change_interval


func physics_update(delta: float) -> void:
	if actor.player_in_attack:
		transition.emit(self, "attack")
		return
		
	if actor.player_in_detect:
		transition.emit(self, "follow")
		return

	_timer -= delta
	if _timer <= 0.0:
		_timer = actor.direction_change_interval
		actor.direction *= -1
		if randf() < actor.idle_chance:
			transition.emit(self, "idle")
			return

	if actor.is_on_wall():
		actor.direction *= -1

	actor.move(actor.direction)

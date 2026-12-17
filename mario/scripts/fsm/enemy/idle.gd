extends State

var _timer: float = 0.0


func enter() -> void:
	actor.play_animation("idle")
	_timer = randf_range(actor.idle_time_min, actor.idle_time_max)


func physics_update(delta: float) -> void:
	if actor.player_in_attack:
		transition.emit(self, "attack")
		return
	if actor.player_in_detect:
		transition.emit(self, "follow")
		return
		
	actor.stop_with_sliding()

	_timer -= delta
	if _timer <= 0.0:
		transition.emit(self, "walk")
		return

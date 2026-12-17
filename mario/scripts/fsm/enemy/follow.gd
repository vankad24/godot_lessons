extends State


func enter() -> void:
	actor.play_animation("walk")
	actor.speed.modify(&"follow", 2.5, StatModifier.Op.MULT)


func physics_update(delta: float) -> void:
	if not actor.player_in_detect:
		transition.emit(self, "walk")
		return
		
	if actor.player_in_attack:
		transition.emit(self, "attack")
		return

	var dx: float = actor.player.global_position.x - actor.global_position.x
	var move_direction = 1 if dx > 0.0 else -1
	actor.direction = move_direction

	if move_direction != 0:
		actor.move(move_direction)
	else:
		actor.stop_with_sliding()

func exit() -> void:
	actor.speed.remove_modifier(&"follow")

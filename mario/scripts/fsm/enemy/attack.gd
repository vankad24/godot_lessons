extends State

var _cooldown: float = 0.0


func enter() -> void:
	_cooldown = 0.0


func physics_update(delta: float) -> void:
	actor.stop_hard()
	_cooldown -= delta
	if _cooldown <= 0.0 and actor.player_in_attack:
		actor.deal_damage()
		actor.play_animation("attack")
		actor.play_animation("idle")
		_cooldown = actor.attack_cooldown

	if not actor.player_in_attack:
		transition.emit(self, "walk")
		return

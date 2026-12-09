extends BTNode
class_name FleeAction



@export var flee_range: float = 100.0


func tick(agent) -> int:
	if not agent.player:
		return state.FAILURE
	
	var distance = agent.global_position.distance_to(agent.player.global_position)
	if distance > flee_range:
		agent.velocity = Vector2.ZERO
		
		agent.move_and_slide()
		return state.SUCCESS
	
	else:
		var direction = (agent.global_position - agent.player.global_position).normalized()
		agent.velocity = direction * agent.speed
		agent.move_and_slide()
		return state.RUNNING

	return state.FAILURE
	

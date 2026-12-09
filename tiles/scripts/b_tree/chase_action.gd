extends BTNode
class_name ChaseAction

@export var stop_range: float = 30.0


func tick(agent: Node2D) -> int:
	if not agent.player:
		return state.FAILURE
	
	var distance = agent.global_position.distance_to(agent.player.global_position)
	if distance <= stop_range:
		agent.velocity = Vector2.ZERO
		agent.move_and_slide()
		return state.SUCCESS
		
	else:
		var direction = (agent.player.global_position - agent.global_position).normalized()
		agent.velocity = direction * agent.speed
		agent.move_and_slide()
		return state.RUNNING

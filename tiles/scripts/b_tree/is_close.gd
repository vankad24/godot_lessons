extends BTNode
class_name IsClose



@export var detect_range: float = 200.0


func tick(agent) -> int:
	if not agent.player:
		return state.FAILURE
	
	if agent.global_position.distance_to(agent.player.global_position) <= detect_range:
		return state.SUCCESS
	else:
		return state.FAILURE

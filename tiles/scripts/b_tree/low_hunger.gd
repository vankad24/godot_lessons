extends BTNode
class_name LowHunger

func tick(agent) -> int:
	if agent.hunger <= 0.5:
		return state.SUCCESS
	return state.FAILURE
	
	

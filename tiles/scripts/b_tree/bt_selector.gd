extends BTNode
class_name BTSelector


var children: Array[BTNode]


func tick(agent) -> int:
	for child in children:
		var status = child.tick(agent)
		if status != state.FAILURE:
			return status
	return state.FAILURE

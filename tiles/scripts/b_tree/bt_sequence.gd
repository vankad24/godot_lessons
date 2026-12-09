extends BTNode
class_name BTSequence


var children: Array[BTNode]


func tick(agent) -> int:
	for child in children:
		var status = child.tick(agent)
		if status != state.SUCCESS:
			return status
	return state.SUCCESS

extends BTNode
class_name BTCondition


var condition_func: Callable

func _init(f: Callable):
	condition_func = f
	
func tick(agent) -> int:
	if condition_func.call(agent):
		return state.SUCCESS
	else:
		return state.FAILURE
		

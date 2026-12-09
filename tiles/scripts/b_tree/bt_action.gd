
class_name BTAction

extends BTNode

var action_func: Callable

func _init(f: Callable):
	action_func = f
	
func tick(agent) -> int:
	return action_func.call(agent)

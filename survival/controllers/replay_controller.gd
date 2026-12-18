class_name ReplayController
extends SurvivalController

var turns_actions: Dictionary = {}


func reset(new_agent_id: int, seed_value: int) -> void:
	super.reset(new_agent_id, seed_value)


func choose_action(observation: Dictionary) -> Dictionary:
	var tick_value: Variant = observation.get("tick", -1)
	var tick: int = int(tick_value)
	if turns_actions.has(tick):
		var action: Variant = turns_actions[tick]
		if action is Dictionary:
			return _copy_action(action)
		return {"type": "wait"}
	return {"type": "wait"}


func _copy_action(action: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in action.keys():
		result[key] = action[key]
	return result

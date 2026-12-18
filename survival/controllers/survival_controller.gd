class_name SurvivalController
extends RefCounted

var rng: RandomNumberGenerator
var agent_id: int = 0


func reset(new_agent_id: int, seed_value: int) -> void:
	agent_id = new_agent_id
	rng = RandomNumberGenerator.new()
	rng.seed = seed_value


func choose_action(_observation: Dictionary) -> Dictionary:
	return {"type": "wait"}

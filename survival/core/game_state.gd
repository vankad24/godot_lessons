class_name GameState
extends RefCounted

var config: SurvivalConfig
var grid: Grid
var streams: RngStreams
var tick: int = 0
var agents: Dictionary = {}
var food: Dictionary = {}


func alive_agents() -> Array[AgentState]:
	var ids: Array = agents.keys()
	ids.sort()
	var result: Array[AgentState] = []
	for id in ids:
		var agent: AgentState = agents[id]
		if agent.alive:
			result.append(agent)
	return result


func agent_at(pos: Vector2i, only_alive: bool = true) -> AgentState:
	var ids: Array = agents.keys()
	ids.sort()
	for id in ids:
		var agent: AgentState = agents[id]
		if only_alive and not agent.alive:
			continue
		if agent.position == pos:
			return agent
	return null


func is_occupied_by_agent(pos: Vector2i) -> bool:
	return agent_at(pos, true) != null


func is_cell_free(pos: Vector2i) -> bool:
	if not grid.is_floor(pos):
		return false
	if food.has(pos):
		return false
	if is_occupied_by_agent(pos):
		return false
	return true


func food_count() -> int:
	return food.size()


func alive_count() -> int:
	var count := 0
	for agent in agents.values():
		if (agent as AgentState).alive:
			count += 1
	return count

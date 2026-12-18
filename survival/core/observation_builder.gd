class_name ObservationBuilder
extends RefCounted


static func build(state: GameState, agent_id: int) -> Dictionary:
	var agent: AgentState = state.agents[agent_id]
	var cells: Array = []
	for pos in state.grid.cells_in_manhattan_radius(agent.position, state.config.vision_radius):
		if pos == agent.position:
			continue
		cells.append(_cell_view(state, pos))
	return {
		"tick": state.tick,
		"self": {
			"position": agent.position,
			"health": agent.health,
			"energy": agent.energy,
		},
		"visible_cells": cells,
	}


static func _cell_view(state: GameState, pos: Vector2i) -> Dictionary:
	var other := state.agent_at(pos, true)
	var agent_info = null
	if other != null:
		agent_info = {"id": other.id, "health": other.health}
	return {
		"position": pos,
		"terrain": "wall" if state.grid.is_wall(pos) else "floor",
		"has_food": state.food.has(pos),
		"agent": agent_info,
	}

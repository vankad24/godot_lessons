extends SurvivalController

const DIRS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]


func choose_action(observation: Dictionary) -> Dictionary:
	if rng == null:
		reset(agent_id, 0)
	var self_info: Dictionary = observation.get("self", {})
	var self_pos: Vector2i = self_info.get("position", Vector2i.ZERO)
	var self_health: int = int(self_info.get("health", 0))
	var options: Array[Dictionary] = [{"type": "wait"}]

	var cells: Variant = observation.get("visible_cells", [])
	if cells is Array:
		for cell_value in cells:
			if not (cell_value is Dictionary):
				continue
			var cell: Dictionary = cell_value
			var pos: Vector2i = cell.get("position", Vector2i.ZERO)
			if _manhattan(pos, self_pos) != 1:
				continue
			var cell_agent: Variant = cell.get("agent", null)
			if cell_agent is Dictionary:
				var agent_info: Dictionary = cell_agent
				var target_id: int = int(agent_info.get("id", -1))
				var target_health: int = int(agent_info.get("health", 0))
				if target_id >= 0 and target_health < self_health:
					options.append({"type": "attack", "target_id": target_id})
				continue
			if String(cell.get("terrain", "wall")) == "floor":
				options.append({"type": "move", "direction": pos - self_pos})

	var index := rng.randi_range(0, options.size() - 1)
	return options[index]


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

class_name ActionValidator
extends RefCounted

static var last_error: String = ""


static func normalize(raw: Variant, observation: Dictionary) -> Dictionary:
	last_error = ""
	if typeof(raw) != TYPE_DICTIONARY:
		last_error = "Действие должно быть словарём"
		return _wait_action()

	var action: Dictionary = raw
	if not action.has("type"):
		last_error = "Отсутствует поле type"
		return _wait_action()
	var action_type: Variant = action["type"]
	if typeof(action_type) != TYPE_STRING:
		last_error = "Поле type должно быть строкой"
		return _wait_action()

	match String(action_type):
		"wait":
			return _wait_action()
		"move":
			var direction: Variant = action.get("direction", null)
			if not _valid_move(direction):
				last_error = "Некорректное направление перемещения"
				return _wait_action()
			var valid_direction: Vector2i = direction
			return {"type": "move", "direction": valid_direction}
		"attack":
			var target: Variant = action.get("target_id", null)
			if typeof(target) != TYPE_INT:
				last_error = "target_id должен быть целым числом"
				return _wait_action()
			var target_id: int = target
			var cell := _find_visible_agent(observation, target_id)
			if cell.is_empty():
				last_error = "Цель атаки не найдена среди видимых персонажей"
				return _wait_action()
			var self_info: Dictionary = observation.get("self", {})
			var self_pos: Vector2i = self_info.get("position", Vector2i(-9999, -9999))
			var target_pos: Vector2i = cell.get("position", Vector2i(-9999, -9999))
			if _manhattan(self_pos, target_pos) != 1:
				last_error = "Цель атаки не является соседней клеткой"
				return _wait_action()
			return {"type": "attack", "target_id": target_id}
		_:
			last_error = "Неизвестный тип действия: %s" % String(action_type)
			return _wait_action()


static func _wait_action() -> Dictionary:
	return {"type": "wait"}


static func _valid_move(direction: Variant) -> bool:
	if typeof(direction) != TYPE_VECTOR2I:
		return false
	var dir: Vector2i = direction
	return absi(dir.x) + absi(dir.y) == 1


static func _find_visible_agent(observation: Dictionary, target_id: int) -> Dictionary:
	var cells: Variant = observation.get("visible_cells", [])
	if not (cells is Array):
		return {}
	for cell in cells:
		if not (cell is Dictionary):
			continue
		var cell_dict: Dictionary = cell
		var agent_info: Variant = cell_dict.get("agent", null)
		if typeof(agent_info) != TYPE_DICTIONARY:
			continue
		var info: Dictionary = agent_info
		var id_value: Variant = info.get("id", null)
		if typeof(id_value) == TYPE_INT and int(id_value) == target_id:
			return cell_dict
	return {}


static func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

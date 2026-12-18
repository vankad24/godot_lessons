class_name MatchRecorder
extends RefCounted

const SIMULATOR_VERSION := "1.0.0"

var record: Dictionary = {}


func start(config: SurvivalConfig, seed_value: int, lineup: Array) -> void:
	record = {
		"version": 1,
		"simulator_version": SIMULATOR_VERSION,
		"seed": seed_value,
		"config": _serialize_config(config),
		"lineup": _to_json_value(lineup),
		"turns": [],
		"result": {},
	}


func record_turn(tick: int, _state: GameState, actions: Dictionary,
		events: Array[Dictionary]) -> void:
	if record.is_empty():
		record["turns"] = []
	var turns: Array = record.get("turns", [])
	turns.append({
		"tick": tick,
		"actions": _to_json_value(actions),
		"events": _to_json_value(events),
	})
	record["turns"] = turns


func finish(result: MatchResult) -> Dictionary:
	record["result"] = _to_json_value(result.to_dict())
	return record


func save(path: String) -> Error:
	var global_path := ProjectSettings.globalize_path(path)
	var base_dir := global_path.get_base_dir()
	if base_dir != "":
		DirAccess.make_dir_recursive_absolute(base_dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(record, "\t"))
	file.close()
	return OK


static func load_record(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("MatchRecorder: файл записи не найден: %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("MatchRecorder: пустой файл записи: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("MatchRecorder: некорректный JSON в файле записи: %s" % path)
		return {}
	return parsed


static func _serialize_config(config: SurvivalConfig) -> Dictionary:
	if config == null:
		return {}
	return {
		"width": config.width,
		"height": config.height,
		"agents_count": config.agents_count,
		"food_count": config.food_count,
		"max_health": config.max_health,
		"start_health": config.start_health,
		"max_energy": config.max_energy,
		"start_energy": config.start_energy,
		"vision_radius": config.vision_radius,
		"max_ticks": config.max_ticks,
		"base_energy_cost": config.base_energy_cost,
		"move_energy_cost": config.move_energy_cost,
		"food_energy": config.food_energy,
		"starvation_damage": config.starvation_damage,
		"attack_damage": config.attack_damage,
		"wall_density": config.wall_density,
	}


static func _to_json_value(value: Variant) -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		var dict: Dictionary = value
		for key in dict.keys():
			result[str(key)] = _to_json_value(dict[key])
		return result
	if value is Array:
		var result_array: Array = []
		for item in value:
			result_array.append(_to_json_value(item))
		return result_array
	if typeof(value) == TYPE_VECTOR2I:
		var v: Vector2i = value
		return [v.x, v.y]
	if typeof(value) == TYPE_VECTOR2:
		var v2: Vector2 = value
		return [v2.x, v2.y]
	if value == null or typeof(value) == TYPE_BOOL or typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_STRING:
		return value
	return str(value)

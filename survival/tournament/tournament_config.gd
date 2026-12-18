class_name TournamentConfig
extends RefCounted

var controllers: Array = []
var seeds: Array = []
var matches_per_seed: int = 1
var lineup_size: int = 8
var max_ticks: int = 500
var record_matches: bool = true


static func load_file(path: String) -> TournamentConfig:
	var config := TournamentConfig.new()
	if not FileAccess.file_exists(path):
		push_error("TournamentConfig: файл не найден: %s" % path)
		return config
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("TournamentConfig: некорректный JSON: %s" % path)
		return config
	var data: Dictionary = parsed

	var controllers_data: Variant = data.get("controllers", [])
	if controllers_data is Array:
		for item in controllers_data:
			if not (item is Dictionary):
				continue
			var entry: Dictionary = item
			if entry.has("name") and entry.has("script"):
				config.controllers.append({
					"name": str(entry["name"]),
					"script": str(entry["script"]),
				})

	var seeds_data: Variant = data.get("seeds", [1])
	if seeds_data is Array:
		for value in seeds_data:
			config.seeds.append(int(value))
	if config.seeds.is_empty():
		config.seeds = [1]

	config.matches_per_seed = int(data.get("matches_per_seed", 1))
	config.lineup_size = int(data.get("lineup_size", 8))
	config.max_ticks = int(data.get("max_ticks", 500))
	config.record_matches = bool(data.get("record_matches", true))
	return config


func validate() -> Array[String]:
	var errors: Array[String] = []
	if controllers.is_empty():
		errors.append("Список контроллеров турнира пуст")
	for controller in controllers:
		if not (controller is Dictionary):
			errors.append("Некорректная запись контроллера")
			continue
		var entry: Dictionary = controller
		var script_path := str(entry.get("script", ""))
		if script_path == "":
			errors.append("У контроллера %s не указан script" % str(entry.get("name", "?")))
		elif not ResourceLoader.exists(script_path):
			errors.append("Скрипт контроллера не найден: %s" % script_path)
	if seeds.is_empty():
		errors.append("Список seed турнира пуст")
	if matches_per_seed <= 0:
		errors.append("matches_per_seed должен быть положительным")
	if lineup_size <= 0:
		errors.append("lineup_size должен быть положительным")
	if max_ticks <= 0:
		errors.append("max_ticks должен быть положительным")
	return errors

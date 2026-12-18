class_name TournamentResults
extends RefCounted

var rows: Array = []


func add_result(result: MatchResult, lineup_names: Dictionary) -> void:
	if result == null:
		return
	for id_key in result.survived_ticks.keys():
		var id: int = int(id_key)
		var name := str(lineup_names.get(id, lineup_names.get(id_key, "unknown")))
		var row := _get_or_create_row(name)
		var survived := int(result.survived_ticks.get(id_key, result.survived_ticks.get(id, 0)))
		var full := survived >= result.max_ticks
		row["_matches"] = int(row.get("_matches", 0)) + 1
		row["_sum_survival"] = float(row.get("_sum_survival", 0.0)) + float(survived)
		row["_sum_full"] = int(row.get("_sum_full", 0)) + (1 if full else 0)
		row["_sum_health"] = float(row.get("_sum_health", 0.0)) + float(int(result.final_health.get(id_key, result.final_health.get(id, 0))))
		row["_sum_attacks"] = float(row.get("_sum_attacks", 0.0)) + float(int(result.attacks_successful.get(id_key, result.attacks_successful.get(id, 0))))
		row["_sum_kills"] = float(row.get("_sum_kills", 0.0)) + float(int(result.kills.get(id_key, result.kills.get(id, 0))))


func finalize() -> void:
	for row_value in rows:
		var row: Dictionary = row_value
		var matches := maxi(1, int(row.get("_matches", 0)))
		var actual_matches := int(row.get("_matches", 0))
		row["name"] = str(row.get("name", "unknown"))
		row["matches"] = actual_matches
		row["avg_survival"] = float(row.get("_sum_survival", 0.0)) / float(matches)
		row["full_limit_rate"] = float(row.get("_sum_full", 0.0)) / float(matches)
		row["avg_remaining_health"] = float(row.get("_sum_health", 0.0)) / float(matches)
		row["avg_attacks"] = float(row.get("_sum_attacks", 0.0)) / float(matches)
		row["avg_kills"] = float(row.get("_sum_kills", 0.0)) / float(matches)


func sorted_rows() -> Array:
	for row_value in rows:
		var row: Dictionary = row_value
		if not row.has("avg_survival"):
			finalize()
			break
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if float(a.get("avg_survival", 0.0)) != float(b.get("avg_survival", 0.0)):
			return float(a.get("avg_survival", 0.0)) > float(b.get("avg_survival", 0.0))
		if float(a.get("full_limit_rate", 0.0)) != float(b.get("full_limit_rate", 0.0)):
			return float(a.get("full_limit_rate", 0.0)) > float(b.get("full_limit_rate", 0.0))
		if float(a.get("avg_remaining_health", 0.0)) != float(b.get("avg_remaining_health", 0.0)):
			return float(a.get("avg_remaining_health", 0.0)) > float(b.get("avg_remaining_health", 0.0))
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	return sorted


func save_csv(path: String) -> Error:
	var global_path := ProjectSettings.globalize_path(path)
	var base_dir := global_path.get_base_dir()
	if base_dir != "":
		DirAccess.make_dir_recursive_absolute(base_dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_line("name,matches,avg_survival,full_limit_rate,avg_remaining_health,avg_attacks,avg_kills")
	for row_value in sorted_rows():
		var row: Dictionary = row_value
		var line := "%s,%d,%.4f,%.4f,%.4f,%.4f,%.4f" % [
			_csv_escape(str(row.get("name", "unknown"))),
			int(row.get("matches", 0)),
			float(row.get("avg_survival", 0.0)),
			float(row.get("full_limit_rate", 0.0)),
			float(row.get("avg_remaining_health", 0.0)),
			float(row.get("avg_attacks", 0.0)),
			float(row.get("avg_kills", 0.0)),
		]
		file.store_line(line)
	file.close()
	return OK


func print_summary() -> void:
	print("name | matches | avg_survival | full_limit_rate | avg_remaining_health | avg_attacks | avg_kills")
	for row_value in sorted_rows():
		var row: Dictionary = row_value
		print("%s | %d | %.2f | %.2f | %.2f | %.2f | %.2f" % [
			str(row.get("name", "unknown")),
			int(row.get("matches", 0)),
			float(row.get("avg_survival", 0.0)),
			float(row.get("full_limit_rate", 0.0)),
			float(row.get("avg_remaining_health", 0.0)),
			float(row.get("avg_attacks", 0.0)),
			float(row.get("avg_kills", 0.0)),
		])


func _get_or_create_row(name: String) -> Dictionary:
	for row_value in rows:
		var row: Dictionary = row_value
		if str(row.get("name", "")) == name:
			return row
	var new_row := {
		"name": name,
		"_matches": 0,
		"_sum_survival": 0.0,
		"_sum_full": 0,
		"_sum_health": 0.0,
		"_sum_attacks": 0.0,
		"_sum_kills": 0.0,
	}
	rows.append(new_row)
	return new_row


func _csv_escape(value: String) -> String:
	if value.contains(",") or value.contains("\"") or value.contains("\n"):
		return "\"" + value.replace("\"", "\"\"") + "\""
	return value

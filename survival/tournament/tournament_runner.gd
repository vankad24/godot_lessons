class_name TournamentRunner
extends RefCounted

const BOT_FALLBACKS: Array[Dictionary] = [
	{"name": "random", "script": "res://controllers/bot_random.gd"},
	{"name": "greedy", "script": "res://controllers/bot_greedy.gd"},
	{"name": "cautious", "script": "res://controllers/bot_cautious.gd"},
]

var _output_dir: String = "user://results"


func run(tconfig: TournamentConfig, output_dir: String) -> TournamentResults:
	var errors := tconfig.validate()
	if not errors.is_empty():
		for error in errors:
			push_error("TournamentRunner: " + error)
		return TournamentResults.new()

	var out_dir := output_dir if output_dir != "" else "user://results"
	_output_dir = out_dir
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	var specs := _build_match_specs(tconfig)
	var results: Array[MatchResult] = []
	for spec in specs:
		var result := _run_match(spec)
		results.append(result)

	var tournament_results := _aggregate(results, tconfig.controllers)
	tournament_results.finalize()
	tournament_results.save_csv(out_dir.path_join("results.csv"))
	return tournament_results


func _build_match_specs(tconfig: TournamentConfig) -> Array:
	var specs: Array = []
	var match_index := 0
	for seed_value in tconfig.seeds:
		for index_in_seed in range(tconfig.matches_per_seed):
			var lineup := _make_lineup(tconfig.controllers, tconfig.lineup_size, match_index)
			var lineup_seed := int(seed_value) ^ hash("lineup") ^ (match_index * 73856093)
			var rng := RngStreams.new(lineup_seed)
			_shuffle_array(lineup, rng.spawn)
			var output_dir := _output_dir
			specs.append({
				"seed": int(seed_value),
				"index": index_in_seed,
				"lineup": lineup,
				"max_ticks": tconfig.max_ticks,
				"record_matches": tconfig.record_matches,
				"lineup_seed": lineup_seed,
				"output_dir": output_dir,
			})
			match_index += 1
	return specs


func _run_match(spec: Dictionary) -> MatchResult:
	var config := SurvivalConfig.new()
	config.max_ticks = int(spec.get("max_ticks", 500))
	var lineup: Array = spec.get("lineup", [])
	config.agents_count = maxi(1, lineup.size())
	var seed_value := int(spec.get("seed", 1))

	var start_positions := _make_start_positions(config, seed_value, int(spec.get("lineup_seed", seed_value)))

	var recorder: MatchRecorder = null
	var record_path := ""
	if bool(spec.get("record_matches", false)):
		recorder = MatchRecorder.new()
		var output_dir := str(spec.get("output_dir", "user://results"))
		if output_dir == "":
			output_dir = "user://results"
		record_path = output_dir.path_join("matches").path_join("match_%d_%d.json" % [seed_value, int(spec.get("index", 0))])

	var result := MatchRunner.run_headless(config, lineup, seed_value, recorder, start_positions)
	if recorder != null and record_path != "":
		var err := recorder.save(record_path)
		if err != OK:
			push_error("TournamentRunner: не удалось сохранить запись %s (код %d)" % [record_path, err])
	return result


func _make_start_positions(config: SurvivalConfig, seed_value: int, lineup_seed: int) -> Array:
	var probe := GameState.new()
	probe.config = config
	probe.grid = Grid.new(config.width, config.height)
	probe.streams = RngStreams.new(seed_value)
	MapGenerator.generate(probe)
	var positions: Array = []
	var ids: Array = probe.agents.keys()
	ids.sort()
	for id in ids:
		var agent: AgentState = probe.agents[id]
		positions.append(agent.position)
	var rng := RngStreams.new(lineup_seed)
	_shuffle_array(positions, rng.spawn)
	return positions


func _make_lineup(controllers: Array, size: int, match_index: int) -> Array:
	var result: Array = []
	if size <= 0:
		return result
	if controllers.size() >= size:
		var offset := (match_index * size) % controllers.size()
		for i in range(size):
			var entry: Variant = controllers[(offset + i) % controllers.size()]
			result.append(_copy_controller_entry(entry))
		return result

	if controllers.is_empty():
		for i in range(size):
			result.append(_copy_controller_entry(BOT_FALLBACKS[i % BOT_FALLBACKS.size()]))
		return result

	var shift := match_index % controllers.size()
	for i in range(controllers.size()):
		var entry: Variant = controllers[(shift + i) % controllers.size()]
		result.append(_copy_controller_entry(entry))
	var bot_index := 0
	while result.size() < size:
		var bot: Dictionary = BOT_FALLBACKS[bot_index % BOT_FALLBACKS.size()]
		result.append(_copy_controller_entry(bot))
		bot_index += 1
	return result


func _copy_controller_entry(entry: Variant) -> Dictionary:
	if entry is Dictionary:
		var dict: Dictionary = entry
		return {"name": str(dict.get("name", "unknown")), "script": str(dict.get("script", ""))}
	return {"name": str(entry), "script": str(entry)}


func _aggregate(results: Array[MatchResult], _controllers: Array) -> TournamentResults:
	var tournament_results := TournamentResults.new()
	for result in results:
		var lineup_names: Dictionary = {}
		for entry in result.lineup:
			if entry is Dictionary:
				var dict: Dictionary = entry
				lineup_names[int(dict.get("agent_id", 0))] = str(dict.get("controller", "unknown"))
		tournament_results.add_result(result, lineup_names)
	tournament_results.finalize()
	return tournament_results


func _shuffle_array(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp

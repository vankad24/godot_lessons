class_name MatchRunner
extends RefCounted


static func run_headless(config: SurvivalConfig, controller_specs: Array,
		seed_value: int, recorder: MatchRecorder = null,
		start_positions: Array = []) -> MatchResult:
	var session := MatchSession.new()
	session.start(config, controller_specs, seed_value, start_positions)

	if recorder != null:
		recorder.start(session.config, seed_value, session.record_lineup())

	while not session.finished:
		var tick_index := session.state.tick
		var events := session.step()
		if recorder != null:
			recorder.record_turn(tick_index, session.state, session.last_actions, events)

	var result := session.result()
	if recorder != null:
		recorder.finish(result)
	return result

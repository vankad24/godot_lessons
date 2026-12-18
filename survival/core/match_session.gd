class_name MatchSession
extends RefCounted

var config: SurvivalConfig
var state: GameState
var controllers: Dictionary = {}
var resolver: TurnResolver
var finished: bool = false
var last_actions: Dictionary = {}

var _seed_value: int = 0
var _script_paths: Dictionary = {}


func start(in_config: SurvivalConfig, controller_specs: Array, seed_value: int,
		start_positions: Array = []) -> void:
	finished = true
	_seed_value = seed_value
	_script_paths.clear()
	last_actions = {}

	if in_config == null:
		push_error("MatchSession: конфигурация не задана")
		return
	config = in_config.duplicate()
	if config == null:
		push_error("MatchSession: не удалось скопировать конфигурацию")
		return
	if controller_specs.size() > 0:
		config.agents_count = controller_specs.size()
	var errors := config.validate()
	if not errors.is_empty():
		for error in errors:
			push_error("MatchSession: " + error)
		return

	state = GameState.new()
	state.config = config
	state.grid = Grid.new(config.width, config.height)
	state.streams = RngStreams.new(seed_value)
	state.tick = 0
	state.agents = {}
	state.food = {}

	MapGenerator.generate(state)
	if state.agents.is_empty():
		push_error("MatchSession: генерация карты не удалась")
		return
	_apply_start_positions(start_positions)

	resolver = TurnResolver.new()
	resolver.config = config
	controllers = {}

	var lineup: Array = []
	var count := mini(controller_specs.size(), state.agents.size())
	for i in range(count):
		var spec: Variant = controller_specs[i]
		var controller: Variant = _create_controller(spec)
		if controller == null:
			push_error("MatchSession: не удалось создать контроллер для места %d" % i)
			controller = SurvivalController.new()
		var name_value := "unknown"
		var script_path := ""
		if spec is Dictionary:
			name_value = str(spec.get("name", _controller_script_path(spec.get("script", null))))
			if spec.has("script") and spec["script"] is String:
				script_path = str(spec["script"])
		elif spec is String:
			script_path = str(spec)
			name_value = spec
		var actual_path := _controller_script_path(controller.get_script())
		if script_path == "":
			script_path = actual_path
		var agent: AgentState = state.agents[i]
		agent.controller_name = name_value
		_script_paths[i] = actual_path if actual_path != "" else script_path
		controllers[i] = controller
		lineup.append({
			"agent_id": i,
			"controller": controller,
		})

	_seed_controllers(seed_value, lineup)
	finished = false


func step() -> Array[Dictionary]:
	if finished:
		return []
	last_actions = {}
	var events := resolver.resolve_tick(state, controllers)
	last_actions = resolver.last_actions.duplicate(true)
	if state.tick >= config.max_ticks or state.alive_count() == 0:
		finished = true
		for agent in state.agents.values():
			var agent_state: AgentState = agent
			if agent_state.alive:
				agent_state.survived_ticks = config.max_ticks
	return events


func result() -> MatchResult:
	return build_result()


func build_result() -> MatchResult:
	var match_result := MatchResult.new()
	match_result.seed = _seed_value
	if state == null:
		return match_result
	match_result.ticks_played = state.tick
	match_result.max_ticks = config.max_ticks
	match_result.lineup = []
	var ids: Array = state.agents.keys()
	ids.sort()
	for id in ids:
		var agent: AgentState = state.agents[id]
		match_result.lineup.append({
			"agent_id": agent.id,
			"controller": agent.controller_name,
			"script_path": _script_paths.get(agent.id, ""),
		})
		var survived := agent.survived_ticks
		if survived < 0:
			survived = state.tick
		match_result.survived_ticks[agent.id] = survived
		match_result.alive_at_end[agent.id] = agent.alive
		match_result.final_health[agent.id] = agent.health if agent.alive else 0
		match_result.final_energy[agent.id] = agent.energy
		match_result.attacks_successful[agent.id] = agent.attacks_successful
		match_result.kills[agent.id] = agent.kills
	return match_result


func record_lineup() -> Array:
	var result: Array = []
	if state == null:
		return result
	var ids: Array = state.agents.keys()
	ids.sort()
	for id in ids:
		var agent: AgentState = state.agents[id]
		result.append({
			"agent_id": agent.id,
			"controller": agent.controller_name,
			"script_path": _script_paths.get(agent.id, ""),
			"start": agent.position,
		})
	return result


func _seed_controllers(base_seed: int, lineup: Array) -> void:
	for entry in lineup:
		var id: int = int(entry.get("agent_id", 0))
		var controller: Variant = entry.get("controller", null)
		if controller == null:
			continue
		if controller is Object and controller.has_method("reset"):
			controller.reset(id, base_seed ^ hash("controller:" + str(id)))


func _create_controller(spec: Variant) -> Variant:
	if spec is Dictionary:
		if spec.has("controller") and spec["controller"] != null:
			return spec["controller"]
		if spec.has("script"):
			var script_ref: Variant = spec["script"]
			if script_ref is Script:
				var instance: Variant = script_ref.new()
				return instance
			if script_ref is String and String(script_ref) != "":
				var loaded: Variant = load(String(script_ref))
				if loaded is Script and loaded.can_instantiate():
					return loaded.new()
		return null
	if spec is String and String(spec) != "":
		var loaded2: Variant = load(String(spec))
		if loaded2 is Script and loaded2.can_instantiate():
			return loaded2.new()
	return null


func _controller_script_path(script_ref: Variant) -> String:
	if script_ref is Script:
		var resource: Resource = script_ref
		return resource.resource_path
	if script_ref is String:
		return String(script_ref)
	if script_ref is Object:
		var obj: Object = script_ref
		var script: Variant = obj.get_script()
		if script is Script:
			var script_resource: Resource = script
			return script_resource.resource_path
	return ""


func _apply_start_positions(start_positions: Array) -> void:
	if start_positions.is_empty():
		return
	var ids: Array = state.agents.keys()
	ids.sort()
	if start_positions.size() != ids.size():
		return
	var taken: Dictionary = {}
	var targets: Array[Vector2i] = []
	for value in start_positions:
		var pos_value: Variant = _to_vector2i(value)
		if pos_value == null:
			return
		var pos: Vector2i = pos_value
		if not state.grid.is_floor(pos):
			return
		if state.food.has(pos):
			return
		if taken.has(pos):
			return
		taken[pos] = true
		targets.append(pos)
	for i in range(ids.size()):
		var agent: AgentState = state.agents[ids[i]]
		agent.position = targets[i]


func _to_vector2i(value: Variant) -> Variant:
	if typeof(value) == TYPE_VECTOR2I:
		return value
	if value is Array and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return null

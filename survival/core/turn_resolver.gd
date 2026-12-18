class_name TurnResolver
extends RefCounted

var config: SurvivalConfig
var last_actions: Dictionary = {}


func resolve_tick(state: GameState, controllers: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	last_actions = {}

	_spend_base_energy(state, events)

	var snapshot: Dictionary = {}
	var observations: Dictionary = {}
	for agent in state.alive_agents():
		snapshot[agent.id] = {
			"position": agent.position,
			"health": agent.health,
			"energy": agent.energy,
		}
		observations[agent.id] = ObservationBuilder.build(state, agent.id)

	var actions := _collect_actions(state, controllers, observations, events)
	last_actions = actions

	_resolve_attacks(state, actions, snapshot, events)
	_resolve_moves(state, actions, observations, events)
	_consume_food(state, events)
	_apply_starvation(state, events)
	_respawn_food(state)

	state.tick += 1
	return events


func _spend_base_energy(state: GameState, _events: Array[Dictionary]) -> void:
	for agent in state.alive_agents():
		agent.energy = maxi(0, agent.energy - config.base_energy_cost)


func _collect_actions(state: GameState, controllers: Dictionary,
		observations: Dictionary, events: Array[Dictionary]) -> Dictionary:
	var actions: Dictionary = {}
	for agent in state.alive_agents():
		var observation: Dictionary = observations[agent.id]
		var controller: Variant = controllers.get(agent.id, null)
		var raw: Variant = null
		if controller == null:
			events.append({
				"type": "invalid_action",
				"agent": agent.id,
				"reason": "Контроллер не найден",
				"fallback": "wait",
			})
			actions[agent.id] = {"type": "wait"}
			continue
		if not (controller is Object) or not controller.has_method("choose_action"):
			events.append({
				"type": "invalid_action",
				"agent": agent.id,
				"reason": "Контроллер не реализует choose_action",
				"fallback": "wait",
			})
			actions[agent.id] = {"type": "wait"}
			continue
		raw = controller.choose_action(observation)
		var normalized := ActionValidator.normalize(raw, observation)
		if ActionValidator.last_error != "":
			events.append({
				"type": "invalid_action",
				"agent": agent.id,
				"reason": ActionValidator.last_error,
				"fallback": "wait",
			})
		actions[agent.id] = normalized
	return actions


func _resolve_attacks(state: GameState, actions: Dictionary, snapshot: Dictionary,
		events: Array[Dictionary]) -> void:
	var ids: Array = actions.keys()
	ids.sort()
	var successful: Array[Dictionary] = []

	for id in ids:
		var action: Dictionary = actions[id]
		if action.get("type", "") != "attack":
			continue
		var attacker_id: int = id
		var target_id: int = int(action.get("target_id", -1))
		if not snapshot.has(attacker_id) or not snapshot.has(target_id):
			events.append({
				"type": "attack",
				"attacker": attacker_id,
				"target": target_id,
				"success": false,
				"reason": "target_not_alive",
			})
			continue
		var attacker_pos: Vector2i = snapshot[attacker_id]["position"]
		var target_pos: Vector2i = snapshot[target_id]["position"]
		if _manhattan(attacker_pos, target_pos) != 1:
			events.append({
				"type": "attack",
				"attacker": attacker_id,
				"target": target_id,
				"success": false,
				"reason": "not_adjacent",
			})
			continue
		var attacker_health: int = snapshot[attacker_id]["health"]
		var target_health: int = snapshot[target_id]["health"]
		var is_success := attacker_health > target_health
		events.append({
			"type": "attack",
			"attacker": attacker_id,
			"target": target_id,
			"success": is_success,
		})
		if is_success:
			successful.append({"attacker": attacker_id, "target": target_id})

	var dead_ids: Dictionary = {}
	for attack in successful:
		var attacker_state: AgentState = state.agents[attack["attacker"]]
		attacker_state.attacks_successful += 1
		attacker_state.health -= config.attack_damage
		dead_ids[attack["target"]] = true
		if attacker_state.health <= 0:
			dead_ids[attack["attacker"]] = true

	for attack in successful:
		var target_id: int = attack["target"]
		if dead_ids.has(target_id):
			var attacker_state: AgentState = state.agents[attack["attacker"]]
			attacker_state.kills += 1

	var dead_list: Array = dead_ids.keys()
	dead_list.sort()
	for dead_id in dead_list:
		var agent: AgentState = state.agents[dead_id]
		if not agent.alive:
			continue
		agent.health = 0
		agent.alive = false
		agent.survived_ticks = state.tick
		events.append({
			"type": "death",
			"agent": agent.id,
			"reason": "attack",
			"tick": state.tick,
		})


func _resolve_moves(state: GameState, actions: Dictionary,
		_observations: Dictionary, events: Array[Dictionary]) -> void:
	var alive := state.alive_agents()
	var occupied: Dictionary = {}
	for agent in alive:
		occupied[agent.position] = true

	var requests: Dictionary = {}
	for agent in alive:
		var action: Dictionary = actions.get(agent.id, {"type": "wait"})
		if action.get("type", "") != "move":
			continue
		var direction: Vector2i = action["direction"]
		if agent.energy < config.move_energy_cost:
			events.append({
				"type": "move_blocked",
				"agent": agent.id,
				"from": agent.position,
				"to": agent.position + direction,
				"reason": "not_enough_energy",
			})
			continue
		agent.energy -= config.move_energy_cost
		var target := agent.position + direction
		var reason := ""
		if not state.grid.in_bounds(target):
			reason = "out_of_bounds"
		elif state.grid.is_wall(target):
			reason = "wall"
		elif occupied.has(target):
			reason = "occupied"
		if reason != "":
			events.append({
				"type": "move_blocked",
				"agent": agent.id,
				"from": agent.position,
				"to": target,
				"reason": reason,
			})
			continue
		if not requests.has(target):
			requests[target] = []
		requests[target].append({"agent": agent, "from": agent.position})

	var targets: Array = requests.keys()
	targets.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y != b.y:
			return a.y < b.y
		return a.x < b.x
	)
	for target in targets:
		var entries: Array = requests[target]
		var winner_index := 0
		if entries.size() > 1:
			winner_index = state.streams.collision.randi_range(0, entries.size() - 1)
		var winner: Dictionary = entries[winner_index]
		for i in range(entries.size()):
			if i == winner_index:
				continue
			var loser: Dictionary = entries[i]
			var loser_agent: AgentState = loser["agent"]
			events.append({
				"type": "move_blocked",
				"agent": loser_agent.id,
				"from": loser["from"],
				"to": target,
				"reason": "collision",
			})
		var winner_agent: AgentState = winner["agent"]
		winner_agent.position = target
		events.append({
			"type": "move",
			"agent": winner_agent.id,
			"from": winner["from"],
			"to": target,
		})


func _consume_food(state: GameState, events: Array[Dictionary]) -> void:
	for agent in state.alive_agents():
		if state.food.has(agent.position):
			state.food.erase(agent.position)
			agent.energy = mini(config.max_energy, agent.energy + config.food_energy)
			events.append({
				"type": "eat",
				"agent": agent.id,
				"position": agent.position,
				"energy": agent.energy,
			})


func _apply_starvation(state: GameState, events: Array[Dictionary]) -> void:
	for agent in state.alive_agents():
		if agent.energy != 0:
			continue
		agent.health = maxi(0, agent.health - config.starvation_damage)
		events.append({
			"type": "starvation_damage",
			"agent": agent.id,
			"amount": config.starvation_damage,
			"health": agent.health,
		})
		if agent.health <= 0:
			agent.alive = false
			agent.survived_ticks = state.tick
			events.append({
				"type": "death",
				"agent": agent.id,
				"reason": "starvation",
				"tick": state.tick,
			})


func _respawn_food(state: GameState) -> void:
	var needed := config.food_count - state.food.size()
	if needed <= 0:
		return
	var free: Array[Vector2i] = []
	for pos in state.grid.floor_cells():
		if state.food.has(pos):
			continue
		if state.is_occupied_by_agent(pos):
			continue
		free.append(pos)
	while needed > 0 and not free.is_empty():
		var idx := state.streams.food.randi_range(0, free.size() - 1)
		var chosen: Vector2i = free[idx]
		free.remove_at(idx)
		state.food[chosen] = true
		needed -= 1


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

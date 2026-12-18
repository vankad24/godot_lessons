extends SceneTree

class WaitController:
	extends SurvivalController

	func choose_action(_observation: Dictionary) -> Dictionary:
		return {"type": "wait"}


class MoveController:
	extends SurvivalController

	var direction: Vector2i = Vector2i.ZERO

	func _init(dir: Vector2i = Vector2i.ZERO) -> void:
		direction = dir

	func choose_action(_observation: Dictionary) -> Dictionary:
		return {"type": "move", "direction": direction}


class AttackController:
	extends SurvivalController

	var target_id: int = -1

	func _init(target: int = -1) -> void:
		target_id = target

	func choose_action(_observation: Dictionary) -> Dictionary:
		return {"type": "attack", "target_id": target_id}


class RngWaitController:
	extends SurvivalController

	func choose_action(_observation: Dictionary) -> Dictionary:
		if rng != null:
			for i in range(12):
				rng.randi()
		return {"type": "wait"}


class RngMoveController:
	extends SurvivalController

	var direction: Vector2i = Vector2i.ZERO

	func _init(dir: Vector2i = Vector2i.ZERO) -> void:
		direction = dir

	func choose_action(_observation: Dictionary) -> Dictionary:
		if rng != null:
			for i in range(12):
				rng.randi()
		return {"type": "move", "direction": direction}


class InvalidReturnController:
	extends RefCounted

	func choose_action(_observation: Dictionary) -> Variant:
		return 42


var _failures: Array[String] = []
var _checks: int = 0


func _init() -> void:
	_run_all()
	if _failures.is_empty():
		print("Все тесты пройдены (%d проверок)" % _checks)
		quit(0)
	else:
		for failure in _failures:
			print("FAIL: " + failure)
		print("Провалено проверок: %d из %d" % [_failures.size(), _checks])
		quit(1)


func _run_all() -> void:
	_test_1_config()
	_test_2_map_generator()
	_test_3_observation()
	_test_4_energy()
	_test_5_attack()
	_test_6_movement()
	_test_7_food()
	_test_8_controller_isolation()
	_test_9_replay()
	_test_10_tournament()


func _test_1_config() -> void:
	var config := SurvivalConfig.new()
	_check(config.width == 30 and config.height == 30, "конфиг: размер поля 30x30")
	_check(config.agents_count == 8, "конфиг: 8 персонажей")
	_check(config.food_count == 50, "конфиг: 50 единиц еды")
	_check(config.max_health == 100 and config.start_health == 100, "конфиг: здоровье 100")
	_check(config.max_energy == 100 and config.start_energy == 60, "конфиг: энергия 60/100")
	_check(config.vision_radius == 4, "конфиг: радиус зрения 4")
	_check(config.max_ticks == 500, "конфиг: лимит 500 ходов")
	_check(config.validate().is_empty(), "конфиг: валидация по умолчанию без ошибок")

	var small := _make_config(10, 10, 2, 5, 5)
	var specs: Array = [
		{"name": "student_a", "script": "res://controllers/controller.gd"},
		{"name": "student_b", "script": "res://controllers/controller.gd"},
	]
	var result := MatchRunner.run_headless(small, specs, 17)
	_check(result.ticks_played == 5, "конфиг: max_ticks ограничивает матч")
	_check(int(result.survived_ticks.get(0, -1)) == 5, "конфиг: доживший получает max_ticks")
	_check(bool(result.alive_at_end.get(0, false)), "конфиг: персонаж жив после лимита")


func _test_2_map_generator() -> void:
	var config := _make_config(20, 20, 4, 10, 10)
	config.wall_density = 0.2
	var state_a := _make_state(config, 42)
	MapGenerator.generate(state_a)
	var state_b := _make_state(config, 42)
	MapGenerator.generate(state_b)

	_check(state_a.grid.walls == state_b.grid.walls, "карта: одинаковый seed даёт одинаковые стены")
	_check(_positions_equal(_agent_positions(state_a), _agent_positions(state_b)), "карта: одинаковый seed даёт одинаковые стартовые позиции")
	_check(_sorted_food_keys(state_a.food) == _sorted_food_keys(state_b.food), "карта: одинаковый seed даёт одинаковую еду")
	_check(_is_connected(state_a.grid), "карта: поле связно по полу")
	_check(state_a.agents.size() == 4, "карта: создано 4 персонажа")
	_check(state_a.food.size() == 10, "карта: размещено 10 единиц еды")

	var agent_positions: Dictionary = {}
	for agent in state_a.agents.values():
		var agent_state: AgentState = agent
		_check(state_a.grid.is_floor(agent_state.position), "карта: персонаж на клетке пола")
		_check(not agent_positions.has(agent_state.position), "карта: персонажи не пересекаются")
		agent_positions[agent_state.position] = true
	var food_positions: Dictionary = {}
	for pos in state_a.food.keys():
		var cell: Vector2i = pos
		_check(state_a.grid.is_floor(cell), "карта: еда на клетке пола")
		_check(not agent_positions.has(cell), "карта: еда не на персонаже")
		_check(not food_positions.has(cell), "карта: еда не пересекается")
		food_positions[cell] = true

	var state_c := _make_state(config, 43)
	MapGenerator.generate(state_c)
	_check(not _positions_equal(_agent_positions(state_a), _agent_positions(state_c)) or state_a.grid.walls != state_c.grid.walls, "карта: другой seed меняет результат")


func _test_3_observation() -> void:
	var config := _make_config(10, 10, 3, 0, 10)
	config.vision_radius = 2
	var state := _make_state(config, 1)
	state.tick = 7
	state.grid.set_wall(Vector2i(5, 4), true)
	var agent0 := _add_agent(state, 0, Vector2i(4, 4), 80, 35)
	_add_agent(state, 1, Vector2i(6, 4), 60, 50)
	var dead := _add_agent(state, 2, Vector2i(5, 5), 10, 0)
	dead.alive = false
	state.food[Vector2i(4, 3)] = true

	var observation := ObservationBuilder.build(state, 0)
	_check(int(observation.get("tick", -1)) == 7, "наблюдение: tick передан")
	var self_info: Dictionary = observation.get("self", {})
	_check(self_info.get("position", null) == Vector2i(4, 4), "наблюдение: позиция персонажа")
	_check(int(self_info.get("health", -1)) == 80, "наблюдение: здоровье персонажа")
	_check(int(self_info.get("energy", -1)) == 35, "наблюдение: энергия персонажа")

	var expected_count := 0
	for y in range(10):
		for x in range(10):
			if Vector2i(x, y) == Vector2i(4, 4):
				continue
			if absi(x - 4) + absi(y - 4) <= 2:
				expected_count += 1
	var cells: Array = observation.get("visible_cells", [])
	_check(cells.size() == expected_count, "наблюдение: ровно клетки в радиусе Манхэттена")

	var found_own := false
	var wall_cell: Dictionary = {}
	var behind_wall: Dictionary = {}
	var food_cell: Dictionary = {}
	var dead_cell: Dictionary = {}
	var sorted_ok := true
	var previous := Vector2i(-1, -1)
	for cell_value in cells:
		var cell: Dictionary = cell_value
		var pos: Vector2i = cell.get("position", Vector2i.ZERO)
		if pos == Vector2i(4, 4):
			found_own = true
		if pos.y < previous.y or (pos.y == previous.y and pos.x < previous.x):
			sorted_ok = false
		previous = pos
		if pos == Vector2i(5, 4):
			wall_cell = cell
		if pos == Vector2i(6, 4):
			behind_wall = cell
		if pos == Vector2i(4, 3):
			food_cell = cell
		if pos == Vector2i(5, 5):
			dead_cell = cell
		for key in ["position", "terrain", "has_food", "agent"]:
			if not cell.has(key):
				_check(false, "наблюдение: в клетке отсутствует поле " + key)
				break
	_check(not found_own, "наблюдение: собственной клетки нет")
	_check(sorted_ok, "наблюдение: клетки отсортированы по y, затем по x")
	_check(str(wall_cell.get("terrain", "")) == "wall", "наблюдение: стена отмечена как wall")
	_check(behind_wall.get("agent", null) != null, "наблюдение: стена не блокирует обзор")
	if behind_wall.get("agent", null) is Dictionary:
		var behind_info: Dictionary = behind_wall["agent"]
		_check(int(behind_info.get("id", -1)) == 1, "наблюдение: видимый персонаж с id 1")
		_check(int(behind_info.get("health", -1)) == 60, "наблюдение: здоровье видимого персонажа")
	_check(bool(food_cell.get("has_food", false)), "наблюдение: еда отмечена")
	_check(dead_cell.get("agent", "missing") == null, "наблюдение: мёртвый персонаж не попадает в agent")

	var first_copy := ObservationBuilder.build(state, 0)
	var first_cells: Array = first_copy.get("visible_cells", [])
	first_cells.clear()
	var first_self: Dictionary = first_copy.get("self", {})
	first_self["health"] = 0
	var second_copy := ObservationBuilder.build(state, 0)
	_check(int(second_copy["self"]["health"]) == 80, "наблюдение: изменение копии не влияет на GameState")
	_check((second_copy["visible_cells"] as Array).size() == expected_count, "наблюдение: повторное построение не изменено")
	_check(agent0.health == 80, "наблюдение: объект агента не изменён")


func _test_4_energy() -> void:
	var config := _make_config(5, 5, 1, 0, 10)
	var resolver := TurnResolver.new()
	resolver.config = config

	var state := _make_state(config, 1)
	var agent := _add_agent(state, 0, Vector2i(2, 2), 100, 60)
	resolver.resolve_tick(state, {0: WaitController.new()})
	_check(agent.energy == 59, "энергия: базовый расход равен 1")

	state = _make_state(config, 1)
	agent = _add_agent(state, 0, Vector2i(0, 0), 100, 10)
	var events := resolver.resolve_tick(state, {0: MoveController.new(Vector2i(-1, 0))})
	_check(agent.position == Vector2i(0, 0), "энергия: выход за границу не перемещает")
	_check(agent.energy == 7, "энергия: попытка перемещения списывает 2 даже при провале")
	_check(_has_event(events, "move_blocked", "reason", "out_of_bounds"), "энергия: событие выхода за границу")

	state = _make_state(config, 1)
	agent = _add_agent(state, 0, Vector2i(2, 2), 100, 2)
	events = resolver.resolve_tick(state, {0: MoveController.new(Vector2i(1, 0))})
	_check(agent.position == Vector2i(2, 2), "энергия: при энергии меньше 2 перемещение не выполняется")
	_check(agent.energy == 1, "энергия: при нехватке энергии стоимость попытки не списывается")
	_check(_has_event(events, "move_blocked", "reason", "not_enough_energy"), "энергия: событие нехватки энергии")

	state = _make_state(config, 1)
	agent = _add_agent(state, 0, Vector2i(2, 2), 100, 80)
	state.food[Vector2i(2, 2)] = true
	events = resolver.resolve_tick(state, {0: WaitController.new()})
	_check(agent.energy == 100, "энергия: еда даёт 25 с ограничением максимума")
	_check(_has_event(events, "eat", "", ""), "энергия: событие поедания еды")

	state = _make_state(config, 1)
	agent = _add_agent(state, 0, Vector2i(2, 2), 100, 0)
	events = resolver.resolve_tick(state, {0: WaitController.new()})
	_check(agent.health == 98, "энергия: нулевая энергия наносит 2 урона")
	_check(_has_event(events, "starvation_damage", "", ""), "энергия: событие голода")

	state = _make_state(config, 1)
	agent = _add_agent(state, 0, Vector2i(2, 2), 2, 0)
	events = resolver.resolve_tick(state, {0: WaitController.new()})
	_check(not agent.alive, "энергия: персонаж погибает от голода при здоровье <= 0")
	_check(agent.survived_ticks == 0, "энергия: survived_ticks фиксируется при смерти")
	_check(_has_event(events, "death", "reason", "starvation"), "энергия: событие смерти от голода")


func _test_5_attack() -> void:
	var config := _make_config(7, 7, 2, 0, 10)
	var resolver := TurnResolver.new()
	resolver.config = config

	var state := _make_state(config, 1)
	var attacker := _add_agent(state, 0, Vector2i(2, 2), 80, 10)
	var target := _add_agent(state, 1, Vector2i(3, 2), 80, 10)
	resolver.resolve_tick(state, {0: AttackController.new(1), 1: WaitController.new()})
	_check(target.alive and attacker.alive, "атака: при равном здоровье атака не проходит")
	_check(attacker.health == 80 and target.health == 80, "атака: при равном здоровье урон не наносится")
	_check(attacker.attacks_successful == 0, "атака: неуспешная атака не считается")

	state = _make_state(config, 1)
	attacker = _add_agent(state, 0, Vector2i(2, 2), 80, 10)
	target = _add_agent(state, 1, Vector2i(3, 2), 60, 10)
	var events := resolver.resolve_tick(state, {0: AttackController.new(1), 1: WaitController.new()})
	_check(not target.alive, "атака: цель со строго меньшим здоровьем погибает")
	_check(attacker.alive and attacker.health == 70, "атака: успешная атака отнимает у атакующего 10")
	_check(attacker.attacks_successful == 1 and attacker.kills == 1, "атака: счётчики атак и убийств увеличены")
	_check(target.survived_ticks == 0, "атака: survived_ticks цели зафиксирован")
	_check(_has_event(events, "death", "reason", "attack"), "атака: событие смерти от атаки")

	config = _make_config(7, 7, 3, 0, 10)
	resolver.config = config
	state = _make_state(config, 1)
	var attacker_a := _add_agent(state, 0, Vector2i(1, 1), 90, 10)
	var attacker_b := _add_agent(state, 1, Vector2i(3, 1), 85, 10)
	var common_target := _add_agent(state, 2, Vector2i(2, 1), 60, 10)
	events = resolver.resolve_tick(state, {
		0: AttackController.new(2),
		1: AttackController.new(2),
		2: WaitController.new(),
	})
	_check(not common_target.alive, "атака: две одновременные атаки убивают цель")
	_check(attacker_a.health == 80 and attacker_b.health == 75, "атака: каждый успешный атакующий теряет по 10")
	_check(attacker_a.attacks_successful == 1 and attacker_b.attacks_successful == 1, "атака: обе атаки успешны")
	_check(attacker_a.kills == 1 and attacker_b.kills == 1, "атака: убийство засчитано обоим")
	var death_count := 0
	for event in events:
		if event.get("type", "") == "death" and int(event.get("agent", -1)) == 2:
			death_count += 1
	_check(death_count == 1, "атака: событие смерти цели записано один раз")

	state = _make_state(config, 1)
	var doomed_attacker := _add_agent(state, 0, Vector2i(2, 2), 80, 10)
	var victim := _add_agent(state, 1, Vector2i(3, 2), 50, 10)
	var killer := _add_agent(state, 2, Vector2i(2, 1), 90, 10)
	resolver.resolve_tick(state, {
		0: AttackController.new(1),
		1: WaitController.new(),
		2: AttackController.new(0),
	})
	_check(not victim.alive, "атака: жертва погибшего атакующего всё равно убита")
	_check(not doomed_attacker.alive, "атака: атакующий может погибнуть в том же ходу")
	_check(doomed_attacker.attacks_successful == 1 and doomed_attacker.kills == 1, "атака: погибший атакующий всё равно наносит урон")
	_check(killer.alive and killer.health == 80, "атака: победитель теряет 10 здоровья")

	state = _make_state(config, 1)
	_add_agent(state, 0, Vector2i(2, 2), 90, 10)
	var moving_target := _add_agent(state, 1, Vector2i(3, 2), 50, 10)
	events = resolver.resolve_tick(state, {
		0: AttackController.new(1),
		1: MoveController.new(Vector2i(0, 1)),
	})
	_check(not moving_target.alive, "атака: цель погибает до фазы перемещения")
	_check(moving_target.position == Vector2i(3, 2), "атака: погибший не перемещается")
	var move_for_dead := false
	for event in events:
		if event.get("type", "") == "move" and int(event.get("agent", -1)) == 1:
			move_for_dead = true
	_check(not move_for_dead, "атака: для погибшего нет события move")


func _test_6_movement() -> void:
	var config := _make_config(7, 7, 1, 0, 10)
	var resolver := TurnResolver.new()
	resolver.config = config

	var state := _make_state(config, 1)
	state.grid.set_wall(Vector2i(2, 1), true)
	var agent := _add_agent(state, 0, Vector2i(2, 2), 100, 10)
	var events := resolver.resolve_tick(state, {0: MoveController.new(Vector2i(0, -1))})
	_check(agent.position == Vector2i(2, 2), "перемещение: в стену войти нельзя")
	_check(agent.energy == 7, "перемещение: стоимость попытки в стену списана")
	_check(_has_event(events, "move_blocked", "reason", "wall"), "перемещение: событие блокировки стеной")

	config = _make_config(7, 7, 2, 0, 10)
	resolver.config = config
	state = _make_state(config, 1)
	var leaving := _add_agent(state, 0, Vector2i(2, 2), 100, 10)
	var entering := _add_agent(state, 1, Vector2i(3, 2), 100, 10)
	events = resolver.resolve_tick(state, {
		0: MoveController.new(Vector2i(-1, 0)),
		1: MoveController.new(Vector2i(-1, 0)),
	})
	_check(leaving.position == Vector2i(1, 2), "перемещение: персонаж может уйти со своей клетки")
	_check(entering.position == Vector2i(3, 2), "перемещение: нельзя войти в клетку, занятую в начале фазы")
	_check(_has_event(events, "move_blocked", "reason", "occupied"), "перемещение: событие блокировки занятой клеткой")

	config = _make_config(7, 7, 2, 0, 10)
	resolver.config = config
	var first_positions := _run_conflict(resolver, config, 123, false)
	var second_positions := _run_conflict(resolver, config, 123, false)
	_check(first_positions == second_positions, "перемещение: конфликт детерминирован по seed")

	var state_conflict := _make_state(config, 123)
	var mover_a := _add_agent(state_conflict, 0, Vector2i(1, 1), 100, 10)
	var mover_b := _add_agent(state_conflict, 1, Vector2i(3, 1), 100, 10)
	events = resolver.resolve_tick(state_conflict, {
		0: MoveController.new(Vector2i(1, 0)),
		1: MoveController.new(Vector2i(-1, 0)),
	})
	var winner_count := (1 if mover_a.position == Vector2i(2, 1) else 0) + (1 if mover_b.position == Vector2i(2, 1) else 0)
	_check(winner_count == 1, "перемещение: при конфликте проходит ровно одна заявка")
	var loser: AgentState = mover_b if mover_a.position == Vector2i(2, 1) else mover_a
	var loser_start := Vector2i(3, 1) if loser.id == 1 else Vector2i(1, 1)
	_check(loser.position == loser_start, "перемещение: проигравший остаётся на месте")
	_check(loser.energy == 7, "перемещение: проигравший конфликт теряет энергию за попытку")
	_check(_has_event(events, "move_blocked", "reason", "collision"), "перемещение: событие конфликта")
	var move_events := 0
	for event in events:
		if event.get("type", "") == "move":
			move_events += 1
	_check(move_events == 1, "перемещение: ровно одно событие move при конфликте")


func _test_7_food() -> void:
	var config := _make_config(5, 5, 1, 2, 10)
	var resolver := TurnResolver.new()
	resolver.config = config
	var state := _make_state(config, 1)
	var agent := _add_agent(state, 0, Vector2i(2, 2), 100, 50)
	state.food[Vector2i(2, 2)] = true
	state.food[Vector2i(0, 0)] = true
	var events := resolver.resolve_tick(state, {0: WaitController.new()})
	_check(agent.energy == 74, "еда: съеденная еда восстанавливает энергию после базового расхода")
	_check(not state.food.has(Vector2i(2, 2)), "еда: съеденная еда исчезает")
	_check(state.food.size() == 2, "еда: количество еды восстанавливается до food_count")
	_check(not state.food.has(Vector2i(2, 2)), "еда: новая еда не появляется на персонаже")
	_check(_has_event(events, "eat", "", ""), "еда: событие поедания")

	config = _make_config(2, 2, 4, 5, 10)
	resolver.config = config
	state = _make_state(config, 1)
	var positions := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	var controllers: Dictionary = {}
	for i in range(4):
		_add_agent(state, i, positions[i], 100, 10)
		controllers[i] = WaitController.new()
	resolver.resolve_tick(state, controllers)
	_check(state.food.is_empty(), "еда: при отсутствии свободных клеток еда не создаётся")
	for pos in state.food.keys():
		_check(not state.is_occupied_by_agent(pos), "еда: еда не появляется поверх персонажей")

	config = _make_config(2, 2, 1, 5, 10)
	resolver.config = config
	state = _make_state(config, 1)
	_add_agent(state, 0, Vector2i(0, 0), 100, 10)
	resolver.resolve_tick(state, {0: WaitController.new()})
	_check(state.food.size() == 3, "еда: создаётся столько еды, сколько есть свободных клеток")


func _test_8_controller_isolation() -> void:
	var config := _make_config(5, 5, 1, 0, 10)
	var resolver := TurnResolver.new()
	resolver.config = config
	var state := _make_state(config, 1)
	var agent := _add_agent(state, 0, Vector2i(2, 2), 100, 10)
	var events := resolver.resolve_tick(state, {0: InvalidReturnController.new()})
	_check(agent.energy == 9, "изоляция: при ошибке контроллера действие заменено на wait")
	_check(_has_event(events, "invalid_action", "", ""), "изоляция: некорректное действие залогировано")
	_check(agent.alive, "изоляция: матч продолжается после ошибки контроллера")

	var conflict_config := _make_config(7, 7, 2, 0, 10)
	var conflict_resolver := TurnResolver.new()
	conflict_resolver.config = conflict_config
	var clean_positions := _run_conflict(conflict_resolver, conflict_config, 777, false)
	var rng_positions := _run_conflict(conflict_resolver, conflict_config, 777, true)
	_check(clean_positions == rng_positions, "изоляция: вызовы rng контроллера не меняют исход столкновений")

	var map_config := _make_config(15, 15, 2, 10, 5)
	map_config.wall_density = 0.15
	var session_a := MatchSession.new()
	session_a.start(map_config, [
		{"name": "wait_a", "controller": WaitController.new()},
		{"name": "wait_b", "controller": WaitController.new()},
	], 99)
	var session_b := MatchSession.new()
	session_b.start(map_config, [
		{"name": "rng_a", "controller": RngWaitController.new()},
		{"name": "rng_b", "controller": RngWaitController.new()},
	], 99)
	for i in range(3):
		session_a.step()
		session_b.step()
	_check(session_a.state.grid.walls == session_b.state.grid.walls, "изоляция: rng контроллера не меняет карту")
	_check(_sorted_food_keys(session_a.state.food) == _sorted_food_keys(session_b.state.food), "изоляция: rng контроллера не меняет еду")
	_check(_positions_equal(_agent_positions(session_a.state), _agent_positions(session_b.state)), "изоляция: rng контроллера не меняет позиции")


func _test_9_replay() -> void:
	var config := _make_config(15, 15, 3, 8, 20)
	config.wall_density = 0.1
	var specs: Array = [
		{"name": "random", "script": "res://controllers/bot_random.gd"},
		{"name": "greedy", "script": "res://controllers/bot_greedy.gd"},
		{"name": "cautious", "script": "res://controllers/bot_cautious.gd"},
	]
	var recorder := MatchRecorder.new()
	var original_result := MatchRunner.run_headless(config, specs, 12345, recorder)
	var record_path := "user://test_survival_record.json"
	var save_error := recorder.save(record_path)
	_check(save_error == OK, "воспроизведение: запись матча сохранена")
	var loaded := MatchRecorder.load_record(record_path)
	_check(not loaded.is_empty(), "воспроизведение: запись матча загружена")

	var replay_config := _config_from_record(loaded)
	var actions_by_agent: Dictionary = {}
	var turns: Array = loaded.get("turns", [])
	for turn_value in turns:
		var turn: Dictionary = turn_value
		var tick := int(turn.get("tick", 0))
		var turn_actions: Dictionary = turn.get("actions", {})
		for key in turn_actions.keys():
			var agent_id := int(key)
			if not actions_by_agent.has(agent_id):
				actions_by_agent[agent_id] = {}
			actions_by_agent[agent_id][tick] = _action_from_record(turn_actions[key])

	var replay_specs: Array = []
	var start_positions: Array = []
	var lineup: Array = loaded.get("lineup", [])
	for entry_value in lineup:
		var entry: Dictionary = entry_value
		var agent_id := int(entry.get("agent_id", replay_specs.size()))
		var replay_controller := ReplayController.new()
		replay_controller.turns_actions = actions_by_agent.get(agent_id, {})
		replay_specs.append({
			"name": str(entry.get("controller", "replay")),
			"script": "res://controllers/replay_controller.gd",
			"controller": replay_controller,
		})
		var start_value: Variant = entry.get("start", null)
		if start_value is Array and start_value.size() >= 2:
			start_positions.append(Vector2i(int(start_value[0]), int(start_value[1])))

	var replay_session := MatchSession.new()
	replay_session.start(replay_config, replay_specs, int(loaded.get("seed", 1)), start_positions)
	var replay_events: Array = []
	while not replay_session.finished:
		var step_events := replay_session.step()
		for event in step_events:
			replay_events.append(MatchRecorder._to_json_value(event))
	var replay_result := replay_session.result()

	var original_events: Array = []
	var recorded_turns: Array = recorder.record.get("turns", [])
	for turn_value in recorded_turns:
		var turn: Dictionary = turn_value
		var turn_events: Array = turn.get("events", [])
		for event in turn_events:
			original_events.append(event)
	_check(JSON.stringify(original_events) == JSON.stringify(replay_events), "воспроизведение: события совпадают с записью")

	_check(int(original_result.ticks_played) == int(replay_result.ticks_played), "воспроизведение: число ходов совпадает")
	_check(JSON.stringify(MatchRecorder._to_json_value(original_result.survived_ticks)) == JSON.stringify(MatchRecorder._to_json_value(replay_result.survived_ticks)), "воспроизведение: survived_ticks совпадает")
	_check(JSON.stringify(MatchRecorder._to_json_value(original_result.alive_at_end)) == JSON.stringify(MatchRecorder._to_json_value(replay_result.alive_at_end)), "воспроизведение: alive_at_end совпадает")
	_check(JSON.stringify(MatchRecorder._to_json_value(original_result.final_health)) == JSON.stringify(MatchRecorder._to_json_value(replay_result.final_health)), "воспроизведение: здоровье в конце совпадает")
	_check(JSON.stringify(MatchRecorder._to_json_value(original_result.attacks_successful)) == JSON.stringify(MatchRecorder._to_json_value(replay_result.attacks_successful)), "воспроизведение: атаки совпадают")
	_check(JSON.stringify(MatchRecorder._to_json_value(original_result.kills)) == JSON.stringify(MatchRecorder._to_json_value(replay_result.kills)), "воспроизведение: убийства совпадают")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(record_path))


func _test_10_tournament() -> void:
	var default_config := TournamentConfig.load_file("res://tournament/default_tournament.json")
	_check(default_config.validate().is_empty(), "турнир: конфигурация по умолчанию валидна")

	var tconfig := TournamentConfig.new()
	tconfig.controllers = [
		{"name": "random", "script": "res://controllers/bot_random.gd"},
		{"name": "greedy", "script": "res://controllers/bot_greedy.gd"},
		{"name": "cautious", "script": "res://controllers/bot_cautious.gd"},
		{"name": "student", "script": "res://controllers/controller.gd"},
	]
	tconfig.seeds = [1, 2]
	tconfig.matches_per_seed = 2
	tconfig.lineup_size = 4
	tconfig.max_ticks = 20
	tconfig.record_matches = true
	_check(tconfig.validate().is_empty(), "турнир: тестовая конфигурация валидна")

	var output_dir := "user://test_tournament_results"
	var runner := TournamentRunner.new()
	var results := runner.run(tconfig, output_dir)
	_check(results != null, "турнир: результаты сформированы")
	_check(results.rows.size() == 4, "турнир: строка на каждого участника")
	var names: Dictionary = {}
	for row_value in results.rows:
		var row: Dictionary = row_value
		var name := str(row.get("name", ""))
		names[name] = true
		_check(int(row.get("matches", 0)) == 4, "турнир: метрики усреднены по всем матчам участника (" + name + ")")
		_check(float(row.get("avg_survival", -1.0)) >= 0.0, "турнир: avg_survival рассчитан (" + name + ")")
		_check(float(row.get("full_limit_rate", -1.0)) >= 0.0 and float(row.get("full_limit_rate", 2.0)) <= 1.0, "турнир: full_limit_rate в диапазоне (" + name + ")")
	for expected_name in ["random", "greedy", "cautious", "student"]:
		_check(names.has(expected_name), "турнир: участник " + expected_name + " присутствует в сводке")

	var sorted := results.sorted_rows()
	_check(sorted.size() == 4, "турнир: сортировка возвращает все строки")
	var order_ok := true
	for i in range(1, sorted.size()):
		var prev: Dictionary = sorted[i - 1]
		var current: Dictionary = sorted[i]
		if float(prev.get("avg_survival", 0.0)) < float(current.get("avg_survival", 0.0)):
			order_ok = false
		elif is_equal_approx(float(prev.get("avg_survival", 0.0)), float(current.get("avg_survival", 0.0))):
			if float(prev.get("full_limit_rate", 0.0)) < float(current.get("full_limit_rate", 0.0)):
				order_ok = false
			elif is_equal_approx(float(prev.get("full_limit_rate", 0.0)), float(current.get("full_limit_rate", 0.0))):
				if float(prev.get("avg_remaining_health", 0.0)) < float(current.get("avg_remaining_health", 0.0)):
					order_ok = false
	_check(order_ok, "турнир: строки отсортированы по метрикам")

	var csv_path := output_dir.path_join("results.csv")
	_check(FileAccess.file_exists(csv_path), "турнир: CSV сохранён")
	if FileAccess.file_exists(csv_path):
		var header := FileAccess.get_file_as_string(csv_path).split("\n")[0].strip_edges()
		_check(header == "name,matches,avg_survival,full_limit_rate,avg_remaining_health,avg_attacks,avg_kills", "турнир: заголовок CSV корректен")
	for seed_value in [1, 2]:
		for index in range(2):
			var match_path := output_dir.path_join("matches").path_join("match_%d_%d.json" % [seed_value, index])
			_check(FileAccess.file_exists(match_path), "турнир: запись матча сохранена: " + match_path)


func _make_config(width: int, height: int, agents: int, food: int, max_ticks: int) -> SurvivalConfig:
	var config := SurvivalConfig.new()
	config.width = width
	config.height = height
	config.agents_count = agents
	config.food_count = food
	config.max_ticks = max_ticks
	config.wall_density = 0.0
	return config


func _make_state(config: SurvivalConfig, seed_value: int) -> GameState:
	var state := GameState.new()
	state.config = config
	state.grid = Grid.new(config.width, config.height)
	state.streams = RngStreams.new(seed_value)
	state.tick = 0
	state.agents = {}
	state.food = {}
	return state


func _add_agent(state: GameState, id: int, pos: Vector2i, health: int = 100, energy: int = 60) -> AgentState:
	var agent := AgentState.new()
	agent.id = id
	agent.position = pos
	agent.health = health
	agent.energy = energy
	agent.alive = true
	agent.survived_ticks = -1
	state.agents[id] = agent
	return agent


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _has_event(events: Array, type_name: String, key: String, value: Variant) -> bool:
	for event_value in events:
		if not (event_value is Dictionary):
			continue
		var event: Dictionary = event_value
		if str(event.get("type", "")) != type_name:
			continue
		if key != "" and event.get(key, null) != value:
			continue
		return true
	return false


func _agent_positions(state: GameState) -> Dictionary:
	var result: Dictionary = {}
	var ids: Array = state.agents.keys()
	ids.sort()
	for id in ids:
		var agent: AgentState = state.agents[id]
		result[int(id)] = agent.position
	return result


func _positions_equal(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for key in a.keys():
		if not b.has(key) or a[key] != b[key]:
			return false
	return true


func _sorted_food_keys(food: Dictionary) -> Array:
	var result: Array = []
	for pos in food.keys():
		result.append(pos)
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y != b.y:
			return a.y < b.y
		return a.x < b.x
	)
	return result


func _is_connected(grid: Grid) -> bool:
	var start := Vector2i(-1, -1)
	for y in range(grid.height):
		for x in range(grid.width):
			if grid.is_floor(Vector2i(x, y)):
				start = Vector2i(x, y)
				break
		if start.x >= 0:
			break
	if start.x < 0:
		return false
	var visited: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for neighbor in grid.passable_neighbors(current):
			if not visited.has(neighbor):
				visited[neighbor] = true
				queue.append(neighbor)
	for cell in grid.floor_cells():
		if not visited.has(cell):
			return false
	return true


func _run_conflict(resolver: TurnResolver, config: SurvivalConfig, seed_value: int, use_rng: bool) -> Dictionary:
	var state := _make_state(config, seed_value)
	_add_agent(state, 0, Vector2i(1, 1), 100, 10)
	_add_agent(state, 1, Vector2i(3, 1), 100, 10)
	var controller_a: SurvivalController
	var controller_b: SurvivalController
	if use_rng:
		controller_a = RngMoveController.new(Vector2i(1, 0))
		controller_b = RngMoveController.new(Vector2i(-1, 0))
	else:
		controller_a = MoveController.new(Vector2i(1, 0))
		controller_b = MoveController.new(Vector2i(-1, 0))
	controller_a.reset(0, 111)
	controller_b.reset(1, 222)
	resolver.resolve_tick(state, {0: controller_a, 1: controller_b})
	return _agent_positions(state)


func _config_from_record(record: Dictionary) -> SurvivalConfig:
	var result := SurvivalConfig.new()
	var config_data: Dictionary = record.get("config", {})
	var int_fields := [
		"width", "height", "agents_count", "food_count", "max_health", "start_health",
		"max_energy", "start_energy", "vision_radius", "max_ticks", "base_energy_cost",
		"move_energy_cost", "food_energy", "starvation_damage", "attack_damage",
	]
	for field in int_fields:
		if config_data.has(field):
			result.set(field, int(config_data[field]))
	if config_data.has("wall_density"):
		result.wall_density = float(config_data["wall_density"])
	return result


func _action_from_record(data: Dictionary) -> Dictionary:
	var action_type := str(data.get("type", "wait"))
	if action_type == "move":
		var direction: Variant = data.get("direction", null)
		if direction is Array and direction.size() >= 2:
			return {"type": "move", "direction": Vector2i(int(direction[0]), int(direction[1]))}
		return {"type": "wait"}
	if action_type == "attack":
		return {"type": "attack", "target_id": int(data.get("target_id", -1))}
	return {"type": "wait"}

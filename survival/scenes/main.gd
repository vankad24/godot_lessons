class_name Main
extends Node2D

enum Mode { PLAY, REPLAY, TOURNAMENT }

const DEFAULT_CONFIG_PATH := "res://config/default_config.tres"
const STUDENT_CONTROLLER_PATH := "res://controllers/controller.gd"
const MIN_ZOOM := 0.5
const MAX_ZOOM := 4.0
const ZOOM_STEP := 1.12
const BOT_CONTROLLERS: Array[Dictionary] = [
	{"name": "random", "script": "res://controllers/bot_random.gd"},
	{"name": "greedy", "script": "res://controllers/bot_greedy.gd"},
	{"name": "cautious", "script": "res://controllers/bot_cautious.gd"},
]

@onready var arena: Arena = $Arena
@onready var hud: Hud = $UI/Hud
@onready var camera: Camera2D = $Camera2D

var config: SurvivalConfig
var session: MatchSession
var play_timer: Timer
var ticks_per_second: float = 5.0
var current_seed: int = 1
var mode: int = Mode.PLAY

var _record_path: String = ""
var _replay_path: String = ""
var _tournament_config_path: String = "res://tournament/default_tournament.json"
var _output_dir: String = "user://results"
var _recorder: MatchRecorder
var _dragging: bool = false


func _ready() -> void:
	var loaded_config: Variant = load(DEFAULT_CONFIG_PATH)
	if loaded_config is SurvivalConfig:
		config = loaded_config.duplicate()
	else:
		config = SurvivalConfig.new()

	play_timer = Timer.new()
	play_timer.one_shot = false
	play_timer.wait_time = 1.0 / ticks_per_second
	add_child(play_timer)
	play_timer.timeout.connect(_on_play_timer_timeout)

	hud.play_pressed.connect(_on_play_pressed)
	hud.pause_pressed.connect(_on_pause_pressed)
	hud.step_pressed.connect(_on_step_pressed)
	hud.restart_pressed.connect(_on_restart_pressed)
	hud.speed_changed.connect(_on_speed_changed)

	var args := _parse_args()
	_apply_args(args)

	if mode == Mode.TOURNAMENT:
		_run_tournament()
		return
	if mode == Mode.REPLAY:
		_start_replay(_replay_path)
		return
	_start_new_match(current_seed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse_event.pressed
			if _dragging:
				get_viewport().set_input_as_handled()
			return
		if mouse_event.pressed:
			if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom_camera_at(mouse_event.position, ZOOM_STEP)
				get_viewport().set_input_as_handled()
			elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_camera_at(mouse_event.position, 1.0 / ZOOM_STEP)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var motion_event: InputEventMouseMotion = event
		if camera != null:
			camera.position -= motion_event.relative / camera.zoom.x
		get_viewport().set_input_as_handled()


func _zoom_camera_at(screen_pos: Vector2, factor: float) -> void:
	if camera == null:
		return
	var current_zoom := camera.zoom.x
	var new_zoom := clampf(current_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(new_zoom, current_zoom):
		return
	var viewport_size := get_viewport_rect().size
	var offset := screen_pos - viewport_size * 0.5
	var world_before := camera.position + offset / current_zoom
	camera.zoom = Vector2(new_zoom, new_zoom)
	camera.position = world_before - offset / new_zoom


func _reset_camera() -> void:
	if camera == null or session == null or session.config == null:
		return
	camera.zoom = Vector2.ONE
	camera.position = Vector2(
		float(session.config.width) * float(Arena.CELL_SIZE) * 0.5,
		float(session.config.height) * float(Arena.CELL_SIZE) * 0.5
	)


func _parse_args() -> Dictionary:
	return CliArgs.parse(OS.get_cmdline_user_args())


func _apply_args(args: Dictionary) -> void:
	current_seed = int(args.get("seed", 1))
	_record_path = str(args.get("record", ""))
	_replay_path = str(args.get("replay", ""))
	var config_path := str(args.get("config", ""))
	if config_path != "":
		_tournament_config_path = config_path
	var output := str(args.get("output", ""))
	if output != "":
		_output_dir = output
	var mode_string := str(args.get("mode", "play"))
	match mode_string:
		"replay":
			mode = Mode.REPLAY
		"tournament":
			mode = Mode.TOURNAMENT
		_:
			mode = Mode.PLAY


func _run_tournament() -> void:
	var tconfig := TournamentConfig.load_file(_tournament_config_path)
	var errors := tconfig.validate()
	if not errors.is_empty():
		for error in errors:
			push_error("Турнир: " + error)
		get_tree().quit(1)
		return
	var runner := TournamentRunner.new()
	var results := runner.run(tconfig, _output_dir)
	results.print_summary()
	get_tree().quit()


func _start_new_match(seed_value: int) -> void:
	if play_timer != null:
		play_timer.stop()
	current_seed = seed_value
	_recorder = null
	hud.hide_result()

	var specs: Array = []
	specs.append({"name": "student", "script": STUDENT_CONTROLLER_PATH})
	var bots_needed := maxi(0, config.agents_count - 1)
	for i in range(bots_needed):
		specs.append(BOT_CONTROLLERS[i % BOT_CONTROLLERS.size()].duplicate())

	session = MatchSession.new()
	session.start(config, specs, seed_value)
	if session.state == null:
		push_error("Main: не удалось запустить матч")
		return
	arena.setup(session.state)
	_reset_camera()
	hud.set_tick(session.state.tick, session.config.max_ticks)
	hud.set_playing(false)

	if _record_path != "":
		_recorder = MatchRecorder.new()
		_recorder.start(session.config, seed_value, session.record_lineup())

	_on_play_pressed()


func _step_once() -> void:
	if session == null or session.finished:
		return
	var tick_index := session.state.tick
	var events := session.step()
	arena.render(session.state)
	hud.set_tick(session.state.tick, session.config.max_ticks)
	if _recorder != null:
		_recorder.record_turn(tick_index, session.state, session.last_actions, events)
	if session.finished:
		if _recorder != null:
			var result := session.result()
			_recorder.finish(result)
			if _record_path != "":
				var err := _recorder.save(_record_path)
				if err != OK:
					push_error("Main: не удалось сохранить запись %s (код %d)" % [_record_path, err])
			_recorder = null
		_finish_match()


func _on_play_pressed() -> void:
	if session == null or session.finished:
		return
	if play_timer.is_stopped():
		play_timer.wait_time = 1.0 / ticks_per_second
		play_timer.start()
	hud.set_playing(true)


func _on_pause_pressed() -> void:
	if play_timer != null:
		play_timer.stop()
	hud.set_playing(false)


func _on_step_pressed() -> void:
	if play_timer != null:
		play_timer.stop()
	hud.set_playing(false)
	_step_once()


func _on_restart_pressed() -> void:
	if play_timer != null:
		play_timer.stop()
	if mode == Mode.REPLAY and _replay_path != "":
		_start_replay(_replay_path)
	else:
		_start_new_match(current_seed)


func _on_speed_changed(value: float) -> void:
	ticks_per_second = clampf(value, 0.5, 20.0)
	if play_timer != null:
		play_timer.wait_time = 1.0 / ticks_per_second


func _on_play_timer_timeout() -> void:
	_step_once()
	if session != null and session.finished and play_timer != null:
		play_timer.stop()


func _finish_match() -> void:
	if play_timer != null:
		play_timer.stop()
	hud.set_playing(false)
	if session != null:
		hud.show_result(session.result())


func _start_replay(path: String) -> void:
	if play_timer != null:
		play_timer.stop()
	if path == "":
		push_error("Main: не указан путь к записи для воспроизведения")
		return
	var record := MatchRecorder.load_record(path)
	if record.is_empty():
		return

	var replay_config := _config_from_record(record)
	var actions_by_agent: Dictionary = {}
	var turns: Variant = record.get("turns", [])
	if turns is Array:
		for turn_value in turns:
			if not (turn_value is Dictionary):
				continue
			var turn: Dictionary = turn_value
			var tick := int(turn.get("tick", 0))
			var turn_actions: Variant = turn.get("actions", {})
			if not (turn_actions is Dictionary):
				continue
			var actions_dict: Dictionary = turn_actions
			for key in actions_dict.keys():
				var agent_id := int(key)
				if not actions_by_agent.has(agent_id):
					actions_by_agent[agent_id] = {}
				var action_value: Variant = actions_dict[key]
				if action_value is Dictionary:
					actions_by_agent[agent_id][tick] = _action_from_record(action_value)

	var specs: Array = []
	var start_positions: Array = []
	var lineup: Variant = record.get("lineup", [])
	if lineup is Array:
		for entry_value in lineup:
			if not (entry_value is Dictionary):
				continue
			var entry: Dictionary = entry_value
			var agent_id := int(entry.get("agent_id", specs.size()))
			var controller := ReplayController.new()
			controller.turns_actions = actions_by_agent.get(agent_id, {})
			specs.append({
				"name": str(entry.get("controller", "replay")),
				"script": str(entry.get("script_path", "res://controllers/replay_controller.gd")),
				"controller": controller,
			})
			var start_value: Variant = entry.get("start", null)
			if start_value is Array and start_value.size() >= 2:
				start_positions.append(Vector2i(int(start_value[0]), int(start_value[1])))

	session = MatchSession.new()
	session.start(replay_config, specs, int(record.get("seed", 1)), start_positions)
	if session.state == null:
		push_error("Main: не удалось запустить воспроизведение")
		return
	_recorder = null
	current_seed = int(record.get("seed", 1))
	arena.setup(session.state)
	_reset_camera()
	hud.hide_result()
	hud.set_tick(session.state.tick, session.config.max_ticks)
	hud.set_playing(false)
	_on_play_pressed()


func _config_from_record(record: Dictionary) -> SurvivalConfig:
	var result := SurvivalConfig.new()
	var config_data: Variant = record.get("config", {})
	if not (config_data is Dictionary):
		return result
	var data: Dictionary = config_data
	var int_fields := [
		"width", "height", "agents_count", "food_count", "max_health", "start_health",
		"max_energy", "start_energy", "vision_radius", "max_ticks", "base_energy_cost",
		"move_energy_cost", "food_energy", "starvation_damage", "attack_damage",
	]
	for field in int_fields:
		if data.has(field):
			result.set(field, int(data[field]))
	if data.has("wall_density"):
		result.wall_density = float(data["wall_density"])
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

class_name Hud
extends Control

signal play_pressed
signal pause_pressed
signal step_pressed
signal restart_pressed
signal speed_changed(ticks_per_second: float)

@onready var tick_label: Label = $TopBar/TickLabel
@onready var speed_label: Label = $TopBar/SpeedLabel
@onready var speed_slider: HSlider = $TopBar/SpeedSlider
@onready var play_button: Button = $Controls/PlayButton
@onready var pause_button: Button = $Controls/PauseButton
@onready var step_button: Button = $Controls/StepButton
@onready var restart_button: Button = $Controls/RestartButton
@onready var result_label: Label = $ResultLabel


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	pause_button.pressed.connect(_on_pause_pressed)
	step_button.pressed.connect(_on_step_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	speed_slider.value_changed.connect(_on_speed_changed)
	result_label.visible = false
	_update_speed_label(speed_slider.value)


func set_tick(tick: int, max_ticks: int) -> void:
	tick_label.text = "Ход: %d / %d" % [tick, max_ticks]


func set_playing(playing: bool) -> void:
	play_button.disabled = playing
	pause_button.disabled = not playing


func show_result(result: MatchResult) -> void:
	if result == null:
		return
	var lines: Array[String] = []
	lines.append("Матч завершён")
	lines.append("Сыграно ходов: %d" % result.ticks_played)
	var ids: Array = result.survived_ticks.keys()
	ids.sort()
	for id in ids:
		var agent_id := int(id)
		var survived := int(result.survived_ticks[id])
		var alive := bool(result.alive_at_end.get(id, false))
		var state_text := "жив" if alive else "погиб"
		lines.append("Персонаж %d (%s): %d ходов" % [agent_id, state_text, survived])
	result_label.text = "\n".join(lines)
	result_label.visible = true


func hide_result() -> void:
	result_label.visible = false


func _update_speed_label(value: float) -> void:
	speed_label.text = "Скорость: %.1f ходов/с" % value


func _on_play_pressed() -> void:
	play_pressed.emit()


func _on_pause_pressed() -> void:
	pause_pressed.emit()


func _on_step_pressed() -> void:
	step_pressed.emit()


func _on_restart_pressed() -> void:
	restart_pressed.emit()


func _on_speed_changed(value: float) -> void:
	_update_speed_label(value)
	speed_changed.emit(value)

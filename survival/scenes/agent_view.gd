class_name AgentView
extends Node2D

const SLIME_TEXTURE := preload("res://assets/RogueSlime32x32.png")
const PLAYER_TEXTURE := preload("res://assets/RoguePlayer_48x48.png")
const SLIME_REGION := Rect2(0, 128, 32, 32)
const PLAYER_REGION := Rect2(0, 0, 48, 48)

@onready var body: Sprite2D = $Body
@onready var health_bar: ProgressBar = $HealthBar
@onready var energy_bar: ProgressBar = $EnergyBar
@onready var id_label: Label = $IdLabel


func setup(agent: AgentState, _color: Color) -> void:
	_apply_sprite(agent)
	update_view(agent)


func update_view(agent: AgentState) -> void:
	visible = agent.alive
	if health_bar != null:
		health_bar.max_value = 100.0
		health_bar.value = clampf(float(agent.health), 0.0, 100.0)
	if energy_bar != null:
		energy_bar.max_value = 100.0
		energy_bar.value = clampf(float(agent.energy), 0.0, 100.0)
	if id_label != null:
		id_label.text = str(agent.id)


func _apply_sprite(agent: AgentState) -> void:
	if body == null:
		return
	if _is_student(agent):
		body.texture = PLAYER_TEXTURE
		body.region_rect = PLAYER_REGION
	else:
		body.texture = SLIME_TEXTURE
		body.region_rect = SLIME_REGION


func _is_student(agent: AgentState) -> bool:
	var controller_name := agent.controller_name.to_lower()
	if controller_name.contains("student"):
		return true
	return controller_name == "" and agent.id == 0

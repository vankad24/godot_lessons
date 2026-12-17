extends Character
class_name Player


@onready var step_player: AudioStreamPlayer = $StepPlayer
@onready var jump_player: AudioStreamPlayer = $JumpPlayer
@onready var land_player: AudioStreamPlayer = $LandPlayer
@onready var camera: Camera2D = $Camera2D
@onready var feet_marker = $FeetMarker

func get_feet_position():
	return feet_marker.global_position


func _ready() -> void:
	super._ready()
	speed = sm.new_stat(300.0, 0.0)
	sliding_speed = sm.new_stat(1.0, 1.0)
	jump_velocity = sm.new_stat(400.0, 0.0)
	gravity_scale = sm.new_stat(1.0, 0.0)
	wall_slide_speed = sm.new_stat(70.0, 1.0)
	max_jumps = sm.new_stat(2.0, 1.0)
	max_health = sm.new_stat(5.0, 1.0)
	current_health = max_health.value

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	if Input.is_action_just_pressed(&"run"):
		speed.modify(&"run", 1.5, StatModifier.Op.MULT)
	elif Input.is_action_just_released(&"run"):
		speed.remove_modifier(&"run")
	
	move_and_slide()


func _on_hitbox_area_entered(area: Area2D) -> void:
	pass

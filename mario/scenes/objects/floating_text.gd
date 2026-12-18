class_name FloatingText
extends Node2D

@export var rise_distance: float = 32.0
@export var duration: float = 0.9
@export_range(0.0, 1.0) var fade_start: float = 0.55
@export var text: String = "":
	set(value):
		text = value
		if is_node_ready():
			label.text = text

@onready var label: Label = $Label


func _ready() -> void:
	label.text = text


func start() -> void:
	var target_position: Vector2 = position + Vector2(0.0, -rise_distance)
	var fade_duration: float = maxf(duration * (1.0 - fade_start), 0.001)
	var tween := create_tween().set_parallel(true)
	var rise_tween := tween.tween_property(self, "position", target_position, duration)
	rise_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, fade_duration).set_delay(duration * fade_start)
	tween.chain().tween_callback(queue_free)

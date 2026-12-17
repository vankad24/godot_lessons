class_name Pickup
extends RigidBody2D

signal collected(data: ItemData, player: Player)

@export var data: ItemData

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area: Area2D = $Area2D
@onready var collision_shape: CollisionShape2D = $Area2D/CollisionShape2D
@onready var object_shape: CollisionShape2D = $CollisionShape2D

var _collected := false


func _ready() -> void:
	if data == null:
		push_warning("Pickup has no ItemData assigned")
		return
	sprite.scale = data.scale
	area.scale = data.scale
	object_shape.scale = data.scale
	if data.shape != null:
		collision_shape.shape = data.shape
		object_shape.shape = data.object_shape
	if data.sprite_frames != null:
		sprite.sprite_frames = data.sprite_frames
		var animation_name := &"default"
		if not data.sprite_frames.has_animation(animation_name):
			var names := data.sprite_frames.get_animation_names()
			if not names.is_empty():
				animation_name = StringName(names[0])
			else:
				animation_name = &""
		if not animation_name.is_empty():
			sprite.play(animation_name)


func _on_body_entered(body: Node2D) -> void:
	if _collected or data == null or not body is Player:
		return
	_collected = true
	var player := body as Player
	data.apply(player)
	collected.emit(data, player)
	player.pickup_player.play()
	queue_free()

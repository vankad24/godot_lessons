extends Node2D

const PICKUP_SCENE: PackedScene = preload("res://scenes/items/pickup.tscn")

const items: Array[ItemData] = [
	preload("res://scripts/items/resources/Apple.tres"),
	preload("res://scripts/items/resources/Bananas.tres"),
	preload("res://scripts/items/resources/Cherries.tres"),
	preload("res://scripts/items/resources/Kiwi.tres"),
	preload("res://scripts/items/resources/Melon.tres"),
	preload("res://scripts/items/resources/Orange.tres"),
	preload("res://scripts/items/resources/Pineapple.tres"),
	preload("res://scripts/items/resources/Strawberry.tres"),
	preload("res://scripts/items/resources/heart.tres"),
]

@export var min_spawn_velocity := Vector2(-120.0, -320.0)
@export var max_spawn_velocity := Vector2(120.0, -180.0)
@export var max_spawn_angular_velocity := 360.0

@onready var sprite := $AnimatedSprite2D

var _activated := false


func _ready() -> void:
	sprite.play("default")


func activate(_player: Player):
	if _activated:
		return
	_activated = true

	var item: ItemData = items.pick_random()
	var parent := _get_spawn_parent()
	var spawn_position := global_position
	print(item)

	var pickup := PICKUP_SCENE.instantiate() as Pickup
	pickup.data = item
	parent.add_child(pickup)
	pickup.global_position = spawn_position
	pickup.linear_velocity = Vector2(
		randf_range(min_spawn_velocity.x, max_spawn_velocity.x),
		randf_range(min_spawn_velocity.y, max_spawn_velocity.y)
	)
	pickup.angular_velocity = deg_to_rad(randf_range(-max_spawn_angular_velocity, max_spawn_angular_velocity))
	queue_free()


func _get_spawn_parent() -> Node:
	var fallback := get_parent()
	var node := fallback
	while node != null:
		if not node is Node2D:
			return node
		if (node as Node2D).global_transform.get_scale().is_equal_approx(Vector2.ONE):
			return node
		node = node.get_parent()
	return fallback


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body is Player:
		activate(body)

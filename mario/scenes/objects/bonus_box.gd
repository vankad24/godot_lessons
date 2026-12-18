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

const BREAK_DURATION: float = 0.5
const SHARD_VELOCITIES: Dictionary = {
	"ShardTL": Vector2(-40.0, -80.0),
	"ShardTR": Vector2(40.0, -80.0),
	"ShardBL": Vector2(-50.0, -40.0),
	"ShardBR": Vector2(50.0, -40.0),
}

@export var min_spawn_velocity := Vector2(-120.0, -320.0)
@export var max_spawn_velocity := Vector2(120.0, -180.0)
@export var max_spawn_angular_velocity := 360.0

@onready var sprite := $AnimatedSprite2D
@onready var shards: Node2D = $Shards

var _activated := false


func _ready() -> void:
	sprite.play("default")
	shards.visible = false


func activate(_player: Player):
	if _activated:
		return
	_activated = true

	_spawn_pickup()
	_play_break_animation()


func _spawn_pickup() -> void:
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


func _play_break_animation() -> void:
	sprite.visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	$Area2D/CollisionShape2D.set_deferred("disabled", true)
	shards.visible = true

	for child in shards.get_children():
		var shard := child as BonusBoxShard
		if shard == null:
			continue
		var base_velocity: Vector2 = SHARD_VELOCITIES.get(String(shard.name), Vector2.ZERO)
		var initial_velocity: Vector2 = base_velocity + Vector2(
			randf_range(-15.0, 15.0),
			randf_range(-20.0, 20.0)
		)
		var spin: float = randf_range(6.0, 10.0) * signf(initial_velocity.x)
		shard.launch(initial_velocity, spin)

	await get_tree().create_timer(BREAK_DURATION).timeout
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

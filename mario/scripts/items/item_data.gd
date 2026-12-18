class_name ItemData
extends Resource

@export var id: StringName = &""
## Масштаб спрайта и коллизий: RigidBody2D сбрасывает собственный scale.
@export var scale: Vector2 = Vector2.ONE

@export_group("Visual")
@export var sprite_frames: SpriteFrames

@export_group("Collision")
@export var shape: Shape2D
@export var object_shape: Shape2D

@export_group("Effect")
@export var effect: ItemEffect


func apply(player: Player) -> void:
	if effect != null:
		effect.apply(player)


func get_description() -> String:
	if effect == null:
		return ""
	return effect.get_description()

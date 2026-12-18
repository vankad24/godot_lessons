class_name HealEffect
extends ItemEffect

@export var amount: float = 1.0


func apply(player: Player) -> void:
	player.heal(amount)


func get_description() -> String:
	return "Восстановление здоровья"

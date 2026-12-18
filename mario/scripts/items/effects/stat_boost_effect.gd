class_name StatBoostEffect
extends ItemEffect

enum StatType {
	JUMP_VELOCITY,
	SPEED,
	MAX_JUMPS,
	MAX_HEALTH,
}

@export var stat: StatType = StatType.JUMP_VELOCITY
@export var amount: float = 0.0

static var _next_modifier_id: int = 0


func apply(player: Player) -> void:
	_next_modifier_id += 1
	match stat:
		StatType.JUMP_VELOCITY:
			player.jump_velocity.modify(
				StringName("jump_bonus_%d" % _next_modifier_id),
				amount,
				StatModifier.Op.ADD,
				-1.0
			)
		StatType.SPEED:
			player.speed.modify(
				StringName("speed_bonus_%d" % _next_modifier_id),
				amount,
				StatModifier.Op.ADD,
				-1.0
			)
		StatType.MAX_JUMPS:
			player.max_jumps.modify(
				StringName("max_jumps_bonus_%d" % _next_modifier_id),
				amount,
				StatModifier.Op.ADD,
				-1.0
			)
		StatType.MAX_HEALTH:
			player.max_health.modify(
				StringName("max_health_bonus_%d" % _next_modifier_id),
				amount,
				StatModifier.Op.ADD,
				-1.0
			)


func get_description() -> String:
	match stat:
		StatType.JUMP_VELOCITY:
			return "Увеличение прыжка"
		StatType.SPEED:
			return "Бонус скорости"
		StatType.MAX_JUMPS:
			return "Доп. прыжок"
		StatType.MAX_HEALTH:
			return "Доп. здоровье"
	return ""

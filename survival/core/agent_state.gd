class_name AgentState
extends RefCounted

var id: int = 0
var position: Vector2i = Vector2i.ZERO
var health: int = 100
var energy: int = 60
var alive: bool = true
var survived_ticks: int = -1
var attacks_successful: int = 0
var kills: int = 0
var controller_name: String = ""


func to_observation_self() -> Dictionary:
	return {
		"position": position,
		"health": health,
		"energy": energy,
	}


func snapshot_health() -> int:
	return health

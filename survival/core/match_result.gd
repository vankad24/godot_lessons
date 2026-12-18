class_name MatchResult
extends RefCounted

var seed: int = 0
var ticks_played: int = 0
var max_ticks: int = 500
var lineup: Array = []
var survived_ticks: Dictionary = {}
var alive_at_end: Dictionary = {}
var final_health: Dictionary = {}
var final_energy: Dictionary = {}
var attacks_successful: Dictionary = {}
var kills: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"seed": seed,
		"ticks_played": ticks_played,
		"max_ticks": max_ticks,
		"lineup": lineup,
		"survived_ticks": survived_ticks,
		"alive_at_end": alive_at_end,
		"final_health": final_health,
		"final_energy": final_energy,
		"attacks_successful": attacks_successful,
		"kills": kills,
	}

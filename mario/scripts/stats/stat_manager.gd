class_name StatManager
extends RefCounted

signal modifiers_cleared
signal stats_changed

var stats: Array[Stat] = []

func new_stat(v_base: float, v_min: float = -INF, v_max: float = INF) -> Stat:
	var stat := Stat.new(v_base, v_min, v_max)
	add(stat)
	return stat

func add(stat: Stat) -> void:
	if stat == null or stats.has(stat):
		return
	stats.append(stat)
	stats_changed.emit()

func remove(stat: Stat) -> void:
	if stat == null:
		return
	var idx := stats.find(stat)
	if idx != -1:
		stats.remove_at(idx)
		stats_changed.emit()

func remove_all() -> void:
	if stats.is_empty():
		return
	stats.clear()
	stats_changed.emit()

func clear_all_modifiers() -> void:
	if stats.is_empty():
		return
	for stat: Stat in stats:
		stat.clear_modifiers()
	modifiers_cleared.emit()

func remove_modifier_by_id(id: StringName) -> void:
	for stat: Stat in stats:
		stat.remove_modifier(id)

func has_modifier_by_id(id: StringName) -> bool:
	for stat: Stat in stats:
		if stat.has_modifier(id):
			return true
	return false

func tick(delta: float) -> void:
	for stat: Stat in stats:
		stat.tick(delta)

func recalculate_all() -> void:
	for stat: Stat in stats:
		stat._recalculate()

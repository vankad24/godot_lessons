class_name Stat
extends RefCounted

signal value_changed(new_value: float)

var base_value: float:
	set(v):
		base_value = v
		_recalculate()

var min_value: float
var max_value: float
var value: float

var _modifiers: Dictionary = {} # StringName -> StatModifier

func _init(v_base: float, v_min: float = -INF, v_max: float = INF) -> void:
	base_value = v_base
	min_value = v_min
	max_value = v_max
	value = clampf(v_base, min_value, max_value)

func add_modifier(mod: StatModifier) -> void:
	_modifiers[mod.id] = mod
	_recalculate()
	
func modify(p_id: StringName, p_value: float, p_op: StatModifier.Op = StatModifier.Op.ADD, p_duration: float = -1.0) -> StatModifier:
	var modifier = StatModifier.new(p_id, p_value, p_op, p_duration)
	add_modifier(modifier)
	return modifier

func remove_modifier(id: StringName) -> void:
	if _modifiers.erase(id):
		_recalculate()

func has_modifier(id: StringName) -> bool:
	return _modifiers.has(id)

func clear_modifiers() -> void:
	if _modifiers.is_empty():
		return
	_modifiers.clear()
	_recalculate()

# Вызывайте из _physics_process(delta), если используете временные баффы
func tick(delta: float) -> void:
	var expired: Array[StringName] = []
	for id: StringName in _modifiers:
		var mod: StatModifier = _modifiers[id]
		if mod.duration > 0.0:
			mod.duration -= delta
			if mod.duration <= 0.0:
				expired.append(id)
	
	if not expired.is_empty():
		for id in expired:
			_modifiers.erase(id)
		_recalculate()

func _recalculate() -> void:
	var flat_sum: float = 0.0
	var mult_product: float = 1.0
	
	for mod: StatModifier in _modifiers.values():
		if mod.op == StatModifier.Op.ADD:
			flat_sum += mod.value
		elif mod.op == StatModifier.Op.MULT:
			mult_product *= mod.value
	
	var new_val := clampf((base_value + flat_sum) * mult_product, min_value, max_value)
	if not is_equal_approx(value, new_val):
		value = new_val
		value_changed.emit(value)

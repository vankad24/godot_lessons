class_name StatModifier
extends RefCounted

enum Op { ADD, MULT }

var id: StringName
var value: float
var op: Op
var duration: float # -1.0 = бесконечный, > 0 = временный (в секундах)

func _init(p_id: StringName, p_value: float, p_op: Op = Op.ADD, p_duration: float = -1.0) -> void:
	id = p_id
	value = p_value
	op = p_op
	duration = p_duration

	

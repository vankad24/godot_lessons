class_name RngStreams
extends RefCounted

var base_seed: int = 0
var map: RandomNumberGenerator
var spawn: RandomNumberGenerator
var food: RandomNumberGenerator
var collision: RandomNumberGenerator


func _init(seed_value: int) -> void:
	base_seed = seed_value
	map = derive("map")
	spawn = derive("spawn")
	food = derive("food")
	collision = derive("collision")


func derive(name: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = base_seed ^ hash(name)
	return rng

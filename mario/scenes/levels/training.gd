extends Node2D

var camera: Camera2D
var player: Player

@onready var tile_map = $Level/Grass

func _ready() -> void:
	camera = player.camera
	camera.enabled = true
	camera.limit_left = 0
	camera.limit_bottom = 648
	camera.limit_top = 0
	
	player.position = $Spawn.global_position
	player.reset()



func _process(delta: float) -> void:
	var screen_size = get_viewport_rect().size
	var camera_pos = camera.global_position
	var half_w = screen_size.x / 2
	var left_edge = camera_pos.x - half_w
	var right_edge = camera_pos.x + half_w

func _physics_process(_delta: float) -> void:
	_apply_surface_effects(player)
	for enemy in $Level/Enemies.get_children():
		if enemy is Character and not enemy.is_queued_for_deletion():
			_apply_surface_effects(enemy)

func _apply_surface_effects(character: Character) -> void:
	var tile_pos = tile_map.local_to_map(tile_map.to_local(character.get_feet_position()))
	var tile_data: TileData = tile_map.get_cell_tile_data(tile_pos)
	apply_tile_effects(tile_data, character)
		
func apply_tile_effects(td: TileData, target: Character) -> void:
	if not td:
		return
	var sliding = td.get_custom_data("sliding_speed")
	var speed = td.get_custom_data("speed")
	
	if sliding != null and sliding > 0:
		target.sliding_speed.modify(&"surface_sliding", sliding, StatModifier.Op.ADD, 0.1)
	
	if speed != null and speed > 0:
		target.speed.modify(&"surface_speed", speed, StatModifier.Op.MULT, 0.1)

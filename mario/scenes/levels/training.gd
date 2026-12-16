extends Node2D

var camera: Camera2D
var player: Player

@onready var tile_map = $Tiles/Grass

func _ready() -> void:
	camera = player.camera
	camera.enabled = true
	camera.limit_left = 0
	camera.limit_bottom = 648
	camera.limit_top = 0
	
	player.position = $Spawn.global_position
	player.heal_full()



func _process(delta: float) -> void:
	var screen_size = get_viewport_rect().size
	var camera_pos = camera.global_position
	var half_w = screen_size.x / 2
	var left_edge = camera_pos.x - half_w
	var right_edge = camera_pos.x + half_w

func _physics_process(delta: float) -> void:
	var c = player.collision
	var tile_pos = tile_map.local_to_map(tile_map.to_local(Vector2(
		c.global_position.x,
		c.global_position.y + c.shape.height * c.global_scale.y / 2 + 10 # +10 для сдвига до ног
	)))
	
	var tile_data: TileData = tile_map.get_cell_tile_data(tile_pos)
	apply_tile_effects(tile_data)
	
	
func apply_tile_effects(td: TileData) -> void:
	if not td:
		return
	var sliding = td.get_custom_data("isSliding")
	var speed = td.get_custom_data("speed")

	if sliding:
		player.sliding_speed.modify(&"surface_sliding", 40, StatModifier.Op.ADD, 0.1)

	if speed != null and speed > 0:
		player.speed.modify(&"surface_speed", speed, StatModifier.Op.MULT, 0.1)

extends Node2D


enum RandomType {
	Random,
	Perlin,
	Kruskal
}

@export var size: Vector2i = Vector2i(100, 100)
@export var random_type: RandomType = RandomType.Random
@export var creature: PackedScene = null
@export var ncreatures: int = 1

@onready var water: TileMapLayer = $Water
@onready var ground: TileMapLayer = $Ground
@onready var decorations: TileMapLayer = $Decorations
@onready var teleport = $Teleport
@onready var creatures = $Creatures

var map: Array[Array]

var trees = [Vector2i(0,0), Vector2i(1, 0), Vector2i(3, 0)]

func _place_character(character: CharacterBody2D):
	#character.global_position = Vector2(0,0)
	var pos: Vector2i = MapGen._get_random_free_cell(map)
	character.global_position = ground.map_to_local(pos)

func _place_teleport():
	var pos: Vector2i = MapGen._get_random_free_cell(map)

	teleport.global_position = ground.map_to_local(pos)
	

func _ready() -> void:
	
	match random_type:
		RandomType.Random:
			map = MapGen._random_map(size)
			MapGen._decorate(map, 0.2)
		RandomType.Perlin:
			map = MapGen._perlin_map(size)
			MapGen._decorate(map, 0.2)
			_place_teleport()
			for i in ncreatures:
				var c = creature.instantiate()
				_place_character(c)
				creatures.add_child(c)
				
		RandomType.Kruskal: map = MapGen._kruskal_map(size)

	
	_render(map)
	
	
func _render(map: Array[Array]):
	water.clear()
	ground.clear()
	decorations.clear()
	
	var ground_cells: Array[Vector2i] = []
	
	for y in size.y:
		for x in size.x:
			var pos = Vector2i(x, y)
			water.set_cell(pos, 0, Vector2i(0,0))
			if map[y][x] > 0:
				ground_cells.append(pos)
				if map[y][x] == 2:
					decorations.set_cell(pos, 0, trees.pick_random())
				
			
	ground.set_cells_terrain_connect(ground_cells, 0, 0)
	
	

func _process(delta: float) -> void:
	pass

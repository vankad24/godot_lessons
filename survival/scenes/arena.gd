class_name Arena
extends Node2D

const CELL_SIZE := 32
const AGENT_VIEW_SCENE := preload("res://scenes/agent_view.tscn")
const FOOD_VIEW_SCENE := preload("res://scenes/food_view.tscn")
const FLOOR_ATLAS := Vector2i(5, 0)
const WALL_ATLAS := Vector2i(4, 7)
const FOOD_COLOR := Color(0.95, 0.75, 0.15, 1.0)
const HIGHLIGHT_COLOR := Color(1.0, 1.0, 0.4, 0.18)

@onready var terrain: TileMapLayer = $Terrain
@onready var food_layer: Node2D = $FoodLayer
@onready var agents_layer: Node2D = $AgentsLayer
@onready var highlight_layer: Node2D = $HighlightLayer

var state: GameState
var agent_views: Dictionary = {}
var food_views: Dictionary = {}


func setup(new_state: GameState) -> void:
	state = new_state
	_ensure_tileset()
	terrain.clear()
	_draw_terrain(state.grid)

	_clear_layer(food_layer)
	_clear_layer(agents_layer)
	_clear_layer(highlight_layer)
	food_views.clear()
	agent_views.clear()

	_sync_food(state)
	_sync_agents(state)


func render(new_state: GameState) -> void:
	state = new_state
	if state == null:
		return
	_sync_food(state)
	_sync_agents(state)


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * float(CELL_SIZE), (float(cell.y) + 0.5) * float(CELL_SIZE))


func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / float(CELL_SIZE)), floori(world_pos.y / float(CELL_SIZE)))


func highlight_cells(cells: Array[Vector2i]) -> void:
	clear_highlight()
	for cell in cells:
		var rect := ColorRect.new()
		rect.color = HIGHLIGHT_COLOR
		rect.size = Vector2(CELL_SIZE, CELL_SIZE)
		rect.position = cell_to_world(cell) - Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		highlight_layer.add_child(rect)


func clear_highlight() -> void:
	_clear_layer(highlight_layer)


func _ensure_tileset() -> void:
	if terrain.tile_set != null:
		return
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(16, 16)
	var source := TileSetAtlasSource.new()
	source.texture = load("res://assets/RogueEnvironment16x16.png")
	source.texture_region_size = Vector2i(16, 16)
	if not source.has_tile(FLOOR_ATLAS):
		source.create_tile(FLOOR_ATLAS)
	if not source.has_tile(WALL_ATLAS):
		source.create_tile(WALL_ATLAS)
	tileset.add_source(source, 0)
	terrain.tile_set = tileset
	terrain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	terrain.scale = Vector2(2.0, 2.0)


func _draw_terrain(grid: Grid) -> void:
	if grid == null:
		return
	for y in range(grid.height):
		for x in range(grid.width):
			var pos := Vector2i(x, y)
			var atlas := WALL_ATLAS if grid.is_wall(pos) else FLOOR_ATLAS
			terrain.set_cell(pos, 0, atlas)


func _sync_food(current_state: GameState) -> void:
	var to_remove: Array = []
	for pos in food_views.keys():
		if not current_state.food.has(pos):
			to_remove.append(pos)
	for pos in to_remove:
		var view: Node = food_views[pos]
		food_views.erase(pos)
		if is_instance_valid(view):
			view.queue_free()
	for pos in current_state.food.keys():
		if food_views.has(pos):
			continue
		var view := FOOD_VIEW_SCENE.instantiate() as FoodView
		food_layer.add_child(view)
		view.position = cell_to_world(pos)
		view.set_meta("food_color", FOOD_COLOR)
		food_views[pos] = view


func _sync_agents(current_state: GameState) -> void:
	var ids: Array = current_state.agents.keys()
	ids.sort()
	for id in ids:
		var agent: AgentState = current_state.agents[id]
		var view: AgentView = agent_views.get(agent.id, null)
		if view == null:
			view = AGENT_VIEW_SCENE.instantiate() as AgentView
			agents_layer.add_child(view)
			agent_views[agent.id] = view
			view.setup(agent, _agent_color(agent.id))
		view.position = cell_to_world(agent.position)
		view.update_view(agent)


func _agent_color(id: int) -> Color:
	return Color.from_hsv(float(id % 12) / 12.0, 0.7, 0.95)


func _clear_layer(layer: Node) -> void:
	if layer == null:
		return
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()

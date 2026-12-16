class_name GameHud
extends HBoxContainer

const HEART_TEXTURE: Texture2D = preload("res://assets/ui/heart.png")
const EMPTY_TINT := Color(0.2, 0.2, 0.25, 0.5)

var _player: Player = null
var _hearts: Array[TextureProgressBar] = []

func _ready() -> void:
	pass
	
func _set_player(player: Player):
	_player = player
	_player.health_changed.connect(_on_health_changed)
	_player.max_health.value_changed.connect(_on_max_health_changed)
	_refresh(_player.current_health, _player.max_health.value)
	
func _on_health_changed(current: float, max_value: float) -> void:
	_refresh(current, max_value)

func _on_max_health_changed(_value: float) -> void:
	_refresh(_player.current_health, _player.max_health.value)

func _refresh(current: float, max_value: float) -> void:
	
	while _hearts.size() > 0:
		var removed: TextureProgressBar = _hearts.pop_back()
		removed.queue_free()

	for i in max_value:
		var heart = _create_heart()
		heart.value = clampf(current, 0.0, 1.0) # затенить текстурку
		current -= 1
		_hearts.append(heart)
	
	# обновить размер контейнера	
	if is_inside_tree():
		reset_size()


func _create_heart() -> TextureProgressBar:
	var heart := TextureProgressBar.new()
	heart.texture_under = HEART_TEXTURE
	heart.texture_progress = HEART_TEXTURE
	heart.tint_under = EMPTY_TINT
	heart.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	heart.max_value = 1.0
	heart.step = 0.0
	heart.value = 0.0
	heart.custom_minimum_size = HEART_TEXTURE.get_size()
	heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(heart)
	return heart

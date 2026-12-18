extends Sprite2D
class_name BonusBoxShard

@export var gravity: float = 500.0
@export var lifetime: float = 0.5
@export_range(0.0, 1.0) var fade_start: float = 0.6

var velocity: Vector2 = Vector2.ZERO
var angular_velocity: float = 0.0
var _age: float = 0.0


func _ready() -> void:
	set_process(false) # выключает вызов _process


func launch(initial_velocity: Vector2, spin: float) -> void:
	velocity = initial_velocity
	angular_velocity = spin
	_age = 0.0
	modulate.a = 1.0 # задаём видимость
	set_process(true) 


func _process(delta: float) -> void:
	_age += delta
	velocity.y += gravity * delta
	position += velocity * delta
	rotation += angular_velocity * delta

	var fade_time: float = lifetime * fade_start
	var fade_duration: float = maxf(lifetime - fade_time, 0.001)
	modulate.a = clampf((lifetime - _age) / fade_duration, 0.0, 1.0)

	if _age >= lifetime:
		queue_free()

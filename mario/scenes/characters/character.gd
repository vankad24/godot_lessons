extends CharacterBody2D
class_name Character


signal health_changed(current: float, max_val: float)
signal died

var sm: StatManager = StatManager.new()

var speed: Stat
var sliding_speed: Stat
var jump_velocity: Stat
var gravity_scale: Stat
var max_health: Stat
var wall_slide_speed: Stat
var max_jumps: Stat

var current_health: float = 1.0:
	set(v):
		current_health = clampf(v, 0.0, max_health.value)
		health_changed.emit(current_health, max_health.value)
		if is_zero_approx(current_health) or current_health <= 0:
			request_die()
			
var jumps_left: int = 0
var is_animation_finished: bool = true
var next_animation_name: String = ""


@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var fsm: FSM = $fsm
@onready var feet_marker: Marker2D = $FeetMarker


func get_feet_position() -> Vector2:
	return feet_marker.global_position

func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	current_health -= amount

func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	current_health += amount

func heal_full():
	current_health = max_health.value

# проигрывает незацикленные анимации до конца, а зацикленные может прерывать
func play_animation(name):
	if is_animation_finished:
		sprite.play(name)
		# если анимация незацикленна, её нужно проиграть до конца
		if sprite.sprite_frames.get_animation_loop_mode(sprite.animation) == SpriteFrames.LOOP_NONE:
			is_animation_finished = false
	else:
		next_animation_name = name

func air_jump():
	velocity.y = -jump_velocity.value
	jumps_left-=1
	
func jump():
	velocity.y = -jump_velocity.value

func jump_from_wall():
	velocity.y = -jump_velocity.value
	velocity.x = speed.value * (2 if sprite.flip_h else -2)

func reset_jumps():
	jumps_left = max_jumps.value
	
func can_jump():
	return jumps_left > 0

func move(direction):
	if direction:
		velocity.x = direction * speed.value
		sprite.flip_h = direction < 0

func move_with_lerp(direction):
	velocity.x = lerp(velocity.x, direction * speed.value, 0.2)
	if direction:
		sprite.flip_h = direction < 0

func stop_with_sliding():
	velocity.x = move_toward(velocity.x, 0, speed.value / sliding_speed.value)

func stop_hard():
	velocity.x = 0

func wall_slide():
	velocity.y = move_toward(velocity.y, wall_slide_speed.value, 80)

func request_die():
	pass
	
func die() -> void:
	died.emit()

# у анимации должно быть выключено зацикливание!
func _on_sprite_animation_finished() -> void:
	is_animation_finished = true
	if not next_animation_name.is_empty():
		play_animation(next_animation_name)
		next_animation_name = ""



func _ready() -> void:
	sprite.animation_finished.connect(_on_sprite_animation_finished)


func _process(delta: float) -> void:
	pass
	
	
func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * gravity_scale.value * delta

	var screen_size = get_viewport_rect().size
	if position.y > screen_size.y + 200:
		die()
	
	sm.tick(delta)

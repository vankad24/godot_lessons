extends CharacterBody2D
class_name Player


signal health_changed(current: float, max_val: float)
signal died


var sm: StatManager = StatManager.new()

var speed: Stat = sm.new_stat(300.0, 0.0)
var sliding_speed: Stat = sm.new_stat(1.0, 1.0)
var jump_velocity: Stat = sm.new_stat(400.0, 0.0)
var gravity_scale: Stat = sm.new_stat(1.0, 0.0)
var wall_slide_speed: Stat = sm.new_stat(70.0, 1.0)
var stun_time: Stat = sm.new_stat(0.5, 0.0)
var max_jumps: Stat = sm.new_stat(2.0, 1.0)
var pickup_distance: Stat = sm.new_stat(40.0, 0.0)
var throw_force: Stat = sm.new_stat(400.0, 0.0)
var max_health: Stat = sm.new_stat(5.0, 1.0)

var current_health: float = 5.0:
	set(v):
		current_health = clampf(v, 0.0, max_health.value)
		health_changed.emit(current_health, max_health.value)
		if is_zero_approx(current_health) or current_health < 0:
			died.emit()
			
var jumps_left: int = 0
var is_animation_finished: bool = true
var next_animation_name: String = ""


@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var step_player: AudioStreamPlayer = $StepPlayer
@onready var jump_player: AudioStreamPlayer = $JumpPlayer
@onready var land_player: AudioStreamPlayer = $LandPlayer
@onready var camera: Camera2D = $Camera2D
@onready var collision = $CollisionShape2D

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

func reset():
	heal_full()
	sm.clear_all_modifiers()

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

func _ready() -> void:
	sprite.animation_finished.connect(_on_sprite_animation_finished)

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"run"):
		speed.modify(&"run", 1.5, StatModifier.Op.MULT)
	elif Input.is_action_just_released(&"run"):
		speed.remove_modifier(&"run")
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * gravity_scale.value * delta

	sm.tick(delta)
	
	move_and_slide()


# у анимации должно быть выключено зацикливание!
func _on_sprite_animation_finished() -> void:
	is_animation_finished = true
	if not next_animation_name.is_empty():
		play_animation(next_animation_name)
		next_animation_name = ""

func _on_hitbox_area_entered(area: Area2D) -> void:
	print(area)
	if area.is_in_group("slime"):
		pass

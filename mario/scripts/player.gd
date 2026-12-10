extends CharacterBody2D



var SPEED = 300.0
var SLIDING_SPEED = 1
var JUMP_VELOCITY = -400.0
var GRAVITY = 800
var STUN_TIME = 0.5
var PICKUP_DISTANCE = 40
var THROW_FORCE = 400
var MAX_JUMPS = 3

var jumps_left = 0


@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var step_player: AudioStreamPlayer = $StepPlayer
@onready var jump_player: AudioStreamPlayer = $JumpPlayer
@onready var land_player: AudioStreamPlayer = $LandPlayer
@onready var camera: Camera2D = $Camera2D
@onready var collision = $CollisionShape2D

func jump():
	velocity.y = JUMP_VELOCITY
	jumps_left-=1
	
func reset_jumps():
	jumps_left = MAX_JUMPS
	
func can_jump():
	return jumps_left > 0

func move(direction):
	if direction:
		velocity.x = direction * SPEED
		sprite.flip_h = direction < 0

func move_with_lerp(direction):
	velocity.x = lerp(velocity.x, direction * SPEED, 0.2)
	if direction:
		sprite.flip_h = direction < 0

func stop_with_sliding():
	velocity.x = move_toward(velocity.x, 0, SPEED / SLIDING_SPEED)

func stop_hard():
	velocity.x = 0

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()



func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("slime"):
		pass

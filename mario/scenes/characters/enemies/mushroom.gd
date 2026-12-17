extends Character
class_name Mushroom

@export_group("Movement")
@export var walk_speed: float = 40.0
@export var direction_change_interval: float = 10.0
@export var idle_chance: float = 0.25
@export var idle_time_min: float = 1.0
@export var idle_time_max: float = 2.5

@export_group("Combat")
@export var damage: float = 1.0
@export var attack_cooldown: float = 1.0

var direction: int = 1
var player: Player = null
var player_in_detect: bool = false
var player_in_attack: bool = false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var player_detect_area: Area2D = $player_detect_area
@onready var attack_area: Area2D = $attack_area
@onready var die_area: Area2D = $die_area


func _ready() -> void:
	super._ready()
	speed = sm.new_stat(walk_speed, 0.0)
	gravity_scale = sm.new_stat(1.0, 0.0)
	sliding_speed = sm.new_stat(1.0, 1.0)
	max_health = sm.new_stat(1.0, 1.0)
	current_health = max_health.value


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	move_and_slide()


func deal_damage() -> void:
	player.hit(damage)

func request_die():
	fsm.change_state(fsm.current_state, &"die")	

func die() -> void:
	super.die()
	queue_free.call_deferred()

func _on_player_detect_area_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	player = body as Player
	player_in_detect = true


func _on_player_detect_area_body_exited(body: Node2D) -> void:
	if body == player:
		player_in_detect = false


func _on_attack_area_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	player = body as Player
	player_in_attack = true


func _on_attack_area_body_exited(body: Node2D) -> void:
	if body == player:
		player_in_attack = false


func _on_die_area_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	player = body as Player
	if player.get_feet_position().y < global_position.y:
		request_die()
		player.jump()

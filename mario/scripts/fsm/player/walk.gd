extends State


func enter():
	actor.play_animation("walk")
	
func physics_update(delta: float):	
	var player = actor as CharacterBody2D
	if not actor.step_player.playing:
		actor.step_player.play()

	var direction := Input.get_axis("left", "right")
	if direction != 0:
		player.move(direction)
	else:
		transition.emit(self, "idle")
		return

	if Input.is_action_just_pressed("up"):
		transition.emit(self, "jump")
		return
	
	if not actor.is_on_floor():
		transition.emit(self, "fly")
		return
	
func exit() -> void:
	actor.step_player.stop()
	

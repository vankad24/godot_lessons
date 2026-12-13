extends State

func enter():
	actor.play_animation("slide")
	actor.reset_jumps()
	
func physics_update(delta: float) -> void:
	actor.wall_slide()
	
	var direction := Input.get_axis("left", "right")
	actor.move_with_lerp(direction)
	
	if Input.is_action_just_pressed("up"):
		transition.emit(self, "jump")
		return
	
	if actor.is_on_floor():
		transition.emit(self, "idle")
		return
		
	if not actor.is_on_wall():
		transition.emit(self, "fall")
		return
	
func exit() -> void:
	pass

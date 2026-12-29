extends AudioStreamPlayer3D

@export var playernode : CharacterBody3D
var oldspeed : float = 0.0
var speed : float

func _process(delta: float) -> void:
	if playernode:
		var velocity := playernode.get_real_velocity()
		var speed := velocity.length()
		if oldspeed - speed > 1:
			play()
		oldspeed = speed

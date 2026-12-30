extends AudioStreamPlayer3D

@export var playernode : CharacterBody3D
var oldspeed : float = 0.0
var speed : float

func _process(delta: float) -> void:
	if playernode:
		var velocity := playernode.get_real_velocity()
		var speed := velocity.length()
		var diff = oldspeed - speed
		if diff > 1:
			if diff > 10:
				pitch_scale = 0.1
			else:
				pitch_scale = 0.7 - (diff - 1) * 0.1
			play()
		oldspeed = speed

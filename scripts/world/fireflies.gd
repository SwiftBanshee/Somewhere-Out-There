extends GPUParticles3D
## Fireflies that drift around the player at night.

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		global_position = player.global_position
	emitting = TimeManager.is_night() and Weather.rain < 0.3 and Weather.fog < 0.6

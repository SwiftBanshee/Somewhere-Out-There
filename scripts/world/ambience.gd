extends Node
## Background sound: wind always, birds by day, crickets & owls by night.

var _wind: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _next_event := 3.0


func _ready() -> void:
	_wind = _loop("wind", -20.0)
	_crickets = _loop("crickets", -80.0)


func _loop(sound: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = SoundBank.get_stream(sound)
	p.volume_db = db
	add_child(p)
	p.play()
	return p


func _process(delta: float) -> void:
	var night := TimeManager.is_night()
	var target := -21.0 if night else -80.0
	_crickets.volume_db = move_toward(_crickets.volume_db, target, delta * 20.0)
	_next_event -= delta
	if _next_event <= 0.0:
		_next_event = randf_range(4.0, 11.0)
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player == null:
			return
		var offset := Vector3(randf_range(-25, 25), randf_range(4, 10), randf_range(-25, 25))
		if night:
			if randf() < 0.35:
				SoundBank.play("hoot", player.global_position + offset, -12.0, randf_range(0.9, 1.05))
		elif TimeManager.get_hours() > 5.5:
			SoundBank.play("chirp", player.global_position + offset, -14.0, randf_range(0.85, 1.25))

extends Node
## Background sound: wind always (stronger in bad weather), birds by day,
## crickets & owls by night, waves near the sea. Birds and crickets go quiet
## in the rain.

var _wind: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _waves: AudioStreamPlayer
var _next_event := 3.0
var _terrain: Terrain


func _ready() -> void:
	_wind = _loop("wind", -26.0)
	_crickets = _loop("crickets", -80.0)
	_waves = _loop("waves", -80.0)


func _loop(sound: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = SoundBank.get_stream(sound)
	p.volume_db = db
	p.bus = "Effects"
	add_child(p)
	p.play()
	return p


func _process(delta: float) -> void:
	var night := TimeManager.is_night()
	var wet := Weather.rain
	var target := -21.0 if night and wet < 0.4 else -80.0
	_crickets.volume_db = move_toward(_crickets.volume_db, target, delta * 20.0)
	_wind.volume_db = move_toward(_wind.volume_db, -26.0 + Weather.cloud * 3.0 + wet * 3.0, delta * 5.0)  # (a soft background, never a roar)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if _terrain == null:
		_terrain = get_tree().get_first_node_in_group("terrain") as Terrain
	# The sea: louder the closer you are to Brindle Cove's shore.
	var sea_db := -80.0
	if _terrain and _terrain.lakes.size() > 1:
		var lk: Vector4 = _terrain.lakes[1]
		var d := Vector2(player.global_position.x - lk.x, player.global_position.z - lk.y).length() - lk.z
		sea_db = lerpf(-9.0, -60.0, clampf(d / 90.0, 0.0, 1.0)) if d < 90.0 else -80.0
	_waves.volume_db = move_toward(_waves.volume_db, sea_db, delta * 15.0)
	_next_event -= delta
	if _next_event <= 0.0:
		_next_event = randf_range(4.0, 11.0)
		if wet > 0.4:
			return
		var offset := Vector3(randf_range(-25, 25), randf_range(4, 10), randf_range(-25, 25))
		if night:
			if randf() < 0.35:
				SoundBank.play("hoot", player.global_position + offset, -12.0, randf_range(0.9, 1.05))
		elif TimeManager.get_hours() > 5.5:
			SoundBank.play("chirp", player.global_position + offset, -14.0, randf_range(0.85, 1.25))

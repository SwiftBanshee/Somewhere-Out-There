class_name WeatherView
extends Node3D
## What the weather looks and sounds like: rain falling around the player,
## the patter of rain, the ground darkening as it gets wet. (The sky and fog
## are handled by DayNightCycle, which also reads Weather.)

var _rain: GPUParticles3D
var _rain_sound: AudioStreamPlayer
var _ground_mat: StandardMaterial3D
var _wet := 0.0
var _player: Node3D


func start(world: Node) -> void:
	_player = world.get_node("Player")
	_rain = GPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = 3000
	_rain.lifetime = 1.4
	_rain.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	_rain.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1, 22)
	pm.direction = Vector3(0.1, -1, 0.05)
	pm.spread = 3.0
	pm.initial_velocity_min = 16.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3(0, -6, 0)
	_rain.process_material = pm
	var drop := QuadMesh.new()
	drop.size = Vector2(0.025, 0.5)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.75, 0.8, 0.9, 0.45)
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = dm
	_rain.draw_pass_1 = drop
	_rain.emitting = false
	add_child(_rain)
	_rain_sound = AudioStreamPlayer.new()
	_rain_sound.stream = SoundBank.get_stream("rain")
	_rain_sound.volume_db = -80.0
	_rain_sound.bus = "Effects"
	add_child(_rain_sound)
	_rain_sound.play()
	var terrain := world.get_node("Terrain")
	var mi := terrain.get_node_or_null("TerrainMesh") as MeshInstance3D
	if mi and mi.mesh:
		_ground_mat = mi.mesh.surface_get_material(0) as StandardMaterial3D


func _process(delta: float) -> void:
	if _player == null:
		return
	var r := Weather.rain
	_rain.global_position = _player.global_position + Vector3(0, 16, 0)
	_rain.emitting = r > 0.05
	_rain.amount_ratio = clampf(r, 0.05, 1.0)
	_rain_sound.volume_db = linear_to_db(clampf(r, 0.0001, 1.0)) - 8.0
	# The ground gets wet in the rain and slowly dries afterwards.
	_wet = move_toward(_wet, r, delta * (0.05 if r > _wet else 0.01) * maxf(TimeManager.effective_speed(), 1.0))
	if _ground_mat:
		var k := 1.0 - _wet * 0.22
		_ground_mat.albedo_color = Color(k, k, k * 1.02)
		_ground_mat.roughness = 1.0 - _wet * 0.45

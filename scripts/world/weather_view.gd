class_name WeatherView
extends Node3D
## What the weather looks and sounds like: rain falling around the player,
## the patter of rain, the ground darkening as it gets wet. (The sky and fog
## are handled by DayNightCycle, which also reads Weather.)

var _rain: GPUParticles3D
var _rain_sound: AudioStreamPlayer
var _ground_mat: ShaderMaterial
var _snow: GPUParticles3D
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
		_ground_mat = mi.mesh.surface_get_material(0) as ShaderMaterial
	_build_snow()


func _process(delta: float) -> void:
	if _player == null:
		return
	var r := Weather.rain
	var snowing := Weather.is_snowing()
	_rain.global_position = _player.global_position + Vector3(0, 16, 0)
	_rain.emitting = r > 0.05 and not snowing
	_snow.global_position = _player.global_position + Vector3(0, 9, 0)
	_snow.emitting = snowing
	_snow.amount_ratio = clampf(r, 0.1, 1.0)
	# Snow settles while it falls and melts slowly afterwards (faster once winter's over).
	var melt := 0.004 if TimeManager.season() == 3 else 0.03
	Weather.snow_cover = move_toward(Weather.snow_cover, 0.95 if snowing else 0.0, delta * (0.02 if snowing else melt) * maxf(TimeManager.effective_speed(), 1.0))
	if snowing:
		r = 0.0  # snow is quiet, and doesn't make the ground wet
	_rain.amount_ratio = clampf(r, 0.05, 1.0)
	_rain_sound.volume_db = linear_to_db(clampf(r, 0.0001, 1.0)) - 19.0  # (a gentle patter, not a wall of noise)
	# The ground gets wet in the rain and slowly dries afterwards.
	_wet = move_toward(_wet, r, delta * (0.05 if r > _wet else 0.01) * maxf(TimeManager.effective_speed(), 1.0))
	if _ground_mat:
		_ground_mat.set_shader_parameter("wet", _wet)


## Big soft flakes drifting down around the player.
func _build_snow() -> void:
	_snow = GPUParticles3D.new()
	_snow.name = "Snow"
	_snow.amount = 1600
	_snow.lifetime = 7.0
	_snow.preprocess = 4.0
	_snow.local_coords = false
	_snow.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 2, 20)
	pm.direction = Vector3(0.2, -1, 0.1)
	pm.spread = 20.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, -0.9, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 4.0
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	_snow.process_material = pm
	var flake := QuadMesh.new()
	flake.size = Vector2(0.07, 0.07)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(0.97, 0.98, 1.0, 0.9)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake.material = fm
	_snow.draw_pass_1 = flake
	_snow.emitting = false
	add_child(_snow)

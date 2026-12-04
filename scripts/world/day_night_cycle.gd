extends Node
## Drives the sun, moon, sky colours, fog and night-time window glow from
## TimeManager. All colour "keyframes" are listed below as [hour, colour] -
## tweak them to change the mood of any time of day.

const SKY_TOP := [[0.0, Color(0.02, 0.03, 0.08)], [4.5, Color(0.03, 0.04, 0.1)], [6.0, Color(0.25, 0.32, 0.6)],
	[8.0, Color(0.27, 0.5, 0.88)], [16.5, Color(0.27, 0.5, 0.86)], [18.8, Color(0.3, 0.32, 0.6)],
	[20.3, Color(0.07, 0.07, 0.2)], [22.0, Color(0.02, 0.03, 0.08)], [24.0, Color(0.02, 0.03, 0.08)]]
const SKY_HORIZON := [[0.0, Color(0.05, 0.07, 0.14)], [4.5, Color(0.08, 0.09, 0.18)], [5.8, Color(0.85, 0.5, 0.42)],
	[7.0, Color(0.95, 0.78, 0.6)], [9.0, Color(0.74, 0.86, 0.96)], [16.5, Color(0.78, 0.86, 0.94)],
	[18.3, Color(0.98, 0.66, 0.42)], [19.3, Color(0.85, 0.42, 0.35)], [20.5, Color(0.16, 0.13, 0.25)],
	[22.0, Color(0.05, 0.07, 0.14)], [24.0, Color(0.05, 0.07, 0.14)]]
const SUN_COLOR := [[0.0, Color(1.0, 0.5, 0.3)], [6.0, Color(1.0, 0.6, 0.35)], [8.0, Color(1.0, 0.92, 0.8)],
	[16.5, Color(1.0, 0.92, 0.8)], [18.5, Color(1.0, 0.6, 0.35)], [24.0, Color(1.0, 0.5, 0.3)]]
const AMBIENT := [[0.0, 0.3], [5.0, 0.3], [7.5, 0.8], [17.0, 0.8], [20.5, 0.3], [24.0, 0.3]]

@export var sun: DirectionalLight3D
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var window_glow: StandardMaterial3D

var _sky_mat: ShaderMaterial
var _env: Environment


func _ready() -> void:
	_env = world_environment.environment
	_env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	_sky_mat = _env.sky.sky_material as ShaderMaterial
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var h := TimeManager.get_hours()
	var a := (h / 24.0 - 0.25) * TAU  # 0 at 06:00, PI/2 at noon, PI at 18:00
	var sun_dir := Vector3(cos(a), sin(a), 0.35).normalized()
	var moon_dir := Vector3(-cos(a) * 0.9, -sin(a), -0.3).normalized()

	sun.global_basis = Basis.looking_at(-sun_dir, Vector3.UP)
	moon.global_basis = Basis.looking_at(-moon_dir, Vector3.UP)
	var day := smoothstep(-0.04, 0.22, sun_dir.y)
	var night := 1.0 - smoothstep(-0.2, 0.08, sun_dir.y)
	var overcast := Weather.cloud * 0.55 + Weather.fog * 0.25
	sun.light_energy = day * 1.25 * (1.0 - overcast)
	sun.visible = sun_dir.y > -0.04
	sun.light_color = _sample(SUN_COLOR, h)
	moon.light_energy = smoothstep(0.0, 0.25, moon_dir.y) * 0.28
	moon.visible = moon_dir.y > 0.0 and not sun.visible

	var top: Color = _sample(SKY_TOP, h)
	var horizon: Color = _sample(SKY_HORIZON, h)
	# Weather: grey the sky down under cloud and rain, whiten it in fog.
	var grey := Color(top.get_luminance(), top.get_luminance(), top.get_luminance()) * 0.9
	top = top.lerp(grey, Weather.cloud * 0.6 + Weather.rain * 0.2)
	horizon = horizon.lerp(Color(horizon.get_luminance(), horizon.get_luminance(), horizon.get_luminance()), Weather.cloud * 0.5)
	horizon = horizon.lerp(Color(0.78, 0.8, 0.82) * (0.25 + day * 0.75), Weather.fog * 0.7)
	_sky_mat.set_shader_parameter("top_color", top)
	_sky_mat.set_shader_parameter("horizon_color", horizon)
	_sky_mat.set_shader_parameter("ground_color", horizon.darkened(0.55))
	_sky_mat.set_shader_parameter("sun_direction", sun_dir)
	_sky_mat.set_shader_parameter("moon_direction", moon_dir)
	_sky_mat.set_shader_parameter("sun_color", sun.light_color)
	_sky_mat.set_shader_parameter("star_intensity", night * (1.0 - Weather.cloud * 0.9))
	var cloud_col := Color(1, 1, 1).lerp(horizon, 0.35).lerp(Color(0.12, 0.13, 0.2), night * 0.85)
	_sky_mat.set_shader_parameter("cloud_color", cloud_col.darkened(Weather.rain * 0.45))
	_sky_mat.set_shader_parameter("cloud_coverage", lerpf(0.42, 0.9, Weather.cloud))

	_env.ambient_light_energy = _sample_f(AMBIENT, h) * (1.0 - overcast * 0.35)
	_env.fog_light_color = horizon.lerp(top, 0.3)
	_env.fog_density = 0.0022 + Weather.fog * 0.022 + Weather.rain * 0.006
	if window_glow:
		window_glow.emission_energy_multiplier = night * 2.2 * (1.0 if EventBus.power_on else 0.0)


func _sample(table: Array, h: float) -> Color:
	for i in range(table.size() - 1):
		var a: Array = table[i]
		var b: Array = table[i + 1]
		if h >= a[0] and h <= b[0]:
			return (a[1] as Color).lerp(b[1], (h - a[0]) / maxf(b[0] - a[0], 0.001))
	return table[0][1]


func _sample_f(table: Array, h: float) -> float:
	for i in range(table.size() - 1):
		var a: Array = table[i]
		var b: Array = table[i + 1]
		if h >= a[0] and h <= b[0]:
			return lerpf(a[1], b[1], (h - a[0]) / maxf(b[0] - a[0], 0.001))
	return table[0][1]

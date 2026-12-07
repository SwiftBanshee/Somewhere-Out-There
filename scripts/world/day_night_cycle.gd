extends Node
## Drives the sun, moon, sky, fog, ambient light, colour grading and night-time
## window glow from TimeManager and Weather.
##
## Colours follow the SUN'S HEIGHT, not the clock, so sunrise and sunset always
## line up with the sun itself. Four moods blend into each other:
##   NIGHT (sun well below) -> TWILIGHT (just below) -> GOLDEN (just above) -> DAY.
## Mornings lean pink, evenings lean orange. Tweak the palettes below to restyle.
##
## Also publishes shader globals (sky colours, sun direction, wind) used by the
## sky, water, grass, foliage and forest light shafts.

const NIGHT := {"e": -0.26, "top": Color(0.012, 0.022, 0.07), "horizon": Color(0.045, 0.075, 0.16), "sun": Color(1.0, 0.45, 0.3),
	"ambient": Color(0.32, 0.42, 0.78), "amb_e": 0.42, "fog": Color(0.05, 0.08, 0.16), "sat": 0.95, "glow": 0.95}
const TWILIGHT_AM := {"e": -0.07, "top": Color(0.13, 0.15, 0.36), "horizon": Color(0.92, 0.5, 0.5), "sun": Color(1.0, 0.45, 0.35),
	"ambient": Color(0.62, 0.52, 0.7), "amb_e": 0.42, "fog": Color(0.6, 0.42, 0.5), "sat": 1.1, "glow": 0.7}
const TWILIGHT_PM := {"e": -0.07, "top": Color(0.15, 0.13, 0.33), "horizon": Color(0.98, 0.45, 0.3), "sun": Color(1.0, 0.4, 0.25),
	"ambient": Color(0.66, 0.5, 0.62), "amb_e": 0.42, "fog": Color(0.66, 0.4, 0.4), "sat": 1.12, "glow": 0.7}
const GOLDEN_AM := {"e": 0.1, "top": Color(0.32, 0.46, 0.8), "horizon": Color(1.0, 0.78, 0.6), "sun": Color(1.0, 0.7, 0.45),
	"ambient": Color(0.7, 0.66, 0.72), "amb_e": 0.28, "fog": Color(0.95, 0.8, 0.7), "sat": 1.18, "glow": 0.4}
const GOLDEN_PM := {"e": 0.1, "top": Color(0.3, 0.42, 0.75), "horizon": Color(1.0, 0.7, 0.45), "sun": Color(1.0, 0.6, 0.32),
	"ambient": Color(0.74, 0.62, 0.6), "amb_e": 0.28, "fog": Color(0.98, 0.76, 0.58), "sat": 1.2, "glow": 0.4}
const DAY := {"e": 0.45, "top": Color(0.2, 0.45, 0.86), "horizon": Color(0.7, 0.84, 0.96), "sun": Color(1.0, 0.94, 0.84),
	"ambient": Color(0.58, 0.68, 0.86), "amb_e": 0.2, "fog": Color(0.72, 0.83, 0.94), "sat": 1.25, "glow": 0.22}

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
	# Atmosphere: distant things take on the sky's colour; the sun glows through haze.
	_env.fog_aerial_perspective = 0.3
	_env.fog_sky_affect = 0.2
	_env.fog_height = 4.5
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# ACES keeps colours rich in bright daylight instead of washing them to pastel.
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 0.88
	_env.tonemap_white = 6.0
	_env.ssao_intensity = 2.2
	_env.ssao_power = 1.6
	_env.ssao_detail = 0.6
	_env.ssao_light_affect = 0.15
	_env.glow_hdr_threshold = 0.95
	_env.adjustment_contrast = 1.12
	sun.light_angular_distance = 0.6   # soft-edged shadows
	sun.shadow_blur = 1.2
	# Smooth shadows: cascades blend into each other (no hard seams), a touch of normal
	# bias stops the faceted terrain shadowing itself in stripes, and the far edge fades out.
	for l: DirectionalLight3D in [sun, moon]:
		l.directional_shadow_blend_splits = true
		l.shadow_normal_bias = 1.4
		l.shadow_bias = 0.04
		l.directional_shadow_fade_start = 0.8
		l.directional_shadow_max_distance = 120.0
	moon.shadow_enabled = true          # moonlit shadows (only one of sun/moon is ever on)
	moon.light_color = Color(0.55, 0.66, 1.0)
	_update()


func _process(_delta: float) -> void:
	_update()


## Blend two palettes by t.
func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		if a[k] is Color:
			out[k] = (a[k] as Color).lerp(b[k], t)
		else:
			out[k] = lerpf(float(a[k]), float(b[k]), t)
	return out


## The mood for a sun height (-1..1).
func palette(e: float, evening: bool) -> Dictionary:
	var keys: Array = [NIGHT, TWILIGHT_PM if evening else TWILIGHT_AM, GOLDEN_PM if evening else GOLDEN_AM, DAY]
	if e <= float(keys[0]["e"]):
		return keys[0]
	for i in keys.size() - 1:
		var a: Dictionary = keys[i]
		var b: Dictionary = keys[i + 1]
		if e <= float(b["e"]):
			var t := (e - float(a["e"])) / (float(b["e"]) - float(a["e"]))
			return _mix(a, b, smoothstep(0.0, 1.0, t))
	return keys[keys.size() - 1]


func _update() -> void:
	var h := TimeManager.get_hours()
	var a := (h / 24.0 - 0.25) * TAU  # 0 at 06:00, PI/2 at noon, PI at 18:00
	var sun_dir := Vector3(cos(a), sin(a), 0.35).normalized()
	var moon_dir := Vector3(-cos(a) * 0.9, -sin(a), -0.3).normalized()
	var e := sun_dir.y
	var p := palette(e, h > 12.0)

	sun.global_basis = Basis.looking_at(-sun_dir, Vector3.UP)
	moon.global_basis = Basis.looking_at(-moon_dir, Vector3.UP)
	var day := smoothstep(-0.03, 0.12, e)
	var golden := smoothstep(-0.06, 0.04, e) * (1.0 - smoothstep(0.12, 0.32, e))
	var overcast := Weather.cloud * 0.55 + Weather.fog * 0.25
	sun.light_energy = day * lerpf(1.2, 1.02, smoothstep(0.1, 0.5, e)) * (1.0 - overcast)
	sun.visible = e > -0.03
	sun.light_color = p["sun"]
	moon.light_energy = smoothstep(0.0, 0.25, moon_dir.y) * 0.42 * (1.0 - Weather.cloud * 0.6)
	moon.visible = moon_dir.y > 0.0 and not sun.visible

	var top: Color = p["top"]
	var horizon: Color = p["horizon"]
	# Weather: grey the sky down under cloud and rain, whiten it in fog.
	var lum := top.get_luminance()
	top = top.lerp(Color(lum, lum, lum) * 0.9, Weather.cloud * 0.6 + Weather.rain * 0.2)
	lum = horizon.get_luminance()
	horizon = horizon.lerp(Color(lum, lum, lum), Weather.cloud * 0.5)
	horizon = horizon.lerp(Color(0.78, 0.8, 0.82) * (0.25 + day * 0.75), Weather.fog * 0.7)
	_sky_mat.set_shader_parameter("top_color", top)
	_sky_mat.set_shader_parameter("horizon_color", horizon)
	_sky_mat.set_shader_parameter("ground_color", horizon.darkened(0.55))
	_sky_mat.set_shader_parameter("sun_direction", sun_dir)
	_sky_mat.set_shader_parameter("moon_direction", moon_dir)
	_sky_mat.set_shader_parameter("sun_color", sun.light_color)
	_sky_mat.set_shader_parameter("twilight", golden * (1.0 - Weather.cloud * 0.6))
	var stars := (1.0 - smoothstep(-0.25, -0.06, e)) * (1.0 - Weather.cloud * 0.9)
	_sky_mat.set_shader_parameter("star_intensity", stars)
	var night := 1.0 - smoothstep(-0.2, 0.05, e)
	var cloud_col := Color(1, 1, 1).lerp(horizon, 0.3 + golden * 0.3).lerp(Color(0.1, 0.12, 0.22), night * 0.85)
	_sky_mat.set_shader_parameter("cloud_color", cloud_col.darkened(Weather.rain * 0.45))
	_sky_mat.set_shader_parameter("cloud_coverage", lerpf(0.42, 0.9, Weather.cloud))

	var amb: Color = p["ambient"]
	_env.ambient_light_color = amb.lerp(Color(0.7, 0.72, 0.75), overcast * 0.5)
	_env.ambient_light_energy = float(p["amb_e"]) * (1.0 + overcast * 0.25)
	var fog_col: Color = p["fog"]
	_env.fog_light_color = fog_col.lerp(horizon, Weather.fog * 0.6)
	_env.fog_density = 0.0016 + Weather.fog * 0.022 + Weather.rain * 0.006
	_env.fog_sun_scatter = golden * 0.35 + day * 0.04
	# Low valley mist at dawn, thinner at night.
	var dawn := (1.0 - smoothstep(0.05, 0.25, e)) * smoothstep(-0.2, -0.02, e) * (0.0 if h > 12.0 else 1.0)
	_env.fog_height_density = dawn * 0.14 + night * 0.035 + Weather.fog * 0.05
	_env.adjustment_saturation = lerpf(float(p["sat"]), 0.85, overcast * 0.6)
	_env.glow_intensity = float(p["glow"])
	_env.glow_hdr_threshold = lerpf(0.8, 1.5, day)  # lamps bloom at night; sunlit ground doesn't haze by day
	if window_glow:
		window_glow.emission_energy_multiplier = night * 2.4 * (1.0 if EventBus.power_on else 0.0)

	RenderingServer.global_shader_parameter_set("sky_top_color", top)
	RenderingServer.global_shader_parameter_set("sky_horizon_color", horizon)
	RenderingServer.global_shader_parameter_set("sun_light_dir", sun_dir if sun.visible else moon_dir)
	RenderingServer.global_shader_parameter_set("sun_light_color", sun.light_color * day + Color(0.4, 0.5, 0.8) * (1.0 - day) * 0.5)
	RenderingServer.global_shader_parameter_set("daylight", day)
	RenderingServer.global_shader_parameter_set("wind_strength", 1.0 + Weather.rain * 1.3 + Weather.cloud * 0.4 + (0.3 if TimeManager.season() == 2 else 0.0))
	_update_season()


## Seasonal colours for leaves, grass and frost: [leaf rgb+amount, grass rgb+amount, frost].
const SEASON_LOOK := [
	[Vector4(0.45, 0.74, 0.3, 0.35), Vector4(0.4, 0.72, 0.3, 0.25), 0.0],   # spring: fresh and bright
	[Vector4(0.3, 0.5, 0.22, 0.0), Vector4(0.64, 0.66, 0.3, 0.22), 0.0],    # summer: deep leaves, sun-bleached grass
	[Vector4(0.92, 0.46, 0.12, 0.72), Vector4(0.64, 0.5, 0.26, 0.38), 0.0], # autumn: gold and red
	[Vector4(0.5, 0.42, 0.34, 0.6), Vector4(0.7, 0.74, 0.7, 0.42), 0.45],   # winter: bare and frosted
]


func _update_season() -> void:
	var b := TimeManager.season_blend()
	var a: Array = SEASON_LOOK[int(b) % 4]
	var n: Array = SEASON_LOOK[(int(b) + 1) % 4]
	var t := b - floorf(b)
	RenderingServer.global_shader_parameter_set("season_leaf", (a[0] as Vector4).lerp(n[0], t))
	RenderingServer.global_shader_parameter_set("season_grass", (a[1] as Vector4).lerp(n[1], t))
	var frost := lerpf(float(a[2]), float(n[2]), t)
	RenderingServer.global_shader_parameter_set("season_frost", maxf(frost, Weather.snow_cover))

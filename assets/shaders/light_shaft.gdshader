shader_type spatial;
// Soft shafts of sunlight slanting down through the forest canopy. Each shaft
// leans towards the sun, fades in by day (strongest in the low morning and
// evening sun) and fades out when you walk right up to it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 0.16;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
global uniform vec3 sun_light_dir;
global uniform vec4 sun_light_color;
global uniform float daylight;

varying float seed;

void vertex() {
	vec3 s = normalize(sun_light_dir);
	vec2 lean = s.xz / max(s.y, 0.5);
	float len = length(lean);
	lean *= min(len, 0.45) / max(len, 0.001);  // a gentle slant, never a long streak
	VERTEX.xz += lean * VERTEX.y;
	seed = fract(MODEL_MATRIX[3].x * 0.137 + MODEL_MATRIX[3].z * 0.311);
}

void fragment() {
	float edge = sin(UV.x * PI);
	float vertical = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float shimmer = 0.75 + 0.25 * sin(TIME * (0.4 + seed) + seed * 20.0 + UV.x * 3.0);
	float near = smoothstep(4.0, 12.0, -VERTEX.z) * (1.0 - smoothstep(24.0, 38.0, -VERTEX.z));  // only nearby shafts
	// Soften where the shaft meets the ground.
	float raw = texture(depth_texture, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float soft = clamp((-v.z / v.w + VERTEX.z) * 0.5, 0.0, 1.0);
	float facing = smoothstep(0.25, 0.75, abs(dot(normalize(NORMAL), VIEW)));  // no thin streaks when seen edge-on
	float low_sun =1.0 - smoothstep(0.25, 0.8, normalize(sun_light_dir).y);
	float a = facing * edge * edge * vertical * shimmer * near * soft * daylight * (0.12 + low_sun) * strength;
	ALBEDO = sun_light_color.rgb * a;
}

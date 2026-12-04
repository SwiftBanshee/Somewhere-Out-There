shader_type spatial;
// Grass tufts that sway in the wind, with gusts rolling across the meadows.
// Colour comes from the mesh's vertex colours (dark at the root, light at the
// tip) times the per-instance tint; tips catch the light, and the sun shines
// through the blades when it's behind them.
render_mode cull_disabled, specular_disabled;

uniform float sway_strength = 0.14;
uniform float sway_speed = 1.6;
global uniform float wind_strength;
global uniform vec4 season_grass;
global uniform float season_frost;

varying float tip;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = VERTEX.y;
	tip = clamp(k * 2.2, 0.0, 1.0);
	float t = TIME * sway_speed;
	// A slow gust front travelling across the map.
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 - w.x * 0.045 - w.z * 0.03);
	float amp = sway_strength * wind_strength * gust;
	float sway = sin(t + w.x * 0.35 + w.z * 0.22) * 0.6 + sin(t * 1.7 + w.z * 0.5) * 0.4;
	VERTEX.x += (sway + gust * 0.8) * amp * k;
	VERTEX.z += cos(t * 0.8 + w.x * 0.3) * amp * 0.5 * k;
}

void fragment() {
	vec3 col = mix(COLOR.rgb, season_grass.rgb * (0.75 + tip * 0.45), season_grass.a);
	col = mix(col, vec3(0.88, 0.92, 0.97), season_frost * tip * 0.7);  // frosted tips in winter
	ALBEDO = col * (0.92 + tip * 0.18);
	ROUGHNESS = 0.95;
	BACKLIGHT = col * 0.45 * tip;
}

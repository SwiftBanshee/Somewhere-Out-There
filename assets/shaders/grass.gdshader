shader_type spatial;
// Grass tufts that sway in the wind. Colour comes from the mesh's vertex
// colours (dark at the root, light at the tip) times the per-instance tint.
render_mode cull_disabled, specular_disabled;

uniform float sway_strength = 0.14;
uniform float sway_speed = 1.6;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = VERTEX.y;
	float t = TIME * sway_speed;
	float sway = sin(t + w.x * 0.35 + w.z * 0.22) * 0.6 + sin(t * 1.7 + w.z * 0.5) * 0.4;
	VERTEX.x += sway * sway_strength * k;
	VERTEX.z += cos(t * 0.8 + w.x * 0.3) * sway_strength * 0.5 * k;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}

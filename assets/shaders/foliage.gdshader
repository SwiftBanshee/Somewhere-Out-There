shader_type spatial;
// Trees and bushes (MeshKit vertex colours x per-instance tint). Leaves sway in
// the wind - more towards the top, trunks barely move - glow softly when the
// sun shines through them, and change with the seasons: fresh in spring, gold
// and red in autumn (each tree its own shade), bare-brown and frosted in winter.
// Evergreens (deciduous = false) keep their colour and only catch the frost.

uniform float sway = 0.05;        // metres of sway per metre of height
uniform float stiff_height = 1.0; // nothing below this moves
uniform bool deciduous = true;
global uniform float wind_strength;
global uniform vec4 season_leaf;   // rgb: the season's leaf colour, a: how much
global uniform float season_frost;

varying float leafy;
varying float seed;

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;  // each tree sways on its own phase
	seed = fract(sin(dot(w.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float k = max(VERTEX.y - stiff_height, 0.0);
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 - w.x * 0.045 - w.z * 0.03);
	float t = TIME * 1.1 + w.x * 0.21 + w.z * 0.17;
	float amp = sway * wind_strength * gust * k;
	VERTEX.x += (sin(t) * 0.7 + gust * 0.5) * amp;
	VERTEX.z += sin(t * 0.83 + 1.3) * amp * 0.6;
	// Leaves also flutter a little on their own.
	VERTEX += vec3(sin(TIME * 3.1 + VERTEX.y * 4.0 + w.x), 0.0, cos(TIME * 2.7 + VERTEX.x * 4.0 + w.z)) * 0.012 * k * wind_strength;
	leafy = clamp((COLOR.g - max(COLOR.r, COLOR.b)) * 8.0, 0.0, 1.0);
}

void fragment() {
	vec3 col = COLOR.rgb;
	// Seasonal leaves: each tree drifts a little towards red or towards gold.
	vec3 target = season_leaf.rgb * vec3(1.0 + (seed - 0.5) * 0.2, 0.35 + seed * 1.0, 1.0);
	float amount = season_leaf.a * leafy * (deciduous ? 1.0 : 0.15) * (0.75 + seed * 0.5);
	col = mix(col, target * (0.8 + COLOR.g * 0.8), clamp(amount, 0.0, 1.0));
	// Frost settles on whatever faces the sky.
	vec3 world_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	col = mix(col, vec3(0.88, 0.92, 0.97), season_frost * smoothstep(0.2, 0.8, world_n.y));
	ALBEDO = col;
	ROUGHNESS = 0.9;
	BACKLIGHT = col * vec3(0.55, 0.6, 0.35) * leafy;
}

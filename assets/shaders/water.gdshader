shader_type spatial;
// Stylised low-poly water: gentle waves, faceted shading, depth tint and
// a soft foam line where the water meets the shore.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.35, 0.72, 0.76, 0.55);
uniform vec4 deep_color : source_color = vec4(0.08, 0.3, 0.45, 0.92);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float depth_range = 3.0;
uniform float foam_width = 0.35;
uniform float wave_height = 0.05;
uniform float wave_speed = 1.1;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.7 + TIME * wave_speed) * wave_height
		+ cos(w.z * 0.55 + TIME * wave_speed * 0.8) * wave_height;
}

void fragment() {
	// Faceted (flat) normal from screen-space derivatives for the low-poly look.
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));

	float raw_depth = texture(depth_texture, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
	view.xyz /= view.w;
	float water_depth = clamp(-view.z - (-VERTEX.z), 0.0, 100.0);

	float t = clamp(water_depth / depth_range, 0.0, 1.0);
	vec4 col = mix(shallow_color, deep_color, t);
	float foam = 1.0 - smoothstep(0.0, foam_width, water_depth);
	foam *= 0.6 + 0.4 * sin(TIME * 2.0 + VERTEX.x * 3.0);

	ALBEDO = mix(col.rgb, foam_color.rgb, foam * 0.8);
	ALPHA = clamp(mix(col.a, 1.0, foam * 0.7), 0.0, 1.0);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}

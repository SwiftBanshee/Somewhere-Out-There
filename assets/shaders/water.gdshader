shader_type spatial;
// Stylised low-poly water: faceted waves, see-through shallows that bend what's
// underneath, a sky reflection that grows at grazing angles, sparkling sun glints,
// depth tint and a soft foam line where the water meets the shore.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.3, 0.68, 0.72, 0.55);
uniform vec4 deep_color : source_color = vec4(0.06, 0.26, 0.4, 0.92);
uniform vec4 foam_color : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float depth_range = 3.0;
uniform float foam_width = 0.35;
uniform float wave_height = 0.05;
uniform float wave_speed = 1.1;
uniform float refraction = 0.025;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

global uniform vec4 sky_top_color;
global uniform vec4 sky_horizon_color;
global uniform vec3 sun_light_dir;
global uniform vec4 sun_light_color;
global uniform float daylight;
global uniform float wind_strength;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wh = wave_height * (0.8 + wind_strength * 0.3);
	VERTEX.y += sin(w.x * 0.7 + TIME * wave_speed) * wh
		+ cos(w.z * 0.55 + TIME * wave_speed * 0.8) * wh
		+ sin((w.x + w.z) * 1.3 + TIME * wave_speed * 1.7) * wh * 0.35;
}

float view_depth(vec2 uv, float raw, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, raw, 1.0);
	return -v.z / v.w;
}

void fragment() {
	// Faceted (flat) normal from screen-space derivatives for the low-poly look.
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = n;
	float surface_z = -VERTEX.z;

	// Bend the view of the bottom a little along the facet's tilt (not where something is in front).
	vec2 offset = (n.xy) * refraction;
	vec2 ruv = SCREEN_UV + offset;
	float bent_depth = view_depth(ruv, texture(depth_texture, ruv).r, INV_PROJECTION_MATRIX);
	if (bent_depth < surface_z) {
		ruv = SCREEN_UV;
		bent_depth = view_depth(ruv, texture(depth_texture, ruv).r, INV_PROJECTION_MATRIX);
	}
	float water_depth = clamp(bent_depth - surface_z, 0.0, 100.0);
	float t = clamp(water_depth / depth_range, 0.0, 1.0);
	vec3 bottom = texture(screen_texture, ruv).rgb;
	vec3 body = mix(shallow_color.rgb, deep_color.rgb, t) * mix(0.1, 1.0, daylight);  // the water's own colour fades at night
	// Shallows show the bottom; deep water hides it.
	vec3 col = mix(bottom * mix(vec3(0.85, 1.0, 1.0), body * 1.6, 0.55), body, mix(shallow_color.a, deep_color.a, t) * 0.85);

	// Sky reflection (Fresnel): stronger when you look across the water.
	vec3 world_n = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 world_v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	vec3 refl_dir = reflect(-world_v, world_n);
	vec3 sky = mix(sky_horizon_color.rgb, sky_top_color.rgb, clamp(refl_dir.y * 2.5 + 0.25, 0.0, 1.0)) * 0.8;
	col = mix(col, sky, clamp(0.08 + fres * 0.5, 0.0, 0.55));

	// Sun (or moon) glints on facets that point just right, with a little sparkle.
	vec3 half_v = normalize(normalize(sun_light_dir) + world_v);
	float spec = pow(clamp(dot(world_n, half_v), 0.0, 1.0), 260.0);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sparkle = step(0.93, hash(floor(wp.xz * 3.0) + floor(TIME * 4.0)));
	col += sun_light_color.rgb * (spec * 2.2 + spec * sparkle * 4.0) * mix(0.35, 1.0, daylight);

	// Foam at the shoreline, breathing in and out.
	float foam = 1.0 - smoothstep(0.0, foam_width, water_depth);
	foam *= 0.6 + 0.4 * sin(TIME * 2.0 + wp.x * 3.0 + wp.z * 2.0);
	col = mix(col, foam_color.rgb * mix(0.35, 1.0, daylight), foam * 0.8);

	ALBEDO = vec3(0.0);
	EMISSION = col;  // lit by hand above, so it matches the sky exactly
	ALPHA = 1.0;
	ROUGHNESS = 0.1;
	SPECULAR = 0.2;
}

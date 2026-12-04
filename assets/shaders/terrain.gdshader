shader_type spatial;
// The ground. Colours come from the terrain's vertex colours (grass, paths,
// rock, sand). The grassy parts follow the seasons - fresh green in spring,
// sun-bleached gold in summer, russet in autumn, pale and frosted in winter -
// while paths, rock and sand stay as they are.

global uniform vec4 season_grass;  // rgb: the season's grass colour, a: how much
global uniform float season_frost;   // frost, and snow cover when it's been snowing
uniform float wet = 0.0;              // darker and shinier after rain

varying float green;

void vertex() {
	green = clamp((COLOR.g - max(COLOR.r, COLOR.b)) * 7.0, 0.0, 1.0);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(col, season_grass.rgb * (lum / 0.5), season_grass.a * green);
	vec3 world_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// Light frost only whitens the grass; real snow (frost > 0.6) covers paths too.
	float cover = mix(green, 1.0, smoothstep(0.55, 0.9, season_frost));
	col = mix(col, vec3(0.88, 0.91, 0.96), clamp(season_frost * 1.1, 0.0, 0.92) * cover * smoothstep(0.45, 0.9, world_n.y));
	ALBEDO = col * (1.0 - wet * 0.22);
	ROUGHNESS = 1.0 - wet * 0.45;
	SPECULAR = 0.3;
}

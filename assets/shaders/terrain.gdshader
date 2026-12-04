shader_type spatial;
// The ground. Colours come from the terrain's vertex colours (grass, paths,
// rock, sand). The grassy parts follow the seasons - fresh green in spring,
// sun-bleached gold in summer, russet in autumn, pale and frosted in winter -
// while paths, rock and sand stay as they are.

global uniform vec4 season_grass;  // rgb: the season's grass colour, a: how much
global uniform float season_frost;

varying float green;

void vertex() {
	green = clamp((COLOR.g - max(COLOR.r, COLOR.b)) * 7.0, 0.0, 1.0);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(col, season_grass.rgb * (lum / 0.5), season_grass.a * green);
	vec3 world_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	col = mix(col, vec3(0.86, 0.9, 0.95), season_frost * green * smoothstep(0.6, 0.95, world_n.y) * 0.8);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.3;
}

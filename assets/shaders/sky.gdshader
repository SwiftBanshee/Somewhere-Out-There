shader_type sky;
// Stylised sky: colour gradient, sun & moon discs, twinkling stars and
// drifting clouds. All colours are driven every frame by DayNightCycle.

uniform vec3 top_color : source_color = vec3(0.25, 0.5, 0.9);
uniform vec3 horizon_color : source_color = vec3(0.75, 0.86, 0.97);
uniform vec3 ground_color : source_color = vec3(0.32, 0.38, 0.33);
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_direction = vec3(0.0, -1.0, 0.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform float star_intensity = 0.0;
uniform float cloud_coverage = 0.42;
uniform float sun_size = 0.045;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash3(vec3(i, 1.0));
	float b = hash3(vec3(i + vec2(1.0, 0.0), 1.0));
	float c = hash3(vec3(i + vec2(0.0, 1.0), 1.0));
	float d = hash3(vec3(i + vec2(1.0, 1.0), 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += noise2(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(0.0, 0.5, h));
	col = mix(col, ground_color, smoothstep(0.0, -0.12, h));

	// Sun glow + disc.
	float sd = distance(dir, normalize(sun_direction));
	col += sun_color * exp(-sd * 5.0) * 0.35 * smoothstep(-0.2, 0.1, sun_direction.y);
	col = mix(col, sun_color * 1.6, smoothstep(sun_size, sun_size * 0.8, sd));

	if (!AT_CUBEMAP_PASS) {
		// Stars.
		if (star_intensity > 0.001 && h > 0.0) {
			vec3 cell = floor(dir * 220.0);
			float s = step(0.9965, hash3(cell));
			float twinkle = 0.6 + 0.4 * sin(TIME * 3.0 + hash3(cell + 7.0) * 50.0);
			col += vec3(s * twinkle * star_intensity) * smoothstep(0.0, 0.25, h);
		}
		// Moon.
		float md = distance(dir, normalize(moon_direction));
		col = mix(col, vec3(0.92, 0.94, 1.0), smoothstep(0.035, 0.03, md) * star_intensity);
		col += vec3(0.5, 0.6, 0.8) * exp(-md * 12.0) * 0.12 * star_intensity;
		// Clouds.
		if (h > 0.0) {
			vec2 uv = dir.xz / (h + 0.12) * 0.6 + vec2(TIME * 0.006, TIME * 0.002);
			float c = fbm(uv * 1.4);
			c = smoothstep(1.0 - cloud_coverage, 1.0 - cloud_coverage + 0.22, c);
			c *= smoothstep(0.0, 0.18, h);
			col = mix(col, cloud_color, c * 0.85);
		}
	}
	COLOR = col;
}

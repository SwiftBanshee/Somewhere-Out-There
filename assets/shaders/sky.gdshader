shader_type sky;
// Stylised sky: colour gradient, a warm glow that gathers around the sun at
// sunrise and sunset, sun & moon discs, sun-lit drifting clouds, twinkling
// stars and a faint milky way. Colours are driven every frame by DayNightCycle.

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
uniform float twilight = 0.0;  // 0..1, how much sunrise/sunset glow there is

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
	vec3 sdir = normalize(sun_direction);
	float h = dir.y;
	// Gradient: a softer, wider horizon band, then the zenith colour.
	vec3 col = mix(horizon_color, top_color, smoothstep(-0.02, 0.55, pow(max(h, 0.0), 0.8)));

	// Sunrise / sunset: warm light pooled along the horizon on the sun's side.
	vec2 flat_dir = normalize(dir.xz + vec2(1e-4));
	vec2 flat_sun = normalize(sdir.xz + vec2(1e-4));
	float toward = max(dot(flat_dir, flat_sun), 0.0);
	float band = exp(-max(h, 0.0) * 7.0) * smoothstep(-0.1, 0.02, h);
	col += sun_color * twilight * band * (0.15 + pow(toward, 3.0) * 0.75);
	// The opposite sky goes a little pink-violet (the "belt of Venus").
	col = mix(col, vec3(0.62, 0.45, 0.62), twilight * band * pow(max(-dot(flat_dir, flat_sun), 0.0), 2.0) * 0.35);

	col = mix(col, ground_color, smoothstep(0.0, -0.12, h));

	// Sun: a halo that widens when the sun is low, and the disc.
	float sd = distance(dir, sdir);
	float above = smoothstep(-0.2, 0.1, sdir.y);
	col += sun_color * exp(-sd * mix(5.0, 2.5, twilight)) * (0.3 + twilight * 0.35) * above;
	col = mix(col, sun_color * 1.8, smoothstep(sun_size, sun_size * 0.8, sd));

	if (!AT_CUBEMAP_PASS) {
		if (star_intensity > 0.001 && h > 0.0) {
			// Milky way: a soft, lumpy band across the sky.
			vec3 axis = normalize(vec3(0.35, 0.25, 1.0));
			float band_d = abs(dot(dir, axis));
			float mw = exp(-band_d * band_d * 28.0) * (0.45 + 0.55 * fbm(dir.xy * 6.0 + dir.z * 3.0));
			col += vec3(0.32, 0.36, 0.55) * mw * 0.22 * star_intensity * smoothstep(0.0, 0.3, h);
			// Stars, a few of them warm or blue, more of them inside the milky way.
			vec3 cell = floor(dir * 220.0);
			float rnd = hash3(cell);
			float s = step(0.9962 - mw * 0.004, rnd);
			float twinkle = 0.55 + 0.45 * sin(TIME * 3.0 + hash3(cell + 7.0) * 50.0);
			vec3 tint = mix(vec3(1.0, 0.85, 0.7), vec3(0.75, 0.85, 1.0), hash3(cell + 3.0));
			col += tint * s * twinkle * star_intensity * smoothstep(0.0, 0.25, h) * 1.2;
		}
		// Moon and its glow.
		float md = distance(dir, normalize(moon_direction));
		col = mix(col, vec3(0.92, 0.94, 1.0), smoothstep(0.035, 0.03, md) * star_intensity);
		col += vec3(0.45, 0.55, 0.85) * (exp(-md * 12.0) * 0.14 + exp(-md * 3.0) * 0.05) * star_intensity;
		// Clouds, lit from the sun's side and darker underneath.
		if (h > 0.0) {
			vec2 uv = dir.xz / (h + 0.12) * 0.6 + vec2(TIME * 0.006, TIME * 0.002);
			float c = fbm(uv * 1.4);
			float c2 = fbm(uv * 1.4 + flat_sun * 0.18);  // a step towards the sun
			float lit = clamp((c - c2) * 4.0 + 0.55, 0.0, 1.0);
			c = smoothstep(1.0 - cloud_coverage, 1.0 - cloud_coverage + 0.22, c);
			c *= smoothstep(0.0, 0.18, h);
			vec3 ccol = cloud_color * mix(0.72, 1.12, lit);
			// Edges glow with sun colour when the sun is low and near.
			ccol += sun_color * twilight * (1.0 - c) * (0.35 + pow(toward, 4.0) * 0.8);
			col = mix(col, ccol, c * 0.88);
		}
	}
	COLOR = col;
}

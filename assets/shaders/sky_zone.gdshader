// Stylised zone sky for Tux Run: gradient, sun with halo, two layers of
// low-poly mountain silhouettes on the horizon and drifting puffy clouds.
// All procedural, no textures. The game camera never turns, so the sky
// reads like a painted diorama backdrop. Works on Mobile and Compatibility.
shader_type sky;

group_uniforms gradient;
uniform vec4 sky_top : source_color = vec4(0.435, 0.741, 0.949, 1.0);
uniform vec4 sky_horizon : source_color = vec4(0.965, 0.984, 1.0, 1.0);
uniform vec4 ground : source_color = vec4(0.894, 0.945, 0.980, 1.0);
uniform float curve : hint_range(0.1, 4.0) = 0.55;

group_uniforms sun;
uniform vec3 sun_dir = vec3(0.5, 0.2, -0.84);
uniform vec4 sun_color : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform float sun_size = 0.035;

group_uniforms mountains;
uniform vec4 far_color : source_color = vec4(0.78, 0.88, 0.97, 1.0);
uniform vec4 near_color : source_color = vec4(0.62, 0.79, 0.94, 1.0);
uniform vec4 cap_color : source_color = vec4(0.98, 0.99, 1.0, 1.0);
uniform float far_height = 0.085;
uniform float near_height = 0.06;

group_uniforms clouds;
uniform vec4 cloud_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 cloud_shade : source_color = vec4(0.84, 0.91, 0.98, 1.0);
uniform float cloud_speed = 0.004;

// Jagged triangle-wave ridge: sum of a few sharp peaks.
float ridge(float a, float seed) {
	float h = 0.0;
	h += 1.0 - abs(fract(a * 1.3 + seed) * 2.0 - 1.0);
	h += 0.6 * (1.0 - abs(fract(a * 2.9 + seed * 1.7) * 2.0 - 1.0));
	h += 0.35 * (1.0 - abs(fract(a * 6.1 + seed * 3.1) * 2.0 - 1.0));
	return h / 1.95;
}

float puff(vec2 p, vec2 c, float r) {
	vec2 d = p - c;
	d.x -= round(d.x); // Wrap around so clouds never get cut at the seam.
	return 1.0 - smoothstep(r - 0.004, r + 0.004, length(d * vec2(1.0, 1.6)));
}

// One cloud: a flat-bottomed cluster of circles. Returns (coverage, shade).
vec2 cloud(vec2 p, vec2 c, float s) {
	float m = 0.0;
	m = max(m, puff(p, c + vec2(-0.09, 0.0) * s, 0.055 * s));
	m = max(m, puff(p, c + vec2(-0.02, 0.025) * s, 0.075 * s));
	m = max(m, puff(p, c + vec2(0.07, 0.012) * s, 0.06 * s));
	m = max(m, puff(p, c + vec2(0.13, -0.005) * s, 0.04 * s));
	m *= step(c.y - 0.03 * s, p.y);
	float shade = smoothstep(c.y - 0.03 * s, c.y + 0.01 * s, p.y);
	return vec2(m, shade);
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(sky_horizon.rgb, sky_top.rgb, pow(clamp(h, 0.0, 1.0), curve));

	// Sun disc with soft halo.
	float sd = dot(d, normalize(sun_dir));
	col = mix(col, sun_color.rgb, pow(max(sd, 0.0), 24.0) * 0.6);
	col = mix(col, vec3(1.0), smoothstep(1.0 - sun_size * 0.1, 1.0 - sun_size * 0.08, sd));

	// Azimuth around the viewer, 0..1.
	float az = atan(d.x, -d.z) / 6.2831853 + 0.5;

	// Clouds drift slowly sideways.
	vec2 p = vec2(az * 6.0 + TIME * cloud_speed, h);
	vec2 cp = p;
	vec2 c1 = cloud(cp, vec2(0.18, 0.2), 1.0);
	vec2 c2 = cloud(cp, vec2(0.62, 0.27), 0.8);
	vec2 c3 = cloud(cp, vec2(0.86, 0.14), 1.25);
	vec2 c4 = cloud(cp, vec2(0.42, 0.33), 0.6);
	float cm = max(max(c1.x, c2.x), max(c3.x, c4.x));
	float cs = max(max(c1.x * c1.y, c2.x * c2.y), max(c3.x * c3.y, c4.x * c4.y));
	col = mix(col, mix(cloud_shade.rgb, cloud_color.rgb, cs), cm);

	// Mountains: far pale range, then a nearer, bluer one with snow caps.
	float far_h = ridge(az * 7.0, 0.13) * far_height + 0.004;
	float near_h = ridge(az * 11.0, 0.57) * near_height - 0.012;
	if (h < far_h && h > -0.02) {
		col = mix(far_color.rgb, sky_horizon.rgb, 0.35);
		if (h > far_h - 0.018 && far_h > far_height * 0.6) col = cap_color.rgb;
	}
	if (h < near_h && h > -0.02) {
		col = near_color.rgb;
		if (h > near_h - 0.014 && near_h > near_height * 0.45) col = cap_color.rgb;
	}

	vec3 below = mix(sky_horizon.rgb, ground.rgb, clamp(-h * 6.0, 0.0, 1.0));
	COLOR = h >= -0.02 ? col : below;
}

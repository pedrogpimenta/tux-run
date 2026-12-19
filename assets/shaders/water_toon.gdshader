// Stylised toon water for the Ice Shelf: two-tone depth bands, gentle
// waves and sparkle streaks that scroll with the run. `scroll` is the
// distance travelled, set from script, so the water moves with the world.
shader_type spatial;
render_mode cull_back, specular_disabled, shadows_disabled;

uniform vec4 shallow : source_color = vec4(0.247, 0.69, 0.871, 1.0);
uniform vec4 deep : source_color = vec4(0.165, 0.498, 0.753, 1.0);
uniform vec4 foam : source_color = vec4(0.92, 0.98, 1.0, 1.0);
uniform float scroll = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_pos.z -= scroll;
	VERTEX.y += sin(world_pos.x * 0.35 + TIME * 1.2) * 0.12 + cos(world_pos.z * 0.25 + TIME) * 0.12;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = world_pos.xz;
	// Broad wavy bands between shallow and deep.
	float band = sin(p.x * 0.18 + sin(p.y * 0.07) * 2.0) * 0.5 + 0.5;
	band = smoothstep(0.45, 0.55, band);
	vec3 col = mix(deep.rgb, shallow.rgb, band * 0.6 + 0.2);
	// Sparkle streaks: short horizontal dashes on a jittered grid.
	vec2 cell = floor(p / vec2(3.0, 1.6));
	vec2 f = fract(p / vec2(3.0, 1.6));
	float rnd = hash(cell);
	float on = step(0.72, rnd);
	float dash = (1.0 - smoothstep(0.0, 0.08, abs(f.y - 0.5))) *
		(1.0 - smoothstep(0.15 + rnd * 0.15, 0.3 + rnd * 0.15, abs(f.x - 0.5)));
	float twinkle = 0.5 + 0.5 * sin(TIME * 3.0 + rnd * 20.0);
	col = mix(col, foam.rgb, dash * on * twinkle * 0.85);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += mix(0.75, 1.0, step(0.3, ndl)) * LIGHT_COLOR / PI;
}

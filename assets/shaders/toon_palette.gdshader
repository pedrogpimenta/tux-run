// Tux Run uber-shader for props, track, obstacles and Tux.
// Colour comes from the shared palette texture (UVs collapsed onto 16 px swatches)
// or from a single swatch picked in the inspector. Vertex colour RGB is treated as
// baked ambient occlusion (white = no AO), so meshes without vertex colours just work.
// Works on the Compatibility and Mobile renderers. See docs/art-direction.md.
shader_type spatial;
render_mode cull_back, specular_disabled;

group_uniforms colour;
uniform sampler2D palette : source_color, filter_nearest, repeat_disable, hint_default_white;
// When true, ignore mesh UVs and use one swatch from the 16x16 grid (column, row).
uniform bool use_swatch = false;
uniform ivec2 swatch = ivec2(0, 0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float vertex_ao_strength : hint_range(0.0, 1.0) = 1.0;

group_uniforms toon;
// Where the lit/shadow edge sits on N.L, and how soft it is.
uniform float ramp_threshold : hint_range(-1.0, 1.0) = 0.15;
uniform float ramp_softness : hint_range(0.001, 0.5) = 0.06;
// Brightness of the shadow side relative to the lit side.
uniform float shadow_level : hint_range(0.0, 1.0) = 0.62;
uniform vec4 shadow_tint : source_color = vec4(0.78, 0.80, 1.0, 1.0);

group_uniforms rim;
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.35;
uniform float rim_power : hint_range(0.5, 8.0) = 3.0;

group_uniforms glow;
// Pickups and power-ups: add emissive glow from the albedo colour.
uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;

void fragment() {
	vec2 uv = use_swatch ? (vec2(swatch) + 0.5) / 16.0 : UV;
	vec3 base = texture(palette, uv).rgb * tint.rgb;
	vec3 ao = mix(vec3(1.0), COLOR.rgb, vertex_ao_strength);
	ALBEDO = base * ao;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color.rgb * fresnel * rim_strength + base * emission_strength;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(ramp_threshold - ramp_softness, ramp_threshold + ramp_softness, ndl);
	// Crisp edge for cast shadows too, so they match the toon ramp.
	lit *= smoothstep(0.4, 0.6, ATTENUATION);
	vec3 shade = mix(shadow_level * shadow_tint.rgb, vec3(1.0), lit);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / PI;
}

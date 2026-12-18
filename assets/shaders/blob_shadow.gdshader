// Soft round blob shadow for a quad under Tux, obstacles and pickups.
// Cheaper than real-time shadows and the preferred option on low-end phones.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 shadow_color : source_color = vec4(0.118, 0.133, 0.188, 0.45);
uniform float softness : hint_range(0.01, 1.0) = 0.55;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * (1.0 - smoothstep(1.0 - softness, 1.0, d));
}

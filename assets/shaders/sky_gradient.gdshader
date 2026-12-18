// Unshaded two-colour gradient sky for Tux Run zones. Cheap on mobile: no HDRI, no clouds.
// Set the colours from assets/art/palette/palette.json (row per zone: sky_top, sky_horizon).
shader_type sky;

uniform vec4 sky_top : source_color = vec4(0.804, 0.922, 1.0, 1.0);
uniform vec4 sky_horizon : source_color = vec4(0.965, 0.984, 1.0, 1.0);
uniform vec4 ground : source_color = vec4(0.894, 0.945, 0.980, 1.0);
// Higher = the horizon colour hugs the horizon more tightly.
uniform float curve : hint_range(0.1, 4.0) = 0.8;

void sky() {
	float h = EYEDIR.y;
	vec3 up = mix(sky_horizon.rgb, sky_top.rgb, pow(clamp(h, 0.0, 1.0), curve));
	vec3 down = mix(sky_horizon.rgb, ground.rgb, clamp(-h * 6.0, 0.0, 1.0));
	COLOR = h >= 0.0 ? up : down;
}

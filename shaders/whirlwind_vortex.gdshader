shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 primary_color : source_color = vec4(0.22, 0.78, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(0.8, 0.96, 1.0, 1.0);
uniform float spin_speed = 7.5;
uniform float opacity : hint_range(0.0, 1.0) = 0.9;

void fragment() {
	vec2 centered = UV * 2.0 - vec2(1.0);
	float dist = length(centered);
	float angle = atan(centered.y, centered.x);

	float ring_mask = smoothstep(0.28, 0.55, dist) * (1.0 - smoothstep(0.82, 1.0, dist));
	float swirl1 = sin(angle * 4.0 - TIME * spin_speed + dist * 9.0) * 0.5 + 0.5;
	float swirl2 = sin(angle * 7.0 - TIME * (spin_speed * 1.45) - dist * 6.0) * 0.5 + 0.5;
	float streak = pow(swirl1 * 0.65 + swirl2 * 0.35, 1.6);

	vec3 col = mix(primary_color.rgb, hot_color.rgb, streak * 0.75);
	ALBEDO = col * (1.5 + streak * 2.2);
	ALPHA = clamp(ring_mask * (0.28 + streak * 0.72) * opacity, 0.0, 1.0);
}

shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 shield_color : source_color = vec4(0.96, 0.76, 0.28, 1.0);
uniform float pulse_speed = 3.0;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);
	float scan = sin(UV.y * 28.0 - TIME * pulse_speed) * 0.5 + 0.5;
	float pulse = 0.75 + 0.25 * sin(TIME * 4.0);
	ALBEDO = shield_color.rgb * (1.4 + fresnel * 2.0) * pulse;
	ALPHA = clamp((0.12 + fresnel * 0.75 + scan * 0.08) * 0.65, 0.0, 0.85);
}

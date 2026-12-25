shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 void_color : source_color = vec4(0.012, 0.038, 0.095, 1.0);
uniform vec4 primary_color : source_color = vec4(0.09, 0.52, 0.98, 1.0);
uniform vec4 hot_color : source_color = vec4(0.68, 0.94, 1.0, 1.0);
uniform float spin_speed = 2.2;
uniform float opacity : hint_range(0.0, 1.0) = 0.96;

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, (0.5 - UV.y) * 2.0);

	// Pointed gothic lancet arch mask matching the stone archivolt opening
	float arch_y = clamp((p.y + 0.14) / 1.14, 0.0, 1.0);
	float half_width = mix(0.88, 0.0, pow(arch_y, 1.52));
	float side_dist = half_width - abs(p.x);
	float bottom_mask = smoothstep(-0.98, -0.84, p.y);
	float arch_mask = smoothstep(0.0, 0.12, side_dist) * bottom_mask * step(p.y, 0.96);

	vec2 swirl_uv = vec2(p.x * 1.12, p.y * 0.9 + 0.08);
	float r = length(swirl_uv);
	float a = atan(swirl_uv.y, swirl_uv.x);

	float arm1 = sin(a * 4.0 - TIME * spin_speed + r * 11.0) * 0.5 + 0.5;
	float arm2 = sin(a * 7.0 - TIME * (spin_speed * 1.4) + r * 15.0) * 0.5 + 0.5;
	float wave = sin(r * 20.0 - TIME * 3.8 - a * 3.0) * 0.5 + 0.5;

	float ribbons = pow(arm1 * 0.6 + arm2 * 0.4, 2.35);
	float rim_glow = smoothstep(0.24, 0.0, side_dist) * arch_mask;
	float core_fade = smoothstep(0.05, 0.45, r);

	vec3 col = mix(void_color.rgb, primary_color.rgb, clamp(ribbons * 0.92 * core_fade + wave * 0.16 + rim_glow * 0.45, 0.0, 1.0));
	col = mix(col, hot_color.rgb, clamp(pow(ribbons, 2.2) * 0.78 + rim_glow * 0.72, 0.0, 1.0));

	ALBEDO = col * (1.15 + rim_glow * 0.7 + pow(ribbons, 2.0) * 0.75);
	ALPHA = clamp(arch_mask * (0.86 + ribbons * 0.14) * opacity, 0.0, 1.0);
}

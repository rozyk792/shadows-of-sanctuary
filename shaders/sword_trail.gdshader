shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 core_color : source_color = vec4(0.55, 0.92, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.12, 0.45, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.35;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// UV.x goes along the arc (0 = tail, 1 = leading blade tip)
	// UV.y goes across ribbon width (0 = inner edge, 1 = outer blade edge)
	float arc_pos = UV.x;
	float head = progress * 1.35;
	float trail_mask = smoothstep(head - 0.85, head, arc_pos) * (1.0 - smoothstep(head, head + 0.14, arc_pos));
	float width_mask = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.72, UV.y);
	float blade_hot = smoothstep(0.55, 0.95, UV.y);

	vec3 col = mix(edge_color.rgb, core_color.rgb, blade_hot * 0.85 + 0.15);
	float alpha = trail_mask * width_mask * opacity * (0.55 + 0.45 * arc_pos);

	ALBEDO = col * (1.8 + blade_hot * 1.6);
	ALPHA = clamp(alpha, 0.0, 1.0);
}

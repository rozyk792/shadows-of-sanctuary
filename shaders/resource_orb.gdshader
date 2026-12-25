shader_type canvas_item;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 deep_color : source_color = vec4(0.45, 0.03, 0.05, 1.0);
uniform vec4 bright_color : source_color = vec4(0.95, 0.16, 0.14, 1.0);
uniform vec4 foam_color : source_color = vec4(1.0, 0.58, 0.45, 1.0);
uniform float time_offset = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	// Glass sphere normal for realistic specular + rim lighting
	float z = sqrt(max(0.0001, 1.0 - r * r));
	vec3 n = normalize(vec3(p.x, p.y, z));

	// Dark smoked glass interior behind the liquid
	vec3 glass_bg = vec3(0.04, 0.045, 0.06) * (0.65 + 0.35 * z);

	// Animated liquid wave surface
	float t = TIME + time_offset;
	float wave = (sin(p.x * 5.2 + t * 2.6) * 0.032 + cos(p.x * 9.0 - t * 3.8) * 0.016) * sin(clamp(fill_ratio, 0.0, 1.0) * 3.14159);
	float liquid_top_y = 1.0 - fill_ratio * 2.0 + wave; // UV y=-1 top, +1 bottom

	float inside_liquid = smoothstep(liquid_top_y - 0.025, liquid_top_y + 0.025, p.y);
	float meniscus = exp(-abs(p.y - liquid_top_y) * 28.0) * step(0.02, fill_ratio) * step(fill_ratio, 0.985);

	// Internal swirling caustics
	float swirl = sin(p.x * 4.5 + p.y * 3.0 + t * 1.4) * cos(p.x * 3.2 - p.y * 5.0 - t * 1.9);
	float caustic = smoothstep(-0.2, 0.85, swirl) * 0.45;
	float depth_grad = clamp((p.y - liquid_top_y) * 0.55, 0.0, 1.0);

	vec3 liq_col = mix(bright_color.rgb, deep_color.rgb, depth_grad * 0.7 + r * 0.35);
	liq_col += bright_color.rgb * caustic * (1.0 - r * 0.6);
	liq_col += foam_color.rgb * meniscus * 0.85;

	vec3 col = mix(glass_bg, liq_col, inside_liquid);

	// Refractive glass rim darkening & Fresnel highlight
	float fresnel = pow(1.0 - z, 3.0);
	col *= mix(1.0, 0.48, pow(r, 4.0));
	col += vec3(0.75, 0.84, 0.95) * fresnel * 0.28;

	// Curved top-left glass specular highlight
	vec2 spec_p = p - vec2(-0.34, -0.36);
	float spec_main = exp(-dot(spec_p * vec2(1.15, 1.65), spec_p * vec2(1.15, 1.65)) * 12.0);
	vec2 spec_p2 = p - vec2(-0.2, -0.52);
	float spec_dot = exp(-dot(spec_p2, spec_p2) * 55.0);
	col += vec3(1.0) * (spec_main * 0.32 + spec_dot * 0.45);

	// Soft anti-aliased edge
	float edge_aa = 1.0 - smoothstep(0.96, 1.0, r);
	COLOR = vec4(col, edge_aa * 0.97);
}

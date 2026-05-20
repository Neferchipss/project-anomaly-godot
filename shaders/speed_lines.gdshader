shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	// Aspect-corrected space for the radial lines
	vec2 uv_corrected = vec2(uv.x * (SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x), uv.y);

	float angle = atan(uv_corrected.y, uv_corrected.x);
	float dist_lines = length(uv_corrected);

	// 52 thin radial lines
	float lines = sin(angle * 52.0);
	lines = smoothstep(0.86, 1.0, abs(lines));
	float radial_fade = smoothstep(0.04, 0.2, dist_lines) * smoothstep(0.52, 0.28, dist_lines);
	float line_alpha = lines * radial_fade * intensity;

	// Vignette uses raw UV dist — forms screen-corner oval (no aspect correction)
	float dist_screen = length(uv);
	float vignette = smoothstep(0.40, 0.72, dist_screen) * intensity * 0.82;

	// Combine: dark vignette at edges, bright lines in center ring
	float final_alpha = clamp(vignette + line_alpha * 0.72, 0.0, 1.0);
	vec3 line_color = vec3(1.0, 0.92, 0.78);
	vec3 final_rgb = mix(vec3(0.0), line_color, line_alpha * 0.72 / max(final_alpha, 0.001));
	COLOR = vec4(final_rgb, final_alpha);
}

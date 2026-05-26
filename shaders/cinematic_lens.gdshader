shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float vignette_strength : hint_range(0.0, 3.0) = 1.3;
uniform float chromatic_strength : hint_range(0.0, 0.02) = 0.005;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 center = uv - 0.5;
	float dist = length(center);

	// Radial chromatic aberration
	vec2 dir = normalize(center + vec2(0.00001));
	float ca = dist * chromatic_strength;
	vec3 col;
	col.r = texture(screen_texture, uv + dir * ca).r;
	col.g = texture(screen_texture, uv).g;
	col.b = texture(screen_texture, uv - dir * ca).b;

	// Vignette
	float vignette = 1.0 - smoothstep(0.3, 0.85, dist * vignette_strength);
	col *= vignette;

	COLOR = vec4(col, 1.0);
}

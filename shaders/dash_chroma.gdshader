shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	// Max 6px horizontal R/B split at intensity 1.0; G stays anchored
	float shift = intensity * 6.0 * SCREEN_PIXEL_SIZE.x;
	float r = texture(screen_texture, SCREEN_UV + vec2(-shift, 0.0)).r;
	float g = texture(screen_texture, SCREEN_UV).g;
	float b = texture(screen_texture, SCREEN_UV + vec2( shift, 0.0)).b;
	COLOR = vec4(r, g, b, 1.0);
}

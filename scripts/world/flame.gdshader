shader_type spatial;
// Kameraya dönük, gürültüyle kıpırdayan meşale alevi.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying float seed;

void vertex() {
	seed = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.61);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float height = 1.0 - UV.y;
	float slow = texture(noise, vec2(UV.x * 0.7 + seed, UV.y * 0.6 + TIME * 0.9)).r;
	float fast = texture(noise, vec2(UV.x * 1.5 - seed, UV.y * 1.2 + TIME * 1.9)).r;
	float x = (UV.x - 0.5) * 2.0 + (slow - 0.5) * 1.4 * height;
	float width = (1.0 - height * height) * smoothstep(0.0, 0.3, height) * 0.8;
	float body = 1.0 - smoothstep(width * 0.3, width + 0.001, abs(x));
	float strength = body * smoothstep(0.15, 0.6, fast + (0.55 - height));
	vec3 color = mix(vec3(0.9, 0.12, 0.01), vec3(1.0, 0.5, 0.06), smoothstep(0.2, 0.7, strength));
	color = mix(color, vec3(1.0, 0.9, 0.55), smoothstep(0.6, 1.0, strength * (1.2 - height)));
	ALBEDO = color * 2.0;
	ALPHA = strength;
}

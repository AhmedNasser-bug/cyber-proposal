shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float scan_jitter : hint_range(0.0, 0.05) = 0.015;
uniform float rgb_split : hint_range(0.0, 0.03) = 0.008;

float rand_hash(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (intensity <= 0.001) {
		COLOR = texture(screen_texture, uv);
	} else {
		float slice = floor(uv.y * 42.0);
		float t = floor(TIME * 24.0);
		float trigger = step(0.72 - intensity * 0.35, rand_hash(vec2(slice, t)));
		float offset_x = (rand_hash(vec2(t, slice)) - 0.5) * 2.0 * scan_jitter * intensity * trigger;
		vec2 sample_uv = clamp(vec2(uv.x + offset_x, uv.y), vec2(0.0), vec2(1.0));

		float split = rgb_split * intensity;
		float r = texture(screen_texture, clamp(sample_uv + vec2(split, 0.0), vec2(0.0), vec2(1.0))).r;
		float g = texture(screen_texture, sample_uv).g;
		float b = texture(screen_texture, clamp(sample_uv - vec2(split, 0.0), vec2(0.0), vec2(1.0))).b;
		float a = texture(screen_texture, sample_uv).a;

		vec3 tinted = vec3(r, g, b);
		float bar = sin(uv.y * 220.0 + TIME * 18.0) * 0.04 * intensity;
		COLOR = vec4(clamp(tinted + vec3(bar), vec3(0.0), vec3(1.0)), a);
	}
}

shader_type canvas_item;

uniform float scanline_strength : hint_range(0.0, 0.4) = 0.08;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;
uniform vec4 phosphor_tint : source_color = vec4(0.15, 0.45, 0.85, 0.04);

void fragment() {
	vec2 uv = SCREEN_UV;
	float scan = sin(uv.y * 720.0 * 3.14159) * 0.5 + 0.5;
	float scan_alpha = (1.0 - scan) * scanline_strength;

	vec2 centered = uv - vec2(0.5);
	float dist = dot(centered, centered) * 2.4;
	float vig = clamp(dist * vignette_strength, 0.0, 0.85);

	vec3 col = phosphor_tint.rgb;
	float alpha = clamp(scan_alpha + vig + phosphor_tint.a, 0.0, 0.88);
	COLOR = vec4(col, alpha);
}

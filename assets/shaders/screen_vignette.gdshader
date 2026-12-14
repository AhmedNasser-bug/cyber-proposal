shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.2) = 0.46;
uniform float inner_radius : hint_range(0.1, 1.2) = 0.42;
uniform float outer_radius : hint_range(0.3, 1.6) = 1.08;
uniform vec4 vignette_color : source_color = vec4(0.02, 0.03, 0.07, 1.0);
uniform float amber_warmth : hint_range(0.0, 0.2) = 0.03;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	centered.x *= 1.18;
	float dist = length(centered) * 1.4142;
	float vig = smoothstep(inner_radius, outer_radius, dist);
	vec3 col = mix(vignette_color.rgb, vec3(0.09, 0.05, 0.02), amber_warmth);
	COLOR = vec4(col, clamp(vig * intensity, 0.0, 0.88));
}

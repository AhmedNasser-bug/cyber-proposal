shader_type canvas_item;

// Retro Lo-Fi Dark Fantasy CRT Post-Processing Shader
// Supports two modes:
//   - preserve_semantic_hues = false: classic duotone ramp quantization (MainMenu horror flash)
//   - preserve_semantic_hues = true: high-contrast multi-hue Bayer 4x4 dithering (Café Arcade accessibility)
// Optional crt_curvature applies authentic arcade CRT barrel warp & glass bezel mask.

uniform vec4 col_void : source_color = vec4(0.02, 0.02, 0.028, 1.0);
uniform vec4 col_shadow : source_color = vec4(0.35, 0.06, 0.04, 1.0);
uniform vec4 col_mid : source_color = vec4(1.0, 0.34, 0.10, 1.0);
uniform vec4 col_bright : source_color = vec4(1.0, 0.96, 0.90, 1.0);

uniform bool enable_pixel_snap = false;
uniform bool preserve_semantic_hues = false;
uniform vec2 pixel_resolution = vec2(640.0, 360.0);
uniform float crt_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float crt_curvature : hint_range(0.0, 0.25) = 0.012;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.045;
uniform float aberration_amount : hint_range(0.0, 0.02) = 0.0004;
uniform float bloom_strength : hint_range(0.0, 1.5) = 0.12;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.05;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.08;
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float flash_mix : hint_range(0.0, 1.0) = 1.0;

float bayer4x4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int index = x + y * 4;
	float m[16] = float[16](
		0.0 / 16.0, 8.0 / 16.0, 2.0 / 16.0, 10.0 / 16.0,
		12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0, 6.0 / 16.0,
		3.0 / 16.0, 11.0 / 16.0, 1.0 / 16.0, 9.0 / 16.0,
		15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0, 5.0 / 16.0
	);
	return m[index] - 0.5;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 curve_uv(vec2 uv) {
	if (crt_curvature <= 0.0001) {
		return uv;
	}
	vec2 cc = uv * 2.0 - 1.0;
	vec2 off = cc * cc.yx * vec2(crt_curvature, crt_curvature * 1.18);
	cc = cc + off;
	return cc * 0.5 + 0.5;
}

vec3 quantize_duotone(float luma, vec2 pix_coord) {
	float d = bayer4x4(pix_coord) * dither_strength;
	float v = clamp(luma + d, 0.0, 1.0);
	if (v < 0.20) {
		return col_void.rgb;
	} else if (v < 0.48) {
		return col_shadow.rgb;
	} else if (v < 0.80) {
		return col_mid.rgb;
	}
	return col_bright.rgb;
}

vec3 quantize_semantic(vec3 rgb, float luma, vec2 pix_coord) {
	if (luma < 0.025) {
		return col_void.rgb;
	}
	float d = bayer4x4(pix_coord) * (dither_strength * 0.55);
	// Soft 12-step Bayer quantization keeps deep slate skies smooth & hues high-contrast
	vec3 stepped = floor(clamp(rgb + vec3(d), 0.0, 1.0) * 12.0 + 0.5) / 12.0;
	return stepped;
}

void fragment() {
	vec2 raw_uv = curve_uv(UV);

	// Rounded CRT tube corner & outer bezel mask when curved
	if (raw_uv.x < 0.0 || raw_uv.x > 1.0 || raw_uv.y < 0.0 || raw_uv.y > 1.0) {
		COLOR = vec4(0.015, 0.015, 0.022, 1.0);
	} else {
		vec2 uv = raw_uv;
		if (enable_pixel_snap) {
			uv = (floor(uv * pixel_resolution) + 0.5) / pixel_resolution;
		}

		// Intermittent horizontal glitch tear band (stepped 10 FPS feel)
		float stepped_t = floor(TIME * 10.0) * 0.1;
		float tear_seed = hash12(vec2(floor(uv.y * 32.0), stepped_t));
		if (tear_seed > 1.0 - glitch_intensity * 0.55) {
			float shift = (hash12(vec2(stepped_t, floor(uv.y * 50.0))) - 0.5) * 0.032 * (0.35 + glitch_intensity);
			uv.x = clamp(uv.x + shift, 0.0, 1.0);
		}

		// Horizontal RGB chromatic aberration split
		float ab = aberration_amount + glitch_intensity * 0.0035;
		vec4 src_c = texture(TEXTURE, uv);
		float r = texture(TEXTURE, clamp(uv + vec2(ab, 0.0), vec2(0.0), vec2(1.0))).r;
		float g = src_c.g;
		float b = texture(TEXTURE, clamp(uv - vec2(ab, 0.0), vec2(0.0), vec2(1.0))).b;
		vec3 rgb = vec3(r, g, b);

		float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
		vec2 pix_coord = floor(uv * pixel_resolution);

		vec3 quantized;
		if (crt_enabled < 0.5 && preserve_semantic_hues) {
			quantized = rgb;
		} else if (preserve_semantic_hues) {
			quantized = quantize_semantic(rgb, luma, pix_coord);
		} else {
			quantized = quantize_duotone(luma, pix_coord);
			float warm_bias = smoothstep(0.55, 0.95, luma);
			quantized = mix(quantized, col_bright.rgb, warm_bias * 0.25);
		}

		// Lean 2-tap diagonal halation bloom gated cleanly when enabled
		if (bloom_strength > 0.01) {
			vec2 tex_off = 1.6 / pixel_resolution;
			vec3 n1 = texture(TEXTURE, clamp(uv + tex_off, vec2(0.0), vec2(1.0))).rgb;
			vec3 n2 = texture(TEXTURE, clamp(uv - tex_off, vec2(0.0), vec2(1.0))).rgb;
			vec3 n_avg = (n1 + n2) * 0.5;
			float halo = smoothstep(0.62, 1.0, dot(n_avg, vec3(0.3, 0.59, 0.11)));
			if (preserve_semantic_hues) {
				quantized += n_avg * halo * bloom_strength;
			} else {
				quantized += col_mid.rgb * halo * bloom_strength;
			}
		}

		// Subtle CRT scanlines + glass tube edge reflection + vignette
		if (crt_enabled >= 0.5) {
			float scan = sin(uv.y * pixel_resolution.y * 3.14159) * 0.5 + 0.5;
			quantized *= 1.0 - scanline_strength * (1.0 - scan);
		}

		vec2 centered = raw_uv * 2.0 - 1.0;
		float edge_dist = max(abs(centered.x), abs(centered.y));
		float vig = clamp(1.0 - dot(centered, centered) * vignette_strength * crt_enabled * 2.0, 0.72, 1.0);
		quantized *= vig;

		// Faint curved glass rim highlight near CRT perimeter
		if (crt_curvature > 0.001) {
			float rim = smoothstep(0.94, 0.995, edge_dist);
			quantized = mix(quantized, vec3(0.04, 0.05, 0.07), rim * 0.72);
			float corner_rad = length(max(abs(centered) - vec2(0.92), vec2(0.0)));
			float tube_cut = smoothstep(0.06, 0.085, corner_rad);
			quantized *= 1.0 - tube_cut;
		}

		COLOR = vec4(mix(src_c.rgb, clamp(quantized, 0.0, 1.0), flash_mix), src_c.a);
	}
}

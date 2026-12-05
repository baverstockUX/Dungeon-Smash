// Aged parchment with burnt, ragged edges (run map, results ledger).
// Pixel-quantised so it sits on the 640 x 360 pixel grid. Colours default to
// the art bible palette (W6 Straw, W5 Honey, W4 Tan, W2 Dark oak, N1 Ink, F4 Flame).
shader_type canvas_item;

uniform sampler2D noise_a : repeat_enable, filter_nearest;
uniform sampler2D noise_b : repeat_enable, filter_nearest;
uniform vec2 rect_size = vec2(460.0, 600.0);
uniform float pixel = 2.0;
uniform float burn_px = 14.0;
uniform float time_s = 0.0;
uniform vec4 paper : source_color = vec4(0.949, 0.812, 0.549, 1.0);
uniform vec4 paper_dark : source_color = vec4(0.851, 0.627, 0.400, 1.0);
uniform vec4 stain : source_color = vec4(0.690, 0.455, 0.267, 1.0);
uniform vec4 scorch : source_color = vec4(0.361, 0.200, 0.141, 1.0);
uniform vec4 char_col : source_color = vec4(0.055, 0.039, 0.071, 1.0);
uniform vec4 ember : source_color = vec4(0.878, 0.376, 0.184, 1.0);

void fragment() {
	vec2 p = floor(UV * rect_size / pixel) * pixel + pixel * 0.5;
	vec2 q = p / 256.0;
	float n1 = texture(noise_a, q * 0.55).r;
	float n2 = texture(noise_b, q * vec2(4.0, 0.6)).r;
	float n3 = texture(noise_a, q * 2.1 + vec2(0.37, 0.71)).r;
	float n4 = texture(noise_b, q * 0.9 + vec2(0.61, 0.17)).r;
	vec3 col = mix(paper.rgb, paper_dark.rgb, smoothstep(0.30, 0.90, n1) * 0.85);
	// Tea stains and foxing.
	col = mix(col, stain.rgb, smoothstep(0.80, 0.97, n3) * 0.45);
	col = mix(col, stain.rgb, step(0.93, n4) * 0.35);
	// Fibres.
	col *= 0.95 + 0.07 * n2;
	// Fold creases.
	float crease_x = abs(p.x - rect_size.x * 0.5);
	float crease_y = abs(mod(p.y, 176.0) - 88.0);
	col *= 1.0 - 0.06 * (1.0 - smoothstep(0.0, 3.0, crease_x)) - 0.05 * (1.0 - smoothstep(0.0, 3.0, crease_y));
	// Ragged burnt edge.
	float d = min(min(p.x, rect_size.x - p.x), min(p.y, rect_size.y - p.y));
	float rag = texture(noise_b, q * 1.6 + vec2(0.13, 0.5)).r;
	float rag2 = texture(noise_a, q * 5.0 + vec2(0.7, 0.2)).r;
	d += (rag - 0.5) * burn_px * 1.5 + (rag2 - 0.5) * burn_px * 0.4;
	if (d < 0.0) {
		discard;
	}
	float t0 = burn_px * 0.30;
	float t1 = burn_px * 0.65;
	float t2 = burn_px * 2.2;
	col = mix(mix(scorch.rgb, col, 0.45), col, smoothstep(t1, t2, d));
	if (d < t0) {
		col = mix(char_col.rgb, scorch.rgb, d / t0);
		float glow = step(0.78, rag2) * (0.6 + 0.4 * sin(time_s * 2.0 + p.x * 0.11 + p.y * 0.07));
		col = mix(col, ember.rgb, glow * 0.85);
	} else if (d < t1) {
		col = mix(scorch.rgb, col, (d - t0) / (t1 - t0) * 0.6);
	}
	COLOR = vec4(col, 1.0);
}

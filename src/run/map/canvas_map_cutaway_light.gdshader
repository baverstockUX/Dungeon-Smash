// Darkness of the cellar cutaway (run-map.md "Presentation"): an overlay
// that is fully dark except around lights (the hero's lantern, lit and
// visited chambers, hearths). Light falls off in a few hard bands with an
// ordered dither on the game-pixel grid, so it reads as pixel art while the
// shapes underneath stay crisp at full resolution.
// Author: run map module (P4a). Target: Compatibility renderer (GLES3 /
// WebGL2), one full-view quad, no texture reads, at most 32 lights per
// fragment (a loop of 32 multiply-adds), comfortably inside the web budget.
shader_type canvas_item;

const int MAX_LIGHTS = 32;
// How far the dither may push a pixel across a band edge (fraction of a band).
const float DITHER_SPREAD = 0.9;
// Most of the darkness a warm tint may replace.
const float MAX_WARMTH = 0.5;

group_uniforms geometry;
// Size of the overlay in game pixels.
uniform vec2 rect_size = vec2(468.0, 338.0);
// Each light: xy centre (game px, overlay space), z radius, w strength 0..1.
uniform vec4 lights[32];
// Each light's warmth tint: rgb colour, a amount.
uniform vec4 tints[32];
uniform int light_count = 0;
group_uniforms look;
// Colour of unlit rock and how opaque the darkness gets.
uniform vec4 dark_colour : source_color = vec4(0.055, 0.04, 0.07, 1.0);
uniform float max_dark = 0.86;
// Number of light bands.
uniform float bands = 5.0;
group_uniforms;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	vec2 px = floor(UV * rect_size);
	vec2 p = px + vec2(0.5);
	float unlit = 1.0;
	vec3 warm = vec3(0.0);
	float warm_a = 0.0;
	for (int i = 0; i < MAX_LIGHTS; i++) {
		if (i >= light_count) {
			break;
		}
		vec4 l = lights[i];
		float d = length(p - l.xy) / max(l.z, 1.0);
		float k = clamp(1.0 - d, 0.0, 1.0);
		k = k * k * (3.0 - 2.0 * k) * l.w;
		unlit *= 1.0 - k;
		warm += tints[i].rgb * k * tints[i].a;
		warm_a = max(warm_a, k * tints[i].a);
	}
	float lit = 1.0 - unlit;
	// Hard bands: quantise the light to BANDS steps; the 4 x 4 ordered
	// dither (scaled by DITHER_SPREAD) breaks each band edge into game pixels., dithered at their edges on the game-pixel grid.
	float q = floor(lit * bands + bayer4(px) * DITHER_SPREAD) / bands;
	q = clamp(q, 0.0, 1.0);
	float dark = max_dark * (1.0 - q);
	vec3 tint = warm_a > 0.0 ? warm / max(warm_a, 0.001) : dark_colour.rgb;
	float wa = clamp(warm_a, 0.0, MAX_WARMTH) * (1.0 - dark);
	float a = clamp(dark + wa, 0.0, 1.0);
	vec3 col = (dark_colour.rgb * dark + tint * wa) / max(a, 0.001);
	COLOR = vec4(col, a);
}

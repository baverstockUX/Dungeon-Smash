// canvas_vfx_hearth_fire: technical-artist, Last Orders (2026-12-06).
// Target: Compatibility renderer (WebGL 2 and OpenGL 3.3), canvas_item.
// Budget: one small rect per fire (about 40 x 40 art px), 4 value-noise
// lookups per pixel, no textures.
//
// Pixel-art fire for HearthFire (src/meta/tavern/hearth_fire.gd): layered
// flame tongues in Ember red, Flame, Gold and Spark with hard art-pixel
// edges, over a firelit backing that breathes with the same level as the
// PointLight2D. Every colour is a palette entry; nothing is blended, so the
// flame stays crisp at any window scale. Runs on the Compatibility renderer
// (WebGL 2): no textures, a few value-noise lookups per pixel.
shader_type canvas_item;

group_uniforms layout;
// Rect size in art pixels; the fire base (bottom centre of the flames)
// inside it, in art pixels from the rect's top left.
uniform vec2 size_px = vec2(36.0, 40.0);
uniform vec2 base_px = vec2(18.0, 36.0);
// Flame width and full height in art pixels at level 1.0.
uniform vec2 flame_px = vec2(26.0, 24.0);
// Backing glow radii in art pixels (x across, y up); zero hides it.
uniform vec2 glow_px = vec2(0.0, 0.0);
group_uniforms motion;
// Smoothed intensity from FireFlicker (about 0.8 to 1.3).
uniform float level = 1.0;
// Animation clock in seconds, already stepped to the flame frame rate.
uniform float t_anim = 0.0;
uniform float seed = 0.0;
// How far the flame tip leans sideways, in art pixels (draught).
uniform float lean_px = 0.0;
// Turbulence: 1.0 is a lively fire, lower is calmer (reduced motion).
uniform float turbulence = 1.0;

group_uniforms palette;
uniform vec4 c_ember : source_color = vec4(0.702, 0.196, 0.184, 1.0);
uniform vec4 c_flame : source_color = vec4(0.878, 0.376, 0.184, 1.0);
uniform vec4 c_gold : source_color = vec4(0.969, 0.631, 0.231, 1.0);
uniform vec4 c_spark : source_color = vec4(1.0, 0.886, 0.478, 1.0);
uniform vec4 c_glow_hot : source_color = vec4(0.369, 0.165, 0.071, 1.0);
uniform vec4 c_glow : source_color = vec4(0.227, 0.122, 0.102, 1.0);
uniform vec4 c_glow_far : source_color = vec4(0.165, 0.078, 0.059, 1.0);
group_uniforms;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 1 on alternate art pixels: a 2 x 2 ordered checker for band edges.
float checker(vec2 p) {
	return mod(p.x + p.y, 2.0);
}

// 1D value noise from the 2D one (a row of the lattice per key).
float noise1(float x, float key) {
	return vnoise(vec2(x, key * 17.0));
}

// One flame tongue: positive inside, highest on its axis near the base.
// cx: axis x; hw: half width at the base; h: height; ph: phase.
float tongue(vec2 q, float cx, float hw, float h, float ph, float t) {
	float v = q.y / max(h, 1.0);
	// The axis wanders more the higher it goes (the tip whips about).
	float wob = sin(v * 3.1 + t * 5.3 + ph) * hw * 0.45 * v * turbulence;
	// Width: full at the base, a slight belly, then a pointed tip.
	float width = hw * pow(max(1.0 - v, 0.0), 0.75) * (0.8 + 0.35 * sin(min(v * 2.6, 1.0) * 1.5708));
	float u = abs(q.x - cx - wob) / max(width, 0.001);
	float inside = (1.0 - u) * (1.0 - 0.45 * v);
	return (v < 0.0 || v > 1.0) ? -1.0 : inside;
}

// Number of tongues across the flame (odd, so one stands in the middle).
const int TONGUES = 5;

void fragment() {
	vec2 p = floor(UV * size_px);
	// q.x from the flame axis, q.y up from the base row.
	vec2 q = vec2(p.x + 0.5 - base_px.x, base_px.y - p.y - 0.5);
	float t = t_anim;
	float half_w = flame_px.x * 0.5;
	float h_max = max(flame_px.y * level, 1.0);
	// The whole fire leans with the draught as it rises.
	float lean = lean_px * clamp(q.y / h_max, 0.0, 1.0);
	vec2 ql = vec2(q.x - lean, q.y);
	// Tongues: the middle ones tallest, each rising and falling on its own
	// noise so the silhouette never repeats.
	float d = -1.0;
	for (int i = 0; i < TONGUES; i++) {
		float k = (float(i) + 0.5) / float(TONGUES) * 2.0 - 1.0;
		float cx = k * half_w * 0.6 + (noise1(t * 0.9 + float(i) * 3.7, seed + float(i)) - 0.5) * 2.0 * turbulence;
		float rise = 0.45 + 0.55 * noise1(t * 2.2 + float(i) * 5.1, seed * 0.7 + float(i));
		float h = h_max * rise * (1.0 - 0.5 * abs(k));
		float hw = half_w * (0.42 + 0.12 * (1.0 - abs(k)));
		d = max(d, tongue(ql, cx, hw, h, float(i) * 1.9 + seed, t));
	}
	// Erode the edges with upward-scrolling noise so the outline flickers.
	float yc = clamp(q.y / h_max, 0.0, 1.0);
	float n1 = vnoise(vec2(q.x * 0.45 + seed * 7.0, q.y * 0.30 - t * 4.2));
	float n2 = vnoise(vec2(q.x * 0.9 + seed * 3.0, q.y * 0.6 - t * 7.5));
	float n = n1 * 0.6 + n2 * 0.4;
	d += (n - 0.5) * (0.25 + 0.45 * yc) * turbulence;
	// Detached licks: blobs of flame that break off above the tips.
	float lick = vnoise(vec2(q.x * 0.5 + seed, q.y * 0.35 - t * 6.0));
	float above = q.y / h_max;
	if (d <= 0.0 && above > 0.55 && above < 1.1 && abs(ql.x) < half_w * 0.4 && lick > 0.84 - 0.06 * turbulence) {
		d = 0.05;
	}
	if (q.y < 0.0) {
		d = -1.0;
	}
	vec4 col = vec4(0.0);
	if (d > 0.0) {
		// Heat: high on the axis near the base. The rim is always Ember
		// red, then Flame, Gold, and a Spark core only when burning high.
		float heat = d * (1.15 - 0.55 * yc);
		if (heat > 0.55 && level > 0.82) {
			col = c_spark;
		} else if (heat > 0.33) {
			col = c_gold;
		} else if (heat > 0.14) {
			col = c_flame;
		} else {
			col = c_ember;
		}
	} else if (glow_px.x > 0.0 && q.y > -3.0) {
		// Firelight on the back of the firebox, banded in palette steps
		// with a checker on each edge; the bands breathe with the level.
		vec2 g = q / glow_px;
		g.y = max(g.y, 0.0) * 0.85;
		float r = length(g) / clamp(level, 0.6, 1.4);
		float c = checker(p);
		if (r < 0.42 || (r < 0.48 && c > 0.5)) {
			col = c_glow_hot;
		} else if (r < 0.74 || (r < 0.80 && c > 0.5)) {
			col = c_glow;
		} else if (r < 1.0) {
			col = c_glow_far;
		}
	}
	COLOR = col;
}

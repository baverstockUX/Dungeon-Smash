// canvas_vfx_chimney_smoke: technical-artist, Last Orders (2026-12-06).
// Target: Compatibility renderer (WebGL 2 and OpenGL 3.3), canvas_item, on
// a ColorRect filling SmokeLayer's 140 x 70 SubViewport (one fragment per
// art pixel, 9800 in all, redrawn only on the plume's 30 Hz tick). Budget
// per pixel: one art texture read, a loop over 48 puffs (one distance each,
// no texture reads) and two value-noise lookups.
//
// Pixel-art smoke from the puffs of SmokePlume (x, y, radius, strength in
// art px): their summed density, broken by a slow value noise that climbs
// with the smoke, is cut into hard palette tones on the art's own pixel
// grid, never blended. Dense smoke is Damp where its top catches the sky
// light and Steel below; thin smoke is Steel; the last wisps are Slate in a
// 2 x 2 checker (art bible 6: dithering is allowed on fog and sky). The
// undersides just above the pots take a faint warm tone from the fire
// below. Smoke only covers sky and cloud pixels, so the chimney and the
// roof stay in front of it. Lightning lifts every tone a palette step
// (level 1 on a checker, level 2 all), as the art's lift shader does.
shader_type canvas_item;

group_uniforms layout;
// The title art (far.png), to keep the chimney and roof in front.
uniform sampler2D art : filter_nearest;
// The rect's top-left corner and size in art px.
uniform vec2 origin_px = vec2(30.0, 0.0);
uniform vec2 size_px = vec2(150.0, 70.0);
group_uniforms puffs;
// x, y, radius, strength per puff (strength 0: unused slot).
uniform vec4 puffs[48];
// Where a puff's own density falls to nothing, as a share of its radius.
uniform float puff_edge = 1.25;
group_uniforms motion;
uniform float t = 0.0;
// How fast the billow noise climbs, px per second (about the rise speed).
uniform float billow_rise_px_s = 10.0;
// How much the billow noise breaks up the density (0 smooth discs).
uniform float billow = 0.75;
// 0 none, 1 half a step (dithered), 2 one full step.
uniform int lift = 0;
group_uniforms tones;
// Density thresholds: wisp (checkered Slate), thin (Steel), dense (Damp
// on top, Steel below).
uniform float wisp_at = 0.16;
uniform float thin_at = 0.3;
uniform float dense_at = 0.62;
// The pots' mouths (art px) and how far above them the warm underside shows.
uniform vec2 mouth_a = vec2(147.0, 66.0);
uniform vec2 mouth_b = vec2(156.0, 65.0);
uniform float warm_px = 18.0;
group_uniforms palette;
uniform vec4 deep : source_color = vec4(0.078, 0.125, 0.200, 1.0);
uniform vec4 slate : source_color = vec4(0.122, 0.208, 0.314, 1.0);
uniform vec4 steel : source_color = vec4(0.184, 0.329, 0.439, 1.0);
uniform vec4 damp : source_color = vec4(0.298, 0.498, 0.580, 1.0);
uniform vec4 frost : source_color = vec4(0.498, 0.702, 0.722, 1.0);
// Warm underside: Dusk higher up, Dark oak just over the pots.
uniform vec4 dusk : source_color = vec4(0.275, 0.231, 0.310, 1.0);
uniform vec4 dark_oak : source_color = vec4(0.361, 0.200, 0.141, 1.0);
group_uniforms;

const float SAME = 0.004;
const vec2 ART_SIZE = vec2(640.0, 360.0);
// How far above and below a pixel the lighting looks for thinner smoke.
const float LOOK_PX = 2.0;

bool same(vec3 a, vec3 b) {
	vec3 d = a - b;
	return dot(d, d) < SAME;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// One puff's density at a distance d (in px) from its centre: full to a
// third of its radius, falling smoothly to nothing at puff_edge radii.
// Returns the density and its slope (per px, negative going outwards).
vec2 falloff(float d, float r) {
	float a = 0.35 * r;
	float b = puff_edge * r;
	float x = clamp((d - a) / (b - a), 0.0, 1.0);
	return vec2(1.0 - x * x * (3.0 - 2.0 * x), -6.0 * x * (1.0 - x) / (b - a));
}

// The next tone up the palette, for the lightning lift.
vec3 lifted(vec3 c) {
	if (same(c, slate.rgb)) {
		return steel.rgb;
	}
	if (same(c, steel.rgb)) {
		return damp.rgb;
	}
	if (same(c, damp.rgb)) {
		return frost.rgb;
	}
	return c;
}

void fragment() {
	vec2 p = origin_px + floor(UV * size_px);
	vec2 c = p + 0.5;
	vec3 under = texture(art, c / ART_SIZE).rgb;
	// Only over open sky and clouds: the chimney and roof hide the smoke.
	bool sky = same(under, deep.rgb) || same(under, slate.rgb);
	// Density and its downward slope (positive where the smoke thickens
	// going down: the top of a billow).
	float d = 0.0;
	float slope = 0.0;
	for (int i = 0; i < 48; i++) {
		vec4 q = puffs[i];
		if (q.w <= 0.0) {
			continue;
		}
		vec2 v = c - q.xy;
		float dist = length(v);
		vec2 f = falloff(dist, q.z);
		d += q.w * f.x;
		slope += q.w * f.y * v.y / max(dist, 0.001);
	}
	// Billows: a value noise riding up with the smoke breaks the edges,
	// more as the smoke loosens higher up (fresh smoke is a dense column).
	float rise = t * billow_rise_px_s;
	float n = vnoise(vec2(c.x * 0.21, (c.y + rise) * 0.24)) * 0.65 + vnoise(vec2(c.x * 0.47, (c.y + rise) * 0.5)) * 0.35;
	float above = min(distance(c, mouth_a), distance(c, mouth_b));
	float k = 1.0 + billow * smoothstep(4.0, 24.0, above) * (n - 0.5) * 2.0;
	d *= k;
	// The density a couple of px above and below, from the slope.
	float d_up = d - LOOK_PX * slope * k;
	float d_down = d + LOOK_PX * slope * k;
	float checker = mod(p.x + p.y, 2.0);
	vec3 o = vec3(0.0);
	float on = 0.0;
	if (sky && d >= wisp_at) {
		on = 1.0;
		if (d < thin_at) {
			// The last wisps: Slate on a checker, clear between.
			on = checker;
			o = slate.rgb;
		} else if (d < dense_at) {
			o = steel.rgb;
		} else {
			// Dense: lit where the smoke above it is thinner (its top).
			o = d_up < d * 0.8 ? damp.rgb : steel.rgb;
			if (d < dense_at * 1.15 && checker > 0.5) {
				o = steel.rgb;
			}
		}
		// The undersides just over the pots catch the fire's glow from
		// below: their lowest pixels turn Dark oak, then Dusk higher up.
		if (on > 0.5 && d_down < thin_at && above < warm_px) {
			o = above < warm_px * 0.5 ? dark_oak.rgb : dusk.rgb;
		}
		if (lift >= 2 || (lift == 1 && checker > 0.5)) {
			o = lifted(o);
		}
	}
	COLOR = vec4(o, on);
}

// canvas_vfx_window_flicker: technical-artist, Last Orders (2026-12-06).
// Target: Compatibility renderer (WebGL 2 and OpenGL 3.3), canvas_item, on
// the title's TitleLightsLayer: one draw_texture_rect_region of far.png per
// lit pane, lamp or wet-road reflection (TitleLights.REGIONS), about 14k art
// pixels in all. Budget: one or two texture reads, a few colour compares and
// one value-noise lookup per pixel.
//
// Firelight in pixel art: the lit pixels of the art move up or down the
// Hearthlight ramp by whole palette steps (H2 Ember shadow, H3, H4, H5, F6
// Spark, H6), never by a blend, so the windows brighten and turn yellower,
// or dim and turn redder, and stay crisp. The region's flicker comes in the
// draw's modulate colour: r = 0.5 + steps / 8, g = 1 for a reflection.
// A slow value noise climbing through the glass dithers the fractional
// step, so the light moves like flames rather than switching as one block.
// Reflections also ripple: rows shift sideways by a whole art pixel on a
// slow wave. Pixels that do not change are left transparent, so the art
// (and the lightning lift on it) shows through.
shader_type canvas_item;

group_uniforms motion;
// Seconds (the title's clock).
uniform float t = 0.0;
// Palette steps the climbing noise adds or takes away (dithers the flicker).
uniform float grain = 0.6;
// How fast the noise climbs through the glass, px per second.
uniform float grain_rise_px_s = 5.0;
// Sideways ripple of the reflections in whole art px, and its speed.
uniform float ripple_px = 1.0;
uniform float ripple_hz = 0.35;
// Extra brightness shimmer along the reflections' rows, in steps.
uniform float ripple_steps = 0.6;
group_uniforms walker;
// Someone passing a downstairs window: head centre (art px; x < 0 none),
// and the pane it darkens (x, y, end x, end y). The glass behind the
// figure (lit pixels and the H2 glow) turns walker_colour (H1); the
// window's frame and bars stay in front.
uniform vec2 walker_head = vec2(-1.0, -1.0);
uniform vec4 walker_pane = vec4(0.0);
uniform vec4 walker_colour : source_color = vec4(0.165, 0.078, 0.059, 1.0);
group_uniforms palette;
uniform vec4 h2 : source_color = vec4(0.369, 0.165, 0.071, 1.0);
uniform vec4 h3 : source_color = vec4(0.659, 0.290, 0.094, 1.0);
uniform vec4 h4 : source_color = vec4(0.878, 0.482, 0.137, 1.0);
uniform vec4 h5 : source_color = vec4(1.000, 0.710, 0.302, 1.0);
uniform vec4 h6 : source_color = vec4(1.000, 0.910, 0.690, 1.0);
uniform vec4 ember_red : source_color = vec4(0.702, 0.196, 0.184, 1.0);
uniform vec4 flame : source_color = vec4(0.878, 0.376, 0.184, 1.0);
uniform vec4 gold : source_color = vec4(0.969, 0.631, 0.231, 1.0);
uniform vec4 spark : source_color = vec4(1.000, 0.886, 0.478, 1.0);
group_uniforms;

// Palette entries are far apart; a small tolerance absorbs import rounding.
const float SAME = 0.004;

varying vec4 v_flicker;

bool same(vec3 a, vec3 b) {
	vec3 d = a - b;
	return dot(d, d) < SAME;
}

// Where an art colour sits on the firelight ramp (1 H3 to 4 Spark), or -1
// when it is not lit glass or flame (H2 glow, wood, stone stay as painted).
int ramp_index(vec3 c) {
	if (same(c, h3.rgb) || same(c, ember_red.rgb)) {
		return 1;
	}
	if (same(c, h4.rgb) || same(c, flame.rgb)) {
		return 2;
	}
	if (same(c, h5.rgb) || same(c, gold.rgb)) {
		return 3;
	}
	if (same(c, spark.rgb)) {
		return 4;
	}
	return -1;
}

vec3 ramp(int i) {
	if (i <= 0) {
		return h2.rgb;
	}
	if (i == 1) {
		return h3.rgb;
	}
	if (i == 2) {
		return h4.rgb;
	}
	if (i == 3) {
		return h5.rgb;
	}
	if (i == 4) {
		return spark.rgb;
	}
	return h6.rgb;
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

bool in_walker(vec2 p) {
	if (walker_head.x < 0.0 || p.x < walker_pane.x || p.y < walker_pane.y || p.x >= walker_pane.z || p.y >= walker_pane.w) {
		return false;
	}
	vec2 d = p + 0.5 - walker_head;
	// A round head, a neck, then shoulders sloping out to the body
	// (WALKER_HALF_W in TitleLights is the shoulders' half width).
	if (dot(d, d) <= 8.5) {
		return true;
	}
	if (d.y > 2.5 && d.y <= 4.0) {
		return abs(d.x) <= 1.5;
	}
	if (d.y > 4.0) {
		return abs(d.x) <= min(6.5, 4.0 + (d.y - 4.0) * 1.5);
	}
	return false;
}

void vertex() {
	v_flicker = COLOR;
}

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	float s = (v_flicker.r - 0.5) * 8.0;
	bool reflection = v_flicker.g > 0.5;
	vec2 src = px;
	if (reflection) {
		// Each row leans left or right by a pixel on a slow travelling wave.
		float phase = t * ripple_hz * 6.2832;
		float w = sin(px.y * 1.7 - phase + 1.5 * sin(px.y * 0.43 + phase * 0.61));
		src.x += floor(w * ripple_px + 0.5);
		s += ripple_steps * sin(px.y * 0.9 + phase * 1.3 + px.x * 0.05);
	}
	vec4 c = texture(TEXTURE, (src + 0.5) * TEXTURE_PIXEL_SIZE);
	int idx = ramp_index(c.rgb);
	bool moved = src.x != px.x;
	bool walker = !reflection && in_walker(px);
	if (walker && (idx >= 0 || same(c.rgb, h2.rgb))) {
		// A figure between the fire and the glass.
		COLOR = vec4(walker_colour.rgb, 1.0);
	} else if (idx < 0) {
		// Not lit: shown only where the ripple moved a road pixel here.
		COLOR = moved ? c : vec4(0.0);
	} else {
		float n = vnoise(vec2(px.x * 0.45, px.y * 0.3 + t * grain_rise_px_s * 0.3));
		s += (n - 0.5) * 2.0 * grain;
		int k = clamp(idx + int(floor(s + 0.5)), 0, 5);
		COLOR = (k == idx && !moved) ? vec4(0.0) : vec4(ramp(k), 1.0);
	}
}

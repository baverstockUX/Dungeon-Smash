// canvas_vfx_rain_mist: technical-artist, Last Orders (2026-12-06).
// Target: Compatibility renderer (WebGL 2 and OpenGL 3.3), canvas_item,
// inside the title rain's 640 x 360 SubViewport (one texel per art pixel).
// Budget: one 640 x 60 px band, two value-noise lookups per pixel.
//
// A faint band of mist hugging the ground, drawn as a 2 x 2 ordered checker
// of Frost (art bible 6: dithering is allowed on fog) whose coverage drifts
// slowly with the wind. No soft gradient, no blur: each art pixel is either
// mist or clear.
shader_type canvas_item;

group_uniforms layout;
// Band size in art pixels.
uniform vec2 size_px = vec2(640.0, 60.0);
group_uniforms motion;
// Seconds; the mist drifts left with the wind.
uniform float t = 0.0;
uniform float drift_px_s = 3.0;
// Peak opacity of a mist pixel (faint).
uniform float alpha = 0.12;
// 0..1 brightens during a lightning flicker.
uniform float flash = 0.0;
group_uniforms palette;
uniform vec4 mist : source_color = vec4(0.498, 0.702, 0.722, 1.0);
uniform vec4 mist_lit : source_color = vec4(0.761, 0.890, 0.863, 1.0);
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
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = floor(UV * size_px);
	// Thickest a third of the way down the band, thinning to nothing at
	// both edges.
	float y = (p.y + 0.5) / size_px.y;
	float profile = smoothstep(0.0, 0.33, y) * (1.0 - smoothstep(0.45, 1.0, y));
	float x = p.x + t * drift_px_s;
	float n = vnoise(vec2(x * 0.018, p.y * 0.07 + t * 0.05)) * 0.7 + vnoise(vec2(x * 0.05, p.y * 0.15)) * 0.3;
	float cover = n * profile;
	// Thick mist is a flat faint sheet; its thin edge breaks up into a
	// 2 x 2 checker. Hard pixel edges either way, never a gradient.
	float checker = mod(p.x + p.y, 2.0);
	float sheet = step(0.42, cover);
	float edge = step(0.30, cover) * (1.0 - sheet) * checker;
	float on = max(sheet, edge);
	COLOR = vec4(mix(mist.rgb, mist_lit.rgb, flash), on * alpha * (1.0 + flash));
}

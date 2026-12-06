// canvas_vfx_lightning_lift: technical-artist, Last Orders (2026-12-06).
// Target: Compatibility renderer (WebGL 2 and OpenGL 3.3), canvas_item, on
// the title art TextureRect. Attached only while a strike flickers (well
// under half a second, every 20 to 60 s), so it costs nothing at rest.
// Budget: one texture read and six colour compares per pixel.
//
// Distant lightning lifts the cold night colours of the art by palette
// steps, never by a blend: Deep becomes Slate, Slate Steel, Steel Damp, and
// Soot becomes Umbra. Level 1 lifts every other art pixel (a 2 x 2 ordered
// checker, allowed on skies), level 2 lifts them all. Warm windows, Ink
// outlines and the greens stay as they are, so the inn holds its shape
// against the flash.
shader_type canvas_item;

group_uniforms motion;
// 0 none, 1 half a step (dithered), 2 one full step.
uniform int level = 0;
group_uniforms palette;
uniform vec4 deep : source_color = vec4(0.078, 0.125, 0.200, 1.0);
uniform vec4 slate : source_color = vec4(0.122, 0.208, 0.314, 1.0);
uniform vec4 steel : source_color = vec4(0.184, 0.329, 0.439, 1.0);
uniform vec4 damp : source_color = vec4(0.298, 0.498, 0.580, 1.0);
uniform vec4 soot : source_color = vec4(0.110, 0.086, 0.133, 1.0);
uniform vec4 umbra : source_color = vec4(0.180, 0.145, 0.212, 1.0);
group_uniforms;

// Palette entries are far apart; a small tolerance absorbs import rounding.
const float SAME = 0.004;

bool same(vec3 a, vec3 b) {
	vec3 d = a - b;
	return dot(d, d) < SAME;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	bool on = level >= 2 || (level == 1 && mod(p.x + p.y, 2.0) < 0.5);
	vec3 o = c.rgb;
	if (on) {
		if (same(c.rgb, deep.rgb)) {
			o = slate.rgb;
		} else if (same(c.rgb, slate.rgb)) {
			o = steel.rgb;
		} else if (same(c.rgb, steel.rgb)) {
			o = damp.rgb;
		} else if (same(c.rgb, soot.rgb)) {
			o = umbra.rgb;
		}
	}
	COLOR = vec4(o, c.a);
}

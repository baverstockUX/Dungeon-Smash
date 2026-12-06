// canvas_ui_logo_gilt: technical-artist, Last Orders (2026-12-06).
// Target: Compatibility renderer (WebGL 2 and OpenGL 3.3), canvas_item, on
// the title's Logo Label only. Budget: one colour compare and one mix per
// glyph pixel; nothing else on screen uses it.
//
// Gilds the painted-sign lettering: the letters' fill (recognised by the
// Label's font colour, Hearthlight H5) runs from Spark at the top of the
// letters through H5 to Gold at the baseline, like gold leaf catching the
// candle above. The outline and shadow passes keep their own colours.
shader_type canvas_item;

group_uniforms palette;
// The LabelSettings font colour, to tell the fill from the outline passes.
uniform vec4 fill_key : source_color = vec4(1.0, 0.710, 0.302, 1.0);
uniform vec4 top_colour : source_color = vec4(1.0, 0.886, 0.478, 1.0);
uniform vec4 mid_colour : source_color = vec4(1.0, 0.710, 0.302, 1.0);
uniform vec4 bottom_colour : source_color = vec4(0.969, 0.631, 0.231, 1.0);
group_uniforms layout;
// The letters' top and baseline in the Label's own px (cap height band).
uniform float top_y = 12.0;
uniform float bottom_y = 58.0;
group_uniforms;

varying vec4 v_colour;
varying float v_y;

void vertex() {
	v_colour = COLOR;
	v_y = VERTEX.y;
}

void fragment() {
	vec3 d = v_colour.rgb - fill_key.rgb;
	if (dot(d, d) < 0.004) {
		float k = clamp((v_y - top_y) / max(bottom_y - top_y, 1.0), 0.0, 1.0);
		vec3 g = k < 0.5 ? mix(top_colour.rgb, mid_colour.rgb, k * 2.0) : mix(mid_colour.rgb, bottom_colour.rgb, (k - 0.5) * 2.0);
		COLOR.rgb = g;
	}
}

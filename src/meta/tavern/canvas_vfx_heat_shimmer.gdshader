// canvas_vfx_heat_shimmer: technical-artist, Last Orders (2026-12-06).
// Target: Compatibility renderer (WebGL 2 and OpenGL 3.3), canvas_item,
// read after a BackBufferCopy in rect mode (HearthFire builds both).
// Budget: one small rect above a fire (about 30 x 16 art px), one screen
// read and two hash lookups per pixel.
//
// Heat haze in the pixel-art idiom: whole art-pixel rows above the flames
// slip one art pixel left or right for a frame or two, most often just
// above the flame tips and never at the top edge, so the air wobbles
// without smearing the art into a blur.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

group_uniforms layout;
// Rect size in art pixels.
uniform vec2 size_px = vec2(30.0, 16.0);
// One art pixel in screen UV (the window's stretch scale over its size).
uniform vec2 art_px_uv = vec2(0.0015625, 0.0027778);
group_uniforms motion;
// Animation clock in seconds, already stepped to the flame frame rate.
uniform float t_anim = 0.0;
// 0 hides the shimmer, 1 is full strength (follows the fire level).
uniform float strength = 1.0;
uniform float seed = 0.0;
// Undoes the CanvasModulate tint the screen copy already carries, so the
// shimmer neither darkens nor brightens what it moves.
uniform vec4 undo_tint : source_color = vec4(1.0);
group_uniforms;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 p = floor(UV * size_px);
	// Strongest at the bottom rows (just above the flames), fading upwards
	// and towards the sides.
	float up = 1.0 - (p.y + 0.5) / size_px.y;
	float side = 1.0 - abs((p.x + 0.5) / size_px.x * 2.0 - 1.0);
	float weight = (1.0 - up) * smoothstep(0.0, 0.5, side) * strength;
	// A row moves when its hash for this frame falls under its weight;
	// short runs of rows move together (rows paired by floor(p.y / 2)).
	float row = floor(p.y / 2.0);
	float frame = floor(t_anim * 12.0);
	float moving = step(hash(vec2(row + seed, frame)), weight * 0.55);
	float dir = sign(hash(vec2(row * 1.7 + seed, frame * 0.37)) - 0.5);
	vec2 uv = SCREEN_UV + vec2(dir * moving * art_px_uv.x, 0.0);
	vec4 c = texture(screen_tex, uv);
	// Rows that stay put draw nothing, so only the moved rows cost a blend.
	COLOR = vec4(c.rgb / max(undo_tint.rgb, vec3(0.05)), c.a * moving);
}

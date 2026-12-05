shader_type canvas_item;
// Enemy look effects (art bible 4.3, 4.6): hit and tell flashes, elite and
// status rims, area tints, and the pixel-block death dissolve. Works on
// sprites and on procedural _draw() shapes (COLOR already holds the texture).

uniform vec4 flash_color : source_color = vec4(0.957, 0.929, 0.882, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(0.969, 0.631, 0.231, 1.0);
uniform float outline_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_edge : source_color = vec4(0.878, 0.376, 0.184, 1.0);
uniform float block_px = 2.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = COLOR;
	if (outline_amount > 0.0 && c.a < 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float n = texture(TEXTURE, UV + vec2(px.x, 0.0)).a + texture(TEXTURE, UV - vec2(px.x, 0.0)).a
			+ texture(TEXTURE, UV + vec2(0.0, px.y)).a + texture(TEXTURE, UV - vec2(0.0, px.y)).a;
		if (n > 0.5) {
			c = vec4(outline_color.rgb, outline_amount);
		}
	}
	if (c.a > 0.0) {
		float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		c.rgb = mix(c.rgb, tint_color.rgb * (0.35 + lum * 1.1), tint_amount);
		c.rgb = mix(c.rgb, flash_color.rgb, flash_amount);
	}
	if (dissolve > 0.0) {
		float h = hash(floor(local_pos / block_px));
		if (h < dissolve) {
			discard;
		}
		if (h < dissolve + 0.08) {
			c.rgb = dissolve_edge.rgb;
		}
	}
	COLOR = c;
}

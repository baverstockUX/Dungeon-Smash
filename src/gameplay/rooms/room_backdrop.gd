class_name RoomBackdrop
extends Node2D
## The room's parallax backdrop and atmosphere (art bible section 6 parallax
## table, architecture section 10): far and mid [Parallax2D] layers that tile
## every 640 px, drifting dust motes ([CPUParticles2D], 1 x 1 and 2 x 2 px),
## and the room [CanvasModulate] for the cellar gloom. Textures come from
## res://assets/art/backgrounds/<area>/{far,mid}.png; areas without art get a
## procedural backdrop painted from the act's ramp (Drowned Teal for Act 2,
## Velvet for Act 3) that respects the value cap (nothing lighter than Dusk).

const VIEW_W: int = 640
const VIEW_H: int = 360

## Procedural textures per "<ramp>:<layer>", painted once per session (art
## cache only, no game state; painting costs tens of milliseconds on the web).
static var _painted: Dictionary = {}

## The textures in use (for tests and screenshots).
var far_texture: Texture2D
var mid_texture: Texture2D


## Builds everything. [param area]: backdrop id ("act1"); [param ramp_id]:
## fallback ramp ("M", "T", "V"); [param parallax]: balance.rooms.parallax;
## [param ambience]: balance.rooms.ambience.<act>; [param bounds]: room pixels.
func setup(area: String, ramp_id: String, parallax: Dictionary, ambience: Dictionary, bounds: Rect2, boss: bool, boss_scale: float) -> void:
	z_index = -10
	far_texture = _load(area, "far")
	mid_texture = _load(area, "mid")
	if far_texture == null:
		far_texture = _cached(ramp_id, "far")
	if mid_texture == null:
		mid_texture = _cached(ramp_id, "mid")
	var repeat_px: float = float(parallax.get("repeat_px", VIEW_W))
	_add_layer("Far", far_texture, float(parallax.get("far", 0.1)), repeat_px, float(parallax.get("far_shade", 1.0)))
	_add_layer("Mid", mid_texture, float(parallax.get("mid", 0.35)), repeat_px, float(parallax.get("mid_shade", 1.0)))
	_add_dust(bounds, Color(str(ambience.get("dust", "#988C94"))), int(ambience.get("dust_amount", 24)))
	var cm := CanvasModulate.new()
	cm.name = "Gloom"
	var tint := Color(str(ambience.get("modulate", "#6a5e8a")))
	if boss:
		tint = tint * boss_scale
		tint.a = 1.0
	cm.color = tint
	add_child(cm)


static func _cached(ramp_id: String, layer: String) -> Texture2D:
	var key: String = ramp_id + ":" + layer
	if not _painted.has(key):
		_painted[key] = ImageTexture.create_from_image(paint_far(ramp_id) if layer == "far" else paint_mid(ramp_id))
	return _painted[key]


func _load(area: String, layer: String) -> Texture2D:
	var path: String = "res://assets/art/backgrounds/%s/%s.png" % [area, layer]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## [param shade] darkens the layer so the gameplay layer keeps its value lead (art bible 4.5).
func _add_layer(layer_name: String, tex: Texture2D, scroll: float, repeat_px: float, shade: float) -> void:
	var p := Parallax2D.new()
	p.name = layer_name
	p.scroll_scale = Vector2(scroll, 1.0)
	p.repeat_size = Vector2(repeat_px, 0)
	p.repeat_times = 3
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = Vector2(0, -8)
	s.self_modulate = Color(shade, shade, shade)
	p.add_child(s)
	add_child(p)


func _add_dust(bounds: Rect2, colour: Color, amount: int) -> void:
	var dust := CPUParticles2D.new()
	dust.name = "Dust"
	dust.z_index = 12
	dust.position = bounds.get_center()
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = bounds.size * 0.5
	dust.amount = maxi(amount * int(ceil(bounds.size.x / VIEW_W)), 1)
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.direction = Vector2(1, -0.3)
	dust.spread = 180.0
	dust.gravity = Vector2(0, 1.5)
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 7.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(colour, 0.0))
	ramp.add_point(0.2, Color(colour, 0.6))
	ramp.add_point(0.8, Color(colour, 0.5))
	ramp.set_color(ramp.get_point_count() - 1, Color(colour, 0.0))
	dust.color_ramp = ramp
	add_child(dust)


## A 640 x 360 far layer: deep gradient with 2 x 2 dithered fog and a row of
## receding arches or colonnades in the act's darkest steps.
static func paint_far(ramp_id: String) -> Image:
	var img := Image.create_empty(VIEW_W, VIEW_H, false, Image.FORMAT_RGBA8)
	var top: Color = RoomPalette.ramp(ramp_id, 1)
	var low: Color = RoomPalette.ramp(ramp_id, 2)
	for by: int in range(0, VIEW_H, 2):
		var k: float = float(by) / VIEW_H
		var plain: Color = top.lerp(low, clampf(k * 1.3, 0.0, 1.0))
		var dithered: Color = top.lerp(low, clampf(k * 1.3 - 0.06, 0.0, 1.0))
		img.fill_rect(Rect2i(0, by, VIEW_W, 2), plain)
		for bx: int in range(((by >> 1) % 2) * 2, VIEW_W, 4):
			img.fill_rect(Rect2i(bx, by, 2, 2), dithered)
	var stone: Color = RoomPalette.stone(ramp_id, 2)
	var edge: Color = RoomPalette.stone(ramp_id, 3)
	for a: int in 5:
		var cx: int = a * 128 + 64
		var col_w: int = 22
		_fill(img, Rect2i(cx - 64, 40, col_w, VIEW_H - 40), stone)
		_fill(img, Rect2i(cx - 64, 40, 2, VIEW_H - 40), edge)
		for x: int in range(cx - 64 + col_w, cx + 64):
			var t: float = float(x - (cx - 64 + col_w)) / float(128 - col_w)
			var arch_y: int = 40 + int(sin(t * PI) * -34.0) + 34
			_fill(img, Rect2i(x, 40, 1, arch_y - 40 + 6), stone)
			img.set_pixel(x, arch_y + 6, edge)
		if ramp_id == "V":
			for i: int in 6:
				var hx: int = cx - 34 + i * 9
				var hh: int = 8 + RoomPalette.hash3(a, i, 1) % 14
				_fill(img, Rect2i(hx, VIEW_H - 30 - hh, 8, hh + 30), RoomPalette.ramp("V", 2))
				_fill(img, Rect2i(hx, VIEW_H - 30 - hh, 8, 1), RoomPalette.ramp("V", 3))
		else:
			_fill(img, Rect2i(cx - 30, VIEW_H - 46, 60, 46), RoomPalette.ramp(ramp_id, 2))
			for i: int in 8:
				img.set_pixel(cx - 28 + i * 7, VIEW_H - 46, RoomPalette.ramp(ramp_id, 3))
	return img


## A 640 x 360 mid layer with transparent openings: pillars, a lintel, and
## act dressing (sluice grates and falling water for T, velvet drapes and a
## wheel of chance for V), capped at Dusk brightness.
static func paint_mid(ramp_id: String) -> Image:
	var img := Image.create_empty(VIEW_W, VIEW_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body: Color = RoomPalette.stone(ramp_id, 3)
	var shade: Color = RoomPalette.stone(ramp_id, 2)
	var lit: Color = RoomPalette.DUSK if ramp_id != "T" else RoomPalette.stone("T", 4)
	_fill(img, Rect2i(0, 0, VIEW_W, 28), shade)
	_fill(img, Rect2i(0, 28, VIEW_W, 3), lit)
	for p: int in 3:
		var px: int = p * 214 + 40
		_fill(img, Rect2i(px, 28, 34, VIEW_H - 28), body)
		_fill(img, Rect2i(px, 28, 3, VIEW_H - 28), lit)
		_fill(img, Rect2i(px + 30, 28, 4, VIEW_H - 28), shade)
		for y: int in range(40, VIEW_H, 14):
			_fill(img, Rect2i(px + 3, y, 27, 1), shade)
		_fill(img, Rect2i(px - 6, VIEW_H - 24, 46, 24), shade)
		_fill(img, Rect2i(px - 6, VIEW_H - 24, 46, 2), lit)
	if ramp_id == "T":
		for g: int in 2:
			var gx: int = 120 + g * 214
			_fill(img, Rect2i(gx, 120, 60, 70), RoomPalette.ramp("T", 2))
			for b: int in 6:
				_fill(img, Rect2i(gx + 4 + b * 10, 120, 2, 70), RoomPalette.stone("T", 4))
			for y: int in range(190, VIEW_H):
				var a: float = 0.45 if (y + g * 3) % 6 < 3 else 0.25
				_fill(img, Rect2i(gx + 22, y, 16, 1), Color(RoomPalette.ramp("T", 4), a))
	else:
		for d: int in 2:
			var dx: int = 90 + d * 214
			for x: int in 96:
				var fold: int = x % 12
				var c: Color = RoomPalette.ramp("V", 3) if fold < 4 else (RoomPalette.ramp("V", 2) if fold < 9 else RoomPalette.ramp("V", 1))
				var drop: int = 60 + int(abs(sin(float(x) / 96.0 * PI)) * 50.0)
				_fill(img, Rect2i(dx + x, 28, 1, drop), c)
			_fill(img, Rect2i(dx, 28, 96, 3), RoomPalette.ramp("H", 3).darkened(0.4))
		# The wheel of chance: 16 alternating sectors, a gilt rim and a hub.
		var wx: int = 535
		var wy: int = 170
		var radius: int = 58
		for y: int in range(-radius, radius + 1):
			for x: int in range(-radius, radius + 1):
				var d: float = sqrt(float(x * x + y * y))
				if d > radius:
					continue
				var sector: int = int(floor((atan2(float(y), float(x)) + PI) / TAU * 16.0)) % 16
				var c: Color = RoomPalette.ramp("V", 2) if sector % 2 == 0 else RoomPalette.ramp("V", 1)
				if d > radius - 4:
					c = RoomPalette.ramp("H", 3).darkened(0.45)
				elif d < 7:
					c = RoomPalette.DUSK
				img.set_pixel(wx + x, wy + y, c)
	return img


static func _fill(img: Image, r: Rect2i, c: Color) -> void:
	var clipped: Rect2i = r.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	if c.a >= 1.0:
		img.fill_rect(clipped, c)
		return
	for y: int in range(clipped.position.y, clipped.end.y):
		for x: int in range(clipped.position.x, clipped.end.x):
			img.set_pixel(x, y, img.get_pixel(x, y).blend(c))

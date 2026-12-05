class_name PixelFigures
extends RefCounted
## Procedural pixel-art placeholders for the tavern cast, painted at 1x into
## an [Image] in palette colours, then given the art bible's 1 px Ink outline
## and a Hearthlight rim on top edges (art bible 4.5, 4.6). Used when
## [method SpriteLibrary.make_sprite] has no art for a patron. Figures face
## right with the feet on the bottom row, centred on [constant ORIGIN_X].
##
## Usage:
## [codeblock]
## var sprite := Sprite2D.new()
## sprite.texture = PixelFigures.texture("mara")
## sprite.offset = PixelFigures.offset("mara")
## [/codeblock]

const W: int = 32
const H: int = 58
const ORIGIN_X: int = 14

const P = preload("res://src/meta/tavern/tavern_palette.gd")


## The figure for [param id] (mara, tobin, brenna, ysolde, pip, hal, ghost, newcomer).
static func texture(id: String) -> ImageTexture:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match id:
		"mara": _mara(img)
		"tobin": _tobin(img)
		"brenna": _brenna(img)
		"ysolde": _ysolde(img)
		"pip": _pip(img)
		"hal": _hal(img)
		"ghost": _ghost(img)
		_: _newcomer(img)
	_finish(img, P.H5 if id != "ghost" else P.N5)
	return ImageTexture.create_from_image(img)


## Sprite offset (centred = false) that puts the feet on the node origin.
static func offset(_id: String) -> Vector2:
	return Vector2(-ORIGIN_X, -H)


# ---------------------------------------------------------------- painting helpers

static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy: int in range(maxi(0, y), mini(H, y + h)):
		for xx: int in range(maxi(0, x), mini(W, x + w)):
			img.set_pixel(xx, yy, c)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < W and y >= 0 and y < H:
		img.set_pixel(x, y, c)


static func _oval(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for yy: int in range(cy - ry, cy + ry + 1):
		for xx: int in range(cx - rx, cx + rx + 1):
			var dx: float = float(xx - cx) / float(maxi(1, rx)) * 1.0
			var dy: float = float(yy - cy) / float(maxi(1, ry))
			if dx * dx + dy * dy <= 1.05:
				_px(img, xx, yy, c)


## Rows y0..y1; left and right edges move linearly from (l0, r0) to (l1, r1).
static func _trap(img: Image, y0: int, y1: int, l0: int, r0: int, l1: int, r1: int, c: Color) -> void:
	for yy: int in range(y0, y1 + 1):
		var t: float = 0.0 if y1 == y0 else float(yy - y0) / float(y1 - y0)
		var l: int = roundi(lerpf(l0, l1, t))
		var r: int = roundi(lerpf(r0, r1, t))
		for xx: int in range(l, r + 1):
			_px(img, xx, yy, c)


## Ink outline around every opaque pixel, then a rim on top-facing edges.
static func _finish(img: Image, rim: Color) -> void:
	var solid: Array[bool] = []
	solid.resize(W * H)
	for y: int in H:
		for x: int in W:
			solid[y * W + x] = img.get_pixel(x, y).a > 0.0
	for y: int in H:
		for x: int in W:
			if solid[y * W + x]:
				var up_clear: bool = y == 0 or not solid[(y - 1) * W + x]
				if up_clear:
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(rim, 0.55))
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and nx < W and ny >= 0 and ny < H and solid[ny * W + nx]:
					img.set_pixel(x, y, P.N1)
					break


static func _head(img: Image, cx: int, cy: int, skin: Color, shade: Color) -> void:
	_oval(img, cx, cy, 4, 5, skin)
	_rect(img, cx - 4, cy, 2, 4, shade)
	_px(img, cx + 2, cy, P.N1)
	_px(img, cx + 4, cy + 1, skin)
	_px(img, cx + 2, cy + 3, shade)


# ---------------------------------------------------------------- the cast

static func _mara(img: Image) -> void:
	_trap(img, 34, 53, 9, 18, 7, 20, P.W2)
	_rect(img, 7, 42, 2, 12, P.W1)
	_rect(img, 9, 54, 4, 3, P.N2)
	_rect(img, 15, 54, 4, 3, P.N2)
	_trap(img, 30, 51, 11, 16, 10, 18, P.N7)
	_rect(img, 17, 34, 1, 17, P.N6)
	_rect(img, 9, 22, 9, 10, P.F1)
	_rect(img, 15, 23, 2, 8, P.F2)
	_rect(img, 8, 22, 3, 11, P.N7)
	_rect(img, 8, 33, 3, 2, P.W4)
	_rect(img, 16, 22, 3, 6, P.N7)
	_rect(img, 18, 27, 4, 3, P.W4)
	_rect(img, 21, 24, 5, 7, P.N6)
	_rect(img, 22, 25, 1, 5, P.N7)
	_rect(img, 21, 23, 5, 1, P.N8)
	_px(img, 26, 26, P.N5)
	_px(img, 26, 27, P.N5)
	_px(img, 26, 28, P.N5)
	_rect(img, 12, 19, 3, 3, P.W4)
	_head(img, 13, 14, P.W4, P.W3)
	_px(img, 16, 15, P.W5)
	_rect(img, 9, 8, 9, 4, P.W1)
	_rect(img, 8, 10, 3, 9, P.W1)
	_rect(img, 10, 8, 6, 1, P.W2)
	_oval(img, 9, 6, 2, 2, P.W1)
	_px(img, 9, 5, P.W2)


static func _tobin(img: Image) -> void:
	_rect(img, 3, 12, 3, 30, P.W2)
	_rect(img, 4, 12, 1, 30, P.W3)
	_oval(img, 4, 11, 2, 2, P.W3)
	_rect(img, 3, 36, 18, 3, P.W2)
	_rect(img, 3, 36, 18, 1, P.W3)
	_rect(img, 4, 39, 2, 18, P.W1)
	_rect(img, 18, 39, 2, 18, P.W1)
	_rect(img, 9, 32, 12, 4, P.W1)
	_rect(img, 19, 35, 4, 17, P.W1)
	_rect(img, 18, 52, 7, 4, P.N2)
	_trap(img, 20, 36, 8, 16, 7, 17, P.L2)
	_rect(img, 7, 24, 2, 12, P.L1)
	_rect(img, 13, 28, 7, 3, P.L2)
	_rect(img, 15, 24, 7, 7, P.W2)
	_rect(img, 16, 25, 5, 5, P.W6)
	_rect(img, 18, 25, 1, 5, P.W5)
	_rect(img, 20, 29, 2, 2, P.W4)
	_rect(img, 11, 18, 3, 3, P.W4)
	_head(img, 12, 13, P.W4, P.W3)
	_trap(img, 15, 22, 11, 16, 13, 15, P.N7)
	_px(img, 16, 15, P.N8)
	_rect(img, 8, 11, 3, 6, P.N6)
	_rect(img, 7, 7, 11, 3, P.W2)
	_rect(img, 5, 9, 15, 2, P.W1)
	_px(img, 9, 6, P.W3)


static func _brenna(img: Image) -> void:
	_rect(img, 9, 40, 4, 13, P.W1)
	_rect(img, 15, 40, 4, 13, P.W1)
	_rect(img, 8, 52, 6, 4, P.N2)
	_rect(img, 14, 52, 7, 4, P.N2)
	_rect(img, 7, 20, 14, 10, P.N5)
	_rect(img, 18, 21, 2, 8, P.N4)
	_trap(img, 25, 46, 9, 18, 8, 19, P.W2)
	_rect(img, 12, 27, 2, 18, P.W3)
	_rect(img, 4, 21, 4, 15, P.W3)
	_rect(img, 4, 34, 4, 3, P.W4)
	_rect(img, 20, 21, 4, 7, P.W3)
	_rect(img, 21, 27, 5, 4, P.W4)
	_rect(img, 24, 13, 2, 19, P.W3)
	_rect(img, 21, 10, 8, 5, P.N5)
	_rect(img, 21, 10, 8, 1, P.N6)
	_rect(img, 12, 17, 4, 3, P.W3)
	_head(img, 14, 12, P.W4, P.W3)
	_px(img, 12, 14, P.N5)
	_rect(img, 10, 6, 9, 4, P.F3)
	_rect(img, 11, 6, 6, 1, P.F4)
	_rect(img, 9, 8, 3, 6, P.F3)
	_rect(img, 8, 13, 3, 14, P.F3)
	for y: int in range(14, 27, 3):
		_px(img, 9, y, P.F4)


static func _ysolde(img: Image) -> void:
	_trap(img, 18, 55, 9, 18, 5, 21, P.V2)
	for x: int in [9, 13, 17]:
		_rect(img, x, 34, 1, 21, P.V3)
	_rect(img, 5, 55, 17, 1, P.V1)
	_rect(img, 8, 30, 12, 2, P.N6)
	_oval(img, 13, 12, 6, 8, P.V3)
	_rect(img, 7, 12, 2, 10, P.V2)
	_oval(img, 15, 13, 3, 4, P.W5)
	_rect(img, 13, 12, 2, 5, P.V3)
	_px(img, 16, 12, P.N1)
	_px(img, 17, 13, P.W6)
	_px(img, 15, 16, P.W4)
	_rect(img, 10, 5, 6, 2, P.V4)
	_rect(img, 16, 25, 5, 3, P.W5)
	_px(img, 20, 24, P.N7)
	_px(img, 21, 25, P.N8)
	_rect(img, 18, 20, 3, 6, P.V3)


static func _pip(img: Image) -> void:
	_rect(img, 10, 45, 3, 9, P.W2)
	_rect(img, 14, 45, 3, 9, P.W2)
	_rect(img, 9, 53, 5, 3, P.N2)
	_rect(img, 14, 53, 5, 3, P.N2)
	_trap(img, 32, 45, 9, 16, 8, 17, P.L2)
	_rect(img, 8, 42, 10, 1, P.W1)
	_rect(img, 9, 33, 2, 9, P.L1)
	_rect(img, 15, 33, 3, 4, P.L2)
	_rect(img, 17, 36, 4, 2, P.W4)
	_rect(img, 19, 32, 4, 6, P.N6)
	_rect(img, 20, 33, 1, 4, P.N7)
	_rect(img, 19, 31, 4, 1, P.N8)
	_rect(img, 12, 29, 3, 3, P.W4)
	_head(img, 13, 25, P.W4, P.W3)
	_px(img, 16, 27, P.W5)
	_rect(img, 8, 19, 10, 3, P.W2)
	_rect(img, 15, 21, 5, 1, P.W2)
	_rect(img, 8, 22, 2, 3, P.W3)


static func _hal(img: Image) -> void:
	_rect(img, 9, 40, 4, 13, P.N3)
	_rect(img, 15, 40, 4, 13, P.N3)
	_rect(img, 8, 52, 6, 4, P.N2)
	_rect(img, 14, 52, 7, 4, P.N2)
	_rect(img, 7, 20, 14, 21, P.C2)
	_rect(img, 17, 21, 2, 19, P.C3)
	_rect(img, 7, 36, 14, 2, P.W1)
	_rect(img, 4, 21, 4, 15, P.W3)
	_rect(img, 20, 21, 4, 7, P.W3)
	_rect(img, 21, 27, 4, 3, P.W4)
	_rect(img, 12, 17, 4, 3, P.W3)
	_head(img, 14, 12, P.W4, P.W3)
	_trap(img, 14, 19, 12, 18, 13, 17, P.F3)
	_rect(img, 10, 6, 9, 3, P.F3)
	_rect(img, 9, 8, 3, 6, P.F3)
	_px(img, 17, 12, P.N1)


static func _ghost(img: Image) -> void:
	_rect(img, 6, 36, 16, 3, P.N4)
	_rect(img, 7, 39, 2, 17, P.N4)
	_rect(img, 19, 39, 2, 17, P.N4)
	_trap(img, 20, 36, 9, 16, 8, 17, P.N4)
	_oval(img, 13, 14, 4, 5, P.N4)
	_rect(img, 17, 24, 4, 6, P.N5)


static func _newcomer(img: Image) -> void:
	_rect(img, 10, 40, 3, 13, P.W1)
	_rect(img, 15, 40, 3, 13, P.W1)
	_rect(img, 9, 52, 5, 4, P.N2)
	_rect(img, 15, 52, 5, 4, P.N2)
	_rect(img, 8, 21, 11, 20, P.C3)
	_rect(img, 16, 22, 2, 18, P.C4)
	_rect(img, 8, 36, 11, 2, P.W2)
	_rect(img, 9, 19, 9, 3, P.W5)
	_rect(img, 7, 22, 2, 14, P.C2)
	_rect(img, 18, 22, 3, 12, P.C3)
	_rect(img, 18, 33, 3, 2, P.W4)
	_head(img, 13, 13, P.W4, P.W3)
	_rect(img, 9, 7, 9, 4, P.W2)
	_rect(img, 8, 9, 3, 6, P.W2)

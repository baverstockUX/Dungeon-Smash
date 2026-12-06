class_name LutePlayer
extends PatronView
## Old Tobin at his hearth corner, playing the tavern's tune on his lute
## (owner request 2026-12-06): he lost his singing voice to the Croupier, not
## his hands, so the tune survives without its words (dialogue-and-story.md,
## Old Tobin). Everything a patron does still works (facing, the candle
## marker, the press pulse, conversation hold); this adds the lute.
##
## The figure is [code]SpriteLibrary.make_sprite("lute_player")[/code] when the
## art exists (animations [code]idle_play[/code], a looping strum, and an
## optional [code]nod[/code] played on the patron's idle timer). Until then a
## procedural Tobin sits on a stool and strums, his strokes locked to the
## music's beat. The music itself is a [PositionalMusic] at the lute: loud
## beside him, quieter across the room, never silent.
##
## Usage (the tavern composition root):
## [codeblock]
## var tobin := LutePlayer.new()
## tobin.patron_id = "tobin"
## add_child(tobin)
## tobin.setup_music(db.balance("audio").get("lute", {}), AudioDirector, player,
##     AudioDirector.cues.stream(&"music_tavern"), 0.0)
## [/codeblock]

## Art id in SpriteLibrary.
const ART_ID: String = "lute_player"
## Procedural figure size; the feet sit on the bottom row at [constant ORIGIN_X].
const FIG_W: int = 40
const FIG_H: int = 58
const ORIGIN_X: int = 16
## Strum frames in the procedural loop (two per beat, four per cycle).
const STRUM_FRAMES: int = 4
## Where the sound comes from, relative to the feet (the lute's body).
const LUTE_POS := Vector2(5, -27)

## Seconds per beat of the tune (the procedural strum follows it).
var beat_s: float = 0.3413
## The music player (null until [method setup_music]).
var music: PositionalMusic = null

var _art: AnimatedSprite2D = null
var _frames: Array[ImageTexture] = []
var _frame: int = -1
var _clock: float = 0.0
var _nodding: bool = false


func _ready() -> void:
	super._ready()
	_art = SpriteLibrary.make_sprite(ART_ID)
	if _art != null and _art.sprite_frames != null and _art.sprite_frames.has_animation(&"idle_play"):
		_sprite.visible = false
		add_child(_art)
		move_child(_art, 0)
		_art.play(&"idle_play")
		_art.animation_finished.connect(_on_art_finished)
		idle_action.connect(func(_id: String) -> void: _nod())
	else:
		if _art != null:
			_art.queue_free()
		_art = null
		for i: int in STRUM_FRAMES:
			_frames.append(ImageTexture.create_from_image(paint_frame(i)))
		_sprite.offset = Vector2(-ORIGIN_X, -FIG_H)
		_set_frame(0)


## Starts the tune: a [PositionalMusic] at the lute, tuned by [param cfg]
## (balance.audio.lute), ducked through [param audio], measured from
## [param listener]. [param stream] null plays nothing (no file yet).
func setup_music(cfg: Dictionary, audio: Node, listener: Node2D, stream: AudioStream, cue_db: float) -> void:
	var b: Variant = cfg.get("beat_s", beat_s)
	beat_s = maxf(0.05, float(b)) if (b is float or b is int) else beat_s
	var nod: Variant = cfg.get("nod_every_s", [10, 16])
	if nod is Array and (nod as Array).size() == 2:
		idle_every_s = Vector2(float(nod[0]), float(nod[1]))
		_reset_idle()
	music = PositionalMusic.new()
	music.name = "LuteMusic"
	music.position = LUTE_POS
	add_child(music)
	music.configure(cfg, audio, listener)
	var fade: Variant = cfg.get("fade_in_s", 2.5)
	music.start(stream, cue_db, float(fade) if (fade is float or fade is int) else 2.5)


## Fades the tune out over [param seconds] (the walk down the cellar stairs).
func fade_music(seconds: float) -> void:
	if music != null:
		music.fade_out(seconds)


## The tap target: the seated figure with its lute.
func body_rect() -> Rect2:
	return Rect2(position + Vector2(-ORIGIN_X, -FIG_H), Vector2(FIG_W - 4, FIG_H))


## The procedural strum frame index (0 to 3) for [param seconds] into the
## tune at [param beat] seconds per beat: two strokes per beat, down then up.
static func strum_frame(seconds: float, beat: float) -> int:
	if beat <= 0.0:
		return 0
	return int(floor(maxf(seconds, 0.0) / (beat * 0.5))) % STRUM_FRAMES


func _process(delta: float) -> void:
	super._process(delta)
	_clock += delta
	if _art != null:
		_art.position = _sprite.position
		_art.scale = _sprite.scale
		_art.flip_h = _sprite.flip_h
		return
	var t: float = _clock
	if music != null and music.playing:
		t = music.get_playback_position()
	_set_frame(strum_frame(t, beat_s))


func _set_frame(i: int) -> void:
	if i == _frame or _frames.is_empty():
		return
	_frame = i
	_sprite.texture = _frames[i]


func _nod() -> void:
	if _art == null or _nodding or not _art.sprite_frames.has_animation(&"nod"):
		return
	_nodding = true
	_art.play(&"nod")


func _on_art_finished() -> void:
	if _nodding:
		_nodding = false
		_art.play(&"idle_play")


# ---------------------------------------------------------------- the placeholder

## Paints procedural strum frame [param i]: Tobin (hat, scarf wound high,
## patched green coat) on a stool, lute across his lap, the strumming hand
## at a different height each frame, a foot tapping and the head nodding on
## the beat. Palette colours only, Ink outline and a Hearthlight rim.
static func paint_frame(i: int) -> Image:
	var img := Image.create(FIG_W, FIG_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var nod: int = 1 if i == 0 or i == 2 else 0
	var tap: int = 1 if i == 0 else 0
	# Stool.
	_rect(img, 6, 39, 16, 2, P.W3)
	_rect(img, 6, 41, 16, 1, P.W2)
	_rect(img, 8, 42, 2, 16, P.W1)
	_rect(img, 18, 42, 2, 16, P.W1)
	_rect(img, 9, 50, 10, 1, P.W2)
	# Back leg, then the near leg: thigh forward, shin down, boot.
	_rect(img, 10, 35, 10, 4, P.W1)
	_rect(img, 17, 37, 4, 15, P.W1)
	_rect(img, 11, 34, 12, 4, P.W2)
	_rect(img, 20, 36, 4, 16, P.W2)
	_rect(img, 21, 36, 1, 16, P.W3)
	_rect(img, 19, 52 - tap, 8, 4, P.N3)
	_rect(img, 19, 56 - tap, 8, 1, P.N2)
	_rect(img, 16, 53, 6, 4, P.N2)
	# Coat: back, body, skirt over the stool.
	_trap(img, 18, 36, 7, 15, 5, 17, P.L2)
	_rect(img, 6, 21, 2, 14, P.L1)
	_rect(img, 9, 27, 3, 4, P.W3)
	_rect(img, 10, 28, 1, 2, P.W2)
	# Far arm along the neck to the fretting hand.
	_trap(img, 20, 23, 14, 18, 20, 27, P.L1)
	# Lute: neck, pegbox, body, soundhole, strings.
	for k: int in 11:
		_rect(img, 22 + k, 28 - (k >> 1), 2, 2, P.W2)
	_rect(img, 32, 20, 3, 3, P.W1)
	_px(img, 35, 20, P.W3)
	_px(img, 34, 23, P.W3)
	_oval(img, 18, 31, 6, 5, P.H3)
	_oval(img, 17, 30, 4, 3, P.H4)
	_rect(img, 13, 32, 3, 3, P.H2)
	_rect(img, 18, 30, 2, 2, P.N2)
	_rect(img, 21, 30, 3, 1, P.W5)
	_rect(img, 26, 23, 3, 3, P.W4)
	_rect(img, 27, 24, 2, 1, P.W5)
	# Strumming arm: elbow back, hand over the strings, moving down and up.
	var hand_y: Array[int] = [29, 31, 33, 31]
	var hy: int = hand_y[i % STRUM_FRAMES]
	_trap(img, 22, 28, 8, 12, 9, 13, P.L2)
	_trap(img, 28, hy, 11, 14, 15, 18, P.L2)
	_rect(img, 17, hy, 3, 3, P.W4)
	_px(img, 19, hy + 1, P.W5)
	# Scarf wound high round the throat, then head, moustache, hat.
	_rect(img, 8, 15 + nod, 9, 4, P.F5)
	_rect(img, 8, 18 + nod, 9, 1, P.H3)
	_rect(img, 6, 17 + nod, 3, 5, P.F5)
	_px(img, 11, 16 + nod, P.F6)
	_px(img, 14, 16 + nod, P.F6)
	_oval(img, 13, 10 + nod, 4, 5, P.W4)
	_rect(img, 9, 10 + nod, 2, 4, P.W3)
	_px(img, 15, 10 + nod, P.N1)
	_px(img, 17, 11 + nod, P.W4)
	_trap(img, 12 + nod, 15 + nod, 13, 17, 14, 16, P.N7)
	_rect(img, 8, 9 + nod, 3, 6, P.N6)
	_rect(img, 8, 4 + nod, 11, 3, P.W2)
	_rect(img, 6, 7 + nod, 15, 2, P.W1)
	_px(img, 10, 3 + nod, P.W3)
	_finish(img, P.H5)
	return img


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy: int in range(maxi(0, y), mini(FIG_H, y + h)):
		for xx: int in range(maxi(0, x), mini(FIG_W, x + w)):
			img.set_pixel(xx, yy, c)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < FIG_W and y >= 0 and y < FIG_H:
		img.set_pixel(x, y, c)


static func _oval(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for yy: int in range(cy - ry, cy + ry + 1):
		for xx: int in range(cx - rx, cx + rx + 1):
			var dx: float = float(xx - cx) / float(maxi(1, rx))
			var dy: float = float(yy - cy) / float(maxi(1, ry))
			if dx * dx + dy * dy <= 1.05:
				_px(img, xx, yy, c)


static func _trap(img: Image, y0: int, y1: int, l0: int, r0: int, l1: int, r1: int, c: Color) -> void:
	for yy: int in range(y0, y1 + 1):
		var t: float = 0.0 if y1 == y0 else float(yy - y0) / float(y1 - y0)
		for xx: int in range(roundi(lerpf(l0, l1, t)), roundi(lerpf(r0, r1, t)) + 1):
			_px(img, xx, yy, c)


static func _finish(img: Image, rim: Color) -> void:
	var solid: Array[bool] = []
	solid.resize(FIG_W * FIG_H)
	for y: int in FIG_H:
		for x: int in FIG_W:
			solid[y * FIG_W + x] = img.get_pixel(x, y).a > 0.0
	for y: int in FIG_H:
		for x: int in FIG_W:
			if solid[y * FIG_W + x]:
				if y == 0 or not solid[(y - 1) * FIG_W + x]:
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(rim, 0.55))
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and nx < FIG_W and ny >= 0 and ny < FIG_H and solid[ny * FIG_W + nx]:
					img.set_pixel(x, y, P.N1)
					break

class_name CombatFx
extends Node2D
## World-space combat VFX (combat.md R12, art-bible.md 7 feedback VFX): hit
## sparks, the crit starburst and gold puff, fumble puffs, dust, rising
## damage numbers and roll words in the 5 x 7 [PixelFont], the Frost Nova
## ring, Ward shell flashes and dash afterimages. Drawn on the pixel grid in
## master palette colours. A thin view: callers decide what to show.
##
## The node is top level, so add it anywhere (the player keeps one as a child)
## and pass world positions. Randomness is cosmetic only ([member rng]).

const KIND_SPARK: int = 0
const KIND_PUFF: int = 1
const KIND_TEXT: int = 2
const KIND_PARTICLE: int = 3
const KIND_RING: int = 4
const KIND_GHOST: int = 5
const KIND_SHARDS: int = 6

## Cosmetic generator (Rng.streams.cosmetic()); never a game stream.
var rng: RandomNumberGenerator = null
## Timings from balance.combat.fx; the owner fills it on setup.
var cfg: Dictionary = {}

var _fx: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	z_index = 50
	global_position = Vector2.ZERO
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _f(key: String, fallback: float) -> float:
	return float(cfg.get(key, fallback))


func _r(lo: float, hi: float) -> float:
	return rng.randf_range(lo, hi) if rng != null else (lo + hi) * 0.5


## Hit spark at [param pos]. [param style] is a HitFeedback.STYLE_* value;
## [param dir] is the hit direction (+1 right, -1 left).
func spark(pos: Vector2, style: StringName, dir: int = 1) -> void:
	match style:
		HitFeedback.STYLE_CRIT:
			_add({"k": KIND_SPARK, "p": pos, "life": _f("crit_spark_s", 0.28), "crit": true, "dir": dir})
			_add({"k": KIND_SHARDS, "p": pos, "life": _f("spark_s", 0.2), "dir": dir, "c0": CombatPalette.CANDLE, "c1": CombatPalette.SPARK})
			burst(pos, int(_f("crit_particles", 12)), [CombatPalette.GOLD, CombatPalette.SPARK, CombatPalette.CANDLE], 220.0)
		HitFeedback.STYLE_FUMBLE:
			puff(pos, CombatPalette.PEWTER, 10.0)
		HitFeedback.STYLE_BUFFED:
			_add({"k": KIND_SHARDS, "p": pos, "life": _f("spark_s", 0.2), "dir": dir, "c0": CombatPalette.ICE, "c1": CombatPalette.FROST})
			burst(pos, 4, [CombatPalette.ICE, CombatPalette.FROST], 140.0)
		_:
			_add({"k": KIND_SHARDS, "p": pos, "life": _f("spark_s", 0.2), "dir": dir, "c0": CombatPalette.CANDLE, "c1": CombatPalette.STRAW})
			burst(pos, 6, [CombatPalette.STRAW, CombatPalette.CANDLE], 160.0)


## A soft puff (dust, hurt, fumble) of [param radius] px.
func puff(pos: Vector2, colour: Color, radius: float, life: float = -1.0) -> void:
	_add({"k": KIND_PUFF, "p": pos, "life": life if life > 0.0 else _f("puff_s", 0.35), "c": colour, "r": radius})


## Ground dust: three small puffs spreading sideways.
func dust(pos: Vector2, dir: int = 0) -> void:
	var r: float = _f("dust_puff_radius", 12.0)
	puff(pos + Vector2(-6 - 4 * dir, -3), CombatPalette.BONE * Color(1, 1, 1, 0.55), r * 0.6)
	puff(pos + Vector2(6 - 4 * dir, -3), CombatPalette.BONE * Color(1, 1, 1, 0.55), r * 0.6)
	puff(pos + Vector2(-10 * dir, -5), CombatPalette.PEWTER * Color(1, 1, 1, 0.45), r * 0.8)


## [param n] particles flying out of [param pos] in [param colours].
func burst(pos: Vector2, n: int, colours: Array, speed: float) -> void:
	for i: int in n:
		var a: float = _r(0.0, TAU)
		var s: float = _r(speed * 0.4, speed)
		_add({"k": KIND_PARTICLE, "p": pos, "v": Vector2(cos(a), sin(a)) * s - Vector2(0, speed * 0.3),
			"life": _r(0.25, 0.45), "c": colours[i % colours.size()]})


## Rising words in the pixel face (crit and fumble text, save pop-ups).
func word(pos: Vector2, text: String, colour: Color, scale: int = 1, rise: float = -1.0, life: float = -1.0) -> void:
	_add({"k": KIND_TEXT, "p": pos, "text": text, "c": colour, "s": scale,
		"rise": rise if rise >= 0.0 else _f("roll_text_rise_px", 12.0), "life": life if life > 0.0 else _f("roll_text_s", 0.8)})


## A rising damage number: Candle normal, Spark at 2x for crits, Pewter for
## fumbles, Ember red for damage to the player.
func number(pos: Vector2, amount: int, crit: bool = false, fumble: bool = false, to_player: bool = false) -> void:
	var colour: Color = CombatPalette.CANDLE
	if to_player:
		colour = CombatPalette.EMBER_RED
	elif crit:
		colour = CombatPalette.SPARK
	elif fumble:
		colour = CombatPalette.PEWTER
	var p: Vector2 = pos + Vector2(_r(-4.0, 4.0), 0.0)
	if crit:
		word(p, str(amount), colour, 2, _f("crit_number_rise_px", 12.0), _f("crit_number_s", 0.4) + 0.25)
	else:
		word(p, str(amount), colour, 1, _f("number_rise_px", 8.0), _f("number_s", 0.3) + 0.2)


## Expanding ring (Frost Nova 112 px, Ward pop).
func ring(pos: Vector2, radius: float, colour: Color, life: float = 0.4, inner: Color = Color.TRANSPARENT) -> void:
	_add({"k": KIND_RING, "p": pos, "r": radius, "c": colour, "c2": inner, "life": life})


## A fading copy of a sprite frame (roll and air dash afterimages).
func ghost(tex: Texture2D, pos: Vector2, offset: Vector2, flip: bool, colour: Color, life: float = 0.18) -> void:
	if tex == null:
		return
	_add({"k": KIND_GHOST, "p": pos, "tex": tex, "o": offset, "flip": flip, "c": colour, "life": life})


## Number of live effects (tests and budgets).
func count() -> int:
	return _fx.size()


func _add(e: Dictionary) -> void:
	e["t"] = 0.0
	_fx.append(e)


func _process(delta: float) -> void:
	if _fx.is_empty():
		return
	var i: int = _fx.size() - 1
	while i >= 0:
		var e: Dictionary = _fx[i]
		e["t"] = float(e["t"]) + delta
		if e["k"] == KIND_PARTICLE:
			var v: Vector2 = e["v"]
			v.y += 520.0 * delta
			v *= 0.94
			e["v"] = v
			e["p"] = (e["p"] as Vector2) + v * delta
		if float(e["t"]) >= float(e["life"]):
			_fx.remove_at(i)
		i -= 1
	queue_redraw()


func _draw() -> void:
	for e: Dictionary in _fx:
		var k: float = clampf(float(e["t"]) / float(e["life"]), 0.0, 1.0)
		var p: Vector2 = (e["p"] as Vector2).round()
		match int(e["k"]):
			KIND_SPARK:
				_draw_starburst(p, k)
			KIND_SHARDS:
				_draw_shards(p, k, int(e["dir"]), e["c0"], e["c1"])
			KIND_PUFF:
				var c: Color = e["c"]
				c.a *= 1.0 - k
				draw_circle(p + Vector2(0, -4.0 * k), float(e["r"]) * (0.45 + 0.75 * k), c)
			KIND_PARTICLE:
				var pc: Color = e["c"]
				pc.a = 1.0 - k * k
				var sz: float = 2.0 if k < 0.5 else 1.0
				draw_rect(Rect2(p, Vector2(sz, sz)), pc)
			KIND_TEXT:
				var tc: Color = e["c"]
				var fade: float = 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
				tc.a = fade
				var ease_k: float = 1.0 - pow(1.0 - k, 3.0)
				var ink := CombatPalette.INK
				ink.a = fade
				var sc: int = int(e["s"])
				PixelFont.draw_centred(self, p.x, roundf(p.y - float(e["rise"]) * ease_k - PixelFont.GLYPH_H * sc), String(e["text"]), tc, sc, ink)
			KIND_RING:
				var rc: Color = e["c"]
				rc.a *= 1.0 - k
				var rr: float = float(e["r"]) * (0.35 + 0.65 * (1.0 - pow(1.0 - k, 2.0)))
				var inner: Color = e["c2"]
				if inner.a > 0.0:
					inner.a *= (1.0 - k) * 0.5
					draw_circle(p, rr, inner)
				draw_arc(p, rr, 0.0, TAU, 48, rc, 3.0)
				draw_arc(p, rr * 0.8, 0.0, TAU, 40, rc * Color(1, 1, 1, 0.5), 1.0)
			KIND_GHOST:
				var gc: Color = e["c"]
				gc.a *= 1.0 - k
				var tex: Texture2D = e["tex"]
				var size: Vector2 = tex.get_size()
				draw_set_transform(p, 0.0, Vector2(-1, 1) if bool(e["flip"]) else Vector2.ONE)
				draw_texture(tex, (e["o"] as Vector2) - size / 2.0, gc)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_shards(p: Vector2, k: float, dir: int, core: Color, edge: Color) -> void:
	var reach: float = 9.0 + 15.0 * (1.0 - pow(1.0 - k, 2.0))
	var a: float = 1.0 - k
	var e := edge
	e.a = a
	var c := core
	c.a = a
	var d: float = float(dir if dir != 0 else 1)
	var angles: Array[float] = [-0.5, 0.15, 0.7, 2.6, -2.4]
	for i: int in angles.size():
		var ang: float = angles[i] if d > 0.0 else PI - angles[i]
		var v := Vector2(cos(ang), sin(ang))
		var tip: Vector2 = p + v * reach * (1.0 if i < 3 else 0.6)
		var side := Vector2(-v.y, v.x) * (3.0 * (1.0 - k) + 1.0)
		var base: Vector2 = p + v * reach * 0.25
		draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]), e)
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), c)


func _draw_starburst(p: Vector2, k: float) -> void:
	var a: float = 1.0 - k
	var outer: float = 16.0 + 16.0 * (1.0 - pow(1.0 - k, 2.0))
	var gold := CombatPalette.GOLD
	gold.a = a
	var spark_c := CombatPalette.SPARK
	spark_c.a = a
	var candle := CombatPalette.CANDLE
	candle.a = a
	for i: int in 8:
		var ang: float = i * TAU / 8.0 + 0.2
		var v := Vector2(cos(ang), sin(ang))
		var len_mult: float = 1.0 if i % 2 == 0 else 0.6
		var side := Vector2(-v.y, v.x) * 2.5 * a
		draw_colored_polygon(PackedVector2Array([p + side, p + v * outer * len_mult, p - side]), gold)
		draw_colored_polygon(PackedVector2Array([p + side * 0.5, p + v * outer * len_mult * 0.6, p - side * 0.5]), spark_c)
	if k < 0.35:
		draw_circle(p, 9.0 * (1.0 - k), candle)

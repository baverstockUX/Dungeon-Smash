class_name MapIcons
extends RefCounted
## Crisp vector icons for the run screens, drawn with CanvasItem calls on a
## 16 x 16 grid around a centre (run-map.md "Icons": distinct silhouettes as
## well as colours, so meaning never rests on colour alone).
##
## Usage (inside a draw callback):
## [codeblock]
## MapIcons.draw_node_icon(self, &"elite", Vector2(40, 40), 1.0)
## MapIcons.draw_stat_icon(self, "wits", Vector2(20, 20), 2.0)
## [/codeblock]


## Display names of node types.
const NAMES: Dictionary = {
	&"fight": "Fight", &"elite": "Elite", &"event": "Event", &"merchant": "Merchant",
	&"hearth": "Hearth", &"treasure": "Treasure", &"boss": "Boss", &"final": "The Final Hand",
}
## One line of description per node type (info card).
const BLURBS: Dictionary = {
	&"fight": "A brawl in the dark. XP, gold and Embers.",
	&"elite": "A hard fight. Guards a relic.",
	&"event": "Something stirs. Choices and checks.",
	&"merchant": "Wares, prices and a little haggling.",
	&"hearth": "A warm fire. Rest, or sharpen steel.",
	&"treasure": "A locked chest. Loot within.",
	&"boss": "The master of this floor.",
	&"final": "The Croupier waits at the last table.",
}


## Draws the icon of node [param type] centred on [param c].
static func draw_node_icon(ci: CanvasItem, type: StringName, c: Vector2, s: float = 1.0, ink: Color = RunPalette.N2) -> void:
	match type:
		&"fight":
			_swords(ci, c, s, ink)
		&"elite":
			_helm(ci, c, s, ink)
		&"event":
			_scroll(ci, c, s, ink)
		&"merchant":
			_purse(ci, c, s, ink)
		&"hearth":
			_hearth(ci, c, s, ink)
		&"treasure":
			_chest(ci, c, s, ink)
		&"boss":
			_skull(ci, c, s, ink)
		&"final":
			_dice(ci, c, s, ink)
		&"start":
			_stairs(ci, c, s, ink)


static func _pts(c: Vector2, s: float, raw: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in raw:
		out.append(c + p * s)
	return out


static func _w(s: float, base: float = 2.0) -> float:
	return maxf(1.0, roundf(base * s))


static func _swords(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	for dir: int in [1, -1]:
		var tip := c + Vector2(6 * dir, -6) * s
		var pommel := c + Vector2(-6 * dir, 6) * s
		var d: Vector2 = (tip - pommel).normalized()
		var perp := Vector2(-d.y, d.x)
		var guard: Vector2 = pommel + d * 3.0 * s
		ci.draw_line(guard, tip, ink, _w(s, 3.0))
		ci.draw_line(guard + d * s, tip - d * s, RunPalette.N7, _w(s, 1.0))
		ci.draw_line(guard - perp * 3.0 * s, guard + perp * 3.0 * s, ink, _w(s))
		ci.draw_line(pommel, guard, RunPalette.W2, _w(s))
		ci.draw_circle(pommel, 1.3 * s, RunPalette.F3)


static func _helm(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	var dome := _pts(c, s, [Vector2(-5, 5), Vector2(-5, -1), Vector2(-3, -4), Vector2(0, -5), Vector2(3, -4), Vector2(5, -1), Vector2(5, 5), Vector2(2, 6), Vector2(-2, 6)])
	ci.draw_colored_polygon(dome, ink)
	ci.draw_line(c + Vector2(-3, 1) * s, c + Vector2(3, 1) * s, RunPalette.F5, _w(s, 1.0))
	ci.draw_line(c + Vector2(0, 1) * s, c + Vector2(0, 5) * s, RunPalette.F5, _w(s, 1.0))
	for dir: int in [1, -1]:
		var horn := _pts(c, s, [Vector2(4.5 * dir, -1), Vector2(7 * dir, -3), Vector2(8 * dir, -7), Vector2(6.5 * dir, -4), Vector2(4.5 * dir, -3)])
		ci.draw_colored_polygon(horn, RunPalette.N7)
		ci.draw_polyline(horn + PackedVector2Array([horn[0]]), ink, _w(s, 1.0))


static func _scroll(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	ci.draw_rect(Rect2(c + Vector2(-5, -6) * s, Vector2(10, 12) * s), RunPalette.N8)
	ci.draw_rect(Rect2(c + Vector2(-5, -6) * s, Vector2(10, 12) * s), ink, false, _w(s, 1.0))
	ci.draw_line(c + Vector2(-6, -6) * s, c + Vector2(6, -6) * s, ink, _w(s))
	ci.draw_line(c + Vector2(-6, 6) * s, c + Vector2(6, 6) * s, ink, _w(s))
	ci.draw_arc(c + Vector2(0, -1.5) * s, 2.2 * s, PI, TAU + PI * 0.5, 10, RunPalette.A2, _w(s, 1.5))
	ci.draw_line(c + Vector2(0, 0.7) * s, c + Vector2(0, 2) * s, RunPalette.A2, _w(s, 1.5))
	ci.draw_circle(c + Vector2(0, 4) * s, 0.9 * s, RunPalette.A2)


static func _purse(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	var bag := _pts(c, s, [Vector2(-3, -3), Vector2(3, -3), Vector2(6, 1), Vector2(5, 5), Vector2(2, 6.5), Vector2(-2, 6.5), Vector2(-5, 5), Vector2(-6, 1)])
	ci.draw_colored_polygon(bag, RunPalette.W3)
	ci.draw_polyline(bag + PackedVector2Array([bag[0]]), ink, _w(s, 1.0))
	ci.draw_colored_polygon(_pts(c, s, [Vector2(-3, -3), Vector2(-4, -6), Vector2(0, -4.5), Vector2(4, -6), Vector2(3, -3)]), RunPalette.W4)
	ci.draw_line(c + Vector2(-3.5, -3) * s, c + Vector2(3.5, -3) * s, ink, _w(s))
	ci.draw_circle(c + Vector2(0, 2) * s, 2.4 * s, RunPalette.F5)
	ci.draw_arc(c + Vector2(0, 2) * s, 2.4 * s, 0, TAU, 12, ink, _w(s, 1.0))


static func _hearth(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	var arch := _pts(c, s, [Vector2(-7, 7), Vector2(-7, -2), Vector2(-4, -6), Vector2(4, -6), Vector2(7, -2), Vector2(7, 7)])
	ci.draw_colored_polygon(arch, RunPalette.N5)
	ci.draw_colored_polygon(_pts(c, s, [Vector2(-4, 7), Vector2(-4, -1), Vector2(-2, -3.5), Vector2(2, -3.5), Vector2(4, -1), Vector2(4, 7)]), RunPalette.N1)
	ci.draw_colored_polygon(_pts(c, s, [Vector2(-3, 6), Vector2(-2.5, 2), Vector2(-1, 3), Vector2(0, -2), Vector2(1.2, 2.5), Vector2(2.6, 1), Vector2(3, 6)]), RunPalette.F4)
	ci.draw_colored_polygon(_pts(c, s, [Vector2(-1.5, 6), Vector2(-0.5, 3), Vector2(0.5, 1.5), Vector2(1.5, 6)]), RunPalette.F6)
	ci.draw_polyline(arch + PackedVector2Array([arch[0]]), ink, _w(s, 1.0))


static func _chest(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	ci.draw_rect(Rect2(c + Vector2(-7, -1) * s, Vector2(14, 7) * s), RunPalette.W3)
	var lid := _pts(c, s, [Vector2(-7, -1), Vector2(-6, -4.5), Vector2(-3, -6), Vector2(3, -6), Vector2(6, -4.5), Vector2(7, -1)])
	ci.draw_colored_polygon(lid, RunPalette.W2)
	ci.draw_polyline(lid, ink, _w(s, 1.0))
	ci.draw_rect(Rect2(c + Vector2(-7, -1) * s, Vector2(14, 7) * s), ink, false, _w(s, 1.0))
	ci.draw_line(c + Vector2(-7, -1) * s, c + Vector2(7, -1) * s, RunPalette.F5, _w(s))
	ci.draw_rect(Rect2(c + Vector2(-1.5, -2) * s, Vector2(3, 4) * s), RunPalette.F5)
	ci.draw_rect(Rect2(c + Vector2(-0.5, -0.5) * s, Vector2(1, 1.5) * s), ink)


static func _skull(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	for dir: int in [1, -1]:
		ci.draw_colored_polygon(_pts(c, s, [Vector2(4 * dir, -3), Vector2(8 * dir, -6), Vector2(9 * dir, -10), Vector2(6.5 * dir, -6.5), Vector2(4 * dir, -5)]), RunPalette.N7)
	ci.draw_circle(c + Vector2(0, -1) * s, 6 * s, RunPalette.N7)
	ci.draw_rect(Rect2(c + Vector2(-3.5, 3) * s, Vector2(7, 3.5) * s), RunPalette.N7)
	ci.draw_circle(c + Vector2(-1.5, -3.5) * s, 2.0 * s, RunPalette.N8)
	ci.draw_arc(c + Vector2(0, -1) * s, 6 * s, PI * 0.8, PI * 2.2, 16, RunPalette.N1, _w(s, 1.0))
	var bone_ink: Color = RunPalette.N1
	ci.draw_circle(c + Vector2(-2.3, -1) * s, 1.8 * s, bone_ink)
	ci.draw_circle(c + Vector2(2.3, -1) * s, 1.8 * s, bone_ink)
	ci.draw_circle(c + Vector2(-2.3, -1) * s, 0.8 * s, RunPalette.F3)
	ci.draw_circle(c + Vector2(2.3, -1) * s, 0.8 * s, RunPalette.F3)
	ci.draw_colored_polygon(_pts(c, s, [Vector2(0, 1), Vector2(-1, 3), Vector2(1, 3)]), bone_ink)
	for x: int in [-2, 0, 2]:
		ci.draw_line(c + Vector2(x, 4) * s, c + Vector2(x, 6.5) * s, bone_ink, _w(s, 1.0))


static func _dice(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	for i: int in 3:
		var o := Vector2(-6 + i * 6, 2 - i * 2) * s
		ci.draw_rect(Rect2(c + o - Vector2(2.6, 2.6) * s, Vector2(5.2, 5.2) * s), RunPalette.N8)
		ci.draw_rect(Rect2(c + o - Vector2(2.6, 2.6) * s, Vector2(5.2, 5.2) * s), ink, false, _w(s, 1.0))
		ci.draw_circle(c + o, 0.8 * s, RunPalette.F3)


static func _stairs(ci: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	for i: int in 4:
		ci.draw_rect(Rect2(c + Vector2(-7 + i * 3.5, 4 - i * 3) * s, Vector2(14 - i * 3.5, 3) * s), RunPalette.W4 if i % 2 == 0 else RunPalette.W3)
	ci.draw_polyline(_pts(c, s, [Vector2(-7, 7), Vector2(-7, 4), Vector2(-3.5, 4), Vector2(-3.5, 1), Vector2(0, 1), Vector2(0, -2), Vector2(3.5, -2), Vector2(3.5, -5), Vector2(7, -5), Vector2(7, 7), Vector2(-7, 7)]), ink, _w(s, 1.0))


## A stat icon (art bible 4.3: fist, feather, eye, tankard).
static func draw_stat_icon(ci: CanvasItem, stat_name: String, c: Vector2, s: float = 1.0) -> void:
	var col: Color = RunPalette.STAT_COLOURS.get(stat_name, RunPalette.N7)
	var ink := RunPalette.N1
	match stat_name:
		"might":
			ci.draw_rect(Rect2(c + Vector2(-5, -3) * s, Vector2(10, 8) * s), col)
			for i: int in 4:
				ci.draw_line(c + Vector2(-5 + i * 2.5, -3) * s, c + Vector2(-5 + i * 2.5, 1) * s, ink, _w(s, 1.0))
			ci.draw_rect(Rect2(c + Vector2(-7, -1) * s, Vector2(3, 5) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-5, -3) * s, Vector2(10, 8) * s), ink, false, _w(s, 1.0))
		"finesse":
			var f := _pts(c, s, [Vector2(5, -7), Vector2(1, -4), Vector2(-3, 1), Vector2(-5, 6), Vector2(-2, 3), Vector2(3, -1), Vector2(6, -6)])
			ci.draw_colored_polygon(f, col)
			ci.draw_line(c + Vector2(-6, 7) * s, c + Vector2(4, -4) * s, ink, _w(s, 1.0))
		"wits":
			ci.draw_colored_polygon(_pts(c, s, [Vector2(-7, 0), Vector2(-3, -4), Vector2(3, -4), Vector2(7, 0), Vector2(3, 4), Vector2(-3, 4)]), RunPalette.N8)
			ci.draw_circle(c, 3 * s, col)
			ci.draw_circle(c, 1.2 * s, ink)
			ci.draw_polyline(_pts(c, s, [Vector2(-7, 0), Vector2(-3, -4), Vector2(3, -4), Vector2(7, 0), Vector2(3, 4), Vector2(-3, 4), Vector2(-7, 0)]), ink, _w(s, 1.0))
		"charm":
			ci.draw_rect(Rect2(c + Vector2(-4, -4) * s, Vector2(8, 10) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-4, -6) * s, Vector2(8, 2.5) * s), RunPalette.N8)
			ci.draw_arc(c + Vector2(4, 1) * s, 2.5 * s, -PI * 0.5, PI * 0.5, 8, ink, _w(s, 1.5))
			ci.draw_rect(Rect2(c + Vector2(-4, -4) * s, Vector2(8, 10) * s), ink, false, _w(s, 1.0))


## A d20 outline (dice relic badge, Luck pips).
static func draw_d20(ci: CanvasItem, c: Vector2, r: float, fill: Color, ink: Color = RunPalette.N1) -> void:
	var pts := PackedVector2Array()
	for i: int in 6:
		pts.append(c + Vector2.from_angle(-PI * 0.5 + TAU * i / 6.0) * r)
	ci.draw_colored_polygon(pts, fill)
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), ink, 1.0)
	var tri := PackedVector2Array([c + Vector2(0, -r * 0.55), c + Vector2(r * 0.5, r * 0.35), c + Vector2(-r * 0.5, r * 0.35)])
	ci.draw_polyline(tri + PackedVector2Array([tri[0]]), ink, 1.0)


## A gold coin.
static func draw_coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, RunPalette.F5)
	ci.draw_circle(c + Vector2(-r * 0.25, -r * 0.25), r * 0.45, RunPalette.F6)
	ci.draw_arc(c, r, 0, TAU, 14, RunPalette.W2, 1.0)


## An Ember flame.
static func draw_ember(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -6), Vector2(3, -1), Vector2(3.5, 3), Vector2(0, 5.5), Vector2(-3.5, 3), Vector2(-3, -1), Vector2(-1, -2.5)]), RunPalette.F4)
	ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -1.5), Vector2(1.6, 2), Vector2(0, 4), Vector2(-1.6, 2)]), RunPalette.F6)


## A heart (HP).
static func draw_heart(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_circle(c + Vector2(-2, -1) * s, 2.4 * s, RunPalette.F3)
	ci.draw_circle(c + Vector2(2, -1) * s, 2.4 * s, RunPalette.F3)
	ci.draw_colored_polygon(_pts(c, s, [Vector2(-4.3, 0), Vector2(4.3, 0), Vector2(0, 4.5)]), RunPalette.F3)


## The glyph that represents a perk or relic, from its first effect.
static func glyph_for(effects: Array) -> String:
	for e: Variant in effects:
		if not (e is Dictionary):
			continue
		var key: String = str(e.get("key", e.get("action", "")))
		if key in ["max_hp", "max_hp_pct", "heal", "heal_pct", "survive"]:
			return "heart"
		if key in ["damage_pct", "melee_damage_pct", "heavy_damage_pct", "crit_damage_bonus", "deflect_damage_mult", "burst"]:
			return "blade"
		if key in ["dash_speed_pct", "dash_cooldown_s"]:
			return "feather"
		if key in ["max_mana", "spell_cost_pct", "spell_power"]:
			return "drop"
		if key in ["gold_pct", "gold_enemy_pct", "price_pct", "haggle_bonus", "gold"]:
			return "coin"
		if key in ["crit_range", "crit_range_vs_burning", "burn"]:
			return "star"
		if key in ["save_bonus", "save_advantage", "damage_reduction", "damage_taken_pct", "trap_telegraph_s", "save_disadvantage"]:
			return "shield"
		if key in ["xp_pct"]:
			return "book"
		if key in ["hearth_rest_pct", "hearth_rest_luck", "act_transition_heal_pct"]:
			return "flame"
		return "die"
	return "die"


## Draws a glyph from [method glyph_for] centred on [param c].
static func draw_glyph(ci: CanvasItem, glyph: String, c: Vector2, s: float = 1.0) -> void:
	match glyph:
		"heart":
			draw_heart(ci, c, s * 1.3)
		"blade":
			ci.draw_line(c + Vector2(-5, 6) * s, c + Vector2(6, -5) * s, RunPalette.N7, _w(s, 3.0))
			ci.draw_line(c + Vector2(-2, 3) * s, c + Vector2(6, -5) * s, RunPalette.N8, _w(s, 1.0))
			ci.draw_line(c + Vector2(-6, 1) * s, c + Vector2(-1, 6) * s, RunPalette.F5, _w(s, 2.0))
			ci.draw_line(c + Vector2(-7, 7) * s, c + Vector2(-4, 4) * s, RunPalette.W3, _w(s, 2.0))
		"feather":
			draw_stat_icon(ci, "finesse", c, s)
		"drop":
			ci.draw_circle(c + Vector2(0, 2) * s, 4.5 * s, RunPalette.C4)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(0, -7), Vector2(4.2, 0.5), Vector2(-4.2, 0.5)]), RunPalette.C4)
			ci.draw_circle(c + Vector2(-1.5, 1.5) * s, 1.3 * s, RunPalette.C5)
		"coin":
			draw_coin(ci, c, 6.0 * s)
		"star":
			var pts := PackedVector2Array()
			for i: int in 10:
				var rr: float = (7.0 if i % 2 == 0 else 3.0) * s
				pts.append(c + Vector2.from_angle(-PI * 0.5 + TAU * i / 10.0) * rr)
			ci.draw_colored_polygon(pts, RunPalette.F6)
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), RunPalette.F4, 1.0)
		"shield":
			var sh := _pts(c, s, [Vector2(-6, -6), Vector2(6, -6), Vector2(6, 0), Vector2(0, 7), Vector2(-6, 0)])
			ci.draw_colored_polygon(sh, RunPalette.C3)
			ci.draw_line(c + Vector2(0, -6) * s, c + Vector2(0, 7) * s, RunPalette.N7, _w(s, 1.0))
			ci.draw_polyline(sh + PackedVector2Array([sh[0]]), RunPalette.N1, 1.0)
		"book":
			ci.draw_rect(Rect2(c + Vector2(-6, -5) * s, Vector2(12, 10) * s), RunPalette.F2)
			ci.draw_rect(Rect2(c + Vector2(-5, -4) * s, Vector2(10, 8) * s), RunPalette.N8)
			ci.draw_line(c + Vector2(0, -4) * s, c + Vector2(0, 4) * s, RunPalette.F2, _w(s, 1.0))
		"flame":
			draw_ember(ci, c, s * 1.2)
		_:
			draw_d20(ci, c, 7.0 * s, RunPalette.N7)

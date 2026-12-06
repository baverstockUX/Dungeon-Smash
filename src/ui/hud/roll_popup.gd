class_name RollPopup
extends Control
## A floating roll word with a juicy entrance (hud-and-menus.md rule 4,
## art bible 4.3 and 7): crits pop in at [member pop_scale] with an 8-ray
## burst behind them in Gold, Spark and Candle; fumbles get a cracked die and
## Pewter text; save cards are a small oak card. The popup rises and fades,
## then frees itself.
## [codeblock]
## var p := RollPopup.new()
## layer.add_child(p)
## p.play(&"crit", "NAT 20! CRIT", screen_pos, 0.8)
## [/codeblock]

## &"crit", &"fumble", &"plain", &"save_ok", &"save_fail", &"level".
var style: StringName = &"plain"
## How far the popup rises over its life, in px.
var rise_px: int = 12
## Entrance scale (the pop).
var pop_scale: float = 2.0
## Entrance time in seconds.
var pop_s: float = 0.12
## When true, no burst flash is drawn (Reduce flashing).
var reduce_flashing: bool = false
## Colour-blind safe palette.
var safe_palette: bool = false
## Text size setting percent (100, 125, 150).
var text_scale_pct: int = 100

## Size of the little die beside fumble and save popups.
const DIE_SIZE: int = 20

var _label: Label
var _burst_t: float = 0.0
var _die: D20Glyph


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.theme_type_variation = &"LabelHud"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)


## Shows [param text] centred on [param at] (viewport px) in [param kind]
## style for [param life_s] seconds.
func play(kind: StringName, text: String, at: Vector2, life_s: float) -> void:
	style = kind
	_label.text = text
	var ls := LabelSettings.new()
	ls.font = UiThemeBuilder.numeric_font()
	ls.font_size = font_size_for(kind, text_scale_pct)
	# Text sits on its Ink outline (or the Soot save card): keep WCAG AA.
	ls.font_color = UiPalette.readable_on(_colour(), UiPalette.SOOT)
	ls.outline_size = UiThemeBuilder.WORLD_OUTLINE + 1
	ls.outline_color = UiPalette.INK
	ls.shadow_size = UiThemeBuilder.WORLD_OUTLINE + 1
	ls.shadow_color = Color(UiPalette.INK, 0.6)
	ls.shadow_offset = Vector2(0, 2)
	_label.label_settings = ls
	_label.reset_size()
	var lsize: Vector2 = _label.get_combined_minimum_size()
	size = lsize
	_label.position = Vector2.ZERO
	pivot_offset = (lsize / 2.0).floor()
	position = (at - lsize / 2.0).round()
	if kind == &"fumble":
		_die = D20Glyph.new()
		_die.die_size = DIE_SIZE
		_die.face = 1
		_die.look = &"fumble"
		_die.position = Vector2(-DIE_SIZE - 3, floorf((lsize.y - DIE_SIZE) / 2.0))
		add_child(_die)
	elif kind == &"save_ok" or kind == &"save_fail":
		_die = D20Glyph.new()
		_die.die_size = DIE_SIZE
		_die.face = 0
		_die.position = Vector2(-DIE_SIZE - 3, floorf((lsize.y - DIE_SIZE) / 2.0))
		add_child(_die)
	var t: Tween = create_tween()
	if kind == &"crit" or kind == &"level":
		scale = Vector2(pop_scale, pop_scale)
		t.tween_property(self, "scale", Vector2.ONE, pop_s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_burst_t = 1.0
	elif kind == &"fumble":
		scale = Vector2(1.0, 0.5)
		t.tween_property(self, "scale", Vector2.ONE, pop_s).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		scale = Vector2(0.6, 0.6)
		t.tween_property(self, "scale", Vector2.ONE, pop_s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var hold: float = maxf(life_s - pop_s, 0.05)
	t.set_parallel(true)
	t.tween_property(self, "position:y", position.y - rise_px, hold).set_delay(pop_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 0.0, hold * 0.4).set_delay(pop_s + hold * 0.6)
	t.chain().tween_callback(queue_free)


## Font size for popup [param kind] at text size [param pct]: crits are the
## biggest, level ups next, everything else a little over HUD size.
static func font_size_for(kind: StringName, pct: int = 100) -> int:
	match kind:
		&"crit":
			return UiThemeBuilder.role_size(&"heading", pct) + 6
		&"level":
			return UiThemeBuilder.role_size(&"heading", pct) + 2
	return UiThemeBuilder.role_size(&"hud", pct) + 2


func _process(delta: float) -> void:
	if _burst_t > 0.0:
		_burst_t = maxf(_burst_t - delta * 2.5, 0.0)
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = (size / 2.0).floor()
	if style == &"save_ok" or style == &"save_fail":
		var left: float = -DIE_SIZE - 5.0
		draw_rect(Rect2(left - 1.0, -2, size.x - left + 5.0, size.y + 4), UiPalette.INK)
		draw_rect(Rect2(left, -1, size.x - left + 3.0, size.y + 2), UiPalette.SOOT)
		draw_rect(Rect2(left, -1, size.x - left + 3.0, 1), UiPalette.HONEY)
	if (style == &"crit" or style == &"level") and _burst_t > 0.0:
		var r_out: float = 14.0 + 26.0 * (1.0 - _burst_t)
		var r_in: float = r_out * 0.45
		for i: int in 8:
			var a: float = TAU * i / 8.0 + PI / 8.0
			var dir := Vector2(cos(a), sin(a))
			var side := Vector2(-dir.y, dir.x) * 2.0
			var col: Color = UiPalette.SPARK if i % 2 == 0 else UiPalette.semantic(&"crit", safe_palette)
			col.a = _burst_t
			draw_colored_polygon(PackedVector2Array([
				(c + dir * r_in + side).round(), (c + dir * r_out).round(), (c + dir * r_in - side).round()]), col)
		if not reduce_flashing and _burst_t > 0.8:
			draw_circle(c, 6.0, Color(UiPalette.CANDLE, 0.8))


func _colour() -> Color:
	match style:
		&"crit":
			return UiPalette.semantic(&"crit_hi", safe_palette)
		&"level":
			return UiPalette.SPARK
		&"fumble":
			return UiPalette.semantic(&"fumble", safe_palette)
		&"save_ok":
			return UiPalette.semantic(&"success", safe_palette)
		&"save_fail":
			return UiPalette.semantic(&"failure", safe_palette)
	return UiPalette.CANDLE

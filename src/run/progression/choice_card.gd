class_name ChoiceCard
extends Button
## One card of the level-up and boss relic panels: a parchment card in a
## rarity frame (progression.md: Common pewter, Uncommon green-bronze, Rare
## gold) with a vector glyph, a name, the effect text and a footer (stacks
## "1 of 3", or the rarity). A Button, so keyboard, gamepad, mouse and touch
## all select and press it.


var rarity: String = "common"
var glyph: String = "die"
var stat_name: String = ""
var footer: String = ""
var dice_badge: bool = false

var _name_label: Label
var _body_label: Label
var _foot_label: Label


## Fills the card. [param card_size] in pixels.
func setup(title: String, body: String, card_size: Vector2) -> void:
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	flat = true
	focus_mode = Control.FOCUS_ALL
	accessibility_name = title
	var empty := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		add_theme_stylebox_override(st, empty)
	_name_label = _label(title, 12, RunPalette.N1, Rect2(8, 54, card_size.x - 16, 30))
	_body_label = _label(body, 9, RunPalette.N3, Rect2(9, 84, card_size.x - 18, card_size.y - 108))
	_foot_label = _label(footer, 8, RunPalette.W2, Rect2(6, card_size.y - 20, card_size.x - 12, 12))
	focus_entered.connect(_on_focus.bind(true))
	focus_exited.connect(_on_focus.bind(false))
	mouse_entered.connect(func() -> void:
		if not disabled:
			grab_focus())


func _label(text_value: String, font_size: int, col: Color, r: Rect2) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(r.size.x, 0)
	l.position = r.position
	l.size = r.size
	l.text = text_value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.size = r.size
	return l


## Updates the footer line.
func set_footer(text_value: String) -> void:
	footer = text_value
	if _foot_label != null:
		_foot_label.text = text_value


func _on_focus(on: bool) -> void:
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE * (1.06 if on else 1.0), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var frame: Color = RunPalette.RARITY_COLOURS.get(rarity, RunPalette.N6)
	if stat_name != "":
		frame = RunPalette.STAT_COLOURS.get(stat_name, RunPalette.N6)
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(RunPalette.N1, 0.55))
	if has_focus():
		draw_rect(r.grow(3), Color(RunPalette.F6, 0.9), false, 2.0)
	draw_rect(r, frame)
	draw_rect(r, RunPalette.N1, false, 1.0)
	var inner := r.grow(-4)
	draw_rect(inner, RunPalette.W6)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 46)), frame.darkened(0.45))
	draw_rect(Rect2(inner.position + Vector2(0, 45), Vector2(inner.size.x, 1)), RunPalette.N1)
	draw_rect(inner, RunPalette.N2, false, 1.0)
	# Corner rivets.
	for corner: Vector2 in [inner.position, inner.position + Vector2(inner.size.x, 0), inner.end, inner.position + Vector2(0, inner.size.y)]:
		draw_circle(corner, 2.0, frame.lightened(0.3))
	var c := Vector2(size.x * 0.5, 26)
	draw_circle(c, 16, RunPalette.N2)
	draw_arc(c, 16, 0, TAU, 28, frame.lightened(0.2), 2.0)
	if stat_name != "":
		MapIcons.draw_stat_icon(self, stat_name, c, 1.6)
	else:
		MapIcons.draw_glyph(self, glyph, c, 1.4)
	if dice_badge:
		MapIcons.draw_d20(self, Vector2(size.x - 16, 16), 6.0, RunPalette.N8)
	if rarity == "rare" or rarity == "boss":
		var shimmer: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		draw_rect(r.grow(1), Color(frame, 0.35 * shimmer), false, 1.0)
	if disabled:
		draw_rect(r, Color(RunPalette.N1, 0.55))


func _process(_delta: float) -> void:
	if rarity == "rare" or rarity == "boss":
		queue_redraw()

class_name TavernHud
extends CanvasLayer
## The tavern's light HUD (tavern-hub.md, UI): the Ember purse, the three
## things the cellar door waits for (background, Tale, Fortune), Tobin's
## caption of the last run, a bark line for doors and asides, and a walking
## hint on the first visit. Layer 10, under dialogue and panels.

const P = preload("res://src/meta/tavern/tavern_palette.gd")
const THEME_PATH: String = "res://assets/ui/theme.tres"

var _embers: Label
var _purse: PanelContainer
var _ember_icon: Control
var _checks: Array[Label] = []
var _caption_panel: PanelContainer
var _caption: Label
var _bark_panel: PanelContainer
var _bark: Label
var _hint: Label
var _bark_tween: Tween
var _caption_tween: Tween
var _shown_embers: float = -1.0
var _target_embers: int = 0
var _t: float = 0.0


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(THEME_PATH):
		root.theme = load(THEME_PATH) as Theme
	add_child(root)
	# Ember purse, top right.
	var purse := _panel(Color(P.N1, 0.7), P.W2)
	_purse = purse
	purse.position = Vector2(540, 6)
	purse.size = Vector2(94, 20)
	root.add_child(purse)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	purse.add_child(row)
	_ember_icon = Control.new()
	_ember_icon.custom_minimum_size = Vector2(10, 12)
	_ember_icon.draw.connect(_draw_ember)
	row.add_child(_ember_icon)
	_embers = _label("0", 12, P.H5)
	row.add_child(_embers)
	# Tonight's checklist, top left.
	var list := _panel(Color(P.N1, 0.6), P.W2)
	list.position = Vector2(6, 6)
	root.add_child(list)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	list.add_child(col)
	col.add_child(_label("Before the cellar", 10, P.W5))
	for t: String in ["Background (Mara)", "Tonight's Tale (Tobin)", "Fortune Roll (Ysolde)"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		col.add_child(line)
		var box := Control.new()
		box.custom_minimum_size = Vector2(8, 12)
		box.set_meta(&"done", false)
		box.draw.connect(_draw_box.bind(box))
		line.add_child(box)
		var l := _label(t, 10, P.N7)
		l.set_meta(&"box", box)
		line.add_child(l)
		_checks.append(l)
	# Tobin's caption, top centre.
	_caption_panel = _panel(Color(P.N1, 0.78), P.W3)
	_caption_panel.position = Vector2(150, 8)
	_caption_panel.size = Vector2(340, 10)
	_caption_panel.modulate.a = 0.0
	root.add_child(_caption_panel)
	_caption = _label("", 10, P.W6)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.custom_minimum_size = Vector2(330, 0)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_panel.add_child(_caption)
	# Bark line, bottom centre.
	_bark_panel = _panel(Color(P.N1, 0.8), P.N4)
	_bark_panel.modulate.a = 0.0
	root.add_child(_bark_panel)
	_bark = _label("", 10, P.N8)
	_bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark.custom_minimum_size = Vector2(380, 0)
	_bark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bark_panel.add_child(_bark)
	_hint = _label("", 10, P.N6)
	_hint.position = Vector2(8, 340)
	_hint.modulate.a = 0.0
	root.add_child(_hint)


func _process(delta: float) -> void:
	_t += delta
	_ember_icon.queue_redraw()
	if _shown_embers < 0.0:
		return
	if absf(_shown_embers - float(_target_embers)) > 0.5:
		_shown_embers = move_toward(_shown_embers, float(_target_embers), maxf(20.0, absf(float(_target_embers) - _shown_embers) * 4.0) * delta)
		_embers.text = TavernPanel._thousands(roundi(_shown_embers))


## Sets the Ember total; changes count up or down.
func set_embers(total: int) -> void:
	_target_embers = total
	if _shown_embers < 0.0:
		_shown_embers = float(total)
		_embers.text = TavernPanel._thousands(total)


## Ticks the checklist: background, Tale and Fortune done.
func set_checks(done: Array[bool]) -> void:
	for i: int in mini(done.size(), _checks.size()):
		var l: Label = _checks[i]
		var box: Control = l.get_meta(&"box")
		box.set_meta(&"done", done[i])
		box.queue_redraw()
		l.add_theme_color_override("font_color", P.L3 if done[i] else P.N7)


## Shows Tobin's caption for [param seconds].
func show_caption(text: String, seconds: float) -> void:
	_caption.text = text
	_caption_panel.reset_size()
	_caption_panel.position.x = roundf((640.0 - _caption_panel.size.x) / 2.0)
	if _caption_tween != null:
		_caption_tween.kill()
	_caption_tween = create_tween()
	_caption_tween.tween_property(_caption_panel, "modulate:a", 1.0, 0.6)
	_caption_tween.tween_interval(seconds)
	_caption_tween.tween_property(_caption_panel, "modulate:a", 0.0, 0.8)


## Shows a short aside at the bottom for [param seconds].
func bark(text: String, seconds: float = 3.5) -> void:
	_bark.text = text
	_bark_panel.reset_size()
	_bark_panel.position = Vector2(roundf((640.0 - _bark_panel.size.x) / 2.0), 300.0 - _bark_panel.size.y)
	if _bark_tween != null:
		_bark_tween.kill()
	_bark_tween = create_tween()
	_bark_tween.tween_property(_bark_panel, "modulate:a", 1.0, 0.15)
	_bark_tween.tween_interval(seconds)
	_bark_tween.tween_property(_bark_panel, "modulate:a", 0.0, 0.4)


## Shows the walking hint for [param seconds].
func hint(text: String, seconds: float) -> void:
	_hint.text = text
	var tw := create_tween()
	tw.tween_property(_hint, "modulate:a", 1.0, 0.5)
	tw.tween_interval(seconds)
	tw.tween_property(_hint, "modulate:a", 0.0, 0.8)


## Hides everything but the purse (dialogue, the ending of a visit).
func set_quiet(quiet: bool) -> void:
	for n: CanvasItem in [_checks[0].get_parent().get_parent().get_parent() as CanvasItem, _hint, _caption_panel, _purse]:
		n.visible = not quiet


func _draw_box(box: Control) -> void:
	var r := Rect2(0, 3, 7, 7)
	box.draw_rect(r, P.N1)
	box.draw_rect(r, P.W4, false, 1.0)
	if bool(box.get_meta(&"done")):
		box.draw_polyline(PackedVector2Array([Vector2(1, 6), Vector2(3, 8), Vector2(8, 1)]), P.L3, 2.0)


func _draw_ember() -> void:
	var f: float = 0.5 + 0.5 * sin(_t * 5.0)
	var c := Vector2(5, 7)
	_ember_icon.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(2, 4), c + Vector2(-2, 4), c + Vector2(-4, 0)]), P.H4)
	_ember_icon.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3 + f), c + Vector2(2, 1), c + Vector2(0, 3), c + Vector2(-2, 1)]), P.H6)


static func _label(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _panel(bg: Color, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.content_margin_left = 5
	s.content_margin_right = 5
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

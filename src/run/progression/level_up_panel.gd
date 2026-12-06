class_name LevelUpPanel
extends CanvasLayer
## The choice overlay shown on the map (progression.md R5 and UI
## Requirements; weapons-and-relics.md boss relics): a Training card row
## (levels 3, 6, 9), a perk shortlist of three cards (or "Seasoned"), or the
## boss relic offer with a Skip-for-gold card. One choice at a time; the
## composition root resolves it through RunFlow and reopens the panel for
## the next one.
##
## Usage:
## [codeblock]
## panel.chosen.connect(_on_choice)
## panel.open(RunState.flow.pending_choice(), GameData.db, RunState.data)
## [/codeblock]

## The player picked [param id] for a choice of [param kind]
## ("training": a stat, "perk": a perk id or "" for Seasoned,
## "boss_relic": a relic id or "" to skip).
signal chosen(kind: String, id: String)

const CARD := Vector2(124, 172)
const STAT_CARD := Vector2(104, 150)
const GAP: float = 12.0

var _root: Control
var _veil: ColorRect
var _title: Label
var _subtitle: Label
var _row: Control
var _kind: String = ""
var _busy: bool = false
var _closer: ModalCloser


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_veil = ColorRect.new()
	_veil.color = Color(RunPalette.N1, 0.78)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_veil)
	var ribbon := _Ribbon.new()
	ribbon.position = Vector2(170, 14)
	ribbon.size = Vector2(300, 44)
	_root.add_child(ribbon)
	_title = _make_label(20, RunPalette.F6, Rect2(170, 14, 300, 26))
	_subtitle = _make_label(10, RunPalette.N8, Rect2(120, 58, 400, 16))
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_row)
	# A choice that must be made: no close button; cancel, back or a tap
	# beside the cards pulses the cards instead.
	_closer = ModalCloser.attach(_root, _row, Callable(), CloseRules.new(false, CloseRules.Outside.NUDGE))
	visible = false


func _make_label(font_size: int, col: Color, r: Rect2) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", RunPalette.N1)
	l.add_theme_constant_override(&"outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l


## True while a choice is shown.
func is_open() -> bool:
	return visible


## Shows [param choice] (a [method RunFlow.pending_choice] dictionary).
## [param db] resolves names and effects; [param run] supplies stacks and stats.
func open(choice: Dictionary, db: GameDb, run: RunData) -> void:
	for c: Node in _row.get_children():
		c.queue_free()
	_kind = str(choice.get("kind", ""))
	_busy = false
	var cards: Array[ChoiceCard] = []
	match _kind:
		"training":
			_title.text = "LEVEL %d" % int(choice.get("level", 0))
			_subtitle.text = "Training: +1 to one stat (cap +5)"
			var avail: Array = choice.get("available", [])
			for s: Variant in choice.get("options", []):
				var stat_id: String = str(s)
				var c := _card(stat_id.capitalize(), "+1 %s\nNow %+d" % [stat_id.capitalize(), int(run.stat_mods.get(stat_id, 0))], STAT_CARD, stat_id)
				c.stat_name = stat_id
				c.set_footer("CAPPED" if not avail.has(stat_id) else "TRAINING")
				c.disabled = not avail.has(stat_id)
				cards.append(c)
		"perk":
			_title.text = "LEVEL %d" % int(choice.get("level", 0))
			var options: Array = choice.get("options", [])
			if options.is_empty():
				_subtitle.text = "No perk is left to learn"
				var c := _card("Seasoned", "+%d max HP" % db.balance_int("progression", "seasoned_max_hp", 10), CARD, "")
				c.glyph = "heart"
				c.set_footer("SEASONED")
				cards.append(c)
			else:
				_subtitle.text = "Choose a perk"
				var counts: Dictionary = ModifierStack.perk_counts(run)
				for id: Variant in options:
					var p: Dictionary = db.perk(str(id))
					var c := _card(str(p.get("name", id)), str(p.get("description", "")), CARD, str(id))
					c.rarity = db.balance_string("progression", "perk_rarity." + str(id), "common")
					c.glyph = MapIcons.glyph_for(p.get("effects", []))
					c.set_footer("%s  %d of %d" % [c.rarity.to_upper(), int(counts.get(str(id), 0)) + 1, int(p.get("max_stacks", 1))])
					cards.append(c)
		"boss_relic":
			_title.text = "SPOILS"
			_subtitle.text = "Take one boss relic for the road, or skip it for gold"
			for id: Variant in choice.get("options", []):
				var r: Dictionary = db.relic(str(id))
				var c := _card(str(r.get("name", id)), str(r.get("description", "")), CARD, str(id))
				c.rarity = "boss"
				c.glyph = MapIcons.glyph_for(r.get("effects", []))
				c.dice_badge = (r.get("tags", []) as Array).has("dice")
				c.set_footer("BOSS RELIC")
				cards.append(c)
			var skip := _card("Skip", "Take %d gold instead" % int(choice.get("skip_gold", 0)), CARD, "")
			skip.glyph = "coin"
			skip.set_footer("GOLD")
			cards.append(skip)
	_layout(cards)
	var hits: Array[Control] = []
	var live: Array[Control] = []
	for c: ChoiceCard in cards:
		hits.append(c)
		if not c.disabled:
			live.append(c)
	_closer.hit_controls = hits
	_closer.nudge_targets = live
	visible = true
	_veil.modulate.a = 0.0
	create_tween().tween_property(_veil, "modulate:a", 1.0, 0.15)
	for c: ChoiceCard in cards:
		if not c.disabled:
			c.grab_focus.call_deferred()
			break


func _card(title: String, body: String, card_size: Vector2, id: String) -> ChoiceCard:
	var c := ChoiceCard.new()
	_row.add_child(c)
	c.setup(title, body, card_size)
	c.pressed.connect(_on_pressed.bind(id))
	return c


func _layout(cards: Array[ChoiceCard]) -> void:
	if cards.is_empty():
		return
	var w: float = cards[0].size.x
	var total: float = w * cards.size() + GAP * (cards.size() - 1)
	var x0: float = roundf(320.0 - total * 0.5)
	for i: int in cards.size():
		var c: ChoiceCard = cards[i]
		var target := Vector2(x0 + i * (w + GAP), roundf(84.0 + (CARD.y - c.size.y) * 0.5))
		c.position = target + Vector2(0, 40)
		c.modulate.a = 0.0
		var t := c.create_tween().set_parallel(true)
		t.tween_property(c, "position", target, 0.22).set_delay(0.04 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "modulate:a", 1.0, 0.15).set_delay(0.04 * i)
		var prev: ChoiceCard = cards[(i - 1 + cards.size()) % cards.size()]
		var next: ChoiceCard = cards[(i + 1) % cards.size()]
		c.focus_neighbor_left = c.get_path_to(prev)
		c.focus_neighbor_right = c.get_path_to(next)
		c.focus_neighbor_top = c.get_path_to(c)
		c.focus_neighbor_bottom = c.get_path_to(c)
		c.focus_previous = c.get_path_to(prev)
		c.focus_next = c.get_path_to(next)


func _on_pressed(id: String) -> void:
	if _busy:
		return
	_busy = true
	var kind: String = _kind
	var t := create_tween()
	t.tween_property(_veil, "modulate:a", 0.0, 0.12)
	t.tween_callback(func() -> void:
		visible = false
		chosen.emit(kind, id))


## The banner behind the panel title.
class _Ribbon:
	extends Control

	func _draw() -> void:
		var r := Rect2(Vector2(20, 0), Vector2(size.x - 40, 28))
		for dir: int in [-1, 1]:
			var ex: float = r.position.x if dir < 0 else r.end.x
			var tail := PackedVector2Array([Vector2(ex, 6), Vector2(ex + dir * 24, 6), Vector2(ex + dir * 16, 20), Vector2(ex + dir * 24, 34), Vector2(ex, 34)])
			draw_colored_polygon(tail, RunPalette.F1)
		draw_rect(r, RunPalette.F2)
		draw_rect(Rect2(r.position + Vector2(0, 24), Vector2(r.size.x, 4)), RunPalette.F1)
		draw_line(r.position + Vector2(4, 3), Vector2(r.end.x - 4, r.position.y + 3), RunPalette.F3, 1.0)
		draw_rect(r, RunPalette.N1, false, 1.0)

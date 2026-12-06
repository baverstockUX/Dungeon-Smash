class_name EventRollPanel
extends CanvasLayer
## Built-in fallback for the roll panel contract (RollPanel in src/ui/roll_panel/),
## used only while that scene does not exist. Same interface:
## [method present] and [signal closed]. Presentation follows d20-resolution.md
## R10: the die tumbles, lands with a squash, modifier lines slide in one by one,
## then the total against the DC and a SUCCESS or FAILURE banner; on a failure
## with Luck held it offers "Spend Luck (n left)" and "Accept". Any input after
## 0.3 s skips to the final state.

## Emitted once with the result that stands.
signal closed(final: RollResult)

## Tumble time, line interval and skip guard (seconds); the composition root
## may set them from balance before [method present].
var tumble_s: float = 0.6
var line_s: float = 0.15
var skip_after_s: float = 0.3

var _result: RollResult
var _luck: int = 0
var _reroll: Callable
var _dice: Array[RollDieFace] = []
var _lines: VBoxContainer
var _banner: Label
var _total: Label
var _buttons: HBoxContainer
var _box: PanelContainer
var _elapsed: float = 0.0
var _animating: bool = false
var _tween: Tween


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


## Shows [param result]; [param reroll] returns a new RollResult when Luck is spent.
func present(result: RollResult, luck_available: int, reroll: Callable = Callable()) -> void:
	_result = result
	_luck = luck_available
	_reroll = reroll
	if _box == null:
		_build()
	_play()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(NodeUiKit.INK, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_box = NodeUiKit.panel(NodeUiKit.frame_box(NodeUiKit.SOOT, NodeUiKit.OAK))
	_box.custom_minimum_size = Vector2(320, 0)
	center.add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	_box.add_child(col)
	var title: Label = NodeUiKit.label(_title_text(), NodeUiKit.STRAW, &"body")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.name = "Title"
	col.add_child(title)
	var dice_row := HBoxContainer.new()
	dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dice_row.add_theme_constant_override(&"separation", 12)
	dice_row.name = "Dice"
	col.add_child(dice_row)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override(&"separation", 0)
	col.add_child(_lines)
	_total = NodeUiKit.label("", NodeUiKit.CANDLE, &"body")
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_total)
	_banner = NodeUiKit.label("", NodeUiKit.CANDLE, &"heading", true)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override(&"separation", 8)
	col.add_child(_buttons)


func _title_text() -> String:
	if _result == null:
		return ""
	var kind: String = "Save" if _result.kind == &"save" else "Check"
	return "%s %s  ·  DC %d" % [String(_result.stat).capitalize(), kind, _result.dc]


func _play() -> void:
	(_box.find_child("Title", true, false) as Label).text = _title_text()
	var dice_row: HBoxContainer = _box.find_child("Dice", true, false)
	for d: RollDieFace in _dice:
		d.queue_free()
	_dice.clear()
	for i: int in maxi(1, _result.dice.size()):
		var face := RollDieFace.new()
		dice_row.add_child(face)
		_dice.append(face)
	for c: Node in _lines.get_children():
		c.queue_free()
	for c: Node in _buttons.get_children():
		c.queue_free()
	_total.text = ""
	_banner.text = ""
	_elapsed = 0.0
	_animating = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var steps: int = maxi(1, roundi(tumble_s / 0.05))
	var cosmetic: RandomNumberGenerator = Rng.streams.cosmetic() if Rng.streams != null else RandomNumberGenerator.new()
	for s: int in steps:
		_tween.tween_callback(func() -> void:
			for d: RollDieFace in _dice:
				d.value = cosmetic.randi_range(1, 20)
				d.rotation = 0.0
			AudioDirector.play_sfx(&"dice_tumble")).set_delay(0.05)
	_tween.tween_callback(_land)
	for p: Dictionary in _result.modifier_parts:
		if int(p.get("value", 0)) == 0 and _result.modifier_parts.find(p) > 0:
			continue
		_tween.tween_callback(_add_line.bind(p)).set_delay(line_s)
	_tween.tween_callback(_finish).set_delay(line_s)


func _land() -> void:
	for i: int in _dice.size():
		var face: int = _result.dice[i] if i < _result.dice.size() else _result.natural
		_dice[i].value = face
		_dice[i].final_face = true
		_dice[i].dropped = _result.dice.size() > 1 and face != _result.natural and i != _result.dice.find(_result.natural)
		_dice[i].squash = 0.85
		var t := create_tween()
		t.tween_property(_dice[i], "squash", 1.0, 0.1)
	AudioDirector.play_sfx(&"dice_land")


func _add_line(p: Dictionary) -> void:
	var v: int = int(p.get("value", 0))
	var l: Label = NodeUiKit.label("%+d  %s" % [v, str(p.get("label", ""))], NodeUiKit.LICHEN if v > 0 else (NodeUiKit.EMBER_RED if v < 0 else NodeUiKit.BONE), &"body")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	_lines.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.1)


func _finish() -> void:
	_animating = false
	if _tween != null:
		_tween.kill()
	_land_instant()
	_total.text = "%d + %d = %d   vs   DC %d" % [_result.natural, _result.modifier, _result.total(), _result.dc]
	var nat: String = ""
	if _result.natural == 20:
		nat = "NATURAL 20!  "
	elif _result.natural == 1:
		nat = "NATURAL 1  "
	_banner.text = nat + ("SUCCESS" if _result.success else "FAILURE")
	_banner.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.SPARK if _result.natural == 20 else (NodeUiKit.LICHEN if _result.success else NodeUiKit.EMBER_RED)))
	AudioDirector.play_sfx(&"check_success" if _result.success else &"check_failure")
	if not _result.success and _luck > 0 and _reroll.is_valid():
		_add_button("Spend Luck (%d left)" % _luck, _on_spend)
		_add_button("Accept", _on_accept)
	else:
		_add_button("Continue", _on_accept)
	(_buttons.get_child(0) as Button).grab_focus.call_deferred()


func _land_instant() -> void:
	for i: int in _dice.size():
		_dice[i].squash = 1.0
	if _lines.get_child_count() == 0:
		for p: Dictionary in _result.modifier_parts:
			if int(p.get("value", 0)) != 0 or _result.modifier_parts.find(p) == 0:
				_add_line(p)
	for l: Node in _lines.get_children():
		(l as Label).modulate.a = 1.0


func _add_button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(96, 22)
	b.pressed.connect(cb)
	_buttons.add_child(b)


func _on_spend() -> void:
	_luck -= 1
	var next: Variant = _reroll.call()
	if next is RollResult:
		_result = next
	_play()


func _on_accept() -> void:
	closed.emit(_result)
	hide()


func _process(delta: float) -> void:
	_elapsed += delta


func _unhandled_input(event: InputEvent) -> void:
	if _animating and _elapsed >= skip_after_s and event.is_pressed() and not event.is_echo():
		_land()
		_finish()
		get_viewport().set_input_as_handled()

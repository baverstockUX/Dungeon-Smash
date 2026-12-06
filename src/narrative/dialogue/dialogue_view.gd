class_name DialogueView
extends CanvasLayer
## The tavern dialogue box (hud-and-menus.md item 13; dialogue-and-story.md
## States and Transitions): letterbox bars, a 96 px portrait at native size,
## a name plate, typewriter text, a bobbing "more" chevron and a choice list.
##
## The view never picks lines; the composition root feeds it presented lines
## from [DialogueRunner] and listens to its signals. Accept (ui_accept,
## interact, a click or a tap anywhere on screen) completes a typing line,
## then advances. Cancel, or the corner close button, closes at any time.
## Never auto-advances. On a touch
## device every choice row is at least the 44 CSS px finger minimum tall.
##
## Usage:
## [codeblock]
## var box: DialogueView = preload("res://src/narrative/dialogue/dialogue_box.tscn").instantiate()
## add_child(box)
## box.advanced.connect(_on_advanced)
## box.open()
## box.show_line(runner.start("mara"), 40.0)
## [/codeblock]

## The player asked for the next line (the current one is fully shown).
signal advanced
## The current line finished typing (or was skipped): mark it seen.
signal line_completed
## The player pressed Cancel.
signal cancelled
## A choice was picked.
signal choice_made(index: int)
## Emitted every few revealed characters, for the speaker's voice blip.
signal blip(speaker: String)

const P = preload("res://src/meta/tavern/tavern_palette.gd")
const THEME_PATH: String = "res://assets/ui/theme.tres"
const BOX_RECT := Rect2(16, 246, 608, 106)
const PORTRAIT_POS := Vector2(21, 251)
const TEXT_X: float = 124.0
const BAR_PX: float = 16.0

var chars_per_second: float = 40.0
var blip_every: int = 3
var slide_s: float = 0.25
## Smallest choice row height in viewport px; 0 sizes rows for the device
## (the finger minimum on touch, compact otherwise).
var choice_min_height_px: float = 0.0

var _bars: Array[ColorRect] = []
var _catcher: Control
var _box: PanelContainer
var _portrait: TextureRect
var _name: Label
var _text: RichTextLabel
var _chevron: Label
var _choices_panel: PanelContainer
var _choices: VBoxContainer
var _speaker: String = ""
var _reveal: float = 0.0
var _total: int = 0
var _typing: bool = false
var _open: bool = false
var _choosing: bool = false
var _t: float = 0.0
var _last_blip: int = 0


func _ready() -> void:
	layer = 20
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var themed: bool = ResourceLoader.exists(THEME_PATH)
	if themed:
		root.theme = load(THEME_PATH) as Theme
	add_child(root)
	for i: int in 2:
		var bar := ColorRect.new()
		bar.color = P.N1
		bar.size = Vector2(640, BAR_PX)
		bar.position = Vector2(0, -BAR_PX if i == 0 else 360.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
		_bars.append(bar)
	# Behind the box, over the whole screen: a tap anywhere advances.
	_catcher = Control.new()
	_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.visible = false
	_catcher.gui_input.connect(_on_box_input)
	root.add_child(_catcher)
	_box = PanelContainer.new()
	_box.theme_type_variation = &"PanelOak"
	_box.position = BOX_RECT.position
	_box.size = BOX_RECT.size
	if not themed:
		_box.add_theme_stylebox_override("panel", _fallback_style())
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.gui_input.connect(_on_box_input)
	root.add_child(_box)
	_portrait = TextureRect.new()
	_portrait.position = PORTRAIT_POS
	_portrait.size = Vector2(96, 96)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_portrait)
	var plate := ColorRect.new()
	plate.color = P.W2
	plate.position = Vector2(TEXT_X - 4, BOX_RECT.position.y + 5)
	plate.size = Vector2(150, 19)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate)
	_name = Label.new()
	_name.position = Vector2(TEXT_X, BOX_RECT.position.y + 5)
	_name.size = Vector2(142, 19)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.clip_text = true
	_name.theme_type_variation = &"LabelBody"
	_name.add_theme_color_override("font_color", UiPalette.readable_on(P.H5, P.W2))
	_name.add_theme_font_size_override("font_size", UiThemeBuilder.live_role_size(&"body"))
	root.add_child(_name)
	_text = RichTextLabel.new()
	_text.position = Vector2(TEXT_X, BOX_RECT.position.y + 26)
	_text.size = Vector2(BOX_RECT.end.x - TEXT_X - 18, 72)
	_text.bbcode_enabled = false
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_color_override("default_color", UiPalette.CANDLE)
	_text.add_theme_font_size_override("normal_font_size", UiThemeBuilder.live_role_size(&"body"))
	_text.add_theme_constant_override("line_separation", UiThemeBuilder.LINE_SPACING)
	root.add_child(_text)
	_chevron = Label.new()
	_chevron.text = "v"
	_chevron.position = Vector2(BOX_RECT.end.x - 18, BOX_RECT.end.y - 20)
	_chevron.add_theme_color_override("font_color", P.F5)
	_chevron.add_theme_font_size_override("font_size", UiThemeBuilder.live_role_size(&"body"))
	root.add_child(_chevron)
	_choices_panel = PanelContainer.new()
	_choices_panel.theme_type_variation = &"PanelOak"
	if not themed:
		_choices_panel.add_theme_stylebox_override("panel", _fallback_style())
	_choices_panel.visible = false
	root.add_child(_choices_panel)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 2)
	_choices_panel.add_child(_choices)
	# The shared corner close button (a phone has no Esc): it ends the
	# conversation as cancel does. Taps outside the box still advance, and
	# cancel stays handled below, so the closer only adds the button.
	var rules := CloseRules.new(true, CloseRules.Outside.PASS)
	var closer: ModalCloser = ModalCloser.attach(root, _box, func() -> void:
		if _open:
			cancelled.emit(), rules)
	closer.handle_cancel = false
	_set_box_visible(false)


## True while the box is on screen.
func is_open() -> bool:
	return _open


## True while a line is still typing.
func is_typing() -> bool:
	return _typing


## True while choices are shown.
func is_choosing() -> bool:
	return _choosing


## Slides the letterbox bars in and shows the box.
func open() -> void:
	if _open:
		return
	_open = true
	_set_box_visible(true)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bars[0], "position:y", 0.0, slide_s)
	tw.tween_property(_bars[1], "position:y", 360.0 - BAR_PX, slide_s)


## Hides the box and slides the bars out.
func close() -> void:
	if not _open:
		return
	_open = false
	_typing = false
	_clear_choices()
	_set_box_visible(false)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_bars[0], "position:y", -BAR_PX, slide_s)
	tw.tween_property(_bars[1], "position:y", 360.0, slide_s)


## Shows a presented line from [DialogueRunner] and starts typing it.
func show_line(line: Dictionary) -> void:
	open()
	_clear_choices()
	_speaker = str(line.get("speaker", ""))
	_name.text = str(line.get("name", ""))
	var portrait_path: String = str(line.get("portrait", ""))
	_portrait.texture = load(portrait_path) as Texture2D if not portrait_path.is_empty() and ResourceLoader.exists(portrait_path) else null
	_text.text = str(line.get("text", ""))
	_total = _text.get_total_character_count()
	_reveal = 0.0
	_last_blip = 0
	_text.visible_characters = 0
	_typing = true
	_chevron.visible = false


## Shows [param labels] as choices above the box; the first takes focus.
func show_choices(labels: Array) -> void:
	open()
	_clear_choices()
	_choosing = true
	_catcher.visible = false
	_chevron.visible = false
	var row_h: float = choice_row_height()
	var touch: bool = row_h > 16.0
	var width: float = 260.0 if touch else 220.0
	_choices.add_theme_constant_override("separation", 4 if touch else 2)
	for i: int in labels.size():
		var b := Button.new()
		b.text = str(labels[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(width - 20.0, row_h)
		b.add_theme_font_size_override("font_size", UiThemeBuilder.live_role_size(&"body"))
		b.pressed.connect(_on_choice.bind(i))
		_choices.add_child(b)
	_choices_panel.reset_size()
	var need: Vector2 = _choices_panel.get_combined_minimum_size()
	var h: float = need.y
	# A long choice widens the list leftwards rather than running off screen.
	width = clampf(need.x, width, BOX_RECT.size.x)
	_choices_panel.position = Vector2(BOX_RECT.end.x - width, maxf(BAR_PX + 2.0, BOX_RECT.position.y - h - 4))
	_choices_panel.size = Vector2(width, h)
	_choices_panel.visible = true
	if _choices.get_child_count() > 0:
		(_choices.get_child(0) as Button).grab_focus()


## Choice row height in viewport px: [member choice_min_height_px] when set,
## else the 44 CSS px finger minimum on a touch device, else 16.
func choice_row_height() -> float:
	if choice_min_height_px > 0.0:
		return choice_min_height_px
	var svc: InputService = SceneRouter.input_service
	var touch: bool = (svc != null and svc.scheme == InputService.SCHEME_TOUCH) or DisplayServer.is_touchscreen_available()
	if not touch:
		return 16.0
	return maxf(16.0, ceilf(TapTargeting.min_target_px(TapTargeting.MIN_TARGET_CSS, TapTargeting.live_css_scale())))


## The choice buttons, in order (for tests and accessibility).
func choice_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for c: Node in _choices.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append(c as Button)
	return out


## Reveals the whole line now (skip).
func complete_line() -> void:
	if not _typing:
		return
	_typing = false
	_text.visible_characters = -1
	_chevron.visible = true
	line_completed.emit()


func _process(delta: float) -> void:
	_t += delta
	if _chevron.visible:
		_chevron.position.y = BOX_RECT.end.y - 20 + roundf(sin(_t * 6.0) * 1.5)
	if not _typing:
		return
	_reveal += delta * chars_per_second
	var shown: int = mini(int(_reveal), _total)
	_text.visible_characters = shown
	if shown - _last_blip >= blip_every:
		_last_blip = shown
		blip.emit(_speaker)
	if shown >= _total:
		complete_line()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or _choosing:
		if _open and _choosing and event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			cancelled.emit()
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancelled.emit()
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump"):
		get_viewport().set_input_as_handled()
		_accept()


func _on_box_input(event: InputEvent) -> void:
	# A finger arrives twice (the touch and the mouse press the engine
	# emulates from it); TapTargeting counts it once.
	if TapTargeting.is_tap_press(event) and _open and not _choosing:
		get_viewport().set_input_as_handled()
		_accept()


func _accept() -> void:
	if _typing:
		complete_line()
	else:
		advanced.emit()


func _on_choice(index: int) -> void:
	# One pick per choice list: a finger can reach a button twice in one
	# frame (the touch and the mouse press emulated from it).
	if not _choosing:
		return
	_clear_choices()
	choice_made.emit(index)


func _clear_choices() -> void:
	_choosing = false
	_catcher.visible = _open
	for c: Node in _choices.get_children():
		c.queue_free()
	_choices_panel.visible = false


func _set_box_visible(v: bool) -> void:
	_catcher.visible = v and not _choosing
	for n: CanvasItem in [_box, _portrait, _name, _text]:
		n.visible = v
	_chevron.visible = false
	for c: Node in _box.get_parent().get_children():
		if c is ColorRect and not _bars.has(c):
			(c as ColorRect).visible = v


static func _fallback_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = P.N2
	s.border_color = P.W2
	s.set_border_width_all(2)
	s.set_corner_radius_all(0)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

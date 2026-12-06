class_name TavernPanel
extends Control
## Base for the tavern's service panels (forge, Fortune Roll, Ledger,
## background, Pip): a dimmed backdrop, an oak or parchment frame that swings
## in like a hanging sign (art bible 7, UI motion), a title and a footer hint.
## A shared [ModalCloser] closes it: the corner close button, a tap outside
## the frame, cancel (Esc, gamepad B) and the phone's back gesture. A panel
## mid-action sets [code]close_rules.busy[/code] (the close button greys out);
## a panel that must be answered sets [code]close_rules.closable[/code] false.
## Subclasses fill [member body] in [method _build].
##
## Usage:
## [codeblock]
## var panel := ForgePanel.new()
## overlay.add_child(panel)
## panel.closed.connect(_on_panel_closed)
## panel.popup()
## [/codeblock]

## The panel was dismissed.
signal closed

const P = preload("res://src/meta/tavern/tavern_palette.gd")
const THEME_PATH: String = "res://assets/ui/theme.tres"

var title: String = ""
var frame_size: Vector2 = Vector2(520, 270)
var parchment: bool = false
var footer: String = "Cancel: leave"
var body: VBoxContainer
## When and how the panel may close (shared with its [ModalCloser]).
var close_rules: CloseRules = CloseRules.new()
var _frame: PanelContainer
var _closer: ModalCloser
var _themed: bool = false
var _closing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_themed = ResourceLoader.exists(THEME_PATH)
	if _themed:
		theme = load(THEME_PATH) as Theme
	var dim := ColorRect.new()
	dim.color = Color(P.N1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_frame = PanelContainer.new()
	_frame.theme_type_variation = &"PanelParchment" if parchment else &"PanelOak"
	if not _themed:
		_frame.add_theme_stylebox_override("panel", _style(parchment))
	_frame.size = frame_size
	_frame.position = ((Vector2(640, 360) - frame_size) / 2.0).round()
	add_child(_frame)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	_frame.add_child(outer)
	var head := label(title, 16, P.H5 if not parchment else P.W1)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(head)
	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	outer.add_child(body)
	_build()
	var foot := label(footer, 10, P.N6 if not parchment else P.W3)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	outer.add_child(foot)
	_closer = ModalCloser.attach(self, _frame, dismiss, close_rules)


## Shows the panel with the swing-in motion and focuses the first control.
func popup() -> void:
	var rest: Vector2 = _frame.position
	_frame.position = rest + Vector2(0, -10)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_frame, "position", rest, 0.14)
	_focus_first.call_deferred()


## Closes the panel through its close rules, as the close button, a tap
## outside, cancel and back do; returns true when it closed.
func request_close() -> bool:
	return _closer.request_close(CloseRules.Source.BUTTON) if _closer != null else false


## Closes the panel at once (emits [signal closed] once). Buttons that end
## the panel's business ("Done") call this; players' close attempts go
## through [method request_close].
func dismiss() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()


## Override: fill [member body].
func _build() -> void:
	pass


## Override: the control that takes focus on open.
func _first_focus() -> Control:
	return _find_focusable(body)


func _focus_first() -> void:
	var c: Control = _first_focus()
	if c != null:
		c.grab_focus()


static func _find_focusable(n: Node) -> Control:
	for c: Node in n.get_children():
		if c is BaseButton and not (c as BaseButton).disabled and (c as Control).visible:
			return c
		var deeper: Control = _find_focusable(c)
		if deeper != null:
			return deeper
	return null


## A Label in palette colours at an integer font size.
static func label(text: String, size: int = 12, colour: Color = P.N8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l


## A wrapped Label of fixed width.
static func para(text: String, width: float, size: int = 12, colour: Color = P.N8) -> Label:
	var l := label(text, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


## A button with an accessible name.
static func button(text: String, size: int = 12) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.tooltip_text = text
	return b


## The Ember amount text with its icon character.
static func embers_text(n: int) -> String:
	return "%s Embers" % _thousands(n)


static func _thousands(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func _style(paper: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = P.W6 if paper else P.N2
	s.border_color = P.W4 if paper else P.W2
	s.set_border_width_all(2)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 6
	return s

class_name FortunePanel
extends TavernPanel
## Ysolde's Fortune Roll (tavern-hub.md, Fortune Roll; d20-resolution.md R10
## and R11): the tumbling d20, the plate ("d20 (11) + pity 5 = 16"), the
## row's name, tier and effect, one Luck reroll and "Let it stand". It
## cannot be closed while the die tumbles; once it lands, leaving keeps the
## throw (it shows at rest on return).
##
## The rules live in [FortuneSession]; this panel only presents them. A
## result already rolled this visit (a reload) is shown at rest.

## The result stands (accepted or rerolled); carries the session's pending result.
signal settled(result: Dictionary)
## The die struck the table (for a knock sound).
signal knocked

var session: FortuneSession
var table: FortuneTable
var rng: RandomNumberGenerator
var tumble_s: float = 1.2
var bounces: int = 3
var face_flicker_hz: float = 14.0

var _die: FortuneDie
var _plate: Label
var _row_name: Label
var _tier: Label
var _desc: Label
var _note: Label
var _buttons: HBoxContainer
var _reveal_pending: bool = false


func _init(p_session: FortuneSession, p_table: FortuneTable, p_rng: RandomNumberGenerator) -> void:
	session = p_session
	table = p_table
	rng = p_rng
	title = "Ysolde's Fortune Roll"
	frame_size = Vector2(540, 250)
	footer = "Cancel: step away from the table"


func _build() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var cloth := PanelContainer.new()
	var cloth_style := StyleBoxFlat.new()
	cloth_style.bg_color = P.V1
	cloth_style.border_color = P.V3
	cloth_style.set_border_width_all(1)
	cloth_style.set_corner_radius_all(3)
	cloth.add_theme_stylebox_override("panel", cloth_style)
	row.add_child(cloth)
	_die = FortuneDie.new()
	_die.tumble_s = tumble_s
	_die.bounces = bounces
	_die.face_flicker_hz = face_flicker_hz
	_die.landed.connect(_on_landed)
	_die.bounced.connect(func() -> void: knocked.emit())
	cloth.add_child(_die)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(290, 0)
	right.add_theme_constant_override("separation", 3)
	row.add_child(right)
	_plate = label("", 12, P.N7)
	right.add_child(_plate)
	_row_name = label("", 16, P.H5)
	right.add_child(_row_name)
	_tier = label("", 10, P.N6)
	right.add_child(_tier)
	_desc = para("", 290, 12, P.N8)
	right.add_child(_desc)
	_note = para("", 290, 10, P.N6)
	right.add_child(_note)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 6)
	right.add_child(_buttons)
	if session.has_result():
		_die.show_face.call_deferred(int(session.pending().get("natural", 20)))
		_show_result(false)
	else:
		_show_waiting()


## Throws the die (also what the first button does). For scripted demos.
func throw_now() -> void:
	if session.has_result():
		return
	var r: Dictionary = session.roll()
	_start_tumble(int(r.get("natural", 1)))


## Skips the tumble to the landing.
func skip_tumble() -> void:
	_die.finish_now()


func _show_waiting() -> void:
	_plate.text = "One throw sets the night."
	_row_name.text = "The die waits"
	var p: int = session.pity_bonus()
	_tier.text = ""
	if p > 0:
		_desc.text = "Pity +%d. The house owes you after a bad run of luck, and Ysolde remembers." % p
	else:
		_desc.text = "Roll the d20. Low rows bring a bane, high rows a boon. A natural 20 is the house blinking."
	_note.text = "You may spend your starting Luck token to throw once more; the second throw stands."
	_set_buttons([["Throw the die", throw_now]])


func _start_tumble(face: int) -> void:
	_reveal_pending = true
	# The die is in the air: the close button greys out until it lands.
	close_rules.busy = true
	_set_buttons([])
	_plate.text = ""
	_row_name.text = "..."
	_tier.text = ""
	_desc.text = ""
	_note.text = ""
	_die.throw(face, rng)


func _on_landed(_face: int) -> void:
	if not _reveal_pending:
		return
	_reveal_pending = false
	close_rules.busy = false
	_show_result(true)


func _show_result(animate: bool) -> void:
	var r: Dictionary = session.pending()
	var row: int = int(r.get("row", 0))
	var band: Dictionary = table.band(row)
	_plate.text = session.plate_text(r)
	_row_name.text = str(band.get("label", "Row %d" % row))
	_tier.text = "Row %d   %s" % [row, table.tier_name(row).to_upper()]
	var bad: bool = table.is_bad(row)
	var top: bool = int(r.get("natural", 0)) == FortuneDie.FACES
	_row_name.add_theme_color_override("font_color", P.F6 if top else (P.V5 if bad else P.H5))
	_tier.add_theme_color_override("font_color", P.V5 if bad else P.L3)
	_desc.text = str(band.get("desc", ""))
	if bool(r.get("rerolled", false)):
		_note.text = "Luck spent. The first throw showed row %d; this one stands." % int(r.get("first_row", 0))
	elif session.is_final():
		_note.text = "It stands."
	elif bad and session.can_reroll():
		_note.text = "Ysolde taps the table. \"The house would let you throw again. Once.\""
	else:
		_note.text = ""
	if session.is_final():
		_set_buttons([["Done", dismiss]])
	else:
		var buttons: Array = []
		if session.can_reroll():
			buttons.append(["Spend Luck: throw again", _reroll])
		buttons.append(["Let it stand", _stand])
		_set_buttons(buttons)
	if animate:
		for l: Label in [_plate, _row_name, _tier, _desc, _note]:
			l.modulate.a = 0.0
		var tw := create_tween()
		for l: Label in [_plate, _row_name, _tier, _desc, _note]:
			tw.tween_property(l, "modulate:a", 1.0, 0.12)


func _reroll() -> void:
	var r: Dictionary = session.reroll()
	if r.is_empty():
		return
	_start_tumble(int(r.get("natural", 1)))
	settled.emit(r)


func _stand() -> void:
	var r: Dictionary = session.accept()
	settled.emit(r)
	_show_result(false)


func _set_buttons(specs: Array) -> void:
	for c: Node in _buttons.get_children():
		c.queue_free()
	var first: Button = null
	for s: Array in specs:
		var b := button(str(s[0]))
		b.pressed.connect(s[1] as Callable)
		_buttons.add_child(b)
		if first == null:
			first = b
	if first != null:
		first.grab_focus.call_deferred()

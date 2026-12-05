class_name BackgroundPanel
extends TavernPanel
## Mara's question: "Who were you, before the rain?" (tavern-hub.md pre-run
## flow 1; meta-progression.md Backgrounds). Locked backgrounds show their
## hint and cannot be chosen.

## A background was chosen.
signal chosen(background_id: String)

var unlocks: Unlocks
var current: String = ""
var _detail: Label


func _init(p_unlocks: Unlocks, p_current: String) -> void:
	unlocks = p_unlocks
	current = p_current
	title = "Who were you, before the rain?"
	frame_size = Vector2(500, 250)
	footer = "Confirm: choose    Cancel: not yet"


func _build() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 3)
	row.add_child(grid)
	_detail = para("", 220, 12, P.N7)
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_detail)
	for b: Dictionary in unlocks.backgrounds():
		var id: String = str(b["id"])
		var open: bool = unlocks.is_background_unlocked(id)
		var btn := button(str(b["name"]) if open else "Locked", 12)
		btn.custom_minimum_size = Vector2(124, 22)
		btn.disabled = not open
		if id == current:
			btn.text = "> " + btn.text
		btn.focus_entered.connect(_show.bind(b, open))
		btn.mouse_entered.connect(_show.bind(b, open))
		btn.pressed.connect(_pick.bind(id))
		grid.add_child(btn)
	var bgs: Array[Dictionary] = unlocks.backgrounds()
	if not bgs.is_empty():
		_show(bgs[0], true)


func _show(b: Dictionary, open: bool) -> void:
	var stat: String = str(b.get("stat", ""))
	if not open:
		_detail.text = "%s\n\nNot yet. Something below has to happen first." % str(b.get("name", ""))
		return
	_detail.text = "%s\n+1 %s\n\n%s\n\nKit: %s" % [b.get("name", ""), stat.capitalize(), b.get("blurb", ""), b.get("kit", "")]
	_detail.add_theme_color_override("font_color", P.N7)


func _pick(id: String) -> void:
	chosen.emit(id)
	dismiss()

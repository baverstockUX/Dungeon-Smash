class_name PipPanel
extends TavernPanel
## Pip's counter (meta-progression.md, Pip's counter): tonight's one
## consumable, its price in Embers and a buy button. The rule lives in
## [method TavernDirector.buy_pip_item]; this panel presents it.

## The item was bought.
signal bought(item_id: String)

var director: TavernDirector
var db: GameDb
var profile: ProfileData
var unlocks: Unlocks

var _status: Label
var _embers: Label
var _buy: Button


func _init(p_director: TavernDirector, p_db: GameDb, p_profile: ProfileData, p_unlocks: Unlocks) -> void:
	director = p_director
	db = p_db
	profile = p_profile
	unlocks = p_unlocks
	title = "Pip's Counter"
	frame_size = Vector2(380, 180)
	parchment = true
	footer = "Cancel: leave the counter"


func _build() -> void:
	var item: String = director.pip_item()
	var row: Dictionary = unlocks.pip_row(item)
	if row.is_empty():
		body.add_child(para("The shelf behind the counter is bare tonight. Pip shrugs, grinning.", 340, 12, P.W1))
		return
	var entry: Dictionary = db.entry(&"consumables", item) if db.has_entry(&"consumables", item) else {}
	var name_text: String = str(row.get("name", entry.get("name", item)))
	var head := label("Tonight: %s" % name_text, 14, P.W1)
	body.add_child(head)
	body.add_child(para(str(entry.get("desc", "Something from under the counter.")), 340, 12, P.W2))
	_embers = label("", 10, P.W3)
	body.add_child(_embers)
	_status = label("", 10, P.F2)
	body.add_child(_status)
	_buy = button("Buy for %d Embers" % int(row.get("embers", 0)))
	_buy.pressed.connect(_on_buy)
	body.add_child(_buy)
	_refresh()


func _refresh() -> void:
	if _embers == null:
		return
	_embers.text = "You have %s." % embers_text(profile.embers)
	if director.pip_bought():
		_buy.disabled = true
		_buy.text = "Packed in your satchel"
		_status.text = "It goes down the cellar with you."
		_status.add_theme_color_override("font_color", P.L2)


func _on_buy() -> void:
	if director.buy_pip_item():
		bought.emit(director.pip_item())
		_refresh()
	else:
		_status.text = "Not enough Embers. Pip pretends not to notice."
		var tw := create_tween()
		var x: float = _buy.position.x
		for i: int in 3:
			tw.tween_property(_buy, "position:x", x + 3.0, 0.04)
			tw.tween_property(_buy, "position:x", x - 3.0, 0.04)
		tw.tween_property(_buy, "position:x", x, 0.04)

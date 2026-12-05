class_name TalePanel
extends TavernPanel
## Tobin's Ledger (tales.md UI Requirements): up to three parchment pages
## with the Tale's name, setup, run changes, reward and a "New" seal if never
## completed. The chosen page glows; choosing closes the book.

## A Tale was chosen.
signal chosen(tale_id: String)

var db: GameDb
var flags: FlagStore
var offer: Array = []
var current: String = ""


func _init(p_db: GameDb, p_flags: FlagStore, p_offer: Array, p_current: String) -> void:
	db = p_db
	flags = p_flags
	offer = p_offer
	current = p_current
	title = "The Ledger of Tales"
	frame_size = Vector2(588, 300)
	footer = "Confirm: tell this tale    Cancel: close the book"


func _build() -> void:
	if offer.size() == 1:
		body.add_child(para("The Ledger's thin tonight. Just the one.", 560, 12, P.N6))
	var pages := HBoxContainer.new()
	pages.alignment = BoxContainer.ALIGNMENT_CENTER
	pages.add_theme_constant_override("separation", 8)
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(pages)
	var i: int = 0
	for id: Variant in offer:
		var tale: Dictionary = db.tale(str(id))
		if tale.is_empty():
			continue
		pages.add_child(_page(tale, i))
		i += 1


func _page(tale: Dictionary, index: int) -> Button:
	var id: String = str(tale["id"])
	var b := Button.new()
	b.custom_minimum_size = Vector2(180, 232)
	b.tooltip_text = str(tale.get("name", id))
	b.add_theme_stylebox_override("normal", _paper(false, id == current))
	b.add_theme_stylebox_override("hover", _paper(true, id == current))
	b.add_theme_stylebox_override("focus", _paper(true, true))
	b.add_theme_stylebox_override("pressed", _paper(true, true))
	b.pressed.connect(_pick.bind(id))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.position = Vector2(8, 6)
	v.size = Vector2(164, 220)
	v.add_theme_constant_override("separation", 3)
	b.add_child(v)
	var name := para(str(tale.get("name", id)), 164, 12, P.W1)
	v.add_child(name)
	var tags := PackedStringArray()
	if flags.get_int("tale_completed." + id) == 0:
		tags.append("NEW")
	if bool(tale.get("_pinned", false)):
		tags.append("A PATRON'S TALE")
	if id == current:
		tags.append("CHOSEN")
	if not tags.is_empty():
		v.add_child(label("  ".join(tags), 10, P.F3))
	v.add_child(para(str(tale.get("ledger_text", "")), 164, 10, P.N2))
	for c: Variant in tale.get("_changes", []):
		v.add_child(para("* " + str(c), 164, 10, P.W2))
	v.add_child(para("Reward: " + str(tale.get("_reward_text", "")), 164, 10, P.H2))
	for c: Node in v.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rest: float = 0.0
	b.modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.06 * index)
	tw.tween_property(b, "modulate:a", 1.0, 0.16)
	b.set_meta(&"rest", rest)
	return b


func _first_focus() -> Control:
	return _find_focusable(body)


func _pick(id: String) -> void:
	chosen.emit(id)
	dismiss()


static func _paper(lit: bool, chosen_page: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = P.W6 if not lit else P.H6
	s.border_color = P.N8 if chosen_page else (P.W5 if not lit else P.F5)
	s.set_border_width_all(2 if (lit or chosen_page) else 1)
	s.shadow_color = Color(P.N1, 0.5)
	s.shadow_size = 2
	return s

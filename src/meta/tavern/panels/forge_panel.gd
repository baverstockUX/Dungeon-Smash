class_name ForgePanel
extends TavernPanel
## Brenna's forge, or Ysolde's Blessing when [member vendor] is "ysolde"
## (meta-progression.md UI Requirements): every item with its price,
## condition and kind tag. Pressing an affordable item buys it; the detail
## pane follows focus.

## A purchase went through.
signal purchased(item_id: String)

var forge: Forge
var profile: ProfileData
var vendor: String = "brenna"
var _list: VBoxContainer
var _detail_name: Label
var _detail_kind: Label
var _detail_text: Label
var _detail_state: Label
var _embers: Label
var _flash: ColorRect
var _selected: String = ""


func _init(p_forge: Forge, p_profile: ProfileData, p_vendor: String = "brenna") -> void:
	forge = p_forge
	profile = p_profile
	vendor = p_vendor
	title = "Brenna's Forge" if vendor == "brenna" else "Ysolde's Blessing"
	frame_size = Vector2(560, 290)
	footer = "Confirm: forge    Cancel: step back from the anvil"


func _build() -> void:
	_embers = label("", 12, P.F4)
	_embers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	body.add_child(_embers)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(270, 212)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 1)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(250, 0)
	detail.add_theme_constant_override("separation", 4)
	row.add_child(detail)
	_detail_name = label("", 16, P.H5)
	_detail_kind = label("", 10, P.F5)
	_detail_text = para("", 250, 12, P.N7)
	_detail_state = para("", 250, 12, P.N8)
	for n: Control in [_detail_name, _detail_kind, _detail_text, _detail_state]:
		detail.add_child(n)
	_flash = ColorRect.new()
	_flash.color = Color(P.F6, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	_refresh()


func _refresh() -> void:
	_embers.text = embers_text(profile.embers)
	for c: Node in _list.get_children():
		c.queue_free()
	var last_cat: String = ""
	for e: Dictionary in forge.items(vendor):
		var id: String = str(e["id"])
		var st: StringName = forge.state(id)
		if st == Forge.HIDDEN:
			continue
		var cat: String = str(e.get("_category", ""))
		if cat != last_cat and vendor == "brenna":
			last_cat = cat
			var head := label({"forge": "Upgrades", "weapon": "Weapons", "renovation": "Renovations"}.get(cat, cat), 10, P.N6)
			_list.add_child(head)
		var b := Button.new()
		b.custom_minimum_size = Vector2(258, 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 12)
		var parts: PackedStringArray = _row_parts(e, st)
		b.text = parts[0]
		b.tooltip_text = str(e.get("name", id))
		var price := label(parts[1], 12, P.H5 if st == Forge.AVAILABLE and forge.can_buy(id) else P.N5)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price.anchor_left = 1.0
		price.anchor_right = 1.0
		price.anchor_bottom = 1.0
		price.offset_left = -70.0
		price.offset_right = -6.0
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(price)
		if st == Forge.LOCKED or (st == Forge.AVAILABLE and not forge.can_buy(id)):
			b.add_theme_color_override("font_color", P.N5)
		elif st == Forge.PURCHASED:
			b.add_theme_color_override("font_color", P.L3)
		b.focus_entered.connect(_select.bind(id))
		b.mouse_entered.connect(_select.bind(id))
		b.pressed.connect(_buy.bind(id))
		_list.add_child(b)
	if _selected.is_empty():
		var first: Control = _find_focusable(_list)
		if first != null:
			_select(str((first as Button).tooltip_text))


func _row_parts(e: Dictionary, st: StringName) -> PackedStringArray:
	var id: String = str(e["id"])
	var name: String = str(e.get("name", id))
	var max_level: int = int(e.get("max_level", 1))
	if max_level > 1:
		name += " %s" % ["I", "II", "III", "IV"][mini(forge.level(id), 3)] if st != Forge.PURCHASED else ""
	var right: String
	match st:
		Forge.PURCHASED: right = "owned"
		Forge.LOCKED: right = "locked"
		_: right = "%d Embers" % forge.next_cost(id)
	return PackedStringArray([name, right])


func _select(id_or_name: String) -> void:
	var id: String = id_or_name
	if forge.item(id).is_empty():
		for e: Dictionary in forge.items(vendor):
			if str(e.get("name", "")) == id_or_name:
				id = str(e["id"])
	var e: Dictionary = forge.item(id)
	if e.is_empty():
		return
	_selected = id
	var st: StringName = forge.state(id)
	_detail_name.text = str(e.get("name", id))
	var max_level: int = int(e.get("max_level", 1))
	var rank: String = " | rank %d of %d" % [forge.level(id), max_level] if max_level > 1 else ""
	_detail_kind.text = str(e.get("_kind", "")).to_upper() + rank
	_detail_text.text = str(e.get("_desc", ""))
	match st:
		Forge.PURCHASED:
			_detail_state.text = "Forged. Brenna nods at it, once."
			_detail_state.add_theme_color_override("font_color", P.L3)
		Forge.LOCKED:
			_detail_state.text = forge.locked_reason(id)
			_detail_state.add_theme_color_override("font_color", P.N6)
		_:
			var cost: int = forge.next_cost(id)
			var short: int = cost - profile.embers
			_detail_state.text = "%s\n%s" % [embers_text(cost), "Press to forge" if short <= 0 else "%d more Embers needed" % short]
			_detail_state.add_theme_color_override("font_color", P.F5 if short <= 0 else P.N6)


func _buy(id: String) -> void:
	_select(id)
	if not forge.buy(id):
		var tw := create_tween()
		tw.tween_property(_detail_state, "position:x", _detail_state.position.x + 3, 0.04)
		tw.tween_property(_detail_state, "position:x", _detail_state.position.x - 3, 0.04)
		tw.tween_property(_detail_state, "position:x", _detail_state.position.x, 0.04)
		return
	_flash.color.a = 0.45
	create_tween().tween_property(_flash, "color:a", 0.0, 0.3)
	purchased.emit(id)
	_refresh()
	_select(id)
	_focus_item.call_deferred(id)


func _focus_item(id: String) -> void:
	var name: String = str(forge.item(id).get("name", id))
	for c: Node in _list.get_children():
		if c is Button and (c as Button).tooltip_text == name:
			(c as Button).grab_focus()
			return

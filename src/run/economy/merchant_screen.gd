extends Control
## Composition root of the Merchant node (scene id "merchant", run-economy.md).
## A shopkeeper's counter with the stock laid out as cards. Focus or hover
## shows the description and the price breakdown; buying asks to confirm.
## One haggle per visit (Charm check through the roll panel), paid stock
## rerolls, and Leave. Saves after every purchase, haggle and reroll.
##
## Debug: [code]-- --route=merchant --act=N --gold=N --shot=<png>[/code];
## [code]--auto=<slot>[/code] presses that card after a second.

const SEC: String = "economy"
const COLUMNS: int = 5
const KIND_COLOURS: Dictionary = {"relic": NodeUiKit.FROST, "spell_scroll": NodeUiKit.ARCANE_LIGHT,
	"consumable": NodeUiKit.LICHEN, "luck_token": NodeUiKit.SPARK, "weapon": NodeUiKit.PEWTER,
	"whet": NodeUiKit.FLAME, "debt": NodeUiKit.EMBER_RED}
const RARITY_COLOURS: Dictionary = {"common": NodeUiKit.PEWTER, "uncommon": NodeUiKit.FROST, "rare": NodeUiKit.GOLD}

var _db: GameDb
var _run: RunData
var _demo: bool = false
var _shop: MerchantStock
var _counter: ShopCounterView
var _grid: GridContainer
var _info_title: Label
var _info_body: Label
var _info_price: Label
var _status: Label
var _haggle_btn: Button
var _reroll_btn: Button
var _leave_btn: Button
var _toast: Label
var _haggle_mode: bool = false
var _busy: bool = false
var _focused_slot: int = 0


func _ready() -> void:
	_db = GameData.db
	_demo = NodeUiKit.ensure_demo_run(_db)
	_run = RunState.data
	NodeUiKit.apply_theme(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop = MerchantStock.new(_db, Rng.streams, _run, Profile.data, NodeUiKit.stat_provider(_run, _demo))
	_shop.open(_run.node_state.get("merchant", {}))
	_run.node_state["merchant"] = _shop.state
	_build()
	_refresh()
	AudioDirector.play_sfx(&"shop_bell")
	PauseMenu.attach(self)
	NodeUiKit.schedule_shot(self)
	var auto: String = str(NodeUiKit.user_args().get("auto", ""))
	if OS.is_debug_build() and auto.is_valid_int():
		get_tree().create_timer(1.0).timeout.connect(_on_card.bind(int(auto)))


func _build() -> void:
	var backdrop := NodeBackdrop.new()
	backdrop.act = _run.act
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_counter = ShopCounterView.new()
	_counter.act = _run.act
	_counter.position = Vector2(15, 30)
	_counter.size = Vector2(610, 100)
	# A tap on the shopkeeper (owner playtest 2026-12-06): a nod and a word.
	_counter.tapped.connect(func() -> void: _flash("Take your time. Pick anything off the counter.", NodeUiKit.CANDLE))
	add_child(_counter)
	var frame: PanelContainer = NodeUiKit.panel(NodeUiKit.outline_box(NodeUiKit.OAK))
	frame.position = Vector2(14, 29)
	frame.size = Vector2(612, 102)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var title: Label = NodeUiKit.label("The Merchant", NodeUiKit.STRAW, &"heading", true)
	title.position = Vector2(16, 2)
	add_child(title)

	var actions := HBoxContainer.new()
	# Ends short of the corner close button's hit area.
	actions.position = Vector2(260, 4)
	actions.size = Vector2(324, 22)
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override(&"separation", 4)
	add_child(actions)
	_haggle_btn = _small_button("Haggle", _on_haggle_pressed)
	_reroll_btn = _small_button("Reroll", _on_reroll)
	_leave_btn = _small_button("Leave", _on_leave)
	for b: Button in [_haggle_btn, _reroll_btn, _leave_btn]:
		actions.add_child(b)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.position = Vector2(15, 136)
	_grid.add_theme_constant_override(&"h_separation", 5)
	_grid.add_theme_constant_override(&"v_separation", 4)
	add_child(_grid)

	var info: PanelContainer = NodeUiKit.panel(NodeUiKit.frame_box(NodeUiKit.SOOT, NodeUiKit.DARK_OAK))
	info.position = Vector2(15, 282)
	info.size = Vector2(610, 48)
	add_child(info)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 0)
	info.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_info_title = NodeUiKit.label("", NodeUiKit.STRAW, &"body")
	_info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_info_title)
	_info_price = NodeUiKit.label("", NodeUiKit.GOLD, &"micro")
	top.add_child(_info_price)
	_info_body = NodeUiKit.label("", NodeUiKit.BONE, &"micro")
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.custom_minimum_size = Vector2(596, 0)
	col.add_child(_info_body)

	_status = NodeUiKit.label("", NodeUiKit.CANDLE, &"micro")
	_status.position = Vector2(18, 336)
	add_child(_status)
	_toast = NodeUiKit.label("", NodeUiKit.SPARK, &"body", true)
	_toast.position = Vector2(200, 336)
	_toast.size = Vector2(420, 16)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_toast)
	# Corner close button: Leave, finger-sized on a phone. Esc stays the
	# pause key here, as before.
	var closer: ModalCloser = ModalCloser.attach(self, self, _on_leave, CloseRules.new(true, CloseRules.Outside.PASS))
	closer.handle_cancel = false


func _small_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(78, 22)
	b.add_theme_font_size_override(&"font_size", UiThemeBuilder.live_role_size(&"micro"))
	b.pressed.connect(cb)
	return b


func _refresh() -> void:
	for c: Node in _grid.get_children():
		c.queue_free()
	var items: Array = _shop.items()
	for i: int in items.size():
		_grid.add_child(_make_card(i))
	_haggle_btn.disabled = not _shop.can_haggle()
	_haggle_btn.text = "Haggle" if _shop.can_haggle() else "Haggled"
	_haggle_btn.tooltip_text = "One Charm check per visit: %d%% to take 15%% off one item." % roundi(_shop.haggle_chance() * 100.0)
	var cost: int = _shop.reroll_cost()
	_reroll_btn.text = "Reroll %d" % cost
	_reroll_btn.disabled = cost > _run.gold
	_reroll_btn.tooltip_text = "Replace the relics, scroll and potions. The haggle stays used."
	_status.text = NodeUiKit.status_text(_run, EconomyRules.luck_cap(_db))
	_wire_focus()
	var cards: Array[Node] = _grid.get_children()
	if not cards.is_empty():
		var idx: int = clampi(_focused_slot, 0, cards.size() - 1)
		(cards[idx] as Button).grab_focus.call_deferred()
		_show_info(idx)


func _make_card(slot: int) -> Button:
	var it: Dictionary = _shop.item(slot)
	var reason: String = _shop.unavailable_reason(slot)
	var sold: bool = bool(it.get("sold", false))
	var b := Button.new()
	b.custom_minimum_size = Vector2(118, 44)
	b.clip_text = true
	b.text = ""
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 10
	col.offset_top = 3
	col.offset_right = -4
	col.add_theme_constant_override(&"separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var name_l: Label = NodeUiKit.label(_shop.display_name(slot), NodeUiKit.ASH if sold else NodeUiKit.CANDLE, &"micro")
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_l)
	var price_l: Label = NodeUiKit.label("", NodeUiKit.GOLD, &"body", true)
	price_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sold:
		price_l.text = "Sold"
		price_l.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.ASH, NodeUiKit.DARK_OAK))
	else:
		var p: int = _shop.price_of(slot)
		price_l.text = "%d gold" % p
		if p > _run.gold:
			price_l.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.EMBER_RED, NodeUiKit.DARK_OAK))
		if not str(it.get("haggle", "")).is_empty():
			price_l.text += "  haggled" if str(it["haggle"]) != "fumble" else "  marked up"
	col.add_child(price_l)
	var stripe := ColorRect.new()
	stripe.color = _stripe_colour(it)
	stripe.position = Vector2(3, 4)
	stripe.size = Vector2(3, 36)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(stripe)
	b.disabled = sold
	b.tooltip_text = _shop.description(slot) + ("" if reason.is_empty() else "\n" + reason)
	b.accessibility_name = "%s, %s" % [_shop.display_name(slot), price_l.text]
	b.pressed.connect(_on_card.bind(slot))
	b.focus_entered.connect(_show_info.bind(slot))
	b.mouse_entered.connect(_show_info.bind(slot))
	return b


func _stripe_colour(it: Dictionary) -> Color:
	if str(it.get("kind", "")) == "relic":
		return RARITY_COLOURS.get(str(_db.relic(str(it.get("id", ""))).get("rarity", "")), NodeUiKit.PEWTER)
	return KIND_COLOURS.get(str(it.get("kind", "")), NodeUiKit.BONE)


func _show_info(slot: int) -> void:
	_focused_slot = slot
	var it: Dictionary = _shop.item(slot)
	if it.is_empty():
		return
	_info_title.text = _shop.display_name(slot)
	var reason: String = _shop.unavailable_reason(slot)
	_info_body.text = _shop.description(slot) + ("" if reason.is_empty() or reason == "Sold" else "  (%s)" % reason)
	if str(it["kind"]) == "debt":
		_info_price.text = "Flat %d gold. Not changed by Charm or relics." % _shop.debt_price()
		return
	var b: Dictionary = _shop.price_breakdown(slot)
	var parts: PackedStringArray = ["Base %d" % int(it["base"])]
	if _run.act > 1:
		parts.append("Act %d x%.2f" % [_run.act, EconomyRules.price_mult(_db, _run.act)])
	for key: String in ["charm", "relic", "haggle"]:
		if absf(float(b[key])) > 0.001:
			parts.append("%s %+d%%" % [key.capitalize(), -roundi(float(b[key]) * 100.0)])
	if float(b["surcharge"]) > 0.001:
		parts.append("Surcharge +%d%%" % roundi(float(b["surcharge"]) * 100.0))
	if bool(b["capped"]):
		parts.append("capped at -%d%%" % roundi(float(b["d_total"]) * 100.0))
	_info_price.text = "%s  =  %d gold" % ["  ".join(parts), _shop.price_of(slot)]


func _on_card(slot: int) -> void:
	if _busy:
		return
	_show_info(slot)
	if _haggle_mode:
		_haggle(slot)
		return
	var reason: String = _shop.unavailable_reason(slot)
	if not reason.is_empty():
		_flash(reason, NodeUiKit.EMBER_RED)
		AudioDirector.play_sfx(&"ui_denied")
		return
	_confirm(slot)


func _confirm(slot: int) -> void:
	_busy = true
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(NodeUiKit.INK, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var box: PanelContainer = NodeUiKit.panel(NodeUiKit.frame_box(NodeUiKit.SOOT, NodeUiKit.OAK))
	center.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	box.add_child(col)
	var q: Label = NodeUiKit.label("Buy %s for %d gold?" % [_shop.display_name(slot), _shop.price_of(slot)], NodeUiKit.CANDLE, &"body")
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(q)
	var left: Label = NodeUiKit.label("You will have %d gold left." % (_run.gold - _shop.price_of(slot)), NodeUiKit.PEWTER, &"micro")
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(left)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	col.add_child(row)
	var yes := Button.new()
	yes.text = "Buy"
	yes.custom_minimum_size = Vector2(80, 22)
	var no := Button.new()
	no.text = "Cancel"
	no.custom_minimum_size = Vector2(80, 22)
	row.add_child(yes)
	row.add_child(no)
	yes.focus_neighbor_right = yes.get_path_to(no)
	no.focus_neighbor_left = no.get_path_to(yes)
	yes.pressed.connect(func() -> void:
		layer.queue_free()
		_buy(slot))
	no.pressed.connect(func() -> void:
		layer.queue_free()
		_busy = false
		_refresh())
	yes.grab_focus.call_deferred()


func _buy(slot: int) -> void:
	var r: Dictionary = _shop.buy(slot)
	_busy = false
	if not bool(r["ok"]):
		_flash(str(r["reason"]), NodeUiKit.EMBER_RED)
		return
	_counter.nod = 1.0
	AudioDirector.play_sfx(&"coins")
	_flash("  ".join(PackedStringArray(r["lines"])), NodeUiKit.LICHEN)
	_save()
	_refresh()


func _on_haggle_pressed() -> void:
	if not _shop.can_haggle() or _busy:
		return
	_haggle_mode = not _haggle_mode
	_flash("Choose an item to haggle over." if _haggle_mode else "", NodeUiKit.STRAW)


func _haggle(slot: int) -> void:
	_haggle_mode = false
	_busy = true
	var roll: RollResult = _shop.haggle(slot, D20.new(Rng.streams))
	if roll == null:
		_busy = false
		_flash("You cannot haggle over that.", NodeUiKit.EMBER_RED)
		return
	await NodeUiKit.present_roll(self, roll, _run.luck, func() -> RollResult: return _shop.reroll_haggle())
	var tier: StringName = _shop.finish_haggle()
	var messages: Dictionary = {&"great": "A natural 20! Thirty off.", &"success": "Fifteen off. The merchant sighs.",
		&"failure": "The merchant will not budge.", &"fumble": "Insulted, the merchant marks it up."}
	_flash(str(messages.get(tier, "")), NodeUiKit.LICHEN if tier in [&"great", &"success"] else NodeUiKit.EMBER_RED)
	_busy = false
	_save()
	_refresh()


func _on_reroll() -> void:
	if _busy:
		return
	if _shop.reroll():
		AudioDirector.play_sfx(&"coins")
		_flash("Fresh stock on the counter.", NodeUiKit.STRAW)
		_save()
		_refresh()


func _on_leave() -> void:
	if _busy:
		return
	_busy = true
	_run.node_state["merchant"] = _shop.state
	RunState.flow.complete_node({"left_shop": true})
	if _demo:
		SceneRouter.go(&"title")


func _save() -> void:
	_run.node_state["merchant"] = _shop.state
	if not _demo:
		SaveService.request_save(&"node_choice")


func _flash(text: String, colour: Color) -> void:
	_toast.text = text
	_toast.add_theme_color_override(&"font_color", NodeUiKit.text_colour(colour))
	_toast.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(2.4)
	t.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _wire_focus() -> void:
	var cards: Array[Node] = _grid.get_children()
	var n: int = cards.size()
	for i: int in n:
		var b: Button = cards[i]
		var left: int = i - 1 if i % COLUMNS != 0 else mini(i + COLUMNS - 1, n - 1)
		var right: int = i + 1 if (i % COLUMNS != COLUMNS - 1 and i + 1 < n) else i - (i % COLUMNS)
		var up: int = i - COLUMNS if i >= COLUMNS else -1
		var down: int = i + COLUMNS if i + COLUMNS < n else -1
		b.focus_neighbor_left = b.get_path_to(cards[left])
		b.focus_neighbor_right = b.get_path_to(cards[right])
		b.focus_neighbor_top = b.get_path_to(cards[up]) if up >= 0 else b.get_path_to(_leave_btn)
		b.focus_neighbor_bottom = b.get_path_to(cards[down]) if down >= 0 else b.get_path_to(b)
	if n > 0:
		for btn: Button in [_haggle_btn, _reroll_btn, _leave_btn]:
			btn.focus_neighbor_bottom = btn.get_path_to(cards[0])

extends Control
## Composition root of the Event node (scene id "event", events.md).
## Reads RunState, Profile and GameData; builds an [EventRunner] and shows an
## illustrated scene card, typewriter text and the choices with their odds
## ("Finesse 12: need 11+, 50%"). Checks go through the roll panel contract
## (with [EventRollPanel] as fallback). Saves after every choice and calls
## [code]RunState.flow.complete_node(result)[/code] on Continue.
##
## Debug: [code]-- --route=event --event=<id> --act=N --auto=<option_id>
## --shot=<png> --seconds=N[/code] previews an event without a run.

const SEC: String = "economy"
const ART_DIR: String = "res://assets/art/events/%s.png"
const PLACEHOLDER_ART: String = "res://src/run/events/art/event_card_placeholder.png"

var _db: GameDb
var _run: RunData
var _demo: bool = false
var _runner: EventRunner
var _event_id: String = ""
var _tale_id: String = ""

var _card: PanelContainer
var _title: Label
var _text: TypewriterLabel
var _choices: VBoxContainer
var _hint: Label
var _result_box: VBoxContainer
var _status: Label
var _busy: bool = false
var _closer: ModalCloser


func _ready() -> void:
	_db = GameData.db
	_demo = NodeUiKit.ensure_demo_run(_db)
	_run = RunState.data
	_tale_id = _run.tale_id
	NodeUiKit.apply_theme(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_runner = EventRunner.new(_db, Rng.streams, _run, Profile.data, GameData.effects, D20.new(Rng.streams),
		NodeUiKit.stat_provider(_run, _demo))
	_event_id = _resolve_event_id()
	_runner.open(_event_id, _tale_id)
	_build()
	var saved: Dictionary = _run.node_state.get("event", {})
	if str(saved.get("node_id", "")) == _run.node_id and str(saved.get("event_id", "")) == _event_id and bool(saved.get("resolved", false)):
		_show_saved(saved)
	else:
		_show_options()
	_intro()
	PauseMenu.attach(self)
	NodeUiKit.schedule_shot(self)
	var auto: String = str(NodeUiKit.user_args().get("auto", ""))
	if OS.is_debug_build() and not auto.is_empty():
		get_tree().create_timer(1.0).timeout.connect(_on_choice.bind(StringName(auto)))


func _resolve_event_id() -> String:
	var forced: String = str(NodeUiKit.user_args().get("event", ""))
	if OS.is_debug_build() and _db.has_entry(&"events", forced):
		return forced
	var id: String = str(_run.node_state.get("event_id", ""))
	if _db.has_entry(&"events", id):
		return id
	var saved: Dictionary = _run.node_state.get("event", {})
	if str(saved.get("node_id", "")) == _run.node_id and _db.has_entry(&"events", str(saved.get("event_id", ""))):
		return str(saved["event_id"])
	# No event assigned by the map: draw one now and remember it for the run.
	var assigned := PackedStringArray(_run.run_flags.get("events_assigned", []))
	var picker := EventPicker.new(_db, Rng.streams, func(f: String) -> Variant: return EventEffects.read_flag(_db, _run, Profile.data, f))
	id = picker.pick(_run.act, _tale_id, assigned)
	assigned.append(id)
	_run.run_flags["events_assigned"] = Array(assigned)
	_run.node_state["event_id"] = id
	return id


func _build() -> void:
	var backdrop := NodeBackdrop.new()
	backdrop.act = _run.act
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_title = NodeUiKit.label(_runner.title(), NodeUiKit.STRAW, &"heading", true)
	_title.position = Vector2(20, 10)
	_title.size = Vector2(600, 26)
	add_child(_title)
	var sub: Label = NodeUiKit.label(_subtitle(), NodeUiKit.PEWTER, &"micro")
	sub.position = Vector2(22, 34)
	add_child(sub)

	_card = NodeUiKit.panel(NodeUiKit.frame_box(NodeUiKit.INK, NodeUiKit.OAK))
	_card.position = Vector2(20, 52)
	_card.custom_minimum_size = Vector2(232, 232)
	_card.size = Vector2(232, 232)
	add_child(_card)
	_card.add_child(_make_art())
	var motes := _make_motes()
	_card.add_child(motes)

	var right := VBoxContainer.new()
	right.position = Vector2(266, 52)
	right.size = Vector2(354, 280)
	right.add_theme_constant_override(&"separation", 6)
	add_child(right)
	var parchment: PanelContainer = NodeUiKit.panel(NodeUiKit.parchment_box())
	parchment.custom_minimum_size = Vector2(354, 104)
	right.add_child(parchment)
	_text = TypewriterLabel.new()
	_text.chars_per_s = _db.balance_float(SEC, "events.text_chars_per_s")
	_text.add_theme_color_override(&"font_color", NodeUiKit.SOOT)
	_text.add_theme_font_size_override(&"font_size", UiThemeBuilder.live_role_size(&"body"))
	_text.custom_minimum_size = Vector2(334, 84)
	parchment.add_child(_text)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override(&"separation", 4)
	right.add_child(_choices)
	_result_box = VBoxContainer.new()
	_result_box.add_theme_constant_override(&"separation", 3)
	_result_box.visible = false
	right.add_child(_result_box)
	_hint = NodeUiKit.label("", NodeUiKit.BONE, &"micro")
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(354, 0)
	right.add_child(_hint)

	var strip: PanelContainer = NodeUiKit.panel(NodeUiKit.strip_box())
	strip.position = Vector2(20, 334)
	strip.size = Vector2(600, 20)
	add_child(strip)
	_status = NodeUiKit.label("", NodeUiKit.CANDLE, &"micro")
	strip.add_child(_status)
	_refresh_status()


func _subtitle() -> String:
	var tags: PackedStringArray = EventCatalogue.tags(_runner.event())
	var s: String = "Act %d" % _run.act
	if not EventCatalogue.tale_only(_runner.event()).is_empty():
		s += "  ·  A Tale event"
	elif tags.has("story"):
		s += "  ·  A thread of the story"
	return s


func _make_art() -> Control:
	var path: String = ART_DIR % _event_id
	var data_art: String = str(_runner.event().get("art", ""))
	if not ResourceLoader.exists(path) and data_art != PLACEHOLDER_ART and ResourceLoader.exists(data_art):
		path = data_art
	if ResourceLoader.exists(path):
		var tex: Resource = load(path)
		if tex is Texture2D:
			var rect := TextureRect.new()
			rect.texture = tex
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			return rect
	var v := EventVignette.new()
	v.act = _run.act
	v.motif = EventCatalogue.motif(_runner.event())
	return v


func _make_motes() -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := CPUParticles2D.new()
	p.position = Vector2(116, 150)
	p.amount = 14
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(100, 60)
	p.gravity = Vector2(0, -4)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.color = Color(NodeUiKit.STRAW, 0.45)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	holder.add_child(p)
	return holder


func _intro() -> void:
	_card.modulate.a = 0.0
	_card.position.y -= 8
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_card, "modulate:a", 1.0, 0.14)
	t.parallel().tween_property(_card, "position:y", _card.position.y + 8, 0.16)
	AudioDirector.play_sfx(&"event_open")


func _show_options() -> void:
	if _closer != null:
		_closer.rules.closable = false
	_text.reveal(_runner.text())
	_result_box.visible = false
	_choices.visible = true
	for c: Node in _choices.get_children():
		c.queue_free()
	var first: Button = null
	for v: Dictionary in _runner.option_views():
		var b: Button = _make_choice(v)
		_choices.add_child(b)
		if first == null and not b.disabled:
			first = b
	_wire_focus(_choices)
	if first != null:
		first.grab_focus.call_deferred()


func _make_choice(v: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(354, 26)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "  " + str(v["text"])
	b.disabled = not bool(v["available"])
	b.tooltip_text = _hint_text(v)
	b.set_meta(&"hint", _hint_text(v))
	var odds := Label.new()
	odds.set_anchors_preset(Control.PRESET_FULL_RECT)
	odds.offset_right = -8
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	odds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	odds.add_theme_font_size_override(&"font_size", UiThemeBuilder.live_role_size(&"micro"))
	odds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not bool(v["available"]):
		odds.text = str(v["reason"])
		odds.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.ASH, NodeUiKit.DARK_OAK))
	elif bool(v["has_check"]):
		odds.text = "%s %d: need %d+, %d%%" % [String(v["stat"]).capitalize(), int(v["dc"]), int(v["need"]), roundi(float(v["chance"]) * 100.0)]
		odds.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.STAT_COLOURS.get(String(v["stat"]), NodeUiKit.CANDLE), NodeUiKit.DARK_OAK))
	elif int(v["cost_gold"]) > 0:
		odds.text = "%d gold" % int(v["cost_gold"])
		odds.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.GOLD, NodeUiKit.DARK_OAK))
	else:
		odds.text = "Certain"
		odds.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.PEWTER, NodeUiKit.DARK_OAK))
	b.add_child(odds)
	b.accessibility_name = "%s. %s" % [str(v["text"]), odds.text]
	var id := StringName(str(v["id"]))
	b.pressed.connect(_on_choice.bind(id))
	b.focus_entered.connect(_show_hint.bind(b))
	b.mouse_entered.connect(_show_hint.bind(b))
	b.set_meta(&"option_id", id)
	b.set_meta(&"warn", bool(v.get("warn_low_hp", false)))
	return b


func _hint_text(v: Dictionary) -> String:
	if not bool(v["available"]):
		return str(v["reason"])
	var s: String = ""
	if bool(v["has_check"]):
		var parts: PackedStringArray = []
		for p: Dictionary in v["parts"]:
			if int(p["value"]) != 0 or parts.is_empty():
				parts.append("%+d %s" % [int(p["value"]), str(p["label"])])
		s = "%s  ·  DC %d %s  ·  %d%% (%d%% with a Luck reroll)" % [", ".join(parts), int(v["dc"]), str(v["dc_name"]),
			roundi(float(v["chance"]) * 100.0), roundi(float(v["chance_luck"]) * 100.0)]
		if int(v.get("advantage", 0)) > 0:
			s += "  ·  Advantage"
		elif int(v.get("advantage", 0)) < 0:
			s += "  ·  Disadvantage"
	else:
		s = "No roll. The outcome is certain."
	if bool(v.get("warn_low_hp", false)):
		s += "\nYou are badly hurt, and this could end in a fight."
	return s


func _show_hint(b: Button) -> void:
	_hint.text = str(b.get_meta(&"hint", ""))
	_hint.add_theme_color_override(&"font_color", NodeUiKit.text_colour(NodeUiKit.EMBER_RED if bool(b.get_meta(&"warn", false)) else NodeUiKit.BONE))


func _on_choice(option_id: StringName) -> void:
	if _busy or _runner.state != EventRunner.State.OPEN:
		return
	_busy = true
	_text.complete()
	for c: Node in _choices.get_children():
		(c as Button).disabled = true
	var roll: RollResult = _runner.choose(option_id)
	if _runner.state != EventRunner.State.ROLLED:
		_busy = false
		_show_options()
		return
	AudioDirector.play_sfx(&"ui_confirm")
	if roll != null:
		await NodeUiKit.present_roll(self, roll, _run.luck, _reroll)
	var outcome: Dictionary = _runner.resolve()
	for f: Variant in outcome.get("flags_changed", []):
		Bus.flag_changed.emit(StringName(str(f)), EventEffects.read_flag(_db, _run, Profile.data, str(f)))
	_save_progress(outcome)
	_show_outcome(outcome)
	_busy = false


func _reroll() -> RollResult:
	return _runner.reroll() if _runner.can_reroll() else _runner.roll()


func _show_outcome(outcome: Dictionary) -> void:
	_refresh_status()
	_choices.visible = false
	_hint.text = ""
	var narration: PackedStringArray = []
	for n: Variant in outcome.get("narration", []):
		narration.append(str(n))
	_text.reveal("\n".join(narration) if not narration.is_empty() else _runner.text())
	_fill_result(outcome.get("log", []), str(outcome.get("tier", "")))
	var pending: Array = outcome.get("pending", [])
	if not pending.is_empty():
		_show_pending(pending, outcome)
		return
	_add_continue(outcome)


func _fill_result(lines: Array, tier: String) -> void:
	for c: Node in _result_box.get_children():
		c.queue_free()
	_result_box.visible = true
	if tier in ["great", "success", "failure", "fumble"]:
		var names: Dictionary = {"great": "Great success", "success": "Success", "failure": "Failure", "fumble": "Fumble"}
		var colours: Dictionary = {"great": NodeUiKit.SPARK, "success": NodeUiKit.LICHEN, "failure": NodeUiKit.EMBER_RED, "fumble": NodeUiKit.PEWTER}
		_result_box.add_child(NodeUiKit.label(str(names[tier]).to_upper(), colours[tier], &"heading", true))
	for l: Variant in lines:
		var line: Label = NodeUiKit.label(str(l), NodeUiKit.line_colour(str(l)), &"body", true)
		line.modulate.a = 0.0
		_result_box.add_child(line)
		var t := create_tween()
		t.tween_interval(0.12 * float(line.get_index()))
		t.tween_property(line, "modulate:a", 1.0, 0.12)


func _show_pending(pending: Array, outcome: Dictionary) -> void:
	var p: Dictionary = pending[0]
	_result_box.add_child(NodeUiKit.label(str(p.get("prompt", "Choose")), NodeUiKit.STRAW, &"body"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	_result_box.add_child(row)
	for option: Variant in p.get("options", []):
		var b := Button.new()
		var id: String = str(option)
		b.text = str(_db.spell(id).get("name", id.capitalize())) if str(p.get("kind", "")) == "spell_scroll" else id.capitalize()
		b.custom_minimum_size = Vector2(80, 24)
		b.pressed.connect(func() -> void:
			_runner.resolve_pending(p, id)
			pending.remove_at(0)
			_save_progress(outcome)
			row.queue_free()
			_result_box.add_child(NodeUiKit.label(b.text + " chosen", NodeUiKit.LICHEN, &"body", true))
			if pending.is_empty():
				_add_continue(outcome)
			else:
				_show_pending(pending, outcome))
		row.add_child(b)
	_wire_focus(row)
	(row.get_child(0) as Button).grab_focus.call_deferred()


func _add_continue(outcome: Dictionary) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(160, 26)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	if not bool(outcome.get("finished", true)):
		b.text = "Next hand"
		b.pressed.connect(func() -> void:
			b.queue_free()
			_show_options())
	elif not (outcome.get("start_fight", {}) as Dictionary).is_empty():
		b.text = "Fight!"
		b.pressed.connect(_finish)
	else:
		b.text = "Continue"
		b.pressed.connect(_finish)
		_offer_close()
	_result_box.add_child(b)
	b.grab_focus.call_deferred()


# The corner close button appears once the node is settled and does what
# Continue does (finger-sized on a phone). Esc stays the pause key here.
func _offer_close() -> void:
	if _closer == null:
		_closer = ModalCloser.attach(self, self, _finish, CloseRules.new(true, CloseRules.Outside.PASS))
		_closer.handle_cancel = false
	_closer.rules.closable = true


func _show_saved(saved: Dictionary) -> void:
	_text.reveal("\n".join(PackedStringArray(saved.get("narration", []))))
	_choices.visible = false
	_fill_result(saved.get("lines", []), "")
	_add_continue({"finished": true, "start_fight": saved.get("result", {}).get("start_fight", {})})


func _save_progress(outcome: Dictionary) -> void:
	var lines: Array = []
	var narration: Array = []
	var prev: Dictionary = _run.node_state.get("event", {})
	if str(prev.get("node_id", "")) == _run.node_id:
		lines = prev.get("lines", [])
		narration = prev.get("narration", [])
	lines.append_array(outcome.get("log", []))
	narration.append_array(outcome.get("narration", []))
	_run.node_state["event"] = {"node_id": _run.node_id, "event_id": _event_id,
		"resolved": _runner.state == EventRunner.State.RESOLVED, "result": _runner.completion_result(),
		"lines": lines, "narration": narration}
	if not _demo:
		SaveService.request_save(&"node_choice")


func _finish() -> void:
	if _busy:
		return
	_busy = true
	AudioDirector.play_sfx(&"ui_confirm")
	var result: Dictionary = _run.node_state.get("event", {}).get("result", _runner.completion_result())
	_runner.close()
	RunState.flow.complete_node(result)
	if _demo:
		SceneRouter.go(&"title")


func _refresh_status() -> void:
	_status.text = NodeUiKit.status_text(_run, EconomyRules.luck_cap(_db))


func _wire_focus(box: Container) -> void:
	var buttons: Array[Button] = []
	for c: Node in box.get_children():
		if c is Button and not (c as Button).disabled:
			buttons.append(c)
	for i: int in buttons.size():
		var prev: Button = buttons[(i - 1 + buttons.size()) % buttons.size()]
		var next: Button = buttons[(i + 1) % buttons.size()]
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(prev)
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(next)
		buttons[i].focus_neighbor_left = buttons[i].get_path_to(prev)
		buttons[i].focus_neighbor_right = buttons[i].get_path_to(next)
		buttons[i].focus_previous = buttons[i].get_path_to(prev)
		buttons[i].focus_next = buttons[i].get_path_to(next)

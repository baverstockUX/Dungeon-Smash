extends Control
## Composition root of the Hearth node (scene id "hearth", run-economy.md
## "Hearth node"). A campfire drawn in code with the options as cards below
## it: Rest, Upgrade weapon, Luck, and Brew (Hearth Kettle forge upgrade).
## Unavailable options stay visible, greyed, with their reason. One choice,
## then the reward lines and Continue, which calls
## [code]RunState.flow.complete_node({"choice": id})[/code]. The choice is
## saved in [code]RunData.node_state["hearth"][/code] so a reload resumes.
##
## Debug: [code]-- --route=hearth --demo --hp=N --luck=N --auto=<option_id>
## --shot=<png> --seconds=N[/code].

const CARD_SIZE := Vector2(148, 66)

var _db: GameDb
var _run: RunData
var _demo: bool = false
var _hearth: HearthOptions
var _fire: CampfireView
var _cards: HBoxContainer
var _result: VBoxContainer
var _status: Label
var _busy: bool = false
var _closer: ModalCloser


func _ready() -> void:
	_db = GameData.db
	_demo = NodeUiKit.ensure_demo_run(_db)
	_run = RunState.data
	NodeUiKit.apply_theme(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_hearth = HearthOptions.new(_db, Rng.streams, _run, Profile.data)
	_hearth.open(_run.node_state.get("hearth", {}))
	_run.node_state["hearth"] = _hearth.state
	_build()
	if _hearth.is_done():
		_show_result(_saved_lines())
	else:
		_show_options()
	AudioDirector.play_sfx(&"fire_crackle")
	Bus.settings_changed.connect(_on_settings_changed)
	PauseMenu.attach(self)
	NodeUiKit.schedule_shot(self)
	var auto: String = str(NodeUiKit.user_args().get("auto", ""))
	if OS.is_debug_build() and not auto.is_empty():
		get_tree().create_timer(1.0).timeout.connect(_choose.bind(StringName(auto)))


## The campfire's sound ([PositionalAmbience], balance.audio.ambience.campfire):
## the fire loop at a comfortable close level, swelling a little with the
## fire's crackle pops. No fire file yet: silence.
func _build_fire_sound() -> void:
	var audio: Dictionary = _db.balance("audio") if _db != null else {}
	var amb: Dictionary = audio.get("ambience", {}) if audio.get("ambience") is Dictionary else {}
	var cfg: Dictionary = amb.get("campfire", {}) if amb.get("campfire") is Dictionary else {}
	var fire_cfg: Dictionary = amb.get("fire", {}) if amb.get("fire") is Dictionary else {}
	var snd := PositionalAmbience.new()
	snd.name = "FireSound"
	snd.configure(cfg, AudioDirector, null)
	_fire.add_child(snd)
	var hf: HearthFire = _fire.fire()
	if hf != null:
		var i: int = snd.add_source(hf)
		hf.crackled.connect(snd.crackle.bind(i))
	var path: String = str(cfg.get("stream", fire_cfg.get("stream", "")))
	snd.start(AmbienceBed.load_loop(path), float(cfg.get("fade_in_s", 1.5)))


## Reduce motion toggled in Settings (the pause menu): the fire follows at once.
func _on_settings_changed(key: StringName) -> void:
	if key == &"reduce_motion" and _fire != null:
		_fire.set_reduced_motion(HearthFire.reduced_motion_from(Profile.data.effective_settings()))


func _build() -> void:
	var backdrop := NodeBackdrop.new()
	backdrop.warm = true
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var title: Label = NodeUiKit.label("The Hearth", NodeUiKit.STRAW, &"heading", true)
	title.position = Vector2(16, 2)
	add_child(title)
	var sub: Label = NodeUiKit.label("A banked fire in a quiet corner of the cellar. Take one comfort before moving on.", NodeUiKit.BONE, &"micro")
	sub.position = Vector2(150, 10)
	add_child(sub)

	_fire = CampfireView.new()
	_fire.position = Vector2(15, 30)
	_fire.size = Vector2(610, 176)
	_fire.tapped.connect(_on_fire_tapped)
	add_child(_fire)
	_build_fire_sound()
	var frame: PanelContainer = NodeUiKit.panel(NodeUiKit.outline_box(NodeUiKit.OAK))
	frame.position = Vector2(14, 29)
	frame.size = Vector2(612, 178)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	_cards = HBoxContainer.new()
	_cards.position = Vector2(15, 214)
	_cards.size = Vector2(610, CARD_SIZE.y)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override(&"separation", 6)
	add_child(_cards)

	_result = VBoxContainer.new()
	_result.position = Vector2(15, 214)
	_result.size = Vector2(610, 112)
	_result.alignment = BoxContainer.ALIGNMENT_CENTER
	_result.add_theme_constant_override(&"separation", 4)
	_result.visible = false
	add_child(_result)

	var strip: PanelContainer = NodeUiKit.panel(NodeUiKit.strip_box())
	strip.position = Vector2(15, 334)
	strip.size = Vector2(610, 20)
	add_child(strip)
	_status = NodeUiKit.label("", NodeUiKit.CANDLE, &"micro")
	strip.add_child(_status)
	_refresh_status()


func _show_options() -> void:
	for c: Node in _cards.get_children():
		c.queue_free()
	var first: Button = null
	for o: Dictionary in _hearth.options():
		if o["id"] == HearthOptions.BREW:
			_fire.kettle = true
		var b: Button = _make_card(o)
		_cards.add_child(b)
		if first == null and bool(o["available"]):
			first = b
	if first != null:
		first.grab_focus.call_deferred()


## A tap on the fire (owner playtest 2026-12-06): it flares and the first
## comfort on offer takes focus. Which comfort to take stays the player's
## choice, so the tap never picks one for them.
func _on_fire_tapped() -> void:
	AudioDirector.play_sfx(&"fire_crackle")
	if _busy or not _cards.visible:
		return
	for c: Node in _cards.get_children():
		if c is Button and not (c as Button).disabled:
			(c as Button).grab_focus()
			return


func _make_card(o: Dictionary) -> Button:
	var available: bool = bool(o["available"])
	var b := Button.new()
	b.custom_minimum_size = CARD_SIZE
	b.focus_mode = Control.FOCUS_ALL
	b.disabled = not available
	b.add_theme_stylebox_override(&"normal", NodeUiKit.oak_box(NodeUiKit.DARK_OAK if available else NodeUiKit.UMBRA))
	b.add_theme_stylebox_override(&"hover", NodeUiKit.oak_box(NodeUiKit.OAK, NodeUiKit.SPARK))
	b.add_theme_stylebox_override(&"focus", NodeUiKit.outline_box(NodeUiKit.SPARK))
	b.add_theme_stylebox_override(&"pressed", NodeUiKit.oak_box(NodeUiKit.TAN, NodeUiKit.SPARK))
	b.add_theme_stylebox_override(&"disabled", NodeUiKit.oak_box(NodeUiKit.UMBRA, NodeUiKit.DUSK))
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 6
	col.offset_top = 4
	col.offset_right = -6
	col.add_theme_constant_override(&"separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var name_l: Label = NodeUiKit.label(str(o["name"]), NodeUiKit.STRAW if available else NodeUiKit.ASH, &"body", true)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_l)
	var detail: Label = NodeUiKit.label(str(o["detail"]), NodeUiKit.BONE if available else NodeUiKit.ASH, &"micro", false, NodeUiKit.DARK_OAK if available else NodeUiKit.UMBRA)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(CARD_SIZE.x - 12, 0)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(detail)
	if not available:
		var why: Label = NodeUiKit.label(str(o["reason"]), NodeUiKit.EMBER_RED, &"micro", false, NodeUiKit.UMBRA)
		why.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(why)
	b.accessibility_name = "%s. %s%s" % [o["name"], o["detail"], "" if available else ". " + str(o["reason"])]
	b.pressed.connect(_choose.bind(o["id"] as StringName))
	return b


func _choose(id: StringName) -> void:
	if _busy or _hearth.is_done():
		return
	var lines: Array[String] = _hearth.choose(id)
	if lines.is_empty():
		AudioDirector.play_sfx(&"ui_denied")
		return
	_busy = true
	AudioDirector.play_sfx(&"ui_confirm")
	_fire.flare()
	_hearth.state["lines"] = Array(lines)
	_run.node_state["hearth"] = _hearth.state
	if not _demo:
		SaveService.request_save(&"node_choice")
	_refresh_status()
	_show_result(Array(lines))
	_busy = false


func _saved_lines() -> Array:
	return _hearth.state.get("lines", [])


func _show_result(lines: Array) -> void:
	_cards.visible = false
	_result.visible = true
	for c: Node in _result.get_children():
		c.queue_free()
	var chosen: String = str(_hearth.state.get("chosen", ""))
	var head: Label = NodeUiKit.label(_flavour(chosen), NodeUiKit.CANDLE, &"body")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.add_child(head)
	var gains: Label = NodeUiKit.label("   ".join(PackedStringArray(lines)), NodeUiKit.LICHEN, &"body", true)
	gains.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.add_child(gains)
	var b := Button.new()
	b.text = "Continue"
	b.custom_minimum_size = Vector2(160, 26)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_finish)
	_result.add_child(b)
	b.grab_focus.call_deferred()
	_offer_close()


# The corner close button appears once the node is settled and does what
# Continue does (finger-sized on a phone). Esc stays the pause key here.
func _offer_close() -> void:
	if _closer == null:
		_closer = ModalCloser.attach(self, self, _finish, CloseRules.new(true, CloseRules.Outside.PASS))
		_closer.handle_cancel = false
	_closer.rules.closable = true


func _flavour(chosen: String) -> String:
	match StringName(chosen):
		HearthOptions.REST:
			return "You sleep by the coals. The aches ease."
		HearthOptions.UPGRADE:
			return "You hone the edge until it sings."
		HearthOptions.LUCK:
			return "You turn a coin over the flames for luck."
		HearthOptions.BREW:
			return "The kettle hisses. Something useful comes of it."
	return ""


func _finish() -> void:
	if _busy:
		return
	_busy = true
	AudioDirector.play_sfx(&"ui_confirm")
	RunState.flow.complete_node({"choice": str(_hearth.state.get("chosen", ""))})
	if _demo:
		SceneRouter.go(&"title")


func _refresh_status() -> void:
	_status.text = NodeUiKit.status_text(_run, EconomyRules.luck_cap(_db))

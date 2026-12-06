class_name RollPanel
extends CanvasLayer
## The skill-check roll panel (d20-resolution.md R10, hud-and-menus.md
## rule 4). CONTRACT: [method present] and [signal closed].
##
## Pauses the game, swings an oak panel in like a hanging sign, tumbles a
## 64 px d20 that lands with a squash and a one-frame Candle flash on its
## numeral, slides in one oak tag per modifier, then shows the sum, the DC and
## a SUCCESS (tick) or FAILURE (cross) banner, plus NATURAL 20 or NATURAL 1.
## On a failed check with Luck held and a reroll callback, it offers
## "Spend Luck (n left)" with "Keep result" focused (hud AC 9). Accept (key,
## pad, click or tap) after 0.3 s skips to the result. Keyboard, gamepad and
## touch all work; roll speed (Normal, Fast, Instant) scales every timing.
## [codeblock]
## var panel: RollPanel = preload("res://src/ui/roll_panel/roll_panel.tscn").instantiate()
## add_child(panel)
## panel.present(result, run.luck, func() -> RollResult: return flow.reroll_check())
## var final: RollResult = await panel.closed
## [/codeblock]

## The player closed the panel; [param final] is the result that stands.
signal closed(final: RollResult)

## Canvas layer (overlays 20).
const LAYER: int = 20

var flow: RollPanelFlow

var _reroll: Callable
var _ui: Dictionary = {}
var _settings: Dictionary = {}
var _safe: bool = false
var _was_paused: bool = false
var _tumble_t: float = 0.0
var _land_frames: int = 0
var _shown_lines: int = 0
var _landed: bool = false

## Resting y of the big die inside its holder (room above for the hops).
const DIE_Y: int = 12

var _root: Control
var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _die: D20Glyph
var _die2: D20Glyph
var _dice_row: HBoxContainer
var _tags: HFlowContainer
var _sum: Label
var _target: Label
var _banner_row: HBoxContainer
var _banner_icon: PixelIcon
var _banner: Label
var _natural: Label
var _offer_row: HBoxContainer
var _spend: Button
var _keep: Button
var _continue: Button
var _hint: Label
var _closer: ModalCloser


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_ui = GameData.db.balance("ui") if GameData.db != null else {}
	_build()


## Shows [param result]. [param luck_available] is the Luck the player holds;
## [param reroll] spends one token and returns the new RollResult (pass an
## empty Callable when a reroll is not allowed).
func present(result: RollResult, luck_available: int, reroll: Callable = Callable()) -> void:
	_reroll = reroll
	_read_settings()
	var speed: float = _speed_factor()
	flow = RollPanelFlow.new(_f("check_tumble_s", 0.8) * speed, _f("check_mod_step_s", 0.15) * speed, _f("check_skip_after_s", 0.3))
	flow.state_changed.connect(_on_state)
	_was_paused = get_tree().paused
	get_tree().paused = true
	if SceneRouter.input_service != null:
		SceneRouter.input_service.release_all()
	visible = true
	_swing_in()
	_start(result, luck_available)


func _start(result: RollResult, luck: int) -> void:
	_tumble_t = 0.0
	_land_frames = 0
	_shown_lines = 0
	_landed = false
	for c: Node in _tags.get_children():
		c.queue_free()
	_title.text = _title_for(result)
	_sum.text = ""
	_target.text = RollText.target(result, _ui.get("dc_tiers", []))
	_target.visible = not _target.text.is_empty()
	_banner_row.modulate.a = 0.0
	_natural.text = ""
	_offer_row.visible = false
	_continue.visible = false
	_hint.visible = true
	_die.look = &"velvet" if result.kind == &"fortune" else &"bone"
	_die.face = (result.natural * 7) % 20 + 1
	_die.position.y = DIE_Y
	_die2.visible = result.dice.size() > 1
	if _die2.visible:
		_die2.look = &"dropped"
		_die2.face = _dropped_face(result)
	AudioDirector.play_sfx(&"ui_dice_tumble")
	flow.start(result, luck, _reroll.is_valid())
	if flow.state != RollPanelFlow.State.TUMBLING:
		_land()


func _process(delta: float) -> void:
	if flow == null or not visible:
		return
	_sync_close_rules()
	var before: RollPanelFlow.State = flow.state
	if before == RollPanelFlow.State.TUMBLING:
		_tumble_t += delta
		var frame_s: float = _f("tumble_frame_s", 0.05)
		var frame: int = int(_tumble_t / maxf(frame_s, 0.01))
		_die.face = (flow.result.natural * 7 + frame * 13) % 20 + 1
		var p: float = clampf(_tumble_t / maxf(flow.tumble_s, 0.01), 0.0, 1.0)
		# Two hops that shrink, whole-pixel offsets only.
		var hop: float = absf(sin(p * PI * 2.0)) * (1.0 - p) * 14.0
		_die.position.y = DIE_Y - roundf(hop)
		_die.squash_px = 0
	flow.advance(delta)
	if _land_frames > 0:
		_land_frames -= 1
		_die.squash_px = 2 if _land_frames > 1 else 0
		_die.flash = _land_frames == 1 and not _reduce_flashing()
		if _land_frames == 0:
			_die.flash = false


func _input(event: InputEvent) -> void:
	if not visible or flow == null:
		return
	var animating: bool = flow.state == RollPanelFlow.State.TUMBLING or flow.state == RollPanelFlow.State.REVEALING
	if not animating:
		return
	var pressed: bool = event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel")
	pressed = pressed or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
	pressed = pressed or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if pressed and flow.accept():
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------- state view

func _on_state(state: RollPanelFlow.State) -> void:
	match state:
		RollPanelFlow.State.REVEALING:
			_land()
			_reveal_lines()
		RollPanelFlow.State.RESOLVED, RollPanelFlow.State.OFFER:
			_land()
			_reveal_lines()
			_show_result()
			_sync_close_rules()
		RollPanelFlow.State.CLOSED:
			_close()


func _land() -> void:
	if _landed:
		return
	_landed = true
	_die.position.y = DIE_Y
	_die.face = flow.result.natural
	if flow.result.kind != &"fortune":
		_die.look = &"crit" if flow.result.natural == 20 else (&"fumble" if flow.result.natural == 1 else &"bone")
	_land_frames = 3
	AudioDirector.play_sfx(&"ui_dice_land")


func _reveal_lines() -> void:
	var lines: Array[Dictionary] = RollText.lines(flow.result)
	while _shown_lines < mini(flow.lines_shown, lines.size()):
		_add_tag(lines[_shown_lines])
		_shown_lines += 1


func _add_tag(line: Dictionary) -> void:
	var tag := PanelContainer.new()
	tag.theme_type_variation = &"PanelTag"
	var label := Label.new()
	label.theme_type_variation = &"LabelBody"
	label.text = RollText.tag(line)
	var v: int = int(line.get("value", 0))
	label.add_theme_color_override(&"font_color", UiPalette.semantic_text(&"success" if v > 0 else &"failure", UiPalette.SOOT, _safe))
	tag.add_child(label)
	_tags.add_child(tag)
	tag.modulate.a = 0.0
	var t: Tween = tag.create_tween()
	t.tween_property(tag, "modulate:a", 1.0, 0.1)
	AudioDirector.play_sfx(&"ui_tick")


func _show_result() -> void:
	var r: RollResult = flow.result
	_hint.visible = false
	_sum.text = RollText.equation(r) if r.kind != &"fortune" else "%s  (row %d)" % [RollText.equation(r), r.total()]
	var success: bool = r.success or r.kind == &"fortune"
	_banner.text = RollText.verdict(r)
	_banner.add_theme_color_override(&"font_color", UiPalette.semantic_text(&"success" if success else &"failure", UiPalette.SOOT, _safe))
	_banner_icon.icon = &"tick" if success else &"cross"
	# The 12 px pixel icon at a whole multiple, matched to the verdict text.
	var px: int = maxi(24, floori(_banner.get_theme_font_size(&"font_size") * 0.9 / 12.0) * 12)
	_banner_icon.custom_minimum_size = Vector2(px, px)
	_banner_icon.visible = r.kind != &"fortune"
	_natural.text = RollText.natural_tag(r)
	_natural.add_theme_color_override(&"font_color", UiPalette.semantic_text(&"crit_hi" if r.natural == 20 else &"fumble", UiPalette.SOOT, _safe))
	_banner_row.modulate.a = 1.0
	_banner_row.pivot_offset = (_banner_row.size / 2.0).floor()
	_banner_row.scale = Vector2(1.8, 1.8)
	var t: Tween = create_tween()
	t.tween_property(_banner_row, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioDirector.play_sfx(&"ui_success" if success else &"ui_failure")
	if flow.offer_visible():
		_offer_row.visible = true
		_spend.text = RollText.luck_offer(flow.luck)
		_continue.visible = false
		UiFocus.chain([_keep, _spend], false)
		_keep.grab_focus()
	else:
		_offer_row.visible = false
		_continue.visible = true
		_continue.grab_focus()


func _on_spend() -> void:
	if not _reroll.is_valid() or flow.state != RollPanelFlow.State.OFFER:
		return
	var next: Variant = _reroll.call()
	if not (next is RollResult):
		push_warning("RollPanel: reroll callback did not return a RollResult")
		flow.keep()
		return
	(next as RollResult).rerolled = true
	_offer_row.visible = false
	_start(next, flow.luck - 1)


func _on_keep() -> void:
	flow.keep()


func _sync_close_rules() -> void:
	if _closer == null or flow == null:
		return
	var st: RollPanelFlow.State = flow.state
	_closer.rules.busy = st == RollPanelFlow.State.TUMBLING or st == RollPanelFlow.State.REVEALING or st == RollPanelFlow.State.IDLE
	_closer.rules.outside = CloseRules.Outside.NUDGE if st == RollPanelFlow.State.OFFER else CloseRules.Outside.CLOSE


func _on_close_requested() -> void:
	match flow.state if flow != null else RollPanelFlow.State.IDLE:
		RollPanelFlow.State.RESOLVED:
			_on_continue()
		RollPanelFlow.State.OFFER:
			_on_keep()


func _on_continue() -> void:
	if flow.state == RollPanelFlow.State.RESOLVED:
		flow.accept()


func _close() -> void:
	var final: RollResult = flow.result
	var t: Tween = create_tween()
	t.tween_property(_panel, "scale:y", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_dim, "modulate:a", 0.0, 0.1)
	await t.finished
	visible = false
	get_tree().paused = _was_paused
	closed.emit(final)


# ----------------------------------------------------------------- build

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = preload("res://assets/ui/theme.tres")
	add_child(_root)
	_dim = ColorRect.new()
	_dim.color = Color(UiPalette.INK, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(centre)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"PanelOak"
	_panel.custom_minimum_size = Vector2(340, 0)
	centre.add_child(_panel)
	UiFit.keep_on_screen(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	_panel.add_child(box)
	_title = Label.new()
	_title.theme_type_variation = &"LabelHeading"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_dice_row = HBoxContainer.new()
	_dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dice_row.custom_minimum_size = Vector2(0, 80)
	_dice_row.add_theme_constant_override(&"separation", 10)
	box.add_child(_dice_row)
	var die_holder := Control.new()
	die_holder.custom_minimum_size = Vector2(64, 78)
	_dice_row.add_child(die_holder)
	_die = D20Glyph.new()
	_die.die_size = 64
	_die.numeral_size = 24
	_die.position = Vector2(0, 0)
	die_holder.add_child(_die)
	_die.position = Vector2(0, DIE_Y)
	_die2 = D20Glyph.new()
	_die2.die_size = 40
	_die2.numeral_size = 14
	_die2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dice_row.add_child(_die2)
	_tags = HFlowContainer.new()
	_tags.alignment = FlowContainer.ALIGNMENT_CENTER
	_tags.add_theme_constant_override(&"h_separation", 3)
	_tags.add_theme_constant_override(&"v_separation", 3)
	box.add_child(_tags)
	_sum = Label.new()
	_sum.theme_type_variation = &"LabelBody"
	_sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_sum)
	_target = Label.new()
	_target.theme_type_variation = &"LabelBody"
	_target.add_theme_color_override(&"font_color", UiPalette.STRAW)
	_target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_target)
	_banner_row = HBoxContainer.new()
	_banner_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_row.add_theme_constant_override(&"separation", 4)
	box.add_child(_banner_row)
	_banner_icon = PixelIcon.new()
	_banner_icon.icon = &"tick"
	# Shown at 2x (whole-pixel scale) beside the verdict word.
	_banner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_banner_icon.custom_minimum_size = Vector2(24, 24)
	_banner_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_banner_row.add_child(_banner_icon)
	_banner = Label.new()
	_banner.theme_type_variation = &"LabelTitle"
	_banner_row.add_child(_banner)
	_natural = Label.new()
	_natural.theme_type_variation = &"LabelMicro"
	_natural.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_natural)
	_offer_row = HBoxContainer.new()
	_offer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_offer_row.add_theme_constant_override(&"separation", 8)
	box.add_child(_offer_row)
	_keep = _button(tr("Keep result"), _on_keep)
	_offer_row.add_child(_keep)
	_spend = _button("", _on_spend)
	_spend.theme_type_variation = &"ButtonDanger"
	_offer_row.add_child(_spend)
	_continue = _button(tr("Continue"), _on_continue)
	_continue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_continue)
	_hint = Label.new()
	_hint.theme_type_variation = &"LabelMicro"
	_hint.text = tr("Press to skip")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	# The roll is never closed while the die is in the air (the close button
	# greys out; a tap still skips). Once it lands, the close button, cancel
	# and back keep the result; a tap outside continues, or nudges Keep and
	# Spend Luck while that choice is open.
	_closer = ModalCloser.attach(_root, _panel, _on_close_requested, CloseRules.new())


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.accessibility_name = text
	b.custom_minimum_size = Vector2(96, _touch_h())
	b.pressed.connect(cb)
	b.focus_entered.connect(func() -> void: AudioDirector.play_sfx(&"ui_move"))
	return b


func _swing_in() -> void:
	_panel.pivot_offset = Vector2(roundf(_panel.size.x / 2.0), 0)
	_panel.scale = Vector2(1.0, 0.0)
	_dim.modulate.a = 0.0
	var t: Tween = create_tween()
	t.tween_property(_panel, "scale:y", 1.0, _f("panel_swing_s", 0.14)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_dim, "modulate:a", 1.0, 0.12)


# ---------------------------------------------------------------- helpers

func _title_for(r: RollResult) -> String:
	match r.kind:
		&"fortune":
			return tr("Fortune Roll")
		&"save":
			return tr("%s save") % RollText.stat_name(r.stat)
		&"attack":
			return tr("Attack roll")
	return tr("%s check") % RollText.stat_name(r.stat) if r.stat != &"" else tr("Check")


static func _dropped_face(r: RollResult) -> int:
	var kept: bool = false
	for d: int in r.dice:
		if d == r.natural and not kept:
			kept = true
			continue
		return d
	return r.natural


func _read_settings() -> void:
	var defaults: Variant = _ui.get("settings_defaults", {})
	_settings = (defaults as Dictionary).duplicate() if defaults is Dictionary else {}
	_settings.merge(Profile.data.effective_settings(), true)
	_safe = AccessibilityApplier.colourblind(_settings)


func _speed_factor() -> float:
	var factors: Variant = _ui.get("roll_speed_factors", {})
	var key: String = str(_settings.get("roll_speed", "normal"))
	if factors is Dictionary and (factors as Dictionary).has(key):
		return float(factors[key])
	return 1.0


func _reduce_flashing() -> bool:
	return AccessibilityApplier.reduce_flashing(_settings)


func _touch_h() -> int:
	if SceneRouter.input_service.scheme != InputService.SCHEME_TOUCH:
		return 22
	var s: float = float(get_window().size.y) / 360.0
	return maxi(20, UiFormat.touch_target(s, _f("touch_min_target_css", 44)))


func _f(key: String, fallback: float) -> float:
	var v: Variant = _ui.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback

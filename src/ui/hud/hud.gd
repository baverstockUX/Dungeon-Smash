class_name Hud
extends CanvasLayer
## The in-run HUD (hud-and-menus.md rule 3, art bible 7 "HUD visuals").
## CONTRACT: [method bind_player], [method show_boss], [method hide_boss].
##
## Left: heart and HP bar with a damage trail and low-health warning, mana
## bar with the spell-cost tick, level badge with an XP ring. Right (right
## edge from Formula 3, moved in when touch controls show): gold with a coin,
## pending Embers, Luck tokens as little d20 pips, and the relic strip with
## tooltips. Top centre: act and row, and the wave counter. Bottom: the boss
## bar with name, phase pips and phase notches. Crit, fumble and save popups
## come from [code]Bus.roll_presented[/code].
##
## The HUD only reads state: [code]RunState.data[/code] each frame (cheap
## integer compares), the bound player's signals and the boss's signals.
## Everything scales with the HUD scale setting and re-reads settings on
## [code]Bus.settings_changed[/code].
## [codeblock]
## var hud: Hud = preload("res://src/ui/hud/hud.tscn").instantiate()
## add_child(hud)
## hud.bind_player(player)
## hud.show_boss(boss)
## [/codeblock]

## Canvas layer of the HUD (architecture 9: HUD 10).
const LAYER: int = 10

var _db: GameDb
var _settings: Dictionary = {}
var _ui: Dictionary = {}
var _safe: bool = false
var _player: Node2D
var _boss: Node2D
var _time: float = 0.0

# Cached run values, so the HUD reacts only to changes.
var _gold: int = -1
var _gold_shown: float = 0.0
var _embers: int = -1
var _luck: int = -1
var _level: int = -1
var _xp: int = -1
var _act: int = -1
var _row: int = -1
var _relic_key: String = ""

var _root: Control
var _popups: Control
var _heart: PixelIcon
var _hp_bar: StatBar
var _hp_label: Label
var _droplet: PixelIcon
var _mana_bar: StatBar
var _mana_label: Label
var _ring: XpRing
var _lv_label: Label
var _xp_label: Label
var _right: Control
var _coin: PixelIcon
var _gold_label: Label
var _ember_icon: PixelIcon
var _ember_label: Label
var _luck_box: HBoxContainer
var _relic_box: HBoxContainer
var _relic_more: Label
var _act_label: Label
var _wave_label: Label
var _banner: Label
var _boss_box: Control
var _boss_name: Label
var _boss_bar: StatBar
var _boss_phases: HBoxContainer
var _boss_phase: int = 1
var _hp: int = 0
var _hp_max: int = 1


func _ready() -> void:
	layer = LAYER
	UiShell.install(SceneRouter)
	_db = GameData.db
	_ui = _db.balance("ui") if _db != null else {}
	_build()
	_read_settings()
	Bus.roll_presented.connect(_on_roll_presented)
	Bus.settings_changed.connect(func(_k: StringName) -> void: _read_settings())
	Bus.input_scheme_changed.connect(func(_s: StringName) -> void: _layout())
	get_viewport().size_changed.connect(_layout)
	_poll_run(true)
	_layout()


## Binds the HUD to the player (a PlayerBody: signals hp_changed(hp, max_hp)
## and mana_changed(mana, max_mana), [code]var health: Health[/code]).
## Typed as CharacterBody2D so the HUD loads before the player module does.
func bind_player(player: CharacterBody2D) -> void:
	if _player != null and is_instance_valid(_player):
		if _player.has_signal(&"hp_changed") and _player.is_connected(&"hp_changed", _on_hp_changed):
			_player.disconnect(&"hp_changed", _on_hp_changed)
		if _player.has_signal(&"mana_changed") and _player.is_connected(&"mana_changed", _on_mana_changed):
			_player.disconnect(&"mana_changed", _on_mana_changed)
	_player = player
	if player == null:
		return
	if player.has_signal(&"hp_changed"):
		player.connect(&"hp_changed", _on_hp_changed)
	if player.has_signal(&"mana_changed"):
		player.connect(&"mana_changed", _on_mana_changed)
	var health: Variant = player.get(&"health")
	if health is Health:
		_hp = (health as Health).hp
		_hp_max = (health as Health).max_hp
		_hp_bar.reset(_hp, _hp_max)
		_hp_label.text = UiFormat.fraction(_hp, _hp_max)
	var mana: int = int(player.get(&"mana")) if player.get(&"mana") != null else 0
	var max_mana: Variant = player.get(&"max_mana")
	var mm: int = int(max_mana) if max_mana != null else maxi(mana, 1)
	_mana_bar.reset(mana, mm)
	_mana_label.text = str(mana)
	_update_spell_tick()


## Shows the boss bar for [param boss] (an EnemyBody with [code]is_boss[/code],
## [code]display_name[/code], [code]health[/code] and signal
## [code]phase_changed(phase)[/code]). Phase notches come from
## [code]phase_thresholds()[/code] (HP fractions) or the entry's "phases".
func show_boss(boss: CharacterBody2D) -> void:
	hide_boss()
	_boss = boss
	if boss == null:
		return
	var display: Variant = boss.get(&"display_name")
	var id: String = str(boss.get(&"enemy_id")) if boss.get(&"enemy_id") != null else ""
	var boss_name: String = str(display) if display != null and str(display) != "" else str(_db.enemy(id).get("display_name", _db.enemy(id).get("name", id.capitalize()))) if _db != null else id
	_boss_name.text = boss_name
	# A name wider than the bar shrinks to Micro (hud-and-menus.md Edge Cases).
	var font: Font = _boss_name.get_theme_font(&"font")
	var heading: int = _boss_name.get_theme_font_size(&"font_size")
	_boss_name.remove_theme_font_size_override(&"font_size")
	if font.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, heading).x > _boss_box.size.x:
		_boss_name.add_theme_font_size_override(&"font_size", UiThemeBuilder.role_size(&"micro", AccessibilityApplier.text_scale_pct(_settings)))
	_layout()
	var health: Variant = boss.get(&"health")
	if health is Health:
		_boss_bar.reset((health as Health).hp, (health as Health).max_hp)
		(health as Health).changed.connect(_on_boss_hp)
	_boss_bar.notches = _phase_notches(boss, id)
	_boss_phase = 1
	_rebuild_phase_pips(_boss_bar.notches.size() + 1)
	if boss.has_signal(&"phase_changed"):
		boss.connect(&"phase_changed", _on_boss_phase)
	if boss.has_signal(&"killed"):
		boss.connect(&"killed", func(_b: Variant) -> void: hide_boss())
	_boss_box.visible = true
	_boss_box.modulate.a = 0.0
	var t: Tween = create_tween()
	_boss_box.position.y += 12
	t.set_parallel(true)
	t.tween_property(_boss_box, "modulate:a", 1.0, 0.25)
	t.tween_property(_boss_box, "position:y", _boss_box.position.y - 12, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Phase thresholds as HP fractions: EnemyBody.phase_thresholds(), else a
# phase_thresholds property, else the enemy entry's "phases" list.
func _phase_notches(boss: Node, id: String) -> PackedFloat32Array:
	var t: Variant = null
	if boss.has_method(&"phase_thresholds"):
		t = boss.call(&"phase_thresholds")
	elif boss.get(&"phase_thresholds") != null:
		t = boss.get(&"phase_thresholds")
	elif _db != null:
		t = _db.enemy(id).get("phases", [])
	var out := PackedFloat32Array()
	if t is Array or t is PackedFloat32Array:
		for v: Variant in t:
			if v is float or v is int:
				out.append(float(v))
	return out


## Hides the boss bar.
func hide_boss() -> void:
	if _boss != null and is_instance_valid(_boss):
		var health: Variant = _boss.get(&"health")
		if health is Health and (health as Health).changed.is_connected(_on_boss_hp):
			(health as Health).changed.disconnect(_on_boss_hp)
		if _boss.has_signal(&"phase_changed") and _boss.is_connected(&"phase_changed", _on_boss_phase):
			_boss.disconnect(&"phase_changed", _on_boss_phase)
	_boss = null
	if _boss_box != null:
		_boss_box.visible = false
	_layout()


## Shows a centre banner ("Room cleared", "Wave 2") for balance.ui.banner_s.
func show_banner(text: String) -> void:
	_banner.text = text
	_banner.visible = true
	_banner.modulate.a = 1.0
	_banner.scale = Vector2(1.0, 0.0)
	var t: Tween = create_tween()
	t.tween_property(_banner, "scale", Vector2.ONE, _f("panel_swing_s", 0.14)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(_f("banner_s", 1.2))
	t.tween_property(_banner, "modulate:a", 0.0, 0.2)
	t.tween_callback(func() -> void: _banner.visible = false)


## Shows "Wave i/n" at the top centre; [param total] 0 hides it (outside
## Fight and Elite rooms).
func set_wave(index: int, total: int) -> void:
	_wave_label.visible = total > 0
	_wave_label.text = "Wave %d/%d" % [index, total]
	_layout()


func _process(delta: float) -> void:
	_time += delta
	_poll_run(false)
	_animate_low_hp()
	if absf(_gold_shown - _gold) > 0.01:
		_gold_shown = move_toward(_gold_shown, _gold, maxf(absf(_gold - _gold_shown) * 8.0, 20.0) * delta)
		var shown: String = str(roundi(_gold_shown))
		var regrow: bool = shown.length() != _gold_label.text.length()
		_gold_label.text = shown
		# Tabular figures: the width only changes with the digit count.
		if regrow:
			_layout()


# ------------------------------------------------------------------ build

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = preload("res://assets/ui/theme.tres")
	add_child(_root)
	_popups = Control.new()
	_popups.name = "Popups"
	_popups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popups.theme = _root.theme
	add_child(_popups)

	_heart = _icon(&"heart", Vector2(6, 6))
	_hp_bar = _bar(Vector2(20, 7), Vector2(120, 10))
	_hp_bar.set_timing(_f("chip_delay_s", 0.4), _f("chip_drain_per_s", 1.5))
	_hp_label = _label(Vector2(144, 6), "0/0")
	_droplet = _icon(&"droplet", Vector2(6, 20))
	_mana_bar = _bar(Vector2(20, 23), Vector2(120, 6))
	_mana_label = _label(Vector2(144, 19), "0")
	_ring = XpRing.new()
	_root.add_child(_ring)
	_lv_label = _label(Vector2.ZERO, "Lv 1")
	_lv_label.add_theme_color_override(&"font_color", UiPalette.STRAW)
	_xp_label = _label(Vector2.ZERO, "")
	_xp_label.add_theme_color_override(&"font_color", UiPalette.BONE)

	_right = Control.new()
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_right)
	_coin = PixelIcon.new()
	_coin.icon = &"coin"
	_right.add_child(_coin)
	_gold_label = Label.new()
	_gold_label.theme_type_variation = &"LabelHud"
	_right.add_child(_gold_label)
	_ember_icon = PixelIcon.new()
	_ember_icon.icon = &"ember"
	_right.add_child(_ember_icon)
	_ember_label = Label.new()
	_ember_label.theme_type_variation = &"LabelHud"
	_right.add_child(_ember_label)
	_luck_box = HBoxContainer.new()
	_luck_box.add_theme_constant_override(&"separation", 1)
	_right.add_child(_luck_box)
	_relic_box = HBoxContainer.new()
	_relic_box.add_theme_constant_override(&"separation", 2)
	_relic_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(_relic_box)
	_relic_more = Label.new()
	_relic_more.theme_type_variation = &"LabelHud"

	_act_label = _label(Vector2.ZERO, "")
	_act_label.add_theme_color_override(&"font_color", UiPalette.STRAW)
	_wave_label = _label(Vector2.ZERO, "")
	_wave_label.visible = false

	_banner = Label.new()
	_banner.theme_type_variation = &"LabelTitle"
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.visible = false
	_root.add_child(_banner)

	_boss_box = Control.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	_root.add_child(_boss_box)
	_boss_name = Label.new()
	_boss_name.theme_type_variation = &"LabelHeading"
	# Over the game world: the HUD's outline and drop shadow, Heading size.
	_boss_name.add_theme_constant_override(&"outline_size", UiThemeBuilder.WORLD_OUTLINE)
	_boss_name.add_theme_color_override(&"font_outline_color", UiPalette.INK)
	_boss_name.add_theme_color_override(&"font_shadow_color", Color(UiPalette.INK, 0.6))
	_boss_name.add_theme_constant_override(&"shadow_offset_y", 1)
	_boss_name.add_theme_constant_override(&"shadow_outline_size", UiThemeBuilder.WORLD_OUTLINE)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	_boss_bar = StatBar.new()
	_boss_bar.configure(UiPalette.EMBER_RED, UiPalette.WINE, UiPalette.STRAW)
	_boss_bar.set_timing(_f("chip_delay_s", 0.4), _f("chip_drain_per_s", 1.5))
	_boss_box.add_child(_boss_bar)
	_boss_phases = HBoxContainer.new()
	_boss_phases.add_theme_constant_override(&"separation", 2)
	_boss_box.add_child(_boss_phases)


func _icon(id: StringName, at: Vector2) -> PixelIcon:
	var i := PixelIcon.new()
	i.icon = id
	i.position = at
	_root.add_child(i)
	return i


func _bar(at: Vector2, sz: Vector2) -> StatBar:
	var b := StatBar.new()
	b.position = at
	b.size = sz
	_root.add_child(b)
	return b


func _label(at: Vector2, text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = &"LabelHud"
	l.position = at
	l.text = text
	_root.add_child(l)
	return l


# ------------------------------------------------------------------ layout

func _layout() -> void:
	if _root == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var s: float = AccessibilityApplier.ui_scale(_settings)
	AccessibilityApplier.fit_scaled(_root, vp, s)
	_popups.size = vp
	var w: float = _root.size.x
	var h: float = _root.size.y
	var touch: bool = SceneRouter.input_service.scheme == InputService.SCHEME_TOUCH
	var fs: int = _hp_label.get_theme_font_size(&"font_size")
	var line_h: float = _line_h(_hp_label)
	# Left cluster: HP row, mana row, level badge row (HudLayout).
	var rows: PackedFloat32Array = HudLayout.left_rows(fs)
	_heart.position = Vector2(6, rows[0] - 6)
	_hp_bar.position = Vector2(20, rows[0] - 5)
	_hp_label.position = Vector2(144, HudLayout.centred_y(rows[0], line_h))
	_droplet.position = Vector2(6, rows[1] - 6)
	_mana_bar.position = Vector2(20, rows[1] - 3)
	_mana_label.position = Vector2(144, HudLayout.centred_y(rows[1], line_h))
	_ring.position = Vector2(4, rows[2] - XpRing.SIZE / 2.0)
	_lv_label.position = Vector2(4 + XpRing.SIZE + 4, HudLayout.centred_y(rows[2], line_h))
	_xp_label.position = Vector2(_lv_label.position.x + _text_w(_lv_label) + 4, _lv_label.position.y)
	var left_bottom: float = rows[2] + XpRing.SIZE / 2.0
	# Formula 3 in viewport px, converted into the scaled root's space.
	var x_r: float = w - (vp.x - UiFormat.right_edge(vp.x, touch, 1.0)) / s
	# Right cluster row 1: [luck pips] [ember n] [coin gold], right-aligned.
	var label_y: float = HudLayout.centred_y(rows[0], line_h)
	var x: float = x_r
	x -= _text_w(_gold_label)
	_gold_label.position = Vector2(roundf(x), label_y)
	x -= 14
	_coin.position = Vector2(roundf(x), rows[0] - 6)
	x -= 8 + _text_w(_ember_label)
	_ember_label.position = Vector2(roundf(x), label_y)
	x -= 14
	_ember_icon.position = Vector2(roundf(x), rows[0] - 6)
	_ember_icon.visible = _embers > 0
	_ember_label.visible = _embers > 0
	if _embers <= 0:
		x = _coin.position.x
	_luck_box.reset_size()
	x -= 8 + _luck_box.size.x
	_luck_box.position = Vector2(roundf(x), HudLayout.centred_y(rows[0], _luck_box.size.y))
	# Row 2: relic strip, right-aligned under row 1.
	_relic_box.reset_size()
	_relic_box.position = Vector2(roundf(x_r - _relic_box.size.x), roundf(rows[0] + maxf(line_h / 2.0, 8.0) + 3.0))
	# Top centre, unless the right cluster reaches it (large HUD scale with
	# touch controls): then act and wave move under the level badge.
	var centre_half: float = maxf(_text_w(_act_label), _text_w(_wave_label)) / 2.0 + 6.0
	var right_left: float = minf(_luck_box.position.x, _relic_box.position.x)
	var left_right: float = maxf(_hp_label.position.x + _text_w(_hp_label), _mana_label.position.x + _text_w(_mana_label))
	var crowded: bool = right_left < w / 2.0 + centre_half or left_right > w / 2.0 - centre_half
	var lines: PackedFloat32Array = HudLayout.centre_lines(fs, line_h, crowded, left_bottom)
	for l: Label in [_act_label, _wave_label]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if crowded else HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(minf(w, 220.0) if crowded else w, line_h)
	_act_label.position = Vector2(6, lines[0]) if crowded else Vector2(0, lines[0])
	_wave_label.position = Vector2(6, lines[1]) if crowded else Vector2(0, lines[1])
	# Banner band: the middle third's upper half (y 120 to 180 at 1x).
	_banner.position = Vector2(0, roundf(h / 3.0))
	_banner.size = Vector2(w, roundf(h / 6.0))
	_banner.pivot_offset = (_banner.size / 2.0).floor()
	# Boss bar: name over a 300x8 bar, 8 px above the bottom edge.
	var bar_w: float = minf(300.0, w - 40.0)
	var box: Dictionary = HudLayout.boss_box(h, _line_h(_boss_name))
	_boss_box.position = Vector2(roundf((w - bar_w) / 2.0), box["top"])
	_boss_box.size = Vector2(bar_w, box["height"])
	_boss_name.position = Vector2(0, 0)
	_boss_name.size = Vector2(bar_w, box["bar_y"])
	_boss_bar.position = Vector2(0, box["bar_y"])
	_boss_bar.size = Vector2(bar_w, box["bar_h"])
	_boss_phases.reset_size()
	_boss_phases.position = Vector2(bar_w - _boss_phases.size.x, float(box["bar_y"]) - 6.0)


# Line height of a label's font at its current size.
func _line_h(l: Label) -> float:
	var font: Font = l.get_theme_font(&"font")
	return ceilf(font.get_height(l.get_theme_font_size(&"font_size")))


# Width of a label's current text (labels resize a frame late after a change).
func _text_w(l: Label) -> float:
	var font: Font = l.get_theme_font(&"font")
	var fs: int = l.get_theme_font_size(&"font_size")
	return ceilf(font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 2.0


# ---------------------------------------------------------------- run state

func _poll_run(force: bool) -> void:
	if not RunState.has_run() and not force:
		return
	var run: RunData = RunState.data
	if run == null:
		return
	var changed_layout: bool = false
	if run.gold != _gold:
		if _gold >= 0 and run.gold > _gold:
			_bounce(_coin)
		_gold = run.gold
		if force:
			_gold_shown = _gold
			_gold_label.text = str(_gold)
		changed_layout = true
	if run.embers_pending != _embers:
		if _embers >= 0 and run.embers_pending > _embers:
			_bounce(_ember_icon)
		_embers = run.embers_pending
		_ember_label.text = str(_embers)
		changed_layout = true
	if run.luck != _luck:
		_set_luck(run.luck, _luck >= 0)
		changed_layout = true
	if run.level != _level or run.xp != _xp:
		var levelled: bool = _level > 0 and run.level > _level
		_level = run.level
		_xp = run.xp
		_update_xp(levelled)
		changed_layout = true
	if run.act != _act or run.row != _row:
		_act = run.act
		_row = run.row
		_act_label.text = UiFormat.act_row(_act, _row)
		changed_layout = true
	var key: String = _relic_signature(run.relics)
	if key != _relic_key:
		var added: bool = run.relics.size() > _relic_key.count(",") and _relic_key != ""
		_relic_key = key
		_rebuild_relics(run.relics, added)
		changed_layout = true
	if changed_layout:
		_layout()


func _relic_signature(relics: Array[Dictionary]) -> String:
	var parts := PackedStringArray()
	for r: Dictionary in relics:
		parts.append(str(r.get("id", "")))
	return ",".join(parts) + ","


func _set_luck(n: int, animate: bool) -> void:
	var cap: int = _db.balance_int("luck", "luck_max", 3) if _db != null else 3
	for c: Node in _luck_box.get_children():
		c.queue_free()
	for i: int in cap:
		var pip := D20Glyph.new()
		pip.die_size = 14
		pip.face = 0
		pip.look = &"crit" if i < n else &"hollow"
		pip.accessibility_name = "Luck token" if i < n else "Empty Luck slot"
		_luck_box.add_child(pip)
		if animate and i < n and i >= _luck:
			_bounce(pip)
	_luck = n


func _update_xp(levelled: bool) -> void:
	var need: int = _xp_needed(_level)
	_ring.level = _level
	_ring.progress = UiFormat.xp_fraction(_xp, need)
	_lv_label.text = "Lv %d" % _level
	_xp_label.text = "MAX" if need <= 0 else UiFormat.fraction(_xp, need)
	if levelled:
		_ring.flash = 0.0 if _reduce_flashing() else 1.0
		var t: Tween = create_tween()
		t.tween_property(_ring, "flash", 0.0, 0.5)
		_popup(&"level", "LEVEL UP", _player_screen_pos(Vector2(0, -52)))


# XP to go from level L to L+1 (progression.md F1: round(base x L^exp),
# capped). Read on use so hot reload applies.
func _xp_needed(level: int) -> int:
	if _db == null:
		return 0
	var cap: int = _db.balance_int("progression", "level_cap", 10)
	if level >= cap:
		return 0
	var base: float = _db.balance_float("progression", "xp_base", 20.0)
	var expo: float = _db.balance_float("progression", "xp_exponent", 1.5)
	return roundi(base * pow(level, expo))


func _rebuild_relics(relics: Array[Dictionary], newest_pulses: bool) -> void:
	for c: Node in _relic_box.get_children():
		_relic_box.remove_child(c)
		if c != _relic_more:
			c.queue_free()
	var cap: int = int(_f("relic_strip_max", 10))
	var plan: Dictionary = UiFormat.strip_overflow(relics.size(), cap)
	var shown: int = plan["shown"]
	# The newest relic takes the last visible place while it pulses.
	var order: Array[Dictionary] = relics.duplicate()
	if newest_pulses and int(plan["extra"]) > 0:
		var newest: Dictionary = order.pop_back()
		order.insert(shown - 1, newest)
	for i: int in shown:
		var id: String = str(order[i].get("id", ""))
		var icon := RelicIcon.new()
		icon.setup(id, _db.relic(id) if _db != null else {}, _safe)
		if newest_pulses and order[i] == relics.back():
			icon.pulse_s = _f("relic_new_pulse_s", 2.0)
		_relic_box.add_child(icon)
	if int(plan["extra"]) > 0:
		_relic_more.text = "+%d" % int(plan["extra"])
		_relic_box.add_child(_relic_more)


# ----------------------------------------------------------- player signals

func _on_hp_changed(hp: int, max_hp: int) -> void:
	var hurt: bool = hp < _hp
	_hp = hp
	_hp_max = maxi(max_hp, 1)
	_hp_bar.set_value(hp, _hp_max)
	_hp_label.text = UiFormat.fraction(hp, max_hp)
	if hurt:
		_shake_node(_hp_bar)


func _on_mana_changed(mana: int, max_mana: int) -> void:
	_mana_bar.set_value(mana, maxi(max_mana, 1))
	_mana_label.text = str(mana)
	_update_spell_tick()


func _update_spell_tick() -> void:
	var run: RunData = RunState.data
	if _db == null or run == null or run.spell_id.is_empty():
		_mana_bar.tick_value = -1.0
		return
	_mana_bar.tick_value = float(_db.spell(run.spell_id).get("mana_cost", -1))
	_mana_bar.queue_redraw()


func _animate_low_hp() -> void:
	var low: bool = UiFormat.is_low(_hp, _hp_max, _f("low_hp_pct", 0.25))
	var want: StringName = &"heart_cracked" if low else &"heart"
	if _heart.icon != want:
		_heart.icon = want
	if not low:
		_hp_bar.pulse = 0.0
		_hp_bar.alert_outline = Color(0, 0, 0, 0)
		_heart.scale = Vector2.ONE
		return
	if _reduce_flashing():
		_hp_bar.pulse = 0.0
		_hp_bar.alert_outline = UiPalette.semantic(&"failure", _safe)
	else:
		var hz: float = _f("low_hp_pulse_hz", 1.0)
		var beat: float = maxf(sin(_time * TAU * hz), 0.0)
		_hp_bar.pulse = beat
		_heart.pivot_offset = Vector2(6, 6)
		_heart.scale = Vector2.ONE * (1.0 + 0.25 * roundf(beat))


# ------------------------------------------------------------- boss signals

func _on_boss_hp(hp: int, max_hp: int) -> void:
	_boss_bar.set_value(hp, maxi(max_hp, 1))


func _on_boss_phase(phase: int) -> void:
	_boss_phase = phase
	_rebuild_phase_pips(maxi(_boss_phases.get_child_count(), phase))
	_shake_node(_boss_box)
	if not _reduce_flashing():
		_boss_bar.pulse = 1.0
		var t: Tween = create_tween()
		t.tween_property(_boss_bar, "pulse", 0.0, 0.4)


func _rebuild_phase_pips(count: int) -> void:
	for c: Node in _boss_phases.get_children():
		c.queue_free()
	if count <= 1:
		return
	for i: int in count:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(4, 4)
		pip.color = UiPalette.GOLD if i < _boss_phase else UiPalette.UMBRA
		_boss_phases.add_child(pip)


# -------------------------------------------------------------------- rolls

func _on_roll_presented(result: RefCounted) -> void:
	var r := result as RollResult
	if r == null:
		return
	var life: float = _f("float_text_s", 0.8)
	match r.kind:
		&"attack":
			var text: String = RollText.attack_popup(r, bool(_settings.get("show_all_rolls", false)))
			if text.is_empty():
				return
			var kind: StringName = &"crit" if r.is_crit else (&"fumble" if r.is_fumble else &"plain")
			_popup(kind, text, _player_screen_pos(Vector2(0, -40)), life)
		&"save":
			_popup(&"save_ok" if r.success else &"save_fail", RollText.save_card(r), _player_screen_pos(Vector2(0, -60)), _f("save_card_s", 1.2))


func _popup(kind: StringName, text: String, at: Vector2, life: float = 0.8) -> void:
	var p := RollPopup.new()
	p.rise_px = int(_f("float_text_rise_px", 12))
	p.pop_scale = _f("popup_pop_scale", 2.0)
	p.pop_s = _f("popup_pop_s", 0.12)
	p.reduce_flashing = _reduce_flashing()
	p.safe_palette = _safe
	p.text_scale_pct = AccessibilityApplier.text_scale_pct(_settings)
	_popups.add_child(p)
	var vp: Vector2 = _popups.size
	at = at.clamp(Vector2(40, 16), vp - Vector2(40, 16))
	p.play(kind, text, at, life)


func _player_screen_pos(offset: Vector2) -> Vector2:
	if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
		return _player.get_global_transform_with_canvas().origin + offset
	return Vector2(_popups.size.x / 2.0, 120) + offset * 0.0


# ------------------------------------------------------------------- juice

func _bounce(node: Control) -> void:
	if node == null:
		return
	node.pivot_offset = (node.size / 2.0).floor()
	var t: Tween = create_tween()
	node.scale = Vector2(1.5, 1.5)
	t.tween_property(node, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _shake_node(node: Control) -> void:
	var amp: float = 2.0 * AccessibilityApplier.shake_multiplier(_settings)
	if amp <= 0.0:
		return
	var base: Vector2 = node.position
	var t: Tween = create_tween()
	t.tween_property(node, "position", base + Vector2(roundf(amp), 0), 0.03)
	t.tween_property(node, "position", base - Vector2(roundf(amp), 0), 0.04)
	t.tween_property(node, "position", base, 0.03)


# ----------------------------------------------------------------- settings

func _read_settings() -> void:
	var defaults: Variant = _ui.get("settings_defaults", {})
	_settings = (defaults as Dictionary).duplicate() if defaults is Dictionary else {}
	_settings.merge(Profile.data.effective_settings(), true)
	_safe = AccessibilityApplier.colourblind(_settings)
	_hp_bar.configure(UiPalette.semantic(&"hp", _safe), UiPalette.semantic(&"hp_back", _safe), UiPalette.semantic(&"hp_chip", _safe))
	_mana_bar.configure(UiPalette.semantic(&"mana", _safe), UiPalette.semantic(&"mana_back", _safe), UiPalette.FROST)
	_heart.recolour = {"R": UiPalette.semantic(&"hp", _safe).lightened(0.15)} if _safe else {}
	if _relic_key != "":
		_rebuild_relics(RunState.data.relics, false)
	_layout()


func _reduce_flashing() -> bool:
	return AccessibilityApplier.reduce_flashing(_settings)


func _f(key: String, fallback: float) -> float:
	var v: Variant = _ui.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback

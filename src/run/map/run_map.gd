extends Control
## Composition root of the run map scene (run-map.md; architecture 6.1 id
## [code]run_map[/code]). Reads RunState, GameData, Profile and SceneRouter,
## builds the [MapView], the top strip (HP, gold, Luck, Embers, level, act
## and row), the info card with its touch "Go" button and legend, the act
## title card, and the [LevelUpPanel] for pending choices. Every move goes
## through [code]RunState.flow[/code].
##
## A resumed run in phase node_entered is sent straight back into its node.
## Debug builds started with [code]-- --route=run_map[/code] and no run get a
## seeded demo run ([code]--demo=levelup[/code] also queues a perk choice);
## [code]--shot=<png> --seconds=<s>[/code] saves a screenshot and quits.

const LEVEL_UP_PANEL: PackedScene = preload("res://src/run/progression/level_up_panel.tscn")
const VIEW_RECT := Rect2(4, 24, 464, 332)
const CARD_RECT := Rect2(474, 24, 162, 332)

var _flow: RunFlow
var _view: MapView
var _strip: _Strip
var _card: _InfoCard
var _panel: LevelUpPanel
var _intro: _ActIntro
var _routing: bool = false


func _ready() -> void:
	_flow = RunState.flow
	if not RunState.has_run():
		if OS.is_debug_build():
			_start_demo()
		else:
			while SceneRouter.is_transitioning():
				await get_tree().process_frame
			SceneRouter.go(&"title")
			return
	if RunState.data.phase == RunData.PHASE_NODE_ENTERED:
		# Resume mid-node: re-enter the node once the router has finished fading in.
		while SceneRouter.is_transitioning():
			await get_tree().process_frame
		_flow.resume_node()
		return
	_build()
	PauseMenu.attach(self)
	_flow.run_changed.connect(_on_run_changed)
	RunShot.arm(self)
	if _flow.act_intro() > 0:
		_intro.play(_flow.act_intro(), _act_name(RunState.data.act))
		_intro.finished.connect(_after_intro)
	else:
		_after_intro()


func _exit_tree() -> void:
	if _flow != null and _flow.run_changed.is_connected(_on_run_changed):
		_flow.run_changed.disconnect(_on_run_changed)


func _start_demo() -> void:
	_flow.start_run({"seed": 20261205, "background_id": "cutpurse", "tale_id": "", "gold": 64, "luck": 1, "route": false})
	_flow.debug_walk(3)
	for id: String in ["weighted_die", "wine_stained_kerchief"]:
		_flow.add_relic(id)
	RunState.data.hp = roundi(RunState.data.max_hp * 0.72)
	if RunShot.arg("demo") == "levelup":
		_flow.grant_xp(20)


func _build() -> void:
	var db: GameDb = GameData.db
	var run: RunData = RunState.data
	var bg := ColorRect.new()
	bg.color = RunPalette.N2
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_view = MapView.new()
	_view.position = VIEW_RECT.position
	_view.size = VIEW_RECT.size
	add_child(_view)
	_card = _InfoCard.new()
	_card.position = CARD_RECT.position
	_card.size = CARD_RECT.size
	add_child(_card)
	_card.build()
	_card.go_pressed.connect(func() -> void: _view.confirm_selected())
	_strip = _Strip.new()
	_strip.position = Vector2.ZERO
	_strip.size = Vector2(640, 22)
	add_child(_strip)
	_panel = LEVEL_UP_PANEL.instantiate() as LevelUpPanel
	add_child(_panel)
	_panel.chosen.connect(_on_choice)
	_intro = _ActIntro.new()
	_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_intro)
	var graph: MapGraph = _flow.current_graph()
	var boss: MapNode = graph.boss()
	var info: Dictionary = {
		"act": run.act, "act_name": _act_name(run.act),
		"boss_name": str(db.enemy(str(boss.content.get("boss_id", ""))).get("name", "")) if boss != null else "",
		"final_name": "The Croupier",
		"move_time": db.balance_float("progression", "map.move_time_s", 0.4),
		"look_seed": run.map_seed ^ run.act,
		"start_label": "Cellar door" if run.act == 1 else "Stairs down",
	}
	_view.touch_mode = SceneRouter.input_service != null and SceneRouter.input_service.scheme == InputService.SCHEME_TOUCH
	_view.selection_changed.connect(_card.show_node.bind(db))
	_view.node_chosen.connect(_on_node_chosen)
	_view.setup(graph, run.visited, run.node_id, _flow.reachable_nodes(), info)
	_view.input_locked = true
	_card.seed_code = RunFlow.seed_code(run.run_seed)
	_strip.refresh(run, db)
	if Bus.has_signal(&"input_scheme_changed"):
		Bus.input_scheme_changed.connect(_on_scheme)


func _on_scheme(scheme: StringName) -> void:
	if _view != null:
		_view.touch_mode = scheme == InputService.SCHEME_TOUCH


func _act_name(act: int) -> String:
	return str(MapGenerator.new(GameData.db).act_entry(act).get("name", "Act %d" % act))


func _after_intro() -> void:
	_flow.acknowledge_act_intro()
	_open_choice_or_unlock()


func _open_choice_or_unlock() -> void:
	var choice: Dictionary = _flow.pending_choice()
	if not choice.is_empty():
		_view.input_locked = true
		if SceneRouter.input_service != null:
			SceneRouter.input_service.release_all()
		_panel.open(choice, GameData.db, RunState.data)
		return
	_view.set_reachable(_flow.reachable_nodes())
	_view.input_locked = false
	_view.grab_focus()
	if OS.is_debug_build() and RunShot.arg("demo") == "top":
		_view.scroll_to_top()


func _on_choice(kind: String, id: String) -> void:
	match kind:
		"training":
			_flow.choose_training(id)
		"perk":
			_flow.choose_perk(id)
		"boss_relic":
			_flow.choose_boss_relic(id)
	_strip.refresh(RunState.data, GameData.db)
	_open_choice_or_unlock()


func _on_run_changed() -> void:
	if _strip != null and RunState.data.is_active():
		_strip.refresh(RunState.data, GameData.db)


func _on_node_chosen(node_id: String) -> void:
	if _routing:
		return
	_routing = true
	AudioDirector.play_sfx(&"map_move")
	_flow.choose_node(node_id)


## The top strip: HP, gold, Luck, Embers, level and XP, act and row.
class _Strip:
	extends Control

	var _run: RunData
	var _xp_frac: float = 0.0
	var _xp_max: bool = false
	var _luck_max: int = 3
	var _font: Font = ThemeDB.fallback_font

	func refresh(run: RunData, db: GameDb) -> void:
		_run = run
		var prog := Progression.new(db)
		_xp_max = run.level >= prog.level_cap()
		_xp_frac = 1.0 if _xp_max else clampf(float(run.xp) / float(maxi(prog.xp_to_next(run.level), 1)), 0.0, 1.0)
		_luck_max = db.balance_int("progression", "luck_max", 3)
		queue_redraw()

	func _draw() -> void:
		if _run == null:
			return
		var P2 := RunPalette
		draw_rect(Rect2(Vector2.ZERO, size), P2.N1)
		draw_rect(Rect2(0, size.y - 2, size.x, 2), P2.W2)
		# HP.
		MapIcons.draw_heart(self, Vector2(12, 11), 1.3)
		var hp_r := Rect2(22, 6, 76, 10)
		draw_rect(hp_r, P2.N3)
		draw_rect(Rect2(hp_r.position, Vector2(roundf(hp_r.size.x * clampf(float(_run.hp) / maxf(_run.max_hp, 1), 0, 1)), hp_r.size.y)), P2.F2)
		draw_rect(Rect2(hp_r.position, Vector2(hp_r.size.x, 2)), Color(P2.F3, 0.6))
		draw_rect(hp_r, P2.N1, false, 1.0)
		_t("%d/%d" % [_run.hp, _run.max_hp], Vector2(102, 15), 10, P2.N8)
		# Gold.
		MapIcons.draw_coin(self, Vector2(160, 11), 5.0)
		_t(str(_run.gold), Vector2(169, 15), 10, P2.F6)
		# Luck.
		for i: int in _luck_max:
			MapIcons.draw_d20(self, Vector2(214 + i * 13, 11), 5.5, P2.F5 if i < _run.luck else P2.N3, P2.N7 if i >= _run.luck else P2.N1)
		# Embers.
		MapIcons.draw_ember(self, Vector2(268, 11), 1.1)
		_t(str(_run.embers_pending), Vector2(276, 15), 10, P2.F4)
		# Level and XP.
		_t("LV %d" % _run.level, Vector2(316, 15), 10, P2.N8)
		var xr := Rect2(350, 8, 70, 6)
		draw_rect(xr, P2.N3)
		draw_rect(Rect2(xr.position, Vector2(roundf(xr.size.x * _xp_frac), xr.size.y)), P2.F5)
		draw_rect(xr, P2.N1, false, 1.0)
		if _xp_max:
			_t("MAX", Vector2(424, 15), 9, P2.F5)
		# Relics.
		_t("Relics %d" % _run.relics.size(), Vector2(456, 15), 9, P2.N7)
		# Act and row.
		var where: String = "Act %s, row %d" % [MapView._roman(_run.act), _run.row]
		var w: float = _font.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		_t(where, Vector2(size.x - 8 - w, 15), 10, P2.W6)

	func _t(text: String, p: Vector2, fs: int, col: Color) -> void:
		draw_string(_font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## The right-hand info card: selected or inspected node, Go button, legend.
class _InfoCard:
	extends Control

	signal go_pressed

	var seed_code: String = ""
	var _node: MapNode = null
	var _reachable: bool = false
	var _title: Label
	var _blurb: Label
	var _detail: Label
	var _go: Button
	var _font: Font = ThemeDB.fallback_font

	func build() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		_title = _label(14, RunPalette.N1, Rect2(10, 58, size.x - 20, 18))
		_blurb = _label(9, RunPalette.N3, Rect2(12, 78, size.x - 24, 40))
		_detail = _label(9, RunPalette.F2, Rect2(12, 118, size.x - 24, 26))
		_go = Button.new()
		_go.text = "Go"
		_go.position = Vector2(size.x * 0.5 - 36, 146)
		_go.size = Vector2(72, 24)
		_go.focus_mode = Control.FOCUS_NONE
		_go.add_theme_font_size_override(&"font_size", 12)
		var sb := StyleBoxFlat.new()
		sb.bg_color = RunPalette.F2
		sb.border_color = RunPalette.N1
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(2)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.bg_color = RunPalette.F3
		_go.add_theme_stylebox_override(&"normal", sb)
		_go.add_theme_stylebox_override(&"hover", sbh)
		_go.add_theme_stylebox_override(&"pressed", sbh)
		_go.add_theme_color_override(&"font_color", RunPalette.N8)
		_go.pressed.connect(func() -> void: go_pressed.emit())
		_go.visible = false
		add_child(_go)

	func _label(fs: int, col: Color, r: Rect2) -> Label:
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(r.size.x, 0)
		l.position = r.position
		l.size = r.size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override(&"font_size", fs)
		l.add_theme_color_override(&"font_color", col)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		l.size = r.size
		return l

	func show_node(node: MapNode, reachable: bool, db: GameDb) -> void:
		_node = node
		_reachable = reachable
		if node == null:
			_title.text = ""
			_blurb.text = "Choose a path."
			_detail.text = ""
			_go.visible = false
			queue_redraw()
			return
		_title.text = str(MapIcons.NAMES.get(node.type, String(node.type).capitalize()))
		_blurb.text = str(MapIcons.BLURBS.get(node.type, ""))
		var detail: String = ""
		if node.type == MapNode.BOSS or node.type == MapNode.FINAL:
			detail = str(db.enemy(str(node.content.get("boss_id", ""))).get("name", ""))
		elif node.content.get("tale_pin", false):
			detail = "A beat of tonight's Tale"
		elif node.type == MapNode.EVENT and str(node.content.get("event_id", "")) != "":
			detail = ""
		_detail.text = detail
		_go.visible = reachable
		queue_redraw()

	func _draw() -> void:
		var P2 := RunPalette
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, P2.W2)
		draw_rect(r, P2.N1, false, 1.0)
		var card := Rect2(6, 6, size.x - 12, 172)
		draw_rect(card, P2.W6)
		draw_rect(Rect2(card.position, Vector2(card.size.x, 46)), P2.W5)
		draw_rect(card, P2.N2, false, 1.0)
		var c := Vector2(size.x * 0.5, 29)
		if _node != null:
			var boss: bool = _node.type == MapNode.BOSS or _node.type == MapNode.FINAL
			draw_circle(c + Vector2(1, 2), 19, Color(P2.N1, 0.35))
			draw_circle(c, 19, P2.N3 if boss else P2.N8.lerp(P2.W6, 0.35))
			draw_arc(c, 19, 0, TAU, 32, P2.N2, 2.0)
			MapIcons.draw_node_icon(self, _node.type, c, 1.7, P2.N8 if boss else P2.N2)
			var status: String = "Reachable" if _reachable else "Out of reach"
			var sw: float = _font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_string(_font, Vector2(roundf(size.x * 0.5 - sw * 0.5), 172), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P2.L2 if _reachable else P2.N5)
		else:
			MapIcons.draw_node_icon(self, &"start", c, 1.6, P2.N2)
		# Legend.
		var ly: float = 192.0
		draw_string(_font, Vector2(10, ly), "LEGEND", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, P2.W6)
		draw_line(Vector2(10, ly + 3), Vector2(size.x - 10, ly + 3), P2.W3, 1.0)
		var types: Array[StringName] = [&"fight", &"elite", &"event", &"merchant", &"hearth", &"treasure", &"boss"]
		for i: int in types.size():
			var col: int = i % 2
			var row: int = i / 2
			var p := Vector2(18 + col * 76, ly + 20 + row * 24)
			draw_circle(p, 9, P2.N8.lerp(P2.W6, 0.35) if types[i] != &"boss" else P2.N3)
			draw_arc(p, 9, 0, TAU, 20, P2.N1, 1.0)
			MapIcons.draw_node_icon(self, types[i], p, 0.8 if types[i] != &"boss" else 0.75, P2.N2 if types[i] != &"boss" else P2.N8)
			draw_string(_font, p + Vector2(13, 4), str(MapIcons.NAMES[types[i]]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, P2.N8)
		if seed_code != "":
			draw_string(_font, Vector2(10, size.y - 8), "Seed %s" % seed_code, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P2.W4)


## The act title card (run-map.md Act Transitions): a ribbon that swells in,
## holds and fades.
class _ActIntro:
	extends Control

	signal finished

	var _act: int = 0
	var _name: String = ""
	var _k: float = 0.0
	var _font: Font = ThemeDB.fallback_font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func play(act: int, act_name: String) -> void:
		_act = act
		_name = act_name
		visible = true
		modulate.a = 1.0
		_k = 0.0
		var t := create_tween()
		t.tween_property(self, "_k", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(1.4)
		t.tween_property(self, "modulate:a", 0.0, 0.4)
		t.tween_callback(func() -> void:
			visible = false
			finished.emit())

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var P2 := RunPalette
		draw_rect(Rect2(Vector2.ZERO, size), Color(P2.N1, 0.55 * clampf(_k, 0.0, 1.0)))
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.45
		var w: float = 300.0 * clampf(_k, 0.05, 1.2)
		var h: float = 56.0
		var r := Rect2(cx - w * 0.5, cy - h * 0.5, w, h)
		for dir: int in [-1, 1]:
			var ex: float = r.position.x if dir < 0 else r.end.x
			draw_colored_polygon(PackedVector2Array([Vector2(ex, r.position.y + 10), Vector2(ex + dir * 36, r.position.y + 10), Vector2(ex + dir * 24, cy + 5), Vector2(ex + dir * 36, r.end.y), Vector2(ex, r.end.y)]), P2.F1)
		draw_rect(r, P2.F2)
		draw_rect(Rect2(r.position.x, r.end.y - 6, r.size.x, 6), P2.F1)
		draw_line(Vector2(r.position.x + 4, r.position.y + 4), Vector2(r.end.x - 4, r.position.y + 4), P2.F3, 1.0)
		draw_rect(r, P2.N1, false, 2.0)
		if _k > 0.6:
			var a: float = clampf((_k - 0.6) / 0.4, 0.0, 1.0)
			_c("ACT %s" % MapView._roman(_act), cy - 6, 12, Color(P2.F6, a))
			_c(_name, cy + 16, 20, Color(P2.N8, a))

	func _c(text: String, y: float, fs: int, col: Color) -> void:
		var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(_font, Vector2(roundf(size.x * 0.5 - w * 0.5), roundf(y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(RunPalette.N1, col.a))
		draw_string(_font, Vector2(roundf(size.x * 0.5 - w * 0.5), roundf(y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

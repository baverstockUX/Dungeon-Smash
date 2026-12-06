extends Control
## Composition root of the run results screen (architecture 6.1 id
## [code]run_results[/code]; foundation-api.md 6.5). Reads
## [code]RunState.data.last_result[/code], which survives the deletion of
## run.json, and shows the outcome, depth, kills, gold and Embers earned on a
## burnt ledger page, then returns to the tavern.
##
## Debug builds routed here with no result show a sample night; with
## [code]--shot=<png> --seconds=<s>[/code] they save a screenshot and quit
## ([code]--demo=victory[/code] or [code]--demo=abandon[/code] pick the outcome).

const PAGE := Rect2(150, 18, 340, 300)

var _result: Dictionary = {}
var _page: Parchment
var _ink: _Ledger
var _button: Button


func _ready() -> void:
	RunState.flow.credit_if_ended()
	_result = RunState.data.last_result
	if _result.is_empty():
		if not OS.is_debug_build():
			# Called while the router is still fading this scene in: wait, or
			# the request is refused and the screen stays empty.
			while SceneRouter.is_transitioning():
				await get_tree().process_frame
			SceneRouter.go(&"tavern")
			return
		_result = _demo_result(RunShot.arg("demo"))
	_build()
	RunShot.arm(self)


func _demo_result(kind: String) -> Dictionary:
	var outcome: String = kind if kind in ["victory", "abandon"] else "death"
	return {"outcome": outcome, "act": 3 if outcome == "victory" else 2, "row": 8 if outcome == "victory" else 4,
		"nodes": 27 if outcome == "victory" else 12, "level": 9 if outcome == "victory" else 5,
		"kills": 131 if outcome == "victory" else 46, "gold": 372 if outcome == "victory" else 148,
		"embers": 241 if outcome == "victory" else 52, "embers_rooms": 193 if outcome == "victory" else 40,
		"embers_gold": 18 if outcome == "victory" else 7, "embers_tip": 5, "seed_code": "4F2A9C1E", "tale_id": "missing_brewer",
		"tale_completed": outcome == "victory", "first_tale_completion": false,
		"relic_ids": ["weighted_die", "tavern_tankard", "gamblers_thumb_ring"], "bosses": 3 if outcome == "victory" else 1}


func _build() -> void:
	var table := _Table.new()
	table.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(table)
	_page = Parchment.new()
	add_child(_page)
	_page.position = PAGE.position
	_page.setup(PAGE.size, int(str(_result.get("seed_code", "1")).hex_to_int()), 12.0)
	_ink = _Ledger.new()
	_ink.position = PAGE.position
	_ink.size = PAGE.size
	_ink.result = _result
	_ink.act_name = str(MapGenerator.new(GameData.db).act_entry(int(_result.get("act", 1))).get("name", ""))
	_ink.tale_name = str(GameData.db.tale(str(_result.get("tale_id", ""))).get("name", ""))
	add_child(_ink)
	_button = Button.new()
	_button.text = "Back to the tavern"
	_button.accessibility_name = "Back to the tavern"
	_button.size = Vector2(170, 26)
	_button.position = Vector2(320 - 85, 326)
	_button.add_theme_font_size_override(&"font_size", 12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = RunPalette.F2
	sb.border_color = RunPalette.N1
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	var sbf := sb.duplicate() as StyleBoxFlat
	sbf.bg_color = RunPalette.F3
	sbf.border_color = RunPalette.F6
	sbf.set_border_width_all(2)
	_button.add_theme_stylebox_override(&"normal", sb)
	_button.add_theme_stylebox_override(&"hover", sbf)
	_button.add_theme_stylebox_override(&"pressed", sbf)
	_button.add_theme_stylebox_override(&"focus", sbf)
	_button.add_theme_color_override(&"font_color", RunPalette.N8)
	_button.add_theme_color_override(&"font_focus_color", RunPalette.F6)
	_button.focus_neighbor_left = _button.get_path_to(_button)
	_button.focus_neighbor_right = _button.get_path_to(_button)
	_button.focus_neighbor_top = _button.get_path_to(_button)
	_button.focus_neighbor_bottom = _button.get_path_to(_button)
	_button.pressed.connect(_on_continue)
	# Corner close button on the ledger page, cancel and the back gesture
	# all go back to the tavern; a tap beside the page does nothing (the
	# night's tally is worth reading).
	ModalCloser.attach(self, _page, _on_continue, CloseRules.new(true, CloseRules.Outside.PASS))
	add_child(_button)
	_button.grab_focus()
	# Count the Embers up, then stamp the seal.
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_property(_ink, "embers_shown", float(_result.get("embers", 0)), 1.1).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(_ink, "seal_k", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_continue() -> void:
	if _button.disabled:
		return
	_button.disabled = true
	SceneRouter.go(&"tavern")


## The tavern table under the page.
class _Table:
	extends Control

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), RunPalette.W1)
		var y: float = 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), RunPalette.N1, 2.0)
			var x: float = fmod(y * 3.7, 53.0)
			while x < size.x:
				draw_line(Vector2(x, y + 11), Vector2(x + 30, y + 12), RunPalette.W2, 1.0)
				draw_line(Vector2(x + 14, y + 31), Vector2(x + 52, y + 30), RunPalette.W2, 1.0)
				x += 83.0
			y += 48.0
		# Candlelight pool behind the page.
		for i: int in 6:
			draw_circle(size * 0.5, 240.0 - i * 30.0, Color(RunPalette.F5, 0.025))


## The ink on the ledger page.
class _Ledger:
	extends Control

	var result: Dictionary = {}
	var act_name: String = ""
	var tale_name: String = ""
	var embers_shown: float = 0.0
	var seal_k: float = 0.0
	var _font: Font = ThemeDB.fallback_font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var P2 := RunPalette
		var outcome: String = str(result.get("outcome", "death"))
		var heads: Dictionary = {"death": "The night ends", "victory": "The hand is won", "abandon": "You leave the table"}
		var subs: Dictionary = {
			"death": "You fell in %s" % act_name, "victory": "The House pays out, for once",
			"abandon": "You walked out of %s" % act_name,
		}
		_c(str(heads.get(outcome, "")), 40, 20, P2.N1)
		_c(str(subs.get(outcome, "")), 58, 10, P2.W2)
		draw_line(Vector2(40, 68), Vector2(size.x - 40, 68), P2.W3, 1.0)
		draw_circle(Vector2(size.x * 0.5, 68), 2.5, P2.F2)
		var depth: String = "Act %s, row %d" % [MapView._roman(int(result.get("act", 1))), int(result.get("row", 0))]
		if int(result.get("row", 0)) == 0:
			depth = "Act %s, the stairs" % MapView._roman(int(result.get("act", 1)))
		var rows: Array = [
			["Depth", depth],
			["Rooms walked", str(int(result.get("nodes", 0)))],
			["Level reached", str(int(result.get("level", 1)))],
			["Foes felled", str(int(result.get("kills", 0)))],
			["Bosses beaten", str(int(result.get("bosses", 0)))],
			["Gold in hand", str(int(result.get("gold", 0)))],
			["Relics carried", str((result.get("relic_ids", []) as Array).size())],
		]
		if tale_name != "":
			rows.append(["Tonight's Tale", "%s%s" % [tale_name, ", told" if result.get("tale_completed", false) else ""]])
		var y: float = 90.0
		for r: Array in rows:
			_row(str(r[0]), str(r[1]), y)
			y += 17.0
		# Embers.
		y += 8.0
		draw_rect(Rect2(36, y - 13, size.x - 72, 34), Color(P2.F1, 0.12))
		draw_rect(Rect2(36, y - 13, size.x - 72, 34), Color(P2.W2, 0.6), false, 1.0)
		MapIcons.draw_ember(self, Vector2(54, y + 3), 1.6)
		draw_string(_font, Vector2(68, y + 2), "Embers earned", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, P2.N1)
		var e_text: String = str(roundi(embers_shown))
		var ew: float = _font.get_string_size(e_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string_outline(_font, Vector2(size.x - 48 - ew, y + 6), e_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 3, P2.N1)
		draw_string(_font, Vector2(size.x - 48 - ew, y + 6), e_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, P2.F5)
		var rooms_e: int = int(result.get("embers_rooms", 0))
		var gold_e: int = int(result.get("embers_gold", 0))
		var tip_e: int = int(result.get("embers_tip", 5))
		var bonus_e: int = maxi(0, int(result.get("embers", 0)) - rooms_e - gold_e - tip_e)
		var parts: String = "Rooms %d   Gold %d   Mara's tip %d" % [rooms_e, gold_e, tip_e]
		if bonus_e > 0:
			parts += "   Bonus %d" % bonus_e
		draw_string(_font, Vector2(68, y + 15), parts, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P2.W2)
		draw_string(_font, Vector2(40, size.y - 16), "Seed %s" % str(result.get("seed_code", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, P2.W3)
		# Wax seal with the outcome glyph.
		if seal_k > 0.0:
			var c := Vector2(size.x - 34, size.y - 22)
			var r: float = 16.0 * seal_k
			for i: int in 12:
				draw_circle(c + Vector2.from_angle(TAU * i / 12.0) * r * 0.82, r * 0.3, P2.F2)
			draw_circle(c, r, P2.F2)
			draw_circle(c, r * 0.72, P2.F1)
			draw_arc(c, r * 0.72, 0, TAU, 24, P2.F3, 1.0)
			if seal_k > 0.9:
				match outcome:
					"victory":
						MapIcons.draw_node_icon(self, &"final", c, 1.0, P2.N1)
					"abandon":
						MapIcons.draw_node_icon(self, &"start", c, 0.9, P2.N1)
					_:
						MapIcons.draw_node_icon(self, &"boss", c + Vector2(0, 1), 0.8, P2.F3)

	func _row(label: String, value: String, y: float) -> void:
		var P2 := RunPalette
		draw_string(_font, Vector2(40, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, P2.N2)
		var vw: float = _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(_font, Vector2(size.x - 40 - vw, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, P2.N1)
		var lw: float = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var x: float = 44.0 + lw
		while x < size.x - 46.0 - vw:
			draw_rect(Rect2(roundf(x), y - 2, 1, 1), P2.W3)
			x += 4.0

	func _c(text: String, y: float, fs: int, col: Color) -> void:
		var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_font, Vector2(roundf(size.x * 0.5 - w * 0.5), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

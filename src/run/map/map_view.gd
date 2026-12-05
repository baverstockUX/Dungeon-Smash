class_name MapView
extends Control
## The act map drawn as an inked chart on burnt parchment (run-map.md
## "Presentation" and "Navigation"): dashed ink paths (solid where
## travelled), vector node tokens, stamped visited nodes, pulsing reachable
## nodes, the pewter miniature on the current node, the act banner, and a
## vertical scroll that follows the player.
##
## Input: left / right cycle reachable nodes, accept or attack confirms,
## up / down and the mouse wheel scroll, mouse hover selects or inspects,
## click confirms, touch taps select then confirm, a touch drag scrolls.
## The view only reports intent: [signal node_chosen] fires after the
## miniature's hop; the composition root asks RunFlow to move.
##
## Usage:
## [codeblock]
## view.setup(graph, run.visited, run.node_id, flow.reachable_nodes(), {"act": 1, "act_name": "The Cellars"})
## view.node_chosen.connect(func(id: String) -> void: RunState.flow.choose_node(id))
## [/codeblock]

## The player confirmed a reachable node (after the hop animation).
signal node_chosen(node_id: String)
## The selected or inspected node changed ([param node] may be null).
signal selection_changed(node: MapNode, reachable: bool)

const TOP_MARGIN: float = 104.0
const BOTTOM_MARGIN: float = 70.0
const NODE_R: float = 11.0
const BOSS_R: float = 17.0
const HIT_R: float = 18.0
const DASH: float = 4.0
const GAP: float = 3.0

var graph: MapGraph
var visited: Array[String] = []
var current_id: String = ""
var reachable: Array[MapNode] = []
## Blocks input (panel open, hop running, routing).
var input_locked: bool = false
## Touch scheme: taps select first, then confirm.
var touch_mode: bool = false

var _info: Dictionary = {}
var _paper: Parchment
var _ink: Control
var _paper_size: Vector2 = Vector2.ZERO
var _scroll: float = 0.0
var _scroll_target: float = 0.0
var _selected: int = -1
var _inspect: MapNode = null
var _time: float = 0.0
var _mini_pos: Vector2 = Vector2.ZERO
var _mini_hop: float = 0.0
var _font: Font
var _drag_last: float = 0.0


## Shows [param p_graph]. [param info]: "act" (int), "act_name", "boss_name",
## "move_time" (s), "look_seed" (int, parchment look), "start_label".
func setup(p_graph: MapGraph, p_visited: Array[String], p_current: String, p_reachable: Array[MapNode], info: Dictionary) -> void:
	graph = p_graph
	visited = p_visited.duplicate()
	current_id = p_current
	reachable = p_reachable.duplicate()
	reachable.sort_custom(func(a: MapNode, b: MapNode) -> bool: return a.pos.x < b.pos.x)
	_info = info
	_font = ThemeDB.fallback_font
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var min_y: float = 0.0
	for n: MapNode in graph.all_nodes():
		min_y = minf(min_y, n.pos.y)
	_paper_size = Vector2(size.x - 8.0, roundf(TOP_MARGIN + BOTTOM_MARGIN - min_y))
	if _paper == null:
		_paper = Parchment.new()
		add_child(_paper)
		_ink = Control.new()
		_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ink.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_ink)
		_ink.draw.connect(_draw_ink)
	_paper.setup(_paper_size, int(info.get("look_seed", 1)))
	_mini_pos = _node_point(current_id)
	_select_default()
	_scroll_target = _focus_scroll()
	_scroll = _scroll_target
	_apply_scroll()


## Replaces the reachable set (after a choice panel closes).
func set_reachable(p_reachable: Array[MapNode]) -> void:
	reachable = p_reachable.duplicate()
	reachable.sort_custom(func(a: MapNode, b: MapNode) -> bool: return a.pos.x < b.pos.x)
	_select_default()


## Scrolls smoothly to the top of the sheet (the act banner and the Boss).
func scroll_to_top() -> void:
	_scroll_target = 0.0


## The selected reachable node, or null.
func selected_node() -> MapNode:
	return reachable[_selected] if _selected >= 0 and _selected < reachable.size() else null


## Starts the hop to the selected node (the touch "Go" button and confirm keys).
func confirm_selected() -> void:
	var n: MapNode = selected_node()
	if n != null and not input_locked:
		_confirm(n)


func _row_px() -> float:
	if graph != null and graph.row_count() > 1:
		var a: MapNode = graph.node_at(1, 0)
		var b: MapNode = graph.node_at(2, 0)
		if a != null and b != null:
			return maxf(absf(b.pos.y - a.pos.y), 40.0)
	return 58.0


func _process(delta: float) -> void:
	_time += delta
	_scroll = lerpf(_scroll, _scroll_target, 1.0 - exp(-10.0 * delta))
	_apply_scroll()
	var stick: float = Input.get_axis(&"ui_up", &"ui_down")
	if absf(stick) > 0.5 and not input_locked:
		_scroll_by(stick * 240.0 * delta)
	_ink.queue_redraw()
	queue_redraw()


func _apply_scroll() -> void:
	if _paper != null:
		_paper.position = Vector2(4.0, 4.0 - roundf(_scroll))


func _max_scroll() -> float:
	return maxf(0.0, _paper_size.y + 8.0 - size.y)


func _scroll_by(dy: float) -> void:
	_scroll_target = clampf(_scroll_target + dy, 0.0, _max_scroll())


func _focus_scroll() -> float:
	var target_y: float = _paper_local(_mini_pos).y
	var sel: MapNode = selected_node()
	if sel != null:
		target_y = (target_y + _paper_local(sel.pos).y) * 0.5
	return clampf(target_y - size.y * 0.6, 0.0, _max_scroll())


## Map-space position (generator coordinates) to paper-local pixels.
func _paper_local(map_pos: Vector2) -> Vector2:
	return Vector2(roundf(_paper_size.x * 0.5 + map_pos.x), roundf(_paper_size.y - BOTTOM_MARGIN + map_pos.y))


## Map-space position to view pixels (scroll applied).
func _to_view(map_pos: Vector2) -> Vector2:
	return _paper_local(map_pos) + Vector2(4.0, 4.0 - roundf(_scroll))


func _start_pos() -> Vector2:
	return Vector2(0.0, BOTTOM_MARGIN * 0.62)


func _node_point(node_id: String) -> Vector2:
	if node_id == "" or graph == null:
		return _start_pos()
	var n: MapNode = graph.node(node_id)
	return n.pos if n != null else _start_pos()


func _select_default() -> void:
	_selected = -1
	if reachable.is_empty():
		selection_changed.emit(null, false)
		return
	var best: float = INF
	for i: int in reachable.size():
		var d: float = absf(reachable[i].pos.x - _mini_pos.x)
		if d < best:
			best = d
			_selected = i
	selection_changed.emit(selected_node(), true)


# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if input_locked or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_cycle(-1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		_cycle(1)
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack"):
		confirm_selected()
	elif event.is_action_pressed(&"ui_up"):
		_scroll_by(-_row_px())
	elif event.is_action_pressed(&"ui_down"):
		_scroll_by(_row_px())
	else:
		return
	get_viewport().set_input_as_handled()


func _cycle(dir: int) -> void:
	if reachable.is_empty():
		return
	_selected = wrapi(_selected + dir, 0, reachable.size())
	_inspect = null
	selection_changed.emit(selected_node(), true)
	_ensure_visible(reachable[_selected])


func _ensure_visible(n: MapNode) -> void:
	var y: float = _paper_local(n.pos).y
	if y - _scroll_target < 30.0 or y - _scroll_target > size.y - 30.0:
		_scroll_target = clampf(y - size.y * 0.5, 0.0, _max_scroll())


func _gui_input(event: InputEvent) -> void:
	if input_locked:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_by(-24.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_by(24.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_drag_last = mb.position.y
			_tap(mb.position)
		accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if touch_mode and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_scroll_by(_drag_last - mm.position.y)
			_drag_last = mm.position.y
		elif not touch_mode:
			_hover(mm.position)
	elif event is InputEventScreenDrag:
		_scroll_by(-(event as InputEventScreenDrag).relative.y)
		accept_event()


func _hit(view_pos: Vector2) -> MapNode:
	if graph == null:
		return null
	for n: MapNode in graph.all_nodes():
		if _to_view(n.pos).distance_to(view_pos) <= HIT_R:
			return n
	return null


func _reachable_index(n: MapNode) -> int:
	for i: int in reachable.size():
		if reachable[i] == n:
			return i
	return -1


func _hover(view_pos: Vector2) -> void:
	var n: MapNode = _hit(view_pos)
	if n == null:
		return
	var i: int = _reachable_index(n)
	if i >= 0:
		if i != _selected or _inspect != null:
			_selected = i
			_inspect = null
			selection_changed.emit(n, true)
	elif _inspect != n:
		_inspect = n
		selection_changed.emit(n, false)


func _tap(view_pos: Vector2) -> void:
	var n: MapNode = _hit(view_pos)
	if n == null:
		return
	var i: int = _reachable_index(n)
	if i < 0:
		_inspect = n
		selection_changed.emit(n, false)
		return
	if touch_mode and i != _selected:
		_selected = i
		_inspect = null
		selection_changed.emit(n, true)
		return
	_selected = i
	_confirm(n)


func _confirm(n: MapNode) -> void:
	input_locked = true
	_inspect = null
	var from: Vector2 = _mini_pos
	var to: Vector2 = n.pos
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		_mini_pos = from.lerp(to, k)
		_mini_hop = sin(k * PI) * 12.0, 0.0, 1.0, float(_info.get("move_time", 0.4))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		current_id = n.id()
		visited.append(n.id())
		reachable.clear()
		_selected = -1
		node_chosen.emit(n.id()))


# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	# The gaming table under the chart: dark oak planks with grain.
	draw_rect(Rect2(Vector2.ZERO, size), RunPalette.W1)
	var plank: float = 46.0
	var y: float = -fmod(_scroll * 0.35, plank)
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), RunPalette.N1, 2.0)
		var gx: float = fmod(absf(y) * 7.3, 37.0)
		while gx < size.x:
			draw_line(Vector2(gx, y + 9), Vector2(gx + 22, y + 10), RunPalette.W2, 1.0)
			draw_line(Vector2(gx + 9, y + 27), Vector2(gx + 40, y + 26), RunPalette.W2, 1.0)
			gx += 61.0
		y += plank


func _draw_ink() -> void:
	if graph == null:
		return
	_ink.draw_set_transform(Vector2(4.0, 4.0 - roundf(_scroll)))
	_draw_banner()
	_draw_edges()
	_draw_start()
	for n: MapNode in graph.all_nodes():
		_draw_node(n)
	_draw_miniature()
	_ink.draw_set_transform(Vector2.ZERO)


func _draw_banner() -> void:
	var cx: float = _paper_size.x * 0.5
	var y: float = 22.0
	var w: float = 196.0
	var h: float = 26.0
	for dir: int in [-1, 1]:
		var ex: float = cx + dir * (w * 0.5 - 6.0)
		var tail := PackedVector2Array([Vector2(ex, y + 6), Vector2(ex + dir * 30, y + 6), Vector2(ex + dir * 22, y + 6 + h * 0.5), Vector2(ex + dir * 30, y + 6 + h), Vector2(ex, y + 6 + h)])
		_ink.draw_colored_polygon(tail, RunPalette.F1)
		_ink.draw_polyline(tail, RunPalette.N1, 1.0)
	var body := Rect2(cx - w * 0.5, y, w, h)
	_ink.draw_rect(body, RunPalette.F2)
	_ink.draw_rect(Rect2(body.position + Vector2(0, h - 4), Vector2(w, 4)), RunPalette.F1)
	_ink.draw_rect(body, RunPalette.N1, false, 1.0)
	_ink.draw_line(body.position + Vector2(4, 3), body.position + Vector2(w - 4, 3), RunPalette.F3, 1.0)
	var title: String = "ACT %s" % _roman(int(_info.get("act", 1)))
	_text(title, Vector2(cx, y + 11), 9, RunPalette.F6, true)
	_text(str(_info.get("act_name", "")), Vector2(cx, y + 22), 12, RunPalette.N8, true)


func _draw_edges() -> void:
	var march: float = _time * 10.0
	var reach_ids: Dictionary = {}
	for r: MapNode in reachable:
		reach_ids[r.id()] = true
	for n: MapNode in graph.all_nodes():
		for c: int in n.children:
			var child: MapNode = graph.node_at(n.row + 1, c)
			if child == null:
				continue
			var travelled: bool = visited.has(n.id()) and visited.has(child.id())
			var live: bool = n.id() == current_id and reach_ids.has(child.id())
			_edge(n.pos, child.pos, n.id() + child.id(), travelled, live, march)
	if current_id == "" or graph.row_nodes(1).any(func(x: MapNode) -> bool: return visited.has(x.id())):
		for n: MapNode in graph.row_nodes(1):
			var live0: bool = current_id == "" and reach_ids.has(n.id())
			_edge(_start_pos(), n.pos, "start" + n.id(), visited.has(n.id()), live0, march)


func _edge(a_map: Vector2, b_map: Vector2, key: String, travelled: bool, live: bool, march: float) -> void:
	var a: Vector2 = _paper_local(a_map)
	var b: Vector2 = _paper_local(b_map)
	var dir: Vector2 = (b - a).normalized()
	a += dir * (NODE_R + 3.0)
	b -= dir * (NODE_R + 3.0)
	var perp := Vector2(-dir.y, dir.x)
	var bend: float = float(posmod(StableHash.fnv1a64(key), 9)) - 4.0
	var ctrl: Vector2 = (a + b) * 0.5 + perp * bend
	var pts := PackedVector2Array()
	var steps: int = maxi(8, ceili(a.distance_to(b) / 2.0))
	for i: int in steps + 1:
		var t: float = float(i) / float(steps)
		pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	if travelled:
		_ink.draw_polyline(pts, RunPalette.F2, 2.0)
		return
	var col: Color = RunPalette.F2 if live else Color(RunPalette.N2, 0.72)
	var width: float = 2.0
	var offset: float = march if live else 0.0
	var acc: float = 0.0
	for i: int in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		var phase: float = fmod(acc + 1000.0 - offset, DASH + GAP)
		if phase < DASH:
			_ink.draw_line(pts[i], pts[i + 1], col, width)
		acc += seg


func _draw_start() -> void:
	var c: Vector2 = _paper_local(_start_pos())
	MapIcons.draw_node_icon(_ink, &"start", c + Vector2(0, 4), 1.0, RunPalette.N2)
	_text(str(_info.get("start_label", "Stairs down")), c + Vector2(0, 22), 9, RunPalette.W2, true)


func _draw_node(n: MapNode) -> void:
	var c: Vector2 = _paper_local(n.pos)
	var is_boss: bool = n.type == MapNode.BOSS or n.type == MapNode.FINAL
	var r: float = BOSS_R if is_boss else NODE_R
	var is_visited: bool = visited.has(n.id())
	var ri: int = _reachable_index(n)
	var cur_row: int = graph.node(current_id).row if current_id != "" and graph.node(current_id) != null else 0
	var passed: bool = not is_visited and n.row <= cur_row
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU)
	# Reachable pulse and selection rings.
	if ri >= 0:
		_ink.draw_arc(c, r + 3.0 + pulse * 3.0, 0, TAU, 28, Color(RunPalette.F5, 0.35 + 0.45 * pulse), 2.0)
		if ri == _selected:
			_ink.draw_arc(c, r + 4.0, 0, TAU, 28, RunPalette.F5, 2.0)
			_ink.draw_arc(c, r + 7.0, 0, TAU, 28, Color(RunPalette.F6, 0.8), 1.0)
			var bob: float = roundf(sin(_time * 5.0) * 2.0)
			var tip := c + Vector2(0, -r - 8.0 + bob)
			_ink.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5, -6), tip + Vector2(5, -6)]), RunPalette.F5)
			_ink.draw_polyline(PackedVector2Array([tip, tip + Vector2(-5, -6), tip + Vector2(5, -6), tip]), RunPalette.N1, 1.0)
	if _inspect == n:
		_ink.draw_arc(c, r + 4.0, 0, TAU, 20, Color(RunPalette.N2, 0.8), 1.0)
	# Token: shadow, disc, rim.
	_ink.draw_circle(c + Vector2(1, 2), r, Color(RunPalette.N1, 0.35))
	var face: Color = RunPalette.N8.lerp(RunPalette.W6, 0.35)
	if is_boss:
		face = RunPalette.N3
	_ink.draw_circle(c, r, face)
	_ink.draw_arc(c, r, 0, TAU, 28, RunPalette.N2, 2.0)
	if n.type == MapNode.ELITE:
		_ink.draw_arc(c, r - 2.0, 0, TAU, 24, RunPalette.F5, 1.0)
	if is_boss:
		_ink.draw_arc(c, r - 3.0, 0, TAU, 28, RunPalette.F3, 1.0)
	var ink: Color = RunPalette.N2 if not is_boss else RunPalette.N8
	MapIcons.draw_node_icon(_ink, n.type, c, 1.6 if is_boss else 1.0, ink)
	if passed:
		_ink.draw_circle(c, r + 1.0, Color(RunPalette.W6, 0.55))
	if n.content.get("tale_pin", false):
		var q: Vector2 = c + Vector2(r - 2, -r + 2)
		_ink.draw_line(q + Vector2(-3, 4), q + Vector2(4, -5), RunPalette.N1, 2.0)
		_ink.draw_colored_polygon(PackedVector2Array([q + Vector2(4, -5), q + Vector2(1, -1), q + Vector2(5, -1)]), RunPalette.N8)
	if is_visited:
		_draw_stamp(c, n.id())
	if is_boss:
		var bname: String = str(_info.get("final_name" if n.type == MapNode.FINAL else "boss_name", ""))
		if bname != "":
			_text(bname.to_upper(), c + Vector2(0, -r - 6), 9, RunPalette.F2, true)


func _draw_stamp(c: Vector2, key: String) -> void:
	var rot: float = (float(posmod(StableHash.fnv1a64(key), 40)) - 20.0) * PI / 180.0
	var col := Color(RunPalette.F2, 0.85)
	_ink.draw_arc(c, NODE_R + 2.0, 0, TAU, 24, col, 2.0)
	_ink.draw_arc(c, NODE_R - 1.0, 0, TAU, 24, Color(RunPalette.F2, 0.5), 1.0)
	var a: Vector2 = c + Vector2(-5, 0).rotated(rot)
	var m: Vector2 = c + Vector2(-1, 4).rotated(rot)
	var b: Vector2 = c + Vector2(6, -5).rotated(rot)
	_ink.draw_polyline(PackedVector2Array([a, m, b]), col, 3.0)


func _draw_miniature() -> void:
	var feet: Vector2 = _paper_local(_mini_pos) + Vector2(0, -4)
	var lift := Vector2(0, -roundf(_mini_hop))
	_ink.draw_set_transform(Vector2(4.0, 4.0 - roundf(_scroll)))
	var shadow_w: float = 8.0 - _mini_hop * 0.25
	_ink.draw_colored_polygon(_ellipse(feet + Vector2(0, 3), shadow_w, 2.5), Color(RunPalette.N1, 0.4))
	var base: Vector2 = feet + lift
	_ink.draw_colored_polygon(_ellipse(base + Vector2(0, 1), 7.0, 3.0), RunPalette.N4)
	_ink.draw_colored_polygon(_ellipse(base, 7.0, 2.5), RunPalette.N5)
	var body := PackedVector2Array([base + Vector2(-5, -1), base + Vector2(-3, -10), base + Vector2(3, -10), base + Vector2(5, -1)])
	_ink.draw_colored_polygon(body, RunPalette.N6)
	_ink.draw_line(base + Vector2(-2, -9), base + Vector2(-3, -2), RunPalette.N7, 1.0)
	_ink.draw_colored_polygon(_ellipse(base + Vector2(0, -11), 4.5, 1.5), RunPalette.N5)
	_ink.draw_circle(base + Vector2(0, -15), 4.0, RunPalette.N6)
	_ink.draw_circle(base + Vector2(-1.3, -16.3), 1.4, RunPalette.N7)
	_ink.draw_polyline(body + PackedVector2Array([body[0]]), RunPalette.N1, 1.0)
	_ink.draw_arc(base + Vector2(0, -15), 4.0, 0, TAU, 16, RunPalette.N1, 1.0)


static func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in 16:
		var a: float = TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _text(t: String, centre: Vector2, font_size: int, col: Color, outline: bool = false) -> void:
	var w: float = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := Vector2(roundf(centre.x - w * 0.5), roundf(centre.y))
	if outline:
		_ink.draw_string_outline(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(RunPalette.N1, 0.85))
	_ink.draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


static func _roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V"][clampi(n, 0, 5)]

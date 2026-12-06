class_name MapView
extends Control
## The act map as the cellar cutaway (run-map.md "Presentation" and
## "Navigation"): a side-on slice through the cellars below the Hollow
## Flagon, laid out by [CutawayLayout]. Chambers are cavities in the rock,
## joined by ladders, rope drops, stairs and crawl tunnels. The hero's
## lantern lights the chambers near them; visited chambers keep a dim glow
## and a chalk mark; chambers more than two rows ahead sit in darkness as
## silhouettes marked "?". The hero (SpriteLibrary "newcomer") walks the
## passage to the chosen chamber, and any confirm skips the walk.
##
## Input: left / right move between reachable chambers, accept or attack
## confirms, up / down and the wheel look ahead; the mouse hovers to select
## and clicks to go; touch taps to select, taps again (or the panel's Go) to
## go, and drags to look ahead. The view only reports intent:
## [signal node_chosen] fires after the walk; the composition root asks
## RunFlow to move. The graph, seeds and saves are untouched.
##
## Usage:
## [codeblock]
## view.setup(graph, run.visited, run.node_id, flow.reachable_nodes(), {"act": 1, "act_name": "The Cellars"})
## view.node_chosen.connect(func(id: String) -> void: RunState.flow.choose_node(id))
## [/codeblock]

## The player confirmed a reachable chamber (after the walk).
signal node_chosen(node_id: String)
## The selected or inspected chamber changed. [param node] may be null;
## [param known] is false for an unlit chamber, whose type must stay hidden.
signal selection_changed(node: MapNode, reachable: bool, known: bool)

## Movement under which a press still counts as a tap (game px).
const TAP_SLOP: float = 8.0
## Extra hit area around chambers for the mouse and for touch (game px).
const HIT_PAD_MOUSE: float = 8.0
const HIT_PAD_TOUCH: float = 16.0
## Hero sprite scale (2 screen pixels per art pixel at 1080p).
const HERO_SCALE: float = 2.0 / 3.0
## Walk speed along a passage (game px per second) and the cap on the walk
## as a multiple of the data's move time.
const WALK_SPEED: float = 150.0
const WALK_MAX_FACTOR: float = 3.0
const MAX_LIGHTS: int = 32
const SHADER: Shader = preload("res://src/run/map/canvas_map_cutaway_light.gdshader")
const H := CutawayTheme.H

var graph: MapGraph
var visited: Array[String] = []
var current_id: String = ""
## Blocks input (panel open, walk running, routing).
var input_locked: bool = false
## Touch scheme: taps select first, then confirm.
var touch_mode: bool = false
## The cutaway layout of [member graph].
var plan: CutawayLayout
## Selection state.
var cursor: CutawayCursor

var _info: Dictionary = {}
var _th: CutawayTheme
var _tiers: Dictionary = {}
var _lantern_rows: int = CutawayCursor.LANTERN_ROWS
var _world: Control
var _terrain: CutawayTerrain
var _fx: Control
var _hero: Node2D
var _sprite: AnimatedSprite2D
var _shade: ColorRect
var _mat: ShaderMaterial
var _marks: Control
var _font: Font
var _scroll: float = 0.0
var _scroll_target: float = 0.0
var _time: float = 0.0
var _hero_pos: Vector2 = Vector2.ZERO
var _facing: float = 1.0
var _walking: bool = false
var _walk_tween: Tween
var _walk_path: PackedVector2Array = PackedVector2Array()
var _walk_to: MapNode = null
var _inspect: MapNode = null
var _pressing: bool = false
var _dragged: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_drag_y: float = 0.0


## Shows [param p_graph]. [param info]: "act" (int), "act_name",
## "boss_name", "final_name", "move_time" (s), "look_seed" (int, look only),
## "start_label", "lantern_rows" (int, default 2: rows the lantern reveals).
func setup(p_graph: MapGraph, p_visited: Array[String], p_current: String, p_reachable: Array[MapNode], info: Dictionary) -> void:
	graph = p_graph
	visited = p_visited.duplicate()
	current_id = p_current
	_info = info
	_lantern_rows = int(info.get("lantern_rows", CutawayCursor.LANTERN_ROWS))
	_font = ThemeDB.fallback_font
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	plan = CutawayLayout.new()
	plan.width = size.x
	plan.build(graph, int(info.get("look_seed", 1)))
	cursor = CutawayCursor.new(plan)
	_th = CutawayTheme.for_act(int(info.get("act", 1)))
	_build_layers()
	_refresh_tiers()
	_hero_pos = _stand_of(current_id)
	_place_hero()
	cursor.set_reachable(p_reachable, _hero_pos.x)
	_emit_selection()
	_scroll_target = _focus_scroll()
	_scroll = _scroll_target
	_apply_scroll()
	_update_lights()


## Replaces the reachable set (after a choice panel closes).
func set_reachable(p_reachable: Array[MapNode]) -> void:
	cursor.set_reachable(p_reachable, _hero_pos.x)
	_inspect = null
	_emit_selection()
	_scroll_target = _focus_scroll()


## Scrolls smoothly to the top of the cutaway (the act banner and the tavern).
func scroll_to_top() -> void:
	_scroll_target = 0.0


## The selected reachable node, or null.
func selected_node() -> MapNode:
	return cursor.selected() if cursor != null else null


## Starts the walk to the selected chamber (the panel's Go and confirm keys).
func confirm_selected() -> void:
	var n: MapNode = selected_node()
	if n != null and not input_locked:
		_confirm(n)


## True when the type of [param node] may be shown to the player now.
func is_known(node: MapNode) -> bool:
	return node != null and CutawayCursor.type_known(node, _tier(node))


## How the hero would get from here into [param node]: "ladder", "rope",
## "stairs" or "tunnel" ("" when no passage leads there from here).
func route_kind(node: MapNode) -> StringName:
	if node == null or plan == null:
		return &""
	var p: CutawayLayout.Passage = plan.passage(current_id if current_id != "" else CutawayLayout.START_ID, node.id())
	return p.kind if p != null else &""


## The theme of the shown act (the panel shares its colours).
func cutaway_theme() -> CutawayTheme:
	return _th


# --- Layers ------------------------------------------------------------------

func _build_layers() -> void:
	if _world == null:
		_world = Control.new()
		_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_world)
		_terrain = CutawayTerrain.new()
		_world.add_child(_terrain)
		_fx = Control.new()
		_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world.add_child(_fx)
		_fx.draw.connect(_draw_fx)
		_hero = Node2D.new()
		_world.add_child(_hero)
		_sprite = SpriteLibrary.make_sprite("newcomer")
		if _sprite != null:
			_sprite.scale = Vector2(HERO_SCALE, HERO_SCALE)
			_hero.add_child(_sprite)
		else:
			_hero.add_child(_HeroFigure.new())
		_shade = ColorRect.new()
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_shade.material = _mat
		add_child(_shade)
		_marks = Control.new()
		_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_marks)
		_marks.draw.connect(_draw_marks)
	_world.size = plan.world_size
	_fx.size = plan.world_size
	_shade.size = size
	_mat.set_shader_parameter(&"rect_size", size)
	_mat.set_shader_parameter(&"dark_colour", _th.dark)


func _refresh_tiers() -> void:
	_tiers.clear()
	for n: MapNode in graph.all_nodes():
		_tiers[n.id()] = _tier(n)
	_terrain.paint(plan, _th, _tiers, int(_info.get("look_seed", 1)))


func _current_row() -> int:
	var n: MapNode = graph.node(current_id) if current_id != "" else null
	return n.row if n != null else 0


func _tier(n: MapNode) -> CutawayCursor.Tier:
	return CutawayCursor.tier(n, current_id, _current_row(), visited, _lantern_rows)


func _stand_of(id: String) -> Vector2:
	var c: CutawayLayout.Chamber = plan.chamber(id if id != "" else CutawayLayout.START_ID)
	if c == null:
		c = plan.start_chamber()
	return c.stand()


func _emit_selection() -> void:
	var n: MapNode = cursor.selected()
	selection_changed.emit(n, n != null, n == null or is_known(n))


# --- Frame -------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	if not input_locked:
		var stick: float = Input.get_axis(&"ui_up", &"ui_down")
		if absf(stick) > 0.5:
			_scroll_by(stick * 260.0 * delta)
	if _walking:
		_scroll_target = clampf(_hero_pos.y - size.y * 0.45, 0.0, _max_scroll())
	_scroll = lerpf(_scroll, _scroll_target, 1.0 - exp(-9.0 * delta))
	if absf(_scroll - _scroll_target) < 0.25:
		_scroll = _scroll_target
	_apply_scroll()
	_place_hero()
	_update_lights()
	_fx.queue_redraw()
	_marks.queue_redraw()


func _apply_scroll() -> void:
	if _world != null:
		_world.position = Vector2(0.0, -roundf(_scroll))


func _max_scroll() -> float:
	return maxf(0.0, plan.world_size.y - size.y) if plan != null else 0.0


func _scroll_by(dy: float) -> void:
	_scroll_target = clampf(_scroll_target + dy, 0.0, _max_scroll())


## Frames the hero and the selected chamber together (the hero a little
## above the middle, so the way down is in view).
func _focus_scroll() -> float:
	# The hero's chamber near the top, the way down (and the dark beyond the
	# lantern) below it.
	# On the landing the tavern above stays in view.
	var here: CutawayLayout.Chamber = plan.chamber(current_id)
	var y: float = here.rect.position.y - 26.0 if here != null else 0.0
	var sel: MapNode = cursor.selected() if cursor != null else null
	if sel != null:
		y = maxf(y, plan.chamber(sel.id()).rect.end.y + 24.0 - size.y)
	return clampf(y, 0.0, _max_scroll())


func _place_hero() -> void:
	if _hero == null:
		return
	_hero.position = _hero_pos.round()
	if _sprite != null:
		_sprite.flip_h = _facing < 0.0
	else:
		_hero.scale = Vector2(_facing, 1.0)


func _update_lights() -> void:
	var lights: Array[Vector4] = []
	var tints: Array[Vector4] = []
	var off := Vector2(0.0, -roundf(_scroll))
	var add := func(p: Vector2, r: float, s: float, tint: Color, warmth: float) -> void:
		var v: Vector2 = p + off
		if lights.size() >= MAX_LIGHTS or v.y < -r or v.y > size.y + r:
			return
		lights.append(Vector4(v.x, v.y, r, s))
		tints.append(Vector4(tint.r, tint.g, tint.b, warmth))
	var flicker: float = sin(_time * 9.0) * 1.5 + sin(_time * 23.0) * 1.0
	# The hero's lantern first, so it is never culled.
	add.call(_hero_pos + Vector2(0, -14), 118.0 + flicker, 1.0, H[4], 0.3)
	# The room above and the landing.
	var land: CutawayLayout.Chamber = plan.start_chamber()
	add.call(Vector2(plan.world_size.x * 0.5, 28.0), plan.world_size.x * 0.62, 1.0 if _th.act == 1 else 0.8, H[4] if _th.act == 1 else _th.accent[4], 0.22 if _th.act == 1 else 0.08)
	add.call(land.centre(), 110.0, 0.75, H[4], 0.15)
	var cur_row: int = _current_row()
	var sel: MapNode = cursor.selected()
	if sel != null:
		var p: CutawayLayout.Passage = plan.passage(current_id if current_id != "" else CutawayLayout.START_ID, sel.id())
		if p != null:
			add.call((p.a + p.b) * 0.5, 34.0, 0.55, H[4], 0.25)
	for c: CutawayLayout.Chamber in plan.chambers.values():
		if c.node == null:
			continue
		var t: CutawayCursor.Tier = _tiers.get(c.id, CutawayCursor.Tier.DARK)
		var span: float = maxf(c.rect.size.x, c.rect.size.y)
		match t:
			CutawayCursor.Tier.CURRENT:
				add.call(c.centre(), span * 0.9, 1.0, H[4], 0.2)
			CutawayCursor.Tier.LIT:
				var near: bool = c.row <= cur_row + 1
				add.call(c.centre(), span * (0.85 if near else 0.75), 0.95 if near else 0.7, H[4], 0.12)
			CutawayCursor.Tier.VISITED:
				add.call(c.centre(), span * 0.6, 0.5, H[3], 0.35)
			CutawayCursor.Tier.PASSED:
				add.call(c.centre(), span * 0.45, 0.22, H[3], 0.1)
			CutawayCursor.Tier.DARK:
				if c.node.type == MapNode.BOSS or c.node.type == MapNode.FINAL:
					add.call(c.centre() + Vector2(0, -20), 36.0, 0.2, RunPalette.F3, 0.6)
		if t != CutawayCursor.Tier.DARK and c.node.type == MapNode.HEARTH:
			add.call(ChamberArt.fire_point(CutawayTerrain.vignette_base(c)), 30.0 + flicker, 0.5, H[4], 0.5)
	var packed_l := PackedVector4Array(lights)
	var packed_t := PackedVector4Array(tints)
	packed_l.resize(MAX_LIGHTS)
	packed_t.resize(MAX_LIGHTS)
	_mat.set_shader_parameter(&"lights", packed_l)
	_mat.set_shader_parameter(&"tints", packed_t)
	_mat.set_shader_parameter(&"light_count", lights.size())


# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or cursor == null:
		return
	if _walking:
		if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack"):
			_finish_walk()
			get_viewport().set_input_as_handled()
		return
	if input_locked:
		return
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_cycle(-1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		_cycle(1)
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack"):
		confirm_selected()
	elif event.is_action_pressed(&"ui_up"):
		_scroll_by(-60.0)
	elif event.is_action_pressed(&"ui_down"):
		_scroll_by(60.0)
	else:
		return
	get_viewport().set_input_as_handled()


func _cycle(dir: int) -> void:
	if cursor.cycle(dir) == null:
		return
	_inspect = null
	_emit_selection()
	_scroll_target = _focus_scroll()


func _gui_input(event: InputEvent) -> void:
	if cursor == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if not input_locked:
				_scroll_by(-28.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if not input_locked:
				_scroll_by(28.0)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_dragged = false
				_press_pos = mb.position
				_last_drag_y = mb.position.y
			elif _pressing:
				_pressing = false
				if not _dragged:
					_tap(mb.position)
		accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _pressing and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if not _dragged and mm.position.distance_to(_press_pos) > TAP_SLOP:
				_dragged = true
			if _dragged and not _walking:
				# Drag to look ahead (touch arrives here as emulated mouse).
				_scroll_target = clampf(_scroll_target + (_last_drag_y - mm.position.y), 0.0, _max_scroll())
				_scroll = _scroll_target
				_last_drag_y = mm.position.y
		elif not touch_mode and not input_locked:
			_hover(mm.position)


func _world_point(view_pos: Vector2) -> Vector2:
	return view_pos + Vector2(0.0, roundf(_scroll))


func _hover(view_pos: Vector2) -> void:
	var n: MapNode = cursor.hit(_world_point(view_pos), HIT_PAD_MOUSE)
	if n == null:
		return
	if cursor.is_reachable(n):
		if n != cursor.selected() or _inspect != null:
			cursor.select(n)
			_inspect = null
			_emit_selection()
	elif _inspect != n:
		_inspect = n
		selection_changed.emit(n, false, is_known(n))


func _tap(view_pos: Vector2) -> void:
	if _walking:
		_finish_walk()
		return
	if input_locked:
		return
	var n: MapNode = cursor.hit(_world_point(view_pos), HIT_PAD_TOUCH if touch_mode else HIT_PAD_MOUSE)
	if n == null:
		return
	if not cursor.is_reachable(n):
		_inspect = n
		selection_changed.emit(n, false, is_known(n))
		return
	if touch_mode and (n != cursor.selected() or _inspect != null):
		cursor.select(n)
		_inspect = null
		_emit_selection()
		_scroll_target = _focus_scroll()
		return
	cursor.select(n)
	_confirm(n)


# --- The walk ------------------------------------------------------------------

func _confirm(n: MapNode) -> void:
	input_locked = true
	_inspect = null
	_walk_to = n
	_walk_path = plan.walk_path(current_id if current_id != "" else CutawayLayout.START_ID, n.id())
	if _walk_path.size() < 2:
		_walk_path = PackedVector2Array([_hero_pos, plan.chamber(n.id()).stand()])
	var total: float = 0.0
	for i: int in _walk_path.size() - 1:
		total += _walk_path[i].distance_to(_walk_path[i + 1])
	var move_time: float = float(_info.get("move_time", 0.4))
	var dur: float = clampf(total / WALK_SPEED, move_time, move_time * WALK_MAX_FACTOR)
	_walking = true
	_walk_tween = create_tween()
	_walk_tween.tween_method(_walk_at.bind(total), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_walk_tween.tween_callback(_finish_walk)


func _walk_at(k: float, total: float) -> void:
	var d: float = k * total
	for i: int in _walk_path.size() - 1:
		var a: Vector2 = _walk_path[i]
		var b: Vector2 = _walk_path[i + 1]
		var seg: float = a.distance_to(b)
		if d <= seg or i == _walk_path.size() - 2:
			_hero_pos = a.lerp(b, clampf(d / maxf(seg, 0.001), 0.0, 1.0))
			var dir: Vector2 = (b - a)
			if absf(dir.x) > 0.5:
				_facing = signf(dir.x)
			_animate(&"fall" if absf(dir.y) > absf(dir.x) * 1.2 else &"run")
			return
		d -= seg


func _animate(anim: StringName) -> void:
	if _sprite != null and _sprite.sprite_frames.has_animation(anim) and _sprite.animation != anim:
		_sprite.play(anim)


## Ends the walk at once (a confirm or tap during it skips the rest).
func _finish_walk() -> void:
	if not _walking:
		return
	_walking = false
	if _walk_tween != null and _walk_tween.is_valid():
		_walk_tween.kill()
	var n: MapNode = _walk_to
	_hero_pos = plan.chamber(n.id()).stand()
	_facing = 1.0
	_animate(&"idle")
	current_id = n.id()
	visited.append(n.id())
	cursor.clear()
	_refresh_tiers()
	node_chosen.emit(n.id())


# --- Effects (under the darkness) ------------------------------------------------

func _draw_fx() -> void:
	if plan == null:
		return
	var t: float = _time
	if _th.act == 1:
		ChamberArt.draw_flame(_fx, CutawayTerrain.taproom_fire(), 1.6, t)
	for c: CutawayLayout.Chamber in plan.chambers.values():
		if c.node == null or not is_known(c.node):
			continue
		var b: Vector2 = CutawayTerrain.vignette_base(c)
		match c.node.type:
			MapNode.HEARTH:
				ChamberArt.draw_flame(_fx, ChamberArt.fire_point(b), 1.0, t + float(c.look & 15))
				# Sparks rising.
				for i: int in 3:
					var ph: float = fmod(t * 0.9 + float(i) * 0.33 + float(c.look & 7) * 0.1, 1.0)
					var sp: Vector2 = ChamberArt.fire_point(b) + Vector2(sin(ph * 9.0 + float(i)) * 3.0, -10.0 - ph * 16.0)
					_fx.draw_rect(Rect2(sp.round(), Vector2(1, 1)), Color(RunPalette.F6, 1.0 - ph))
			MapNode.EVENT:
				ChamberArt.draw_flame(_fx, ChamberArt.candle_point(b) + Vector2(0, 2), 0.45, t * 1.3 + float(c.look & 15))
			MapNode.BOSS:
				for bp: Vector2 in ChamberArt.brazier_points(b):
					ChamberArt.draw_flame(_fx, bp, 1.1, t + bp.x)
	if _th.act == 2:
		# Drips from the ceilings of lit chambers.
		for c: CutawayLayout.Chamber in plan.chambers.values():
			if c.node == null or not is_known(c.node):
				continue
			var ph: float = fmod(t * 0.7 + float(c.look & 31) / 31.0, 1.0)
			var x: float = c.rect.position.x + 12.0 + float(posmod(c.look >> 5, int(c.rect.size.x) - 24))
			var y: float = c.rect.position.y + 16.0 + ph * ph * (c.rect.size.y - 20.0)
			_fx.draw_rect(Rect2(Vector2(x, y).round(), Vector2(1, 2)), _th.accent[5])
	# The hero's lantern, hanging at the belt and swinging.
	var swing: float = sin(t * 3.0) * 0.8 + (sin(t * 14.0) * 1.2 if _walking else 0.0)
	var lp: Vector2 = (_hero_pos + Vector2(_facing * 7.0 + swing, -11.0)).round()
	_fx.draw_rect(Rect2(lp + Vector2(-2, -3), Vector2(5, 6)), RunPalette.N1)
	_fx.draw_rect(Rect2(lp + Vector2(-1, -2), Vector2(3, 4)), RunPalette.F6)
	_fx.draw_rect(Rect2(lp + Vector2(-1, -4), Vector2(3, 1)), RunPalette.N5)
	# Dust motes drifting in the lantern light.
	for i: int in 6:
		var ph: float = fmod(t * 0.12 + float(i) * 0.167, 1.0)
		var mp: Vector2 = _hero_pos + Vector2(sin(float(i) * 2.3 + t * 0.5) * 34.0, -50.0 + ph * 60.0)
		_fx.draw_rect(Rect2(mp.round(), Vector2(1, 1)), Color(H[5], 0.5 * sin(ph * PI)))


# --- Marks (above the darkness) --------------------------------------------------

func _draw_marks() -> void:
	if plan == null:
		return
	_marks.draw_set_transform(Vector2(0.0, -roundf(_scroll)))
	_draw_gauge()
	_draw_banner()
	var land: CutawayLayout.Chamber = plan.start_chamber()
	_plaque(str(_info.get("start_label", "Stairs down")), Vector2(land.centre().x, land.rect.position.y + 12.0))
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU)
	var sel: MapNode = cursor.selected()
	_draw_route(sel)
	for c: CutawayLayout.Chamber in plan.chambers.values():
		if c.node == null:
			continue
		var t: CutawayCursor.Tier = _tiers.get(c.id, CutawayCursor.Tier.DARK)
		var outline: PackedVector2Array = CutawayTerrain.outline_of(c)
		outline.append(outline[0])
		var known: bool = CutawayCursor.type_known(c.node, t)
		if not known:
			_marks.draw_polyline(outline, Color(_th.rock_hi.lerp(RunPalette.N6, 0.4), 0.35), 1.0)
			_glyph("?", c.centre() + Vector2(0, 7), 18, RunPalette.N6.lerp(_th.rock_hi, 0.4))
		if t == CutawayCursor.Tier.VISITED:
			_chalk(c)
		if cursor.is_reachable(c.node):
			var col: Color = RunPalette.F5
			if c.node == sel:
				_marks.draw_polyline(outline, Color(RunPalette.N1, 0.8), 5.0)
				_marks.draw_polyline(outline, RunPalette.F5, 3.0)
				_marks.draw_polyline(outline, RunPalette.F6, 1.0)
				var bob: float = roundf(sin(_time * 5.0) * 2.0)
				var tip := Vector2(c.centre().x, c.rect.position.y - 5.0 + bob)
				var tri := PackedVector2Array([tip, tip + Vector2(-6, -7), tip + Vector2(6, -7)])
				_marks.draw_colored_polygon(tri, RunPalette.F5)
				tri.append(tip)
				_marks.draw_polyline(tri, RunPalette.N1, 1.0)
			else:
				_marks.draw_polyline(outline, Color(col, 0.35 + 0.5 * pulse), 2.0)
		elif _inspect == c.node:
			_marks.draw_polyline(outline, Color(RunPalette.N7, 0.85), 1.0)
		if c.node.type == MapNode.BOSS or c.node.type == MapNode.FINAL:
			var bname: String = str(_info.get("final_name" if c.node.type == MapNode.FINAL else "boss_name", ""))
			if bname != "":
				_glyph(bname.to_upper(), Vector2(c.centre().x, c.rect.end.y + 14.0), 10, RunPalette.F3.lerp(RunPalette.N8, 0.25))
		elif known and c.node.content.get("tale_pin", false):
			var q: Vector2 = Vector2(c.rect.end.x - 8.0, c.rect.position.y + 14.0)
			_marks.draw_line(q + Vector2(-3, 4), q + Vector2(4, -5), RunPalette.N1, 3.0)
			_marks.draw_line(q + Vector2(-3, 4), q + Vector2(4, -5), RunPalette.N8, 1.0)
	_marks.draw_set_transform(Vector2.ZERO)


## Gold footprints along the passage to the selected chamber.
func _draw_route(sel: MapNode) -> void:
	if sel == null or _walking:
		return
	var path: PackedVector2Array = plan.walk_path(current_id if current_id != "" else CutawayLayout.START_ID, sel.id())
	if path.size() < 2:
		return
	var step: float = 7.0
	var march: float = fmod(_time * 14.0, step)
	var acc: float = 0.0
	for i: int in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var seg: float = a.distance_to(b)
		var d: float = fmod(step - fmod(acc, step), step) + march
		while d < seg:
			var p: Vector2 = a.lerp(b, d / seg).round()
			_marks.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(RunPalette.N1, 0.6))
			_marks.draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(2, 2)), RunPalette.F6)
			d += step
		acc += seg


func _chalk(c: CutawayLayout.Chamber) -> void:
	# A chalk tally on the wall: this room is done.
	var o := Vector2(c.rect.end.x - 18.0, c.rect.position.y + 18.0).round()
	var col := Color(RunPalette.N7, 0.85)
	for i: int in 3:
		_marks.draw_line(o + Vector2(i * 3, 0), o + Vector2(i * 3 - 1, 8), col, 1.0)
	_marks.draw_line(o + Vector2(-3, 6), o + Vector2(9, 1), col, 1.0)


func _draw_gauge() -> void:
	var land: CutawayLayout.Chamber = plan.start_chamber()
	var x: float = 8.0
	var y0: float = land.rect.end.y + 8.0
	var deepest: float = y0
	for c: CutawayLayout.Chamber in plan.chambers.values():
		deepest = maxf(deepest, c.rect.end.y)
	_marks.draw_rect(Rect2(x - 1, y0, 6, deepest - y0), RunPalette.N1)
	_marks.draw_rect(Rect2(x, y0, 4, deepest - y0), RunPalette.W2)
	_marks.draw_rect(Rect2(x, y0, 1, deepest - y0), RunPalette.W3)
	var cur_row: int = _current_row()
	var rows: Dictionary = {}
	for c: CutawayLayout.Chamber in plan.chambers.values():
		if c.node == null:
			continue
		if not rows.has(c.row):
			rows[c.row] = [0.0, 0]
		rows[c.row][0] += c.centre().y
		rows[c.row][1] += 1
	for r: int in rows:
		var y: float = roundf(float(rows[r][0]) / float(rows[r][1]))
		var first: MapNode = graph.row_nodes(r)[0]
		var big: bool = first.type == MapNode.BOSS or first.type == MapNode.FINAL
		var here: bool = r == cur_row
		var ahead: bool = r > cur_row and r <= cur_row + _lantern_rows
		var col: Color = RunPalette.F5 if here else (RunPalette.N7 if ahead or r < cur_row else RunPalette.N5)
		_marks.draw_rect(Rect2(x - 2, y - 1, 8, 3), RunPalette.N1)
		_marks.draw_rect(Rect2(x - 1, y, 6, 1), col)
		if big:
			MapIcons.draw_node_icon(_marks, &"boss" if first.type == MapNode.BOSS else &"final", Vector2(x + 13, y), 0.62, col)
		else:
			_glyph(str(r), Vector2(x + 13, y + 4), 11, col, false)
		if here:
			_marks.draw_colored_polygon(PackedVector2Array([Vector2(x + 21, y), Vector2(x + 25, y - 3), Vector2(x + 25, y + 3)]), RunPalette.F5)


func _draw_banner() -> void:
	var cx: float = plan.world_size.x * 0.5
	var y: float = 8.0
	var w: float = 196.0
	var h: float = 28.0
	for dir: int in [-1, 1]:
		var ex: float = cx + dir * (w * 0.5 - 6.0)
		var tail := PackedVector2Array([Vector2(ex, y + 6), Vector2(ex + dir * 30, y + 6), Vector2(ex + dir * 22, y + 6 + h * 0.5), Vector2(ex + dir * 30, y + 6 + h), Vector2(ex, y + 6 + h)])
		_marks.draw_colored_polygon(tail, RunPalette.F1)
		tail.append(tail[0])
		_marks.draw_polyline(tail, RunPalette.N1, 1.0)
	var body := Rect2(cx - w * 0.5, y, w, h)
	_marks.draw_rect(body, RunPalette.F2)
	_marks.draw_rect(Rect2(body.position + Vector2(0, h - 4), Vector2(w, 4)), RunPalette.F1)
	_marks.draw_rect(body, RunPalette.N1, false, 1.0)
	_marks.draw_line(body.position + Vector2(4, 3), body.position + Vector2(w - 4, 3), RunPalette.F3, 1.0)
	_glyph("ACT %s" % _roman(int(_info.get("act", 1))), Vector2(cx, y + 11), 9, RunPalette.F6)
	_glyph(str(_info.get("act_name", "")), Vector2(cx, y + 24), 13, RunPalette.N8)


func _plaque(text: String, centre: Vector2) -> void:
	var fs: int = 9
	var tw: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(roundf(centre.x - tw * 0.5 - 6.0), roundf(centre.y - 8.0), roundf(tw + 12.0), 12.0)
	_marks.draw_rect(r.grow(1), RunPalette.N1)
	_marks.draw_rect(r, RunPalette.W2)
	_marks.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), RunPalette.W3)
	_marks.draw_string(_font, Vector2(roundf(centre.x - tw * 0.5), r.position.y + 9.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, RunPalette.W6)


func _glyph(t: String, centre: Vector2, font_size: int, col: Color, outline: bool = true) -> void:
	var w: float = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := Vector2(roundf(centre.x - w * 0.5), roundf(centre.y))
	if outline:
		_marks.draw_string_outline(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(RunPalette.N1, 0.9))
	_marks.draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


## Roman numeral for acts 1 to 5 (results screen and the HUD strip use it too).
static func _roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V"][clampi(n, 0, 5)]


## Procedural stand-in for the Newcomer when no sprite art is present:
## Steel tunic, Honey scarf, Straw rim light, Ink outline (art bible 5.2).
class _HeroFigure:
	extends Node2D

	func _draw() -> void:
		var P := RunPalette
		draw_rect(Rect2(-4, -3, 3, 3), P.N1)
		draw_rect(Rect2(1, -3, 3, 3), P.N1)
		draw_rect(Rect2(-5, -16, 10, 14), P.N1)
		draw_rect(Rect2(-4, -15, 8, 12), P.C3)
		draw_rect(Rect2(-4, -15, 1, 12), P.W6)
		draw_rect(Rect2(-5, -17, 10, 3), P.W5)
		draw_rect(Rect2(-4, -24, 8, 8), P.N1)
		draw_rect(Rect2(-3, -23, 6, 6), P.W4)
		draw_rect(Rect2(-3, -23, 6, 2), P.W2)
		draw_rect(Rect2(1, -20, 1, 1), P.N1)

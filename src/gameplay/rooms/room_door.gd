class_name RoomDoor
extends Node2D
## A barred door opening in a side wall (rooms-and-floors.md "Doors"). The
## bars are an iron portcullis that slides into the wall; while closed a
## world_solid body blocks the opening. An exit door also carries a trigger
## (interactable layer) that reports the player walking through once open,
## and a bobbing arrow that points the way.
##
## Tap to leave (owner playtest 2026-12-06): once open, a tap or a click on
## the exit (the opening and its arrow, grown to the 44 CSS px finger
## minimum) walks the player out through it with their own motor, using
## [WalkToTarget]; any movement input of the player's own cancels. If the
## walk is blocked (a ledge the hop cannot clear) the exit is taken anyway:
## the room is clear and the player asked to leave.

## The player walked through the open exit.
signal player_exited

const BAR_GAP: int = 5
const BAR_W: int = 3

var is_exit: bool = false
var is_open: bool = true

var _rect: Rect2
var _bars: Node2D
var _block: StaticBody2D
var _block_shape: CollisionShape2D
var _trigger: Area2D
var _arrow: Polygon2D
var _glow: Polygon2D
var _time: float = 0.0
var _side: int = 1
var _walk: WalkToTarget = null
var _walk_frame: PlayerInputFrame = null
var _walker: Node2D = null


## Builds the door over [param cells] (the opening, all in one wall column).
## [param exit]: exit door; [param side]: -1 on the left wall, 1 on the right.
func setup(cells: Array[Vector2i], exit: bool, side: int) -> void:
	is_exit = exit
	_side = side
	var top: int = cells[0].y
	var bottom: int = cells[0].y
	for c: Vector2i in cells:
		top = mini(top, c.y)
		bottom = maxi(bottom, c.y)
	var x: float = float(cells[0].x * RoomLayout.TILE_PX)
	_rect = Rect2(x, top * RoomLayout.TILE_PX, RoomLayout.TILE_PX, (bottom - top + 1) * RoomLayout.TILE_PX)
	_glow = Polygon2D.new()
	_glow.polygon = PackedVector2Array([_rect.position, Vector2(_rect.end.x, _rect.position.y), _rect.end, Vector2(_rect.position.x, _rect.end.y)])
	_glow.color = Color(RoomPalette.ramp("H", 5), 0.0)
	add_child(_glow)
	_bars = Node2D.new()
	_bars.position = _rect.position
	add_child(_bars)
	var h: float = _rect.size.y
	var crossbar := Polygon2D.new()
	crossbar.polygon = PackedVector2Array([Vector2(0, 6), Vector2(16, 6), Vector2(16, 9), Vector2(0, 9)])
	crossbar.color = RoomPalette.ASH
	_bars.add_child(crossbar)
	var lower := crossbar.duplicate() as Polygon2D
	lower.position.y = h - 18
	_bars.add_child(lower)
	for i: int in 3:
		var bx: float = 1.0 + i * BAR_GAP
		var bar := Polygon2D.new()
		bar.polygon = PackedVector2Array([Vector2(bx, 0), Vector2(bx + BAR_W, 0), Vector2(bx + BAR_W, h - 2), Vector2(bx + 1, h), Vector2(bx, h - 2)])
		bar.color = RoomPalette.PEWTER
		_bars.add_child(bar)
		var shade := Polygon2D.new()
		shade.polygon = PackedVector2Array([Vector2(bx + BAR_W - 1, 0), Vector2(bx + BAR_W, 0), Vector2(bx + BAR_W, h - 2), Vector2(bx + BAR_W - 1, h - 2)])
		shade.color = RoomPalette.UMBRA
		_bars.add_child(shade)
	_block = StaticBody2D.new()
	_block.collision_layer = PhysicsLayers.WORLD_SOLID
	_block.collision_mask = 0
	_block_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = _rect.size
	_block_shape.shape = box
	_block_shape.position = _rect.get_center()
	_block.add_child(_block_shape)
	add_child(_block)
	if exit:
		_trigger = Area2D.new()
		_trigger.collision_layer = PhysicsLayers.INTERACTABLE
		_trigger.collision_mask = PhysicsLayers.PLAYER_BODY
		var ts := CollisionShape2D.new()
		var tb := RectangleShape2D.new()
		tb.size = Vector2(8, _rect.size.y)
		ts.shape = tb
		ts.position = _rect.get_center() + Vector2(4 * side, 0)
		_trigger.add_child(ts)
		_trigger.body_entered.connect(_on_body_entered)
		add_child(_trigger)
		_arrow = Polygon2D.new()
		_arrow.polygon = PackedVector2Array([Vector2(0, -6), Vector2(8, 0), Vector2(0, 6), Vector2(0, 2), Vector2(-6, 2), Vector2(-6, -2), Vector2(0, -2)])
		_arrow.color = RoomPalette.SPARK
		_arrow.scale = Vector2(side, 1)
		_arrow.position = _rect.get_center() + Vector2(-28 * side, -8)
		_arrow.visible = false
		add_child(_arrow)
	set_open(true, false)


## Opens or closes the door; [param animated] slides the bars.
func set_open(open: bool, animated: bool = true, duration_s: float = 0.4) -> void:
	is_open = open
	_block_shape.set_deferred("disabled", open)
	var target_y: float = _rect.position.y - (_rect.size.y if open else 0.0)
	if animated:
		var tw: Tween = create_tween()
		tw.tween_property(_bars, "position:y", target_y, duration_s).set_trans(Tween.TRANS_BOUNCE if not open else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_bars.position.y = target_y
	_bars.visible = true
	if _arrow != null:
		_arrow.visible = open and is_exit
	if is_exit:
		var gt: Tween = create_tween()
		gt.tween_property(_glow, "color:a", 0.35 if open else 0.0, duration_s)


## Pixel centre of the opening.
func centre() -> Vector2:
	return _rect.get_center()


func _process(delta: float) -> void:
	if _arrow != null and _arrow.visible:
		_time += delta
		_arrow.position.x = _rect.get_center().x - 28 * _side + sin(_time * 6.0) * 4.0 * _side


func _on_body_entered(body: Node2D) -> void:
	if is_open and is_exit and body.is_in_group(&"player"):
		_end_walk()
		player_exited.emit()


# ---------------------------------------------------------------- tap to leave

func _unhandled_input(event: InputEvent) -> void:
	if not (is_exit and is_open) or not TapTargeting.is_tap_press(event):
		return
	var local: InputEvent = make_input_local(event)
	var p: Variant = local.get(&"position")
	if p is Vector2 and tap_rect().has_point(p as Vector2):
		get_viewport().set_input_as_handled()
		use_tapped()


## The open exit's tap target in this node's px: the opening and the arrow
## beside it, padded and grown to the finger minimum on this screen.
func tap_rect() -> Rect2:
	var r: Rect2 = _rect
	if _arrow != null:
		r = r.merge(Rect2(_arrow.position - Vector2(10, 10), Vector2(20, 20)))
	var zoom: float = maxf(get_viewport().get_canvas_transform().get_scale().x, 0.01) if is_inside_tree() else 1.0
	var min_px: float = TapTargeting.min_target_px(TapTargeting.MIN_TARGET_CSS, TapTargeting.live_css_scale()) / zoom
	return TapTargeting.ensure_min(r.grow(4.0), min_px)


## The exit was tapped: walk the player out through it.
func use_tapped() -> void:
	if not (is_exit and is_open):
		return
	_glow.color.a = 0.8
	create_tween().tween_property(_glow, "color:a", 0.35, 0.25)
	AudioDirector.play_sfx(&"ui_tick")
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null
	if player == null:
		return
	if not (&"scripted_input" in player):
		player_exited.emit()
		return
	if _walk == null:
		_walk = WalkToTarget.new()
		_walk_frame = PlayerInputFrame.new()
	# Aim past the trigger so the walk never stops short of it.
	var goal_x: float = to_global(_rect.get_center() + Vector2(12.0 * float(_side), 0.0)).x
	_walk.start("exit", goal_x, player.global_position.x, 2.0)
	_walker = player
	_walk_frame.clear()
	player.set(&"scripted_input", _walk_frame)
	set_physics_process(true)


## True while a tapped exit is walking the player out.
func is_walking_out() -> bool:
	return _walk != null and _walk.is_walking()


func _physics_process(delta: float) -> void:
	if _walk == null or not _walk.is_walking():
		set_physics_process(false)
		return
	if not is_instance_valid(_walker):
		_end_walk()
		return
	var manual: bool = absf(Input.get_axis(&"move_left", &"move_right")) > 0.0 \
		or Input.is_action_pressed(&"jump") or Input.is_action_pressed(&"move_down")
	var intent: Dictionary = _walk.step(_walker.global_position.x, delta, manual)
	match _walk.state:
		WalkToTarget.State.WALKING:
			_walk_frame.move_x = float(intent["move_x"])
			_walk_frame.jump_held = bool(intent["jump_held"])
			_walk_frame.jump_pressed = _walk_frame.jump_pressed or bool(intent["jump"])
		WalkToTarget.State.ARRIVED, WalkToTarget.State.FAILED:
			_end_walk()
			if is_open:
				player_exited.emit()
		_:
			_end_walk()


func _end_walk() -> void:
	set_physics_process(false)
	if _walk_frame != null:
		_walk_frame.clear()
	if is_instance_valid(_walker) and _walker.get(&"scripted_input") == _walk_frame:
		_walker.set(&"scripted_input", null)
	_walker = null
	if _walk != null:
		_walk.reset()

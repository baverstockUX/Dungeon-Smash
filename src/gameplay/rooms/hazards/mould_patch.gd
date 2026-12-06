class_name MouldPatch
extends RoomHazard
## Poison mould patch (rooms-and-floors.md "Hazards"): glows and drips at all
## times. Contact calls a Wits save (negate) at most once per recheck_s; a
## failed save poisons for poison_s at tick_damage x DMG_mult per tick_s, and a
## new failure refreshes the duration (never stacks). Enemies are poisoned
## unsaved. With the [code]ember[/code] variant (The Ember Wedding) the patch
## is burning floor: Finesse save for half, damage every tick while inside.

var _area: Area2D
## Hurtbox instance id -> {"hb": Hurtbox, "left": float, "tick": float}
var _poisoned: Dictionary = {}
## Hurtbox instance id -> seconds until the next save may be rolled.
var _recheck: Dictionary = {}
var _glow: Polygon2D
var _time: float = 0.0
var _ember: bool = false


func _build() -> void:
	_ember = rules.hazard_id == "ember"
	var o: Vector2 = run_origin_px()
	var w: float = run_width_px()
	var dark: Color = RoomPalette.WINE if _ember else RoomPalette.MOSS_DARK
	var mid: Color = RoomPalette.FLAME if _ember else RoomPalette.MOSS
	var hot: Color = RoomPalette.SPARK if _ember else RoomPalette.LICHEN
	# Lumpy patch along the floor lip: a stable bumpy outline.
	var pts := PackedVector2Array([Vector2(0, 16)])
	var steps: int = int(w / 4.0)
	for i: int in steps + 1:
		var bump: float = 2.0 + float(RoomPalette.hash3(cells[0].x, i, 17) % 4)
		pts.append(Vector2(i * 4.0, 16.0 - bump))
	pts.append(Vector2(w, 16))
	var base := Polygon2D.new()
	base.polygon = pts
	base.color = dark
	base.position = o
	add_child(base)
	_glow = Polygon2D.new()
	_glow.polygon = pts
	_glow.color = mid
	_glow.position = o + Vector2(0, 1)
	_glow.scale = Vector2(1.0, 0.7)
	add_child(_glow)
	for i: int in int(w / 8.0):
		var spot := Polygon2D.new()
		var x: float = 3.0 + i * 8.0 + float(RoomPalette.hash3(i, cells[0].y, 5) % 3)
		spot.polygon = PackedVector2Array([Vector2(x, 13), Vector2(x + 2, 13), Vector2(x + 2, 15), Vector2(x, 15)])
		spot.color = hot
		spot.position = o
		add_child(spot)
	var motes := CPUParticles2D.new()
	motes.position = o + Vector2(w * 0.5, 12)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(w * 0.5, 2)
	motes.amount = maxi(3, int(w / 10.0))
	motes.lifetime = 1.4
	motes.direction = Vector2.UP
	motes.spread = 15.0
	motes.gravity = Vector2(0, -12 if _ember else -6)
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 12.0
	motes.color = hot
	add_child(motes)
	_area = make_area(Rect2(o + Vector2(1, 4), Vector2(w - 2, 12)))


func _physics_process(delta: float) -> void:
	_time += delta
	_glow.modulate.a = 0.75 + 0.25 * sin(_time * 3.0)
	for id: int in _recheck.keys():
		_recheck[id] = float(_recheck[id]) - delta
	for hb: Hurtbox in hurtboxes_in(_area):
		var id: int = hb.get_instance_id()
		if float(_recheck.get(id, 0.0)) > 0.0:
			continue
		_recheck[id] = rules.num("recheck_s", 1.0)
		_contact(hb)
	_tick_poison(delta)


func _contact(hb: Hurtbox) -> void:
	if _ember:
		strike(hb, "tick_damage")
		return
	if hb.team == &"player":
		if hb.invulnerable:
			return
		var result: RollResult = ctx.d20.roll_save(rules.save_stat(), ctx.stat(rules.save_stat()), rules.save_dc()) if ctx.d20 != null else null
		var saved: bool = result != null and result.success
		if result != null:
			_show_save(hb, result, 0 if saved else rules.base_damage("tick_damage"))
			if ctx.on_roll.is_valid():
				ctx.on_roll.call(result)
			save_rolled.emit(result, 0 if saved else rules.base_damage("tick_damage"))
		if saved:
			return
	var id: int = hb.get_instance_id()
	var entry: Dictionary = _poisoned.get(id, {"hb": hb, "tick": rules.num("tick_s", 1.0)})
	entry["left"] = rules.num("poison_s", 3.0)
	_poisoned[id] = entry


func _tick_poison(delta: float) -> void:
	for id: int in _poisoned.keys():
		var e: Dictionary = _poisoned[id]
		# Check before typing: assigning a freed object to a typed variable errors.
		if not is_instance_valid(e["hb"]):
			_poisoned.erase(id)
			continue
		var hb: Hurtbox = e["hb"]
		e["left"] = float(e["left"]) - delta
		e["tick"] = float(e["tick"]) - delta
		if float(e["tick"]) <= 0.0:
			e["tick"] = rules.num("tick_s", 1.0)
			_deliver(hb, rules.base_damage("tick_damage"), Vector2.ZERO)
		if float(e["left"]) <= 0.0:
			_poisoned.erase(id)

class_name BarrelRack
extends RoomHazard
## Falling barrel on a ceiling rack (rooms-and-floors.md "Hazards"). Anyone
## entering the zone below, or any attack landing on the rack, starts a 0.6 s
## tell (creak, dust, a growing floor shadow); then the cask drops and bursts
## on the floor: 18 x DMG_mult to the player (Finesse save for half), 30 to
## enemies. Single use. Numbers from balance.rooms.hazards.barrel_rack.
##
## States: ARMED --trigger--> CREAKING --warning_s--> FALLING --floor--> SPENT

enum Phase { ARMED, CREAKING, FALLING, SPENT }

var phase: Phase = Phase.ARMED

var _t: float = 0.0
var _zone: Area2D
var _impact: Area2D
var _cask: Sprite2D
var _shadow: Polygon2D
var _floor_y: float = 0.0
var _rest: Vector2


func _build() -> void:
	var o: Vector2 = run_origin_px()
	var w: float = maxf(run_width_px(), rules.num("trigger_width_tiles", 2.0) * RoomLayout.TILE_PX)
	_floor_y = _find_floor_y()
	# Bracket: two iron hangers and a cradle under the ceiling.
	var bracket := Polygon2D.new()
	bracket.polygon = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, 3), Vector2(w - 2, 3), Vector2(w - 2, 13),
		Vector2(w - 4, 13), Vector2(w - 4, 3), Vector2(4, 3), Vector2(4, 13), Vector2(2, 13), Vector2(2, 3), Vector2(0, 3)])
	bracket.color = RoomPalette.DUSK
	bracket.position = o
	add_child(bracket)
	# Chains from the vault ceiling down to the cradle.
	for cx: float in [3.0, w - 3.0]:
		var chain := Line2D.new()
		chain.width = 1.0
		chain.default_color = RoomPalette.ASH
		chain.points = PackedVector2Array([Vector2(o.x + cx, 0.0), Vector2(o.x + cx, o.y)])
		add_child(chain)
	_cask = Sprite2D.new()
	_cask.texture = ctx.tiles.region(RoomTileset.DECOR["cask"])
	_rest = o + Vector2(w * 0.5, 8)
	_cask.position = _rest
	add_child(_cask)
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i: int in 12:
		var a: float = TAU * i / 12.0
		pts.append(Vector2(cos(a) * w * 0.5, sin(a) * 2.0))
	_shadow.polygon = pts
	_shadow.color = Color(RoomPalette.INK, 0.0)
	_shadow.position = Vector2(_rest.x, _floor_y - 1)
	add_child(_shadow)
	_zone = make_area(Rect2(Vector2(o.x, o.y + 16), Vector2(w, _floor_y - o.y - 16)))
	_impact = make_area(Rect2(Vector2(o.x - 4, _floor_y - 40), Vector2(w + 8, 40)))
	# Attacks on the rack trigger it: a neutral hurtbox the player's hitbox can hit.
	var hb := Hurtbox.new()
	hb.team = &"neutral"
	hb.collision_layer = PhysicsLayers.ENEMY_HURTBOX
	hb.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(w, 16)
	shape.shape = box
	shape.position = _rest
	hb.add_child(shape)
	add_child(hb)
	hb.hurt.connect(func(_info: HitInfo) -> void: trigger())


## Starts the tell (no effect once triggered).
func trigger() -> void:
	if phase != Phase.ARMED:
		return
	phase = Phase.CREAKING
	_t = rules.num("warning_s", 0.6)
	if ctx.on_sfx.is_valid():
		ctx.on_sfx.call(&"hazard_barrel_creak")
	var tw: Tween = _shadow.create_tween()
	_shadow.scale = Vector2(0.3, 1.0)
	tw.tween_property(_shadow, "scale", Vector2.ONE, _t)
	tw.parallel().tween_property(_shadow, "color:a", 0.65, _t)
	_dust()


func _physics_process(delta: float) -> void:
	match phase:
		Phase.ARMED:
			if not hurtboxes_in(_zone).is_empty():
				trigger()
		Phase.CREAKING:
			_t -= delta
			var wobble: float = sin(_t * 60.0) * 0.12
			_cask.rotation = wobble
			if _t <= 0.0:
				phase = Phase.FALLING
				_cask.rotation = 0.0
		Phase.FALLING:
			_cask.position.y += rules.num("fall_speed", 720.0) * delta
			_cask.rotation += delta * 6.0
			if _cask.position.y >= _floor_y - 8:
				_burst()


func _burst() -> void:
	phase = Phase.SPENT
	for hb: Hurtbox in hurtboxes_in(_impact):
		strike(hb, "damage", Vector2(0, -200))
	if ctx.on_shake.is_valid():
		ctx.on_shake.call(4.0, 0.2)
	if ctx.on_sfx.is_valid():
		ctx.on_sfx.call(&"hazard_barrel_burst")
	var staves := CPUParticles2D.new()
	staves.position = Vector2(_cask.position.x, _floor_y - 6)
	staves.amount = 14
	staves.one_shot = true
	staves.explosiveness = 1.0
	staves.lifetime = 0.7
	staves.direction = Vector2.UP
	staves.spread = 70.0
	staves.initial_velocity_min = 90.0
	staves.initial_velocity_max = 190.0
	staves.gravity = Vector2(0, 600)
	staves.scale_amount_min = 2.0
	staves.scale_amount_max = 2.0
	staves.color = RoomPalette.OAK
	add_child(staves)
	staves.emitting = true
	_cask.visible = false
	var tw: Tween = _shadow.create_tween()
	tw.tween_property(_shadow, "color:a", 0.0, 0.3)


func _dust() -> void:
	var dust := CPUParticles2D.new()
	dust.position = _rest + Vector2(0, -6)
	dust.amount = 8
	dust.lifetime = 0.8
	dust.one_shot = true
	dust.explosiveness = 0.6
	dust.direction = Vector2.DOWN
	dust.spread = 30.0
	dust.initial_velocity_min = 10.0
	dust.initial_velocity_max = 30.0
	dust.gravity = Vector2(0, 40)
	dust.color = RoomPalette.PEWTER
	add_child(dust)
	dust.emitting = true


func _find_floor_y() -> float:
	var c: Vector2i = cells[0]
	var layout: RoomLayout = ctx.layout
	for y: int in range(c.y + 1, layout.height):
		var k: StringName = layout.tile_at(Vector2i(c.x, y))
		if k == RoomLayout.TILE_SOLID or k == RoomLayout.TILE_ONEWAY:
			return float(y * RoomLayout.TILE_PX)
	return float(layout.height * RoomLayout.TILE_PX)

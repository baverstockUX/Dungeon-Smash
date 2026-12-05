class_name SpikeTrap
extends RoomHazard
## Spike trap, timer mode (rooms-and-floors.md "Hazards"): dormant, then a
## warning (tiles rattle, tips show), then extended. Each extension hits every
## hurtbox in it once: 12 x DMG_mult with a Wits save for half; enemies take it
## unsaved. Numbers from balance.rooms.hazards.spikes.
##
## States: DORMANT --dormant_s--> WARNING --warning_s--> EXTENDED --extended_s--> DORMANT

enum Phase { DORMANT, WARNING, EXTENDED }

## Seconds added to the first dormant period so neighbouring traps alternate.
var phase_offset: float = 0.0
var phase: Phase = Phase.DORMANT

var _t: float = 0.0
var _area: Area2D
var _spikes: Array[Sprite2D] = []
var _hit: Dictionary = {}
const _HIDDEN_PX: float = 16.0
const _TIPS_PX: float = 11.0


func _build() -> void:
	var o: Vector2 = run_origin_px()
	for i: int in cells.size():
		var s := Sprite2D.new()
		s.texture = ctx.tiles.region(RoomTileset.SPIKES)
		s.centered = false
		s.position = o + Vector2(i * RoomLayout.TILE_PX, _HIDDEN_PX)
		s.z_index = -1
		add_child(s)
		_spikes.append(s)
	# The plate: a thin dark line on the floor lip that marks the trap at all times.
	var plate := Polygon2D.new()
	var w: float = run_width_px()
	plate.polygon = PackedVector2Array([Vector2(1, 15), Vector2(w - 1, 15), Vector2(w - 1, 17), Vector2(1, 17)])
	plate.color = RoomPalette.EMBER_RED.darkened(0.35)
	plate.position = o
	add_child(plate)
	_area = make_area(Rect2(o + Vector2(2, 4), Vector2(w - 4, 12)))
	_t = rules.num("dormant_s", 2.0) + phase_offset


func _physics_process(delta: float) -> void:
	_t -= delta
	match phase:
		Phase.DORMANT:
			if _t <= 0.0:
				_enter(Phase.WARNING, rules.num("warning_s", 0.5))
				if ctx.on_sfx.is_valid():
					ctx.on_sfx.call(&"hazard_spike_rattle")
		Phase.WARNING:
			for s: Sprite2D in _spikes:
				var jitter: float = float(ctx.cosmetic.randi_range(-1, 1)) if ctx.cosmetic != null else 0.0
				s.position.y = cells[0].y * RoomLayout.TILE_PX + _TIPS_PX + jitter
			if _t <= 0.0:
				_enter(Phase.EXTENDED, rules.num("extended_s", 0.8))
				_hit.clear()
				for s: Sprite2D in _spikes:
					var tw: Tween = s.create_tween()
					tw.tween_property(s, "position:y", float(cells[0].y * RoomLayout.TILE_PX), 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				if ctx.on_sfx.is_valid():
					ctx.on_sfx.call(&"hazard_spike_extend")
		Phase.EXTENDED:
			for hb: Hurtbox in hurtboxes_in(_area):
				if not _hit.has(hb.get_instance_id()):
					_hit[hb.get_instance_id()] = true
					strike(hb, "damage", Vector2(0, -rules.num("knockback_up", 400.0)))
			if _t <= 0.0:
				_enter(Phase.DORMANT, rules.num("dormant_s", 2.0))
				for s: Sprite2D in _spikes:
					var tw: Tween = s.create_tween()
					tw.tween_property(s, "position:y", cells[0].y * RoomLayout.TILE_PX + _HIDDEN_PX, 0.25).set_ease(Tween.EASE_IN)


func _enter(p: Phase, seconds: float) -> void:
	phase = p
	_t = seconds

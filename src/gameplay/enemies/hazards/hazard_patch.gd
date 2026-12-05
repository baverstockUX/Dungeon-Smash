class_name HazardPatch
extends Node2D
## A floor patch left by an enemy: poison mould (Mould Caster, 6 s) and fire
## (Cinder Guest death, Ember Wedding kegs and cards). Feet inside the patch
## call a save on entry (fire: Finesse D 12, half; mould: Wits D 8, negate the
## poison), re-checked at most once per [code]recheck_s[/code]; fire deals its
## damage every interval while inside, mould applies refreshing poison
## (rooms-and-floors.md Hazards). Outlives its owner.

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var ctx: EnemyContext = null
var tune: EnemyTuning = null
var kind: StringName = &"fire"
var half_width: float = 48.0
var duration: float = 2.0
var damage: int = 4
var interval: float = 0.5
var save_stat: StringName = &"finesse"
var save_dc: int = 12
var on_save: StringName = &"half"
var success_damage: int = 2
var act: int = 1
var dmg_scale: float = 1.0
var target: Node2D = null
var target_hurtbox: Hurtbox = null
var _t: float = 0.0
var _tick_left: float = 0.0
var _check_left: float = 0.0
var _inside: bool = false
var _saved: bool = false


## A patch from [param owner_body] with data [param spec] centred on floor point [param at].
static func make(owner_body: EnemyBody, spec: Dictionary, at: Vector2) -> HazardPatch:
	var h := HazardPatch.new()
	h.ctx = owner_body.ctx
	h.tune = owner_body.tune
	h.global_position = at
	h.kind = StringName(String(spec.get("kind", "fire")))
	h.half_width = float(spec.get("half_width", 48))
	h.duration = float(spec.get("duration_s", 2.0))
	h.act = owner_body.def.act
	h.dmg_scale = EnemyScaling.dmg_mult(h.act, owner_body.tune.f("dmg_mult_step"))
	h.interval = float(spec.get("interval_s", 0.5))
	h.damage = roundi(float(spec.get("damage", 4)) * h.dmg_scale)
	var sv: Variant = spec.get("save", null)
	if sv is Dictionary:
		h.save_stat = StringName(String(sv.get("stat", "finesse")))
		h.save_dc = int(sv.get("dc", 12))
		h.on_save = StringName(String(sv.get("on_save", "half")))
		h.success_damage = roundi(float(sv.get("success_damage", 2)) * h.dmg_scale)
	if h.kind == &"mould":
		h.save_stat = &"wits"
		h.save_dc = owner_body.tune.i("mould_save_dc")
		h.on_save = &"negate"
	h.target = owner_body.target
	h.target_hurtbox = owner_body.target_hurtbox()
	return h


func _physics_process(delta: float) -> void:
	var d: float = ctx.clock.scaled(delta)
	if d <= 0.0:
		return
	_t += d
	if _t >= duration:
		queue_free()
		return
	_tick_left -= d
	_check_left -= d
	var was: bool = _inside
	_inside = _target_inside()
	if not _inside:
		queue_redraw()
		return
	var recheck: float = tune.f("mould_recheck_s")
	if not was or _check_left <= 0.0:
		_check_left = recheck
		if target_hurtbox != null and is_instance_valid(target_hurtbox) and not target_hurtbox.invulnerable:
			var dc: int = EnemyScaling.save_dc(save_dc, act, tune.i("save_dc_step"), tune.i("save_dc_max"))
			_saved = ctx.roll_save(save_stat, dc, 0, on_save, target.global_position + Vector2(0, -64), tune.f("save_popup_s")).success
			if kind == &"mould" and not _saved:
				PoisonTicker.apply(ctx, target, target_hurtbox, roundi(tune.f("mould_poison_dps") * dmg_scale), tune.f("mould_poison_s"), tune.f("poison_tick_s"))
	if kind == &"fire" and _tick_left <= 0.0:
		_tick_left = interval
		_burn()
	queue_redraw()


func _burn() -> void:
	if target_hurtbox == null or not is_instance_valid(target_hurtbox):
		return
	var info := HitInfo.new()
	info.team = &"enemy"
	info.damage = EnemyScaling.save_damage(damage, _saved, on_save, success_damage)
	info.element = &"fire"
	info.tags = [&"hazard", &"dot"]
	info.source = self
	if info.damage > 0:
		target_hurtbox.receive(info)


func _target_inside() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var f: Vector2 = target.global_position
	return absf(f.x - global_position.x) <= half_width and absf(f.y - global_position.y) <= 12.0


func _draw() -> void:
	var fade: float = clampf((duration - _t) / 0.4, 0.0, 1.0)
	var w: float = half_width
	if kind == &"mould":
		draw_rect(Rect2(-w, -4, w * 2.0, 4), Color(P.MOULD[2], 0.9 * fade))
		draw_rect(Rect2(-w, -5, w * 2.0, 1), Color(P.LICHEN, fade))
		for i: int in int(w / 8.0):
			var x: float = -w + 8.0 + float(i) * 16.0
			var h: float = 3.0 + absf(sin(_t * 3.0 + float(i))) * 4.0
			draw_circle(Vector2(x, -4.0 - h), 2.0, Color(P.MOULD[4], fade))
			draw_rect(Rect2(x - 1.0, -4.0 - h, 2, h), Color(P.MOULD[3], fade))
			if i % 3 == 0:
				draw_circle(Vector2(x + 4.0, -10.0 - fmod(_t * 12.0 + float(i) * 5.0, 18.0)), 1.0, Color(P.LICHEN, fade * 0.8))
	else:
		draw_rect(Rect2(-w, -3, w * 2.0, 3), Color(P.EMBER_RED, 0.9 * fade))
		for i: int in int(w / 6.0):
			var x: float = -w + 6.0 + float(i) * 12.0
			var h: float = 6.0 + absf(sin(_t * 9.0 + float(i) * 1.7)) * 8.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, 0), Vector2(x, -h), Vector2(x + 4, 0)]), Color(P.FLAME, fade))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 0), Vector2(x, -h * 0.55), Vector2(x + 2, 0)]), Color(P.SPARK, fade))

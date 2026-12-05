class_name PoisonTicker
extends Node2D
## Poison on the player (Mould patches, Plague Cough): [member dps] damage
## once per tick for [member left] seconds, refreshed (never stacked) by a new
## application. Delivered through the player's [Hurtbox] tagged dot.

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

var ctx: EnemyContext = null
var target: Node2D = null
var hurtbox: Hurtbox = null
var dps: int = 4
var left: float = 3.0
var tick_s: float = 1.0
var _next: float = 0.0
var _t: float = 0.0


## Applies or refreshes poison on [param p_target] in [param p_ctx].
static func apply(p_ctx: EnemyContext, p_target: Node2D, hb: Hurtbox, p_dps: int, seconds: float, p_tick_s: float) -> void:
	if p_target == null or hb == null:
		return
	var key: int = p_target.get_instance_id()
	var cur: Variant = p_ctx.poisons.get(key, null)
	if cur is PoisonTicker and is_instance_valid(cur):
		var pt := cur as PoisonTicker
		pt.left = maxf(pt.left, seconds)
		pt.dps = maxi(pt.dps, p_dps)
		return
	var p := PoisonTicker.new()
	p.ctx = p_ctx
	p.target = p_target
	p.hurtbox = hb
	p.dps = p_dps
	p.left = seconds
	p.tick_s = p_tick_s
	p._next = p_tick_s
	p_ctx.poisons[key] = p
	if p_ctx.spawn_parent != null and is_instance_valid(p_ctx.spawn_parent):
		p_ctx.spawn_parent.add_child(p)


func _exit_tree() -> void:
	if target != null and is_instance_valid(target):
		ctx.poisons.erase(target.get_instance_id())


func _physics_process(delta: float) -> void:
	var d: float = ctx.clock.scaled(delta)
	if target == null or not is_instance_valid(target):
		queue_free()
		return
	global_position = target.global_position
	if d <= 0.0:
		return
	_t += d
	left -= d
	_next -= d
	if _next <= 0.0:
		_next = tick_s
		if is_instance_valid(hurtbox):
			var info := HitInfo.new()
			info.team = &"enemy"
			info.damage = dps
			info.element = &"poison"
			info.tags = [&"dot", &"poison"]
			info.source = self
			hurtbox.receive(info)
	if left <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i: int in 3:
		var ph: float = fmod(_t * 1.2 + float(i) / 3.0, 1.0)
		draw_circle(Vector2(-8.0 + float(i) * 8.0, -52.0 - ph * 16.0), 2.0 * (1.0 - ph) + 1.0, Color(P.LICHEN, 1.0 - ph))

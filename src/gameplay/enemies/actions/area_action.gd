class_name AreaAction
extends EnemyAction
## Arena and ground area attacks, most of them save specials (enemies.md):
## ground_aoe (Mould spores, Echo: a ring fixed where the target stood),
## ring (Hollow Note: expanding edge), lanes (Lockdown), bands (Banked Fire),
## segments (Roulette Floor), half_arena (Plague Cough), zone_safe (Final
## Verse: all but the lit alcoves), flood (Undertow), cone (Lure Song,
## Collect), wager (Last Wager), summon and blink. Save markers share one
## style: a pulsing outline tinted by the save stat (enemies.md Visual).

var _centre: Vector2 = Vector2.ZERO
var _left_half: bool = false
var _struck: bool = false
var _ring_r: float = 0.0
var _tick_left: float = 0.0
var _rise: float = 0.0


func _on_tell() -> void:
	global_position = Vector2.ZERO
	var sb: StandardBrain = body.brain
	_centre = sb.aim_point
	match attack.kind:
		&"ground_aoe":
			_centre = Vector2(sb.aim_point.x, _floor_at(sb.aim_point))
		&"half_arena":
			_left_half = body.facing < 0
		&"wager":
			_centre = Vector2(ctx.arena.get_center().x, ctx.arena.end.y)
		&"ring":
			_centre = body.global_position + Vector2(0, -body.def.body_size.y * 0.4)


func _floor_at(p: Vector2) -> float:
	return minf(p.y, ctx.arena.end.y)


func _rim() -> Color:
	return P.stat_color(attack.save_stat) if attack.is_save() else P.TELL


func _on_release() -> void:
	if not _body_ok():
		return
	var feet: Vector2 = body.target_feet()
	var a: Rect2 = ctx.arena
	var sb: StandardBrain = body.brain
	var safe_h: float = attack.pf("safe_height_px", body.tune.f("airborne_safe_px"))
	match attack.kind:
		&"ground_aoe":
			if feet.distance_to(_centre) <= attack.pf("radius", 80.0):
				_strike()
			var patch: Variant = attack.params.get("patch", null)
			if patch is Dictionary:
				body.spawn_world(HazardPatch.make(body, patch, _centre))
			body.spawn_world(EnemyFx.puff(_centre + Vector2(0, -10), P.LICHEN if attack.is_save() else P.TELL))
		&"lanes":
			if AreaShapes.in_lit_slice(feet, a, attack.pi("lanes", 5), sb.pattern, safe_h):
				_strike()
			body.shake(4.0, 0.3)
		&"segments":
			if AreaShapes.in_lit_slice(feet, a, attack.pi("segments", 8), sb.pattern, body.tune.f("airborne_safe_px")):
				_strike()
			body.shake(5.0, 0.35)
		&"bands":
			if a.end.y - feet.y <= safe_h and AreaShapes.in_any_band(feet.x, sb.band_centres, attack.pf("band_half_width", 64.0)):
				_strike()
			body.shake(4.0, 0.3)
		&"half_arena":
			var inside: bool = feet.x < a.get_center().x if _left_half else feet.x >= a.get_center().x
			if inside:
				_strike()
				if not body.last_save_success and attack.params.has("poison_dps"):
					PoisonTicker.apply(ctx, body.target, body.target_hurtbox(), roundi(attack.pf("poison_dps") * body.def.dmg_scale), attack.pf("poison_s", 3.0), body.tune.f("poison_tick_s"))
		&"zone_safe":
			if not _in_alcove(feet.x):
				_strike()
			body.shake(5.0, 0.4)
		&"cone":
			_cone()
		&"wager":
			_wager(feet)
		&"summon":
			body.summon(String(attack.params.get("enemy", "")), attack.pi("count", 1))
			body.ctx.play_cue(&"summon")
		&"flood":
			_tick_left = 0.0
		&"ring":
			_ring_r = 0.0


func _strike(dmg: int = -1) -> void:
	if not _struck:
		_struck = body.strike(attack, dmg, Vector2.ZERO, [&"area"]) >= 0


func _in_alcove(x: float) -> bool:
	var a: Rect2 = ctx.arena
	var hw: float = attack.pf("alcove_half_width", 48.0)
	for f: Variant in attack.params.get("alcoves", []):
		if absf(x - (a.position.x + a.size.x * float(f))) <= hw:
			return true
	return false


func _cone() -> void:
	var origin: Vector2 = body.global_position + Vector2(0, -body.def.body_size.y * 0.6)
	var feet: Vector2 = body.target_feet() + Vector2(0, -24)
	if not AreaShapes.in_cone(feet, origin, body.facing, attack.pf("length", 400.0), attack.pf("half_angle_deg", 24.0)):
		return
	var q := PhysicsRayQueryParameters2D.create(origin, feet, PhysicsLayers.WORLD_SOLID)
	if not body.get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return
	var hb: Hurtbox = body.target_hurtbox()
	if hb == null or hb.invulnerable:
		return
	var r: RollResult = body.roll_save(attack.save_stat, attack.save_dc, 0, attack.on_save)
	match String(attack.params.get("effect", "")):
		"pull":
			if not r.success:
				var dir: float = signf(origin.x - feet.x)
				var pull: float = attack.pf("pull_px", 120.0) / maxf(0.1, attack.pf("pull_s", 1.0))
				hb.receive(body.make_hit(0, Vector2(dir * pull, 0.0), [&"pull", &"no_damage"]))
		"collect":
			if r.success:
				body.brain.daze(attack.pf("daze_s", 1.5))
			elif ctx.gold_taker.is_valid():
				var taken: int = int(ctx.gold_taker.call(attack.pf("gold_pct", 0.15), attack.pi("gold_min", 10)))
				body.collected_gold += taken
				if taken > 0:
					body.spawn_world(EnemyFx.spark(feet, P.GOLD, 10.0))
					ctx.play_cue(&"gold_taken")


func _wager(feet: Vector2) -> void:
	var hb: Hurtbox = body.target_hurtbox()
	if hb == null:
		return
	var croupier := body.brain as CroupierBrain
	if feet.distance_to(_centre) <= attack.pf("fold_radius", 56.0):
		body.health.heal(roundi(float(body.health.max_hp) * attack.pf("fold_heal_pct", 0.03)))
		body.spawn_world(EnemyFx.puff(body.global_position + Vector2(0, -100), P.LICHEN))
		ctx.play_cue(&"wager_fold")
		return
	if hb.invulnerable:
		return
	var r: RollResult = body.roll_save(attack.save_stat, attack.save_dc, attack.pi("fixed_dc", 16), &"special")
	if ctx.wager_resolver.is_valid():
		var final_r: Variant = ctx.wager_resolver.call(r)
		if final_r is RollResult:
			r = final_r
	if r.success:
		if croupier != null:
			croupier.lose_wager(attack.pf("stagger_s", 3.0))
		ctx.play_cue(&"wager_won")
	else:
		hb.receive(body.make_hit(attack.damage, Vector2.ZERO, [&"wager"]))


func _lingers() -> bool:
	return attack.kind == &"flood" or attack.kind == &"ring"


func _tick(d: float) -> void:
	if not released or not _body_ok():
		if released and attack.kind != &"flood":
			done()
		return
	match attack.kind:
		&"ring":
			var max_r: float = attack.pf("radius", 192.0)
			_ring_r = max_r * clampf(live_t / maxf(0.05, attack.active_s), 0.0, 1.0)
			var c: Vector2 = body.target_feet() + Vector2(0, -24)
			if absf(c.distance_to(_centre) - _ring_r) <= attack.pf("band_px", 20.0):
				_strike()
			if live_t >= attack.active_s:
				done()
		&"flood":
			_rise = clampf(live_t / 0.4, 0.0, 1.0) * clampf((attack.active_s - live_t) / 0.4, 0.0, 1.0)
			_tick_left -= d
			var feet: Vector2 = body.target_feet()
			if _tick_left <= 0.0 and ctx.arena.end.y - feet.y <= attack.pf("depth_px", 32.0) * _rise:
				_tick_left = attack.pf("interval_s", 0.5)
				var hb: Hurtbox = body.target_hurtbox()
				if hb != null:
					hb.receive(body.make_hit(attack.damage, Vector2.ZERO, [&"hazard", &"dot"]))
			if live_t >= attack.active_s:
				done()


func _draw() -> void:
	var a: Rect2 = ctx.arena
	var k: float = tell_k()
	var pulse: float = 0.5 + 0.5 * sin(t * 18.0)
	var rim: Color = _rim()
	var sb: StandardBrain = body.brain if _body_ok() else null
	match attack.kind:
		&"ground_aoe":
			if not released:
				draw_ground_ring(_centre, attack.pf("radius", 80.0), P.LICHEN if attack.save_stat == &"wits" and body.enemy_id == "mould_caster" else rim)
		&"lanes":
			if sb == null:
				return
			var n: int = attack.pi("lanes", 5)
			for i: int in n:
				var r: Rect2 = AreaShapes.slice_rect(i, a, n)
				r = Rect2(r.position.x, a.end.y - 64.0, r.size.x, 64.0)
				if sb.pattern.has(i):
					if not released:
						draw_floor_zone(r.grow_individual(-2, 0, -2, 0), rim, 0.12 + 0.2 * k * pulse)
					else:
						_bars(r, live_t)
				elif not released:
					draw_rect(Rect2(r.position.x + 2.0, a.end.y - 2.0, r.size.x - 4.0, 2.0), Color(P.ASH, 0.6))
		&"segments":
			if sb == null:
				return
			var n: int = attack.pi("segments", 8)
			for i: int in n:
				var r: Rect2 = AreaShapes.slice_rect(i, a, n)
				r = Rect2(r.position.x, a.end.y - 24.0, r.size.x, 24.0)
				var red: bool = sb.pattern.has(i)
				if not released:
					draw_rect(r.grow(-1.0), Color(P.EMBER_RED if red else P.INK, (0.35 + 0.35 * k * pulse) if red else 0.5))
					draw_rect(Rect2(r.position.x, r.end.y - 3.0, r.size.x, 3.0), rim if red else P.VELVET[3])
				elif red:
					_eruption(r, live_t)
			if not released and sb.pattern_roll > 0:
				_big_d20(body.global_position + Vector2(0, -body.def.body_size.y - 40.0), sb.pattern_roll)
		&"bands":
			if sb == null:
				return
			var hw: float = attack.pf("band_half_width", 64.0)
			for c: float in sb.band_centres:
				var r := Rect2(c - hw, a.end.y - 72.0, hw * 2.0, 72.0)
				if not released:
					draw_floor_zone(r, rim, 0.12 + 0.25 * k * pulse)
				else:
					_eruption(r, live_t)
		&"half_arena":
			var half := Rect2(a.position.x if _left_half else a.get_center().x, a.position.y + a.size.y * 0.35, a.size.x * 0.5, a.size.y * 0.65)
			if not released:
				draw_rect(half, Color(P.LICHEN, 0.06 + 0.12 * k))
				draw_rect(half, Color(rim, 0.6 + 0.4 * pulse), false, 2.0)
			else:
				for i: int in 14:
					var x: float = half.position.x + fmod(float(i) * 97.0, half.size.x)
					var y: float = half.end.y - 30.0 - fmod(float(i) * 53.0 + live_t * 40.0, half.size.y * 0.8)
					draw_circle(Vector2(x, y), 18.0 + float(i % 3) * 6.0, Color(P.LICHEN, 0.35 * (1.0 - clampf(live_t / 0.8, 0.0, 1.0))))
		&"zone_safe":
			var hw: float = attack.pf("alcove_half_width", 48.0)
			if not released:
				for i: int in 16:
					var ang: float = TAU * float(i) / 16.0 + t * 1.5
					var c: Vector2 = a.get_center() + Vector2(cos(ang) * a.size.x * 0.45, sin(ang) * a.size.y * 0.4)
					draw_rect(Rect2(c - Vector2(3, 5), Vector2(6, 10)), Color(rim, 0.5 + 0.5 * k))
				draw_rect(Rect2(a.position.x, a.end.y - 3.0, a.size.x, 3.0), Color(rim, 0.4 + 0.4 * pulse))
			for f: Variant in attack.params.get("alcoves", []):
				var x: float = a.position.x + a.size.x * float(f)
				draw_rect(Rect2(x - hw, a.end.y - 96.0, hw * 2.0, 96.0), Color(P.CANDLE, 0.15))
				draw_rect(Rect2(x - hw, a.end.y - 3.0, hw * 2.0, 3.0), P.CANDLE)
			if released:
				draw_rect(a, Color(rim, 0.25 * (1.0 - clampf(live_t / attack.active_s, 0.0, 1.0))))
		&"flood":
			var depth: float = attack.pf("depth_px", 32.0)
			if not released:
				for i: int in int(a.size.x / 24.0):
					var x: float = a.position.x + float(i) * 24.0 + 12.0
					draw_line(Vector2(x - 6, a.end.y - 2.0 - pulse * 2.0), Vector2(x + 6, a.end.y - 2.0 - pulse * 2.0), Color(P.TEAL[5], 0.4 + 0.5 * k), 1.0)
			else:
				var h: float = depth * _rise
				draw_rect(Rect2(a.position.x, a.end.y - h, a.size.x, h), Color(P.TEAL[2], 0.55))
				draw_line(Vector2(a.position.x, a.end.y - h), Vector2(a.end.x, a.end.y - h), P.TEAL[5], 1.0)
		&"cone":
			if released or sb == null:
				return
			var origin: Vector2 = body.global_position + Vector2(0, -body.def.body_size.y * 0.6)
			var len: float = attack.pf("length", 400.0)
			var ha: float = deg_to_rad(attack.pf("half_angle_deg", 24.0))
			var f: float = float(body.facing)
			var p1: Vector2 = origin + Vector2(cos(ha) * f, -sin(ha)) * len
			var p2: Vector2 = origin + Vector2(cos(ha) * f, sin(ha)) * len
			draw_colored_polygon(PackedVector2Array([origin, p1, p2]), Color(rim, 0.08 + 0.12 * k))
			draw_line(origin, p1, Color(rim, 0.7 + 0.3 * pulse), 1.0)
			draw_line(origin, p2, Color(rim, 0.7 + 0.3 * pulse), 1.0)
			for i: int in 3:
				var rr: float = fmod(t * 160.0 + float(i) * len / 3.0, len)
				draw_arc(origin, rr, -ha if f > 0.0 else PI - ha, ha if f > 0.0 else PI + ha, 10, Color(rim, 0.6), 1.0)
		&"wager":
			if released:
				return
			var fr: float = attack.pf("fold_radius", 56.0)
			draw_circle(_centre, fr, Color(P.LICHEN, 0.12))
			draw_arc(_centre, fr, 0.0, TAU, 32, P.INK, 3.0)
			draw_arc(_centre, fr, 0.0, TAU, 32, P.CANDLE, 1.0)
			UiThemeBuilder.draw_world_text(self, _centre + Vector2(-fr, -fr - 6.0), "FOLD", UiThemeBuilder.live_role_size(&"hud"), P.CANDLE, fr * 2.0, HORIZONTAL_ALIGNMENT_CENTER)
			if _body_ok():
				_big_d20(body.global_position + Vector2(0, -body.def.body_size.y - 30.0 - 30.0 * k), 0)
		&"blink":
			if released or sb == null:
				return
			for i: int in 3:
				if fmod(t * 10.0 + float(i), 2.0) < 1.0:
					draw_rect(Rect2(_centre + Vector2(-8.0 + float(i) * 6.0, -12.0 - float(i % 2) * 6.0), Vector2(3, 3)), P.ARCANE_LIGHT)
			draw_arc(_centre + Vector2(0, -2), 12.0, PI, TAU, 10, Color(P.ARCANE, 0.8), 1.0)
		&"summon":
			if released or not _body_ok():
				return
			for side: float in [-1.0, 1.0]:
				var c := Vector2(body.global_position.x + side * 60.0, a.end.y - 2.0)
				draw_arc(c, 6.0 + 16.0 * k, PI, TAU, 14, Color(P.ARCANE, 0.4 + 0.6 * k), 2.0)
		&"ring":
			if released:
				var col := Color(rim, 0.9)
				draw_arc(_centre, _ring_r, 0.0, TAU, 40, P.INK, 6.0)
				draw_arc(_centre, _ring_r, 0.0, TAU, 40, col, 3.0)
			else:
				draw_arc(_centre, attack.pf("radius", 192.0), 0.0, TAU, 40, Color(rim, 0.15 + 0.3 * k), 1.0)


func _bars(r: Rect2, lt: float) -> void:
	var h: float = 64.0 * clampf(lt / 0.12, 0.0, 1.0)
	var n: int = maxi(2, int(r.size.x / 14.0))
	for i: int in n:
		var x: float = r.position.x + r.size.x * (float(i) + 0.5) / float(n)
		draw_rect(Rect2(x - 3.0, r.end.y - h, 6.0, h), P.INK)
		draw_rect(Rect2(x - 2.0, r.end.y - h, 4.0, h), P.ASH)
		draw_rect(Rect2(x - 2.0, r.end.y - h, 1.0, h), P.PEWTER)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, r.end.y - h), Vector2(x, r.end.y - h - 6.0), Vector2(x + 3, r.end.y - h)]), P.PEWTER)


func _eruption(r: Rect2, lt: float) -> void:
	var k: float = clampf(lt / maxf(0.05, attack.active_s), 0.0, 1.0)
	var h: float = 90.0 * sin(k * PI)
	draw_rect(Rect2(r.position.x + 2.0, r.end.y - h, r.size.x - 4.0, h), Color(P.FLAME, 0.75))
	draw_rect(Rect2(r.position.x + r.size.x * 0.3, r.end.y - h * 0.8, r.size.x * 0.4, h * 0.8), Color(P.SPARK, 0.85))


func _big_d20(at: Vector2, value: int) -> void:
	var s: float = 16.0
	var pts := PackedVector2Array()
	for i: int in 6:
		var ang: float = TAU * float(i) / 6.0 - PI * 0.5
		pts.append(at + Vector2(cos(ang), sin(ang)) * s)
	draw_colored_polygon(pts, P.INK)
	var inner := PackedVector2Array()
	for p: Vector2 in pts:
		inner.append(at + (p - at) * 0.88)
	draw_colored_polygon(inner, P.BONE if value > 0 else Color(P.ARCANE_LIGHT, 0.7))
	var txt: String = str(value) if value > 0 else "20"
	# Numerals sized by the die (most of its face), outlined so they read
	# over both the Bone face and the Arcane glow.
	var fs: int = roundi(s * 0.875)
	var face: Color = UiPalette.readable_on(P.EMBER_RED, P.BONE, UiPalette.AA_LARGE) if value > 0 else P.CANDLE
	UiThemeBuilder.draw_world_text(self, at + Vector2(-s, roundf(fs * 0.36)), txt, fs, face, s * 2.0, HORIZONTAL_ALIGNMENT_CENTER)

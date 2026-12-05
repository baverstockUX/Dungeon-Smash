class_name LobAction
extends EnemyAction
## Thrown area attacks. lob (Warden's Keg Toss): on release the kegs arc for
## [code]flight_s[/code] towards points around the target and their landing
## circles show for the whole flight. die (Dice Imp, Croupier's Dice hand):
## the die is thrown at tell start, lands showing its face (drawn from the ai
## stream by the brain) with its burst radius for the whole tell, then bursts
## for base + per_face x face damage in base + per_face x face px.

var points: Array[Vector2] = []
var radius: float = 40.0
var face: int = 1
var _from: Vector2 = Vector2.ZERO
var _impacted: bool = false
var _hit: bool = false


func _on_tell() -> void:
	global_position = Vector2.ZERO
	_from = body.global_position + Vector2(0, -body.def.body_size.y * 0.8)
	var sb: StandardBrain = body.brain
	if attack.kind == &"die":
		face = sb.die_face
		radius = EnemyScaling.die_radius(attack.pf("radius", 48.0), attack.pf("face_radius", 16.0), face)
		var n: int = maxi(1, attack.pi("count", 1))
		for i: int in n:
			var off: float = (float(i) - float(n - 1) * 0.5) * radius * 1.6
			points.append(_floor_point(sb.aim_point.x + off))
	else:
		radius = attack.pf("radius", 40.0)


func _on_release() -> void:
	if attack.kind == &"die":
		_impact()
		return
	var sb: StandardBrain = body.brain
	_from = body.global_position + Vector2(float(body.facing) * 20.0, -body.def.body_size.y * 0.9)
	var by_phase: Array = attack.params.get("count_by_phase", [])
	var n: int = attack.pi("count", 2)
	if sb.phase - 1 < by_phase.size():
		n = int(by_phase[sb.phase - 1])
	var spread: float = attack.pf("spread_px", 120.0)
	var tx: float = body.target_feet().x
	for i: int in n:
		points.append(_floor_point(tx + (float(i) - float(n - 1) * 0.5) * spread))
	body.ctx.play_cue(&"keg_toss")


func _floor_point(x: float) -> Vector2:
	return Vector2(clampf(x, ctx.arena.position.x + radius * 0.5, ctx.arena.end.x - radius * 0.5), ctx.arena.end.y)


func _lingers() -> bool:
	return not _impacted


func _tick(_d: float) -> void:
	if released and attack.kind == &"lob" and not _impacted and live_t >= attack.pf("flight_s", 1.0):
		_impact()
		done()


func _impact() -> void:
	_impacted = true
	if not _body_ok():
		return
	var feet: Vector2 = body.target_feet()
	var dmg: int = attack.damage
	if attack.kind == &"die":
		dmg = EnemyScaling.die_damage(attack.damage, roundi(attack.pf("face_damage", 0.0) * body.def.dmg_scale), face)
	for p: Vector2 in points:
		body.spawn_world(EnemyFx.puff(p + Vector2(0, -8), P.FLAME))
		if not _hit and feet.distance_to(p) <= radius:
			_hit = body.strike(attack, dmg, Vector2(signf(feet.x - p.x) * 260.0, -260.0), [&"area"]) >= 0
	var patch: Variant = body.def.param("keg_patch", null)
	if attack.kind == &"lob" and patch is Dictionary:
		for p: Vector2 in points:
			body.spawn_world(HazardPatch.make(body, patch, p))
	body.shake(2.0 + float(points.size()), 0.2)


func _draw() -> void:
	if _impacted:
		return
	if attack.kind == &"die":
		var k: float = clampf(t / maxf(0.05, attack.pf("flight_s", 0.45)), 0.0, 1.0)
		for p: Vector2 in points:
			draw_ground_ring(p, radius)
			var pos: Vector2 = _from.lerp(p + Vector2(0, -8), k) + Vector2(0, -sin(k * PI) * 60.0)
			_draw_die(pos, k < 1.0)
			if k >= 1.0:
				var font: Font = ThemeDB.fallback_font
				draw_string(font, p + Vector2(-4, -30), str(face), HORIZONTAL_ALIGNMENT_CENTER, -1, 16, P.INK)
				draw_string(font, p + Vector2(-5, -31), str(face), HORIZONTAL_ALIGNMENT_CENTER, -1, 16, P.SPARK)
		return
	if not released:
		return
	var fk: float = clampf(live_t / maxf(0.05, attack.pf("flight_s", 1.0)), 0.0, 1.0)
	for p: Vector2 in points:
		draw_ground_ring(p, radius, P.TELL, 0.15 + 0.08 * fk, fk)
		var pos: Vector2 = _from.lerp(p + Vector2(0, -12), fk) + Vector2(0, -sin(fk * PI) * 140.0)
		draw_set_transform(pos, fk * TAU * 1.5, Vector2.ONE)
		draw_rect(Rect2(-11, -13, 22, 26), P.INK)
		draw_rect(Rect2(-10, -12, 20, 24), P.OAK)
		draw_rect(Rect2(-10, -6, 20, 2), P.ASH)
		draw_rect(Rect2(-10, 5, 20, 2), P.ASH)
		draw_rect(Rect2(-10, -12, 20, 1), P.TAN)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_die(pos: Vector2, tumbling: bool) -> void:
	draw_set_transform(pos, t * 12.0 if tumbling else 0.0, Vector2.ONE)
	draw_rect(Rect2(-7, -7, 14, 14), P.INK)
	draw_rect(Rect2(-6, -6, 12, 12), P.BONE)
	draw_rect(Rect2(-6, -6, 12, 1), P.CANDLE)
	draw_rect(Rect2(-1, -1, 2, 2), P.EMBER_RED)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

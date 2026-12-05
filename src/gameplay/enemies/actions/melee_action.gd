class_name MeleeAction
extends EnemyAction
## Melee swings (melee), the Debt Collector's Chain Hook (hook) and the Eel
## Lurker's emerge lunge (emerge): the body's hitbox is live for the active
## time with the authored box and offset; a lunge sets the body's velocity on
## the first active frame (combat.md R1); a [code]shockwave[/code] parameter
## adds ground waves (Barrel Slam, Hammer Fall). The hook shows its chain
## line during the tell and pulls the player towards the owner on a hit.

var _hook_end: Vector2 = Vector2.ZERO


func _on_tell() -> void:
	if attack.kind == &"hook":
		global_position = body.global_position


func _on_release() -> void:
	if not _body_ok():
		return
	var f: float = float(body.facing)
	var knock := Vector2(f * attack.pf("knock_x", 240.0), -attack.pf("knock_y", 160.0))
	var tags: Array[StringName] = [&"melee"]
	if attack.kind == &"hook":
		knock = Vector2(-f * attack.pf("pull_px", 160.0) / maxf(0.05, attack.active_s), -120.0)
		tags.append(&"pull")
	var info: HitInfo = body.make_hit(attack.damage, knock, tags)
	body.swing(attack.pv("box", Vector2(48, 36)), attack.pv("offset", Vector2(28, -22)), info, attack.active_s)
	if attack.params.has("lunge"):
		body.velocity.x = f * attack.pf("lunge")
	if attack.params.has("shake"):
		body.shake(attack.pf("shake"), 0.25)
	var sw: Variant = attack.params.get("shockwave", null)
	if sw is Dictionary:
		ShotAction.spawn_waves(body, attack, sw, body.global_position)


func _on_finish() -> void:
	if body != null and is_instance_valid(body):
		body.stop_swing()


func _on_cancel() -> void:
	if body != null and is_instance_valid(body):
		body.stop_swing()


func _draw() -> void:
	if attack.kind != &"hook" or not _body_ok():
		return
	global_position = body.global_position
	var f: float = float(body.facing)
	var y: float = attack.pv("offset", Vector2(0, -40)).y
	var reach: float = attack.pf("reach_px", 320.0)
	if not released:
		var k: float = tell_k()
		var n: int = int(reach / 12.0)
		for i: int in n:
			if i % 2 == 0:
				var x0: float = f * float(i) * 12.0
				draw_line(Vector2(x0, y), Vector2(x0 + f * 8.0, y), Color(P.TELL, 0.4 + 0.6 * k), 2.0)
	else:
		var ext: float = reach * clampf(live_t / maxf(0.01, attack.active_s * 0.5), 0.0, 1.0)
		draw_line(Vector2(0, y), Vector2(f * ext, y), P.INK, 4.0)
		draw_line(Vector2(0, y), Vector2(f * ext, y), P.PEWTER, 2.0)

class_name StandardBrain
extends EnemyBrain
## Data-driven brain used as the base of every ai id: movement style from the
## [code]move[/code] parameter (walker, kiter, flyer, pulpit, swimmer),
## weighted attack choice, and the per-attack targeting draws (aim point, die
## face, lit lanes, roulette) made from the [code]ai[/code] stream at tell
## start so the threat is fully readable before it lands (Core Rule 8).

## Target point captured at tell start (ground rings, blink and emerge spots).
var aim_point: Vector2 = Vector2.ZERO
## Dice Imp face (1 to sides) drawn at tell start.
var die_face: int = 1
## Lit lane, segment or band indices for the current special.
var pattern: Array[int] = []
## Band centres (Banked Fire) for the current special.
var band_centres: Array[float] = []
## The visible d20 of the Roulette Floor (0 when none).
var pattern_roll: int = 0
## Base move speed (Rat King P2 changes it).
var base_speed: float = 0.0
var _summon_at_done: bool = false


func _setup() -> void:
	base_speed = def.speed
	intent.use_gravity = String(def.param("move", "walker")) != "flyer"


func _speed() -> float:
	return base_speed * speed_mult


func _steer(s: EnemySenses, _delta: float) -> void:
	match String(def.param("move", "walker")):
		"kiter":
			_kite(s, def.pf("near_px", 240.0), def.pf("far_px", 460.0))
		"flyer":
			_fly(s, def.pf("near_px", 200.0), def.pf("far_px", 400.0), def.pf("hover_px", 96.0))
		"pulpit":
			_face_target(s)
			_brake(tune.f("brake"))
		_:
			_approach(s, def.pf("stop_px", 36.0))


func _choose_attack(s: EnemySenses) -> EnemyAttack:
	return _pick_attack(s)


func _attack_allowed(a: EnemyAttack, s: EnemySenses) -> bool:
	if a.kind == &"summon":
		return s.summons_alive < _summon_cap(a)
	return true


## Most summons of [param a] alive at once (a Tale variant may raise it).
func _summon_cap(a: EnemyAttack) -> int:
	return int(def.param("wisp_max_alive", a.pi("max_alive", 2))) if a.params.get("enemy", "") == "choir_wisp" else a.pi("max_alive", 2)


func _on_windup(a: EnemyAttack, s: EnemySenses) -> void:
	_face_target(s)
	aim_point = s.target_pos
	pattern_roll = 0
	match a.kind:
		&"die":
			die_face = rng.randi_range(1, a.pi("sides", 6))
		&"lanes":
			pattern = AreaShapes.pick_indices(a.pi("lanes", 5), a.pi("lit", 3), rng)
		&"segments":
			var r: Dictionary = AreaShapes.roulette(a.pi("segments", 8), a.pi("min_safe", 2), int(def.param("extra_red", 0)), rng)
			pattern_roll = int(r["roll"])
			pattern = r["red"]
		&"bands":
			band_centres = AreaShapes.pick_bands(a.pi("bands", 2), a.pf("band_half_width", 64.0), s.arena, rng)
		&"blink":
			var side: int = -1 if rng.randf() < 0.5 else 1
			var dist: float = rng.randf_range(a.pf("min_px", 160.0), a.pf("max_px", 400.0))
			var x: float = s.target_pos.x + float(side) * dist
			if x < s.arena.position.x + 24.0 or x > s.arena.end.x - 24.0:
				x = s.target_pos.x - float(side) * dist
			aim_point = Vector2(clampf(x, s.arena.position.x + 24.0, s.arena.end.x - 24.0), s.arena.end.y)
		&"half_arena":
			aim_point = Vector2(s.arena.get_center().x, s.arena.end.y)


func _windup_tick(a: EnemyAttack, s: EnemySenses, _delta: float) -> void:
	if a.kind == &"projectile" and String(a.params.get("aim", "target")) == "target":
		_face_target(s)


func _on_release(a: EnemyAttack, _s: EnemySenses) -> void:
	if a.params.has("hop"):
		intent.jump_v = -a.pf("hop")
	if a.kind == &"blink":
		action_requested.emit(&"teleport", {"to": aim_point})


func _attack_tick(_a: EnemyAttack, _s: EnemySenses, _delta: float) -> void:
	intent.move_x = 0.0
	intent.move_y = 0.0
	intent.accel = 0.0


func on_damaged(_amount: int, hp: int, max_hp: int) -> void:
	var at: Variant = def.param("summon_at", null)
	if at is Dictionary and not _summon_at_done and hp > 0:
		if float(hp) / float(maxi(1, max_hp)) < float(at.get("hp_pct", 0.5)):
			_summon_at_done = true
			action_requested.emit(&"summon", {"enemy": String(at.get("enemy", "")), "count": int(at.get("count", 1))})


## Lethal hit interception (Drowned Thrall DOWNED). [param finisher] is a
## heavy, a crit or fire. True means "collapse instead of dying".
func intercept_lethal(_finisher: bool) -> bool:
	return false


## Guard check (Card Knight, Croupier's Cards hand). Returns &"none",
## &"block" (no damage, push the attacker) or &"break" (guard broken).
func guard_check(_attacker_pos: Vector2, _self_pos: Vector2, _breaks: bool) -> StringName:
	return &"none"


## True while the enemy cannot be seen or hit (Eel Lurker submerged).
func is_hidden() -> bool:
	return false


## Clamps incoming damage (Lantern-Keeper chains). Default: unchanged.
func clamp_damage(amount: int, _hp: int, _max_hp: int) -> int:
	return amount


## Extra damage-taken multiplier (the Croupier after a won Call). Default 1.
func damage_taken_extra() -> float:
	return 1.0

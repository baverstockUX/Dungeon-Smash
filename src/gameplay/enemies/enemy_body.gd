class_name EnemyBody
extends CharacterBody2D
## The enemy view (architecture 8.2). CONTRACT: [member enemy_id],
## [member health], [member xp_value], [member gold_value], [member is_boss],
## [method set_target], signal [signal killed]; bosses also emit
## [signal phase_changed] and expose [member display_name]. Origin at the feet.
##
## The body owns no rules: each physics tick it fills [EnemySenses], ticks its
## [EnemyBrain], applies the [EnemyIntent], and turns brain signals into
## telegraphs and [EnemyAction]s. Hits arrive through its [Hurtbox] and are
## resolved with [EnemyScaling] and [PoiseMeter] (combat.md R8, F5, F6).
## Built by [EnemyFactory]; call [method configure] before adding it to the tree
## to share a room's [EnemyContext].

## Emitted on the kill frame (XP and gold are awarded then).
signal killed(body: EnemyBody)
## Bosses: a new phase began (1 based).
signal phase_changed(phase: int)
## A boss intro started or finished ([method play_intro]).
signal intro_started(body: EnemyBody)
signal intro_finished(body: EnemyBody)
## A summon joined the room (connect its [signal killed] for wave tracking).
signal summoned(body: EnemyBody)
## A tell started (HUD edge arrows, audio, tutorials).
signal telegraphed(body: EnemyBody, attack: EnemyAttack, tell_s: float)
## Damage actually taken.
signal damaged(body: EnemyBody, amount: int)
## A collapse (Thrall DOWNED) or a rise.
signal downed(body: EnemyBody)
signal rose(body: EnemyBody)

const P = preload("res://src/gameplay/enemies/visuals/enemy_palette.gd")

## Content id from data/enemies.json.
var enemy_id: String = ""
var health: Health = null
var xp_value: int = 0
var gold_value: int = 0
var is_boss: bool = false
var is_elite: bool = false
## Name for boss and elite bars.
var display_name: String = ""
var def: EnemyDef = null
var brain: StandardBrain = null
var tune: EnemyTuning = null
var ctx: EnemyContext = null
var streams: RngStreams = null
var db: GameDb = null
var target: Node2D = null
var facing: int = -1
var visual: EnemyVisual = null
var telegraph: Telegraph = null
var overlay: EnemyOverlay = null
var hurtbox: Hurtbox = null
var hitbox: Hitbox = null
var attack_pivot: Node2D = null
var senses: EnemySenses = EnemySenses.new()
## Summons spawned by this enemy (collapse when a boss dies).
var summons: Array[EnemyBody] = []
## Gold taken by Collect, returned on death.
var collected_gold: int = 0
## True for enemies spawned by another enemy (no XP, no gold).
var is_summon: bool = false
## Outcome of the last save rolled by [method strike] or [method roll_save].
var last_save_success: bool = false

var _target_hurtbox: Hurtbox = null
var _actions: Array[EnemyAction] = []
var _current_action: EnemyAction = null
var _poise: PoiseMeter = null
var _dead: bool = false
var _death_t: float = 0.0
var _spawn_left: float = 0.0
var _hurt_left: float = 0.0
var _world_t: float = 0.0
var _hurt_shape: CollisionShape2D = null
var _body_shape: CollisionShape2D = null
var _hit_shape: CollisionShape2D = null
var _particles: CPUParticles2D = null
var _burst_done: bool = false


## Builds the body for [param p_def] with [param p_brain]. Called by [EnemyFactory].
func setup(p_def: EnemyDef, p_brain: StandardBrain, p_tune: EnemyTuning, p_ctx: EnemyContext, p_db: GameDb, p_streams: RngStreams) -> void:
	def = p_def
	brain = p_brain
	tune = p_tune
	ctx = p_ctx
	db = p_db
	streams = p_streams
	enemy_id = def.id
	name = "Enemy_" + def.id
	display_name = def.display_name
	is_boss = def.is_boss()
	is_elite = def.is_elite()
	xp_value = def.xp_value
	gold_value = def.gold_value
	health = Health.new(def.max_hp)
	_poise = PoiseMeter.new(def.poise, tune.f("poise_reset_s"))
	_build_nodes()
	health.died.connect(_on_died)
	health.changed.connect(_on_health_changed)
	brain.attack_started.connect(_on_attack_started)
	brain.attack_released.connect(_on_attack_released)
	brain.attack_finished.connect(_on_attack_finished)
	brain.attack_cancelled.connect(_on_attack_cancelled)
	brain.action_requested.connect(_on_action_requested)
	brain.phase_changed.connect(_on_phase_changed)
	brain.state_changed.connect(_on_state_changed)
	_spawn_left = tune.f("spawn_s")


## Shares a room's context (tokens, clock, arena, save roller). Call before
## adding to the tree; the brain's token pool follows.
func configure(p_ctx: EnemyContext) -> void:
	ctx = p_ctx
	if not is_boss:
		brain.tokens = ctx.tokens


## The target to chase and hit (the player). Its [Hurtbox] child is found once.
func set_target(p_target: Node2D) -> void:
	target = p_target
	_target_hurtbox = null
	if target != null:
		for n: Node in target.find_children("*", "Hurtbox", true, false):
			_target_hurtbox = n as Hurtbox
			break


## Holds a boss in its intro (harmless, invulnerable) for [param seconds]
## (default balance.enemies.intro_s), then starts the fight. The room shows
## the name card and the opening line meanwhile.
func play_intro(seconds: float = -1.0) -> void:
	brain.start_intro()
	intro_started.emit(self)
	visual.play(&"windup")
	ctx.emit_bus(&"camera_shake_requested", [3.0, 0.6])
	ctx.play_cue(StringName("boss_intro_" + enemy_id))
	var t: float = tune.f("intro_s") if seconds < 0.0 else seconds
	get_tree().create_timer(t, false).timeout.connect(finish_intro)


## Ends the intro early (skip) or on its timer.
func finish_intro() -> void:
	if brain.state == EnemyBrain.State.INTRO:
		brain.finish_intro()
		intro_finished.emit(self)


## Boss phase count (HUD notches).
func phase_count() -> int:
	return def.phases.size() + 1


## Phase thresholds as HP ratios (HUD notches).
func phase_thresholds() -> Array[float]:
	return def.phases


## Current phase (1 based).
func phase() -> int:
	return brain.phase


## True once dead.
func is_dead() -> bool:
	return _dead


func _ready() -> void:
	add_to_group(&"enemies")
	if ctx.spawn_parent == null:
		ctx.spawn_parent = get_parent()
	if not ctx.has_arena:
		ctx.arena = Rect2(global_position.x - 640.0, global_position.y - 720.0, 1280.0, 720.0)
		ctx.has_arena = true
	ctx.bodies.append(self)
	if brain.state == EnemyBrain.State.SPAWNING:
		visual.set_dissolve(1.0)


func _exit_tree() -> void:
	ctx.bodies.erase(self)
	if brain != null:
		brain._release_token()


# --- Node building -----------------------------------------------------------

func _build_nodes() -> void:
	collision_layer = PhysicsLayers.ENEMY_BODY
	collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
	if String(def.param("move", "walker")) == "flyer":
		collision_mask = PhysicsLayers.WORLD_SOLID
	floor_snap_length = 8.0
	var size: Vector2 = def.body_size
	_body_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_body_shape.shape = rect
	_body_shape.position = Vector2(0, -size.y * 0.5)
	add_child(_body_shape)

	visual = EnemyVisual.new()
	visual.name = "Visual"
	add_child(visual)
	visual.build(def)

	hurtbox = Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.team = &"enemy"
	hurtbox.collision_layer = PhysicsLayers.ENEMY_HURTBOX
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	_hurt_shape = CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = size
	_hurt_shape.shape = hr
	_hurt_shape.position = Vector2(0, -size.y * 0.5)
	hurtbox.add_child(_hurt_shape)
	add_child(hurtbox)
	hurtbox.hurt.connect(_on_hurt)

	attack_pivot = Node2D.new()
	attack_pivot.name = "AttackPivot"
	add_child(attack_pivot)
	hitbox = Hitbox.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = PhysicsLayers.ENEMY_HITBOX
	hitbox.collision_mask = PhysicsLayers.PLAYER_HURTBOX
	hitbox.monitorable = false
	_hit_shape = CollisionShape2D.new()
	_hit_shape.shape = RectangleShape2D.new()
	hitbox.add_child(_hit_shape)
	attack_pivot.add_child(hitbox)

	telegraph = Telegraph.new()
	telegraph.name = "TelegraphMarker"
	telegraph.glint = _vec_param("glint", Vector2(0, -size.y - 6.0))
	telegraph.edge_margin = tune.f("edge_arrow_margin_px")
	add_child(telegraph)

	overlay = EnemyOverlay.new()
	overlay.name = "Overlay"
	overlay.top = size.y
	overlay.bar_width = tune.f("hp_bar_width")
	overlay.bar_height = tune.f("hp_bar_height")
	overlay.show_bar = def.tier == EnemyDef.TIER_NORMAL
	overlay.crest = is_elite
	overlay.hp = def.max_hp
	overlay.max_hp = def.max_hp
	add_child(overlay)

	if String(def.param("tint", "")) == "ember":
		_particles = _make_embers(size)
		add_child(_particles)


func _vec_param(key: String, fallback: Vector2) -> Vector2:
	var v: Variant = def.param(key, null)
	if v is Array and (v as Array).size() == 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback


func _make_embers(size: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 10
	p.lifetime = 0.9
	p.position = Vector2(0, -size.y * 0.6)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x * 0.4, size.y * 0.35)
	p.direction = Vector2(0, -1)
	p.spread = 20.0
	p.gravity = Vector2(0, -40)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 30.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, P.SPARK)
	g.set_color(1, Color(P.FLAME, 0.0))
	p.color_ramp = g
	return p


# --- Tick ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var d: float = ctx.clock.scaled(delta)
	visual.set_paused(d <= 0.0)
	if d <= 0.0:
		return
	_world_t += d
	if _dead:
		_tick_death(d)
		return
	_fill_senses()
	var it: EnemyIntent = brain.tick(senses, d)
	_apply_intent(it, d)
	move_and_slide()
	if _current_action != null:
		_current_action.body_moved(d)
	_update_look(d)


func _fill_senses() -> void:
	senses.self_pos = global_position
	senses.velocity = velocity
	senses.on_floor = is_on_floor() or not brain.intent.use_gravity
	senses.on_wall = is_on_wall()
	senses.arena = ctx.arena
	senses.hp_ratio = float(health.hp) / float(health.max_hp)
	senses.has_target = target != null and is_instance_valid(target)
	if senses.has_target:
		senses.target_pos = target.global_position
		senses.target_alive = _target_alive()
	else:
		senses.target_alive = false
	var alive: int = 0
	for s: EnemyBody in summons:
		if is_instance_valid(s) and not s.is_dead():
			alive += 1
	senses.summons_alive = alive
	var push: float = 0.0
	var sx: float = tune.f("separation_dx")
	var sy: float = tune.f("separation_dy")
	for other: EnemyBody in ctx.bodies:
		if other == self or other.is_dead():
			continue
		var o: Vector2 = other.global_position
		if absf(o.x - global_position.x) < sx and absf(o.y - global_position.y) < sy:
			push += tune.f("separation_push") if global_position.x >= o.x else -tune.f("separation_push")
	senses.separation = push


func _target_alive() -> bool:
	var h: Variant = target.get("health")
	if h is Health:
		return not (h as Health).is_dead()
	var dead: Variant = target.get("dead")
	if dead is bool:
		return not dead
	return true


func _apply_intent(it: EnemyIntent, d: float) -> void:
	if it.facing != facing:
		facing = it.facing
		visual.set_facing(facing)
		attack_pivot.scale.x = float(facing)
		telegraph.facing = facing
	if it.use_gravity:
		velocity.x = move_toward(velocity.x, it.move_x, it.accel * d) if it.accel > 0.0 else velocity.x
		velocity.y = minf(velocity.y + tune.f("gravity") * d, tune.f("max_fall"))
		if it.jump_v != 0.0:
			velocity.y = it.jump_v
	else:
		var goal := Vector2(it.move_x, it.move_y)
		velocity = velocity.move_toward(goal, it.accel * d) if it.accel > 0.0 else velocity
	for a: EnemyAction in _actions:
		a.steer_body(d)


func _update_look(d: float) -> void:
	var st: EnemyBrain.State = brain.state
	if _spawn_left > 0.0:
		_spawn_left -= d
		var k: float = clampf(_spawn_left / tune.f("spawn_s"), 0.0, 1.0)
		visual.set_dissolve(k)
		overlay.spawning = k
	elif overlay.spawning > 0.0:
		overlay.spawning = 0.0
		visual.set_dissolve(0.0)
	_hurt_left = maxf(0.0, _hurt_left - d)
	var anim: StringName = &"idle"
	var length: float = -1.0
	match st:
		EnemyBrain.State.WINDUP:
			anim = &"windup"
			length = brain.current_tell
		EnemyBrain.State.ATTACK:
			anim = &"attack"
			length = brain.current.active_s if brain.current != null else -1.0
		EnemyBrain.State.RECOVER:
			anim = &"attack" if brain.state_time < 0.15 else &"idle"
		EnemyBrain.State.STAGGER, EnemyBrain.State.FROZEN, EnemyBrain.State.DAZED, EnemyBrain.State.DOWNED:
			anim = &"hurt" if st != EnemyBrain.State.DOWNED else &"death"
		EnemyBrain.State.PHASE_SHIFT, EnemyBrain.State.INTRO:
			anim = &"windup"
		_:
			anim = &"move" if absf(velocity.x) > 12.0 or not brain.intent.use_gravity and velocity.length() > 12.0 else &"idle"
	if _hurt_left > 0.0 and (st == EnemyBrain.State.MOVE or st == EnemyBrain.State.RECOVER):
		anim = &"hurt"
	visual.play(anim, length)
	visual.tick(d)
	telegraph.tick(d)
	overlay.dazed = st == EnemyBrain.State.DAZED
	overlay.frozen = st == EnemyBrain.State.FROZEN
	var hidden: bool = brain.is_hidden()
	visual.visible = not hidden
	overlay.ripples = hidden
	overlay.ripple_marker = hidden and st == EnemyBrain.State.WINDUP
	overlay.ripple_at = brain.aim_point
	_hurt_shape.disabled = hidden
	if visual.art != null:
		_feed_art()
	if is_boss and enemy_id == "lantern_keeper":
		var lk := brain as LanternKeeperBrain
		var lp: Vector2 = _vec_param("lantern_low", Vector2(48, -40)) if lk.lantern_low() else _vec_param("lantern_high", Vector2(40, -150))
		_hurt_shape.position = Vector2(lp.x * float(facing), lp.y)
		(_hurt_shape.shape as RectangleShape2D).size = Vector2(36, 40)
	if ctx.debug_draw:
		overlay.debug_text = EnemyBrain.state_name(st)
	overlay.tick(d)


func _feed_art() -> void:
	var e: Dictionary = visual.art.extra
	e["phase"] = brain.phase
	e["attack_id"] = brain.current.id if brain.current != null else ""
	e["die_face"] = brain.die_face
	if brain is RatKingBrain:
		e["dismounted"] = (brain as RatKingBrain).dismounted
	elif brain is CardKnightBrain:
		e["guard_up"] = (brain as CardKnightBrain).guard_up
		e["guard_broken"] = brain.state == EnemyBrain.State.STAGGER
	elif brain is LanternKeeperBrain:
		var lk := brain as LanternKeeperBrain
		e["chains_broken"] = lk.chains_broken()
		e["lantern"] = _vec_param("lantern_low", Vector2(48, -40)) if lk.lantern_low() else _vec_param("lantern_high", Vector2(40, -150))
	elif brain is CroupierBrain:
		e["hand"] = String((brain as CroupierBrain).hand())


# --- Hits taken -------------------------------------------------------------------

func _on_hurt(info: HitInfo) -> void:
	if _dead or not brain.is_vulnerable() or brain.is_hidden():
		return
	var heavy: bool = info.tags.has(&"heavy")
	var finisher: bool = heavy or info.is_crit or info.element == &"fire"
	var src: Vector2 = info.source.global_position if info.source != null and is_instance_valid(info.source) else global_position - Vector2(float(facing), 0)
	var guard: StringName = brain.guard_check(src, global_position, heavy or info.is_crit)
	if guard == &"block":
		_guard_block(info, src)
		return
	var dmg: int = EnemyScaling.damage_taken(info.damage, def.damage_taken_mult, brain.damage_taken_extra())
	dmg = brain.clamp_damage(dmg, health.hp, health.max_hp)
	if brain.state == EnemyBrain.State.DOWNED:
		visual.flash(P.CANDLE, tune.f("flash_s"))
		if finisher:
			health.apply(health.hp)
		return
	if dmg >= health.hp and brain.intercept_lethal(finisher):
		health.apply(health.hp - 1)
		visual.flash(P.CANDLE, tune.f("flash_s"))
		brain.go_down(def.pf("downed_s", 2.0))
		downed.emit(self)
		return
	visual.flash(P.CANDLE, tune.f("flash_s"))
	_hurt_left = 0.12
	var dealt: int = health.apply(dmg)
	if dealt > 0:
		damaged.emit(self, dealt)
	if health.is_dead():
		return
	brain.on_damaged(dealt, health.hp, health.max_hp)
	if guard == &"break":
		brain.notify_hit(true, def.pf("guard_break_s", 1.0))
		visual.flash(P.GOLD, tune.f("flash_s"))
		return
	if info.element == &"frost":
		_apply_frost()
		return
	if info.is_fumble:
		return
	var knock: Vector2 = info.knockback * def.knock_mult
	if knock != Vector2.ZERO:
		velocity = knock
	if is_boss or not info.can_stagger:
		return
	var pts: float = info.poise_damage if info.poise_damage > 0.0 else float(info.damage)
	if _poise.add(pts, _world_t):
		var t: float = tune.f("elite_stagger_s") if is_elite else EnemyScaling.stagger_time(knock, tune.f("stagger_base_s"), tune.f("stagger_divisor"))
		brain.notify_hit(true, t)
		if is_elite:
			visual.flash(P.GOLD, tune.f("flash_s") * 2.0)
			ctx.play_cue(&"poise_break")


func _apply_frost() -> void:
	if is_boss:
		brain.slow(tune.f("boss_frost_slow_mult"), tune.f("freeze_s"))
		return
	if is_elite and not _poise.add(tune.f("frost_poise_points"), _world_t):
		return
	brain.freeze(tune.f("freeze_s"))
	visual.set_status_tint(P.FROST, 0.6)
	get_tree().create_timer(tune.f("freeze_s"), false).timeout.connect(func() -> void:
		if is_instance_valid(visual):
			visual.set_status_tint(Color.WHITE, 0.0))


func _guard_block(info: HitInfo, src: Vector2) -> void:
	visual.flash(P.PEWTER, tune.f("flash_s"))
	ctx.play_cue(&"guard_block")
	var dir: float = signf(src.x - global_position.x)
	var push: float = def.pf("guard_push_px", 80.0)
	var v := Vector2(dir * push / 0.2, 0.0)
	var s: Node = info.source
	if s != null and is_instance_valid(s):
		if s.has_method(&"apply_knockback"):
			s.call(&"apply_knockback", v)
		elif s is CharacterBody2D:
			(s as CharacterBody2D).velocity.x = v.x
	_spawn_world(EnemyFx.spark(src.lerp(global_position, 0.5) + Vector2(0, -def.body_size.y * 0.6), P.CANDLE, 6))


func _on_health_changed(hp: int, max_hp: int) -> void:
	overlay.hp = hp
	overlay.max_hp = max_hp


# --- Brain events -------------------------------------------------------------------

func _on_state_changed(_from: EnemyBrain.State, to: EnemyBrain.State) -> void:
	match to:
		EnemyBrain.State.PHASE_SHIFT:
			hurtbox.invulnerable = true
			visual.flash(P.CANDLE, 0.25)
			var chest: Vector2 = global_position + Vector2(0.0, -def.body_size.y * 0.55)
			_spawn_world(EnemyFx.shockwave(chest, maxf(def.body_size.x, def.body_size.y) * 1.6, tune.f("phase_shift_s") * 0.6))
			_spawn_world(EnemyFx.burst(chest, def.body_size * 0.8))
			ctx.emit_bus(&"camera_shake_requested", [5.0, 0.5])
			ctx.play_cue(StringName("boss_phase_" + enemy_id))
		EnemyBrain.State.DAZED:
			visual.flash(P.GOLD, 0.24)
			hurtbox.invulnerable = false
		EnemyBrain.State.INTRO:
			hurtbox.invulnerable = true
		_:
			hurtbox.invulnerable = false


func _on_attack_started(a: EnemyAttack, tell_s: float) -> void:
	visual.flash_frames(P.CANDLE, tune.i("tell_flash_frames"))
	telegraph.begin(tell_s, a.save_stat)
	ctx.play_cue(StringName(String(a.params.get("tell_cue", "tell_" + enemy_id + "_" + a.id))))
	if bool(ctx.flags.get("pip_ally", false)) and bool(def.param("final_hand", false)) and a.is_save():
		var lead: float = tell_s - def.pf("assist_chime_s", 0.3)
		ctx.play_cue(&"pip_chime")
		_spawn_world(EnemyFx.chime(global_position + Vector2(0, -def.body_size.y - 30.0), maxf(0.1, lead)))
	var act: EnemyAction = EnemyActions.create(a.kind)
	act.setup(self, a)
	_actions.append(act)
	_current_action = act
	_spawn_world(act)
	act.begin_tell(tell_s)
	telegraphed.emit(self, a, tell_s)


func _on_attack_released(_a: EnemyAttack) -> void:
	telegraph.end()
	if _current_action != null:
		_current_action.release()


func _on_attack_finished(_a: EnemyAttack) -> void:
	if _current_action != null:
		_current_action.finish()
		_current_action = null


func _on_attack_cancelled(_a: EnemyAttack) -> void:
	telegraph.end()
	if _current_action != null:
		_current_action.cancel()
		_current_action = null


## Called by an action when it leaves the world.
func action_done(a: EnemyAction) -> void:
	_actions.erase(a)
	if _current_action == a:
		_current_action = null


func _on_action_requested(action: StringName, args: Dictionary) -> void:
	match action:
		&"teleport":
			var to: Vector2 = args.get("to", global_position)
			_spawn_world(EnemyFx.puff(global_position + Vector2(0, -def.body_size.y * 0.5), P.ARCANE_LIGHT))
			global_position = to
			velocity = Vector2.ZERO
			_spawn_world(EnemyFx.puff(global_position + Vector2(0, -def.body_size.y * 0.5), P.ARCANE_LIGHT))
		&"rise":
			health.heal(roundi(float(health.max_hp) * def.pf("rise_hp_pct", 0.4)) - health.hp)
			visual.flash(P.TEAL[5], 0.2)
			rose.emit(self)
		&"summon":
			summon(String(args.get("enemy", "")), int(args.get("count", 1)))
		&"clear_projectiles":
			clear_projectiles()
		&"dazed":
			ctx.play_cue(&"boss_dazed")


func _on_phase_changed(p: int) -> void:
	phase_changed.emit(p)


# --- Services for actions ------------------------------------------------------------

## Adds [param node] to the room's world layer.
func _spawn_world(node: Node) -> void:
	var parent: Node = ctx.spawn_parent if ctx.spawn_parent != null and is_instance_valid(ctx.spawn_parent) else get_parent()
	if parent != null:
		parent.add_child(node)
		# Floor markers and patches sit under every body and projectile by
		# tree order, not z_index, so the room's own backdrop stays behind them.
		if node is EnemyAction or node is HazardPatch:
			parent.move_child(node, 0)


## Public: adds an effect or projectile to the world layer.
func spawn_world(node: Node) -> void:
	_spawn_world(node)


## The target's feet, or the body's own position without a target.
func target_feet() -> Vector2:
	return target.global_position if target != null and is_instance_valid(target) else global_position


## The target's [Hurtbox], or null.
func target_hurtbox() -> Hurtbox:
	return _target_hurtbox if _target_hurtbox != null and is_instance_valid(_target_hurtbox) else null


## Delivers [param attack]'s hit to the target if it is not invulnerable,
## rolling its saving throw first (d20 R6: no save while invulnerable).
## [param damage] < 0 uses the attack's damage. Returns the damage sent
## (-1 when nothing was sent).
func strike(attack: EnemyAttack, damage: int = -1, knockback: Vector2 = Vector2.ZERO, tags: Array[StringName] = []) -> int:
	var hb: Hurtbox = target_hurtbox()
	if hb == null or hb.invulnerable or not senses.target_alive:
		return -1
	var dmg: int = attack.damage if damage < 0 else damage
	last_save_success = false
	if attack.is_save():
		var r: RollResult = roll_save(attack.save_stat, attack.save_dc, 0, attack.on_save)
		if attack.on_save == &"half" and not r.success:
			dmg = EnemyScaling.cap_save_damage(dmg, tune.hp_exp(def.act, bool(def.param("final_hand", false))), tune.f("save_damage_cap"))
		dmg = EnemyScaling.save_damage(dmg, r.success, attack.on_save, attack.save_success_damage)
		if attack.on_save == &"negate" and r.success:
			return 0
	var info := make_hit(dmg, knockback, tags)
	hb.receive(info)
	return dmg


## A [HitInfo] from this enemy.
func make_hit(damage: int, knockback: Vector2, tags: Array[StringName] = []) -> HitInfo:
	var info := HitInfo.new()
	info.team = &"enemy"
	info.damage = damage
	info.source = self
	info.knockback = knockback
	info.tags = tags
	return info


## Rolls a saving throw for the target (d20 R6, F5) at the act's DC, or at
## [param fixed_dc] when given (Last Wager). Shows the pop-up (R10).
func roll_save(stat: StringName, base_dc: int, fixed_dc: int = 0, on_save: StringName = &"half") -> RollResult:
	var dc: int = fixed_dc if fixed_dc > 0 else EnemyScaling.save_dc(base_dc, def.act, tune.i("save_dc_step"), tune.i("save_dc_max"))
	var sit: int = int(ctx.save_situational.get(enemy_id, 0))
	var r: RollResult = ctx.roll_save(stat, dc, sit, on_save, target_feet() + Vector2(0, -64), tune.f("save_popup_s"))
	last_save_success = r.success
	return r


## Spawns up to [param count] of [param summon_id] next to this enemy as
## [code]no_xp[/code] summons sharing the room context.
func summon(summon_id: String, count: int) -> void:
	if summon_id == "" or db == null:
		return
	var a: EnemyAttack = brain.current
	var cap: int = brain._summon_cap(a) if a != null and a.kind == &"summon" else count
	var alive: int = senses.summons_alive
	var n: int = mini(count, maxi(0, cap - alive)) if a != null and a.kind == &"summon" else count
	for k: int in n:
		var group: Array[EnemyBody] = EnemyFactory.create_group(summon_id, def.act, db, streams, {"no_xp": true, "tale": ctx.tale}, ctx)
		for s: EnemyBody in group:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var x: float = clampf(global_position.x + side * (60.0 + 30.0 * float(k)), ctx.arena.position.x + 24.0, ctx.arena.end.x - 24.0)
			s.position = Vector2(x, ctx.arena.end.y if String(s.def.param("move", "")) != "flyer" else global_position.y - 120.0)
			s.is_summon = true
			s.set_target(target)
			summons.append(s)
			_spawn_world(s)
			summoned.emit(s)


## Removes every live enemy projectile of the room (boss PHASE_SHIFT).
func clear_projectiles() -> void:
	for p: Node in ctx.projectiles.duplicate():
		if is_instance_valid(p) and p.has_method(&"pop"):
			p.call(&"pop")


## Requests a camera shake through the bus.
func shake(amplitude: float, seconds: float) -> void:
	ctx.emit_bus(&"camera_shake_requested", [amplitude, seconds])


## Shows the hitbox [param box] at [param offset] (facing right) live for [param seconds].
func swing(box: Vector2, offset: Vector2, info: HitInfo, seconds: float) -> void:
	(_hit_shape.shape as RectangleShape2D).size = box
	_hit_shape.position = offset
	hitbox.activate(info, seconds)


## Ends a live hitbox early.
func stop_swing() -> void:
	hitbox.deactivate()


# --- Death ---------------------------------------------------------------------------

func _on_died() -> void:
	if _dead:
		return
	_dead = true
	brain.kill()
	telegraph.end()
	for a: EnemyAction in _actions.duplicate():
		a.cancel()
	_actions.clear()
	_current_action = null
	hitbox.deactivate()
	hurtbox.set_deferred(&"monitorable", false)
	collision_layer = 0
	visual.visible = true
	visual.play(&"death")
	visual.flash(P.CANDLE, tune.f("flash_s"))
	overlay.show_bar = false
	overlay.crest = false
	overlay.dazed = false
	overlay.ripples = false
	if _particles != null:
		_particles.emitting = false
	ctx.play_cue(StringName("death_" + enemy_id))
	if collected_gold > 0 and ctx.gold_returner.is_valid():
		ctx.gold_returner.call(collected_gold)
		collected_gold = 0
	var patch: Variant = def.param("death_patch", null)
	if patch is Dictionary:
		_spawn_world(HazardPatch.make(self, patch, Vector2(global_position.x, ctx.arena.end.y if is_on_floor() else global_position.y)))
	if is_boss:
		shake(6.0, 0.6)
		for s: EnemyBody in summons:
			if is_instance_valid(s) and not s.is_dead():
				s.collapse()
	killed.emit(self)


## Instant death without rewards (summons when their boss falls).
func collapse() -> void:
	if _dead:
		return
	xp_value = 0
	gold_value = 0
	health.apply(health.hp)


func _tick_death(d: float) -> void:
	_death_t += d
	velocity.x = move_toward(velocity.x, 0.0, tune.f("stagger_friction") * d)
	velocity.y = minf(velocity.y + tune.f("gravity") * d, tune.f("max_fall"))
	move_and_slide()
	visual.tick(d)
	overlay.tick(d)
	if bool(def.param("never_killed", false)):
		return
	var hold: float = tune.f("death_hold_s")
	if _death_t > hold:
		var k: float = (_death_t - hold) / tune.f("death_dissolve_s")
		visual.set_dissolve(k)
		if k >= 1.0:
			queue_free()
	if _death_t > hold and not _burst_done:
		_burst_done = true
		_spawn_world(EnemyFx.burst(global_position + Vector2(0, -def.body_size.y * 0.5), def.body_size))

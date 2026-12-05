class_name PlayerBody
extends CharacterBody2D
## The Newcomer (player-controller.md, combat.md, architecture 8.1). A thin
## view: [PlayerMotor] owns movement and the state machine, [AttackRunner]
## the swing phases, [DamageCalc] the maths, [D20] the rolls, [SpellCaster]
## mana and spells, [CombatClock] hit-stop, [HitFeedback] the stop and shake
## requests. This node wires them to physics, hitboxes, art and the run.
##
## CONTRACT: [member health], [member mana], signals [signal died],
## [signal hp_changed], [signal mana_changed] and [method setup]. Origin at the feet.
##
## Usage (a room composition root):
## [codeblock]
## var player: PlayerBody = preload("res://src/gameplay/player/player.tscn").instantiate()
## add_child(player)
## player.setup(RunState.data, GameData.db, Rng.streams, RunState.flow.combat_mods())
## player.died.connect(func() -> void: RunState.flow.player_died())
## [/codeblock]

## Emitted [code]death_delay[/code] seconds after HP reached 0 (R12).
signal died
signal hp_changed(hp: int, max_hp: int)
signal mana_changed(mana: int, max_mana: int)
## Touched the floor after airtime; [param fall_px] is the drop height.
signal landed(fall_px: float)
signal jumped(double: bool)
signal dashed(air: bool)
## A swing started ([param move_id] e.g. &"light_2", &"heavy").
signal attacked(move_id: StringName)
## A spell completed and spent its mana.
signal spell_cast(spell_id: String)
## Motor state changed; [param state] is [method PlayerMotor.state_name].
signal state_changed(state: StringName)
## Ward absorb left (0 when it breaks or expires).
signal ward_changed(absorb_left: int)
## One of our hits landed on [param target] (relics, tutorials, stats).
signal hit_dealt(target: Hurtbox, info: HitInfo)

const ENTITY_ID: String = "newcomer"

## Health (CONTRACT). Built by [method setup].
var health: Health = null
## Current mana (CONTRACT).
var mana: int:
	get:
		return caster.mana if caster != null else 0
## Hub mode (player-controller.md R13b): attack, heavy, cast and dash ignored.
var hub_mode: bool = false:
	set(value):
		hub_mode = value
		if motor != null:
			motor.hub_mode = value
## False stops reading the InputMap (cutscenes, debug autoplay).
var input_enabled: bool = true
## Debug and autoplay: when set, read instead of the InputMap.
var scripted_input: PlayerInputFrame = null
## Shows damage numbers over hits (hud-and-menus.md setting, off by default).
var show_damage_numbers: bool = false

var run: RunData = null
var db: GameDb = null
var streams: RngStreams = null
var mods: Dictionary = {}
var params: PlayerParams = null
var motor: PlayerMotor = null
var runner: AttackRunner = null
var calc: DamageCalc = null
var d20: D20 = null
var clock: CombatClock = null
var feedback: HitFeedback = null
var caster: SpellCaster = null
var weapon: Dictionary = {}
var weapon_traits: Dictionary = {}
## The relic and perk hook receiver; defaults to [code]RunState.flow[/code].
var flow: RunFlow = null
## Signal hub for hit-stop, shake and roll presentation; defaults to [code]Bus[/code].
var bus: Object = null
## [code]func(key: String, fallback: Variant) -> Variant[/code] settings reader.
var settings_lookup: Callable = Callable()
## [code]func(cue: StringName) -> void[/code]; defaults to AudioDirector.play_sfx.
var sfx: Callable = Callable()

var ward_left: int = 0
var ward_time: float = 0.0
## Last floor position held for pit_safe_hold_s (pit respawn).
var last_safe_position: Vector2 = Vector2.ZERO

var frame := PlayerInputFrame.new()
var _swing_info: HitInfo = null
var _swing_presented: bool = false
var _pending_death: bool = false
var _safe_t: float = 0.0
var _air_top_y: float = 0.0
var _was_on_floor: bool = true
var _blink_t: float = 0.0
var _ghost_t: float = 0.0
var _wired: bool = false
var _setup_done: bool = false

@onready var visual: PlayerAnimator = $Visual
@onready var body_shape: CollisionShape2D = $Body
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var attack_pivot: Node2D = $AttackPivot
@onready var hitbox: Hitbox = $AttackPivot/Hitbox
@onready var hit_front: CollisionShape2D = $AttackPivot/Hitbox/Front
@onready var hit_back: CollisionShape2D = $AttackPivot/Hitbox/Back
@onready var nova: Hitbox = $Nova
@onready var interact_sensor: Area2D = $InteractSensor
@onready var fx: CombatFx = $Fx


func _ready() -> void:
	collision_layer = PhysicsLayers.PLAYER_BODY
	collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
	hurtbox.collision_layer = PhysicsLayers.PLAYER_HURTBOX
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.team = &"player"
	hitbox.collision_layer = PhysicsLayers.PLAYER_HITBOX
	hitbox.collision_mask = PhysicsLayers.ENEMY_HURTBOX | PhysicsLayers.ENEMY_HITBOX
	hitbox.cuts_projectiles = true
	nova.collision_layer = PhysicsLayers.PLAYER_HITBOX
	nova.collision_mask = PhysicsLayers.ENEMY_HURTBOX
	interact_sensor.collision_layer = 0
	interact_sensor.collision_mask = PhysicsLayers.INTERACTABLE | PhysicsLayers.PICKUP | PhysicsLayers.CAMERA_ZONE
	hurtbox.hurt.connect(_on_hurt)
	hitbox.landed.connect(_on_hit_landed)
	hitbox.projectile_cut.connect(_on_projectile_cut)
	nova.landed.connect(_on_hit_landed)
	if bus == null:
		bus = Bus
	if flow == null:
		flow = RunState.flow
	if not settings_lookup.is_valid():
		settings_lookup = func(key: String, fallback: Variant) -> Variant: return Profile.data.get_setting(key, fallback)
	if not sfx.is_valid():
		sfx = func(cue: StringName) -> void: AudioDirector.play_sfx(cue)
	fx.rng = Rng.streams.cosmetic() if Rng.streams != null else null
	visual.build(ENTITY_ID)
	_wired = true
	if _setup_done:
		_apply_setup()
	if not Bus.data_reloaded.is_connected(_on_data_reloaded):
		Bus.data_reloaded.connect(_on_data_reloaded)


func _exit_tree() -> void:
	if clock != null:
		clock.unbind(bus)


## CONTRACT: builds every system from the run, data, streams and the run's
## combat mods ([code]RunState.flow.combat_mods()[/code]). Safe before or
## after the node enters the tree.
func setup(p_run: RunData, p_db: GameDb, p_streams: RngStreams, p_mods: Dictionary) -> void:
	run = p_run if p_run != null else RunData.new()
	db = p_db
	streams = p_streams
	mods = p_mods.duplicate(true)
	_setup_done = true
	if _wired:
		_apply_setup()


## Replaces the combat mods mid-room (level up, relic gained) and recomputes
## max HP, mana, dash and crit numbers.
func refresh_mods(p_mods: Dictionary) -> void:
	mods = p_mods.duplicate(true)
	if motor == null:
		return
	_apply_stats()
	caster.configure(caster.spell_id, mods, weapon)
	var max_hp: int = _max_hp()
	if max_hp != health.max_hp:
		health.set_max(max_hp)


## Equips [param weapon_id] at [param tier] (swap or forge); cancels any swing.
func equip_weapon(weapon_id: String, tier: int = 0) -> void:
	run.weapon_id = weapon_id
	run.weapon_tier = tier
	_load_weapon()
	caster.configure(caster.spell_id, mods, weapon)


## Equips the spell [param spell_id] ("" clears the slot).
func equip_spell(spell_id: String) -> void:
	run.spell_id = spell_id
	caster.configure(spell_id, mods, weapon)


## Locks or unlocks control without pausing the tree (R13).
func set_locked(value: bool) -> void:
	if motor != null:
		motor.set_locked(value)
		frame.clear()
		motor.clear_buffers()


## Pit fall (player-controller.md edge case): 10% max HP (can kill), respawn
## at the last floor position held 0.5 s, 0.8 s invulnerable.
func fall_out() -> void:
	if motor == null or health.is_dead():
		return
	var dmg: int = maxi(1, roundi(health.max_hp * params.pit_damage_pct))
	global_position = last_safe_position
	velocity = Vector2.ZERO
	motor.velocity = Vector2.ZERO
	motor.grant_invuln(params.pit_invuln)
	_apply_damage_to_hp(dmg, null)


## True while hits are ignored.
func is_invulnerable() -> bool:
	return motor != null and motor.is_invulnerable()


## Current facing, +1 right or -1 left.
func facing() -> int:
	return motor.facing if motor != null else 1


func _apply_setup() -> void:
	params = PlayerParams.from_db(db)
	for line: String in params.check() + PlayerParams.check_raw(db.balance("player")):
		push_error(line)
	calc = DamageCalc.new(db)
	if clock != null:
		clock.unbind(bus)
	clock = CombatClock.new(db.balance_float("combat", "stop_cap", 0.30))
	clock.bind(bus)
	hitbox.clock = clock
	nova.clock = clock
	d20 = D20.new(streams)
	d20.configure(db.balance("d20"))
	d20.use_pity_store(run.pity)
	runner = AttackRunner.new()
	motor = PlayerMotor.new(params, runner)
	motor.hub_mode = hub_mode
	motor.state_changed.connect(_on_state_changed)
	feedback = HitFeedback.new(db, bus, settings_lookup)
	caster = SpellCaster.new(db, calc)
	caster.mana_changed.connect(_on_mana_changed)
	caster.fizzled.connect(func(_id: String) -> void: _play(&"spell_fizzle"))
	fx.cfg = db.balance_value("combat", "fx", {})
	show_damage_numbers = bool(settings_lookup.call("damage_numbers", bool(fx.cfg.get("damage_numbers_default", false))))
	_load_weapon()
	_apply_stats()
	var max_hp: int = _max_hp()
	# A run whose hp was never set (fresh run, debug scene) starts full.
	var fresh: bool = run.hp <= 0
	health = Health.new(max_hp, max_hp if fresh else run.hp)
	health.changed.connect(_on_health_changed)
	health.died.connect(_on_health_died)
	caster.mana = run.mana
	caster.configure(run.spell_id, mods, weapon)
	if fresh:
		caster.mana = caster.max_mana
	_sync_shapes()
	floor_snap_length = params.floor_snap_px
	last_safe_position = global_position
	hp_changed.emit(health.hp, health.max_hp)
	mana_changed.emit(caster.mana, caster.max_mana)


func _max_hp() -> int:
	var base: int = run.max_hp if run.max_hp > 0 else params.base_max_hp
	return maxi(1, base + int(mods.get("max_hp_bonus", 0)))


func _load_weapon() -> void:
	var id: String = run.weapon_id
	if id == "" or not db.has_entry(&"weapons", id):
		id = ""
		for w: Dictionary in db.pool(&"weapons"):
			if bool(w.get("starting", false)):
				id = String(w["id"])
				break
	weapon = db.weapon(id) if id != "" else {}
	weapon_traits = db.balance_value("combat", "weapon_traits." + id, {}) if id != "" else {}
	runner.load_weapon(weapon, weapon_traits)
	_swing_info = null
	if hitbox != null:
		hitbox.deactivate()
	motor.run_speed = float(weapon_traits.get("run_speed", params.run_speed))


func _apply_stats() -> void:
	params.apply_stats(calc.stat_mod(mods, &"finesse"), int(mods.get("light_feet", 0)), float(mods.get("dash_speed_bonus", 0.0)))


func _sync_shapes() -> void:
	var cap := CapsuleShape2D.new()
	cap.radius = params.body_size.x / 2.0
	cap.height = params.body_size.y
	body_shape.shape = cap
	body_shape.position = Vector2(0, -params.body_size.y / 2.0)
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = params.body_size
	var hs: CollisionShape2D = hurtbox.get_node(^"Shape") as CollisionShape2D
	hs.shape = hurt_rect
	hs.position = Vector2(0, -params.body_size.y / 2.0)


# ---------------------------------------------------------------- tick

func _physics_process(delta: float) -> void:
	if motor == null:
		return
	if scripted_input != null:
		_copy_scripted()
	elif input_enabled:
		frame.read_actions()
	var dt: float = clock.advance(delta)
	var frozen: bool = clock.is_stopped()
	_tick_ward(dt)
	caster.regen(dt)
	if frozen:
		hurtbox.invulnerable = motor.is_invulnerable()
		visual.update_visual(motor, runner, delta, true, false)
		return
	if _pending_death:
		_pending_death = false
		motor.die()
	motor.cast_available = caster.can_cast()
	motor.cast_time = caster.cast_time()
	if frame.cast_pressed and caster.has_spell() and not caster.can_cast() and not hub_mode:
		_play(&"spell_fizzle")
	var on_floor: bool = is_on_floor()
	var ev: int = motor.step(frame, on_floor, on_floor and _standing_on_one_way(), dt)
	frame.consume()
	_handle_events(ev)
	velocity = motor.move_velocity
	move_and_slide()
	motor.absorb_collision(velocity)
	_after_move(dt)
	hurtbox.invulnerable = motor.is_invulnerable()
	attack_pivot.scale.x = float(motor.facing)
	_update_blink(dt)
	visual.update_visual(motor, runner, delta, false, _blink_hidden())
	_spawn_dash_ghosts(dt)
	_sync_run()


func _copy_scripted() -> void:
	var s: PlayerInputFrame = scripted_input
	frame.move_x = s.move_x
	frame.down = s.down
	frame.jump_held = s.jump_held
	frame.jump_pressed = frame.jump_pressed or s.jump_pressed
	frame.jump_released = frame.jump_released or s.jump_released
	frame.attack_pressed = frame.attack_pressed or s.attack_pressed
	frame.heavy_pressed = frame.heavy_pressed or s.heavy_pressed
	frame.dash_pressed = frame.dash_pressed or s.dash_pressed
	frame.cast_pressed = frame.cast_pressed or s.cast_pressed
	frame.drop_pressed = frame.drop_pressed or s.drop_pressed
	s.consume()


func _handle_events(ev: int) -> void:
	if ev == 0:
		return
	if ev & PlayerMotor.EV_DROP_STARTED:
		set_collision_mask_value(PhysicsLayers.BIT_WORLD_ONEWAY, false)
		position.y += params.drop_nudge_px
	if ev & PlayerMotor.EV_DROP_ENDED:
		set_collision_mask_value(PhysicsLayers.BIT_WORLD_ONEWAY, true)
	if ev & PlayerMotor.EV_JUMPED:
		jumped.emit(false)
		fx.dust(global_position, -motor.facing)
		_play(&"player_jump")
	if ev & PlayerMotor.EV_DOUBLE_JUMPED:
		jumped.emit(true)
		visual.restart()
		fx.puff(global_position + Vector2(0, -4), CombatPalette.CANDLE * Color(1, 1, 1, 0.5), 14.0)
		fx.ring(global_position + Vector2(0, -2), 18.0, CombatPalette.BONE, 0.25)
		_play(&"player_double_jump")
	if ev & (PlayerMotor.EV_ROLLED | PlayerMotor.EV_AIR_DASHED):
		var air: bool = (ev & PlayerMotor.EV_AIR_DASHED) != 0
		dashed.emit(air)
		hitbox.deactivate()
		_swing_info = null
		fx.dust(global_position + Vector2(-motor.facing * 12, 0), motor.facing)
		_ghost_t = 0.0
		_play(&"player_air_dash" if air else &"player_roll")
	if ev & (PlayerMotor.EV_ATTACK_RECOVERY | PlayerMotor.EV_ATTACK_ENDED):
		if not runner.is_active():
			hitbox.deactivate()
	if ev & PlayerMotor.EV_ATTACK_STARTED:
		_prepare_swing()
	if ev & PlayerMotor.EV_ATTACK_ACTIVE:
		_begin_swing()
	if ev & PlayerMotor.EV_CAST_STARTED:
		_play(&"cast_start")
		fx.puff(global_position + Vector2(motor.facing * 14, -30), CombatPalette.ARCANE_LIGHT * Color(1, 1, 1, 0.6), 8.0, 0.25)
	if ev & PlayerMotor.EV_CAST_DONE:
		_fire_spell()
	if ev & PlayerMotor.EV_DIED:
		died.emit()


func _after_move(dt: float) -> void:
	var on_floor: bool = is_on_floor()
	if on_floor:
		if not _was_on_floor:
			var fall_px: float = global_position.y - _air_top_y
			landed.emit(fall_px)
			if fall_px > params.landing_dust_fall_px:
				fx.dust(global_position, 0)
				_play(&"player_land")
		_safe_t += dt
		if _safe_t >= params.pit_safe_hold_s:
			last_safe_position = global_position
	else:
		if _was_on_floor:
			_air_top_y = global_position.y
		_air_top_y = minf(_air_top_y, global_position.y)
		_safe_t = 0.0
	_was_on_floor = on_floor


func _standing_on_one_way() -> bool:
	for i: int in get_slide_collision_count():
		var c: KinematicCollision2D = get_slide_collision(i)
		if c.get_normal().y < -0.5:
			var layer: int = PhysicsServer2D.body_get_collision_layer(c.get_collider_rid())
			if layer & PhysicsLayers.WORLD_ONEWAY and not (layer & PhysicsLayers.WORLD_SOLID):
				return true
	return false


func _update_blink(dt: float) -> void:
	if motor.invuln > 0.0 and motor.state != PlayerMotor.State.DEAD:
		_blink_t += dt
	else:
		_blink_t = 0.0


func _blink_hidden() -> bool:
	# R11: hidden every other 60 ms while invulnerable, except while rolling.
	if motor.invuln <= 0.0 or motor.rolling or motor.state == PlayerMotor.State.AIR_DASH or motor.state == PlayerMotor.State.DEAD:
		return false
	return int(_blink_t / maxf(params.hurt_blink_s, 0.001)) % 2 == 1


func _spawn_dash_ghosts(dt: float) -> void:
	if motor.state != PlayerMotor.State.ROLL and motor.state != PlayerMotor.State.AIR_DASH:
		return
	_ghost_t -= dt
	if _ghost_t > 0.0:
		return
	_ghost_t = float(fx.cfg.get("ghost_interval_s", 0.035))
	var tint: Color = CombatPalette.FROST if motor.state == PlayerMotor.State.AIR_DASH else CombatPalette.STRAW
	tint.a = 0.55
	fx.ghost(visual.current_texture(), global_position, visual.sprite_offset(), motor.facing < 0, tint, 0.16)


func _sync_run() -> void:
	if run == null:
		return
	run.hp = health.hp
	run.mana = caster.mana


# ---------------------------------------------------------------- swings

func _prepare_swing() -> void:
	var m: AttackMove = runner.move
	if m == null:
		return
	var front := RectangleShape2D.new()
	front.size = m.size
	hit_front.shape = front
	hit_front.position = m.offset
	hit_back.disabled = not m.both_sides
	if m.both_sides:
		var back := RectangleShape2D.new()
		back.size = m.size
		hit_back.shape = back
		hit_back.position = Vector2(-m.offset.x, m.offset.y)
	attacked.emit(m.id)
	_play(StringName("swing_" + runner.weapon_id))


## R4: one d20 per swing, rolled on the first active frame; the HitInfo is
## built once and applies to every target the swing hits.
func _begin_swing() -> void:
	var m: AttackMove = runner.move
	if m == null:
		return
	var widening: int = int(weapon.get("crit_range_bonus", 0))
	var roll_out_window: float = float(weapon_traits.get("roll_out_window_s", -1.0))
	if roll_out_window >= 0.0 and not m.is_heavy and motor.since_roll_end <= roll_out_window + m.startup:
		widening += int(weapon_traits.get("roll_out_crit_bonus", 0))
	var roll: RollResult = d20.roll_attack(RollModifiers.attack_mods(mods, widening, db.balance("d20")))
	var adj: Dictionary = _notify(&"on_attack_roll", {"natural": roll.natural, "crit": roll.is_crit, "fumble": roll.is_fumble, "move_id": m.id, "weapon_id": runner.weapon_id, "roll": roll})
	var info := HitInfo.new()
	info.source = self
	info.team = &"player"
	info.roll = roll
	info.is_crit = roll.is_crit
	info.is_fumble = roll.is_fumble
	info.move_id = m.id
	info.swing_id = runner.swing_id
	var s: float = calc.stat_scale(weapon.get("scaling", {}), calc.stat_mod(mods, &"might"), calc.stat_mod(mods, &"finesse"), calc.stat_mod(mods, &"wits"), m.is_heavy)
	var p: float = calc.bonus_pct(mods, float(adj.get("damage_pct", 0.0)))
	info.raw_damage = calc.outgoing_raw(m.damage, s, p, run.weapon_tier, calc.roll_factor(roll, mods))
	info.damage = calc.clamp_damage(info.raw_damage)
	info.knockback = calc.knockback(m.knock, roll, motor.facing)
	info.can_stagger = not roll.is_fumble
	info.poise_damage = calc.poise_points(m.damage, m.is_heavy, roll)
	info.hit_stop_s = m.hit_stop
	info.shake = m.shake
	info.stagger_base = db.balance_float("combat", "stagger_base", 0.22)
	info.stagger_per_knock = db.balance_float("combat", "stagger_per_knock", 2800.0)
	info.tags = [&"melee", &"heavy" if m.is_heavy else &"light", StringName(runner.weapon_id)]
	if m.is_pogo:
		info.tags.append(&"pogo")
	_swing_info = info
	_swing_presented = false
	hitbox.activate(info, m.active + 1.0 / float(Engine.physics_ticks_per_second))


func _on_hit_landed(target: Hurtbox, info: HitInfo) -> void:
	var at: Vector2 = _impact_point(target)
	_land_feedback(target, info, at)
	if info.has_tag(&"pogo") and not info.is_fumble:
		motor.pogo_bounce(float(weapon_traits.get("pogo_bounce_velocity", params.double_jump_velocity)), bool(weapon_traits.get("pogo_refreshes_double_jump", true)))
	if info.has_tag(&"melee"):
		var per_hit: int = int(weapon_traits.get("mana_per_hit", 0))
		if per_hit > 0:
			caster.add_mana(per_hit)


func _land_feedback(target: Hurtbox, info: HitInfo, at: Vector2) -> void:
	feedback.on_outgoing(info)
	var dir: int = 1 if at.x >= global_position.x else -1
	var buffed: bool = float(mods.get("damage_pct", 0.0)) > 0.0 or float(mods.get("damage_mult", 1.0)) > 1.0
	fx.spark(at, HitFeedback.spark_style(info, buffed), dir)
	if show_damage_numbers:
		fx.number(at + Vector2(dir * 10, -8), info.damage_for(1.0), info.is_crit, info.is_fumble)
	if info.roll != null and not _swing_presented_for(info):
		_present_roll(info.roll, at)
	_play(&"crit_ring" if info.is_crit else (&"fumble_clunk" if info.is_fumble else StringName("hit_" + runner.weapon_id)))
	var ctx: Dictionary = {"target": target.owner if target.owner != null else target.get_parent(), "damage": info.damage, "crit": info.is_crit,
		"fumble": info.is_fumble, "move_id": info.move_id, "weapon_id": runner.weapon_id, "element": info.element}
	_apply_adjustments(_notify(&"on_hit", ctx))
	if info.is_crit:
		_apply_adjustments(_notify(&"on_crit", ctx))
	hit_dealt.emit(target, info)


func _swing_presented_for(info: HitInfo) -> bool:
	if info == _swing_info:
		if _swing_presented:
			return true
		_swing_presented = true
	return false


func _present_roll(roll: RollResult, at: Vector2) -> void:
	if not (roll.is_crit or roll.is_fumble):
		return
	if bus != null:
		bus.emit_signal(&"roll_presented", roll)
	if bool(fx.cfg.get("world_roll_text", true)):
		var text: String = HitFeedback.roll_text(roll)
		if roll.is_crit:
			fx.word(at + Vector2(0, -40), text, CombatPalette.GOLD, 1)
		else:
			fx.word(at + Vector2(0, -36), text, CombatPalette.PEWTER, 1)


func _on_projectile_cut(projectile: Area2D) -> void:
	fx.spark(projectile.global_position, HitFeedback.STYLE_BUFFED, motor.facing)
	_play(&"arrow_tink")


## Centre of the overlap between the swing and the target's hurtbox, so the
## spark lands where the blade meets the body.
func _impact_point(target: Hurtbox) -> Vector2:
	var centre: Vector2 = _hurtbox_centre(target)
	var target_rect: Rect2 = _shape_rect(target)
	var swing_rect: Rect2 = _shape_rect_of(hit_front)
	if target_rect.has_area() and swing_rect.has_area() and target_rect.intersects(swing_rect):
		return target_rect.intersection(swing_rect).get_center().round()
	return centre


func _shape_rect(area: Area2D) -> Rect2:
	for c: Node in area.get_children():
		if c is CollisionShape2D:
			return _shape_rect_of(c as CollisionShape2D)
	return Rect2()


func _shape_rect_of(cs: CollisionShape2D) -> Rect2:
	var rect_shape: RectangleShape2D = cs.shape as RectangleShape2D
	if rect_shape == null:
		return Rect2()
	var size: Vector2 = rect_shape.size * cs.global_scale.abs()
	return Rect2(cs.global_position - size / 2.0, size)


func _hurtbox_centre(target: Hurtbox) -> Vector2:
	for c: Node in target.get_children():
		if c is CollisionShape2D:
			return (c as CollisionShape2D).global_position
	return target.global_position


# ---------------------------------------------------------------- spells

func _fire_spell() -> void:
	if not caster.spend():
		return
	var e: Dictionary = caster.effect()
	var chest := global_position + Vector2(0, -params.body_size.y * 0.6)
	match caster.kind():
		SpellCaster.KIND_PROJECTILE:
			var roll: RollResult = d20.roll_attack(RollModifiers.attack_mods(mods, 0, db.balance("d20")))
			var info: HitInfo = caster.build_hit(roll, motor.facing, self)
			info.hit_stop_s = db.balance_float("combat", "spell_hit_stop_s", 0.06)
			info.shake = db.balance_float("combat", "spell_shake", 2.0)
			var bolt: SpellProjectile = SpellProjectile.create(info, Vector2(motor.facing * float(e.get("speed", 600.0)), 0.0), float(e.get("radius", 16.0)), float(e.get("life_s", 1.5)))
			bolt.clock = clock
			bolt.global_position = chest + Vector2(motor.facing * 18, 0)
			bolt.hit_landed.connect(func(t: Hurtbox, i: HitInfo, at: Vector2) -> void: _land_feedback(t, i, at))
			bolt.expired.connect(func(at: Vector2) -> void: fx.puff(at, CombatPalette.FLAME * Color(1, 1, 1, 0.7), 10.0))
			var host: Node = get_parent() if get_parent() != null else self
			host.add_child(bolt)
		SpellCaster.KIND_NOVA:
			var nroll: RollResult = d20.roll_attack(RollModifiers.attack_mods(mods, 0, db.balance("d20")))
			var ninfo: HitInfo = caster.build_hit(nroll, motor.facing, self)
			var circle := CircleShape2D.new()
			circle.radius = float(e.get("radius", 112.0))
			(nova.get_node(^"Shape") as CollisionShape2D).shape = circle
			nova.activate(ninfo, 0.1)
			fx.ring(global_position + Vector2(0, -params.body_size.y / 2.0), circle.radius, CombatPalette.ICE, 0.4, CombatPalette.FROST)
			fx.burst(global_position + Vector2(0, -24), 14, [CombatPalette.ICE, CombatPalette.FROST, CombatPalette.DAMP], 260.0)
			feedback.request(db.balance_float("combat", "nova_stop_s", 0.05), db.balance_float("combat", "nova_shake", 3.0))
		SpellCaster.KIND_WARD:
			ward_left = caster.ward_absorb()
			ward_time = float(e.get("duration_s", 5.0))
			ward_changed.emit(ward_left)
			fx.ring(global_position + Vector2(0, -24), 30.0, CombatPalette.HONEY, 0.35, CombatPalette.STRAW)
		SpellCaster.KIND_BLINK:
			_blink(float(e.get("distance", 160.0)), float(e.get("invuln_s", 0.15)))
	spell_cast.emit(caster.spell_id)
	_play(StringName("cast_" + caster.spell_id))


func _blink(distance: float, invuln_s: float) -> void:
	var dir: float = signf(frame.move_x) if frame.move_x != 0.0 else float(motor.facing)
	var from: Vector2 = global_position
	var offset := Vector2(dir * distance, 0.0)
	var col: KinematicCollision2D = move_and_collide(offset, true)
	if col != null:
		offset = col.get_travel()
	fx.ghost(visual.current_texture(), from, visual.sprite_offset(), motor.facing < 0, CombatPalette.ARCANE, 0.3)
	fx.puff(from + Vector2(0, -24), CombatPalette.ARCANE * Color(1, 1, 1, 0.7), 16.0)
	global_position += offset
	fx.puff(global_position + Vector2(0, -24), CombatPalette.ARCANE_LIGHT * Color(1, 1, 1, 0.7), 12.0)
	motor.grant_invuln(invuln_s)


func _tick_ward(dt: float) -> void:
	if ward_left <= 0:
		return
	ward_time -= dt
	if ward_time <= 0.0:
		ward_left = 0
		ward_changed.emit(0)


# ---------------------------------------------------------------- damage in

func _on_hurt(info: HitInfo) -> void:
	if motor == null or motor.state == PlayerMotor.State.DEAD or motor.is_invulnerable():
		return
	var saved: bool = false
	if info.save_stat != &"":
		var stat_value: int = calc.stat_mod(mods, info.save_stat)
		var r: RollResult = d20.roll_save(info.save_stat, stat_value, info.save_dc, int(mods.get("save_bonus", 0)), RollModifiers.resolve_advantage(mods.get("advantage_sources", []), RollModifiers.CAT_SAVE))
		var outcome: String = ("NEGATE" if info.on_save == &"negate" else "HALF") if r.success else "FAIL"
		fx.word(global_position + Vector2(0, -params.body_size.y - 10), "SAVE %d VS %d: %s" % [r.total(), info.save_dc, outcome],
			CombatPalette.LICHEN if r.success else CombatPalette.EMBER_RED, 1, 8.0, db.balance_float("d20", "save_popup_s", 0.8))
		if r.success and info.on_save == &"negate":
			motor.grant_invuln(db.balance_float("combat", "ward_absorb_invuln_s", 0.4))
			hurtbox.invulnerable = true
			return
		saved = r.success
	var dmg: int = calc.incoming(info.damage, float(mods.get("damage_reduction", 0.0)), saved)
	if ward_left > 0:
		var absorbed: int = mini(ward_left, dmg)
		ward_left -= absorbed
		dmg -= absorbed
		ward_changed.emit(ward_left)
		fx.ring(global_position + Vector2(0, -24), 28.0, CombatPalette.STRAW, 0.25)
		if dmg <= 0:
			motor.grant_invuln(db.balance_float("combat", "ward_absorb_invuln_s", 0.4))
			hurtbox.invulnerable = true
			_play(&"ward_block")
			return
	_apply_damage_to_hp(dmg, info)


func _apply_damage_to_hp(dmg: int, info: HitInfo) -> void:
	var lethal: bool = dmg >= health.hp
	var adj: Dictionary = _notify(&"on_damaged", {"damage": dmg, "lethal": lethal, "attacker_id": info.attacker_id if info != null else "",
		"element": info.element if info != null else &"physical"})
	if lethal and bool(adj.get("prevent_death", false)):
		dmg = health.hp - 1
		motor.grant_invuln(float(adj.get("invuln_s", db.balance_float("combat", "last_stand_invuln_s", 1.0))))
	health.apply(dmg)
	hurtbox.invulnerable = true
	var src_x: float = info.source.global_position.x if info != null and info.source != null and is_instance_valid(info.source) else global_position.x - motor.facing
	var from_dir: int = 1 if global_position.x >= src_x else -1
	if not health.is_dead():
		motor.hurt(from_dir)
	feedback.on_player_hurt()
	visual.flash(CombatPalette.CANDLE * Color(1.6, 1.6, 1.6), 0.05)
	fx.puff(global_position + Vector2(0, -24), CombatPalette.EMBER_RED * Color(1, 1, 1, 0.8), 16.0)
	fx.number(global_position + Vector2(0, -params.body_size.y - 4), dmg, false, false, true)
	_play(&"player_hurt")
	_apply_adjustments(adj)


func _on_health_died() -> void:
	hurtbox.invulnerable = true
	if clock.is_stopped():
		_pending_death = true
	else:
		motor.die()


func _on_health_changed(hp: int, max_hp: int) -> void:
	hp_changed.emit(hp, max_hp)


func _on_mana_changed(value: int, max_value: int) -> void:
	mana_changed.emit(value, max_value)


func _on_state_changed(_from: PlayerMotor.State, to: PlayerMotor.State) -> void:
	if to != PlayerMotor.State.ATTACK:
		hitbox.deactivate()
	state_changed.emit(StringName(PlayerMotor.state_name(to)))


func _on_data_reloaded(_file: String) -> void:
	# Debug hot reload: rebuild the numbers, keep the live state (HP, mana, position).
	if db == null or motor == null or GameData.db == null:
		return
	db = GameData.db
	params = PlayerParams.from_db(db)
	motor.params = params
	_apply_stats()
	calc = DamageCalc.new(db)
	_load_weapon()
	caster.configure(caster.spell_id, mods, weapon)
	fx.cfg = db.balance_value("combat", "fx", {})


# ---------------------------------------------------------------- hooks

func _notify(event: StringName, ctx: Dictionary) -> Dictionary:
	if flow == null:
		return {}
	var out: Variant = flow.notify(event, ctx)
	return out if out is Dictionary else {}


func _apply_adjustments(adj: Dictionary) -> void:
	if adj.is_empty():
		return
	var heal: int = int(adj.get("heal", 0))
	if heal > 0 and not health.is_dead():
		health.heal(heal)
		fx.puff(global_position + Vector2(0, -24), CombatPalette.LICHEN * Color(1, 1, 1, 0.7), 14.0)
		fx.word(global_position + Vector2(0, -params.body_size.y - 6), "+%d" % heal, CombatPalette.LICHEN, 1, 8.0, 0.6)
	var mana_gain: int = int(adj.get("mana", 0))
	if mana_gain > 0:
		caster.add_mana(mana_gain)


func _play(cue: StringName) -> void:
	if sfx.is_valid():
		sfx.call(cue)

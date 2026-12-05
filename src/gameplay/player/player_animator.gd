class_name PlayerAnimator
extends Node2D
## The player's "Visual" node (architecture 8.1): picks the animation from
## the motor state and the current swing, flips by facing, times attack
## animations to the weapon's startup + active + recovery, pauses on hit-stop
## and blinks during hurt invulnerability. Uses [SpriteLibrary] art for the
## Newcomer with per-frame timings from sprite.json ([code]frame_ms[/code]);
## falls back to the procedural [PlayerPuppet] when no art exists.
## Non-looping animations hold their last frame.

const ENTITY_ID: String = "newcomer"
const FPS_BASE: float = 100.0
## Index of the one smear frame in each attack strip (art-bible.md 5.4: every
## melee swing has exactly one smear frame). Frames before it play across the
## startup, the smear holds for the active frames, the rest play across the
## recovery, so the art always matches the hitbox whatever the weapon timing.
const SMEAR_FRAME: Dictionary = {&"attack_1": 1, &"attack_2": 1, &"attack_3": 1, &"heavy": 2}

var sprite: AnimatedSprite2D = null
var puppet: PlayerPuppet = null
var current: StringName = &""
var _length: Dictionary = {}
var _pose_t: float = 0.0
var _last_move: AttackMove = null
var _flash_t: float = 0.0
var _flash_colour: Color = Color.WHITE


## Builds the sprite (or the fallback when [param force_fallback] or no art).
func build(entity_id: String = ENTITY_ID, force_fallback: bool = false) -> void:
	for c: Node in get_children():
		c.queue_free()
	sprite = null
	puppet = null
	if not force_fallback:
		sprite = SpriteLibrary.make_sprite(entity_id)
	if sprite != null:
		sprite.name = "Sprite"
		_apply_frame_timings(entity_id)
		add_child(sprite)
	else:
		puppet = PlayerPuppet.new()
		puppet.name = "Puppet"
		add_child(puppet)
	current = &""


## True when real art is in use.
func has_art() -> bool:
	return sprite != null


## Length in seconds of [param anim] at speed 1 (0 when unknown).
func anim_length(anim: StringName) -> float:
	return float(_length.get(anim, 0.0))


## Per frame update. [param frozen] pauses the animation during hit-stop.
func update_visual(motor: PlayerMotor, runner: AttackRunner, delta: float, frozen: bool, blink_hidden: bool) -> void:
	scale.x = float(motor.facing)
	visible = not blink_hidden
	var anim: StringName = _anim_for(motor, runner)
	var restart: bool = anim != current
	if motor.state == PlayerMotor.State.ATTACK and runner.move != null and runner.move != _last_move:
		restart = true
	_last_move = runner.move
	if restart:
		play(anim)
	if not frozen:
		_pose_t += delta
	var speed: float = 1.0
	match motor.state:
		PlayerMotor.State.ATTACK:
			if runner.move != null and anim_length(anim) > 0.0:
				speed = anim_length(anim) / maxf(runner.move.total(), 0.01)
		PlayerMotor.State.ROLL:
			speed = anim_length(anim) / maxf(motor.params.roll_time, 0.01) if anim_length(anim) > 0.0 else 1.0
		PlayerMotor.State.AIR_DASH:
			speed = anim_length(anim) / maxf(motor.params.air_dash_time, 0.01) if anim_length(anim) > 0.0 else 1.0
		PlayerMotor.State.CAST:
			if motor.cast_time > 0.0 and anim_length(anim) > 0.0:
				speed = anim_length(anim) / motor.cast_time
	if sprite != null:
		if motor.state == PlayerMotor.State.ATTACK and runner.move != null and SMEAR_FRAME.has(anim) and sprite.animation == anim:
			sprite.speed_scale = 0.0
			sprite.frame = _swing_frame(runner, anim)
		else:
			sprite.speed_scale = 0.0 if frozen else speed
	if puppet != null:
		puppet.pose = anim
		puppet.phase_t = _pose_t
		puppet.speed_x = motor.velocity.x * float(motor.facing)
		if runner.is_busy() and runner.move != null:
			puppet.swing_k = clampf((runner.move.total() - runner.time_left()) / maxf(runner.move.total(), 0.01), 0.0, 1.0)
			puppet.swing_active = runner.phase != AttackRunner.Phase.STARTUP
			puppet.swing_heavy = runner.move.is_finisher
		else:
			puppet.swing_k = -1.0
	if _flash_t > 0.0:
		_flash_t -= delta
		modulate = _flash_colour if _flash_t > 0.0 else Color.WHITE


## Plays [param anim] from its first frame.
func play(anim: StringName) -> void:
	current = anim
	_pose_t = 0.0
	if sprite != null and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
		sprite.frame = 0
		sprite.frame_progress = 0.0


## Restarts the current animation (double jump).
func restart() -> void:
	play(current)


## Tints the whole figure for [param seconds] (Candle flash on hurt, art bible 5.5).
func flash(colour: Color, seconds: float) -> void:
	_flash_colour = colour
	_flash_t = seconds
	modulate = colour


## The current sprite frame texture (afterimages), or null with the puppet.
func current_texture() -> Texture2D:
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
		return null
	return sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)


## Sprite offset so afterimages line up with the feet.
func sprite_offset() -> Vector2:
	return sprite.offset if sprite != null else Vector2.ZERO


func _anim_for(motor: PlayerMotor, runner: AttackRunner) -> StringName:
	match motor.state:
		PlayerMotor.State.DEAD:
			return &"death"
		PlayerMotor.State.HURT:
			return &"hurt"
		PlayerMotor.State.ROLL:
			return &"roll"
		PlayerMotor.State.AIR_DASH:
			return &"air_dash" if _has(&"air_dash") else &"roll"
		PlayerMotor.State.ATTACK:
			return runner.move.anim if runner.move != null else &"attack_1"
		PlayerMotor.State.CAST:
			return &"cast"
		PlayerMotor.State.RISE:
			return &"jump"
		PlayerMotor.State.FALL:
			return &"fall"
		PlayerMotor.State.RUN:
			return &"run"
		PlayerMotor.State.LOCKED:
			return current if current != &"" else &"idle"
	return &"idle"


func _swing_frame(runner: AttackRunner, anim: StringName) -> int:
	var count: int = sprite.sprite_frames.get_frame_count(anim)
	var smear: int = mini(int(SMEAR_FRAME[anim]), count - 1)
	var m: AttackMove = runner.move
	match runner.phase:
		AttackRunner.Phase.STARTUP:
			var k: float = runner.t / maxf(m.startup, 0.001)
			return clampi(int(k * smear), 0, maxi(smear - 1, 0))
		AttackRunner.Phase.ACTIVE:
			return smear
	var rest: int = count - smear - 1
	if rest <= 0:
		return smear
	var kr: float = runner.t / maxf(m.recovery, 0.001)
	return clampi(smear + 1 + int(kr * rest), smear + 1, count - 1)


func _has(anim: StringName) -> bool:
	return sprite != null and sprite.sprite_frames.has_animation(anim)


func _apply_frame_timings(entity_id: String) -> void:
	_length.clear()
	var spec: Dictionary = SpriteLibrary.spec(entity_id)
	var anims: Dictionary = spec.get("anims", {})
	var sf: SpriteFrames = sprite.sprite_frames
	for anim_name: String in anims:
		if not sf.has_animation(anim_name):
			continue
		var a: Dictionary = anims[anim_name]
		var ms: Array = a.get("frame_ms", [])
		var count: int = sf.get_frame_count(anim_name)
		var total: float = 0.0
		if ms.size() == count and count > 0:
			sf.set_animation_speed(anim_name, FPS_BASE)
			for i: int in count:
				var dur_s: float = float(ms[i]) / 1000.0
				sf.set_frame(anim_name, i, sf.get_frame_texture(anim_name, i), dur_s * FPS_BASE)
				total += dur_s
		else:
			total = float(count) / maxf(sf.get_animation_speed(anim_name), 0.01)
		_length[StringName(anim_name)] = total

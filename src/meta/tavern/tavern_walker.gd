class_name TavernWalker
extends CharacterBody2D
## The Newcomer's stand-in in the tavern when the real player scene is not
## available (tavern-hub.md: walk, jump, no combat). Reads only the
## move_left, move_right and jump actions, or [member scripted_input]. Speeds come from
## balance.meta.tavern (set by the composition root). Origin at the feet.

const P = preload("res://src/meta/tavern/tavern_palette.gd")

var speed: float = 300.0
var accel: float = 2400.0
var jump_velocity: float = 670.0
var gravity: float = 1960.0
## When set, read instead of the InputMap (tap to walk; same contract as
## [member PlayerBody.scripted_input]).
var scripted_input: PlayerInputFrame = null
var _locked: bool = false
var _facing: int = 1
var _anim: AnimatedSprite2D
var _still: Sprite2D
var _t: float = 0.0


func _ready() -> void:
	collision_layer = PhysicsLayers.PLAYER_BODY
	collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 7.0
	capsule.height = 40.0
	shape.shape = capsule
	shape.position = Vector2(0, -20)
	add_child(shape)
	_anim = SpriteLibrary.make_sprite("newcomer")
	if _anim != null:
		add_child(_anim)
		if _anim.sprite_frames.has_animation(&"idle"):
			_anim.play(&"idle")
	else:
		_still = Sprite2D.new()
		_still.texture = PixelFigures.texture("newcomer")
		_still.centered = false
		_still.offset = PixelFigures.offset("newcomer")
		add_child(_still)


## Locks or unlocks control (conversation, panels, descending).
func set_locked(value: bool) -> void:
	_locked = value
	if value:
		velocity.x = 0.0


## +1 facing right, -1 left.
func facing() -> int:
	return _facing


func _physics_process(delta: float) -> void:
	_t += delta
	var axis: float = 0.0
	var jump: bool = false
	if not _locked and scripted_input != null:
		axis = scripted_input.move_x
		jump = scripted_input.jump_pressed
		scripted_input.consume()
	elif not _locked:
		axis = Input.get_axis(&"move_left", &"move_right")
		jump = Input.is_action_just_pressed(&"jump")
	velocity.x = move_toward(velocity.x, axis * speed, accel * delta)
	if not is_on_floor():
		velocity.y += gravity * delta
	elif jump:
		velocity.y = -jump_velocity
	move_and_slide()
	if absf(axis) > 0.1:
		_facing = 1 if axis > 0.0 else -1
	_animate()


func _animate() -> void:
	var moving: bool = absf(velocity.x) > 10.0
	if _anim != null:
		_anim.flip_h = _facing < 0
		var want: StringName = &"idle"
		if not is_on_floor():
			want = &"jump" if velocity.y < 0.0 else &"fall"
		elif moving:
			want = &"run"
		if _anim.sprite_frames.has_animation(want) and _anim.animation != want:
			_anim.play(want)
	elif _still != null:
		_still.flip_h = _facing < 0
		_still.position.y = -absf(sin(_t * 12.0)) * 2.0 if moving and is_on_floor() else 0.0

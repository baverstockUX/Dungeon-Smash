class_name PositionalAmbience
extends AudioStreamPlayer2D
## A looping ambience heard from places in the world, on the Ambience bus
## (so the Ambience and Master volume settings apply): the tavern's fires,
## and the Hearth's campfire in the cellar.
##
## Several sources share one player through an [AmbienceField]: the source
## loudest for [member listener] (the nearest fire) sets the level, so two
## hearths and a forge never sum into a roar. The level follows
## [MusicProximity]'s curve (full within about a tile or two of the fire, a
## quiet floor across the room), eased so a step never zips. The player
## glides to the loudest source over [member pan_follow_s], so the stereo
## pan moves smoothly when another fire takes over; Godot's own distance
## attenuation is off (the curve replaces it). With no listener (the
## campfire) the level is simply [member base_db].
##
## On top: the ambience duck ([code]AudioDirector.ambience_duck_db()[/code],
## a little under dialogue), a short swell when the loudest fire's crackle
## pops ([method crackle]), and [method fade_in] / [method fade_out]. It
## fades out by itself when [code]SceneRouter[/code] starts a transition and
## keeps running while the tree is paused, like [PositionalMusic].
##
## Usage (a composition root):
## [codeblock]
## var snd := PositionalAmbience.new()
## snd.configure(GameData.db.balance("audio")["ambience"]["fire"], AudioDirector, player)
## add_child(snd)
## for fire: HearthFire in fires:
##     var i: int = snd.add_source(fire)
##     fire.crackled.connect(snd.crackle.bind(i))
## snd.start(AmbienceBed.load_loop("res://assets/audio/sfx/fire_loop.ogg"), 2.0)
## [/codeblock]

## The bus every ambience player uses.
const BUS: StringName = &"Ambience"

## The sources and their shared distance curve.
var field := AmbienceField.new()
## The node whose horizontal distance sets the level (null: full level).
var listener: Node2D = null
## Level in dB beside the loudest source, before the duck and the fade.
var base_db: float = 0.0
## Extra level in dB that offsets the 2D player's centre pan law, so
## [member base_db] means the same as a plain player's volume.
var makeup_db: float = 0.0
## Seconds of the fade when a scene transition starts.
var exit_fade_s: float = 0.25
## Time constant in seconds of the glide to the loudest source (the pan).
var pan_follow_s: float = 0.6
## Peak of the crackle swell in dB at full strength (0: none).
var crackle_boost_db: float = 0.0
## Seconds for the crackle swell to fall to about a third.
var crackle_decay_s: float = 0.25

var _audio: Node = null
var _sources: Array[Node2D] = []
var _current: int = -1
var _distance_db: float = 0.0
var _boost_db: float = 0.0
var _fade: float = 0.0
var _fade_tween: Tween
var _listener2d: AudioListener2D
var _placed: bool = false


## Reads the tuning from [param cfg] (a balance.audio.ambience entry:
## volume_db, makeup_db, near_px, rolloff, floor_db, smoothing_s,
## panning_strength, pan_follow_s, exit_fade_s, crackle_boost_db,
## crackle_decay_s) and takes
## the [param audio] director (for the duck) and [param who_listens]
## (null: no distance curve). Call before adding the node to the tree.
func configure(cfg: Dictionary, audio: Node, who_listens: Node2D) -> void:
	field.curve = MusicProximity.new(cfg)
	_audio = audio
	listener = who_listens
	base_db = _f(cfg, "volume_db", base_db)
	makeup_db = _f(cfg, "makeup_db", makeup_db)
	panning_strength = maxf(0.0, _f(cfg, "panning_strength", 1.0))
	pan_follow_s = maxf(0.0, _f(cfg, "pan_follow_s", pan_follow_s))
	exit_fade_s = maxf(0.0, _f(cfg, "exit_fade_s", exit_fade_s))
	crackle_boost_db = maxf(0.0, _f(cfg, "crackle_boost_db", crackle_boost_db))
	crackle_decay_s = maxf(0.001, _f(cfg, "crackle_decay_s", crackle_decay_s))


## Adds [param node] as a place the sound comes from, [param weight_db]
## louder or quieter than the others at the same distance. Returns its
## index (bind it to [method crackle]).
func add_source(node: Node2D, weight_db: float = 0.0) -> int:
	_sources.append(node)
	return field.add(_x_of(node), weight_db)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = BUS
	# The curve does the distance law; Godot's would reach silence at max_distance.
	attenuation = 0.0
	max_distance = 1.0e6
	if listener != null:
		_listener2d = AudioListener2D.new()
		_listener2d.top_level = true
		add_child(_listener2d)
		_listener2d.global_position = listener.global_position
		_listener2d.make_current()
	var router: Node = get_node_or_null(^"/root/SceneRouter")
	if router != null and router.has_signal(&"transition_started"):
		router.connect(&"transition_started", _on_transition_started)


## Starts [param s] looping, fading in over [param fade_in_s] seconds. A
## null stream (no file yet) plays nothing and never warns.
func start(s: AudioStream, fade_in_s: float = 1.5) -> void:
	if s == null:
		return
	if "loop" in s:
		s.set(&"loop", true)
	stream = s
	_current = field.pick(_listener_x()) if listener != null else (0 if field.size() > 0 else -1)
	_distance_db = _target_distance_db()
	_place(0.0)
	_fade = 0.0
	_apply()
	play()
	fade_in(fade_in_s)


## Fades to full level over [param seconds].
func fade_in(seconds: float) -> void:
	_tween_fade(1.0, seconds)


## Fades to silence over [param seconds] and stops.
func fade_out(seconds: float) -> void:
	if not playing:
		return
	_tween_fade(0.0, seconds)


## A crackle popped at source [param source] with [param strength] (0 to
## 1): a short swell when it is the source being heard (-1: any). Bind it
## to a fire's [code]crackled[/code] signal.
func crackle(strength: float, source: int = -1) -> void:
	if crackle_boost_db <= 0.0 or (source != -1 and source != _current):
		return
	_boost_db = maxf(_boost_db, crackle_boost_db * clampf(strength, 0.0, 1.0))


## The index of the source being heard (-1 with none).
func current_source() -> int:
	return _current


## The level from distance alone, in dB (smoothed; 0 with no listener).
func distance_db() -> float:
	return _distance_db


## The current fade factor (0 silent to 1 full).
func fade_level() -> float:
	return _fade


## The player's level in dB for a [param base] level, the smoothed
## [param distance] level, the [param duck], a crackle [param boost] and a
## [param fade] factor (0 to 1, equal-power shaped like the music decks).
static func level_db(base: float, distance: float, duck: float, boost: float, fade: float) -> float:
	var amp: float = sin(clampf(fade, 0.0, 1.0) * PI * 0.5)
	return base + distance + duck + boost + linear_to_db(maxf(amp, 0.0001))


func _exit_tree() -> void:
	stop()


func _process(delta: float) -> void:
	if listener != null and is_instance_valid(listener) and _listener2d != null:
		_listener2d.global_position = listener.global_position
	for i: int in _sources.size():
		field.set_x(i, _x_of(_sources[i]))
	if listener != null:
		_current = field.pick(_listener_x())
	_distance_db = field.curve.follow(_distance_db, _target_distance_db(), delta)
	_boost_db *= exp(-maxf(delta, 0.0) / crackle_decay_s)
	_place(delta)
	_apply()


func _listener_x() -> float:
	return listener.global_position.x if listener != null and is_instance_valid(listener) else 0.0


func _target_distance_db() -> float:
	if listener == null or not is_instance_valid(listener) or field.size() == 0:
		return 0.0
	return field.gain_db(_listener_x())


# Glides the player to the source being heard (the pan follows smoothly).
func _place(delta: float) -> void:
	if _current < 0 or _current >= _sources.size() or not is_instance_valid(_sources[_current]):
		return
	var target: Vector2 = _sources[_current].global_position if _sources[_current].is_inside_tree() else _sources[_current].position
	if not _placed or pan_follow_s <= 0.0:
		_placed = true
		global_position = target
		return
	global_position = global_position.lerp(target, 1.0 - exp(-maxf(delta, 0.0) / pan_follow_s))


func _apply() -> void:
	var duck: float = 0.0
	if _audio != null and is_instance_valid(_audio) and _audio.has_method(&"ambience_duck_db"):
		duck = float(_audio.call(&"ambience_duck_db"))
	volume_db = level_db(base_db + makeup_db, _distance_db, duck, _boost_db, _fade)


func _tween_fade(target: float, seconds: float) -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_fade = target
		if target <= 0.0:
			stop()
		return
	_fade_tween = create_tween()
	var span: float = absf(target - _fade)
	_fade_tween.tween_property(self, "_fade", target, seconds * span if span > 0.0 else 0.01)
	if target <= 0.0:
		_fade_tween.tween_callback(stop)


func _on_transition_started(_id: StringName) -> void:
	fade_out(exit_fade_s)


static func _x_of(node: Node2D) -> float:
	if node == null or not is_instance_valid(node):
		return 0.0
	return node.global_position.x if node.is_inside_tree() else node.position.x


static func _f(cfg: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = cfg.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback

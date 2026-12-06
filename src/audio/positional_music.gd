class_name PositionalMusic
extends AudioStreamPlayer2D
## Music that comes from a place in the world (Tobin's lute in the tavern).
##
## Plays on the Music bus, so the Music volume setting applies. Loudness
## follows [MusicProximity] from the horizontal distance to
## [member listener] (the Newcomer): full beside the source, quieter across
## the room, never silent. Godot's own distance attenuation is switched off
## (the curve replaces it); its stereo panning stays on, scaled by
## [code]panning_strength[/code], and an [AudioListener2D] that follows the
## listener makes the pan relative to the Newcomer rather than the camera.
## The global music duck ([code]AudioDirector.music_duck_db()[/code]) is
## added on top, and [method fade_in] / [method fade_out] give smooth starts
## and exits (it fades by itself when [code]SceneRouter[/code] starts a
## transition, and keeps running while the tree is paused for it).
##
## Usage:
## [codeblock]
## var music := PositionalMusic.new()
## add_child(music)
## music.configure(GameData.db.balance("audio").get("lute", {}), AudioDirector, player)
## music.start(AudioDirector.cues.stream(&"music_tavern"), 0.0)
## [/codeblock]

## Distance curve.
var curve := MusicProximity.new()
## The node whose distance sets the level and the pan (null: full level).
var listener: Node2D = null
## Extra level in dB on top of the cue's own (the 2D pan law's make-up).
var makeup_db: float = 0.0
## Seconds of the fade when a scene transition starts.
var exit_fade_s: float = 0.25

var _audio: Node = null
var _base_db: float = 0.0
var _distance_db: float = 0.0
var _fade: float = 0.0
var _fade_tween: Tween
var _listener2d: AudioListener2D


## Reads the tuning from [param cfg] (balance.audio.lute: near_px, rolloff,
## floor_db, smoothing_s, panning_strength, makeup_db) and takes the
## [param audio] director (for the duck) and the [param who_listens] node.
func configure(cfg: Dictionary, audio: Node, who_listens: Node2D) -> void:
	curve = MusicProximity.new(cfg)
	_audio = audio
	listener = who_listens
	panning_strength = _f(cfg, "panning_strength", 1.0)
	makeup_db = _f(cfg, "makeup_db", 0.0)
	exit_fade_s = _f(cfg, "exit_fade_s", exit_fade_s)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = &"Music"
	# The curve does the distance law; Godot's would reach silence at max_distance.
	attenuation = 0.0
	max_distance = 1.0e6
	_listener2d = AudioListener2D.new()
	_listener2d.top_level = true
	add_child(_listener2d)
	if listener != null:
		_listener2d.make_current()
	var router: Node = get_node_or_null(^"/root/SceneRouter")
	if router != null and router.has_signal(&"transition_started"):
		router.connect(&"transition_started", func(_id: StringName) -> void: fade_out(exit_fade_s))


## Starts [param s] looping at [param cue_db], fading in over
## [param fade_in_s] seconds. A null stream plays nothing.
func start(s: AudioStream, cue_db: float, fade_in_s: float = 1.5) -> void:
	if s == null:
		return
	if "loop" in s:
		s.set(&"loop", true)
	stream = s
	_base_db = cue_db
	_distance_db = _target_distance_db()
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


## The current fade factor (0 silent to 1 full).
func fade_level() -> float:
	return _fade


## The level from distance alone, in dB (smoothed).
func distance_db() -> float:
	return _distance_db


func _exit_tree() -> void:
	stop()


func _process(delta: float) -> void:
	if listener != null and is_instance_valid(listener):
		_listener2d.global_position = listener.global_position
	_distance_db = curve.follow(_distance_db, _target_distance_db(), delta)
	_apply()


func _target_distance_db() -> float:
	if listener == null or not is_instance_valid(listener):
		return 0.0
	return curve.gain_db(listener.global_position.x - global_position.x)


func _apply() -> void:
	var duck: float = 0.0
	if _audio != null and is_instance_valid(_audio) and _audio.has_method(&"music_duck_db"):
		duck = float(_audio.call(&"music_duck_db"))
	# Equal-power fade shape, like the director's decks.
	var amp: float = sin(clampf(_fade, 0.0, 1.0) * PI * 0.5)
	volume_db = _base_db + makeup_db + _distance_db + duck + linear_to_db(maxf(amp, 0.0001))


func _tween_fade(target: float, seconds: float) -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	if seconds <= 0.0:
		_fade = target
		if target <= 0.0:
			stop()
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "_fade", target, seconds * absf(target - _fade) if absf(target - _fade) > 0.0 else 0.01)
	if target <= 0.0:
		_fade_tween.tween_callback(stop)


static func _f(cfg: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = cfg.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback

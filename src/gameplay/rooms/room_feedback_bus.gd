class_name RoomFeedbackBus
extends RefCounted
## A stand-in for the [code]Bus[/code] autoload handed to enemies, hazards and
## the room itself, so every screen shake and hit-stop they ask for is scaled
## by the accessibility settings once, at the source (save-and-settings.md:
## Screen shake 0 to 100 percent, Hit-stop full, reduced or off). The player's
## own [HitFeedback] already scales its requests and talks to the real bus,
## so the room camera applies no second scale.
##
## Signals emitted on this object are forwarded to [param target] (the real
## bus) with the scaled values; [code]roll_presented[/code] passes through.
##
## Usage:
## [codeblock]
## var fb := RoomFeedbackBus.new(Bus, Profile.data.effective_settings(), 0.5)
## enemy_ctx.bus = fb
## fb.shake(2.0, 0.15)
## [/codeblock]

## Same signatures as the Bus signals they mirror.
signal camera_shake_requested(amplitude: float, duration_s: float)
signal hit_stop_requested(duration_s: float)
signal roll_presented(result: RefCounted)
signal toast_requested(text: String)

var _target: Object
var _shake_mult: float = 1.0
var _stop_mult: float = 1.0


## [param target] receives the scaled signals; [param settings] is the
## effective settings dictionary; [param reduced_factor] is
## balance.settings.hit_stop_reduced_factor.
func _init(target: Object, settings: Dictionary, reduced_factor: float = 0.5) -> void:
	_target = target
	configure(settings, reduced_factor)
	camera_shake_requested.connect(_forward_shake)
	hit_stop_requested.connect(_forward_stop)
	roll_presented.connect(func(r: RefCounted) -> void: _emit(&"roll_presented", [r]))
	toast_requested.connect(func(t: String) -> void: _emit(&"toast_requested", [t]))


## Re-reads the multipliers (call on Bus.settings_changed).
func configure(settings: Dictionary, reduced_factor: float = 0.5) -> void:
	_shake_mult = AccessibilityApplier.shake_multiplier(settings)
	_stop_mult = AccessibilityApplier.hit_stop_multiplier(settings, reduced_factor)


## The shake multiplier in use (0 to 1).
func shake_multiplier() -> float:
	return _shake_mult


## The hit-stop multiplier in use (0 to 1).
func stop_multiplier() -> float:
	return _stop_mult


## Requests a scaled shake.
func shake(amplitude: float, duration_s: float) -> void:
	_forward_shake(amplitude, duration_s)


## Requests a scaled hit-stop.
func hit_stop(duration_s: float) -> void:
	_forward_stop(duration_s)


func _forward_shake(amplitude: float, duration_s: float) -> void:
	var a: float = amplitude * _shake_mult
	if a > 0.0:
		_emit(&"camera_shake_requested", [a, duration_s])


func _forward_stop(duration_s: float) -> void:
	var d: float = duration_s * _stop_mult
	if d > 0.0:
		_emit(&"hit_stop_requested", [d])


func _emit(signal_name: StringName, args: Array) -> void:
	if _target != null and _target.has_signal(signal_name):
		_target.callv(&"emit_signal", [signal_name] + args)

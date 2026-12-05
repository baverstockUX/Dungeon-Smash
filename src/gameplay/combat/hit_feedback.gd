class_name HitFeedback
extends RefCounted
## Turns hits into hit-stop and camera shake requests (combat.md R5, R9, R12),
## scaled by the accessibility settings (hit_stop "full", "reduced" or "off";
## screen_shake_pct 0 to 100). Emits on an injected bus (the [code]Bus[/code]
## autoload in game, a fake in tests). The visual part (sparks, numbers, text)
## is [CombatFx]; [method spark_style] and [method roll_text] decide what it shows.
##
## Usage:
## [codeblock]
## var fb := HitFeedback.new(db, Bus, func(key: String, fallback: Variant) -> Variant: return Profile.data.get_setting(key, fallback))
## fb.on_outgoing(hit_info)
## [/codeblock]

const STYLE_NORMAL: StringName = &"normal"
const STYLE_BUFFED: StringName = &"buffed"
const STYLE_CRIT: StringName = &"crit"
const STYLE_FUMBLE: StringName = &"fumble"

var _db: GameDb
var _bus: Object
var _settings: Callable


## [param settings] is [code]func(key: String, fallback: Variant) -> Variant[/code].
func _init(db: GameDb, bus: Object, settings: Callable = Callable()) -> void:
	_db = db
	_bus = bus
	_settings = settings


func _setting(key: String, fallback: Variant) -> Variant:
	if _settings.is_valid():
		return _settings.call(key, fallback)
	return fallback


func _c(key: String, fallback: float) -> float:
	return _db.balance_float("combat", key, fallback)


## R5 and R12: hit-stop a player hit asks for, before accessibility scaling.
func stop_for(info: HitInfo) -> float:
	if info.is_fumble:
		return 0.0
	var s: float = info.hit_stop_s
	if info.is_crit:
		s *= _c("crit_stop_mult", 2.5)
	return minf(s, _c("stop_cap", 0.30))


## R5 and R12: shake a player hit asks for, before accessibility scaling.
func shake_for(info: HitInfo) -> float:
	if info.is_fumble:
		return 0.0
	var a: float = info.shake
	if info.is_crit:
		a += _c("crit_shake_add", 4.0)
	return minf(a, _c("shake_cap", 8.0))


## Hit-stop after the accessibility setting.
func scaled_stop(seconds: float) -> float:
	match String(_setting("hit_stop", "full")):
		"off":
			return 0.0
		"reduced":
			return seconds * _db.balance_float("settings", "hit_stop_reduced_factor", 0.5)
	return seconds


## Shake after the Screen Shake percentage.
func scaled_shake(amplitude: float) -> float:
	return amplitude * clampf(float(_setting("screen_shake_pct", 100)) / 100.0, 0.0, 1.0)


## Emits the requests for an outgoing player hit.
func on_outgoing(info: HitInfo) -> void:
	_emit(scaled_stop(stop_for(info)), scaled_shake(shake_for(info)))


## R9: the player took damage (0.09 s, 5 px).
func on_player_hurt() -> void:
	_emit(scaled_stop(minf(_c("hurt_stop_s", 0.09), _c("stop_cap", 0.30))), scaled_shake(_c("hurt_shake", 5.0)))


## Emits raw requests (spells and special moments), scaled.
func request(stop_s: float, shake_px: float) -> void:
	_emit(scaled_stop(minf(stop_s, _c("stop_cap", 0.30))), scaled_shake(minf(shake_px, _c("shake_cap", 8.0))))


func _emit(stop_s: float, shake_px: float) -> void:
	if _bus == null:
		return
	if stop_s > 0.0:
		_bus.emit_signal(&"hit_stop_requested", stop_s)
	if shake_px > 0.0:
		_bus.emit_signal(&"camera_shake_requested", shake_px, _c("shake_duration_s", 0.36))


## R12 spark: crit gold, fumble none (grey text only), buffed pale blue, else pale yellow.
static func spark_style(info: HitInfo, damage_buffed: bool = false) -> StringName:
	if info.is_crit:
		return STYLE_CRIT
	if info.is_fumble:
		return STYLE_FUMBLE
	return STYLE_BUFFED if damage_buffed else STYLE_NORMAL


## d20-resolution.md R10 attack roll text: "NAT 20! CRIT", "CRIT (18)",
## "Fumble...", or "" for a normal hit.
static func roll_text(roll: RollResult) -> String:
	if roll == null:
		return ""
	if roll.is_crit:
		return "NAT 20! CRIT" if roll.natural >= 20 else "CRIT (%d)" % roll.natural
	if roll.is_fumble:
		return "Fumble..."
	return ""

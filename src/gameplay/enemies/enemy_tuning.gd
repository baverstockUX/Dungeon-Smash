class_name EnemyTuning
extends RefCounted
## Typed snapshot of balance section [code]enemies[/code]
## (data/balance/enemies.json). Built once per spawn by [EnemyFactory] so a
## hot reload applies to the next enemy. [constant FALLBACK] only covers keys
## missing from data (it mirrors the GDD defaults) so unit tests can build one
## from a partial dictionary.

const FALLBACK: Dictionary = {
	"hp_mult_step": 0.6, "dmg_mult_step": 0.35,
	"tell_floor_normal": 0.4, "tell_floor_elite": 0.6, "tell_floor_save": 1.0,
	"tokens_base": 3, "token_retry_s": 0.3,
	"save_damage_cap": 0.3, "save_dc_step": 2, "save_dc_max": 20,
	"hp_exp_by_act": [130, 160, 180], "hp_exp_final_hand": 190,
	"boss_daze_pct": 0.15, "boss_daze_window_s": 5.0, "boss_daze_s": 2.0, "boss_daze_immunity_s": 10.0,
	"phase_shift_s": 1.5, "spawn_s": 0.6, "freeze_s": 1.2, "boss_frost_slow_mult": 0.5,
	"frost_poise_points": 30.0, "elite_stagger_s": 1.0, "poise_reset_s": 2.0,
	"stagger_base_s": 0.22, "stagger_divisor": 2800.0, "stagger_min_cooldown_s": 0.35,
	"flash_s": 0.12, "tell_flash_frames": 2,
	"gravity": 1900.0, "max_fall": 840.0, "accel": 1200.0, "brake": 1200.0,
	"stagger_friction": 1400.0, "windup_brake": 1800.0,
	"hop_velocity": 780.0, "hop_cooldown_s": 1.2, "hop_trigger_dy": 80.0, "hop_trigger_dx": 96.0,
	"separation_dx": 28.0, "separation_dy": 40.0, "separation_push": 80.0, "fly_accel": 600.0,
	"xp_act_mult": [1.0, 1.75, 2.5], "gold_act_step": 0.5,
	"airborne_safe_px": 128.0, "hp_bar_width": 32, "hp_bar_height": 3,
	"death_hold_s": 0.45, "death_dissolve_s": 0.7, "summon_collapse_s": 0.35,
	"projectile_cap": 40, "poison_tick_s": 1.0, "mould_poison_dps": 4, "mould_poison_s": 3.0,
	"mould_save_dc": 8, "mould_recheck_s": 1.0, "save_popup_s": 0.8,
	"edge_arrow_margin_px": 12, "intro_s": 2.2,
}

var _d: Dictionary = {}


## Builds from the raw balance dictionary (missing keys use [constant FALLBACK]).
static func from_dict(d: Dictionary) -> EnemyTuning:
	var t := EnemyTuning.new()
	t._d = d
	return t


## A number knob as float.
func f(key: String) -> float:
	return float(_d.get(key, FALLBACK.get(key, 0.0)))


## A number knob as int.
func i(key: String) -> int:
	return roundi(float(_d.get(key, FALLBACK.get(key, 0))))


## A list knob.
func list(key: String) -> Array:
	var v: Variant = _d.get(key, FALLBACK.get(key, []))
	return v if v is Array else []


## F4 expected player max HP for [param act] (Final Hand uses its own value).
func hp_exp(act: int, final_hand: bool = false) -> int:
	if final_hand:
		return i("hp_exp_final_hand")
	var l: Array = list("hp_exp_by_act")
	if l.is_empty():
		return 0
	return roundi(float(l[clampi(act - 1, 0, l.size() - 1)]))

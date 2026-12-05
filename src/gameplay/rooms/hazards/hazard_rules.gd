class_name HazardRules
extends RefCounted
## Hazard numbers (rooms-and-floors.md "Hazards", F6; enemies.md F1 for
## DMG_mult). Pure: built from the [code]balance.rooms.hazards[/code] section
## and the room's act and kind, read by the hazard nodes.
##
## [codeblock]
## var rules := HazardRules.new(db.balance_value("rooms", "hazards", {}), "spikes", 1, false)
## var dmg: int = rules.player_damage(save_result.success)   # 12 failed, 6 saved
## [/codeblock]

var hazard_id: String
var act: int
var elite: bool
var params: Dictionary
var _section: Dictionary


## [param section] is balance.rooms.hazards; [param p_hazard_id] one of its keys.
func _init(section: Dictionary, p_hazard_id: String, p_act: int, p_elite: bool) -> void:
	_section = section
	hazard_id = p_hazard_id
	act = maxi(p_act, 1)
	elite = p_elite
	var p: Variant = section.get(p_hazard_id, {})
	params = p if p is Dictionary else {}


## enemies.md F1: DMG_mult = 1 + per_act x (act - 1).
func dmg_mult() -> float:
	return 1.0 + float(_section.get("dmg_mult_per_act", 0.0)) * float(act - 1)


## F6: DC = D + dc_per_act x (act - 1), plus the elite bonus to D in Elite rooms.
func save_dc() -> int:
	var d: int = int(params.get("save_d", 10))
	if elite:
		d += int(_section.get("elite_d_bonus", 0))
	return d + int(_section.get("dc_per_act", 0)) * (act - 1)


## The stat the save uses (&"wits", &"finesse").
func save_stat() -> StringName:
	return StringName(str(params.get("save_stat", "wits")))


## Unsaved damage to the player: base x DMG_mult, rounded.
func base_damage(key: String = "damage") -> int:
	return roundi(float(params.get(key, 0)) * dmg_mult())


## Damage to the player after a save: [code]half[/code] halves (rounded down),
## [code]negate[/code] removes it. [param key] picks the damage field.
func player_damage(saved: bool, key: String = "damage") -> int:
	var dmg: int = base_damage(key)
	if not saved:
		return dmg
	if str(params.get("on_save", "half")) == "negate":
		return 0
	return dmg >> 1


## Damage to the player while rolling (i-frames): none, and no save is rolled.
func rolling_damage() -> int:
	return 0


## Damage to enemies (no save); uses [code]enemy_damage[/code] when the hazard has one.
func enemy_damage() -> int:
	return base_damage("enemy_damage" if params.has("enemy_damage") else ("damage" if params.has("damage") else "tick_damage"))


## A numeric parameter with a fallback.
func num(key: String, fallback: float = 0.0) -> float:
	return float(params.get(key, fallback))


## Shared hazard knob from the section root (hit_stop_s, save_popup_s).
func shared(key: String, fallback: float = 0.0) -> float:
	return float(_section.get(key, fallback))

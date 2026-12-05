class_name Progression
extends RefCounted
## In-run character growth (progression.md): the XP curve (F1), kill XP
## (F2), level-ups with their immediate max HP rise (R4), queued choices
## (R5: Training at levels 3, 6 and 9, then a perk), Training stat picks with
## the +5 cap (R8) and max HP (F5). Every number comes from balance section
## [code]progression[/code].
##
## Pending choices are stored in [code]run.run_flags.pending_levels[/code]
## (levels in order) so they survive a save on the map. Training for a level
## is marked done in [code]run.run_flags.training_done[/code].
##
## Usage:
## [codeblock]
## var prog := Progression.new(db)
## var gained: int = prog.add_xp(run, prog.kill_xp(6, run.act, 0.0))
## if prog.has_pending(run): ...
## [/codeblock]

## A level was gained (immediate part, R4).
signal levelled_up(level: int)

## The run_flags key holding queued choice levels.
const PENDING_KEY: String = "pending_levels"
## The run_flags key holding levels whose Training card was resolved.
const TRAINING_DONE_KEY: String = "training_done"

var _db: GameDb


## [param db] supplies balance section progression.
func _init(db: GameDb) -> void:
	_db = db


## XP needed to go from [param level] to the next: round(xp_base x L^xp_exponent) (F1).
func xp_to_next(level: int) -> int:
	var base: float = _db.balance_float("progression", "xp_base", 20.0)
	var expo: float = _db.balance_float("progression", "xp_exponent", 1.5)
	return roundi(base * pow(float(maxi(level, 1)), expo))


## The level cap (10).
func level_cap() -> int:
	return _db.balance_int("progression", "level_cap", 10)


## XP multiplier of [param act] (1.0, 1.75, 2.5).
func act_mult(act: int) -> float:
	var arr: Variant = _db.balance_value("progression", "act_xp_mult", [])
	if arr is Array and not (arr as Array).is_empty():
		return float(arr[clampi(act - 1, 0, (arr as Array).size() - 1)])
	return 1.0


## Kill XP (F2): round(base_xp x act_mult x (1 + xp_bonus)), where
## [param xp_bonus] is the summed XP modifier (Quick Study 0.15).
func kill_xp(base_xp: int, act: int, xp_bonus: float = 0.0) -> int:
	return roundi(float(maxi(base_xp, 0)) * act_mult(act) * (1.0 + xp_bonus))


## Room or check XP for [param key] ("room_clear_xp", "elite_clear_xp",
## "check_xp") scaled the same way as kill XP.
func source_xp(key: String, act: int, xp_bonus: float = 0.0) -> int:
	return kill_xp(_db.balance_int("progression", key, 0), act, xp_bonus)


## Adds [param amount] XP to [param run]. Each crossed threshold raises the
## level, adds hp_per_level to max HP and current HP, and queues one choice.
## At the cap further XP is discarded. Returns the number of levels gained.
func add_xp(run: RunData, amount: int) -> int:
	if amount <= 0:
		return 0
	var cap: int = level_cap()
	if run.level >= cap:
		run.xp = 0
		return 0
	run.xp += amount
	var gained: int = 0
	var per_level: int = _db.balance_int("progression", "hp_per_level", 10)
	while run.level < cap and run.xp >= xp_to_next(run.level):
		run.xp -= xp_to_next(run.level)
		run.level += 1
		run.max_hp += per_level
		run.hp += per_level
		_pending(run).append(run.level)
		gained += 1
		levelled_up.emit(run.level)
	if run.level >= cap:
		run.xp = 0
	return gained


## True when one or more level choices are queued.
func has_pending(run: RunData) -> bool:
	return not _pending(run).is_empty()


## The level of the next queued choice, or 0.
func next_pending_level(run: RunData) -> int:
	var p: Array = _pending(run)
	return int(p[0]) if not p.is_empty() else 0


## True when the next queued choice still needs its Training card (levels
## 3, 6, 9, while any stat is below the cap).
func needs_training(run: RunData) -> bool:
	var level: int = next_pending_level(run)
	if level == 0 or not is_training_level(level):
		return false
	if (run.run_flags.get(TRAINING_DONE_KEY, []) as Array).has(level):
		return false
	return not trainable_stats(run).is_empty()


## True when [param level] grants a Training card.
func is_training_level(level: int) -> bool:
	var levels: Variant = _db.balance_value("progression", "training_levels", [])
	if levels is Array:
		for l: Variant in levels:
			if int(l) == level:
				return true
	return false


## Stats still below the cap (Training card options; capped ones are greyed).
func trainable_stats(run: RunData) -> Array[String]:
	var cap: int = _db.balance_int("progression", "stat_cap", 5)
	var out: Array[String] = []
	for s: Variant in stat_names():
		if int(run.stat_mods.get(str(s), 0)) < cap:
			out.append(str(s))
	return out


## The four stat names.
func stat_names() -> Array:
	return _db.balance_value("progression", "stats", ["might", "finesse", "wits", "charm"])


## Applies the Training +1 for the next queued level. False when no Training
## is due or [param stat_name] is capped or unknown.
func apply_training(run: RunData, stat_name: String) -> bool:
	if not needs_training(run) or not trainable_stats(run).has(stat_name):
		return false
	run.stat_mods[stat_name] = int(run.stat_mods.get(stat_name, 0)) + 1
	if not (run.run_flags.get(TRAINING_DONE_KEY) is Array):
		run.run_flags[TRAINING_DONE_KEY] = []
	(run.run_flags[TRAINING_DONE_KEY] as Array).append(next_pending_level(run))
	return true


## Removes the next queued choice (after its perk is taken).
func pop_pending(run: RunData) -> int:
	var p: Array = _pending(run)
	if p.is_empty():
		return 0
	return int(p.pop_front())


## Base max HP for [param level] before relic and perk bonuses:
## start.max_hp + hp_per_level x (level - 1).
func base_max_hp(level: int) -> int:
	return _db.balance_int("progression", "start.max_hp", 100) + _db.balance_int("progression", "hp_per_level", 10) * (maxi(level, 1) - 1)


## Max HP (F5 plus percentage modifiers): round((base + flat) x (1 + pct)),
## where [param flat] is Iron Constitution, relics, meta and Seasoned.
func max_hp_for(level: int, flat: int, pct: float = 0.0) -> int:
	return maxi(1, roundi(float(base_max_hp(level) + flat) * (1.0 + pct)))


## Recomputes [member RunData.max_hp] from level, modifiers and the run's
## flat bonuses ([code]run_stats.max_hp_flat[/code]: meta and Seasoned).
## A rise also raises current HP by the same amount; a fall clamps it.
func refresh_max_hp(run: RunData, stack: ModifierStack) -> void:
	var flat: int = int(stack.value("max_hp")) + int(run.run_stats.get("max_hp_flat", 0))
	var new_max: int = max_hp_for(run.level, flat, stack.value("max_hp_pct"))
	var delta: int = new_max - run.max_hp
	run.max_hp = new_max
	if delta > 0:
		run.hp += delta
	run.hp = clampi(run.hp, 0, run.max_hp)


func _pending(run: RunData) -> Array:
	if not (run.run_flags.get(PENDING_KEY) is Array):
		run.run_flags[PENDING_KEY] = []
	return run.run_flags[PENDING_KEY]

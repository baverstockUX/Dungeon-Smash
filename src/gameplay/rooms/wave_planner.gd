class_name WavePlanner
extends RefCounted
## Builds a room's waves (rooms-and-floors.md "Wave spawning", F1 to F3).
## Pure and seeded: every draw comes from the [code]rooms[/code] stream, whose
## state is saved at node entry, so a resumed room replays the same waves.
##
## Fight rooms are budget driven: TB from the map row (F1), wave count (F2),
## split (F3), and per-wave composition from the act pool with caps. The
## room's authored [code]waves[/code] give each wave's delay and preferred
## spawn group, and are the fallback plan when the pool has no drawable enemy.
## Elite rooms spawn their authored elite plus a support budget; boss rooms
## spawn their authored waves (boss id swappable through [code]boss_id[/code]).
##
## A planned wave is [code]{"delay_s": float, "ignore_cap": bool,
## "spawns": [{"enemy_id": String, "spawn_point": String, "bodies": int}]}[/code].

const STREAM: StringName = &"rooms"

var _db: GameDb
var _streams: RngStreams


func _init(db: GameDb, streams: RngStreams) -> void:
	_db = db
	_streams = streams


## F1: room budget on map [param row].
static func budget(row: int, base: int, per_row: int) -> int:
	return base + per_row * (maxi(row, 1) - 1)


## F2: wave count for budget [param tb]; [param two] and [param three] are the
## smallest budgets that give two and three waves.
static func wave_count(tb: int, two: int, three: int) -> int:
	if tb >= three:
		return 3
	if tb >= two:
		return 2
	return 1


## F3: splits [param tb] by [param shares]; each wave is floor(TB x share) and
## the remainder goes to the last wave.
static func split(tb: int, shares: Array) -> Array[int]:
	var out: Array[int] = []
	var used: int = 0
	for i: int in shares.size():
		if i == shares.size() - 1:
			out.append(tb - used)
		else:
			var part: int = floori(float(tb) * float(shares[i]))
			out.append(part)
			used += part
	return out


## The drawable pool for [param act]: [{"id", "cost", "weight", "ranged",
## "max_per_wave", "requires_tag", "bodies"}], after Tale weight multipliers and
## swaps. Enemies missing from enemies.json and those whose required tag the
## room lacks are left out.
func pool_for(act: int, room_tags: Array, tale_id: String = "") -> Array[Dictionary]:
	var table: Variant = _db.balance_value("rooms", "pools.%d" % act, {})
	var hooks: Dictionary = _tale_hooks(tale_id)
	var mults: Dictionary = hooks.get("weights", {}).get(str(act), {})
	var swaps: Dictionary = hooks.get("swaps", {}).get(str(act), {})
	var out: Array[Dictionary] = []
	if not (table is Dictionary):
		return out
	for raw_id: String in table:
		if raw_id.begins_with("_"):
			continue
		var base: Dictionary = table[raw_id]
		var id: String = str(swaps.get(raw_id, raw_id))
		if not _db.has_entry(&"enemies", id):
			continue
		# A swapped-in enemy keeps the slot's cost and weight (the Tale replaces the
		# grunt in its slot; Cinder Guests carry no pool weight of their own).
		var e: Dictionary = _db.enemy(raw_id) if _db.has_entry(&"enemies", raw_id) else _db.enemy(id)
		var entry: Dictionary = {
			"id": id,
			"cost": int(e.get("cost", base.get("cost", 1))),
			"weight": float(e.get("spawn_weight", base.get("weight", 1.0))) * float(mults.get(raw_id, 1.0)),
			"ranged": bool(e.get("ranged", base.get("ranged", false))),
			"max_per_wave": int(e.get("max_per_wave", base.get("max_per_wave", -1))),
			"requires_tag": str(e.get("requires_tag", base.get("requires_tag", ""))),
			"bodies": int(e.get("bodies", base.get("bodies", 1))),
		}
		if entry["requires_tag"] != "" and not room_tags.has(entry["requires_tag"]):
			continue
		if entry["cost"] <= 0 or entry["weight"] <= 0.0:
			continue
		out.append(entry)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"])
	return out


## Rule 3 and 4: draws enemies until the remaining budget is below the
## cheapest affordable cost. At most [param max_ranged] ranged enemies and each
## enemy's own [code]max_per_wave[/code]; with [param need_melee] the first
## draw is forced to a melee enemy when one is affordable.
func compose(wave_budget: int, pool: Array[Dictionary], max_ranged: int, need_melee: bool) -> Array[Dictionary]:
	var picked: Array[Dictionary] = []
	var counts: Dictionary = {}
	var ranged: int = 0
	var left: int = wave_budget
	while true:
		var options: Array[Dictionary] = []
		var weights: Array = []
		var force_melee: bool = need_melee and picked.is_empty()
		for e: Dictionary in pool:
			if e["cost"] > left:
				continue
			if e["ranged"] and (ranged >= max_ranged or force_melee):
				continue
			if e["max_per_wave"] >= 0 and int(counts.get(e["id"], 0)) >= e["max_per_wave"]:
				continue
			options.append(e)
			weights.append(e["weight"])
		if options.is_empty():
			if force_melee:
				need_melee = false
				continue
			break
		var i: int = _streams.pick_weighted(STREAM, weights)
		if i < 0:
			break
		var choice: Dictionary = options[i]
		picked.append(choice)
		counts[choice["id"]] = int(counts.get(choice["id"], 0)) + 1
		if choice["ranged"]:
			ranged += 1
		left -= choice["cost"]
	return picked


## The full wave plan for [param room]. [param ctx]: {"act", "row",
## "first_room" (bool), "tale_id", "boss_id", "extra_wave_enemy_id"}, and
## optionally "budget" (an event's start_fight budget, replacing F1),
## "extra_tags" (Array: tags added to the room's for the enemy pool) and
## "extra_grunt" (Fortune Bad Company: that many Cellar Grunts join wave 1).
func plan(room: Dictionary, ctx: Dictionary) -> Array[Dictionary]:
	var kind: String = str(room.get("kind", "fight"))
	var act: int = int(ctx.get("act", room.get("act", 1)))
	var authored: Array = room.get("waves", [])
	var waves: Array[Dictionary] = []
	if kind == "boss":
		waves = _authored(authored, act, str(ctx.get("boss_id", "")))
	elif kind == "elite":
		waves = _elite(room, authored, act, str(ctx.get("tale_id", "")))
	elif int(ctx.get("budget", 0)) > 0:
		var tagged: Dictionary = room.duplicate()
		var tags: Array = (room.get("tags", []) as Array).duplicate()
		for t: Variant in ctx.get("extra_tags", []):
			if not tags.has(t):
				tags.append(t)
		tagged["tags"] = tags
		waves = _fight(tagged, authored, act, int(ctx.get("row", 1)), str(ctx.get("tale_id", "")), int(ctx["budget"]))
	elif bool(ctx.get("first_room", false)):
		waves = _scripted_first(authored)
	else:
		waves = _fight(room, authored, act, int(ctx.get("row", 1)), str(ctx.get("tale_id", "")))
	var grunts: int = int(ctx.get("extra_grunt", 0))
	var grunt_id: String = _db.balance_string("rooms", "extra_grunt_id", "cellar_grunt")
	if grunts > 0 and not waves.is_empty() and _db.has_entry(&"enemies", grunt_id):
		for i: int in grunts:
			(waves[0]["spawns"] as Array).append({"enemy_id": grunt_id, "spawn_point": "", "bodies": 1})
	var extra: String = str(ctx.get("extra_wave_enemy_id", ""))
	if extra != "" and _db.has_entry(&"enemies", extra):
		waves.append({"delay_s": 0.0, "ignore_cap": true, "spawns": [{"enemy_id": extra, "spawn_point": "", "bodies": 1}]})
	var kept: Array[Dictionary] = []
	for w: Dictionary in waves:
		if not (w["spawns"] as Array).is_empty():
			kept.append(w)
	return kept


func _fight(room: Dictionary, authored: Array, act: int, row: int, tale_id: String, fixed_budget: int = 0) -> Array[Dictionary]:
	var tb: int = fixed_budget if fixed_budget > 0 else budget(row, _db.balance_int("rooms", "budget_base", 8), _db.balance_int("rooms", "budget_per_row", 2))
	var w: int = wave_count(tb, _db.balance_int("rooms", "wave_count_min_budget.two", 8), _db.balance_int("rooms", "wave_count_min_budget.three", 14))
	var shares: Variant = _db.balance_value("rooms", "wave_shares.%d" % w, [1.0])
	var parts: Array[int] = split(tb, shares if shares is Array else [1.0])
	var pool: Array[Dictionary] = pool_for(act, room.get("tags", []), tale_id)
	if pool.is_empty():
		return _authored(authored, act, "")
	var max_ranged: int = _db.balance_int("rooms", "max_ranged_per_wave", 2)
	var waves: Array[Dictionary] = []
	for i: int in parts.size():
		var hint: Dictionary = authored[mini(i, authored.size() - 1)] if not authored.is_empty() else {}
		var groups: Array[String] = _hint_groups(hint)
		var spawns: Array = []
		var drawn: Array[Dictionary] = compose(parts[i], pool, max_ranged, i == 0)
		for j: int in drawn.size():
			var group: String = groups[j % groups.size()] if not groups.is_empty() else ""
			spawns.append({"enemy_id": drawn[j]["id"], "spawn_point": group, "bodies": drawn[j]["bodies"]})
		waves.append({"delay_s": float(hint.get("delay_s", 0.0)), "ignore_cap": false, "spawns": spawns})
	return waves


func _elite(room: Dictionary, authored: Array, act: int, tale_id: String) -> Array[Dictionary]:
	var waves: Array[Dictionary] = _authored(authored, act, "")
	if waves.is_empty():
		return waves
	var pool: Array[Dictionary] = pool_for(act, room.get("tags", []), tale_id)
	var support: Array[Dictionary] = compose(_db.balance_int("rooms", "elite_support_budget", 6), pool,
		_db.balance_int("rooms", "max_ranged_per_wave", 2), false)
	var groups: Array[String] = _hint_groups(authored[0])
	# Only the elite itself comes from the authored wave; the support is the budget.
	var spawns: Array = (waves[0]["spawns"] as Array).slice(0, 1)
	waves[0]["spawns"] = spawns
	for j: int in support.size():
		var group: String = groups[(j + 1) % groups.size()] if not groups.is_empty() else ""
		spawns.append({"enemy_id": support[j]["id"], "spawn_point": group, "bodies": support[j]["bodies"]})
	waves.resize(1)
	return waves


func _scripted_first(authored: Array) -> Array[Dictionary]:
	var script: Variant = _db.balance_value("rooms", "first_room.waves", [])
	var waves: Array[Dictionary] = []
	if not (script is Array):
		return waves
	for i: int in (script as Array).size():
		var hint: Dictionary = authored[mini(i, authored.size() - 1)] if not authored.is_empty() else {}
		var groups: Array[String] = _hint_groups(hint)
		var spawns: Array = []
		var ids: Array = script[i]
		for j: int in ids.size():
			if _db.has_entry(&"enemies", str(ids[j])):
				var group: String = groups[j % groups.size()] if not groups.is_empty() else ""
				spawns.append({"enemy_id": str(ids[j]), "spawn_point": group, "bodies": 1})
		waves.append({"delay_s": float(hint.get("delay_s", 0.0)), "ignore_cap": false, "spawns": spawns})
	return waves


## The authored waves expanded by count; [param boss_override] replaces the
## first enemy of the first wave (Tale boss swaps).
func _authored(authored: Array, act: int, boss_override: String) -> Array[Dictionary]:
	var waves: Array[Dictionary] = []
	var pools: Variant = _db.balance_value("rooms", "pools.%d" % act, {})
	for i: int in authored.size():
		var w: Dictionary = authored[i]
		var spawns: Array = []
		for s: Dictionary in w.get("spawns", []):
			var id: String = str(s.get("enemy_id", ""))
			if i == 0 and spawns.is_empty() and boss_override != "" and _db.has_entry(&"enemies", boss_override):
				id = boss_override
			var bodies: int = 1
			if pools is Dictionary and (pools as Dictionary).has(id):
				bodies = int(pools[id].get("bodies", 1))
			for n: int in int(s.get("count", 1)):
				spawns.append({"enemy_id": id, "spawn_point": str(s.get("spawn_point", "")), "bodies": bodies})
		waves.append({"delay_s": float(w.get("delay_s", 0.0)), "ignore_cap": false, "spawns": spawns})
	return waves


static func _hint_groups(hint: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s: Variant in hint.get("spawns", []):
		if s is Dictionary:
			var p: String = str(s.get("spawn_point", ""))
			if not out.has(p):
				out.append(p)
	return out


func _tale_hooks(tale_id: String) -> Dictionary:
	if tale_id == "":
		return {}
	var hooks: Variant = _db.balance_value("rooms", "tale_hooks.%s" % tale_id, {})
	return hooks if hooks is Dictionary else {}

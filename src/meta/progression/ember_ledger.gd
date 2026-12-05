class_name EmberLedger
extends RefCounted
## Ember accrual during a run and the run-end total (meta-progression.md,
## Formulas: Embers per run; tavern-hub.md, Embers tally).
##
## [codeblock]
## E_run = floor(tip + sum_a M_act(a) x (fight x F_a + elite x L_a + boss x B_a)
##               + first_tale x T_first + hand_won x won)
##         + floor(G_end x gold_share / gold_divisor)
## [/codeblock]
## All rates come from [code]balance.meta.embers[/code]. Clears are counted
## per act in [member RunData.run_stats] (keys [code]embers.fight.a1[/code],
## ...), so the fractional act multipliers are floored once, at the end.
## [member RunData.embers_pending] always holds the whole Embers earned so far
## (rooms only while the run is live; the full total after [method finalise]).
##
## Usage (RunFlow):
## [codeblock]
## var ledger := EmberLedger.new(GameData.db)
## ledger.record_clear(RunState.data, &"fight", RunState.data.act)
## # run end, after StoryRecorder:
## var total: int = ledger.finalise(RunState.data, won, tale_first)
## Profile.data.add_embers(RunState.data.embers_pending)
## [/codeblock]

## Node kinds that earn Embers.
const KINDS: Array[StringName] = [&"fight", &"elite", &"boss"]
const FINAL_KEY: String = "embers.finalised"

var _db: GameDb


func _init(db: GameDb) -> void:
	_db = db


## Counts one cleared node of [param kind] in [param act] and refreshes
## [member RunData.embers_pending]. Unknown kinds earn nothing.
func record_clear(run: RunData, kind: StringName, act: int) -> void:
	if not KINDS.has(kind):
		return
	var key: String = "embers.%s.a%d" % [kind, act]
	run.run_stats[key] = int(run.run_stats.get(key, 0)) + 1
	if int(run.run_stats.get(FINAL_KEY, 0)) == 0:
		run.embers_pending = int(floorf(nodes_total(run)))


## The act multiplier M_act for [param act] (1-based).
func act_mult(act: int) -> float:
	var mults: Array = _db.balance_value("meta", "embers.act_mult", [1.0])
	if mults.is_empty():
		return 1.0
	return float(mults[clampi(act - 1, 0, mults.size() - 1)])


## Embers from one kind of clear across every act, unfloored.
func kind_total(run: RunData, kind: StringName) -> float:
	var rate: float = _db.balance_float("meta", "embers." + String(kind), 0.0)
	var total: float = 0.0
	var acts: int = (_db.balance_value("meta", "embers.act_mult", [1.0]) as Array).size()
	for a: int in range(1, acts + 1):
		total += act_mult(a) * rate * float(run.run_stats.get("embers.%s.a%d" % [kind, a], 0))
	return total


## E_nodes: rooms, elites and bosses, unfloored.
func nodes_total(run: RunData) -> float:
	var total: float = 0.0
	for k: StringName in KINDS:
		total += kind_total(run, k)
	return total


## E_gold = floor(gold x gold_share / gold_divisor).
func gold_embers(gold: int) -> int:
	var share: float = _db.balance_float("meta", "embers.gold_share", 0.5)
	var divisor: float = maxf(1.0, _db.balance_float("meta", "embers.gold_divisor", 10.0))
	return int(floorf(float(maxi(0, gold)) * share / divisor))


## The tally lines (non-zero only) and total for a run that ends now.
## Returns {"lines": [{"id", "label", "amount": float}], "total": int}.
func breakdown(run: RunData, won: bool, tale_first: bool) -> Dictionary:
	var lines: Array[Dictionary] = []
	var tip: float = _db.balance_float("meta", "embers.tip", 5.0)
	var hand: float = _db.balance_float("meta", "embers.hand_won", 25.0) if won else 0.0
	var tale: float = _db.balance_float("meta", "embers.first_tale", 20.0) if tale_first else 0.0
	var rooms: float = kind_total(run, &"fight")
	var elites: float = kind_total(run, &"elite")
	var bosses: float = kind_total(run, &"boss")
	var gold: int = gold_embers(run.gold)
	for l: Array in [["tip", "Mara's tip", tip], ["rooms", "Rooms cleared", rooms], ["elites", "Elites", elites],
			["bosses", "Bosses", bosses], ["hand", "Hand won", hand], ["tale", "New Tale completed", tale],
			["gold", "Gold converted", float(gold)]]:
		if float(l[2]) > 0.0:
			lines.append({"id": l[0], "label": l[1], "amount": float(l[2])})
	var total: int = int(floorf(tip + rooms + elites + bosses + tale + hand)) + gold
	return {"lines": lines, "total": total}


## Fixes the run's Ember total into [member RunData.embers_pending] (once;
## later calls return the stored total). Returns the total.
func finalise(run: RunData, won: bool, tale_first: bool) -> int:
	if int(run.run_stats.get(FINAL_KEY, 0)) > 0:
		return run.embers_pending
	run.embers_pending = int(breakdown(run, won, tale_first)["total"])
	run.run_stats[FINAL_KEY] = 1
	return run.embers_pending

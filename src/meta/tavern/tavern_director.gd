class_name TavernDirector
extends RefCounted
## The tavern visit's rules (tavern-hub.md, Core Rules: pre-run flow; Edge
## Cases): the visit seed, Tonight's Tale offer, Pip's item, what the cellar
## door still needs, and the start_run options.
##
## A visit lasts from one run to the next and is keyed by the runs_started
## flag. Its state lives in [member ProfileData.tavern]:
## [codeblock]
## {"visit": 2, "seed": "8812...", "offer": ["rat_court", "debt_called_in", "missing_brewer"],
##  "tale_id": "rat_court", "pip_item": "firepot", "pip_bought": false, "story_recorded_run": 7}
## [/codeblock]
## The visit seed is the coming run's seed (d20-resolution.md R13), so the
## Tale offer, Pip's item and the Fortune Roll are reproducible and survive a
## reload. The seed's streams are a private [RngStreams]; the run itself
## restarts its streams from the same seed.
##
## Usage:
## [codeblock]
## var dir := TavernDirector.new(db, Profile.data, flags)
## dir.ensure_visit(Rng.streams.cosmetic())
## if dir.door_open(fortune): RunState.flow.start_run(dir.run_options(fortune))
## [/codeblock]

## The cellar door opened (after the run start was recorded).
signal cellar_door_opened(options: Dictionary)

const VISIT: String = "visit"
const SEED: String = "seed"
const OFFER: String = "offer"
const TALE: String = "tale_id"
const PIP_ITEM: String = "pip_item"
const PIP_BOUGHT: String = "pip_bought"

var _db: GameDb
var _profile: ProfileData
var _flags: FlagStore
var _streams: RngStreams = RngStreams.new()


func _init(db: GameDb, profile: ProfileData, flags: FlagStore) -> void:
	_db = db
	_profile = profile
	_flags = flags


## Starts a new visit when the stored one belongs to an older night: draws
## the seed (from [param seed_source], a cosmetic generator), Tonight's Tale
## offer and Pip's item. Returns true when a new visit began.
func ensure_visit(seed_source: RandomNumberGenerator) -> bool:
	var t: Dictionary = _profile.tavern
	var visit: int = _flags.get_int("runs_started")
	var fresh: bool = int(t.get(VISIT, -1)) != visit or str(t.get(SEED, "")).is_empty()
	if fresh:
		var seed_value: int = (int(seed_source.randi()) << 31) ^ int(seed_source.randi())
		t[VISIT] = visit
		t[SEED] = str(absi(seed_value))
		t[TALE] = ""
		t[PIP_BOUGHT] = false
	_streams.begin_run(run_seed())
	if fresh:
		var drawn: Array = _profile.unlocked(StoryRecorder.DRAWN)
		var drawn_offer: Array[String] = TaleCatalogue.new(_db).offer(_flags, _flags.get_string("last_run.tale"), drawn, _streams.stream(&"events"))
		t[OFFER] = drawn_offer
		t[PIP_ITEM] = Unlocks.new(_db, _flags).draw_pip_item(_streams.stream(&"loot"))
		_profile.fortune.erase(FortuneSession.PENDING)
	return fresh


## The visit's streams (fortune stream for the Fortune Roll).
func streams() -> RngStreams:
	return _streams


## The coming run's seed.
func run_seed() -> int:
	return str(_profile.tavern.get(SEED, "0")).to_int()


## Tonight's offered Tale ids.
func offer() -> Array:
	return _profile.tavern.get(OFFER, [])


## The chosen Tale id, or "".
func chosen_tale() -> String:
	return str(_profile.tavern.get(TALE, ""))


## Chooses Tonight's Tale (only from the offer). Returns false otherwise.
func choose_tale(tale_id: String) -> bool:
	if not offer().has(tale_id):
		return false
	_profile.tavern[TALE] = tale_id
	return true


## Sets the background (only an unlocked one). Returns false otherwise.
func choose_background(background_id: String) -> bool:
	if not Unlocks.new(_db, _flags).is_background_unlocked(background_id):
		return false
	return _flags.set_value("background", background_id)


## Tonight's Pip item id, or "".
func pip_item() -> String:
	return str(_profile.tavern.get(PIP_ITEM, ""))


## True once Pip's item was bought this visit.
func pip_bought() -> bool:
	return bool(_profile.tavern.get(PIP_BOUGHT, false))


## Buys Pip's item with Embers. Returns false when already bought or unaffordable.
func buy_pip_item() -> bool:
	if pip_bought() or pip_item().is_empty():
		return false
	var row: Dictionary = Unlocks.new(_db, _flags).pip_row(pip_item())
	if row.is_empty() or not _profile.spend_embers(int(row.get("embers", 0))):
		return false
	_profile.tavern[PIP_BOUGHT] = true
	return true


## Speaker ids whose required step is still missing, in walking order:
## "mara" (Background), "tobin" (Tale), "ysolde" (Fortune Roll).
func missing(fortune: FortuneSession) -> Array[String]:
	var out: Array[String] = []
	if _flags.get_string("background").is_empty():
		out.append("mara")
	if chosen_tale().is_empty():
		out.append("tobin")
	if fortune == null or not fortune.has_result():
		out.append("ysolde")
	return out


## True when the cellar door may open.
func door_open(fortune: FortuneSession) -> bool:
	return missing(fortune).is_empty()


## The options for [method RunFlow.start_run]. Extra keys beyond the contract
## ("fortune_luck_spent", "pip_item", "fortune_row") are additive.
func run_options(fortune: FortuneSession) -> Dictionary:
	var p: Dictionary = fortune.pending() if fortune != null else {}
	return {
		"tale_id": chosen_tale(),
		"background_id": _flags.get_string("background"),
		"fortune_result_id": str(p.get("result_id", "")),
		"fortune_value": int(p.get("row", 0)),
		"fortune_row": int(p.get("row", 0)),
		"fortune_luck_spent": bool(p.get("rerolled", false)),
		"pip_item": pip_item() if pip_bought() else "",
		"seed": run_seed(),
	}


## Opens the cellar door: makes the Fortune result stand, records the Tale
## as drawn, ends the visit (the next arrival draws a fresh one) and returns
## the options. RunFlow.start_run counts runs_started.
## Returns {} when something required is missing.
func descend(fortune: FortuneSession) -> Dictionary:
	if not door_open(fortune):
		return {}
	fortune.accept()
	var options: Dictionary = run_options(fortune)
	StoryRecorder.new(_db, _flags, _profile, null).record_run_start(chosen_tale(), false)
	fortune.clear()
	_profile.tavern[VISIT] = -1
	_profile.tavern[TALE] = ""
	_profile.tavern[PIP_BOUGHT] = false
	cellar_door_opened.emit(options)
	return options

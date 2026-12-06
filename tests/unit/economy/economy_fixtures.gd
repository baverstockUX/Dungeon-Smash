extends RefCounted
## In-memory fixtures for events and economy unit tests (no file I/O).
## Preload it: const Fx := preload("res://tests/unit/economy/economy_fixtures.gd")

## The balance.economy values the tests rely on (mirrors data/balance/economy.json).
static func economy_balance() -> Dictionary:
	return {
		"act_mult_step": 0.5, "price_mult_step": 0.15, "luck_cap": 3,
		"ember_conversion": {"share": 0.5, "gold_per_ember": 10},
		"prices": {"relic": {"common": 90, "uncommon": 140, "rare": 220}, "spell_scroll": 70, "luck_token": 60,
			"weapon": 110, "whet": 100, "reroll_base": 25, "reroll_step": 15, "debt_settle": 150,
			"debt_settle_haggled": 100, "debt_notice_discount": 30},
		"discount": {"charm_per_point": 0.05, "cap": 0.40},
		"haggle": {"dc": 12, "success_discount": 0.15, "nat20_discount": 0.30, "nat1_surcharge": 0.10},
		"merchant": {"relic_slots": {"1": [[100, 0, 0], [60, 40, 0], [0, 75, 25]], "2": [[100, 0, 0], [60, 40, 0], [0, 75, 25]],
			"3": [[100, 0, 0], [50, 50, 0], [0, 70, 30]]}, "letter_of_credit_slot": [50, 50, 0],
			"letter_of_credit_forge_id": "letter_of_credit", "consumable_slots": 2, "weapon_chance": 0.40,
			"weapon_tier_max": 3, "debt_tale_id": "debt_called_in", "debt_settled_flag": "run.tale_progress.debt_settled",
			"debt_notice_flag": "run.tale_progress.debt_paid_30", "debt_relic_id": "receipt_in_full",
			"excluded_consumables": ["cask_of_healing_ale"]},
		"hearth": {"rest_pct": 0.30, "weapon_tier_max": 3, "kettle_forge_id": "hearth_kettle"},
		"treasure": {"base_gold": 30, "scroll_chance": 0.25, "weapon_chance": 0.20, "locked_chance": 0.30, "lock_dc": 12,
			"bonus_gold": 20, "nat20_bonus_gold": 40, "trap_save_stat": "wits", "trap_save_dc": 12, "trap_damage": 8},
		"relic_weights": {"elite": {"1": [60, 33, 7]}, "treasure": {"1": [70, 25, 5], "2": [55, 35, 10], "3": [40, 42, 18]},
			"event": {"1": [75, 22, 3], "2": [60, 32, 8], "3": [45, 40, 15]}, "rare_pity_step": 4, "empty_pool_gold": 25},
		"belt": {"slots": 2, "pouch_forge_id": "belt_pouch", "pouch_slots": 3},
		"weapon_found": {"masterwork_forge_id": "brennas_masterwork"},
		"events": {"unseen_weight_mult": 2.0, "great_margin": 5, "max_damage_pct": 15, "max_hp_floor": 50, "stat_cap": 5,
			"situational_cap": 5, "low_hp_warning_pct": 25, "max_text_chars": 320, "max_label_chars": 40,
			"dc_names": {"8": "Easy", "12": "Medium", "16": "Hard", "20": "Heroic"},
			"fallback_event_id": "quiet_corner",
			"conditions": {"brave": {"name": "Brave", "stat": "might", "value": 1, "rooms": 2},
				"inspired": {"name": "Inspired", "check_bonus": 2, "uses": 1}},
			"weight_rules": [{"event_id": "story_event", "mult": 3, "when": [{"flag": "brother_seen", "op": "==", "value": false}]}],
			"tale_rules": {"drowned_choir": {"pool_tag": {"2": "song_eligible"},
				"transform": {"tag": "song_eligible", "act": 2, "check_stat": "wits", "dc_min": 12}}}},
	}


## A registry with the production vocabulary plus a stand-in for relic modifiers.
static func registry() -> EffectRegistry:
	var r := EffectRegistry.new()
	EventEffects.register(r)
	r.register(&"build_modifier", func(_e: Dictionary, _c: EffectContext) -> void: pass,
		{"key": {"type": "string"}, "value": {"type": "number"}, "stat": {"type": "string", "optional": true}})
	return r


static func opt(id: String, text: String, success: Array, failure: Variant = null, check: Variant = null, cost: Dictionary = {}) -> Dictionary:
	var o: Dictionary = {"id": id, "text": text, "check": check, "success": success}
	if failure != null:
		o["failure"] = failure
	if not cost.is_empty():
		o["cost"] = cost
	return o


static func event(id: String, acts: Array, options: Array, extra: Dictionary = {}) -> Dictionary:
	var e: Dictionary = DataFactory.make_event({"id": id, "title": id.capitalize(), "acts": acts, "weight": 10,
		"once_per_run": true, "options": options})
	e.merge(extra, true)
	return e


static func leave() -> Dictionary:
	return opt("leave", "Leave", [{"type": "nothing"}])


static func events() -> Array:
	return [
		event("strongbox", [1], [
			opt("force", "Force it open", [{"type": "gold", "amount": 45}], [{"type": "damage_pct", "pct": 8}], {"stat": "might", "dc": 8}),
			opt("pick", "Pick the lock", [{"type": "gold", "amount": 35}, {"type": "great", "effects": [{"type": "relic", "rarity": "common"}]}],
				[{"type": "damage_pct", "pct": 10}, {"type": "fumble", "effects": [{"type": "luck", "amount": -1}]}], {"stat": "finesse", "dc": 12}),
			leave()]),
		event("wager", [1], [
			opt("bet", "Wager 15 gold", [{"type": "gold", "amount": 60}], [], {"stat": "charm", "dc": 12}, {"gold": 15}),
			opt("trade", "Trade a trinket", [{"type": "lose_relic", "rarity": "common"}, {"type": "relic", "rarity": "uncommon"}]),
			opt("blood", "Offer blood", [{"type": "max_hp", "amount": -20}]),
			leave()]),
		event("story_event", [1], [leave(), opt("look", "Look", [{"type": "set_flag", "flag": "brother_seen", "value": true}])],
			{"requires": [{"flag": "brother_found", "op": "==", "value": false}]}),
		event("song_a", [2], [opt("sing", "Sing", [{"type": "luck", "amount": 1}], [], {"stat": "charm", "dc": 8}), leave()], {"tags": ["song_eligible"]}),
		event("plain_b", [2], [opt("look", "Look", [{"type": "nothing"}]), leave()]),
		event("tale_ev", [1], [opt("go", "Go", [{"type": "set_flag", "flag": "run.tale_progress.done", "value": true}]), leave()],
			{"tale_only": "missing_brewer", "placement": {"act": 1, "rows": [2, 2]}}),
		event("quiet_corner", [1, 2, 3], [opt("rest", "Rest", [{"type": "heal_pct", "pct": 10}]), leave()], {"weight": 0, "tags": ["fallback"]}),
	]


static func relics() -> Array:
	return [
		DataFactory.make_relic({"id": "penny", "name": "Penny", "rarity": "common"}),
		DataFactory.make_relic({"id": "lozenge", "name": "Silver Tongue Lozenge", "rarity": "common",
			"effects": [{"type": "build_modifier", "key": "check_bonus", "value": 2, "stat": "charm"}]}),
		DataFactory.make_relic({"id": "ledger_page", "name": "Merchant's Ledger Page", "rarity": "uncommon",
			"effects": [{"type": "build_modifier", "key": "price_pct", "value": -0.1}, {"type": "build_modifier", "key": "haggle_bonus", "value": 2}]}),
		DataFactory.make_relic({"id": "golden_chain", "name": "Golden Chain", "rarity": "boss", "tags": ["boss"],
			"effects": [{"type": "build_modifier", "key": "price_pct", "value": 0.25}]}),
		DataFactory.make_relic({"id": "receipt_in_full", "name": "Receipt in Full", "rarity": "common", "tags": ["tale_only"],
			"effects": [{"type": "build_modifier", "key": "price_pct", "value": -0.1}]}),
		DataFactory.make_relic({"id": "twin_coin", "name": "Twin-Faced Coin", "rarity": "rare",
			"effects": [{"type": "build_modifier", "key": "check_advantage", "value": 1, "stat": "all"}]}),
		DataFactory.make_relic({"id": "hals_lantern", "name": "Hal's Lantern", "rarity": "rare", "tags": ["tale_only"],
			"effects": [{"type": "build_modifier", "key": "hearth_rest_pct", "value": 0.45}, {"type": "build_modifier", "key": "hearth_rest_luck", "value": 1}]}),
	]


static func consumables() -> Array:
	return [
		{"id": "healing_draught", "name": "Healing Draught", "description": "Heals.", "price": {"gold": 40}, "effects": [{"type": "heal_pct", "pct": 35}]},
		{"id": "firepot", "name": "Firepot", "description": "Burns.", "price": {"gold": 35},
			"effects": [{"type": "throw", "id": "firepot", "damage": 40, "radius": 96, "range": 320}]},
		{"id": "cask_of_healing_ale", "name": "Cask", "description": "Three sips.", "price": {},
			"effects": [{"type": "heal", "amount": 20}, {"type": "charges", "count": 3}]},
	]


static func spells() -> Array:
	return [
		{"id": "firebolt", "name": "Firebolt", "mana_cost": 25, "cooldown_s": 0.4, "power": 30, "effects": []},
		{"id": "ward", "name": "Ward", "mana_cost": 35, "cooldown_s": 6.0, "power": 25, "effects": []},
		{"id": "blink", "name": "Blink", "mana_cost": 20, "cooldown_s": 0.6, "power": 0, "effects": []},
	]


## A GameDb with the fixtures above; [param overrides] replaces whole files.
static func db(overrides: Dictionary = {}) -> GameDb:
	var files: Dictionary = {
		"events.json": DataFactory.envelope("events", events()),
		"relics.json": DataFactory.envelope("relics", relics()),
		"consumables.json": DataFactory.envelope("consumables", consumables()),
		"spells.json": DataFactory.envelope("spells", spells()),
		"flags.json": DataFactory.envelope("flags", [
			DataFactory.make_flag({"id": "brother_found", "type": "bool", "default": false}),
			DataFactory.make_flag({"id": "brother_seen", "type": "bool", "default": false}),
			DataFactory.make_flag({"id": "event_seen.*", "type": "int", "default": 0}),
			DataFactory.make_flag({"id": "tale_completed.*", "type": "int", "default": 0})]),
		"balance/economy.json": DataFactory.balance_file("economy", economy_balance()),
		# tale_only is a schema ref to tales: the Tale event's Tale must exist.
		"tales.json": DataFactory.envelope("tales", [tale_stub("missing_brewer")]),
	}
	files.merge(overrides, true)
	return DataFactory.db(files, registry())


## A minimal valid tales.json entry for [param id] (no changes of its own).
static func tale_stub(id: String) -> Dictionary:
	return {"id": id, "name": id.capitalize(), "ledger_text": "A Tale.", "unlock": [], "run_effects": [],
		"boss_overrides": {}, "extra_event_ids": [], "room_tags": [], "completion": [],
		"completion_flag": "tale_completed.%s" % id}


## A run in [param act] with typical numbers.
static func run(act: int = 1) -> RunData:
	var r := RunData.new()
	r.run_id = 1
	r.status = RunData.STATUS_ACTIVE
	r.act = act
	r.row = 3
	r.node_id = "a%d_r3_n0" % act
	r.hp = 80
	r.max_hp = 120
	r.gold = 100
	r.luck = 1
	r.spell_id = "firebolt"
	r.weapon_id = "shortsword"
	return r


## Fixed-seed streams.
static func streams(seed_value: int = 1234) -> RngStreams:
	var s := RngStreams.new()
	s.begin_run(seed_value)
	return s


## A stat provider returning [param stats] (stat name -> modifier), 0 otherwise.
static func stats(values: Dictionary = {}) -> Callable:
	return func(stat: StringName) -> int: return int(values.get(String(stat), 0))

class_name TaleCaption
extends RefCounted
## Old Tobin's one-sentence retelling of the last run, captioned under the
## arrival bell (dialogue-and-story.md, Tobin's tales; tavern-hub.md arrival
## beat). Built from the "tobin_tales" fragment pool: the most specific
## eligible opening ("open_*") joined to the most specific eligible close
## ("close_*"), with {weapon_name}, {background_name}, {killer_a} and
## {act_name} filled.
##
## Usage:
## [codeblock]
## var text: String = TaleCaption.compose(db, flags)
## if text != "": caption.show_text(text)
## [/codeblock]

## The speaker id holding the fragments.
const SPEAKER: String = "tobin_tales"


## The caption for the last run, or "" before the first run ends.
static func compose(db: GameDb, flags: FlagStore) -> String:
	if flags.get_string("last_run.result").is_empty():
		return ""
	var lines: Array = db.speaker(SPEAKER).get("lines", [])
	var opening: Dictionary = best_fragment(lines, "open_", flags)
	var closing: Dictionary = best_fragment(lines, "close_", flags)
	if opening.is_empty() or closing.is_empty():
		return ""
	var text: String = "%s %s" % [str(opening.get("text", "")), str(closing.get("text", ""))]
	return DialogueRunner.fill_text(text, db, flags)


## The eligible fragment whose id starts with [param prefix] that has the
## most conditions (ties: highest priority, then file order). {} when none.
static func best_fragment(lines: Array, prefix: String, flags: FlagStore) -> Dictionary:
	var ev: ConditionEvaluator = flags.evaluator()
	var best: Dictionary = {}
	var best_conds: int = -1
	var best_priority: int = 0
	for l: Variant in lines:
		if not (l is Dictionary) or not str(l.get("id", "")).begins_with(prefix):
			continue
		var conds: Array = l.get("conditions", [])
		if not ev.evaluate_all(conds):
			continue
		var pr: int = int(l.get("priority", 0))
		if conds.size() > best_conds or (conds.size() == best_conds and pr > best_priority):
			best = l
			best_conds = conds.size()
			best_priority = pr
	return best

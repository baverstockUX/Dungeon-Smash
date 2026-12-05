class_name RollText
extends RefCounted
## Turns a [RollResult] into the words the player reads (d20-resolution.md
## R10, hud-and-menus.md rule 4). Static and pure; unit-tested.
##
## Every non-zero modifier is listed by its source name and the listed values
## always add up to the shown total (d20 AC 11): any part of
## [member RollResult.modifier] not named in [member RollResult.modifier_parts]
## is listed as one extra line.
## [codeblock]
## RollText.equation(result)  # "14 + Charm 2 + Old Hand 1 = 17"
## [/codeblock]

const STAT_NAMES: Dictionary[StringName, String] = {
	&"might": "Might", &"finesse": "Finesse", &"wits": "Wits", &"charm": "Charm",
}


## Display name of a stat id ("Charm"), or "" for none.
static func stat_name(stat: StringName) -> String:
	return STAT_NAMES.get(stat, String(stat).capitalize())


## The modifier lines in display order: [{"label": "Charm", "value": 2}].
## Zero values are dropped; an unexplained remainder is added as "Other"
## (or "Row limit" on a Fortune Roll, where the row is clamped).
static func lines(r: RollResult) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var listed: int = 0
	for part: Dictionary in r.modifier_parts:
		var v: int = int(part.get("value", 0))
		if v == 0:
			continue
		out.append({"label": str(part.get("label", "")), "value": v})
		listed += v
	var rest: int = r.modifier - listed
	if rest != 0:
		out.append({"label": "Row limit" if r.kind == &"fortune" else "Other", "value": rest})
	return out


## One modifier line as a tag: "+2 Charm".
static func tag(line: Dictionary) -> String:
	return "%s %s" % [UiFormat.signed(int(line.get("value", 0))), str(line.get("label", ""))]


## The full sum: "14 + Charm 2 + Old Hand 1 = 17", or "14 - Wits 1 = 13".
## With no modifiers: "14".
static func equation(r: RollResult) -> String:
	var ls: Array[Dictionary] = lines(r)
	if ls.is_empty():
		return str(r.natural)
	var text: String = str(r.natural)
	for line: Dictionary in ls:
		var v: int = int(line["value"])
		text += " %s %s %d" % ["+" if v >= 0 else "-", line["label"], absi(v)]
	return text + " = %d" % r.total()


## The target line: "DC 16 (Hard)" for checks and saves, "Row 14" for the
## Fortune Roll, "" for attacks.
static func target(r: RollResult, tiers: Array) -> String:
	match r.kind:
		&"fortune":
			return "Row %d" % r.total()
		&"attack":
			return ""
	return UiFormat.dc_label(r.dc, tiers)


## "SUCCESS" or "FAILURE" (a Fortune Roll reads "FATE").
static func verdict(r: RollResult) -> String:
	if r.kind == &"fortune":
		return "FATE"
	return "SUCCESS" if r.success else "FAILURE"


## "NATURAL 20", "NATURAL 1" or "" (shown whatever the modifiers).
static func natural_tag(r: RollResult) -> String:
	if r.natural == 20:
		return "NATURAL 20"
	if r.natural == 1:
		return "NATURAL 1"
	return ""


## Floating attack text: "NAT 20! CRIT", "CRIT (18)", "FUMBLE", or "" for a
## plain hit. With [param show_all] a plain hit shows its natural ("12").
static func attack_popup(r: RollResult, show_all: bool = false) -> String:
	if r.is_crit:
		return "NAT 20! CRIT" if r.natural == 20 else "CRIT (%d)" % r.natural
	if r.is_fumble:
		return "FUMBLE"
	return str(r.natural) if show_all else ""


## The real-time save card: "SAVE 13 + Wits 2 = 15 vs 12: SAVED" or "FAILED".
static func save_card(r: RollResult) -> String:
	var sum: String = equation(r)
	if lines(r).is_empty():
		sum = str(r.total())
	return "SAVE %s vs %d: %s" % [sum, r.dc, "SAVED" if r.success else "FAILED"]


## The Luck reroll offer: "Spend Luck (2 left)".
static func luck_offer(luck: int) -> String:
	return "Spend Luck (%d left)" % luck

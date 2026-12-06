class_name UiFormat
extends RefCounted
## Pure display formulas and text formatting for HUD and menus
## (hud-and-menus.md Formulas 1 to 6). No nodes, no autoloads: every function
## is static and unit-tested in tests/unit/ui/ui_format_test.gd.

## The text-size steps the settings offer (hud-and-menus.md rule 1).
const SCALE_STEPS: Array[int] = [100, 125, 150]


## Formula 6: filled width of a [param width] px bar for [param value] of
## [param max_value]. At least 1 px while the value is above 0, so a living
## player never shows an empty bar.
## [codeblock]
## UiFormat.bar_fill(120, 1, 110)  # 1
## [/codeblock]
static func bar_fill(width: int, value: float, max_value: float) -> int:
	if max_value <= 0.0 or value <= 0.0:
		return 0
	var w: int = floori(width * clampf(value / max_value, 0.0, 1.0))
	return maxi(w, 1)


## Formula 2: minimum touch target in viewport px for CSS scale [param s]
## (CSS px per viewport px) and a minimum of [param min_css] CSS px.
static func touch_target(s: float, min_css: float = 44.0) -> int:
	if s <= 0.0:
		return int(min_css)
	return ceili(snappedf(min_css / s, 0.0001))


## Formula 1: the smallest UI scale step (percent) that keeps Body text
## (the Body role size) at 12 CSS px or more for CSS scale [param s]. Falls
## back to the largest step.
static func auto_ui_scale_pct(s: float) -> int:
	var body: float = float(UiThemeBuilder.role_size(&"body"))
	for pct: int in SCALE_STEPS:
		if body * pct / 100.0 * s >= 12.0 - 0.0001:
			return pct
	return SCALE_STEPS[SCALE_STEPS.size() - 1]


## Formula 3: right edge of the HUD's right cluster. [param c] is the touch
## layout scale; [param touch_shown] false gives the plain 634 edge.
static func right_edge(viewport_w: float, touch_shown: bool, c: float = 1.0) -> float:
	if not touch_shown:
		return viewport_w - 6.0
	return viewport_w - (74.0 + 20.0) * c - 6.0


## Formula 5: the natural needed and the shown chance for a check at
## [param dc] with total modifier [param m]. Returns {"need": int, "chance": float}.
static func odds(dc: int, m: int) -> Dictionary:
	var need: int = dc - m
	var p: float = clampf((21.0 - need) / 20.0, 0.05, 0.95)
	return {"need": need, "chance": p}


## Formula 5 as shown on an option: "need 10+, 55%"; "need 20, 5%" at the top,
## "need 2+" at the bottom.
static func odds_text(dc: int, m: int) -> String:
	var o: Dictionary = odds(dc, m)
	var need: int = clampi(int(o["need"]), 2, 20)
	var need_text: String = "need 20" if need >= 20 else "need %d+" % need
	return "%s, %d%%" % [need_text, roundi(float(o["chance"]) * 100.0)]


## "+2", "-1", "+0".
static func signed(value: int) -> String:
	return ("+%d" % value) if value >= 0 else ("%d" % value)


## "84/110".
static func fraction(value: int, max_value: int) -> String:
	return "%d/%d" % [maxi(value, 0), maxi(max_value, 0)]


## True when [param hp] is at or below [param pct] of [param max_hp] and above 0.
static func is_low(hp: int, max_hp: int, pct: float) -> bool:
	return hp > 0 and max_hp > 0 and float(hp) / float(max_hp) <= pct


## Relic strip overflow: how many icons to draw and the "+N" count.
## Returns {"shown": int, "extra": int}.
static func strip_overflow(count: int, cap: int) -> Dictionary:
	if cap <= 0:
		return {"shown": 0, "extra": count}
	if count <= cap:
		return {"shown": count, "extra": 0}
	# The last place holds "+N", so cap - 1 icons are drawn.
	return {"shown": cap - 1, "extra": count - (cap - 1)}


## "Act 2, row 5". Row 0 (not on the map yet) gives just "Act 2".
static func act_row(act: int, row: int) -> String:
	if row <= 0:
		return "Act %d" % act
	return "Act %d, row %d" % [act, row]


## A DC with its tier name: "DC 16 (Hard)". [param tiers] is
## balance.ui.dc_tiers: [{"max": 8, "name": "Easy"}, ...] in ascending order.
static func dc_label(dc: int, tiers: Array) -> String:
	for tier: Variant in tiers:
		if tier is Dictionary and dc <= int(tier.get("max", 0)):
			return "DC %d (%s)" % [dc, str(tier.get("name", ""))]
	return "DC %d" % dc


## A percentage label for sliders: "80%".
static func percent(value: int) -> String:
	return "%d%%" % value


## Fraction of the way from one level to the next, 0.0 to 1.0.
## [param need] 0 or less (level cap) gives 1.0.
static func xp_fraction(xp: int, need: int) -> float:
	if need <= 0:
		return 1.0
	return clampf(float(xp) / float(need), 0.0, 1.0)

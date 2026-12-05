class_name UiPalette
extends RefCounted
## The art bible master palette (art-bible.md section 4.1) and the UI's
## semantic colours (section 4.3), with a colour-blind safe alternate set.
##
## Views read colours from here, never from literals. Semantic lookups go
## through [method semantic] so the colour-blind palette swap
## (save-and-settings.md "Colour-blind safe palette") changes them in one place.
## [codeblock]
## label.add_theme_color_override("font_color", UiPalette.semantic(&"crit", cb))
## [/codeblock]

# Neutrals
const INK := Color("#0E0A12")
const SOOT := Color("#1C1622")
const UMBRA := Color("#2E2536")
const DUSK := Color("#463B4F")
const ASH := Color("#6A5E6E")
const PEWTER := Color("#988C94")
const BONE := Color("#CBBFB8")
const CANDLE := Color("#F4EDE1")
# Oak and skin
const CHAR := Color("#3A1F1A")
const DARK_OAK := Color("#5C3324")
const OAK := Color("#85502F")
const TAN := Color("#B07444")
const HONEY := Color("#D9A066")
const STRAW := Color("#F2CF8C")
# Ember
const WINE := Color("#4A1420")
const BLOOD := Color("#7A1F2B")
const EMBER_RED := Color("#B3322F")
const FLAME := Color("#E0602F")
const GOLD := Color("#F7A13B")
const SPARK := Color("#FFE27A")
# Stone and night
const DEEP := Color("#142033")
const SLATE := Color("#1F3550")
const STEEL := Color("#2F5470")
const DAMP := Color("#4C7F94")
const FROST := Color("#7FB3B8")
const ICE := Color("#C2E3DC")
# Moss
const MOSS_DARK := Color("#25381F")
const MOSS := Color("#4F6B2E")
const LICHEN := Color("#94B04A")
# Arcane
const ARCANE_DEEP := Color("#3D2459")
const ARCANE := Color("#6B3F8C")
const ARCANE_LIGHT := Color("#A574C9")
# Hearthlight accent ramp (allowed in UI)
const HEARTH_3 := Color("#A84A18")
const HEARTH_4 := Color("#E07B23")
const HEARTH_5 := Color("#FFB54D")
const HEARTH_6 := Color("#FFE8B0")

## Default semantic colours (art bible 4.3).
const SEMANTIC: Dictionary[StringName, Color] = {
	&"crit": GOLD,
	&"crit_hi": SPARK,
	&"fumble": PEWTER,
	&"success": LICHEN,
	&"failure": EMBER_RED,
	&"hp": BLOOD,
	&"hp_back": WINE,
	&"hp_chip": STRAW,
	&"mana": DAMP,
	&"mana_back": DEEP,
	&"xp": HONEY,
	&"hostile": EMBER_RED,
	&"rarity_common": PEWTER,
	&"rarity_uncommon": FROST,
	&"rarity_rare": GOLD,
	&"rarity_boss": SPARK,
	&"text": CANDLE,
	&"text_dim": BONE,
	&"damage_taken": EMBER_RED,
}

## Colour-blind safe overrides: blue and orange families stay apart under
## deuteranopia, protanopia and tritanopia; shapes and words still back
## every pair (hud-and-menus.md rule 2).
const SEMANTIC_SAFE: Dictionary[StringName, Color] = {
	&"crit": SPARK,
	&"fumble": ASH,
	&"success": FROST,
	&"failure": FLAME,
	&"hp": FLAME,
	&"hp_back": CHAR,
	&"mana": ICE,
	&"hostile": FLAME,
	&"rarity_uncommon": ICE,
	&"damage_taken": FLAME,
}


## The colour for semantic [param key]; [param safe] picks the colour-blind
## safe set where it overrides. Unknown keys return Candle.
static func semantic(key: StringName, safe: bool = false) -> Color:
	if safe and SEMANTIC_SAFE.has(key):
		return SEMANTIC_SAFE[key]
	return SEMANTIC.get(key, CANDLE)


## Frame colour for a relic rarity id ("common", "uncommon", "rare", "boss").
static func rarity(rarity_id: String, safe: bool = false) -> Color:
	return semantic(StringName("rarity_" + rarity_id), safe)

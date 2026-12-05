class_name RunPalette
extends RefCounted
## Art bible section 4.1 master palette colours used by the run screens
## (map, level-up panel, results). Ids match the art bible table.

const N1 := Color("#0E0A12")  ## Ink
const N2 := Color("#1C1622")  ## Soot: map ink, panel base
const N3 := Color("#2E2536")  ## Umbra
const N4 := Color("#463B4F")  ## Dusk
const N5 := Color("#6A5E6E")  ## Ash
const N6 := Color("#988C94")  ## Pewter
const N7 := Color("#CBBFB8")  ## Bone
const N8 := Color("#F4EDE1")  ## Candle: UI text
const W1 := Color("#3A1F1A")  ## Char
const W2 := Color("#5C3324")  ## Dark oak
const W3 := Color("#85502F")  ## Oak
const W4 := Color("#B07444")  ## Tan
const W5 := Color("#D9A066")  ## Honey: parchment shadow
const W6 := Color("#F2CF8C")  ## Straw: parchment
const F1 := Color("#4A1420")  ## Wine
const F2 := Color("#7A1F2B")  ## Blood: HP bar, wax stamp
const F3 := Color("#B3322F")  ## Ember red
const F4 := Color("#E0602F")  ## Flame: Embers, Might
const F5 := Color("#F7A13B")  ## Gold
const F6 := Color("#FFE27A")  ## Spark
const C1 := Color("#142033")  ## Deep
const C3 := Color("#2F5470")  ## Steel
const C4 := Color("#4C7F94")  ## Damp: mana
const C5 := Color("#7FB3B8")  ## Frost: Finesse
const L2 := Color("#4F6B2E")  ## Moss
const L3 := Color("#94B04A")  ## Lichen: heal, success
const A2 := Color("#6B3F8C")  ## Arcane: Wits
const A3 := Color("#A574C9")  ## Arcane light

## Stat colours (art bible 4.3).
const STAT_COLOURS: Dictionary = {"might": F4, "finesse": C5, "wits": A2, "charm": W5}
## Rarity frame colours (progression.md Visual: Common pewter, Uncommon green-bronze, Rare gold).
const RARITY_COLOURS: Dictionary = {"common": N6, "uncommon": Color("#8A8F3A"), "rare": F5, "boss": F3}

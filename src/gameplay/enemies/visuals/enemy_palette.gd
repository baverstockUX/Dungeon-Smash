class_name EnemyPalette
extends RefCounted
## Art bible section 4.1 master palette and 4.2 accent ramps used by enemy
## procedural art, telegraphs and effects, plus the 4.3 semantic colours.

const INK := Color("#0E0A12")
const SOOT := Color("#1C1622")
const UMBRA := Color("#2E2536")
const DUSK := Color("#463B4F")
const ASH := Color("#6A5E6E")
const PEWTER := Color("#988C94")
const BONE := Color("#CBBFB8")
const CANDLE := Color("#F4EDE1")
const CHAR := Color("#3A1F1A")
const DARK_OAK := Color("#5C3324")
const OAK := Color("#85502F")
const TAN := Color("#B07444")
const HONEY := Color("#D9A066")
const STRAW := Color("#F2CF8C")
const WINE := Color("#4A1420")
const BLOOD := Color("#7A1F2B")
const EMBER_RED := Color("#B3322F")
const FLAME := Color("#E0602F")
const GOLD := Color("#F7A13B")
const SPARK := Color("#FFE27A")
const DEEP := Color("#142033")
const SLATE := Color("#1F3550")
const STEEL := Color("#2F5470")
const DAMP := Color("#4C7F94")
const FROST := Color("#7FB3B8")
const ICE := Color("#C2E3DC")
const MOSS_DARK := Color("#25381F")
const MOSS := Color("#4F6B2E")
const LICHEN := Color("#94B04A")
const ARCANE_DEEP := Color("#3D2459")
const ARCANE := Color("#6B3F8C")
const ARCANE_LIGHT := Color("#A574C9")

const MOULD: Array[Color] = [Color("#1B1A10"), Color("#36341C"), Color("#5C5A2A"), Color("#8A8638"), Color("#B8B254"), Color("#DCD98E")]
const TEAL: Array[Color] = [Color("#08181C"), Color("#0F3036"), Color("#175058"), Color("#23787A"), Color("#4FA9A0"), Color("#A6E0CC")]
const VELVET: Array[Color] = [Color("#1A0B1E"), Color("#3A1238"), Color("#631C55"), Color("#8E2C6E"), Color("#C04F8A"), Color("#F08CB4")]
const HEARTH: Array[Color] = [Color("#2A140F"), Color("#5E2A12"), Color("#A84A18"), Color("#E07B23"), Color("#FFB54D"), Color("#FFE8B0")]

## Hostile tell and projectile rim (4.3).
const TELL := EMBER_RED
## Elite rim (4.3, pulsing at 1 Hz).
const ELITE_RIM := GOLD


## Save-stat colour (4.3 Stats): Might Flame, Finesse Frost, Wits Arcane, Charm Honey.
static func stat_color(stat: StringName) -> Color:
	match stat:
		&"might":
			return FLAME
		&"finesse":
			return FROST
		&"wits":
			return ARCANE_LIGHT
		&"charm":
			return HONEY
	return EMBER_RED


## Rim colour by act (4.6 rule 3): Act 1 Bone, Act 2 Teal 6, Act 3 Velvet 6.
static func act_rim(act: int) -> Color:
	match act:
		2:
			return TEAL[5]
		3:
			return VELVET[5]
	return BONE

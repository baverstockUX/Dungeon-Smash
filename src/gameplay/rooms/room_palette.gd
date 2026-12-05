class_name RoomPalette
extends RefCounted
## Art bible section 4.1 master palette and 4.2 accent ramps, for the rooms
## module's procedural fallbacks (tiles, backdrops, props). Ramps run dark to
## light (step 1 to 6).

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
const ARCANE := Color("#6B3F8C")

const RAMPS: Dictionary = {
	"H": ["#2A140F", "#5E2A12", "#A84A18", "#E07B23", "#FFB54D", "#FFE8B0"],
	"M": ["#1B1A10", "#36341C", "#5C5A2A", "#8A8638", "#B8B254", "#DCD98E"],
	"T": ["#08181C", "#0F3036", "#175058", "#23787A", "#4FA9A0", "#A6E0CC"],
	"V": ["#1A0B1E", "#3A1238", "#631C55", "#8E2C6E", "#C04F8A", "#F08CB4"],
}

## Stone ramps per act for the fallback tiles: the neutral stone body is shared,
## the accent ramp gives the lip and the act's tint (art bible 4.4).
const STONE: Dictionary = {
	"M": ["#1C1622", "#2E2536", "#463B4F", "#6A5E6E", "#988C94"],
	"T": ["#08181C", "#142033", "#1F3550", "#2F5470", "#4C7F94"],
	"V": ["#1A0B1E", "#2E2536", "#3A1238", "#463B4F", "#6A5E6E"],
}


## Step [param step] (1 to 6) of accent ramp [param ramp] ("H", "M", "T", "V").
static func ramp(ramp_id: String, step: int) -> Color:
	var r: Array = RAMPS.get(ramp_id, RAMPS["M"])
	return Color(r[clampi(step, 1, 6) - 1])


## Step [param step] (1 to 5) of the stone body for [param ramp_id].
static func stone(ramp_id: String, step: int) -> Color:
	var r: Array = STONE.get(ramp_id, STONE["M"])
	return Color(r[clampi(step, 1, 5) - 1])


## A stable pseudo-random integer for pixel art variation (no RNG stream:
## the value depends only on its inputs, so builds look the same every run).
static func hash3(a: int, b: int, c: int) -> int:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

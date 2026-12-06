class_name HudLayout
extends RefCounted
## Pure layout maths for the HUD (hud-and-menus.md rule 3), in the HUD
## root's own px (viewport px divided by the HUD scale). Rows are spaced from
## the HUD font size, so Text size 125% and 150% grow the rows instead of
## overlapping them. Unit-tested; [Hud] only places nodes where this says.
## [codeblock]
## var rows: PackedFloat32Array = HudLayout.left_rows(12)  # [12, 26, 43]
## [/codeblock]

## Centre of the first row (heart, HP bar, gold) from the top edge.
const FIRST_ROW_Y: float = 12.0
## Smallest gap between the centres of two text rows.
const MIN_PITCH: int = 14
## Diameter of the level badge.
const BADGE: int = 22


## Distance between the centres of two stacked HUD rows for text of
## [param font_px]: the cap height plus breathing room, never under 14.
static func row_pitch(font_px: int) -> int:
	return maxi(MIN_PITCH, font_px + 2)


## Centres (y) of the left cluster's rows: HP, mana and the level badge.
static func left_rows(font_px: int) -> PackedFloat32Array:
	var pitch: int = row_pitch(font_px)
	var hp: float = FIRST_ROW_Y
	var mana: float = hp + pitch
	# The badge is taller than a text row: clear the mana bar by 3 px.
	var badge: float = mana + maxf(pitch, 3.0 + 3.0 + BADGE / 2.0)
	return PackedFloat32Array([hp, mana, badge])


## Top (y) for a control of height [param h] centred on row [param centre],
## on a whole pixel.
static func centred_y(centre: float, h: float) -> float:
	return roundf(centre - h / 2.0)


## Tops (y) of the act line and the wave line at the top centre, for labels
## of line height [param line_h] and glyph size [param font_px]. When
## [param crowded], they sit under the left cluster instead, from
## [param below_y].
static func centre_lines(font_px: int, line_h: float, crowded: bool, below_y: float) -> PackedFloat32Array:
	var pitch: int = row_pitch(font_px)
	var first: float = below_y + 4.0 if crowded else centred_y(FIRST_ROW_Y, line_h)
	return PackedFloat32Array([first, first + pitch])


## Boss box geometry for a root of height [param root_h] and a name line of
## [param name_h]: {"top", "bar_y", "bar_h", "height"} relative to the box.
static func boss_box(root_h: float, name_h: float) -> Dictionary:
	var bar_h: float = 8.0
	var bottom_margin: float = 8.0
	var bar_y: float = ceilf(name_h) + 1.0
	var height: float = bar_y + bar_h
	return {"top": roundf(root_h - bottom_margin - height), "bar_y": bar_y, "bar_h": bar_h, "height": height}

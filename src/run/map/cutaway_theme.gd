class_name CutawayTheme
extends RefCounted
## Per-act colours of the cellar cutaway, from the art bible (section 4.1
## master palette, 4.2 accent ramps, 4.4 temperature per area): Act 1 the
## Cellar Mould ramp over cool mauve stone, Act 2 the Drowned Teal ramp,
## Act 3 the Velvet ramp with gold. Lantern light uses the Hearthlight ramp.
##
## Usage:
## [codeblock]
## var th := CutawayTheme.for_act(2)
## draw_rect(r, th.rock[1])
## [/codeblock]

## Hearthlight ramp H1 to H6 (tavern, lanterns, Hearth nodes).
const H: Array[Color] = [Color("#2A140F"), Color("#5E2A12"), Color("#A84A18"), Color("#E07B23"), Color("#FFB54D"), Color("#FFE8B0")]
## Cellar Mould ramp M1 to M6 (Act 1).
const M: Array[Color] = [Color("#1B1A10"), Color("#36341C"), Color("#5C5A2A"), Color("#8A8638"), Color("#B8B254"), Color("#DCD98E")]
## Drowned Teal ramp T1 to T6 (Act 2).
const T: Array[Color] = [Color("#08181C"), Color("#0F3036"), Color("#175058"), Color("#23787A"), Color("#4FA9A0"), Color("#A6E0CC")]
## Velvet ramp V1 to V6 (Act 3).
const V: Array[Color] = [Color("#1A0B1E"), Color("#3A1238"), Color("#631C55"), Color("#8E2C6E"), Color("#C04F8A"), Color("#F08CB4")]
## Master palette entries the run palette does not carry.
const C2 := Color("#1F3550")
const C6 := Color("#C2E3DC")
const L1 := Color("#25381F")
const A1 := Color("#3D2459")

## Act number.
var act: int = 1
## The colour unlit rock fades to.
var dark: Color
## Strata, darkest first (4 entries).
var rock: Array[Color] = []
## Top-lit edge of stones and strata.
var rock_hi: Color
## Stone deep shadow.
var rock_lo: Color
## Masonry bricks (2 tones) and mortar.
var brick: Array[Color] = []
var mortar: Color
## Cavity back wall, its stone lines, and the floor (2 tones).
var cavity: Color
var cavity_line: Color
var floor_col: Array[Color] = []
## The act's accent ramp (mould, water or velvet), 6 entries.
var accent: Array[Color] = []
## Rim light of hostile things in this act (art bible 4.6 rule 3).
var rim: Color
## Label colour of the act.
var label: Color


## The theme of [param act] (clamped to 1 to 3).
static func for_act(p_act: int) -> CutawayTheme:
	var th := CutawayTheme.new()
	th.act = clampi(p_act, 1, 3)
	var P := RunPalette
	match th.act:
		1:
			th.dark = P.N1
			th.rock = [Color("#1d1820"), P.N2.lerp(M[1], 0.35), P.N3, P.N3.lerp(M[2], 0.3)]
			th.rock_hi = P.N4.lerp(M[2], 0.35)
			th.rock_lo = P.N1
			th.brick = [P.W2, P.W2.lerp(P.N3, 0.45)]
			th.mortar = P.W1
			th.cavity = P.N2.lerp(P.W1, 0.35)
			th.cavity_line = P.N3.lerp(P.W1, 0.3)
			th.floor_col = [P.W2, P.W3]
			th.accent = M.duplicate()
			th.rim = P.N7
			th.label = M[5]
		2:
			th.dark = T[0]
			th.rock = [T[0].lerp(P.C1, 0.5), P.C1, C2, T[1]]
			th.rock_hi = T[2]
			th.rock_lo = T[0]
			th.brick = [C2, T[1]]
			th.mortar = P.C1
			th.cavity = P.C1.lerp(T[0], 0.3)
			th.cavity_line = C2
			th.floor_col = [P.N4.lerp(C2, 0.4), P.C3]
			th.accent = T.duplicate()
			th.rim = T[5]
			th.label = T[5]
		3:
			th.dark = V[0]
			th.rock = [V[0], P.N2.lerp(V[1], 0.5), V[1], P.N3.lerp(V[2], 0.35)]
			th.rock_hi = V[2].lerp(P.N4, 0.3)
			th.rock_lo = V[0]
			th.brick = [V[2].lerp(P.N3, 0.4), V[1].lerp(P.N4, 0.35)]
			th.mortar = V[0]
			th.cavity = V[0].lerp(P.N2, 0.4)
			th.cavity_line = V[1]
			th.floor_col = [V[1].lerp(P.W1, 0.3), V[3]]
			th.accent = V.duplicate()
			th.rim = V[5]
			th.label = V[5]
	return th

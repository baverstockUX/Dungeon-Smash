class_name RainModel
extends RefCounted
## Where the title rain lands, measured against the title art
## (assets/art/backgrounds/title/far.png, 640 x 360): the top of the ground
## along the screen, the window sills, the eaves that drip, and the lit
## windows whose light colours the drops in front of them. Also the split
## of drops into depth layers and the splash animation frames. Pure data and
## arithmetic, so it is unit-tested without a scene.

## Depth layers, far to near.
enum Layer { FAR, MID, NEAR }

## Top of the ground (x, y) left to right: the hill on the left, the inn's
## footing and steps, the yard and road on the right (measured on far.png).
const GROUND: PackedVector2Array = [
	Vector2(0, 226), Vector2(48, 243), Vector2(100, 249), Vector2(104, 286), Vector2(160, 292),
	Vector2(400, 300), Vector2(510, 305), Vector2(580, 320), Vector2(640, 325),
]
## Window sills: x from, x to, y of the sill's top row (lit glass ends one
## row above). Left gable, two dormers, right gable, ground floor left,
## middle and right.
const SILLS: Array[Vector3] = [
	Vector3(118, 134, 172), Vector3(229, 241, 189), Vector3(284, 297, 189), Vector3(367, 383, 198),
	Vector3(122, 148, 253), Vector3(258, 284, 258), Vector3(338, 365, 257),
]
## Eaves that drip: x from, x to, y of the first row below the roof edge.
## The main roof, the porch over the door, the gable tips, the annex roof.
const EAVES: Array[Vector3] = [
	Vector3(222, 340, 203), Vector3(186, 217, 221), Vector3(88, 92, 177),
	Vector3(408, 416, 198), Vector3(410, 476, 241),
]
## Lit glass and lamps: drops passing in front take the window's colour.
const WARM: Array[Rect2] = [
	Rect2(116, 139, 21, 36), Rect2(227, 168, 17, 23), Rect2(282, 168, 18, 23), Rect2(365, 174, 21, 27),
	Rect2(121, 220, 29, 36), Rect2(160, 221, 61, 40), Rect2(256, 230, 31, 30), Rect2(336, 230, 32, 30),
	Rect2(437, 255, 32, 35),
]
## Share of all drops per layer (far, mid, near).
const LAYER_SHARE: Array[float] = [0.56, 0.38, 0.06]
## Seconds per splash frame and frames per splash.
const SPLASH_FRAME_S: float = 0.05
const SPLASH_FRAMES: int = 3
## The mask's cell size in px (the warm mask is 160 x 90 cells).
const MASK_CELL: int = 4
const SCREEN: Vector2 = Vector2(640, 360)


## Top of the ground at screen x [param x] (straight lines between the
## [constant GROUND] points; clamped at the screen edges).
static func ground_y(x: float) -> float:
	if x <= GROUND[0].x:
		return GROUND[0].y
	for i: int in range(1, GROUND.size()):
		if x <= GROUND[i].x:
			var a: Vector2 = GROUND[i - 1]
			var b: Vector2 = GROUND[i]
			return lerpf(a.y, b.y, (x - a.x) / maxf(b.x - a.x, 0.001))
	return GROUND[GROUND.size() - 1].y


## The sill's top row under x [param x], or -1.0 when no sill is there.
static func sill_y(x: float) -> float:
	for s: Vector3 in SILLS:
		if x >= s.x and x <= s.y:
			return s.z
	return -1.0


## Where a drop of [param layer] falling at x [param x] ends. [param roll]
## and [param sill_roll] are uniform 0..1 draws. Far drops fade out in the
## air (-1.0: no splash) between the eaves and the ground; mid drops hit a
## sill half the time when one is under them, else the ground anywhere from
## its top edge to the bottom of the screen; near drops land low, close to
## the viewer.
static func landing_y(layer: Layer, x: float, roll: float, sill_roll: float) -> float:
	var g: float = ground_y(x)
	match layer:
		Layer.FAR:
			return -1.0
		Layer.MID:
			var s: float = sill_y(x)
			if s > 0.0 and sill_roll < 0.5:
				return s
			return floorf(lerpf(g, SCREEN.y - 2.0, roll))
	return floorf(lerpf(maxf(g, 318.0), SCREEN.y - 2.0, roll))


## Where a distant drop ([constant Layer].FAR) stops being drawn: anywhere
## from the eaves line (or the ground at [param x], if higher) to the bottom
## of the screen, so the far rain thins out lower down without a hard edge.
static func fade_y(x: float, roll: float) -> float:
	return lerpf(minf(200.0, ground_y(x)), SCREEN.y, roll)


## How many drops each layer gets from [param total] (far, mid, near);
## reduced motion multiplies the total by [param reduced_scale]. Every
## layer keeps at least one drop while the total is positive.
static func layer_counts(total: int, reduced: bool = false, reduced_scale: float = 0.4) -> Array[int]:
	var t: float = float(maxi(total, 0)) * (reduced_scale if reduced else 1.0)
	var out: Array[int] = []
	for share: float in LAYER_SHARE:
		out.append(maxi(1, roundi(t * share)) if t >= 1.0 else 0)
	return out


## How the rain moves with or without reduced motion: [code]{"drops":
## share of drops kept, "speed": fall speed multiplier, "splashes": bool,
## "gusts": bool}[/code]. Reduced motion keeps [param reduced_scale] of the
## drops falling at [param reduced_speed] of the speed, with no splashes
## and no gusts (the wind holds steady).
static func motion(reduced: bool, reduced_scale: float = 0.4, reduced_speed: float = 0.55) -> Dictionary:
	if not reduced:
		return {"drops": 1.0, "speed": 1.0, "splashes": true, "gusts": true}
	return {"drops": clampf(reduced_scale, 0.0, 1.0), "speed": clampf(reduced_speed, 0.05, 1.0), "splashes": false, "gusts": false}


## The wind's gust at [param t] seconds as a share of the slant (about
## -0.25 to 0.25: a gentle lean now and then); 0 under reduced motion.
static func gust(t: float, reduced: bool) -> float:
	if reduced:
		return 0.0
	return (sin(t * 0.37) + 0.5 * sin(t * 0.83 + 1.3)) / 1.5 * 0.25


## The splash frame shown [param age_s] seconds after impact (0, 1, 2), or
## -1 once the splash is over.
static func splash_frame(age_s: float) -> int:
	if age_s < 0.0:
		return -1
	var f: int = int(age_s / SPLASH_FRAME_S)
	return f if f < SPLASH_FRAMES else -1


## A coarse mask of the [constant WARM] rects: one byte per
## [constant MASK_CELL] px cell, 1 where a drop takes the warm colour.
static func warm_mask() -> PackedByteArray:
	var w: int = int(SCREEN.x) / MASK_CELL
	var h: int = int(SCREEN.y) / MASK_CELL
	var m := PackedByteArray()
	m.resize(w * h)
	for r: Rect2 in WARM:
		for cy: int in range(int(r.position.y) / MASK_CELL, mini(h, int(ceilf(r.end.y / MASK_CELL)))):
			for cx: int in range(int(r.position.x) / MASK_CELL, mini(w, int(ceilf(r.end.x / MASK_CELL)))):
				m[cy * w + cx] = 1
	return m


## True when screen point [param p] lies on the [param mask] from
## [method warm_mask].
static func is_warm(mask: PackedByteArray, p: Vector2) -> bool:
	var cx: int = int(p.x) / MASK_CELL
	var cy: int = int(p.y) / MASK_CELL
	var w: int = int(SCREEN.x) / MASK_CELL
	if p.x < 0.0 or p.y < 0.0 or cx >= w or cy >= int(SCREEN.y) / MASK_CELL:
		return false
	return mask[cy * w + cx] == 1


## Drip points along [constant EAVES], about [param spacing] px apart with
## a little jitter: x, y of each.
static func drip_points(spacing: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e: Vector3 in EAVES:
		var x: float = e.x + rng.randf_range(0.0, spacing * 0.5)
		while x <= e.y:
			out.append(Vector2(floorf(x), e.z))
			x += spacing * rng.randf_range(0.7, 1.3)
	return out

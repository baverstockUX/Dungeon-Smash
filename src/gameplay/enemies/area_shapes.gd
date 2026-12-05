class_name AreaShapes
extends RefCounted
## Geometry and pattern draws for arena-wide attacks (Lockdown lanes,
## Roulette Floor segments, Banked Fire bands, Plague Cough halves, Final
## Verse alcoves). Pure functions; the random draws take the [code]ai[/code]
## stream so a seed reproduces every pattern.


## Picks [param lit] distinct indices of [param count], sorted.
static func pick_indices(count: int, lit: int, rng: RandomNumberGenerator) -> Array[int]:
	var pool: Array[int] = []
	for i: int in count:
		pool.append(i)
	var out: Array[int] = []
	var n: int = clampi(lit, 0, count)
	for k: int in n:
		var j: int = rng.randi_range(0, pool.size() - 1)
		out.append(pool[j])
		pool.remove_at(j)
	out.sort()
	return out


## Index of the equal-width slice of [param arena] that contains world [param x].
static func slice_index(x: float, arena: Rect2, count: int) -> int:
	var w: float = arena.size.x / float(maxi(1, count))
	return clampi(floori((x - arena.position.x) / w), 0, count - 1)


## World rectangle (full arena height) of slice [param index].
static func slice_rect(index: int, arena: Rect2, count: int) -> Rect2:
	var w: float = arena.size.x / float(maxi(1, count))
	return Rect2(arena.position.x + w * float(index), arena.position.y, w, arena.size.y)


## True when feet at [param feet] stand in one of the [param lit] slices and
## no higher than [param safe_height] above the arena floor.
static func in_lit_slice(feet: Vector2, arena: Rect2, count: int, lit: Array[int], safe_height: float) -> bool:
	if arena.end.y - feet.y > safe_height:
		return false
	return lit.has(slice_index(feet.x, arena, count))


## True when [param feet] is within [param half_width] of any centre in [param centres].
static func in_any_band(feet_x: float, centres: Array[float], half_width: float) -> bool:
	for c: float in centres:
		if absf(feet_x - c) <= half_width:
			return true
	return false


## Draws [param count] band centres inside [param arena], each at least one band apart where possible.
static func pick_bands(count: int, half_width: float, arena: Rect2, rng: RandomNumberGenerator) -> Array[float]:
	var out: Array[float] = []
	var lo: float = arena.position.x + half_width
	var hi: float = arena.end.x - half_width
	var tries: int = 0
	while out.size() < count and tries < 32:
		tries += 1
		var c: float = rng.randf_range(lo, hi)
		if not in_any_band(c, out, half_width * 2.0):
			out.append(c)
	return out


## Roulette Floor: rolls a visible d20 and lights 2 + floor(roll / 5) (+ extra)
## of [param segments], at least [param min_safe] safe. Returns
## {"roll": int, "red": Array[int]}.
static func roulette(segments: int, min_safe: int, extra: int, rng: RandomNumberGenerator) -> Dictionary:
	var roll: int = rng.randi_range(1, 20)
	var red_count: int = EnemyScaling.roulette_red(roll, segments, min_safe, extra)
	return {"roll": roll, "red": pick_indices(segments, red_count, rng)}


## True when [param feet] is inside a cone from [param origin] facing
## [param facing] (1 or -1) of [param length] and [param half_angle_deg].
static func in_cone(feet: Vector2, origin: Vector2, facing: int, length: float, half_angle_deg: float) -> bool:
	var d: Vector2 = feet - origin
	if d.length() > length or d.x * float(facing) <= 0.0:
		return false
	var ang: float = absf(atan2(d.y, absf(d.x)))
	return ang <= deg_to_rad(half_angle_deg)

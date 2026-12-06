class_name TapTargeting
extends RefCounted
## Hit testing for tapping things in the world (input-and-controls.md rule 4;
## owner playtest 2026-12-06: "tap the character to use it"). A tap or a
## click on a character, a door or a board uses it; this class answers which
## thing a point lands on and how big a target must be for a finger.
##
## Every target is a rectangle in world pixels with an anchor (the thing's
## feet). Targets are grown to at least the 44 CSS px finger minimum, and when
## two grown targets overlap the one whose anchor is horizontally nearest the
## tap wins, so neighbours standing shoulder to shoulder (Hal and Brenna) both
## stay reachable. Pure functions only: the views own the nodes.
##
## Usage:
## [codeblock]
## var min_px: float = TapTargeting.min_target_px(44.0, TapTargeting.css_scale(win, Vector2(640, 360), dpr))
## var targets: Array[Dictionary] = [TapTargeting.target("mara", body_rect, Vector2(250, 304), min_px)]
## var id: String = TapTargeting.pick(world_point, targets)
## [/codeblock]

## The finger minimum in CSS px (WCAG 2.5.5, input-and-controls.md).
const MIN_TARGET_CSS: float = 44.0
## The base viewport every layout is authored at.
const BASE_VIEWPORT := Vector2(640, 360)
## The smallest supported screen (input-and-controls.md, 568 x 320 CSS).
const SMALLEST_SCREEN_CSS := Vector2(568, 320)


## CSS px per viewport px (S in input-and-controls.md Formulas) for a window
## of [param window_px] device px with [param screen_scale] device px per CSS
## px, showing a [param base] viewport.
## [codeblock]
## TapTargeting.css_scale(Vector2(568, 320), Vector2(640, 360), 1.0)  # 0.8875
## [/codeblock]
static func css_scale(window_px: Vector2, base: Vector2 = BASE_VIEWPORT, screen_scale: float = 1.0) -> float:
	if base.x <= 0.0 or base.y <= 0.0:
		return 1.0
	return minf(window_px.x / base.x, window_px.y / base.y) / maxf(screen_scale, 1.0)


## The live CSS scale of the running window (1.0 when there is no window).
static func live_css_scale() -> float:
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return 1.0
	return css_scale(win, BASE_VIEWPORT, DisplayServer.screen_get_scale())


## Viewport pixels a target needs to be [param min_css] CSS px on a screen
## whose CSS scale is [param s]. An unknown scale (0 or less) assumes the
## smallest supported screen, the worst case.
## [codeblock]
## TapTargeting.min_target_px(44.0, 0.8875)  # 49.6
## [/codeblock]
static func min_target_px(min_css: float, s: float) -> float:
	if s <= 0.0:
		s = css_scale(SMALLEST_SCREEN_CSS)
	return min_css / s


## [param rect] grown about its centre so each side is at least [param min_px].
static func ensure_min(rect: Rect2, min_px: float) -> Rect2:
	var grow := Vector2(maxf(0.0, min_px - rect.size.x), maxf(0.0, min_px - rect.size.y)) * 0.5
	return Rect2(rect.position - grow, rect.size + grow * 2.0)


## One tap target: [param body] (and [param label], the name prompt, when
## it is shown) merged, padded by [param pad_px] on every side, then grown
## to at least [param min_px]. [param anchor] is the thing's feet, used to
## settle overlaps.
static func target(id: String, body: Rect2, anchor: Vector2, min_px: float, label: Rect2 = Rect2(), pad_px: float = 0.0) -> Dictionary:
	var r: Rect2 = body
	if label.has_area():
		r = r.merge(label)
	r = r.grow(pad_px)
	return {"id": id, "rect": ensure_min(r, min_px), "anchor": anchor}


## The id of the target under [param point], or "" for none. Overlaps go to
## the target whose anchor is horizontally nearest; a tie keeps list order.
static func pick(point: Vector2, targets: Array[Dictionary]) -> String:
	var best: String = ""
	var best_d: float = INF
	for t: Dictionary in targets:
		var r: Rect2 = t["rect"]
		if not r.has_point(point):
			continue
		var d: float = absf(point.x - (t["anchor"] as Vector2).x)
		if d < best_d:
			best_d = d
			best = str(t["id"])
	return best


## True for the start of a tap: a finger touching down, or a real left mouse
## press. Mouse presses that the engine emulates from touch are skipped, so
## one finger never counts twice.
static func is_tap_press(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and mb.device != InputEvent.DEVICE_ID_EMULATION
	return false


## True for real mouse motion (for hover highlights); emulated motion from a
## dragging finger is skipped.
static func is_hover(event: InputEvent) -> bool:
	return event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION

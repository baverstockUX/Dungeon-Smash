class_name UiFit
extends RefCounted
## Keeps a centred panel inside the screen when large Text size or HUD scale
## makes its content taller than 640x360 (hud-and-menus.md: every screen
## fits at 640x360 with text at 150%). The panel is shrunk with the 4.7
## offset transform, which containers do not reset. The project stretches
## with canvas_items, so shrunk text is still rasterised at full screen
## resolution and stays sharp.
## [codeblock]
## UiFit.keep_on_screen(_panel)
## [/codeblock]

## Never shrink below this: past it the content needs a scroll, not a squeeze.
const MIN_SCALE: float = 0.6


## Uniform scale (MIN_SCALE to 1.0) that fits [param content] inside
## [param avail]; 1.0 when it already fits.
static func scale_to_fit(content: Vector2, avail: Vector2) -> float:
	if content.x <= 0.0 or content.y <= 0.0:
		return 1.0
	var k: float = minf(minf(avail.x / content.x, avail.y / content.y), 1.0)
	return clampf(k, MIN_SCALE, 1.0)


## Shrinks [param panel] about its centre whenever its minimum size or the
## viewport changes, so it keeps [param margin] px clear of every edge.
static func keep_on_screen(panel: Control, margin: float = 6.0) -> void:
	var refit := func() -> void:
		if not is_instance_valid(panel) or not panel.is_inside_tree():
			return
		var avail: Vector2 = panel.get_viewport_rect().size - Vector2(margin, margin) * 2.0
		var k: float = scale_to_fit(panel.get_combined_minimum_size(), avail)
		panel.offset_transform_enabled = k < 1.0
		# Not visual only: clicks and taps follow the shrunk buttons.
		panel.offset_transform_visual_only = false
		panel.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		panel.offset_transform_scale = Vector2(k, k)
	panel.minimum_size_changed.connect(refit)
	panel.ready.connect(refit)
	panel.tree_entered.connect(func() -> void:
		var vp: Viewport = panel.get_viewport()
		if vp != null and not vp.size_changed.is_connected(refit):
			vp.size_changed.connect(refit))
	if panel.is_inside_tree():
		refit.call()
		if not panel.get_viewport().size_changed.is_connected(refit):
			panel.get_viewport().size_changed.connect(refit)

class_name AccessibilityApplier
extends RefCounted
## Applies the accessibility settings that live in the UI layer
## (architecture module 21, save-and-settings.md Settings):
## text size (font sizes on the shared UI theme), HUD scale, the colour-blind
## palette, Reduce flashing and Reduce motion flags, and the shake and
## hit-stop multipliers other modules read.
##
## The theme is injected, so this is testable without a scene tree. Shake and
## hit-stop are read on use by their owners (combat, camera) through the static
## helpers here, so a settings change applies on the next hit.
## [codeblock]
## var applier := AccessibilityApplier.new(preload("res://assets/ui/theme.tres"))
## applier.apply(Profile.data.effective_settings())
## var amp: float = base_amp * AccessibilityApplier.shake_multiplier(settings)
## [/codeblock]

var _theme: Theme


## [param theme] is the shared UI theme whose font sizes follow Text size.
func _init(theme: Theme = null) -> void:
	_theme = theme


## Applies everything this class owns from [param settings].
func apply(settings: Dictionary) -> void:
	if _theme != null:
		UiThemeBuilder.apply_text_scale(_theme, text_scale_pct(settings))


## Text size percent (100, 125 or 150; anything else falls back to 100).
static func text_scale_pct(settings: Dictionary) -> int:
	var v: int = int(settings.get("text_scale_pct", 100))
	return v if UiFormat.SCALE_STEPS.has(v) else 100


## HUD scale factor (1.0, 1.25 or 1.5) from "ui_scale_pct".
static func ui_scale(settings: Dictionary) -> float:
	var v: int = int(settings.get("ui_scale_pct", 100))
	return (v if UiFormat.SCALE_STEPS.has(v) else 100) / 100.0


## True when the colour-blind safe palette is on.
static func colourblind(settings: Dictionary) -> bool:
	return bool(settings.get("colourblind_palette", false))


## True when "Reduce flashing" is on (flashes become outlines).
static func reduce_flashing(settings: Dictionary) -> bool:
	return bool(settings.get("reduce_flashing", false))


## True when "Reduce motion" is on (the title rain thins and slows with no
## splashes or gusts; fires flicker gently with no sparks, embers or heat
## shimmer). Screen shake has its own slider.
static func reduce_motion(settings: Dictionary) -> bool:
	return bool(settings.get("reduce_motion", false))


## The system's reduce-animation preference.
## [code]DisplayServer.accessibility_should_reduce_animation()[/code] returns
## an int (1 yes, 0 no, -1 unknown), and only 1 counts: unknown is not a
## request to reduce. [param system] stands in for the query (tests); the
## default -2 asks the DisplayServer.
static func system_reduces_motion(system: int = -2) -> bool:
	var v: int = system if system != -2 else DisplayServer.accessibility_should_reduce_animation()
	return v == 1


## Reduced motion in effect: the Reduce motion setting, or the system's
## reduce-animation preference ([method system_reduces_motion]).
static func motion_reduced(settings: Dictionary, system: int = -2) -> bool:
	return reduce_motion(settings) or system_reduces_motion(system)


## Multiplier for every screen-shake amplitude, 0.0 to 1.0.
static func shake_multiplier(settings: Dictionary) -> float:
	return clampf(float(settings.get("screen_shake_pct", 100)) / 100.0, 0.0, 1.0)


## Multiplier for hit-stop durations: "full" 1.0, "reduced"
## [param reduced_factor] (balance.settings.hit_stop_reduced_factor), "off" 0.0.
static func hit_stop_multiplier(settings: Dictionary, reduced_factor: float = 0.5) -> float:
	match str(settings.get("hit_stop", "full")):
		"reduced":
			return reduced_factor
		"off":
			return 0.0
	return 1.0


## Window stretch for the "pixel_perfect" setting (save-and-settings.md,
## ADR-0001): true forces whole-number scaling (every art pixel an exact
## square of screen pixels, black bars around), false forces fractional
## (fills the screen), anything else ("auto") uses [param project_mode], the
## project's own [code]display/window/stretch/scale_mode[/code] ("integer"
## on desktop, "fractional" on web). Text and UI are drawn at full screen
## resolution either way (stretch mode canvas_items).
static func content_stretch(pixel_perfect: Variant, project_mode: String = "integer") -> Window.ContentScaleStretch:
	if pixel_perfect is bool:
		return Window.CONTENT_SCALE_STRETCH_INTEGER if pixel_perfect else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	return Window.CONTENT_SCALE_STRETCH_INTEGER if project_mode == "integer" else Window.CONTENT_SCALE_STRETCH_FRACTIONAL


## The project's stretch scale mode for this platform ("integer" or "fractional").
static func project_stretch_mode() -> String:
	return str(ProjectSettings.get_setting("display/window/stretch/scale_mode", "integer"))


## Size a root Control must take so that, scaled by [param scale], it fills
## [param viewport_size] exactly (HUD scale keeps anchors on screen edges).
static func scaled_root_size(viewport_size: Vector2, scale: float) -> Vector2:
	if scale <= 0.0:
		return viewport_size
	return (viewport_size / scale).floor()


## Scales [param root] (a full-rect Control under a CanvasLayer) by the HUD
## scale while keeping its edges on the viewport edges.
static func fit_scaled(root: Control, viewport_size: Vector2, scale: float) -> void:
	root.scale = Vector2(scale, scale)
	root.position = Vector2.ZERO
	root.size = scaled_root_size(viewport_size, scale)

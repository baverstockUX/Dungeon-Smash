class_name CloseRules
extends RefCounted
## The rules for closing one modal panel, kept apart from any node so they
## can be tested (owner bug, 2026-12-06: on a phone there is no Esc key, so a
## panel that only closes on cancel traps the player). [ModalCloser] asks
## these rules what each close attempt should do; the panel that owns them
## only flips [member closable] and [member busy].
##
## - A panel the player may leave keeps [member closable] true: the corner
##   close button shows, and cancel, the close button and the back gesture
##   all close it.
## - A panel with a choice that must be made sets [member closable] false:
##   there is no close button, and every close attempt nudges the required
##   action instead.
## - A panel in the middle of an action that must finish (a die tumbling)
##   sets [member busy] true for that time: the close button shows disabled
##   and close attempts do nothing until it is safe again.
## [codeblock]
## var rules := CloseRules.new()
## rules.outside = CloseRules.Outside.CLOSE
## rules.busy = true    # the die is in the air
## rules.decide(CloseRules.Source.BUTTON, false)  # Action.NUDGE
## [/codeblock]

## Emitted when [member closable] or [member busy] changes.
signal changed

## Where a close attempt came from.
enum Source {
	## The ui_cancel action (Esc, gamepad B), or the back gesture, which
	## arrives as Esc.
	CANCEL,
	## The corner close button.
	BUTTON,
	## A press with a mouse or a finger.
	TAP,
}

## What a tap outside the panel's frame means.
enum Outside {
	## It closes the panel (when closing is allowed).
	CLOSE,
	## It nudges the required action (a choice that must be made).
	NUDGE,
	## It is not the panel's business: the tap goes on to whatever is under it
	## (the dialogue box, where a tap anywhere advances; the map, where a tap
	## picks another chamber).
	PASS,
}

## What [ModalCloser] should do with an attempt.
enum Action {
	## Let the event go on as if the closer were not there.
	PASS,
	## Close the panel.
	CLOSE,
	## Keep the panel open and draw the eye to the action it needs.
	NUDGE,
	## Keep the panel open and do nothing else (cancel while busy).
	BLOCK,
}

## False for a choice that must be made: no close button, nothing closes it.
var closable: bool = true:
	set(value):
		if closable != value:
			closable = value
			changed.emit()

## True while an action that must not be interrupted is running.
var busy: bool = false:
	set(value):
		if busy != value:
			busy = value
			changed.emit()

## What a tap outside the frame does.
var outside: Outside = Outside.CLOSE


## Builds rules. [param p_outside] says what a tap outside the frame means.
func _init(p_closable: bool = true, p_outside: Outside = Outside.CLOSE) -> void:
	closable = p_closable
	outside = p_outside


## True when the panel may close right now.
func can_close() -> bool:
	return closable and not busy


## True when the corner close button is shown at all.
func shows_button() -> bool:
	return closable


## True when the shown close button can be pressed.
func button_enabled() -> bool:
	return can_close()


## What to do with an attempt from [param source]. [param inside] is true
## when a tap landed on the panel's frame or on the close button (taps there
## belong to the panel's own controls and always pass).
func decide(source: Source, inside: bool = false) -> Action:
	if source == Source.TAP:
		# While busy the tap belongs to the action itself (a tap skips a
		# tumbling die), so it passes on untouched.
		if inside or outside == Outside.PASS or busy:
			return Action.PASS
		if outside == Outside.CLOSE and closable:
			return Action.CLOSE
		return Action.NUDGE
	if can_close():
		return Action.CLOSE
	return Action.BLOCK if busy else Action.NUDGE


## Side of the square hit area, in viewport px, that keeps a touch target at
## [param min_css] CSS px on the smallest supported screen
## [param min_screen_css] when the game's [param base] view is letterboxed
## into it (hud-and-menus.md Formula 2). 44 CSS px at 568x320 for a
## 640x360 view gives 50.
static func hit_px(min_css: float, min_screen_css: Vector2, base: Vector2) -> int:
	if base.x <= 0.0 or base.y <= 0.0:
		return int(ceilf(min_css))
	var s: float = minf(min_screen_css.x / base.x, min_screen_css.y / base.y)
	return UiFormat.touch_target(s, min_css)

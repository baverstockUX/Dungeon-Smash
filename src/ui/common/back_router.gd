class_name BackRouter
extends Node
## Turns the phone's back gesture into Esc, so every panel that closes on
## cancel also closes on back (owner bug, 2026-12-06).
##
## - Web (phones and desktop browsers): Godot 4.7 has no back event on the
##   web, so the router keeps one guard entry on the browser's history. Back
##   pops it; the router sees the [code]popstate[/code] through
##   [JavaScriptBridge] and presses Esc. Browsers skip history entries made
##   without a user gesture, so the guard is pushed again on the next tap or
##   key, never from the back handler itself. Two backs with no tap between
##   leave the page, which keeps the browser's own back usable.
## - Android (native export): back arrives as
##   [constant Node.NOTIFICATION_WM_GO_BACK_REQUEST]; the router turns off
##   [member SceneTree.quit_on_go_back] and presses Esc instead.
## - Desktop and iOS have no back gesture; the router does nothing there.
##
## The Esc does not switch the input scheme away from touch. Installed once
## by [method UiShell.install].

## Emitted when a back gesture was turned into Esc.
signal back_pressed

const GUARD_STATE: String = "last_orders_back_guard"

var _web: bool = false
var _armed: bool = false
var _published: String = ""
var _on_pop: JavaScriptObject


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	_web = OS.has_feature("web")
	if _web:
		_on_pop = JavaScriptBridge.create_callback(_on_popstate)
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		if window != null:
			window.addEventListener("popstate", _on_pop)


func _input(event: InputEvent) -> void:
	if not _web or _armed:
		return
	if (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		_arm()


# For browser QA scripts (production/qa/evidence/touch/close/): the open
# modal, its close button centre in view px and whether it can close now,
# as window.lastOrdersModal. Read only; the game never reads it back.
func _process(_delta: float) -> void:
	if not _web:
		return
	var info: Dictionary = modal_info(ModalCloser.top())
	var text: String = JSON.stringify(info)
	if text != _published:
		_published = text
		JavaScriptBridge.eval("window.lastOrdersModal = %s;" % text, true)


## What the QA hook publishes for [param top]: an empty id when no modal is
## open.
static func modal_info(top: ModalCloser) -> Dictionary:
	if top == null:
		return {"id": ""}
	var id: String = ""
	var n: Node = top.get_parent()
	while n != null and id.is_empty():
		var sc: Script = n.get_script() as Script
		if sc != null and not sc.get_global_name().is_empty():
			id = String(sc.get_global_name())
		n = n.get_parent()
	if id.is_empty():
		id = String(top.get_parent().name)
	var b: ModalCloseButton = top.button
	var c: Vector2 = b.get_global_rect().get_center() if b != null else Vector2.ZERO
	return {"id": id, "button": b != null and b.visible, "enabled": top.rules.can_close(),
		"x": roundi(c.x), "y": roundi(c.y)}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		press_back()


## Presses and releases Esc, as a back gesture does. The key goes straight
## into the viewport, and the input scheme is held as it was, so a touch
## player keeps the touch controls and touch prompts.
func press_back() -> void:
	var svc: InputService = SceneRouter.input_service if SceneRouter != null else null
	var prev: StringName = svc.scheme if svc != null else &""
	for down: bool in [true, false]:
		if svc != null:
			svc.scheme = InputService.SCHEME_KEYBOARD_MOUSE
		get_viewport().push_input(escape_event(down))
		if svc != null:
			svc.scheme = prev
	back_pressed.emit()


## An Esc key event from the keyboard, pressed when [param down].
static func escape_event(down: bool) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.physical_keycode = KEY_ESCAPE
	k.pressed = down
	k.device = InputEvent.DEVICE_ID_KEYBOARD
	return k


func _arm() -> void:
	_armed = true
	JavaScriptBridge.eval("history.pushState({%s: true}, '')" % GUARD_STATE, true)


func _on_popstate(_args: Array) -> void:
	_armed = false
	press_back.call_deferred()

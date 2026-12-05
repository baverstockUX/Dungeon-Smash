class_name TypewriterLabel
extends Label
## A Label that reveals its text at [member chars_per_s]. Any accept or click
## while revealing completes it at once. Emits [signal finished].

signal finished

## Reveal speed; the scene sets it from balance.economy.events.text_chars_per_s.
var chars_per_s: float = 55.0
var _shown: float = 0.0
var _running: bool = false


func _init() -> void:
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING


## Starts revealing [param new_text] from the first character.
func reveal(new_text: String) -> void:
	text = new_text
	_shown = 0.0
	visible_characters = 0
	_running = chars_per_s > 0.0
	if not _running:
		visible_characters = -1
		finished.emit()


## True while characters are still appearing.
func is_revealing() -> bool:
	return _running


## Shows all the text now.
func complete() -> void:
	if not _running:
		return
	_running = false
	visible_characters = -1
	finished.emit()


func _process(delta: float) -> void:
	if not _running:
		return
	_shown += delta * chars_per_s
	visible_characters = int(_shown)
	if visible_characters >= get_total_character_count():
		complete()


func _unhandled_input(event: InputEvent) -> void:
	if _running and (event.is_action_pressed(&"ui_accept") or (event is InputEventMouseButton and event.is_pressed())):
		complete()
		get_viewport().set_input_as_handled()

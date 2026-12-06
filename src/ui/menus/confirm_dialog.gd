class_name ConfirmDialog
extends Control
## A modal yes or no question on an oak panel. The safe answer (No) is
## focused by default (input-and-controls.md rule 5: every screen opens with
## a focused default that is never destructive); cancel, the corner close
## button, a tap outside the panel and the back gesture answer No
## ([ModalCloser]).
## [codeblock]
## var d := ConfirmDialog.new()
## add_child(d)
## d.ask("Abandon this night?", "Abandon", "Keep playing")
## var yes: bool = await d.answered
## [/codeblock]

## The player answered; the dialog frees itself afterwards.
signal answered(yes: bool)

var _label: Label
var _yes: Button
var _no: Button
var _restore: Control
var _done: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UiPalette.INK, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"PanelOak"
	panel.custom_minimum_size = Vector2(300, 0)
	centre.add_child(panel)
	UiFit.keep_on_screen(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	panel.add_child(box)
	_label = Label.new()
	_label.theme_type_variation = &"LabelBody"
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(284, 0)
	box.add_child(_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	box.add_child(row)
	_no = Button.new()
	_no.custom_minimum_size = Vector2(110, 20)
	_no.pressed.connect(func() -> void: _answer(false))
	row.add_child(_no)
	_yes = Button.new()
	_yes.theme_type_variation = &"ButtonDanger"
	_yes.custom_minimum_size = Vector2(110, 20)
	_yes.pressed.connect(func() -> void: _answer(true))
	row.add_child(_yes)
	UiFocus.chain([_no, _yes], false)
	# Cancel, the corner close button, a tap outside and the back gesture all
	# answer No, the safe answer.
	ModalCloser.attach(self, panel, func() -> void: _answer(false))


## Shows [param question] with [param yes_text] and [param no_text]
## ("Keep playing" focused). [param min_h] is the touch target height.
func ask(question: String, yes_text: String, no_text: String, min_h: int = 20) -> void:
	_restore = get_viewport().gui_get_focus_owner()
	_label.text = question
	_yes.text = yes_text
	_yes.accessibility_name = yes_text
	_no.text = no_text
	_no.accessibility_name = no_text
	UiFocus.min_height([_yes, _no], min_h)
	_no.grab_focus()


func _answer(yes: bool) -> void:
	if _done:
		return
	_done = true
	AudioDirector.play_sfx(&"ui_confirm" if yes else &"ui_back")
	if _restore != null and is_instance_valid(_restore) and _restore.is_visible_in_tree():
		_restore.grab_focus()
	answered.emit(yes)
	queue_free()

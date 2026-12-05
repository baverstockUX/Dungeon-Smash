class_name PlaceholderScene
extends Control
## Shown by SceneRouter when a scene id is unknown or its scene file does not
## exist yet, so routing to an unbuilt scene never crashes.
##
## Usage (SceneRouter does this itself):
## [codeblock]
## var p := PlaceholderScene.create(&"tavern", "res://src/meta/tavern/tavern.tscn")
## [/codeblock]

## The id that was requested.
var scene_id: StringName = &""
## The path that was missing ("" for an unknown id).
var missing_path: String = ""


## Builds a full-screen placeholder naming [param id] and [param path].
static func create(id: StringName, path: String) -> PlaceholderScene:
	var p := PlaceholderScene.new()
	p.scene_id = id
	p.missing_path = path
	p.name = "Placeholder_%s" % id
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.05)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	centre.add_child(box)
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if missing_path.is_empty():
		label.text = "Unknown scene id \"%s\"" % scene_id
	else:
		label.text = "Scene \"%s\" is not built yet\n%s" % [scene_id, missing_path]
	box.add_child(label)
	var back := Button.new()
	back.text = "Back to title"
	back.accessibility_name = "Back to title"
	back.pressed.connect(_on_back)
	box.add_child(back)
	back.grab_focus.call_deferred()


func _on_back() -> void:
	SceneRouter.go(&"title")

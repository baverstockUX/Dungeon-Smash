class_name UiShot
extends Node
## Debug-only evidence capture: with [code]-- --shot=<path.png>[/code] (and
## optionally [code]--shot-delay=<seconds>[/code], default 1.5) the game saves
## a screenshot of the viewport, upscaled 2x with nearest filtering, and quits.
## Paths may be res:// or relative to the project.
## [codeblock]
## godot --path . -- --route=title --shot=production/qa/evidence/ui/title.png
## [/codeblock]

var path: String = ""
var delay_s: float = 1.5


## Parses [param args]; returns true when a shot was requested.
func configure(args: PackedStringArray) -> bool:
	for a: String in args:
		if a.begins_with("--shot="):
			path = a.trim_prefix("--shot=")
		elif a.begins_with("--shot-delay="):
			delay_s = a.trim_prefix("--shot-delay=").to_float()
	return not path.is_empty()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if path.is_empty():
		return
	await get_tree().create_timer(delay_s, true, false, true).timeout
	await RenderingServer.frame_post_draw
	save_now(path)
	get_tree().quit()


## Saves the current viewport to [param out] (2x nearest).
func save_now(out: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var abs_path: String = ProjectSettings.globalize_path(out) if out.begins_with("res://") else ProjectSettings.globalize_path("res://" + out)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = img.save_png(abs_path)
	print("UiShot: saved %s (%s)" % [abs_path, error_string(err)])

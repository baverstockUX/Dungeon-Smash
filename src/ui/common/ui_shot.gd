class_name UiShot
extends Node
## Debug-only evidence capture: with [code]-- --shot=<path.png>[/code] (and
## optionally [code]--shot-delay=<seconds>[/code], default 1.5) the game saves
## a screenshot of the window at its real resolution and quits. The UI draws
## at full screen resolution (canvas_items), so the shot is what the player
## sees; a window at the 640x360 base is upscaled 2x (nearest) so it is still
## easy to inspect. Paths may be absolute, res:// or relative to the project.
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


## Saves the current viewport to [param out].
func save_now(out: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var k: int = upscale_for(img.get_size())
	if k > 1:
		img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	var abs_path: String = resolve_path(out)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err: Error = img.save_png(abs_path)
	print("UiShot: saved %s (%s)" % [abs_path, error_string(err)])


## Nearest-neighbour factor for a capture of [param px]: 2 at or below the
## 640x360 base, else 1 (already full resolution).
static func upscale_for(px: Vector2i) -> int:
	return 2 if px.x <= 640 and px.y <= 360 else 1


## [param out] as an absolute file path: absolute paths stay, res:// and
## user:// are globalised, anything else is relative to the project.
static func resolve_path(out: String) -> String:
	if out.is_absolute_path() and not out.begins_with("res://") and not out.begins_with("user://"):
		return out
	if out.begins_with("res://") or out.begins_with("user://"):
		return ProjectSettings.globalize_path(out)
	return ProjectSettings.globalize_path("res://" + out)

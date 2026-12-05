class_name RunShot
extends RefCounted
## Debug-build screenshot hook for the run screens (QA evidence,
## coding-standards "a parse check is not a run"):
## [code]godot --path . -- --route=run_map --shot=res://production/qa/evidence/run/map.png --seconds=2[/code]
## saves the viewport after the given seconds and quits. Does nothing in
## release builds or without [code]--shot=[/code].


## The value of user argument [code]--<name>=value[/code], or "".
static func arg(name: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return ""


## Arms the screenshot timer on [param node] when requested.
static func arm(node: Node) -> void:
	if not OS.is_debug_build():
		return
	var path: String = arg("shot")
	if path == "":
		return
	var secs: float = float(arg("seconds")) if arg("seconds") != "" else 2.0
	node.get_tree().create_timer(secs, true, false, true).timeout.connect(func() -> void:
		var img: Image = node.get_viewport().get_texture().get_image()
		var abs_path: String = ProjectSettings.globalize_path(path) if path.begins_with("res://") or path.begins_with("user://") else path
		var err: Error = img.save_png(abs_path)
		print("RunShot: saved %s (%s)" % [abs_path, error_string(err)])
		node.get_tree().quit())

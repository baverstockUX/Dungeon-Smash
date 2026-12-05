extends SceneTree
## Bakes res://assets/ui/theme.tres from [UiThemeBuilder] (textures embedded).
## Run after changing the builder:
## [codeblock]
## godot --headless --path . -s res://src/ui/common/theme_baker.gd
## [/codeblock]

const OUT_PATH: String = "res://assets/ui/theme.tres"


func _initialize() -> void:
	var theme: Theme = UiThemeBuilder.build(100)
	var err: Error = ResourceSaver.save(theme, OUT_PATH)
	print("theme_baker: saved %s (%s)" % [OUT_PATH, error_string(err)])
	quit(0 if err == OK else 1)

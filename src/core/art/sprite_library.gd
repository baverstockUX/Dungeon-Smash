class_name SpriteLibrary
extends RefCounted
## Builds SpriteFrames for an entity from its art folder (ADR-0009).
##
## Layout: res://assets/art/sprites/<entity_id>/sprite.json plus one
## horizontal strip PNG per animation, every frame the same cell size:
## [codeblock]
## {
##   "cell": [64, 56],            # frame width and height in pixels
##   "anchor": [32, 55],          # feet point inside the cell (x centre, y ground)
##   "anims": {
##     "idle": {"file": "idle.png", "frames": 4, "fps": 6, "loop": true},
##     "attack_1": {"file": "attack_1.png", "frames": 4, "fps": 14, "loop": false}
##   }
## }
## [/codeblock]
## Returns null when the folder or sidecar is missing, so callers fall back
## to their procedural placeholder shapes. Art faces right; flip for left.

const ROOT := "res://assets/art/sprites/"

static var _cache: Dictionary = {}


## True when art exists for [param entity_id].
static func has_art(entity_id: String) -> bool:
	return FileAccess.file_exists(ROOT + entity_id + "/sprite.json")


## Parsed sidecar for [param entity_id], or an empty Dictionary.
static func spec(entity_id: String) -> Dictionary:
	var path: String = ROOT + entity_id + "/sprite.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## SpriteFrames for [param entity_id], cached, or null when there is no art.
static func frames(entity_id: String) -> SpriteFrames:
	if _cache.has(entity_id):
		return _cache[entity_id]
	var s: Dictionary = spec(entity_id)
	if s.is_empty():
		return null
	var cell: Array = s.get("cell", [48, 48])
	var cw: int = int(cell[0])
	var ch: int = int(cell[1])
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	var anims: Dictionary = s.get("anims", {})
	for anim_name: String in anims:
		var a: Dictionary = anims[anim_name]
		var tex_path: String = ROOT + entity_id + "/" + String(a.get("file", anim_name + ".png"))
		if not ResourceLoader.exists(tex_path):
			push_warning("SpriteLibrary: missing %s" % tex_path)
			continue
		var tex: Texture2D = load(tex_path)
		var count: int = int(a.get("frames", maxi(1, tex.get_width() / cw)))
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(a.get("fps", 10)))
		sf.set_animation_loop(anim_name, bool(a.get("loop", true)))
		for i in count:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cw, 0, cw, ch)
			sf.add_frame(anim_name, at)
	_cache[entity_id] = sf
	return sf


## Offset to give an AnimatedSprite2D (centred = true) so the anchor sits on
## the node origin, which is the body's feet.
static func offset(entity_id: String) -> Vector2:
	var s: Dictionary = spec(entity_id)
	if s.is_empty():
		return Vector2.ZERO
	var cell: Array = s.get("cell", [48, 48])
	var anchor: Array = s.get("anchor", [int(cell[0]) / 2, int(cell[1]) - 1])
	return Vector2(float(cell[0]) / 2.0 - float(anchor[0]), float(cell[1]) / 2.0 - float(anchor[1]) - 1.0)


## A ready AnimatedSprite2D for [param entity_id], or null without art.
static func make_sprite(entity_id: String) -> AnimatedSprite2D:
	var sf: SpriteFrames = frames(entity_id)
	if sf == null:
		return null
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.offset = offset(entity_id)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sf.has_animation(&"idle"):
		spr.play(&"idle")
	return spr

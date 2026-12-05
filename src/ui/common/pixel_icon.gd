@tool
class_name PixelIcon
extends TextureRect
## A small hand-placed pixel icon from the art bible palette (art bible 7:
## 1 px Ink outline, at most 8 colours). Icons are authored below as rows of
## characters so they need no source files; real icon art can replace them
## later by setting [member texture] directly.
## [codeblock]
## var heart := PixelIcon.new()
## heart.icon = &"heart"
## [/codeblock]

## Character to colour map shared by every icon ("." is transparent).
const COLOURS: Dictionary = {
	"k": UiPalette.INK, "w": UiPalette.CANDLE, "R": UiPalette.EMBER_RED, "r": UiPalette.BLOOD,
	"i": UiPalette.ICE, "f": UiPalette.FROST, "d": UiPalette.DAMP, "s": UiPalette.STEEL,
	"G": UiPalette.GOLD, "S": UiPalette.SPARK, "H": UiPalette.HEARTH_4, "O": UiPalette.HEARTH_3,
	"F": UiPalette.FLAME, "y": UiPalette.HEARTH_6, "b": UiPalette.BONE, "p": UiPalette.PEWTER,
	"a": UiPalette.ASH, "o": UiPalette.OAK, "n": UiPalette.DARK_OAK, "h": UiPalette.HONEY,
	"t": UiPalette.STRAW, "l": UiPalette.LICHEN, "x": UiPalette.SOOT,
}

const ICONS: Dictionary = {
	&"heart": [
		"............",
		".kkk....kkk.",
		"kRRRk..kRRRk",
		"kRwRRkkRRRRk",
		"kRwRRRRRRRRk",
		"kRRRRRRRRRrk",
		".kRRRRRRRrk.",
		"..kRRRRRrk..",
		"...kRRRrk...",
		"....kRrk....",
		".....kk.....",
		"............",
	],
	&"heart_cracked": [
		"............",
		".kkk....kkk.",
		"kRRRk..kRRRk",
		"kRwRRkkkRRRk",
		"kRwRRRRkRRRk",
		"kRRRRRkRRRrk",
		".kRRRRRkRrk.",
		"..kRRRkRRk..",
		"...kRRkrk...",
		"....kRkk....",
		".....kk.....",
		"............",
	],
	&"droplet": [
		".....kk.....",
		"....kffk....",
		"....kffk....",
		"...kfdddk...",
		"...kfdddk...",
		"..kfdddddk..",
		"..kfdddddk..",
		".kfddddddsk.",
		".kiddddddsk.",
		".kfdddddssk.",
		"..ksdddssk..",
		"...kkkkkk...",
	],
	&"coin": [
		"...kkkkkk...",
		"..kSGGGGGk..",
		".kSGHHHHGOk.",
		"kSGHGGGGHGOk",
		"kGHGSGGGGHOk",
		"kGHGSGGGGHOk",
		"kGHGGGGGGHOk",
		"kGHGGGGGGHOk",
		"kGGHGGGGHGOk",
		".kGGHHHHGOk.",
		"..kOOOOOOk..",
		"...kkkkkk...",
	],
	&"ember": [
		".....k......",
		"....kSk.....",
		"....kSk..k..",
		"...kSFk.kFk.",
		"..kSFFFkFFk.",
		"..kSFFFFFFk.",
		".kSFFyFFFFRk",
		".kFFyyyFFFRk",
		".kFFyyyFFRRk",
		"..kFFyFFRRk.",
		"...kRRRRRk..",
		"....kkkkk...",
	],
	&"crown": [
		"............",
		"............",
		"k....k....k.",
		"kk..kSk..kk.",
		"kGk.kGk.kGk.",
		"kGGkGGGkGGk.",
		"kGGGGSGGGGk.",
		"kGSGGGGGSGk.",
		"kOOOOOOOOOk.",
		"kkkkkkkkkkk.",
		"............",
		"............",
	],
	&"tick": [
		"............",
		"..........k.",
		".........klk",
		"........klk.",
		".k.....klk..",
		"klk...klk...",
		".klk.klk....",
		"..klklk.....",
		"...klk......",
		"....k.......",
		"............",
		"............",
	],
	&"cross": [
		"............",
		".kk......kk.",
		"kRRk....kRRk",
		".kRRk..kRRk.",
		"..kRRkkRRk..",
		"...kRRRRk...",
		"...kRRRRk...",
		"..kRRkkRRk..",
		".kRRk..kRRk.",
		"kRRk....kRRk",
		".kk......kk.",
		"............",
	],
	&"star": [
		".....kk.....",
		".....kSk....",
		"..k..kSk..k.",
		"..kSkkGkkSk.",
		"...kSGGGSk..",
		"kkkkGSSSGkkk",
		"kSSGGSSSGGSk",
		"..kkGGGGGkk.",
		"..kSGkkkGSk.",
		".kSk.....kSk",
		".kk.......kk",
		"............",
	],
}

## Which icon to draw (a key of [constant ICONS]).
@export var icon: StringName = &"heart":
	set(v):
		icon = v
		texture = make_texture(v)
## Optional colour substitutions: {"R": Color} (colour-blind palette swap).
var recolour: Dictionary = {}:
	set(v):
		recolour = v
		texture = make_texture(icon, recolour)


func _init() -> void:
	stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The icon [param id] as a texture, with optional [param swaps]
## ({"R": Color}). Unknown ids give null.
static func make_texture(id: StringName, swaps: Dictionary = {}) -> ImageTexture:
	var img: Image = make_image(id, swaps)
	return ImageTexture.create_from_image(img) if img != null else null


## The icon [param id] as an image (null for unknown ids).
static func make_image(id: StringName, swaps: Dictionary = {}) -> Image:
	if not ICONS.has(id):
		return null
	var rows: Array = ICONS[id]
	var h: int = rows.size()
	var w: int = str(rows[0]).length()
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in h:
		var row: String = rows[y]
		for x: int in mini(w, row.length()):
			var ch: String = row[x]
			if ch == ".":
				continue
			var c: Variant = swaps.get(ch, COLOURS.get(ch))
			if c is Color:
				img.set_pixel(x, y, c)
	return img

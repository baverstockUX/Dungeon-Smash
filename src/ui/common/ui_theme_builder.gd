class_name UiThemeBuilder
extends RefCounted
## Builds the game's UI [Theme] (res://assets/ui/theme.tres) in code, in the
## art bible section 7 style: 9-slice oak panels with brass studs and
## chamfered corners, parchment panels with a torn edge, three-state oak
## buttons, gold keyboard focus, crisp 1 px borders, palette colours only.
##
## Textures are painted pixel by pixel into [Image]s so the theme needs no
## source art; [code]theme_baker.gd[/code] saves the result to theme.tres.
## Font: Godot's default font at integer sizes (the art bible fonts could not
## be downloaded through the build proxy; see the module report). The project
## stretches with [code]canvas_items[/code], so text is rasterised at the
## screen's own resolution: sizes here are viewport px (640x360 base) and
## land on screen at 2x to 4x. HUD text uses tabular figures so counting
## numbers do not jiggle.
##
## Type variations a scene can use (set [member Control.theme_type_variation]):
## - PanelContainer: [code]PanelOak[/code] (default look), [code]PanelParchment[/code],
##   [code]PanelTag[/code] (small oak tag), [code]PanelClear[/code] (no frame)
## - Label: [code]LabelMicro[/code] (11), [code]LabelBody[/code] (13),
##   [code]LabelHeading[/code] (18), [code]LabelTitle[/code] (28, outlined),
##   [code]LabelHud[/code] (12, outlined and shadowed, for text over the game
##   world), [code]LabelInk[/code] (13, Soot on parchment)
## - Button: [code]ButtonSmall[/code] (Micro text), [code]ButtonDanger[/code]
## [codeblock]
## var theme: Theme = UiThemeBuilder.build()
## ResourceSaver.save(theme, "res://assets/ui/theme.tres")
## [/codeblock]

## Base font sizes per text role at text size 100%, in viewport px
## (hud-and-menus.md rule 1, raised for crisp full-resolution text: Body is
## 14 CSS px on an 844x390 phone and 39 px at 1080p). Nothing is below 10.
const ROLE_SIZES: Dictionary[StringName, int] = {
	&"micro": 11, &"body": 13, &"heading": 18, &"title": 28, &"hud": 12,
}

## The smallest font size any role may take (hud-and-menus.md AC 1).
const MIN_FONT_SIZE: int = 10
## Outline width (viewport px) for text drawn over the game world.
const WORLD_OUTLINE: int = 3
## Extra space between wrapped lines (viewport px) for Labels and rich text.
const LINE_SPACING: int = 2

## Which role each themed type and variation uses, for text scaling.
const TYPE_ROLES: Dictionary[StringName, StringName] = {
	&"Label": &"body", &"Button": &"body", &"CheckButton": &"body", &"CheckBox": &"body",
	&"OptionButton": &"body", &"TabBar": &"body", &"TooltipLabel": &"micro",
	&"PopupMenu": &"body", &"RichTextLabel": &"body", &"LineEdit": &"body",
	&"LabelMicro": &"micro", &"LabelBody": &"body", &"LabelHeading": &"heading",
	&"LabelTitle": &"title", &"LabelHud": &"hud", &"LabelInk": &"body",
	&"ButtonSmall": &"micro", &"ButtonDanger": &"body",
}


## The whole theme. [param text_scale_pct] scales every role size (100, 125, 150).
static func build(text_scale_pct: int = 100) -> Theme:
	var t := Theme.new()
	t.default_font_size = scaled(ROLE_SIZES[&"body"], text_scale_pct)
	_panels(t)
	_labels(t)
	_buttons(t)
	_toggles(t)
	_slider(t)
	_scroll(t)
	_tabs(t)
	_tooltip(t)
	apply_text_scale(t, text_scale_pct)
	return t


## [param base] scaled by [param pct] percent, rounded to a whole pixel size.
static func scaled(base: int, pct: int) -> int:
	return maxi(roundi(base * pct / 100.0), base)


## The font size of text [param role] (&"micro", &"body", &"heading",
## &"title", &"hud") at text size [param pct]. Screens that build labels in
## code should use this instead of a literal, so they follow the Text size
## setting and the project's minimum.
## [codeblock]
## label.add_theme_font_size_override(&"font_size", UiThemeBuilder.role_size(&"heading"))
## [/codeblock]
static func role_size(role: StringName, pct: int = 100) -> int:
	return maxi(scaled(int(ROLE_SIZES.get(role, ROLE_SIZES[&"body"])), pct), MIN_FONT_SIZE)


## The player's effective settings from the Profile autoload, read by path
## so the builder keeps no hard dependency on it; empty when no profile is
## loaded (unit tests), which every [AccessibilityApplier] reader treats as
## the defaults.
static func live_settings() -> Dictionary:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return {}
	var profile: Node = tree.root.get_node_or_null(^"Profile")
	if profile == null or not (&"data" in profile):
		return {}
	var data: Object = profile.get(&"data") as Object
	if data == null or not data.has_method(&"effective_settings"):
		return {}
	return data.call(&"effective_settings") as Dictionary


## The player's Text size setting in percent (100 without a profile).
static func live_text_pct() -> int:
	return AccessibilityApplier.text_scale_pct(live_settings())


## True when the player chose the colour-blind safe palette.
static func live_colourblind() -> bool:
	return AccessibilityApplier.colourblind(live_settings())


## [method role_size] at the player's current Text size setting. Use it for
## text built or drawn in code outside a themed Control tree (world labels,
## [method CanvasItem.draw_string]).
static func live_role_size(role: StringName) -> int:
	return role_size(role, live_text_pct())


## Styles [param label] as text over the game world: [param role] size at the
## current Text size, [param colour], an Ink outline and a soft drop shadow,
## the same treatment as the [code]LabelHud[/code] variation. For labels that
## do not sit under the themed UI tree (Node2D parents break theme lookup).
## [codeblock]
## UiThemeBuilder.style_world_label(name_label, &"micro", UiPalette.BONE)
## [/codeblock]
static func style_world_label(label: Label, role: StringName, colour: Color) -> void:
	label.add_theme_font_size_override(&"font_size", live_role_size(role))
	label.add_theme_color_override(&"font_color", colour)
	label.add_theme_color_override(&"font_outline_color", UiPalette.INK)
	label.add_theme_constant_override(&"outline_size", WORLD_OUTLINE)
	label.add_theme_color_override(&"font_shadow_color", Color(UiPalette.INK, 0.6))
	label.add_theme_constant_override(&"shadow_offset_x", 0)
	label.add_theme_constant_override(&"shadow_offset_y", 1)
	label.add_theme_constant_override(&"shadow_outline_size", WORLD_OUTLINE)


## Draws [param text] as outlined world text on [param canvas] (inside its
## [method CanvasItem._draw]): an Ink outline of [constant WORLD_OUTLINE] px
## under [param colour], the same look as [code]LabelHud[/code].
## [param baseline] is the left end of the baseline (or of [param width]
## when [param align] centres). [param font_size] usually comes from
## [method live_role_size]. Ink fades with [param colour]'s alpha.
## [codeblock]
## UiThemeBuilder.draw_world_text(self, Vector2(-40, -20), "FOLD", UiThemeBuilder.live_role_size(&"micro"), UiPalette.CANDLE, 80.0, HORIZONTAL_ALIGNMENT_CENTER)
## [/codeblock]
static func draw_world_text(canvas: CanvasItem, baseline: Vector2, text: String, font_size: int, colour: Color,
		width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, font: Font = null) -> void:
	var f: Font = font if font != null else ThemeDB.fallback_font
	var ink := Color(UiPalette.INK, colour.a)
	canvas.draw_string_outline(f, baseline, text, align, width, font_size, WORLD_OUTLINE, ink)
	canvas.draw_string(f, baseline, text, align, width, font_size, colour)


## Width in px of [param text] at [param font_size] in the default font.
static func text_width(text: String, font_size: int, font: Font = null) -> float:
	var f: Font = font if font != null else ThemeDB.fallback_font
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Tabular-figure variation of the default font: every digit has the same
## advance, so counters (gold, HP) keep their width while they change.
static func numeric_font() -> FontVariation:
	var f := FontVariation.new()
	var ts: TextServer = TextServerManager.get_primary_interface()
	f.opentype_features = {ts.name_to_tag("tnum"): 1}
	return f


## Sets every role's font size on [param t] for text size [param pct].
## Called by [AccessibilityApplier] when the Text size setting changes.
static func apply_text_scale(t: Theme, pct: int) -> void:
	t.default_font_size = scaled(ROLE_SIZES[&"body"], pct)
	for type_name: StringName in TYPE_ROLES:
		t.set_font_size(&"font_size", type_name, scaled(ROLE_SIZES[TYPE_ROLES[type_name]], pct))
	t.set_font_size(&"title_font_size", &"Window", scaled(ROLE_SIZES[&"heading"], pct))
	# RichTextLabel reads its own size items, not font_size.
	for item: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size", &"bold_italics_font_size", &"mono_font_size"]:
		t.set_font_size(item, &"RichTextLabel", scaled(ROLE_SIZES[&"body"], pct))


# ------------------------------------------------------------------ panels

static func _panels(t: Theme) -> void:
	t.set_stylebox(&"panel", &"PanelContainer", _nine(oak_panel_image(), 8, Vector4(8, 7, 8, 7)))
	t.set_stylebox(&"panel", &"Panel", _nine(oak_panel_image(), 8, Vector4(8, 7, 8, 7)))
	t.set_type_variation(&"PanelOak", &"PanelContainer")
	t.set_stylebox(&"panel", &"PanelOak", _nine(oak_panel_image(), 8, Vector4(8, 7, 8, 7)))
	t.set_type_variation(&"PanelParchment", &"PanelContainer")
	t.set_stylebox(&"panel", &"PanelParchment", _nine(parchment_image(), 8, Vector4(9, 8, 9, 8)))
	t.set_type_variation(&"PanelTag", &"PanelContainer")
	t.set_stylebox(&"panel", &"PanelTag", _nine(tag_image(), 3, Vector4(5, 2, 5, 2)))
	t.set_type_variation(&"PanelClear", &"PanelContainer")
	t.set_stylebox(&"panel", &"PanelClear", StyleBoxEmpty.new())


# ------------------------------------------------------------------ labels

static func _labels(t: Theme) -> void:
	t.set_color(&"font_color", &"Label", UiPalette.CANDLE)
	t.set_color(&"font_outline_color", &"Label", UiPalette.INK)
	t.set_color(&"font_shadow_color", &"Label", Color(UiPalette.INK, 0.0))
	t.set_constant(&"outline_size", &"Label", 0)
	t.set_constant(&"line_spacing", &"Label", LINE_SPACING)
	t.set_color(&"default_color", &"RichTextLabel", UiPalette.CANDLE)
	t.set_color(&"font_outline_color", &"RichTextLabel", UiPalette.INK)
	t.set_constant(&"line_separation", &"RichTextLabel", LINE_SPACING)
	for v: StringName in [&"LabelMicro", &"LabelBody", &"LabelHeading", &"LabelTitle", &"LabelHud", &"LabelInk"]:
		t.set_type_variation(v, &"Label")
	t.set_color(&"font_color", &"LabelHeading", UiPalette.STRAW)
	t.set_color(&"font_color", &"LabelTitle", UiPalette.HEARTH_5)
	# Titles and HUD text sit over the game world: an Ink outline plus a soft
	# drop shadow keeps them readable over bright lights and busy tiles.
	for v: StringName in [&"LabelTitle", &"LabelHud"]:
		t.set_constant(&"outline_size", v, WORLD_OUTLINE + (1 if v == &"LabelTitle" else 0))
		t.set_color(&"font_outline_color", v, UiPalette.INK)
		t.set_color(&"font_shadow_color", v, Color(UiPalette.INK, 0.6))
		t.set_constant(&"shadow_offset_x", v, 0)
		t.set_constant(&"shadow_offset_y", v, 1)
		t.set_constant(&"shadow_outline_size", v, WORLD_OUTLINE)
	t.set_font(&"font", &"LabelHud", numeric_font())
	t.set_color(&"font_color", &"LabelInk", UiPalette.SOOT)
	t.set_color(&"font_color", &"LabelMicro", UiPalette.BONE)


# ----------------------------------------------------------------- buttons

static func _buttons(t: Theme) -> void:
	var normal: StyleBoxTexture = _nine(button_image(&"normal"), 4, Vector4(8, 3, 8, 4))
	var hover: StyleBoxTexture = _nine(button_image(&"hover"), 4, Vector4(8, 3, 8, 4))
	var pressed: StyleBoxTexture = _nine(button_image(&"pressed"), 4, Vector4(8, 4, 8, 3))
	var disabled: StyleBoxTexture = _nine(button_image(&"disabled"), 4, Vector4(8, 3, 8, 4))
	var focus: StyleBoxTexture = _nine(focus_image(), 4, Vector4.ZERO)
	focus.draw_center = false
	for type_name: StringName in [&"Button", &"OptionButton", &"CheckButton", &"CheckBox"]:
		t.set_stylebox(&"normal", type_name, normal)
		t.set_stylebox(&"hover", type_name, hover)
		t.set_stylebox(&"pressed", type_name, pressed)
		t.set_stylebox(&"hover_pressed", type_name, pressed)
		t.set_stylebox(&"disabled", type_name, disabled)
		t.set_stylebox(&"focus", type_name, focus)
		t.set_color(&"font_color", type_name, UiPalette.CANDLE)
		t.set_color(&"font_hover_color", type_name, UiPalette.SPARK)
		t.set_color(&"font_focus_color", type_name, UiPalette.SPARK)
		t.set_color(&"font_pressed_color", type_name, UiPalette.STRAW)
		t.set_color(&"font_hover_pressed_color", type_name, UiPalette.SPARK)
		# Pewter on the Umbra disabled face is 4.5:1 (WCAG AA), Ash was 2.4:1.
		t.set_color(&"font_disabled_color", type_name, UiPalette.PEWTER)
		t.set_color(&"font_outline_color", type_name, UiPalette.INK)
		t.set_constant(&"outline_size", type_name, 0)
		t.set_constant(&"h_separation", type_name, 4)
	t.set_type_variation(&"ButtonSmall", &"Button")
	t.set_type_variation(&"ButtonDanger", &"Button")
	t.set_color(&"font_color", &"ButtonDanger", UiPalette.HEARTH_5)
	t.set_color(&"font_focus_color", &"ButtonDanger", UiPalette.SPARK)
	# OptionButton popups
	t.set_stylebox(&"panel", &"PopupMenu", _nine(oak_panel_image(), 8, Vector4(6, 6, 6, 6)))
	t.set_stylebox(&"hover", &"PopupMenu", _flat(UiPalette.DARK_OAK))
	t.set_color(&"font_color", &"PopupMenu", UiPalette.CANDLE)
	t.set_color(&"font_hover_color", &"PopupMenu", UiPalette.SPARK)
	t.set_icon(&"arrow", &"OptionButton", _tex(arrow_image()))


static func _toggles(t: Theme) -> void:
	var on: ImageTexture = _tex(check_image(true))
	var off: ImageTexture = _tex(check_image(false))
	for type_name: StringName in [&"CheckBox", &"CheckButton"]:
		t.set_icon(&"checked", type_name, on)
		t.set_icon(&"unchecked", type_name, off)
		t.set_icon(&"checked_disabled", type_name, on)
		t.set_icon(&"unchecked_disabled", type_name, off)
	t.set_icon(&"checked", &"CheckButton", _tex(switch_image(true)))
	t.set_icon(&"unchecked", &"CheckButton", _tex(switch_image(false)))


static func _slider(t: Theme) -> void:
	var track: StyleBoxTexture = _nine(track_image(false), 2, Vector4.ZERO)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill: StyleBoxTexture = _nine(track_image(true), 2, Vector4.ZERO)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox(&"slider", &"HSlider", track)
	t.set_stylebox(&"grabber_area", &"HSlider", fill)
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", fill)
	t.set_icon(&"grabber", &"HSlider", _tex(stud_image(false)))
	t.set_icon(&"grabber_highlight", &"HSlider", _tex(stud_image(true)))
	t.set_icon(&"grabber_disabled", &"HSlider", _tex(stud_image(false)))
	t.set_icon(&"tick", &"HSlider", _tex(_solid(1, 3, UiPalette.HONEY)))
	t.set_stylebox(&"focus", &"HSlider", _nine(focus_image(), 4, Vector4.ZERO))


static func _scroll(t: Theme) -> void:
	for type_name: StringName in [&"VScrollBar", &"HScrollBar"]:
		t.set_stylebox(&"scroll", type_name, _flat(UiPalette.INK, 1))
		t.set_stylebox(&"grabber", type_name, _flat(UiPalette.OAK, 1))
		t.set_stylebox(&"grabber_highlight", type_name, _flat(UiPalette.HONEY, 1))
		t.set_stylebox(&"grabber_pressed", type_name, _flat(UiPalette.STRAW, 1))
	t.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	t.set_stylebox(&"focus", &"ScrollContainer", StyleBoxEmpty.new())


static func _tabs(t: Theme) -> void:
	var sel: StyleBoxTexture = _nine(tab_image(true), 4, Vector4(8, 3, 8, 3))
	var un: StyleBoxTexture = _nine(tab_image(false), 4, Vector4(8, 3, 8, 3))
	t.set_stylebox(&"tab_selected", &"TabBar", sel)
	t.set_stylebox(&"tab_hovered", &"TabBar", un)
	t.set_stylebox(&"tab_unselected", &"TabBar", un)
	t.set_stylebox(&"tab_focus", &"TabBar", _nine(focus_image(), 4, Vector4.ZERO))
	t.set_color(&"font_selected_color", &"TabBar", UiPalette.SPARK)
	t.set_color(&"font_unselected_color", &"TabBar", UiPalette.BONE)
	t.set_color(&"font_hovered_color", &"TabBar", UiPalette.CANDLE)
	t.set_constant(&"h_separation", &"TabBar", 2)


static func _tooltip(t: Theme) -> void:
	t.set_stylebox(&"panel", &"TooltipPanel", _nine(tag_image(), 3, Vector4(5, 3, 5, 3)))
	t.set_color(&"font_color", &"TooltipLabel", UiPalette.CANDLE)
	t.set_color(&"font_outline_color", &"TooltipLabel", UiPalette.INK)


# ----------------------------------------------------- painted pixel images

## The 24x24 oak panel (art bible 7 "Panels").
static func oak_panel_image() -> Image:
	var img: Image = _blank(24, 24)
	img.fill_rect(Rect2i(1, 1, 22, 22), UiPalette.INK)
	img.fill_rect(Rect2i(2, 2, 20, 20), UiPalette.DARK_OAK)
	img.fill_rect(Rect2i(3, 3, 18, 18), UiPalette.SOOT)
	# Honey inner highlight on top and left edges.
	img.fill_rect(Rect2i(3, 3, 18, 1), UiPalette.HONEY)
	img.fill_rect(Rect2i(3, 3, 1, 18), UiPalette.HONEY)
	# Shade on bottom and right.
	img.fill_rect(Rect2i(3, 20, 18, 1), UiPalette.CHAR)
	img.fill_rect(Rect2i(20, 3, 1, 18), UiPalette.CHAR)
	_chamfer(img, 24, 24)
	for c: Vector2i in [Vector2i(3, 3), Vector2i(18, 3), Vector2i(3, 18), Vector2i(18, 18)]:
		_stud(img, c)
	return img


## The 24x24 parchment panel: Straw fill, Honey and Tan edges, torn edge.
static func parchment_image() -> Image:
	var img: Image = _blank(24, 24)
	img.fill_rect(Rect2i(1, 1, 22, 22), UiPalette.TAN)
	img.fill_rect(Rect2i(2, 2, 20, 20), UiPalette.HONEY)
	img.fill_rect(Rect2i(3, 3, 18, 18), UiPalette.STRAW)
	# Torn edge: notch alternate border pixels (a fixed pattern, so tiles match).
	for i: int in [5, 9, 14, 18]:
		img.set_pixel(i, 1, Color(0, 0, 0, 0))
		img.set_pixel(i, 22, Color(0, 0, 0, 0))
		img.set_pixel(1, i, Color(0, 0, 0, 0))
		img.set_pixel(22, i, Color(0, 0, 0, 0))
		img.set_pixel(i, 2, UiPalette.TAN)
		img.set_pixel(i, 21, UiPalette.TAN)
	_chamfer(img, 24, 24)
	return img


## A small oak tag for modifier tags and tooltips (12x12, margin 3): an oak
## rim around a Soot face, so coloured tag text (Lichen, Flame, Frost) passes
## WCAG AA. A Dark oak face left Ember red at 1.7:1.
static func tag_image() -> Image:
	var img: Image = _blank(12, 12)
	img.fill_rect(Rect2i(0, 0, 12, 12), UiPalette.INK)
	img.fill_rect(Rect2i(1, 1, 10, 10), UiPalette.DARK_OAK)
	img.fill_rect(Rect2i(2, 2, 8, 8), UiPalette.SOOT)
	img.fill_rect(Rect2i(1, 1, 10, 1), UiPalette.OAK)
	img.fill_rect(Rect2i(1, 10, 10, 1), UiPalette.CHAR)
	img.set_pixel(0, 0, Color(0, 0, 0, 0))
	img.set_pixel(11, 0, Color(0, 0, 0, 0))
	img.set_pixel(0, 11, Color(0, 0, 0, 0))
	img.set_pixel(11, 11, Color(0, 0, 0, 0))
	return img


## Button faces, 12x12 with 4 px margins: normal, hover (Candle outline),
## pressed (face shifted down 1 px), disabled.
static func button_image(state: StringName) -> Image:
	var img: Image = _blank(12, 12)
	var outline: Color = UiPalette.CANDLE if state == &"hover" else UiPalette.INK
	var face: Color = UiPalette.DARK_OAK
	var light: Color = UiPalette.OAK
	var shade: Color = UiPalette.CHAR
	if state == &"disabled":
		face = UiPalette.UMBRA
		light = UiPalette.DUSK
		shade = UiPalette.SOOT
	elif state == &"pressed":
		face = UiPalette.CHAR
		light = UiPalette.DARK_OAK
		shade = UiPalette.CHAR
	img.fill_rect(Rect2i(0, 0, 12, 12), outline)
	var top: int = 2 if state == &"pressed" else 1
	img.fill_rect(Rect2i(1, 1, 10, 10), shade)
	img.fill_rect(Rect2i(1, top, 10, 10 - top), face)
	img.fill_rect(Rect2i(1, top, 10, 1), light)
	if state != &"pressed":
		img.fill_rect(Rect2i(1, 10, 10, 1), shade)
	img.set_pixel(0, 0, Color(0, 0, 0, 0))
	img.set_pixel(11, 0, Color(0, 0, 0, 0))
	img.set_pixel(0, 11, Color(0, 0, 0, 0))
	img.set_pixel(11, 11, Color(0, 0, 0, 0))
	return img


## Keyboard and gamepad focus frame: a 1 px Gold line with Spark corners,
## drawn over the button (no centre).
static func focus_image() -> Image:
	var img: Image = _blank(12, 12)
	for i: int in 12:
		for p: Vector2i in [Vector2i(i, 0), Vector2i(i, 11), Vector2i(0, i), Vector2i(11, i)]:
			img.set_pixelv(p, UiPalette.GOLD)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(11, 0), Vector2i(0, 11), Vector2i(11, 11)]:
		img.set_pixelv(c, UiPalette.SPARK)
	return img


## Tab faces, 12x12.
static func tab_image(selected: bool) -> Image:
	var img: Image = _blank(12, 12)
	img.fill_rect(Rect2i(0, 0, 12, 12), UiPalette.INK)
	img.fill_rect(Rect2i(1, 1, 10, 11), UiPalette.SOOT if selected else UiPalette.CHAR)
	img.fill_rect(Rect2i(1, 1, 10, 1), UiPalette.HONEY if selected else UiPalette.DARK_OAK)
	img.set_pixel(0, 0, Color(0, 0, 0, 0))
	img.set_pixel(11, 0, Color(0, 0, 0, 0))
	return img


## 12x12 check box: an Ink square with a Lichen tick (on) or empty (off).
static func check_image(on: bool) -> Image:
	var img: Image = _blank(12, 12)
	img.fill_rect(Rect2i(1, 1, 10, 10), UiPalette.INK)
	img.fill_rect(Rect2i(2, 2, 8, 8), UiPalette.SOOT)
	img.fill_rect(Rect2i(2, 2, 8, 1), UiPalette.DARK_OAK)
	if on:
		for p: Vector2i in [Vector2i(3, 6), Vector2i(4, 7), Vector2i(5, 8), Vector2i(6, 7), Vector2i(7, 6), Vector2i(8, 5), Vector2i(9, 4)]:
			img.set_pixelv(p, UiPalette.SPARK)
			img.set_pixelv(p + Vector2i(0, -1), UiPalette.GOLD)
	return img


## 20x10 switch for CheckButton: knob left (off, Ash) or right (on, Gold).
static func switch_image(on: bool) -> Image:
	var img: Image = _blank(20, 10)
	img.fill_rect(Rect2i(1, 1, 18, 8), UiPalette.INK)
	img.fill_rect(Rect2i(2, 2, 16, 6), UiPalette.DARK_OAK if on else UiPalette.UMBRA)
	var x: int = 11 if on else 2
	img.fill_rect(Rect2i(x, 2, 7, 6), UiPalette.GOLD if on else UiPalette.ASH)
	img.fill_rect(Rect2i(x, 2, 7, 1), UiPalette.SPARK if on else UiPalette.PEWTER)
	return img


## Slider track (empty) or fill, 6x6 with 2 px margins.
static func track_image(filled: bool) -> Image:
	var img: Image = _blank(6, 6)
	img.fill_rect(Rect2i(0, 1, 6, 4), UiPalette.INK)
	img.fill_rect(Rect2i(1, 2, 4, 2), UiPalette.GOLD if filled else UiPalette.UMBRA)
	if filled:
		img.fill_rect(Rect2i(1, 2, 4, 1), UiPalette.SPARK)
	return img


## Brass stud grabber, 9x9 (highlighted adds a Candle ring).
static func stud_image(highlight: bool) -> Image:
	var img: Image = _blank(9, 9)
	img.fill_rect(Rect2i(2, 0, 5, 9), UiPalette.INK)
	img.fill_rect(Rect2i(0, 2, 9, 5), UiPalette.INK)
	img.fill_rect(Rect2i(1, 1, 7, 7), UiPalette.INK)
	img.fill_rect(Rect2i(2, 1, 5, 7), UiPalette.GOLD)
	img.fill_rect(Rect2i(1, 2, 7, 5), UiPalette.GOLD)
	img.fill_rect(Rect2i(2, 6, 5, 1), UiPalette.HEARTH_3)
	img.set_pixel(3, 2, UiPalette.SPARK)
	img.set_pixel(2, 3, UiPalette.SPARK)
	if highlight:
		for p: Vector2i in [Vector2i(2, 0), Vector2i(6, 0), Vector2i(0, 2), Vector2i(8, 2), Vector2i(0, 6), Vector2i(8, 6), Vector2i(2, 8), Vector2i(6, 8)]:
			img.set_pixelv(p, UiPalette.CANDLE)
	return img


## Down arrow for option buttons, 7x4.
static func arrow_image() -> Image:
	var img: Image = _blank(7, 4)
	for row: int in 4:
		for x: int in range(row, 7 - row):
			img.set_pixel(x, row, UiPalette.STRAW)
	return img


# ---------------------------------------------------------------- helpers

static func _blank(w: int, h: int) -> Image:
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


static func _solid(w: int, h: int, c: Color) -> Image:
	var img: Image = _blank(w, h)
	img.fill(c)
	return img


static func _chamfer(img: Image, w: int, h: int) -> void:
	# Cut 2 px corners into the outer frame and redraw the Ink diagonal.
	for c: Vector2i in [Vector2i(1, 1), Vector2i(w - 2, 1), Vector2i(1, h - 2), Vector2i(w - 2, h - 2)]:
		img.set_pixelv(c, Color(0, 0, 0, 0))
	for c: Vector2i in [Vector2i(2, 2), Vector2i(w - 3, 2), Vector2i(2, h - 3), Vector2i(w - 3, h - 3)]:
		img.set_pixelv(c, UiPalette.INK)


static func _stud(img: Image, at: Vector2i) -> void:
	img.fill_rect(Rect2i(at.x, at.y, 3, 3), UiPalette.GOLD)
	img.set_pixelv(at, UiPalette.SPARK)
	img.set_pixelv(at + Vector2i(2, 2), UiPalette.HEARTH_3)


static func _tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


static func _nine(img: Image, margin: int, content: Vector4) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _tex(img)
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = content.x
	sb.content_margin_top = content.y
	sb.content_margin_right = content.z
	sb.content_margin_bottom = content.w
	return sb


static func _flat(c: Color, margin: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb

class_name NodeUiKit
extends RefCounted
## Shared look and plumbing for the event, merchant, hearth and treasure
## scenes: art-bible palette (section 4.1), oak and parchment panels
## (section 7), the status strip, roll presentation through the roll panel
## contract with a built-in fallback, and debug-only demo runs and screenshots.
##
## Usage (inside a composition root):
## [codeblock]
## NodeUiKit.apply_theme(self)
## var final: RollResult = await NodeUiKit.present_roll(self, roll, run.luck, reroll_callable)
## [/codeblock]

const ROLL_PANEL_PATH: String = "res://src/ui/roll_panel/roll_panel.tscn"
const THEME_PATH: String = "res://assets/ui/theme.tres"

const INK := Color("#0E0A12")
const SOOT := Color("#1C1622")
const UMBRA := Color("#2E2536")
const DUSK := Color("#463B4F")
const ASH := Color("#6A5E6E")
const PEWTER := Color("#988C94")
const BONE := Color("#CBBFB8")
const CANDLE := Color("#F4EDE1")
const CHAR := Color("#3A1F1A")
const DARK_OAK := Color("#5C3324")
const OAK := Color("#85502F")
const TAN := Color("#B07444")
const HONEY := Color("#D9A066")
const STRAW := Color("#F2CF8C")
const WINE := Color("#4A1420")
const BLOOD := Color("#7A1F2B")
const EMBER_RED := Color("#B3322F")
const FLAME := Color("#E0602F")
const GOLD := Color("#F7A13B")
const SPARK := Color("#FFE27A")
const DEEP := Color("#142033")
const SLATE := Color("#1F3550")
const STEEL := Color("#2F5470")
const DAMP := Color("#4C7F94")
const FROST := Color("#7FB3B8")
const ICE := Color("#C2E3DC")
const MOSS_DARK := Color("#25381F")
const MOSS := Color("#4F6B2E")
const LICHEN := Color("#94B04A")
const ARCANE_DEEP := Color("#3D2459")
const ARCANE := Color("#6B3F8C")
const ARCANE_LIGHT := Color("#A574C9")
## Hearthlight ramp (art bible 4.2), allowed on Hearth nodes and UI.
const HEARTH: Array[Color] = [Color("#2A140F"), Color("#5E2A12"), Color("#A84A18"), Color("#E07B23"), Color("#FFB54D"), Color("#FFE8B0")]
## Act ramps: Cellar Mould, Drowned Teal, Velvet.
const ACT_RAMPS: Array = [
	[Color("#1B1A10"), Color("#36341C"), Color("#5C5A2A"), Color("#8A8638"), Color("#B8B254"), Color("#DCD98E")],
	[Color("#08181C"), Color("#0F3036"), Color("#175058"), Color("#23787A"), Color("#4FA9A0"), Color("#A6E0CC")],
	[Color("#1A0B1E"), Color("#3A1238"), Color("#631C55"), Color("#8E2C6E"), Color("#C04F8A"), Color("#F08CB4")],
]
## Stat colours (art bible 4.3): Might, Finesse, Wits, Charm.
const STAT_COLOURS: Dictionary = {"might": FLAME, "finesse": FROST, "wits": ARCANE_LIGHT, "charm": HONEY}


## The accent ramp of [param act] (1 to 3).
static func act_ramp(act: int) -> Array:
	return ACT_RAMPS[clampi(act, 1, ACT_RAMPS.size()) - 1]


## Applies the UI theme (assets/ui/theme.tres when present, else a built-in oak theme).
static func apply_theme(root: Control) -> void:
	if ResourceLoader.exists(THEME_PATH):
		var t: Resource = load(THEME_PATH)
		if t is Theme:
			root.theme = t
			return
	root.theme = fallback_theme()


## A minimal oak theme for when the shared theme is not available.
static func fallback_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = UiThemeBuilder.live_role_size(&"body")
	t.set_stylebox(&"normal", &"Button", oak_box(DARK_OAK, HONEY))
	t.set_stylebox(&"hover", &"Button", oak_box(OAK, CANDLE))
	t.set_stylebox(&"pressed", &"Button", oak_box(CHAR, HONEY))
	t.set_stylebox(&"focus", &"Button", outline_box(SPARK))
	t.set_stylebox(&"disabled", &"Button", oak_box(UMBRA, DUSK))
	t.set_color(&"font_color", &"Button", CANDLE)
	t.set_color(&"font_hover_color", &"Button", SPARK)
	t.set_color(&"font_focus_color", &"Button", SPARK)
	t.set_color(&"font_disabled_color", &"Button", ASH)
	t.set_color(&"font_color", &"Label", CANDLE)
	return t


## Oak panel: Ink outline, oak border, [param fill], honey top-left highlight.
static func oak_box(fill: Color, highlight: Color = HONEY) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = INK
	b.set_border_width_all(1)
	b.border_width_top = 2
	b.shadow_color = Color(highlight, 0.0)
	b.content_margin_left = 8
	b.content_margin_right = 8
	b.content_margin_top = 4
	b.content_margin_bottom = 4
	b.corner_detail = 1
	b.set_corner_radius_all(2)
	b.anti_aliasing = false
	return b


## Parchment panel (Straw fill, Honey and Tan edges) for event text.
static func parchment_box() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = STRAW
	b.border_color = TAN
	b.set_border_width_all(2)
	b.set_content_margin_all(10)
	b.anti_aliasing = false
	return b


## A one-pixel outline box used for focus.
static func outline_box(colour: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = colour
	b.set_border_width_all(1)
	b.anti_aliasing = false
	return b


## A dark framed panel for cards and plates.
static func frame_box(fill: Color = SOOT, border: Color = DARK_OAK) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(2)
	b.set_content_margin_all(6)
	b.shadow_color = Color(INK, 0.6)
	b.shadow_size = 3
	b.shadow_offset = Vector2(0, 2)
	b.anti_aliasing = false
	return b


## The status strip's frame: a dark plate like [method frame_box] with slim
## vertical margins, so one line of Micro text fits its 20 px row.
static func strip_box() -> StyleBoxFlat:
	var b: StyleBoxFlat = frame_box(SOOT, DARK_OAK)
	b.content_margin_top = 1
	b.content_margin_bottom = 1
	return b


## A Label in text role [param role] (&"micro", &"body", &"heading",
## &"title", see [method UiThemeBuilder.role_size]) at the player's Text size.
## [param colour] is nudged along its palette ramp until it passes WCAG AA on
## [param on] (the colour behind the label: Soot for the dark panels and
## backdrops, Straw for parchment). [param outline] adds the world-text Ink
## outline and shadow, for labels drawn straight over scene art.
## [codeblock]
## var title: Label = NodeUiKit.label("Treasure", NodeUiKit.STRAW, &"heading", true)
## [/codeblock]
static func label(text: String, colour: Color = CANDLE, role: StringName = &"body", outline: bool = false, on: Color = SOOT) -> Label:
	var l := Label.new()
	l.text = text
	if outline:
		UiThemeBuilder.style_world_label(l, role, UiPalette.readable_on(colour, on))
	else:
		l.add_theme_color_override(&"font_color", UiPalette.readable_on(colour, on))
		l.add_theme_font_size_override(&"font_size", UiThemeBuilder.live_role_size(role))
	return l


## [param colour] made readable on [param on] (WCAG AA body text), for
## colours set on labels after they are built.
static func text_colour(colour: Color, on: Color = SOOT) -> Color:
	return UiPalette.readable_on(colour, on)


## A Panel-backed container with [param style].
static func panel(style: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", style)
	return p


## Status strip text: HP, gold and Luck pips.
static func status_text(run: RunData, luck_cap: int) -> String:
	return "HP %d/%d     Gold %s     Luck %d of %d" % [run.hp, run.max_hp, gold_text(run.gold), run.luck, luck_cap]


## Gold for display ("9,999+" above the cap).
static func gold_text(gold: int) -> String:
	if gold > 9999:
		return "9,999+"
	var s: String = str(gold)
	return s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3) if gold >= 1000 else s


## Colour for a reward line: heals and gains Lichen, losses Ember red, else Candle.
static func line_colour(line: String) -> Color:
	if line.begins_with("-") or line.begins_with("Lost") or line.begins_with("Belt full"):
		return EMBER_RED
	if line.begins_with("+") or line.begins_with("Healed") or line.begins_with("Relic") or line.begins_with("New"):
		return LICHEN
	return CANDLE


## Shows [param result] in the shared roll panel (or the built-in fallback)
## and returns the final result once the player closes it. [param reroll]
## must return a new RollResult when Luck is spent.
static func present_roll(host: Node, result: RollResult, luck_available: int, reroll: Callable) -> RollResult:
	var panel: Node = null
	if ResourceLoader.exists(ROLL_PANEL_PATH):
		var packed: Resource = load(ROLL_PANEL_PATH)
		if packed is PackedScene:
			panel = (packed as PackedScene).instantiate()
	if panel == null or not panel.has_method(&"present") or not panel.has_signal(&"closed"):
		if panel != null:
			panel.free()
		panel = EventRollPanel.new()
	host.add_child(panel)
	Bus.roll_presented.emit(result)
	panel.call(&"present", result, luck_available, reroll)
	var final: Variant = await panel.closed
	if is_instance_valid(panel):
		panel.queue_free()
	return final as RollResult if final is RollResult else result


## Debug only: builds a demo run when the scene is launched alone with
## [code]--route=<id>[/code]. Returns true when it did (the caller must then
## skip saves). Optional user args: --act=N, --gold=N, --luck=N, --hp=N.
static func ensure_demo_run(db: GameDb) -> bool:
	if not OS.is_debug_build():
		ensure_streams()
		return false
	var args: Dictionary = user_args()
	if RunState.has_run() and not args.has("demo"):
		ensure_streams()
		return false
	var run := RunData.new()
	run.run_id = 1
	run.run_seed = int(args.get("seed", "20261205"))
	run.status = RunData.STATUS_ACTIVE
	run.act = clampi(int(args.get("act", "1")), 1, 3)
	run.row = 3
	run.node_id = "demo_a%d" % run.act
	run.max_hp = 120
	run.hp = int(args.get("hp", "84"))
	run.gold = int(args.get("gold", "140"))
	run.luck = int(args.get("luck", "1"))
	run.weapon_id = "shortsword"
	run.spell_id = "firebolt"
	run.tale_id = str(args.get("tale", ""))
	run.stat_mods = {"might": 1, "finesse": 1, "wits": 0, "charm": 2}
	var relics: Array = db.pool(&"relics")
	for r: Dictionary in relics:
		if str(r.get("id", "")) in str(args.get("relics", "")).split(","):
			run.relics.append({"id": str(r["id"]), "state": {}})
	Rng.streams.begin_run(run.run_seed)
	RunState.begin(run)
	return true


## Starts the run's RNG streams when nothing has yet (a node scene opened
## straight from a saved run): restores the saved snapshot, else seeds them
## from the run seed.
static func ensure_streams() -> void:
	if Rng.streams.is_running() or not RunState.has_run():
		return
	var run: RunData = RunState.data
	if run.rng.is_empty() or not Rng.streams.set_state(run.rng):
		Rng.streams.begin_run(run.run_seed)


## The effective stat provider: RunFlow.stat, or the run's own stat_mods in a
## demo (RunFlow may not be built yet).
static func stat_provider(run: RunData, demo: bool) -> Callable:
	if demo:
		return func(stat: StringName) -> int: return int(run.stat_mods.get(String(stat), 0))
	return RunState.flow.stat


## User args after "--" as {"key": "value"} ("--shot=x.png" -> {"shot": "x.png"}).
static func user_args() -> Dictionary:
	var out: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else "true"
	return out


## Debug only: with --shot=<path> [--seconds=N], saves a PNG of the viewport
## after N seconds and quits. Returns true when a shot is scheduled.
static func schedule_shot(host: Node) -> bool:
	var args: Dictionary = user_args()
	if not OS.is_debug_build() or not args.has("shot"):
		return false
	var path: String = str(args["shot"])
	var timer: SceneTreeTimer = host.get_tree().create_timer(float(args.get("seconds", "2.0")), true, false, true)
	timer.timeout.connect(func() -> void:
		var img: Image = host.get_viewport().get_texture().get_image()
		var abs_path: String = path if path.is_absolute_path() else ProjectSettings.globalize_path("res://" + path)
		DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
		img.save_png(abs_path)
		print("Screenshot saved: ", abs_path)
		host.get_tree().quit())
	return true

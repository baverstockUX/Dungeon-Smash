extends Node
## Debug room preview and grammar check (ADR-0007 "A debug RoomPreview scene
## must load any room by id"). Run directly, it loads the game data, checks
## every room in data/rooms.json with [RoomValidator] and prints one line per
## problem, then either quits (with --validate; exit code 1 on any problem)
## or opens the combat room on the room named by --room=<id>.
## [codeblock]
## godot --headless --path . res://src/gameplay/rooms/room_preview.tscn -- --validate
## godot --path . res://src/gameplay/rooms/room_preview.tscn -- --room=a2_fight_overflow
## [/codeblock]


func _ready() -> void:
	if GameData.db == null or not GameData.db.is_loaded():
		Composition.register_effects(GameData.effects)
		GameData.load_all()
	var db: GameDb = GameData.db
	var report: PackedStringArray = check_all(db)
	for line: String in report:
		print(line)
	print("RoomPreview: %d rooms, %d problems, data errors %d" % [db.ids(&"rooms").size(), report.size(), db.error_count()])
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--validate"):
		get_tree().quit(1 if not report.is_empty() else 0)
		return
	SceneRouter.go(&"combat_room")


## One line per grammar problem across every room in [param db].
static func check_all(db: GameDb) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var grammar: Dictionary = db.balance_value("rooms", "grammar", {})
	var widths: Dictionary = db.balance_value("rooms", "size_widths", {})
	for room: Dictionary in db.entries(&"rooms"):
		for flip: bool in [false, true]:
			var layout: RoomLayout = RoomParser.parse(room, flip)
			for problem: String in RoomValidator.validate(layout, room, grammar, widths):
				out.append("ROOM %s%s: %s" % [room["id"], " (flipped)" if flip else "", problem])
	return out

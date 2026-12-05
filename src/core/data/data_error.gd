class_name DataError
extends RefCounted
## One problem found while loading or validating game data (game-data.md rule 5).
##
## [method format] gives the exact one-line form from the GDD:
## [codeblock]
## DATA ERROR [relics.json] relics[4] id=lucky_coin: rarity must be one of common, uncommon, rare, boss (got "legendary")
## DATA ERROR [events.json] line 212: parse failed: expected ',' or '}'
## DATA ERROR [rooms.json] rooms[7] id=cellar_03 waves[1].spawns[0]: enemy_id "cellar_grunnt" not found in enemies.json
## [/codeblock]
##
## Usage:
## [codeblock]
## var e := DataError.make_error("relics.json", "relics[4]", "lucky_coin", "", "bad rarity")
## print(e.format())
## [/codeblock]

enum Severity { ERROR, WARNING }

## ERROR blocks a run in debug builds; WARNING never blocks.
var severity: Severity = Severity.ERROR
## File name relative to the data folder, for example "rooms.json" or "balance/player.json".
var file: String = ""
## Entry locator, for example "rooms[7]" or "line 212". May be empty.
var path: String = ""
## The entry's id, when known. Printed as "id=<value>".
var entry_id: String = ""
## Location inside the entry, for example "waves[1].spawns[0]". May be empty.
var sub_path: String = ""
## Human readable message.
var message: String = ""


## Builds an ERROR record.
static func make_error(p_file: String, p_path: String, p_id: String, p_sub: String, p_message: String) -> DataError:
	return _make(Severity.ERROR, p_file, p_path, p_id, p_sub, p_message)


## Builds a WARNING record.
static func make_warning(p_file: String, p_path: String, p_id: String, p_sub: String, p_message: String) -> DataError:
	return _make(Severity.WARNING, p_file, p_path, p_id, p_sub, p_message)


static func _make(p_severity: Severity, p_file: String, p_path: String, p_id: String, p_sub: String, p_message: String) -> DataError:
	var e := DataError.new()
	e.severity = p_severity
	e.file = p_file
	e.path = p_path
	e.entry_id = p_id
	e.sub_path = p_sub
	e.message = p_message
	return e


## True for ERROR records.
func is_error() -> bool:
	return severity == Severity.ERROR


## The one-line GDD format, without a trailing newline.
func format() -> String:
	var head: String = "DATA ERROR" if severity == Severity.ERROR else "DATA WARNING"
	var parts: PackedStringArray = PackedStringArray()
	if not path.is_empty():
		parts.append(path)
	if not entry_id.is_empty():
		parts.append("id=" + entry_id)
	if not sub_path.is_empty():
		parts.append(sub_path)
	var where: String = " ".join(parts)
	if where.is_empty():
		return "%s [%s]: %s" % [head, file, message]
	return "%s [%s] %s: %s" % [head, file, where, message]

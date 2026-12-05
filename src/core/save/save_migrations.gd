class_name SaveMigrations
extends RefCounted
## Save schema migrations, one pure function per step (ADR-0005).
##
## [constant CURRENT_VERSION] is the schema this build writes. To change a save
## format: bump it, add a static [code]_v<N>_to_v<N+1>(doc, kind)[/code] below,
## add it to [method _step], and add a unit test with a fixture of version N.
##
## Usage:
## [codeblock]
## var doc: Dictionary = SaveMigrations.migrate(old_doc, &"profile")
## [/codeblock]

## The schema version this build reads and writes.
const CURRENT_VERSION: int = 1


## Runs every step from the document's schema_version to CURRENT_VERSION and
## returns the migrated copy. Returns an empty Dictionary when a step is missing.
## [param kind] is the save name (&"profile" or &"run") for steps that differ.
static func migrate(doc: Dictionary, kind: StringName) -> Dictionary:
	var out: Dictionary = doc.duplicate(true)
	var v: int = int(out.get("schema_version", 0))
	while v < CURRENT_VERSION:
		var step: Callable = _step(v)
		if not step.is_valid():
			push_error("SaveMigrations: no migration from version %d" % v)
			return {}
		out = step.call(out, kind)
		v += 1
		out["schema_version"] = v
	return out


static func _step(_from_version: int) -> Callable:
	# No migrations exist yet: version 1 is the first schema.
	return Callable()

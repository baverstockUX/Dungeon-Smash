class_name MemoryFilePort
extends FilePort
## In-memory [FilePort] for unit tests: no disk access. Failure switches
## simulate a full disk or a locked file.
##
## Usage:
## [codeblock]
## var port := MemoryFilePort.new()
## var store := SaveStore.new(port, "user://")
## port.fail_writes = true   # the next writes return false
## [/codeblock]

## Path to text.
var files: Dictionary = {}
## When true, write_text returns false and writes nothing.
var fail_writes: bool = false
## When true, rename returns false.
var fail_renames: bool = false


func exists(path: String) -> bool:
	return files.has(path)


func read_text(path: String) -> String:
	return files.get(path, "")


func write_text(path: String, text: String) -> bool:
	if fail_writes:
		return false
	files[path] = text
	return true


func remove(path: String) -> bool:
	files.erase(path)
	return true


func rename(from: String, to: String) -> bool:
	if fail_renames or not files.has(from) or files.has(to):
		return false
	files[to] = files[from]
	files.erase(from)
	return true

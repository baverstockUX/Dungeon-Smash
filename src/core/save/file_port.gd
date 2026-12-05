class_name FilePort
extends RefCounted
## The thin file I/O seam under [SaveStore] (architecture section 9).
##
## This base class does real I/O with [FileAccess] and [DirAccess]. Unit tests
## pass a subclass that keeps files in memory (tests/helpers/memory_file_port.gd).
## Paths are full paths such as "user://profile.json".
##
## Usage:
## [codeblock]
## var store := SaveStore.new(FilePort.new())            # real files
## var test_store := SaveStore.new(MemoryFilePort.new())  # in memory
## [/codeblock]


## True when [param path] exists.
func exists(path: String) -> bool:
	return FileAccess.file_exists(path)


## The whole file as UTF-8 text, or "" when it cannot be read.
func read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


## Writes [param text] to [param path], replacing it. Returns false when the
## file cannot be opened or [method FileAccess.store_string] returns false
## (4.4 and later return a bool).
func write_text(path: String, text: String) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var ok: bool = f.store_string(text)
	f.close()
	return ok


## Deletes [param path]. Returns true when it is gone afterwards.
func remove(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(path) == OK


## Renames [param from] to [param to]. The caller removes [param to] first
## (Windows will not rename onto an existing file).
func rename(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(from, to) == OK

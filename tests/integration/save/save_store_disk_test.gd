extends GdUnitTestSuite
## SaveStore with the real FilePort under user://: proves rename, backup and
## delete on this platform. Cleans up after itself.

const DIR: String = "user://test_saves"
var _store: SaveStore


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_store = SaveStore.new(FilePort.new(), DIR)


func after_test() -> void:
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(DIR)


func test_write_twice_then_read_back_from_disk() -> void:
	assert_bool(_store.write("profile", {"v": 1})).is_true()
	assert_bool(_store.write("profile", {"v": 2})).is_true()
	assert_bool(FileAccess.file_exists(DIR.path_join("profile.json.bak"))).is_true()
	assert_bool(FileAccess.file_exists(DIR.path_join("profile.json.tmp"))).is_false()
	var r: SaveStore.ReadResult = _store.read("profile")
	assert_int(r.status).is_equal(SaveStore.Status.OK)
	assert_int(r.data["v"]).is_equal(2)


func test_delete_removes_files_from_disk() -> void:
	_store.write("run", {"v": 1})
	_store.write("run", {"v": 2})
	assert_bool(_store.delete("run")).is_true()
	assert_bool(_store.exists("run")).is_false()

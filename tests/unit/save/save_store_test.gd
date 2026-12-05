extends GdUnitTestSuite
## SaveStore over an in-memory FilePort: atomic write, backup, recovery,
## version handling (ADR-0005).

const DIR: String = "user://"
var _port: MemoryFilePort
var _store: SaveStore


func before_test() -> void:
	_port = MemoryFilePort.new()
	_store = SaveStore.new(_port, DIR)


func test_round_trip_keeps_values_and_int_types() -> void:
	assert_bool(_store.write("profile", {"meta": {"embers": 233}, "flags": {"hands_won": 1}})).is_true()
	var r: SaveStore.ReadResult = _store.read("profile")
	assert_int(r.status).is_equal(SaveStore.Status.OK)
	assert_int(typeof(r.data["meta"]["embers"])).is_equal(TYPE_INT)
	assert_int(r.data["meta"]["embers"]).is_equal(233)
	assert_bool(r.data.has("schema_version")).is_false()


func test_written_file_is_canonical_json_with_version() -> void:
	_store.write("profile", {"b": 1, "a": 2})
	assert_str(_port.files["user://profile.json"]).is_equal("{\"a\":2,\"b\":1,\"schema_version\":1}")
	assert_bool(_port.files.has("user://profile.json.tmp")).is_false()


func test_second_write_keeps_previous_as_backup() -> void:
	_store.write("profile", {"v": 1})
	_store.write("profile", {"v": 2})
	assert_str(_port.files["user://profile.json.bak"]).contains("\"v\":1")
	assert_str(_port.files["user://profile.json"]).contains("\"v\":2")


func test_missing_file_reports_missing() -> void:
	assert_int(_store.read("profile").status).is_equal(SaveStore.Status.MISSING)


func test_corrupt_main_recovers_from_backup() -> void:
	_store.write("profile", {"v": 1})
	_store.write("profile", {"v": 2})
	_port.files["user://profile.json"] = "{\"v\":2,\"schema_ver"
	var r: SaveStore.ReadResult = _store.read("profile")
	assert_int(r.status).is_equal(SaveStore.Status.RECOVERED)
	assert_str(r.source).is_equal("bak")
	assert_int(r.data["v"]).is_equal(1)


func test_complete_tmp_is_used_when_main_and_backup_are_gone() -> void:
	# Power loss after the .tmp was written and the old file moved away.
	_port.files["user://run.json.tmp"] = SaveCodec.encode({"run_id": 7, "schema_version": 1})
	var r: SaveStore.ReadResult = _store.read("run")
	assert_int(r.status).is_equal(SaveStore.Status.RECOVERED)
	assert_str(r.source).is_equal("tmp")
	assert_int(r.data["run_id"]).is_equal(7)


func test_stray_tmp_is_removed_after_a_good_read() -> void:
	_store.write("profile", {"v": 1})
	_port.files["user://profile.json.tmp"] = "half writ"
	assert_int(_store.read("profile").status).is_equal(SaveStore.Status.OK)
	assert_bool(_port.files.has("user://profile.json.tmp")).is_false()


func test_failed_write_keeps_the_old_file() -> void:
	_store.write("profile", {"v": 1})
	_port.fail_writes = true
	assert_bool(_store.write("profile", {"v": 2})).is_false()
	assert_that(_store.last_error).is_equal(SaveStore.ERR_WRITE)
	_port.fail_writes = false
	assert_int(_store.read("profile").data["v"]).is_equal(1)


func test_all_files_unreadable_is_corrupt_and_quarantined() -> void:
	_port.files["user://profile.json"] = "not json"
	var r: SaveStore.ReadResult = _store.read("profile")
	assert_int(r.status).is_equal(SaveStore.Status.CORRUPT)
	assert_bool(_port.files.has("user://profile.json")).is_false()
	var quarantined: int = 0
	for path: String in _port.files:
		if path.begins_with("user://profile.corrupt."):
			quarantined += 1
	assert_int(quarantined).is_equal(1)


func test_newer_file_is_read_only() -> void:
	_port.files["user://profile.json"] = SaveCodec.encode({"schema_version": 99})
	assert_int(_store.read("profile").status).is_equal(SaveStore.Status.TOO_NEW)
	assert_bool(_store.write("profile", {"v": 1})).is_false()
	assert_that(_store.last_error).is_equal(SaveStore.ERR_READ_ONLY)
	assert_str(_port.files["user://profile.json"]).contains("99")


func test_validator_rejects_a_candidate() -> void:
	_store.write("profile", {"v": 1})
	_store.write("profile", {"v": 2})
	var r: SaveStore.ReadResult = _store.read("profile", func(d: Dictionary) -> bool: return d["v"] == 1)
	assert_int(r.status).is_equal(SaveStore.Status.RECOVERED)
	assert_int(r.data["v"]).is_equal(1)


func test_delete_removes_every_file() -> void:
	_store.write("run", {"v": 1})
	_store.write("run", {"v": 2})
	assert_bool(_store.delete("run")).is_true()
	assert_bool(_store.exists("run")).is_false()


func test_codec_turns_whole_floats_into_ints_only() -> void:
	var back: Dictionary = SaveCodec.decode("{\"a\":3.0,\"b\":2.5,\"c\":[1.0]}")
	assert_int(typeof(back["a"])).is_equal(TYPE_INT)
	assert_int(typeof(back["b"])).is_equal(TYPE_FLOAT)
	assert_int(typeof(back["c"][0])).is_equal(TYPE_INT)

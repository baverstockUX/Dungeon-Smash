extends GdUnitTestSuite
## StableHash: FNV-1a 64 against published test vectors (ADR-0004 risk mitigation).


func test_empty_string_returns_offset_basis() -> void:
	assert_str(StableHash.to_hex(StableHash.fnv1a64(""))).is_equal("cbf29ce484222325")


func test_single_letter_matches_published_vector() -> void:
	assert_str(StableHash.to_hex(StableHash.fnv1a64("a"))).is_equal("af63dc4c8601ec8c")


func test_word_matches_published_vector() -> void:
	assert_str(StableHash.to_hex(StableHash.fnv1a64("foobar"))).is_equal("85944171f73967e8")


func test_bytes_and_text_agree() -> void:
	var text: String = "4815162342:attack"
	assert_int(StableHash.fnv1a64_bytes(text.to_utf8_buffer())).is_equal(StableHash.fnv1a64(text))


func test_same_input_gives_same_hash() -> void:
	assert_int(StableHash.fnv1a64("run:map")).is_equal(StableHash.fnv1a64("run:map"))


func test_different_inputs_give_different_hashes() -> void:
	assert_int(StableHash.fnv1a64("1:map")).is_not_equal(StableHash.fnv1a64("1:loot"))


func test_to_hex_pads_to_sixteen_digits() -> void:
	assert_str(StableHash.to_hex(1)).is_equal("0000000000000001")
	assert_str(StableHash.to_hex(-1)).is_equal("ffffffffffffffff")

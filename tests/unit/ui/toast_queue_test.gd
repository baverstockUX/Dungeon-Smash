extends GdUnitTestSuite
## ToastQueue: life, stacking cap and de-duplication.


func test_toast_expires_after_life() -> void:
	var q := ToastQueue.new(2.0, 3)
	var id: int = q.push("Saved")
	q.tick(1.9)
	assert_bool(q.has(id)).is_true()
	var gone: PackedInt32Array = q.tick(0.2)
	assert_bool(gone.has(id)).is_true()
	assert_int(q.items.size()).is_equal(0)


func test_cap_drops_oldest() -> void:
	var q := ToastQueue.new(2.0, 2)
	var a: int = q.push("a")
	q.push("b")
	q.push("c")
	assert_bool(q.has(a)).is_false()
	assert_int(q.items.size()).is_equal(2)


func test_repeat_refreshes_instead_of_stacking() -> void:
	var q := ToastQueue.new(2.0, 3)
	var a: int = q.push("Luck full")
	q.tick(1.5)
	assert_int(q.push("Luck full")).is_equal(a)
	assert_int(q.items.size()).is_equal(1)
	q.tick(1.5)
	assert_bool(q.has(a)).is_true()


func test_empty_text_is_ignored() -> void:
	var q := ToastQueue.new()
	assert_int(q.push("  ")).is_equal(0)
	assert_int(q.items.size()).is_equal(0)

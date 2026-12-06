extends GdUnitTestSuite
## PositionalAmbience: the level formula (base, distance, duck, crackle
## swell and an equal-power fade), the tuning it reads, and a missing file
## playing nothing.


func test_level_adds_up_in_decibels_at_full_fade() -> void:
	assert_float(PositionalAmbience.level_db(-6.0, -4.0, -3.0, 1.5, 1.0)).is_equal_approx(-11.5, 0.0001)


func test_fade_is_equal_power() -> void:
	var half: float = PositionalAmbience.level_db(0.0, 0.0, 0.0, 0.0, 0.5)
	assert_float(half).is_equal_approx(linear_to_db(sin(PI * 0.25)), 0.0001)
	assert_float(PositionalAmbience.level_db(0.0, 0.0, 0.0, 0.0, 0.0)).is_less_equal(-79.0)


func test_configure_reads_the_tuning_and_clamps() -> void:
	var p: PositionalAmbience = auto_free(PositionalAmbience.new())
	p.configure({"volume_db": -6.0, "makeup_db": 6.0, "near_px": 28, "floor_db": -16.0, "panning_strength": -1.0,
		"crackle_boost_db": 1.5, "crackle_decay_s": 0.0, "exit_fade_s": 0.25}, null, null)
	assert_float(p.base_db).is_equal(-6.0)
	assert_float(p.makeup_db).is_equal(6.0)
	assert_float(p.field.curve.near_px).is_equal(28.0)
	assert_float(p.field.curve.floor_db).is_equal(-16.0)
	assert_float(p.panning_strength).is_equal(0.0)
	assert_float(p.crackle_decay_s).is_greater(0.0)


func test_sources_join_the_field() -> void:
	var p: PositionalAmbience = auto_free(PositionalAmbience.new())
	p.configure({}, null, null)
	var a: Node2D = auto_free(Node2D.new())
	a.position = Vector2(370, 243)
	var b: Node2D = auto_free(Node2D.new())
	b.position = Vector2(486, 226)
	assert_int(p.add_source(a)).is_equal(0)
	assert_int(p.add_source(b, -4.0)).is_equal(1)
	assert_int(p.field.size()).is_equal(2)
	assert_float(p.field.source_x(1)).is_equal(486.0)


func test_a_missing_stream_plays_nothing() -> void:
	var p: PositionalAmbience = auto_free(PositionalAmbience.new())
	p.start(null, 1.0)
	assert_bool(p.playing).is_false()
	assert_object(p.stream).is_null()

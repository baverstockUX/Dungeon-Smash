extends GdUnitTestSuite
## The audio buses are declared in res://default_bus_layout.tres, never added
## at run time: a bus added at run time silences all sound in the web build.

const Director := preload("res://src/audio/audio_director.gd")
const LAYOUT_PATH: String = "res://default_bus_layout.tres"


func _layout_text() -> String:
	return FileAccess.get_file_as_string(LAYOUT_PATH)


func test_layout_file_exists_and_loads() -> void:
	assert_bool(ResourceLoader.exists(LAYOUT_PATH)).is_true()
	assert_object(load(LAYOUT_PATH)).is_instanceof(AudioBusLayout)


func test_layout_declares_every_bus_the_director_uses() -> void:
	var text: String = _layout_text()
	var names: Array[StringName] = Director.BUSES.duplicate()
	names.append(Director.RAIN_BUS)
	for bus: StringName in names:
		assert_str(text).contains('name = &"%s"' % bus)


func test_rain_bus_sends_to_ambience_with_a_low_pass() -> void:
	var text: String = _layout_text()
	assert_str(text).contains('send = &"Ambience"')
	assert_str(text).contains("AudioEffectLowPassFilter")


func test_project_uses_the_default_layout_path() -> void:
	var setting: String = str(ProjectSettings.get_setting("audio/buses/default_bus_layout", LAYOUT_PATH))
	assert_str(setting).is_equal(LAYOUT_PATH)

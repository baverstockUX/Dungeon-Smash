extends GdUnitTestSuite
## AudioDirector.resolve_scene_cue: elite fights get their own track, other
## fights keep the act music, and unlisted scenes leave the music alone.

const Director := preload("res://src/audio/audio_director.gd")
const CFG: Dictionary = {
	"scene_music": {"title": "music_title", "tavern": "", "combat_room": "music_act{act}", "run_results": "keep"},
	"scene_music_by_kind": {"combat_room": {"elite": "music_elite"}},
}


func test_elite_fight_plays_the_elite_cue() -> void:
	assert_str(Director.resolve_scene_cue(CFG, &"combat_room", 2, "elite")).is_equal("music_elite")


func test_ordinary_fight_plays_the_act_cue() -> void:
	assert_str(Director.resolve_scene_cue(CFG, &"combat_room", 2, "fight")).is_equal("music_act2")
	assert_str(Director.resolve_scene_cue(CFG, &"combat_room", 1, "")).is_equal("music_act1")


func test_kind_table_only_applies_to_its_scene() -> void:
	assert_str(Director.resolve_scene_cue(CFG, &"title", 1, "elite")).is_equal("music_title")


func test_unlisted_scene_keeps_the_music() -> void:
	assert_str(Director.resolve_scene_cue(CFG, &"merchant", 1, "elite")).is_equal(Director.KEEP)


func test_empty_cue_means_silence() -> void:
	assert_str(Director.resolve_scene_cue(CFG, &"tavern", 1, "")).is_equal("")


func test_act_is_never_below_one() -> void:
	assert_str(Director.resolve_scene_cue(CFG, &"combat_room", 0, "fight")).is_equal("music_act1")


func test_missing_kind_table_falls_back() -> void:
	var cfg: Dictionary = {"scene_music": {"combat_room": "music_act{act}"}}
	assert_str(Director.resolve_scene_cue(cfg, &"combat_room", 3, "elite")).is_equal("music_act3")

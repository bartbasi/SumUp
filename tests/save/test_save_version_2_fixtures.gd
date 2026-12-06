extends "res://tests/base_test.gd"
## AT-192 with Bart's real save of 2026-10-21 (tests/save/fixtures/, copied
## unchanged): it loads through the version 2 code exactly as before, with the
## new fields at their old save defaults, and a save and load as run format 3 and
## profile format 2 moves nothing.

const F := preload("res://tests/save/save_fixtures.gd")

const RUN_FIXTURE: String = "res://tests/save/fixtures/bart_2026_10_20_run.json"
const PROFILE_FIXTURE: String = "res://tests/save/fixtures/bart_2026_10_20_profile.json"
const RUN_MD5: String = "beb18cee83c937b06f34656e43557021"
const PROFILE_MD5: String = "7b6116cf901e6e3ce44cf493780492bf"
const SCORE: String = "9221253119629040934"

var _dir: String = ""
var _config: GameConfig = GameConfig.new()


func before_each() -> void:
	_dir = F.make_temp_dir()
	_config = GameConfig.new()
	F.write_bytes(_dir.path_join("run.json"), FileAccess.get_file_as_bytes(RUN_FIXTURE))
	F.write_bytes(_dir.path_join("profile.json"), FileAccess.get_file_as_bytes(PROFILE_FIXTURE))


func after_each() -> void:
	F.remove_temp_dir(_dir)


func _service() -> SaveService:
	var service: SaveService = SaveService.new(_dir)
	service.set_stop_count(30)
	return service


func _file_data(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_bytes(path).get_string_from_utf8())


func _ints(list: Array) -> Array:
	var result: Array = []
	for value: Variant in list:
		result.append(int(value))
	return result


func _cells(values: PackedInt64Array) -> Array:
	var result: Array = []
	for value: int in values:
		result.append(value)
	return result


## The fields of AT-192 for Bart's run, as loaded.
func _assert_bart_run(state: RunState, label: String) -> void:
	var file: Dictionary = _file_data(RUN_FIXTURE)
	assert_true(state != null, "%s: the run loads" % label)
	if state == null:
		return
	assert_eq(_cells(state.cells), _ints(file["cells"]), "%s: the same board" % label)
	assert_eq(F.text(state.score), SCORE, "%s: the same score" % label)
	assert_eq(state.run_highest, 56, "%s: run highest tile 2^56" % label)
	assert_eq(state.free_used, 15, "%s: 15 free boosters used" % label)
	assert_eq(F.text(state.best_at_start), file["best_at_start"], "%s: Best Score at the start" % label)
	assert_true(state.has_snapshot(), "%s: the snapshot" % label)
	assert_eq(_cells(state.snapshot_cells), _ints((file["snapshot"] as Dictionary)["cells"]), "%s: the snapshot board" % label)
	assert_eq(F.text(state.snapshot_points), (file["snapshot"] as Dictionary)["points"], "%s: the snapshot points" % label)
	assert_eq(state.chain_stars, 0, "%s: chain stars 0" % label)
	assert_eq(state.chain_free, 0, "%s: chain free boosters 0" % label)
	assert_true(state.peak_score.equals(state.score), "%s: peak score equals the score" % label)
	assert_eq(state.snapshot_star, 0, "%s: no star grant" % label)
	assert_eq(state.snapshot_free, 0, "%s: no free grant" % label)
	assert_eq(CoreRules.total_stars(state, _config), 46, "%s: 46 stars" % label)
	assert_eq(CoreRules.free_earned_total(state, _config), 15, "%s: 15 free boosters earned" % label)
	assert_eq(CoreRules.free_held(state, _config), 0, "%s: none held" % label)


## The fields of AT-192 for Bart's profile, as loaded.
func _assert_bart_profile(settings: Settings, records: Records, list: HighScores, progress: ChallengeProgress, label: String) -> void:
	assert_true(settings.sound_on, "%s: sound on" % label)
	assert_eq(settings.skin_id, &"slate", "%s: Slate" % label)
	assert_eq(F.text(records.best_score), SCORE, "%s: Best Score" % label)
	assert_eq(records.best_tile, 56, "%s: Best Tile 2^56" % label)
	assert_eq(list.rows.size(), 1, "%s: one high score row" % label)
	if list.rows.size() == 1:
		assert_eq(F.text(list.rows[0].score), SCORE, "%s: with his Best Score" % label)
		assert_eq(list.rows[0].tile, 0, "%s: no tile" % label)
		assert_eq(list.rows[0].date, "", "%s: no date" % label)
		assert_true(list.rows[0].is_seeded(), "%s: the seeded row" % label)
	assert_eq(progress.beaten_count(), 0, "%s: nothing beaten" % label)


func test_the_fixtures_are_bart_files_unchanged() -> void:
	assert_eq(FileAccess.get_md5(RUN_FIXTURE), RUN_MD5, "run.json md5")
	assert_eq(FileAccess.get_md5(PROFILE_FIXTURE), PROFILE_MD5, "profile.json md5")


func test_his_run_loads_with_the_new_fields_at_their_defaults() -> void:
	_assert_bart_run(_service().load_run(_config), "first load")


func test_his_profile_loads_with_a_seeded_list_and_nothing_beaten() -> void:
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_service().load_profile(settings, records, list, progress)
	_assert_bart_profile(settings, records, list, progress, "first load")


func test_his_profile_data_is_fully_valid_as_format_1() -> void:
	var problems: PackedStringArray = SaveCodec.data_to_profile(_file_data(PROFILE_FIXTURE), Settings.new(), Records.new(), HighScores.new(), ChallengeProgress.new(), 30)
	assert_eq(problems.size(), 0, "no problems: %s" % ", ".join(problems))


func test_his_files_are_read_without_being_changed() -> void:
	var service: SaveService = _service()
	service.load_run(_config)
	service.load_profile(Settings.new(), Records.new(), HighScores.new(), ChallengeProgress.new())
	service.flush()
	assert_eq(FileAccess.get_md5(_dir.path_join("run.json")), RUN_MD5, "run.json is untouched by loading")
	assert_eq(FileAccess.get_md5(_dir.path_join("profile.json")), PROFILE_MD5, "profile.json is untouched by loading")


func test_saved_again_as_format_3_and_format_2_nothing_moves() -> void:
	var service: SaveService = _service()
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	service.load_profile(settings, records, list, progress)
	var state: RunState = service.load_run(_config)
	assert_true(state != null, "his run loads")
	assert_true(service.save_run(state), "the run saves")
	assert_true(service.save_profile(settings, records, list, progress), "the profile saves")
	var run_file: Dictionary = _file_data(_dir.path_join("run.json"))
	assert_eq(int(run_file["format"]), 3, "run format 3")
	assert_eq(int(run_file["chain_stars"]), 0, "chain stars 0 in the file")
	assert_eq(int(run_file["chain_free"]), 0, "chain free boosters 0 in the file")
	assert_eq(run_file["peak_score"], SCORE, "peak score equals the score in the file")
	var snapshot: Dictionary = run_file["snapshot"]
	assert_eq(int(snapshot["star"]), 0, "no star grant in the file")
	assert_eq(int(snapshot["free"]), 0, "no free grant in the file")
	var profile_file: Dictionary = _file_data(_dir.path_join("profile.json"))
	assert_eq(int(profile_file["format"]), 2, "profile format 2")
	assert_eq((profile_file["high_scores"] as Array).size(), 1, "the one seeded row is written")
	assert_eq((profile_file["challenges"] as Array).size(), 0, "nothing beaten is written")
	# Load the new files again, with a new service.
	var again: SaveService = _service()
	var settings_2: Settings = Settings.new()
	var records_2: Records = Records.new()
	var list_2: HighScores = HighScores.new()
	var progress_2: ChallengeProgress = ChallengeProgress.new()
	again.load_profile(settings_2, records_2, list_2, progress_2)
	_assert_bart_profile(settings_2, records_2, list_2, progress_2, "second load")
	var state_2: RunState = again.load_run(_config)
	_assert_bart_run(state_2, "second load")
	assert_true(state != null and state_2 != null and state.equals(state_2), "the run is equal field by field")
	assert_true(list.equals(list_2), "the list is equal")
	# And once more, as a fixed point: a third save writes the same bytes.
	var run_bytes: PackedByteArray = F.read_bytes(_dir.path_join("run.json"))
	var profile_bytes: PackedByteArray = F.read_bytes(_dir.path_join("profile.json"))
	assert_true(again.save_run(state_2), "saved a third time")
	assert_true(again.save_profile(settings_2, records_2, list_2, progress_2), "profile saved a third time")
	assert_eq(F.read_bytes(_dir.path_join("run.json")), run_bytes, "run.json is stable")
	assert_eq(F.read_bytes(_dir.path_join("profile.json")), profile_bytes, "profile.json is stable")


func test_the_records_step_keeps_best_score_for_his_run() -> void:
	var service: SaveService = _service()
	var records: Records = Records.new()
	service.load_profile(Settings.new(), records, HighScores.new(), ChallengeProgress.new())
	var state: RunState = service.load_run(_config)
	assert_true(state != null, "loads")
	if state == null:
		return
	assert_false(records.update_from(state), "the larger of Best Score and the peak (his score): nothing rises")
	assert_eq(F.text(records.best_score), SCORE, "Best Score as saved")

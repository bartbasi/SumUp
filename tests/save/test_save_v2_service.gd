extends "res://tests/base_test.gd"
## Version 2 through SaveService (GDD D-57, AT-192, AT-197, AT-216, docs/ARCHITECTURE.md
## 18.5): the profile methods take the list and the beaten stops, and every other
## rule of section 10 still holds. The service's stop count is set to 30, as the
## catalog holds none until the stops land.

const F := preload("res://tests/save/save_fixtures.gd")
const STOPS: int = 30

var _dir: String = ""
var _service: SaveService = null


func before_each() -> void:
	_dir = F.make_temp_dir()
	_service = _open()


func after_each() -> void:
	_service = null
	F.remove_temp_dir(_dir)


func _open() -> SaveService:
	var service: SaveService = SaveService.new(_dir)
	service.set_stop_count(STOPS)
	return service


func _profile_path() -> String:
	return _dir.path_join("profile.json")


func _run_path() -> String:
	return _dir.path_join("run.json")


func _records(score: int, tile: int) -> Records:
	var records: Records = Records.new()
	records.best_score = BigNum.from_int(score)
	records.best_tile = tile
	return records


func _row(score: int, tile: int, date: String) -> HighScoreRow:
	var row: HighScoreRow = HighScoreRow.new()
	row.score = BigNum.from_int(score)
	row.tile = tile
	row.date = date
	return row


func _list() -> HighScores:
	var list: HighScores = HighScores.new()
	list.rows.append(_row(5000, 9, "2026-12-05"))
	list.rows.append(_row(3000, 7, "2026-11-20"))
	list.rows.append(_row(1000, 0, ""))
	return list


func _progress(stops: Array) -> ChallengeProgress:
	var progress: ChallengeProgress = ChallengeProgress.new()
	for stop: int in stops:
		progress.mark_beaten(stop)
	return progress


func _save(records: Records, list: HighScores, progress: ChallengeProgress) -> bool:
	return _service.save_profile(Settings.new(), records, list, progress)


# Round trips

func test_the_list_and_the_beaten_stops_survive_a_restart() -> void:
	var list: HighScores = _list()
	assert_true(_save(_records(5000, 9), list, _progress([1, 2, 3, 5])), "saved")
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var loaded_list: HighScores = HighScores.new()
	var loaded_progress: ChallengeProgress = ChallengeProgress.new()
	_open().load_profile(settings, records, loaded_list, loaded_progress)
	assert_true(list.equals(loaded_list), "the list is the same")
	assert_eq(loaded_progress.beaten(), PackedInt32Array([1, 2, 3, 5]), "the beaten stops are the same")
	assert_eq(F.text(records.best_score), "5000", "Best Score")
	assert_eq(records.best_tile, 9, "Best Tile")


func test_the_file_is_format_2_with_the_new_keys() -> void:
	_save(_records(5000, 9), _list(), _progress([1, 2]))
	var data: Dictionary = JSON.parse_string(F.read_text(_profile_path()))
	assert_eq(data.keys(), ["format", "settings", "records", "high_scores", "challenges"], "keys")
	assert_eq(data["format"], 2.0, "format 2")
	assert_eq(data["challenges"], [1.0, 2.0], "the beaten stops")
	assert_eq((data["high_scores"] as Array).size(), 3, "three rows")


func test_queued_profiles_carry_the_new_arguments() -> void:
	assert_true(_service.queue_profile(Settings.new(), _records(5000, 9), _list(), _progress([1])), "queued")
	_service.flush()
	var progress: ChallengeProgress = ChallengeProgress.new()
	var list: HighScores = HighScores.new()
	_open().load_profile(Settings.new(), Records.new(), list, progress)
	assert_eq(progress.beaten(), PackedInt32Array([1]), "the beaten stop landed")
	assert_eq(list.rows.size(), 3, "the list landed")


func test_every_argument_is_required() -> void:
	assert_false(_service.save_profile(null, Records.new(), HighScores.new(), ChallengeProgress.new()), "no settings")
	assert_false(_service.save_profile(Settings.new(), null, HighScores.new(), ChallengeProgress.new()), "no records")
	assert_false(_service.save_profile(Settings.new(), Records.new(), null, ChallengeProgress.new()), "no list")
	assert_false(_service.save_profile(Settings.new(), Records.new(), HighScores.new(), null), "no beaten stops")
	assert_false(_service.queue_profile(Settings.new(), Records.new(), null, ChallengeProgress.new()), "queue: no list")
	assert_false(_service.queue_profile(Settings.new(), Records.new(), HighScores.new(), null), "queue: no beaten stops")
	assert_false(FileAccess.file_exists(_profile_path()), "nothing was written")


func test_the_default_stop_count_is_the_catalogs() -> void:
	var service: SaveService = SaveService.new(_dir)
	var count: int = ChallengeCatalog.count()
	assert_true(service.save_profile(Settings.new(), Records.new(), HighScores.new(), _progress([1])), "saved")
	var progress: ChallengeProgress = ChallengeProgress.new()
	SaveService.new(_dir).load_profile(Settings.new(), Records.new(), HighScores.new(), progress)
	assert_eq(progress.beaten().size(), 1 if count >= 1 else 0, "stop 1 loads only when the catalog has it (%d stops)" % count)


func test_the_file_is_plain_ascii_and_small() -> void:
	_save(_records(5000, 9), _list(), _progress([1, 2, 3]))
	var bytes: PackedByteArray = F.read_bytes(_profile_path())
	for byte: int in bytes:
		assert_true(byte > 0 and byte < 128, "byte %d is ASCII" % byte)
		if byte == 0 or byte >= 128:
			break
	assert_true(bytes.size() < 2000, "a normal profile is small")


func test_ten_rows_at_the_score_ceiling_still_fit_under_the_cap() -> void:
	var top: BigNum = F.pow2_plus(GameConfig.new().max_score_bits, -1)
	var records: Records = Records.new()
	records.best_score = top
	records.best_tile = 65535
	var list: HighScores = HighScores.new()
	for index: int in 10:
		var row: HighScoreRow = HighScoreRow.new()
		row.score = top
		row.tile = 65535 - index
		row.date = "2026-12-%02d" % (index + 1)
		list.rows.append(row)
	assert_true(_save(records, list, _progress([])), "saved")
	var size: int = F.read_bytes(_profile_path()).size()
	assert_true(size < SaveService.MAX_BYTES, "%d bytes is under the cap" % size)
	var loaded_list: HighScores = HighScores.new()
	_open().load_profile(Settings.new(), Records.new(), loaded_list, ChallengeProgress.new())
	assert_true(list.equals(loaded_list), "and loads back")


# Loading

func test_a_format_1_profile_file_gets_a_seeded_list() -> void:
	F.write_text(_profile_path(), "{\"format\": 1, \"settings\": {\"sound_on\": false, \"skin\": \"nova\"}, \"records\": {\"best_score\": \"7000\", \"best_tile\": 10}}")
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_service.load_profile(settings, records, list, progress)
	assert_false(settings.sound_on, "sound")
	assert_eq(settings.skin_id, &"nova", "skin")
	assert_eq(F.text(records.best_score), "7000", "Best Score")
	assert_eq(list.rows.size(), 1, "one row")
	assert_true(list.rows[0].is_seeded() and F.text(list.rows[0].score) == "7000", "seeded from Best Score")
	assert_eq(progress.beaten_count(), 0, "nothing beaten")
	assert_true(FileAccess.file_exists(_profile_path()), "the file is kept")
	# Saving it again writes format 2 with the same settings and records.
	assert_true(_service.save_profile(settings, records, list, progress), "saved again")
	var data: Dictionary = JSON.parse_string(F.read_text(_profile_path()))
	assert_eq(data["format"], 2.0, "now format 2")
	assert_eq((data["high_scores"] as Array).size(), 1, "with the seeded row")


func test_a_bad_list_in_the_real_file_is_seeded_and_the_rest_kept() -> void:
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(5000, 9), _list(), _progress([1, 2]))
	(data["high_scores"] as Array).append((data["high_scores"] as Array)[0])
	F.write_text(_profile_path(), F.to_text(data))
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_service.load_profile(Settings.new(), records, list, progress)
	assert_eq(F.text(records.best_score), "5000", "Best Score kept")
	assert_eq(list.rows.size(), 1, "the list is seeded")
	assert_true(list.rows[0].is_seeded(), "one seeded row")
	assert_eq(progress.beaten(), PackedInt32Array([1, 2]), "the beaten stops are kept")


func test_a_bad_beaten_list_in_the_real_file_is_emptied_and_the_rest_kept() -> void:
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(5000, 9), _list(), _progress([1, 2]))
	data["challenges"] = [1, 2, 12]
	F.write_text(_profile_path(), F.to_text(data))
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_service.load_profile(Settings.new(), Records.new(), list, progress)
	assert_eq(list.rows.size(), 3, "the list is kept")
	assert_eq(progress.beaten_count(), 0, "nothing is beaten")


func test_a_valid_temp_profile_wins_with_its_list() -> void:
	_save(_records(5000, 9), _list(), _progress([1]))
	var newer: HighScores = _list()
	newer.rows.insert(0, _row(9000, 10, "2026-12-06"))
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(9000, 10), newer, _progress([1, 2]))
	F.write_text(_profile_path() + ".tmp", F.to_text(data))
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_open().load_profile(Settings.new(), Records.new(), list, progress)
	assert_eq(list.rows.size(), 4, "the temp file's list")
	assert_eq(progress.beaten(), PackedInt32Array([1, 2]), "and its beaten stops")
	assert_false(FileAccess.file_exists(_profile_path() + ".tmp"), "moved into place")


func test_a_temp_profile_with_a_bad_list_is_deleted_and_the_real_file_used() -> void:
	_save(_records(5000, 9), _list(), _progress([1]))
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(5000, 9), _list(), _progress([1, 2]))
	(data["high_scores"] as Array)[0]["date"] = "2026-02-30"
	F.write_text(_profile_path() + ".tmp", F.to_text(data))
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_open().load_profile(Settings.new(), Records.new(), list, progress)
	assert_false(FileAccess.file_exists(_profile_path() + ".tmp"), "the bad temp file is deleted")
	assert_eq(list.rows.size(), 3, "the real file's list")
	assert_eq(progress.beaten(), PackedInt32Array([1]), "and its beaten stops")


func test_the_last_good_copy_brings_back_the_list_and_the_beaten_stops() -> void:
	_save(_records(5000, 9), _list(), _progress([1, 2]))
	var second: HighScores = _list()
	second.rows.insert(0, _row(5000, 9, "2026-12-06"))
	_save(_records(5000, 9), second, _progress([1, 2, 3]))
	assert_true(FileAccess.file_exists(_profile_path() + ".bak"), "a last good copy exists")
	F.write_text(_profile_path(), "{\"format\": 2, \"settings\":")
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_open().load_profile(Settings.new(), Records.new(), list, progress)
	assert_eq(list.rows.size(), 3, "the list of the save before")
	assert_eq(progress.beaten(), PackedInt32Array([1, 2]), "and its beaten stops")


func test_a_profile_whose_list_fails_falls_back_to_a_valid_last_good_copy() -> void:
	_save(_records(5000, 9), _list(), _progress([1]))
	_save(_records(5000, 9), _list(), _progress([1, 2]))
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(5000, 9), _list(), _progress([1, 2]))
	(data["high_scores"] as Array).reverse()
	F.write_text(_profile_path(), F.to_text(data))
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	_open().load_profile(Settings.new(), Records.new(), list, progress)
	assert_eq(list.rows.size(), 3, "the copy's list")
	assert_eq(progress.beaten(), PackedInt32Array([1]), "and its beaten stops")


func test_hostile_profile_files_never_crash_and_keep_the_good_parts() -> void:
	var good: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(5000, 9), _list(), _progress([1, 2]))
	var cases: Dictionary = {
		"rows as text": ["high_scores", "x"],
		"rows as null": ["high_scores", null],
		"rows as numbers": ["high_scores", [1, 2, 3]],
		"beaten as text": ["challenges", "1,2"],
		"beaten as null": ["challenges", null],
		"beaten as nested": ["challenges", [[1], [2]]],
		"beaten as objects": ["challenges", [{"a": 1}]],
	}
	for label: String in cases:
		var data: Dictionary = good.duplicate(true)
		data[cases[label][0]] = cases[label][1]
		F.write_text(_profile_path(), F.to_text(data))
		var records: Records = Records.new()
		var list: HighScores = HighScores.new()
		var progress: ChallengeProgress = ChallengeProgress.new()
		_open().load_profile(Settings.new(), records, list, progress)
		assert_eq(F.text(records.best_score), "5000", "%s: Best Score kept" % label)
		if cases[label][0] == "high_scores":
			assert_eq(list.rows.size(), 1, "%s: seeded" % label)
			assert_eq(progress.beaten_count(), 2, "%s: beaten kept" % label)
		else:
			assert_eq(list.rows.size(), 3, "%s: list kept" % label)
			assert_eq(progress.beaten_count(), 0, "%s: nothing beaten" % label)


# AT-216, AT-197: what the profile writes touch

func test_beaten_stops_change_only_the_profile_file() -> void:
	assert_true(_service.save_run(F.control_run()), "a run is saved")
	_save(_records(5000, 9), _list(), _progress([]))
	var run_bytes: PackedByteArray = F.read_bytes(_run_path())
	assert_false(run_bytes.is_empty(), "the run file is there")
	var before: PackedByteArray = F.read_bytes(_profile_path())
	assert_true(_save(_records(5000, 9), _list(), _progress([1])), "stop 1 beaten")
	assert_eq(F.read_bytes(_run_path()), run_bytes, "run.json is byte for byte the same")
	assert_ne(F.read_bytes(_profile_path()), before, "profile.json changed")
	assert_false(FileAccess.file_exists(_run_path() + ".bak"), "no run copy was made")


func test_a_beaten_stop_written_again_changes_no_file() -> void:
	var records: Records = _records(5000, 9)
	var list: HighScores = _list()
	var progress: ChallengeProgress = _progress([1])
	assert_true(_service.queue_profile(Settings.new(), records, list, progress), "queued")
	_service.flush()
	var bytes: PackedByteArray = F.read_bytes(_profile_path())
	progress.mark_beaten(1)
	assert_true(_service.queue_profile(Settings.new(), records, list, progress), "queued again")
	_service.flush()
	assert_eq(F.read_bytes(_profile_path()), bytes, "the same bytes")


func test_at_197_d_a_held_profile_write_has_not_landed_until_released() -> void:
	assert_true(_save(_records(5000, 9), _list(), _progress([])), "a profile is saved")
	_service.set_hold(true)
	assert_true(_service.queue_profile(Settings.new(), _records(5000, 9), _list(), _progress([1])), "the win is queued")
	assert_false(_service.is_idle(), "the write has not landed")
	var progress: ChallengeProgress = ChallengeProgress.new()
	SaveService.new(_dir).load_profile(Settings.new(), Records.new(), HighScores.new(), progress)
	assert_eq(progress.beaten_count(), 0, "the file does not hold the stop yet")
	_service.set_hold(false)
	_service.flush()
	assert_true(_service.is_idle(), "landed")
	_open().load_profile(Settings.new(), Records.new(), HighScores.new(), progress)
	assert_eq(progress.beaten(), PackedInt32Array([1]), "now the file holds it")


func test_an_unopenable_profile_is_not_written_over_with_a_new_list() -> void:
	_save(_records(5000, 9), _list(), _progress([1]))
	var service: SaveService = _open()
	service.set_unopenable(_profile_path(), -1)
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	service.load_profile(Settings.new(), Records.new(), list, progress)
	assert_eq(list.rows.size(), 0, "nothing was loaded")
	assert_false(service.save_profile(Settings.new(), Records.new(), list, progress), "save refused")
	assert_false(service.queue_profile(Settings.new(), Records.new(), list, progress), "queue refused")
	service.set_unopenable(_profile_path(), 0)
	var later: ChallengeProgress = ChallengeProgress.new()
	_open().load_profile(Settings.new(), Records.new(), HighScores.new(), later)
	assert_eq(later.beaten(), PackedInt32Array([1]), "the file still holds the stop")

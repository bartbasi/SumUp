extends "res://tests/base_test.gd"
## SEC-07: the profile the game writes always loads back in full. A list row
## the loader would refuse (no real date beside a tile, a tile above Best Tile)
## is made valid or left out by the writer, and the settings, Best Score and
## beaten stops are never lost because of the list.

const F := preload("res://tests/save/save_fixtures.gd")
const STOPS: int = 30

var _dir: String = ""


func before_each() -> void:
	_dir = F.make_temp_dir()


func after_each() -> void:
	F.remove_temp_dir(_dir)


func _open() -> SaveService:
	var service: SaveService = SaveService.new(_dir)
	service.set_stop_count(STOPS)
	return service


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


func _settings(skin: StringName, sound: bool) -> Settings:
	var settings: Settings = Settings.new()
	settings.set_skin_id(skin)
	settings.set_sound_on(sound)
	return settings


func _progress(stops: Array) -> ChallengeProgress:
	var progress: ChallengeProgress = ChallengeProgress.new()
	var list: PackedInt32Array = PackedInt32Array()
	for stop: Variant in stops:
		list.append(int(stop))
	progress.set_beaten(list)
	return progress


func _list(rows: Array[HighScoreRow]) -> HighScores:
	var list: HighScores = HighScores.new()
	list.rows = rows
	return list


## Saves a good first profile, then the newest one with the given list, and
## loads a fresh service. Returns [settings, records, list, progress].
func _two_saves(newest_rows: Array[HighScoreRow], newest_records: Records, queued: bool) -> Array:
	var first: SaveService = _open()
	assert_true(first.save_profile(_settings(&"slate", true), _records(5000, 9), _list([_row(5000, 9, "2026-12-01"), _row(2000, 8, "2026-11-30")]), _progress([1])), "the first save")
	var second: SaveService = _open()
	var newest: Settings = _settings(&"nova", false)
	var progress: ChallengeProgress = _progress([1, 2])
	if queued:
		assert_true(second.queue_profile(newest, newest_records, _list(newest_rows), progress), "queued")
		second.flush()
	else:
		assert_true(second.save_profile(newest, newest_records, _list(newest_rows), progress), "saved")
	var loaded_settings: Settings = Settings.new()
	var loaded_records: Records = Records.new()
	var loaded_list: HighScores = HighScores.new()
	var loaded_progress: ChallengeProgress = ChallengeProgress.new()
	_open().load_profile(loaded_settings, loaded_records, loaded_list, loaded_progress)
	return [loaded_settings, loaded_records, loaded_list, loaded_progress]


func _assert_newest(loaded: Array, rows: int) -> void:
	var settings: Settings = loaded[0]
	var records: Records = loaded[1]
	var list: HighScores = loaded[2]
	var progress: ChallengeProgress = loaded[3]
	assert_eq(settings.skin_id, &"nova", "the newest skin")
	assert_false(settings.sound_on, "the newest sound setting")
	assert_eq(records.best_score.to_int(), 6000, "the newest Best Score, no fall back to the last good copy")
	assert_eq(records.best_tile, 10, "the newest Best Tile")
	assert_eq(progress.beaten(), PackedInt32Array([1, 2]), "the newest beaten stops")
	assert_eq(list.rows.size(), rows, "the list rows")
	assert_true(HighScores.is_valid(list.rows, records, GameConfig.new()), "the list is valid")
	assert_false(list.rows.is_empty() or list.rows[0].is_seeded(), "the list was not seeded again")


func test_sec07_a_row_with_a_1970_date_never_costs_the_newest_profile() -> void:
	var rows: Array[HighScoreRow] = [_row(6000, 10, "1970-01-01"), _row(5000, 9, "2026-12-01"), _row(2000, 8, "2026-11-30")]
	var loaded: Array = _two_saves(rows, _records(6000, 10), false)
	_assert_newest(loaded, 2)
	assert_eq((loaded[2] as HighScores).rows[0].score.to_int(), 5000, "the row without a real date is left out")


func test_sec07_a_row_with_a_tile_above_best_tile_is_clamped() -> void:
	var rows: Array[HighScoreRow] = [_row(6000, 40, "2026-12-05"), _row(5000, 9, "2026-12-01"), _row(2000, 8, "2026-11-30")]
	var loaded: Array = _two_saves(rows, _records(6000, 10), false)
	_assert_newest(loaded, 3)
	var list: HighScores = loaded[2]
	assert_eq(list.rows[0].score.to_int(), 6000, "the row is kept")
	assert_eq(list.rows[0].tile, 10, "its tile is clamped to Best Tile")
	assert_eq(list.rows[0].date, "2026-12-05", "its date is kept")


func test_sec07_the_queued_write_is_checked_too() -> void:
	var rows: Array[HighScoreRow] = [_row(6000, 40, ""), _row(5000, 9, "2026-12-01")]
	var loaded: Array = _two_saves(rows, _records(6000, 10), true)
	_assert_newest(loaded, 1)


func test_sec07_never_writes_a_date_beside_a_tile_that_is_empty() -> void:
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(6000, 10), _list([_row(6000, 10, ""), _row(100, 3, "garbage")]), ChallengeProgress.new(), STOPS)
	assert_eq((data["high_scores"] as Array).size(), 0, "both rows are left out")
	var seeded: HighScoreRow = _row(900, 0, "")
	var kept: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(6000, 10), _list([seeded, _row(800, 0, "")]), ChallengeProgress.new(), STOPS)
	assert_eq((kept["high_scores"] as Array).size(), 1, "one seeded row at most")


func test_sec07_rows_are_sorted_cut_and_never_above_best_score() -> void:
	var rows: Array[HighScoreRow] = [_row(100, 3, "2026-12-01"), _row(900, 3, "2026-12-01"), _row(99999, 3, "2026-12-01")]
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), _records(1000, 5), _list(rows), ChallengeProgress.new(), STOPS)
	var written: Array = data["high_scores"]
	assert_eq(written.size(), 2, "the row above Best Score is left out")
	assert_eq(written[0]["score"], "900", "sorted, highest first")


func test_sec07_a_beaten_list_the_loader_refuses_is_not_written() -> void:
	var service: SaveService = _open()
	assert_true(service.save_profile(_settings(&"nova", false), _records(6000, 10), _list([_row(6000, 10, "2026-12-05")]), _progress([1, 99])), "the profile is written without the bad beaten list")
	var progress: ChallengeProgress = ChallengeProgress.new()
	var records: Records = Records.new()
	var settings: Settings = Settings.new()
	_open().load_profile(settings, records, HighScores.new(), progress)
	assert_eq(progress.beaten(), PackedInt32Array(), "no beaten stops")
	assert_eq(records.best_score.to_int(), 6000, "but the records are kept")
	assert_eq(settings.skin_id, &"nova", "and the settings")


func test_sec07_an_unwritable_profile_keeps_the_file_on_disk() -> void:
	var service: SaveService = _open()
	assert_true(service.save_profile(_settings(&"nova", false), _records(6000, 10), _list([_row(6000, 10, "2026-12-05")]), _progress([1])), "a good first save")
	var before: PackedByteArray = F.read_bytes(_dir.path_join("profile.json"))
	# A skin id that is not plain ASCII never loads back: the write is refused.
	var odd: Settings = Settings.new()
	odd.skin_id = StringName(String.chr(0xE9))
	var written: bool = service.save_profile(odd, _records(7000, 10), _list([]), _progress([1]))
	assert_false(written, "the write is refused")
	assert_eq(F.read_bytes(_dir.path_join("profile.json")), before, "the file on disk is as it was")

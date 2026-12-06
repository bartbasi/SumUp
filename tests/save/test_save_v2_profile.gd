extends "res://tests/base_test.gd"
## Version 2 profile (GDD D-57, AT-191 (a) to (s), AT-192, docs/ARCHITECTURE.md
## 18.5): format 2 with a high score list and a beaten list, each its own part.
## Each fault is tried alone, with every other field valid. The stop count is a
## parameter of the codec, so these tests use 30 whatever the catalog holds.
## Data goes through JSON text first, so numbers arrive as floats, as from a file.

const F := preload("res://tests/save/save_fixtures.gd")
const STOPS: int = 30
const QUICK_MSEC: int = 500

var _settings: Settings = Settings.new()
var _records: Records = Records.new()
var _list: HighScores = HighScores.new()
var _progress: ChallengeProgress = ChallengeProgress.new()


func before_each() -> void:
	_settings = Settings.new()
	_records = Records.new()
	_list = HighScores.new()
	_progress = ChallengeProgress.new()


func _row(score: String, tile: int, date: String) -> Dictionary:
	return {"score": score, "tile": tile, "date": date}


## A valid profile as parsed file data: sound off, Slate, Best Score 5,000, Best
## Tile 512, a list of 3 rows and stops 1, 2, 3 and 5 beaten.
func _good() -> Dictionary:
	return JSON.parse_string(F.to_text({
		"format": 2,
		"settings": {"sound_on": false, "skin": "slate"},
		"records": {"best_score": "5000", "best_tile": 9},
		"high_scores": [_row("5000", 9, "2026-12-05"), _row("3000", 7, "2026-11-20"), _row("1000", 0, "")],
		"challenges": [1, 2, 3, 5],
	}))


func _apply(data: Variant) -> PackedStringArray:
	return SaveCodec.data_to_profile(data, _settings, _records, _list, _progress, STOPS)


func _scores() -> Array:
	var scores: Array = []
	for row: HighScoreRow in _list.rows:
		scores.append(F.text(row.score))
	return scores


func _beaten() -> Array:
	var stops: Array = []
	for stop: int in _progress.beaten():
		stops.append(stop)
	return stops


func _assert_list_kept(label: String) -> void:
	assert_eq(_scores(), ["5000", "3000", "1000"], "%s: the list is kept" % label)


## The list as dropped: rebuilt from Best Score 5,000 (one seeded row).
func _assert_list_dropped(label: String) -> void:
	assert_eq(_scores(), ["5000"], "%s: one seeded row from Best Score" % label)
	if not _list.rows.is_empty():
		assert_true(_list.rows[0].is_seeded(), "%s: with no tile and no date" % label)


func _assert_others_kept(label: String) -> void:
	assert_false(_settings.sound_on, "%s: sound kept" % label)
	assert_eq(_settings.skin_id, &"slate", "%s: skin kept" % label)
	assert_eq(F.text(_records.best_score), "5000", "%s: Best Score kept" % label)
	assert_eq(_records.best_tile, 9, "%s: Best Tile kept" % label)


# Writing and round trips

func test_the_control_loads_with_no_problems() -> void:
	var problems: PackedStringArray = _apply(_good())
	assert_eq(problems.size(), 0, "no problems: %s" % ", ".join(problems))
	_assert_others_kept("control")
	_assert_list_kept("control")
	assert_eq(_beaten(), [1, 2, 3, 5], "beaten kept")
	assert_eq(_list.rows[0].tile, 9, "tile of row 1")
	assert_eq(_list.rows[0].date, "2026-12-05", "date of row 1")
	assert_true(_list.rows[2].is_seeded(), "row 3 is the seeded row")


func test_the_list_and_the_beaten_stops_round_trip() -> void:
	_apply(_good())
	var data: Dictionary = SaveCodec.profile_to_data(_settings, _records, _list, _progress, STOPS)
	assert_eq(data["format"], 2, "format 2")
	assert_eq(data.keys(), ["format", "settings", "records", "high_scores", "challenges"], "keys in order")
	assert_eq((data["high_scores"] as Array)[0], _row("5000", 9, "2026-12-05"), "row 1 as written")
	assert_eq(data["challenges"], [1, 2, 3, 5], "beaten as written, ascending")
	assert_eq(typeof((data["high_scores"] as Array)[0]["tile"]), TYPE_INT, "tile is an int")
	# Through a file and back into fresh objects, equal.
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	var problems: PackedStringArray = SaveCodec.data_to_profile(JSON.parse_string(F.to_text(data)), settings, records, list, progress, STOPS)
	assert_eq(problems.size(), 0, "no problems: %s" % ", ".join(problems))
	assert_true(_list.equals(list), "the list is equal")
	assert_eq(progress.beaten(), _progress.beaten(), "the beaten stops are equal")
	assert_eq(F.text(records.best_score), "5000", "records equal")


func test_null_list_and_progress_write_empty_ones() -> void:
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), Records.new(), null, null)
	assert_eq(data["high_scores"], [], "no rows")
	assert_eq(data["challenges"], [], "nothing beaten")


func test_a_live_row_and_a_row_without_a_real_date_are_not_written() -> void:
	var list: HighScores = HighScores.new()
	var live: HighScoreRow = HighScoreRow.new()
	live.score = BigNum.from_int(10)
	live.live = true
	list.rows.append(live)
	var odd: HighScoreRow = HighScoreRow.new()
	odd.score = BigNum.from_int(9)
	odd.tile = 3
	odd.date = String.chr(0x20AC) + "2026"
	list.rows.append(odd)
	var records: Records = Records.new()
	records.best_score = BigNum.from_int(100)
	records.best_tile = 5
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), records, list, ChallengeProgress.new())
	assert_eq((data["high_scores"] as Array).size(), 0, "the live row and the row with no real date are left out (SEC-07)")
	assert_true(F.to_text(data).to_utf8_buffer().size() == F.to_text(data).length(), "plain ASCII")


# AT-191 (a) to (l): the list

func _with_rows(rows: Array) -> Dictionary:
	var data: Dictionary = _good()
	data["high_scores"] = rows
	return data


func _assert_list_refused(data: Dictionary, label: String) -> void:
	before_each()
	var problems: PackedStringArray = _apply(data)
	assert_false(problems.is_empty(), "%s: reported" % label)
	_assert_list_dropped(label)
	_assert_others_kept(label)
	assert_eq(_beaten(), [1, 2, 3, 5], "%s: the beaten stops are kept" % label)


func _assert_list_accepted(rows: Array, label: String) -> void:
	before_each()
	var problems: PackedStringArray = _apply(_with_rows(rows))
	assert_eq(problems.size(), 0, "%s: no problems: %s" % [label, ", ".join(problems)])
	assert_eq(_list.rows.size(), rows.size(), "%s: all %d rows kept" % [label, rows.size()])
	_assert_others_kept(label)


func test_at_191_a_eleven_rows() -> void:
	var rows: Array = []
	for index: int in 11:
		rows.append(_row(str(5000 - index), 9, "2026-12-05"))
	_assert_list_refused(_with_rows(rows), "(a) 11 rows")


func test_at_191_b_rows_not_sorted() -> void:
	_assert_list_refused(_with_rows([_row("3000", 7, "2026-11-20"), _row("5000", 9, "2026-12-05")]), "(b) unsorted")


func test_at_191_c_a_row_score_above_best_score() -> void:
	_assert_list_refused(_with_rows([_row("5001", 9, "2026-12-05")]), "(c) 5,001")
	_assert_list_refused(_with_rows([_row("9".repeat(40), 9, "2026-12-05")]), "(c) a long score")


func test_at_191_d_a_row_score_of_zero() -> void:
	_assert_list_refused(_with_rows([_row("5000", 9, "2026-12-05"), _row("0", 7, "2026-11-20")]), "(d) score 0")


func test_at_191_e_a_row_tile_above_best_tile() -> void:
	_assert_list_refused(_with_rows([_row("5000", 10, "2026-12-05")]), "(e) tile 10 above 9")


func test_at_191_f_a_tile_and_no_date() -> void:
	_assert_list_refused(_with_rows([_row("5000", 9, "")]), "(f) tile and no date")


func test_at_191_g_a_date_and_no_tile() -> void:
	_assert_list_refused(_with_rows([_row("5000", 0, "2026-12-05")]), "(g) date and no tile")


func test_at_191_h_to_j_bad_dates() -> void:
	for date: String in ["2027-02-29", "1999-12-31", "2026-13-01", "2026-00-10", "2026-12-00", "2026-12-32", "2026-04-31", "2100-02-29", "10000-01-01", "2026-1-01", "2026-12-5", "2026/12/05", "26-12-05", "2026-12-05 ", " 2026-12-05", "2026-12-05T", "20261205", "abcd-ef-gh", "2026-12-0x", "+026-12-05", String.chr(0xFF12) + "026-12-05", "2026-12-05" + String.chr(0)]:
		_assert_list_refused(_with_rows([_row("5000", 9, date)]), "date %s" % date.json_escape())


func test_at_191_k_two_seeded_rows() -> void:
	_assert_list_refused(_with_rows([_row("5000", 0, ""), _row("3000", 0, "")]), "(k) two seeded rows")


func test_at_191_l_a_row_score_of_2_to_65600() -> void:
	var records: Dictionary = _good()
	var ceiling: String = BigNum.pow2(GameConfig.new().max_score_bits).to_decimal()
	(records["records"] as Dictionary)["best_score"] = ceiling
	(records["records"] as Dictionary)["best_tile"] = 65535
	records["high_scores"] = [_row(ceiling, 9, "2026-12-05")]
	var problems: PackedStringArray = _apply(records)
	assert_false(problems.is_empty(), "(l) reported")
	# Best Score is refused too (it is 2^65600), so the records keep their defaults
	# and the list, judged against them, is rebuilt empty.
	assert_eq(_list.rows.size(), 0, "(l) no row")
	before_each()
	# With Best Score one below the ceiling the row of 2^65600 is above it.
	(records["records"] as Dictionary)["best_score"] = F.pow2_plus(GameConfig.new().max_score_bits, -1).to_decimal()
	_apply(records)
	assert_eq(_list.rows.size(), 1, "(l) the list is rebuilt: one seeded row")
	assert_true(_list.rows[0].is_seeded(), "(l) seeded from Best Score")


func test_at_191_valid_list_controls() -> void:
	_assert_list_accepted([_row("5000", 9, "2028-02-29")], "leap day 2028-02-29")
	_assert_list_accepted([_row("5000", 9, "2000-01-01"), _row("4000", 8, "9999-12-31")], "years 2000 and 9999")
	_assert_list_accepted([_row("5000", 9, "2026-12-05"), _row("5000", 9, "2026-12-04")], "two rows with equal scores")
	_assert_list_accepted([], "a list of 0 rows")
	var ten: Array = []
	for index: int in 10:
		ten.append(_row(str(5000 - index), 9 - (index % 3), "2026-12-%02d" % (index + 1)))
	_assert_list_accepted(ten, "10 rows")
	_assert_list_accepted([_row("5000", 0, "")], "only a seeded row")
	_assert_list_accepted([_row("5000", 1, "2024-02-29"), _row("1", 0, "")], "a score of 1 and a seeded row last")
	_assert_list_accepted([_row("1000", 0, ""), _row("1000", 9, "2026-12-05")], "a seeded row first with an equal score below it")


func test_a_leap_year_rule_for_100_and_400() -> void:
	_assert_list_accepted([_row("5000", 9, "2000-02-29")], "2000 is a leap year")
	_assert_list_refused(_with_rows([_row("5000", 9, "2100-02-29")]), "2100 is not")


# The list: shape

func test_row_shapes_that_are_not_rows() -> void:
	var bad_rows: Array = [null, 5, 5.5, "5000", true, [], ["5000", 9, "2026-12-05"], {}, {"score": "5000"}, [_row("5000", 9, "2026-12-05")]]
	for bad: Variant in bad_rows:
		_assert_list_refused(_with_rows([bad]), "row %s" % str(bad))
	_assert_list_refused(_with_rows([_row("5000", 9, "2026-12-05"), null]), "a null second row")


func test_row_keys_are_exact() -> void:
	for key: String in ["score", "tile", "date"]:
		var missing: Dictionary = _row("5000", 9, "2026-12-05")
		missing.erase(key)
		_assert_list_refused(_with_rows([missing]), "row without %s" % key)
	var extra: Dictionary = _row("5000", 9, "2026-12-05")
	extra["live"] = false
	_assert_list_refused(_with_rows([extra]), "row with an extra key")
	var cased: Dictionary = {"Score": "5000", "tile": 9, "date": "2026-12-05"}
	_assert_list_refused(_with_rows([cased]), "a key in the wrong case")
	var numbered: Dictionary = {"score": "5000", "tile": 9, "date": "2026-12-05", 1: 2}
	_assert_list_refused(_with_rows([numbered]), "a row with a non text key")


func test_row_wrong_types() -> void:
	var wrong: Dictionary = {
		"score": [5000, 5000.0, true, null, [], {}, ["5000"], "", "-5", "05000", " 5000", "5e3", "5000.0", "+5000", "0x10"],
		"tile": ["9", true, null, [], {}, 9.5, -1, 1e20, "", INF, NAN, [9]],
		"date": [20261205, 2026.1205, true, null, [], {}, ["2026-12-05"]],
	}
	for key: String in wrong:
		for value: Variant in wrong[key]:
			var row: Dictionary = _row("5000", 9, "2026-12-05")
			row[key] = value
			_assert_list_refused(_with_rows([row]), "row %s = %s (%s)" % [key, str(value), type_string(typeof(value))])


func test_the_list_itself_must_be_a_list() -> void:
	for value: Variant in [null, 5, "5000", true, {}, {"0": {}}, 1.5]:
		var data: Dictionary = _good()
		data["high_scores"] = value
		_assert_list_refused(data, "high_scores = %s" % str(value))


func test_nested_junk_in_a_row() -> void:
	var junk: Array = []
	for index: int in 10:
		junk = [junk]
	for key: String in ["score", "tile", "date"]:
		var row: Dictionary = _row("5000", 9, "2026-12-05")
		row[key] = junk
		_assert_list_refused(_with_rows([row]), "junk in %s" % key)


func test_ten_thousand_rows_are_dropped_fast() -> void:
	var rows: Array = []
	for index: int in 10000:
		rows.append(_row(str(5000 - index % 5000), 9, "2026-12-05"))
	var data: Dictionary = _with_rows(rows)
	var start: int = Time.get_ticks_msec()
	_assert_list_refused(data, "10,000 rows")
	assert_true(Time.get_ticks_msec() - start < QUICK_MSEC, "judged quickly")


func test_a_huge_score_in_a_row_is_dropped_fast() -> void:
	var start: int = Time.get_ticks_msec()
	_assert_list_refused(_with_rows([_row("9".repeat(200000), 9, "2026-12-05")]), "a 200,000 digit row score")
	assert_true(Time.get_ticks_msec() - start < QUICK_MSEC, "judged quickly")


func test_a_row_score_equal_to_best_score_is_allowed_and_above_is_not() -> void:
	_assert_list_accepted([_row("5000", 9, "2026-12-05")], "equal to Best Score")
	_assert_list_refused(_with_rows([_row("5001", 9, "2026-12-05")]), "one above")


func test_the_row_limit_follows_the_config() -> void:
	# The reader knows GameConfig's 10 rows; a list of 10 loads, 11 does not (see AT-191 (a)).
	assert_eq(GameConfig.new().high_score_rows, 10, "the limit is 10")


func test_the_list_is_judged_against_the_records_in_the_same_file() -> void:
	var data: Dictionary = _good()
	(data["records"] as Dictionary)["best_score"] = "9000"
	(data["records"] as Dictionary)["best_tile"] = 12
	data["high_scores"] = [_row("9000", 12, "2026-12-05")]
	assert_eq(_apply(data).size(), 0, "valid against Best Score 9,000 and tile 12")
	before_each()
	(data["records"] as Dictionary)["best_score"] = "4000"
	assert_false(_apply(data).is_empty(), "a row above this file's Best Score drops the list")
	assert_eq(_scores(), ["4000"], "seeded from this file's Best Score")


func test_a_bad_record_field_does_not_crash_the_list_check() -> void:
	# best_score is unreadable, so the records keep what the object held (0). The list is
	# judged against that and rebuilt from it: empty.
	var data: Dictionary = _good()
	(data["records"] as Dictionary)["best_score"] = 5000
	var problems: PackedStringArray = _apply(data)
	assert_false(problems.is_empty(), "reported")
	assert_eq(F.text(_records.best_score), "0", "the default stays")
	assert_eq(_list.rows.size(), 0, "an empty list")
	assert_eq(_beaten(), [1, 2, 3, 5], "the beaten stops are kept")
	# An object that already held a Best Score judges the list against that one.
	before_each()
	_records.best_score = BigNum.from_int(5000)
	_records.best_tile = 9
	_apply(data)
	_assert_list_kept("records held by the object")


# AT-191 (m) to (s): the beaten list

func _with_beaten(stops: Variant) -> Dictionary:
	var data: Dictionary = _good()
	data["challenges"] = stops
	return data


func _assert_beaten_refused(stops: Variant, label: String) -> void:
	before_each()
	var problems: PackedStringArray = _apply(_with_beaten(stops))
	assert_false(problems.is_empty(), "%s: reported" % label)
	assert_eq(_beaten(), [], "%s: nothing is beaten" % label)
	assert_eq(_scores(), ["5000", "3000", "1000"], "%s: the list is kept" % label)
	_assert_others_kept(label)


func _assert_beaten_accepted(stops: Array, label: String) -> void:
	before_each()
	var problems: PackedStringArray = _apply(_with_beaten(stops))
	assert_eq(problems.size(), 0, "%s: no problems: %s" % [label, ", ".join(problems)])
	var expected: Array = stops.duplicate()
	expected.sort()
	assert_eq(_beaten(), expected, "%s: kept" % label)
	_assert_others_kept(label)


func test_at_191_m_the_number_0() -> void:
	_assert_beaten_refused([0], "(m) 0")
	_assert_beaten_refused([1, 0], "(m) 1 and 0")


func test_at_191_n_the_number_31() -> void:
	_assert_beaten_refused([31], "(n) 31")
	_assert_beaten_refused([1, 2, 3, 31], "(n) 1, 2, 3 and 31")


func test_at_191_o_a_repeat() -> void:
	_assert_beaten_refused([3, 3], "(o) 3 and 3")
	_assert_beaten_refused([1, 2, 3, 2], "(o) 2 twice")


func test_at_191_p_one_and_a_half() -> void:
	_assert_beaten_refused([1.5], "(p) 1.5")
	_assert_beaten_refused([1, 2.0000001], "(p) 2.0000001")


func test_at_191_q_the_text_3() -> void:
	_assert_beaten_refused(["3"], "(q) the text 3")


func test_at_191_r_the_set_5() -> void:
	_assert_beaten_refused([5], "(r) {5}")


func test_at_191_s_the_set_8() -> void:
	_assert_beaten_refused([8], "(s) {8}")


func test_at_191_valid_beaten_controls() -> void:
	_assert_beaten_accepted([], "{}")
	_assert_beaten_accepted([4], "{4}")
	_assert_beaten_accepted([1, 2, 3, 5, 6, 7], "{1, 2, 3, 5, 6, 7}")
	_assert_beaten_accepted([2, 3], "{2, 3}")
	var all: Array = []
	for stop: int in range(1, 31):
		all.append(stop)
	_assert_beaten_accepted(all, "1 to 30")
	_assert_beaten_accepted([3, 1, 2], "unsorted input is kept, ascending")


func test_the_open_rule_edges() -> void:
	# At most 3 unbeaten stops before a beaten one.
	_assert_beaten_accepted([4], "stop 4: 3 unbeaten before")
	_assert_beaten_refused([5], "stop 5: 4 unbeaten before")
	_assert_beaten_accepted([4, 5], "stop 5 with 4 beaten: 3 unbeaten before")
	_assert_beaten_refused([4, 9], "stop 9: 7 unbeaten before")
	_assert_beaten_accepted([1, 2, 3, 7], "stop 7 with 1, 2 and 3 beaten: 3 unbeaten before")
	_assert_beaten_refused([1, 2, 3, 8], "stop 8 with 1, 2 and 3 beaten: 4 unbeaten before")


func test_beaten_wrong_types() -> void:
	var junk: Array = []
	for index: int in 10:
		junk = [junk]
	for value: Variant in [null, 3, 3.0, "3", "[3]", true, {}, {"1": 1}, [null], [true], [false], [[1]], [{}], [""], [-1], [1e20], [1e308], [INF], [NAN], [-0.5], [0.5], ["1", 2], [1, null], junk, [junk]]:
		_assert_beaten_refused(value, "challenges = %s" % str(value))


func test_beaten_list_longer_than_the_stops_is_dropped_fast() -> void:
	var stops: Array = []
	for index: int in 10000:
		stops.append(1 + index % 30)
	var start: int = Time.get_ticks_msec()
	_assert_beaten_refused(stops, "10,000 entries")
	assert_true(Time.get_ticks_msec() - start < QUICK_MSEC, "judged quickly")
	var thirty_one: Array = []
	for stop: int in range(1, 32):
		thirty_one.append(stop)
	_assert_beaten_refused(thirty_one, "31 entries")


func test_duplicate_stops_of_every_kind() -> void:
	_assert_beaten_refused([1, 1], "1, 1")
	_assert_beaten_refused([2, 1, 2], "2, 1, 2")
	_assert_beaten_refused([1, 1.0], "1 and 1.0")


# One bad part never costs the others

func test_a_bad_list_keeps_the_settings_the_records_and_the_beaten_stops() -> void:
	var data: Dictionary = _good()
	data["high_scores"] = "junk"
	_apply(data)
	_assert_list_dropped("bad list")
	_assert_others_kept("bad list")
	assert_eq(_beaten(), [1, 2, 3, 5], "bad list: beaten kept")


func test_bad_beaten_keeps_the_settings_the_records_and_the_list() -> void:
	var data: Dictionary = _good()
	data["challenges"] = [99]
	_apply(data)
	assert_eq(_beaten(), [], "nothing beaten")
	_assert_list_kept("bad beaten")
	_assert_others_kept("bad beaten")


func test_bad_settings_keep_the_list_and_the_beaten_stops() -> void:
	var data: Dictionary = _good()
	data["settings"] = {"sound_on": "yes", "skin": "Slate!"}
	var problems: PackedStringArray = _apply(data)
	assert_eq(problems.size(), 2, "two problems")
	assert_eq(F.text(_records.best_score), "5000", "records kept")
	_assert_list_kept("bad settings")
	assert_eq(_beaten(), [1, 2, 3, 5], "beaten kept")
	var no_settings: Dictionary = _good()
	no_settings.erase("settings")
	before_each()
	_apply(no_settings)
	_assert_list_kept("no settings")
	assert_eq(_beaten(), [1, 2, 3, 5], "no settings: beaten kept")


func test_both_lists_bad_and_everything_else_kept() -> void:
	var data: Dictionary = _good()
	data["high_scores"] = [{}]
	data["challenges"] = [0]
	var problems: PackedStringArray = _apply(data)
	assert_eq(problems.size(), 2, "two problems")
	_assert_list_dropped("both bad")
	assert_eq(_beaten(), [], "both bad: nothing beaten")
	_assert_others_kept("both bad")


func test_a_failed_list_replaces_what_the_object_held() -> void:
	var held: HighScoreRow = HighScoreRow.new()
	held.score = BigNum.from_int(77)
	_list.rows.append(held)
	_progress.mark_beaten(9)
	var data: Dictionary = _good()
	data["high_scores"] = [{}]
	data["challenges"] = [0]
	_apply(data)
	_assert_list_dropped("held list")
	assert_eq(_beaten(), [], "held beaten stops are cleared")


func test_a_good_list_replaces_what_the_object_held() -> void:
	var held: HighScoreRow = HighScoreRow.new()
	held.score = BigNum.from_int(77)
	_list.rows.append(held)
	_progress.mark_beaten(9)
	_apply(_good())
	_assert_list_kept("held list")
	assert_eq(_beaten(), [1, 2, 3, 5], "held beaten stops are replaced")


# Format 1 profiles

func _format_1() -> Dictionary:
	return JSON.parse_string(F.to_text({
		"format": 1,
		"settings": {"sound_on": false, "skin": "slate"},
		"records": {"best_score": "5000", "best_tile": 9},
	}))


func test_a_format_1_profile_loads_with_a_seeded_list_and_nothing_beaten() -> void:
	var problems: PackedStringArray = _apply(_format_1())
	assert_eq(problems.size(), 0, "no problems: %s" % ", ".join(problems))
	_assert_others_kept("format 1")
	_assert_list_dropped("format 1")
	assert_eq(F.text(_list.rows[0].score), "5000", "the row holds Best Score")
	assert_eq(_list.rows[0].tile, 0, "no tile")
	assert_eq(_list.rows[0].date, "", "no date")
	assert_eq(_beaten(), [], "nothing beaten")


func test_a_format_1_profile_with_best_score_0_has_an_empty_list() -> void:
	var data: Dictionary = _format_1()
	(data["records"] as Dictionary)["best_score"] = "0"
	(data["records"] as Dictionary)["best_tile"] = 0
	assert_eq(_apply(data).size(), 0, "no problems")
	assert_eq(_list.rows.size(), 0, "an empty list")


func test_a_format_1_profile_with_the_new_keys_reports_them_and_does_not_read_them() -> void:
	var data: Dictionary = _format_1()
	data["high_scores"] = [_row("3000", 7, "2026-11-20")]
	data["challenges"] = [1]
	var problems: PackedStringArray = _apply(data)
	assert_false(problems.is_empty(), "reported as unknown keys")
	assert_eq(_scores(), ["5000"], "the list is seeded, not read")
	assert_eq(_beaten(), [], "nothing beaten, not read")
	_assert_others_kept("format 1 with new keys")


func test_a_format_2_profile_missing_a_part_reports_it() -> void:
	var no_list: Dictionary = _good()
	no_list.erase("high_scores")
	assert_false(_apply(no_list).is_empty(), "a missing list is reported")
	_assert_list_dropped("no list")
	assert_eq(_beaten(), [1, 2, 3, 5], "no list: beaten kept")
	before_each()
	var no_beaten: Dictionary = _good()
	no_beaten.erase("challenges")
	assert_false(_apply(no_beaten).is_empty(), "a missing beaten list is reported")
	assert_eq(_beaten(), [], "nothing beaten")
	_assert_list_kept("no beaten list")


func test_extra_keys_in_a_format_2_profile_are_reported_and_not_read() -> void:
	var data: Dictionary = _good()
	data["stars"] = 5
	var problems: PackedStringArray = _apply(data)
	assert_false(problems.is_empty(), "reported")
	_assert_list_kept("extra key")
	assert_eq(_beaten(), [1, 2, 3, 5], "extra key: beaten kept")


func test_a_whole_profile_that_is_refused_changes_neither_list() -> void:
	var held: HighScoreRow = HighScoreRow.new()
	held.score = BigNum.from_int(77)
	_list.rows.append(held)
	_progress.mark_beaten(2)
	for value: Variant in [null, [], "profile", 3, {}, {"format": 3}, {"format": "2"}, {"format": 1.5}]:
		var problems: PackedStringArray = _apply(value)
		assert_false(problems.is_empty(), "%s reported" % str(value))
		assert_eq(_scores(), ["77"], "%s: the list is untouched" % str(value))
		assert_eq(_beaten(), [2], "%s: the beaten stops are untouched" % str(value))


# The stop count

func test_the_default_stop_count_is_the_catalog() -> void:
	var count: int = ChallengeCatalog.count()
	var data: Dictionary = _good()
	data["challenges"] = [1]
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	SaveCodec.data_to_profile(data, settings, records, list, progress)
	assert_eq(progress.beaten().size(), 1 if count >= 1 else 0, "stop 1 is kept only when the catalog has a stop 1 (%d stops)" % count)
	var over: Dictionary = _good()
	over["challenges"] = [count + 1]
	SaveCodec.data_to_profile(over, settings, records, list, progress)
	assert_eq(progress.beaten().size(), 0, "the stop after the last is refused")


func test_an_explicit_stop_count_decides() -> void:
	var data: Dictionary = _good()
	data["challenges"] = [1, 2, 3, 5]
	var progress: ChallengeProgress = ChallengeProgress.new()
	SaveCodec.data_to_profile(data, Settings.new(), Records.new(), HighScores.new(), progress, 5)
	assert_eq(progress.beaten().size(), 4, "5 stops: stop 5 loads")
	SaveCodec.data_to_profile(data, Settings.new(), Records.new(), HighScores.new(), progress, 4)
	assert_eq(progress.beaten().size(), 0, "4 stops: stop 5 is refused")
	SaveCodec.data_to_profile(_with_beaten([]), Settings.new(), Records.new(), HighScores.new(), progress, 0)
	assert_eq(progress.beaten().size(), 0, "0 stops: an empty list is fine")

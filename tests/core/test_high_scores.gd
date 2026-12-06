extends "res://tests/base_test.gd"
## The high score list (GDD D-51, 11.9, 15.1; docs/ARCHITECTURE.md section
## 18.1, TH27): entering, order and ties, the seeded row, the live row and
## the save check. AT-185, AT-186 (the peak half is in test_v2_state.gd),
## AT-188, AT-189, the core half of AT-191 (a to l) and the worked examples
## HS1 to HS12.

const F := preload("res://tests/core/core_fixtures.gd")
const DATE: String = "2026-12-05"
const LATER: String = "2026-12-06"

var config: GameConfig


func before_each() -> void:
	config = GameConfig.new()


func _row(score: int, tile: int, date: String) -> HighScoreRow:
	var row: HighScoreRow = HighScoreRow.new()
	row.score = F.big(score)
	row.tile = tile
	row.date = date
	return row


## The list of the GDD examples: 90,000 down to 5,000, each with the tile 2048 (exponent 11).
func _full_list() -> HighScores:
	var list: HighScores = HighScores.new()
	for score: int in [90000, 80000, 70000, 60000, 50000, 40000, 30000, 20000, 10000, 5000]:
		list.rows.append(_row(score, 11, DATE))
	return list


func _scores(list: HighScores) -> PackedInt64Array:
	var scores: PackedInt64Array = PackedInt64Array()
	for row: HighScoreRow in list.rows:
		scores.append(row.score.to_int())
	return scores


func _shown_scores(rows: Array[HighScoreRow]) -> PackedInt64Array:
	var scores: PackedInt64Array = PackedInt64Array()
	for row: HighScoreRow in rows:
		scores.append(row.score.to_int())
	return scores


# AT-185

func test_at_185_peak_5000_does_not_enter_hs2() -> void:
	var list: HighScores = _full_list()
	var before: HighScores = list.copy()
	assert_eq(list.submit(F.big(5000), 11, DATE, config), 0, "place 0")
	assert_true(list.equals(before), "the list is unchanged")


func test_at_185_peak_5001_enters_at_10_hs3() -> void:
	var list: HighScores = _full_list()
	assert_eq(list.submit(F.big(5001), 11, DATE, config), 10, "place 10")
	assert_eq(list.rows.size(), 10, "10 rows")
	assert_eq(list.rows[9].score.to_int(), 5001, "the 5,001 row")
	assert_eq(list.rows[8].score.to_int(), 10000, "10,000 above it")


func test_at_185_peak_25000_enters_at_8_hs4() -> void:
	var list: HighScores = _full_list()
	assert_eq(list.submit(F.big(25000), 12, LATER, config), 8, "place 8")
	assert_eq(_scores(list), PackedInt64Array([90000, 80000, 70000, 60000, 50000, 40000, 30000, 25000, 20000, 10000]), "after 30,000 and before 20,000, the 5,000 row gone")
	assert_eq(list.rows[7].tile, 12, "the run's highest tile")
	assert_eq(list.rows[7].date, LATER, "and the date given")


func test_at_185_a_tie_goes_below_the_older_row_hs6() -> void:
	var list: HighScores = _full_list()
	assert_eq(list.submit(F.big(20000), 13, LATER, config), 9, "place 9")
	assert_eq(_scores(list), PackedInt64Array([90000, 80000, 70000, 60000, 50000, 40000, 30000, 20000, 20000, 10000]), "the 10,000 row is 10th, the 5,000 row gone")
	assert_eq(list.rows[7].date, DATE, "the older 20,000 row stays higher")
	assert_eq(list.rows[8].date, LATER, "the new one is below it")
	assert_eq(list.rows[8].tile, 13, "with its own tile")


func test_at_185_peak_zero_and_one() -> void:
	var list: HighScores = _full_list()
	assert_eq(list.submit(BigNum.zero(), 3, DATE, config), 0, "peak 0 never enters")
	assert_eq(list.rows.size(), 10, "unchanged")
	var empty: HighScores = HighScores.new()
	assert_eq(empty.submit(BigNum.zero(), 3, DATE, config), 0, "peak 0 on an empty list (HS11)")
	assert_true(empty.rows.is_empty(), "no row")
	assert_eq(empty.submit(F.big(1), 1, DATE, config), 1, "peak 1 enters a list with room")
	var few: HighScores = HighScores.new()
	few.rows.append(_row(500, 3, DATE))
	assert_eq(few.submit(F.big(1), 1, DATE, config), 2, "and goes last")


func test_at_185_peak_95000_enters_at_1() -> void:
	var list: HighScores = _full_list()
	assert_eq(list.submit(F.big(95000), 12, DATE, config), 1, "place 1")
	assert_eq(list.rows.size(), 10, "still 10")
	assert_eq(list.rows[0].score.to_int(), 95000, "on top")
	assert_eq(list.rows[9].score.to_int(), 10000, "the 5,000 row dropped off for good")


func test_hs1_the_first_run_ever() -> void:
	var list: HighScores = HighScores.new()
	assert_eq(list.submit(F.big(5000), 9, DATE, config), 1, "place 1")
	assert_eq(list.rows.size(), 1, "one row")
	assert_eq(list.rows[0].score.to_int(), 5000, "5,000")


func test_hs5_the_entry_is_the_peak_not_what_was_left() -> void:
	# The caller passes the run's peak score (12,000) and its highest tile (1024, exponent 10).
	var list: HighScores = HighScores.new()
	var state: RunState = RunState.create(F.board_d(), F.big(3000), PackedInt64Array(), null, 10, 5, 0, null, 0, 0, F.big(12000))
	assert_eq(list.submit(state.peak_score, state.run_highest, DATE, config), 1, "enters")
	assert_eq(list.rows[0].score.to_int(), 12000, "12,000")
	assert_eq(list.rows[0].tile, 10, "tile 1024")


func test_a_list_with_room_takes_a_run_below_every_row() -> void:
	var list: HighScores = HighScores.new()
	for score: int in [900, 800, 700]:
		list.rows.append(_row(score, 5, DATE))
	assert_eq(list.submit(F.big(100), 2, DATE, config), 4, "place 4 of 4")
	assert_eq(list.rows.size(), 4, "4 rows")


func test_the_row_limit_is_a_tunable() -> void:
	var small: GameConfig = GameConfig.new()
	small.high_score_rows = 3
	var list: HighScores = HighScores.new()
	for score: int in [10, 20, 30, 40]:
		list.submit(F.big(score), 1, DATE, small)
	assert_eq(_scores(list), PackedInt64Array([40, 30, 20]), "only the 3 best")
	assert_eq(list.submit(F.big(20), 1, DATE, small), 0, "an equal 3rd score does not enter")
	assert_eq(list.submit(F.big(25), 1, DATE, small), 3, "a higher one does")


# The seeded row, AT-188

const BART_SCORE: String = "9221253119629040934"


func _bart_profile() -> HighScores:
	var list: HighScores = HighScores.new()
	list.seed_from(BigNum.parse(BART_SCORE, 40))
	return list


func test_seed_from() -> void:
	var list: HighScores = HighScores.new()
	list.rows.append(_row(5, 1, DATE))
	list.seed_from(BigNum.zero())
	assert_true(list.rows.is_empty(), "Best Score 0 gives an empty list")
	list.seed_from(F.big(300))
	assert_eq(list.rows.size(), 1, "one row")
	assert_eq(list.rows[0].score.to_int(), 300, "holding Best Score")
	assert_eq(list.rows[0].tile, 0, "no tile")
	assert_eq(list.rows[0].date, "", "no date")
	assert_true(list.rows[0].is_seeded(), "a seeded row")
	assert_false(list.rows[0].live, "not live")


func test_hs7_the_seeded_row_and_the_live_row() -> void:
	var list: HighScores = _bart_profile()
	assert_eq(list.rows.size(), 1, "one seeded row")
	assert_eq(list.rows[0].score.to_decimal(), BART_SCORE, "Best Score")
	var run: RunState = RunState.create(F.bart_board(), BigNum.parse(BART_SCORE, 40), PackedInt64Array(), null, 56)
	var shown: Array[HighScoreRow] = list.shown_rows(run, config)
	assert_eq(shown.size(), 2, "the saved run shows as a second row")
	assert_false(shown[0].live, "the seeded row first (equal scores, the older row first)")
	assert_true(shown[1].live, "then Now playing")
	assert_eq(shown[1].score.to_decimal(), BART_SCORE, "with the same peak")
	assert_eq(shown[1].tile, 56, "and the run highest tile")
	assert_eq(shown[1].date, "", "no date")


func test_hs8_an_equal_peak_replaces_the_seeded_row() -> void:
	var list: HighScores = _bart_profile()
	assert_eq(list.submit(BigNum.parse(BART_SCORE, 40), 56, DATE, config), 1, "place 1")
	assert_eq(list.rows.size(), 1, "one row, not two")
	assert_eq(list.rows[0].tile, 56, "now with the run's highest tile")
	assert_eq(list.rows[0].date, DATE, "and the end date")
	assert_false(list.rows[0].is_seeded(), "no longer the seeded row")


func test_hs9_a_higher_peak_enters_above_the_seeded_row() -> void:
	var list: HighScores = _bart_profile()
	var ten_pow_19: BigNum = BigNum.parse("10000000000000000000", 40)
	assert_eq(list.submit(ten_pow_19, 60, DATE, config), 1, "place 1")
	assert_eq(list.rows.size(), 2, "two rows")
	assert_eq(list.rows[1].score.to_decimal(), BART_SCORE, "the seeded row below")
	assert_true(list.rows[1].is_seeded(), "still seeded")


func test_at_188_a_lower_peak_enters_below_the_seeded_row() -> void:
	var list: HighScores = _bart_profile()
	assert_eq(list.submit(F.big(5000000), 20, DATE, config), 2, "place 2")
	assert_eq(list.rows.size(), 2, "two rows")
	assert_eq(list.rows[0].score.to_decimal(), BART_SCORE, "the seeded row on top")


func test_the_equal_replace_works_on_a_full_list() -> void:
	var list: HighScores = HighScores.new()
	for score: int in [90, 80, 70, 60, 50, 40, 30, 20, 10]:
		list.rows.append(_row(score, 3, DATE))
	list.rows.append(_row(5, 0, ""))
	assert_eq(list.submit(F.big(5), 4, LATER, config), 10, "replaces the seeded 5 at place 10")
	assert_eq(list.rows.size(), 10, "10 rows")
	assert_eq(list.rows[9].tile, 4, "with the run's tile")


# The live row, AT-189

func _live(peak: int, tile: int = 9) -> RunState:
	return RunState.create(F.board_d(), F.big(peak), PackedInt64Array(), null, tile, 5, 0, null, 0, 0, F.big(peak))


func test_hs10_and_at_189_the_live_row_takes_its_rank() -> void:
	var list: HighScores = _full_list()
	var shown: Array[HighScoreRow] = list.shown_rows(_live(25000), config)
	assert_eq(_shown_scores(shown), PackedInt64Array([90000, 80000, 70000, 60000, 50000, 40000, 30000, 25000, 20000, 10000]), "the live row at place 8, the 5,000 row not shown")
	assert_true(shown[7].live, "marked live")
	assert_eq(list.rows.size(), 10, "nothing was stored")
	assert_eq(list.rows[9].score.to_int(), 5000, "the stored 5,000 row is still there")
	var after: Array[HighScoreRow] = list.shown_rows(_live(65000), config)
	assert_true(after[3].live, "live at place 4")
	assert_eq(after[3].score.to_int(), 65000, "65,000")
	assert_eq(after[4].score.to_int(), 60000, "60,000 at place 5")
	assert_eq(after.size(), 10, "still 10")


func test_the_live_row_below_the_tenth_place_is_not_shown() -> void:
	var list: HighScores = _full_list()
	for peak: int in [3000, 5000, 1]:
		var shown: Array[HighScoreRow] = list.shown_rows(_live(peak), config)
		assert_eq(shown.size(), 10, "10 rows for a peak of %d" % peak)
		for row: HighScoreRow in shown:
			assert_false(row.live, "no live row for a peak of %d (a tie ranks below the 5,000 row)" % peak)


func test_a_live_row_equal_to_a_stored_row_ranks_below_it() -> void:
	var list: HighScores = HighScores.new()
	list.rows.append(_row(500, 4, DATE))
	list.rows.append(_row(300, 4, DATE))
	var shown: Array[HighScoreRow] = list.shown_rows(_live(500), config)
	assert_false(shown[0].live, "the stored 500 first")
	assert_true(shown[1].live, "then the live 500")
	assert_eq(shown.size(), 3, "three rows")


func test_hs12_the_live_row_on_top_agrees_with_best_score() -> void:
	var list: HighScores = HighScores.new()
	list.rows.append(_row(50000, 5, DATE))
	var records: Records = F.records(50000, 1)
	var run: RunState = RunState.create(F.board_d(), F.big(60000), PackedInt64Array(), null, 6, 5, 0, null, 0, 0, F.big(60000))
	records.update_from(run)
	var shown: Array[HighScoreRow] = list.shown_rows(run, config)
	assert_true(shown[0].live, "60,000 Now playing on top")
	assert_true(shown[0].score.equals(records.best_score), "equal to Best Score")


func test_the_live_row_uses_the_higher_of_peak_and_score() -> void:
	var list: HighScores = HighScores.new()
	var run: RunState = RunState.new()
	run.cells = F.board_d()
	run.score = F.big(700)
	run.peak_score = BigNum.zero()
	run.run_highest = 4
	var shown: Array[HighScoreRow] = list.shown_rows(run, config)
	assert_eq(shown.size(), 1, "a row")
	assert_eq(shown[0].score.to_int(), 700, "the score counts when the peak is below it")


func test_no_live_row_for_a_run_with_a_peak_of_zero() -> void:
	var list: HighScores = HighScores.new()
	var fresh: RunState = RunState.create(F.board_d(), BigNum.zero())
	assert_true(list.shown_rows(fresh, config).is_empty(), "a new run shows no row")
	assert_true(_full_list().shown_rows(null, config).size() == 10, "no live state: the stored rows")


func test_shown_rows_are_copies() -> void:
	var list: HighScores = _full_list()
	var shown: Array[HighScoreRow] = list.shown_rows(null, config)
	shown[0].tile = 99
	shown.remove_at(1)
	assert_eq(list.rows[0].tile, 11, "the stored row is unchanged")
	assert_eq(list.rows.size(), 10, "and the stored list")


func test_copy_and_equals() -> void:
	var list: HighScores = _full_list()
	var copy: HighScores = list.copy()
	assert_true(copy.equals(list), "equal")
	copy.rows[3].date = "2027-01-01"
	assert_false(copy.equals(list), "a changed row differs")
	assert_eq(list.rows[3].date, DATE, "and the original is untouched")
	copy = list.copy()
	copy.rows.pop_back()
	assert_false(copy.equals(list), "a shorter list differs")
	assert_false(list.equals(null), "null")
	var other: HighScores = list.copy()
	other.rows[0].score = F.big(1)
	assert_false(other.equals(list), "scores count")
	other = list.copy()
	other.rows[0].tile = 1
	assert_false(other.equals(list), "tiles count")


# is_real_date

func test_is_real_date() -> void:
	for good: String in ["2026-12-05", "2028-02-29", "2000-01-01", "9999-12-31", "2000-02-29", "2400-02-29", "2024-04-30"]:
		assert_true(HighScores.is_real_date(good), "%s is real" % good)
	for bad: String in ["2027-02-29", "1999-12-31", "2026-13-01", "2026-00-10", "2026-01-00", "2026-04-31", "2100-02-29", "10000-01-01",
			"2026-1-01", "2026/12/05", "20261205", "", "2026-12-5", "2026-12-05 ", " 2026-12-05", "abcd-ef-gh", "2026-12-0x", "２０２６-12-05", "-026-12-05", "2026-+2-05"]:
		assert_false(HighScores.is_real_date(bad), "'%s' is not" % bad)


# AT-191 (a) to (l), the list check

func _records_5000() -> Records:
	return F.records(5000, 512)   # Best Score 5,000, Best Tile 512 (exponent 9)


func _check(rows: Array[HighScoreRow]) -> bool:
	return HighScores.is_valid(rows, _records_5000(), config)


func _valid_rows() -> Array[HighScoreRow]:
	var rows: Array[HighScoreRow] = [_row(5000, 9, DATE), _row(3000, 4, "2026-11-30"), _row(1000, 0, "")]
	return rows


func test_at_191_the_control_and_the_valid_controls() -> void:
	assert_true(_check(_valid_rows()), "the control loads")
	var empty: Array[HighScoreRow] = []
	assert_true(_check(empty), "a list of 0 rows")
	var leap: Array[HighScoreRow] = [_row(100, 3, "2028-02-29")]
	assert_true(_check(leap), "the date 2028-02-29")
	var equal: Array[HighScoreRow] = [_row(100, 3, DATE), _row(100, 3, DATE)]
	assert_true(_check(equal), "two rows with equal scores")
	var ten: Array[HighScoreRow] = []
	for index: int in 10:
		ten.append(_row(1000 - index, 3, DATE))
	assert_true(_check(ten), "10 rows")


func test_at_191_each_list_fault_drops_the_list() -> void:
	var eleven: Array[HighScoreRow] = []
	for index: int in 11:
		eleven.append(_row(1000 - index, 3, DATE))
	assert_false(_check(eleven), "(a) 11 rows")
	var unsorted: Array[HighScoreRow] = [_row(100, 3, DATE), _row(200, 3, DATE)]
	assert_false(_check(unsorted), "(b) rows not sorted")
	var above: Array[HighScoreRow] = [_row(5001, 3, DATE)]
	assert_false(_check(above), "(c) a score above Best Score")
	var zero: Array[HighScoreRow] = [_row(0, 3, DATE)]
	assert_false(_check(zero), "(d) a score of 0")
	var tile: Array[HighScoreRow] = [_row(100, 10, DATE)]
	assert_false(_check(tile), "(e) a tile above Best Tile")
	var no_date: Array[HighScoreRow] = [_row(100, 3, "")]
	assert_false(_check(no_date), "(f) a tile and no date")
	var no_tile: Array[HighScoreRow] = [_row(100, 0, DATE)]
	assert_false(_check(no_tile), "(g) a date and no tile")
	for bad_date: String in ["2027-02-29", "1999-12-31", "2026-13-01"]:
		var bad: Array[HighScoreRow] = [_row(100, 3, bad_date)]
		assert_false(_check(bad), "(h to j) the date %s" % bad_date)
	var two_seeded: Array[HighScoreRow] = [_row(200, 0, ""), _row(100, 0, "")]
	assert_false(_check(two_seeded), "(k) two rows with neither tile nor date")
	var negative_tile: Array[HighScoreRow] = [_row(100, -1, DATE)]
	assert_false(_check(negative_tile), "a negative tile")
	var live: HighScoreRow = _row(100, 3, DATE)
	live.live = true
	var live_rows: Array[HighScoreRow] = [live]
	assert_false(_check(live_rows), "a live row is never stored")
	var null_row: Array[HighScoreRow] = [null]
	assert_false(_check(null_row), "a null row")
	assert_false(HighScores.is_valid(_valid_rows(), null, config), "no records")


func test_at_191_l_a_score_of_2_65600_and_the_ceiling() -> void:
	var huge: Array[HighScoreRow] = [_row(100, 3, DATE)]
	huge[0].score = BigNum.pow2(65600)
	var rich: Records = Records.new()
	rich.best_score = BigNum.pow2(65601)
	rich.best_tile = 9
	assert_false(HighScores.is_valid(huge, rich, config), "(l) 2^65600 is refused even when Best Score is higher")
	huge[0].score = BigNum.pow2(65600).sub(F.big(1))
	assert_true(HighScores.is_valid(huge, rich, config), "2^65600 minus 1 is fine")
	var tile_high: Array[HighScoreRow] = [_row(100, 65536, DATE)]
	var rich_tiles: Records = _records_5000()
	rich_tiles.best_tile = 70000
	assert_false(HighScores.is_valid(tile_high, rich_tiles, config), "a tile above 65535 is refused")


func test_the_list_check_with_bart_s_seeded_row() -> void:
	var rows: Array[HighScoreRow] = _bart_profile().rows
	var records: Records = Records.new()
	records.best_score = BigNum.parse(BART_SCORE, 40)
	records.best_tile = 56
	assert_true(HighScores.is_valid(rows, records, config), "a seeded row of Best Score is valid")

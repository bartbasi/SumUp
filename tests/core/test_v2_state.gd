extends "res://tests/base_test.gd"
## The version 2 fields of the core data (docs/ARCHITECTURE.md section 18.1):
## GameConfig.copy and its new tunables, RunState's five new fields, the peak
## score (GDD D-51, AT-186), Records taking the peak, MoveResult and
## RunSummary defaults, and RunRules.gravity split out of settle.

const F := preload("res://tests/core/core_fixtures.gd")

var config: GameConfig


func before_each() -> void:
	config = GameConfig.new()


# GameConfig

func test_the_new_tunables_have_the_gdd_18_values() -> void:
	assert_eq(config.chain_bonus_step_tiles, 4, "CHAIN_BONUS_STEP_TILES")
	assert_eq(config.length_bonus_percent, PackedInt32Array([0, 10, 16, 20, 23, 26, 28, 30, 32, 33, 35]), "LENGTH_BONUS_PERCENT")
	assert_eq(config.variety_bonus_percent, PackedInt32Array([5, 8, 10, 12, 13, 14, 15]), "VARIETY_BONUS_PERCENT")
	assert_eq(config.star_chain_length, 8, "STAR_CHAIN_LENGTH")
	assert_eq(config.free_booster_chain_length, 16, "FREE_BOOSTER_CHAIN_LENGTH")
	assert_eq(config.chain_stars_max, 1000000, "CHAIN_STARS_MAX")
	assert_eq(config.high_score_rows, 10, "HIGH_SCORE_ROWS")
	assert_eq(config.next_tiles_shown, 3, "NEXT_TILES_SHOWN")
	assert_eq(config.map_open_ahead, 3, "MAP_OPEN_AHEAD")


func test_the_tables_are_non_decreasing_and_the_share_is_at_most_50() -> void:
	var last: int = 0
	for share: int in config.length_bonus_percent:
		assert_true(share >= last, "the length table never falls")
		last = share
	assert_eq(config.length_bonus_percent[0], 0, "step 0 is 0")
	last = 0
	for share: int in config.variety_bonus_percent:
		assert_true(share >= last, "the variety table never falls")
		last = share
	assert_true(ChainBonus.max_share(config) <= 50, "the largest total is 50 percent")


## Every script variable of GameConfig is copied. The list comes from the class itself, so a
## field added later without a line in copy() fails here.
func test_copy_covers_every_field_and_shares_nothing() -> void:
	var original: GameConfig = GameConfig.new()
	original.columns = 4
	original.rows = 6
	original.min_chain_length = 3
	original.join_radius = 0.3
	original.spawn_window_size = 5
	original.spawn_weights = PackedInt32Array([1, 2, 3, 4, 90])
	original.spawn_top_min = 32
	original.spawn_top_divisor = 128
	original.start_board_max_attempts = 7
	original.shuffle_max_attempts = 8
	original.cost_basis_min = 256
	original.cost_shift = {&"hammer": 2}
	original.label_full_max = 9
	original.label_step = 2048
	original.label_suffixes = PackedStringArray(["x"])
	original.label_letters = PackedStringArray(["y"])
	original.score_full_max_digits = 9
	original.stars_per_free_booster = 5
	original.max_exponent = 100
	original.max_score_bits = 120
	original.chain_bonus_step_tiles = 3
	original.length_bonus_percent = PackedInt32Array([0, 5])
	original.variety_bonus_percent = PackedInt32Array([7])
	original.star_chain_length = 9
	original.free_booster_chain_length = 17
	original.chain_stars_max = 11
	original.high_score_rows = 5
	original.next_tiles_shown = 4
	original.map_open_ahead = 2
	var copy: GameConfig = original.copy()
	for property: Dictionary in original.get_property_list():
		if (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var name: String = property["name"]
		assert_eq(copy.get(name), original.get(name), "copy keeps %s" % name)
	assert_false(copy == original, "a new object")
	# Changing the copy never changes the original.
	copy.rows = 5
	copy.spawn_weights[0] = 99
	copy.length_bonus_percent[1] = 50
	copy.variety_bonus_percent[0] = 50
	copy.cost_shift[&"hammer"] = 9
	copy.label_suffixes[0] = "z"
	copy.label_letters[0] = "q"
	assert_eq(original.rows, 6, "rows")
	assert_eq(original.spawn_weights[0], 1, "weights")
	assert_eq(original.length_bonus_percent[1], 5, "length table")
	assert_eq(original.variety_bonus_percent[0], 7, "variety table")
	assert_eq(original.cost_shift[&"hammer"], 2, "cost shifts")
	assert_eq(original.label_suffixes[0], "x", "suffixes")
	assert_eq(original.label_letters[0], "y", "letters")


# RunState

func test_run_state_defaults_and_create() -> void:
	var fresh: RunState = RunState.new()
	assert_eq([fresh.chain_stars, fresh.chain_free, fresh.snapshot_star, fresh.snapshot_free], [0, 0, 0, 0], "defaults")
	assert_true(fresh.peak_score.is_zero(), "peak 0")
	var made: RunState = RunState.create(F.board_d(), F.big(500))
	assert_true(made.peak_score.equals(F.big(500)), "a null peak_score means the score")
	var given: RunState = RunState.create(F.board_d(), F.big(500), PackedInt64Array(), null, 0, 5, 0, null, 3, 2, F.big(900), 1, 1)
	assert_eq([given.chain_stars, given.chain_free, given.snapshot_star, given.snapshot_free], [3, 2, 1, 1], "the optional arguments in order")
	assert_true(given.peak_score.equals(F.big(900)), "peak 900")


func test_run_state_copy_and_equals_cover_the_new_fields() -> void:
	var base: RunState = RunState.create(F.board_d(), F.big(500), F.board_p(), F.big(18), 0, 5, 1, F.big(100), 3, 2, F.big(900), 1, 1)
	var copy: RunState = base.copy()
	assert_true(copy.equals(base), "a copy equals")
	assert_eq([copy.chain_stars, copy.chain_free, copy.snapshot_star, copy.snapshot_free], [3, 2, 1, 1], "counts copied")
	assert_true(copy.peak_score.equals(F.big(900)), "peak copied")
	var changes: Array[Callable] = [
		func(state: RunState) -> void: state.chain_stars += 1,
		func(state: RunState) -> void: state.chain_free += 1,
		func(state: RunState) -> void: state.peak_score = F.big(901),
		func(state: RunState) -> void: state.snapshot_star = 0,
		func(state: RunState) -> void: state.snapshot_free = 0,
	]
	for index: int in changes.size():
		var other: RunState = base.copy()
		changes[index].call(other)
		assert_false(other.equals(base), "field %d of the five counts in equals" % index)
		assert_false(base.equals(other), "and the other way round (%d)" % index)
	var shared: RunState = base.copy()
	shared.cells[0] = 9
	shared.snapshot_cells[0] = 9
	assert_ne(base.cells[0], 9, "the copy shares no board")
	assert_ne(base.snapshot_cells[0], 9, "or snapshot")


# Peak score and Records

func test_update_records_raises_the_peak_and_never_lowers_it() -> void:
	var state: RunState = RunState.create(F.board_d(), F.big(1000), PackedInt64Array(), null, 0, 5, 0, null, 0, 0, F.big(1000))
	var records: Records = F.records(0, 1)
	var result: MoveResult = MoveResult.new()
	RunRules.update_records(state, records, result, config)
	assert_true(state.peak_score.equals(F.big(1000)), "peak 1,000")
	assert_true(result.new_best_score, "Best Score rose")
	# The score goes down (boosters): the peak stays.
	state.score = F.big(700)
	var second: MoveResult = MoveResult.new()
	RunRules.update_records(state, records, second, config)
	assert_true(state.peak_score.equals(F.big(1000)), "after a spend the peak is still 1,000")
	assert_true(records.best_score.equals(F.big(1000)), "Best Score is still 1,000")
	assert_false(second.new_best_score, "no new Best Score")
	# The score rises past the peak.
	state.score = F.big(1500)
	RunRules.update_records(state, records, MoveResult.new(), config)
	assert_true(state.peak_score.equals(F.big(1500)), "peak 1,500")
	assert_true(records.best_score.equals(F.big(1500)), "and Best Score")


func test_at_186_the_peak_after_every_move_of_a_run() -> void:
	var rng: RunRandom = F.seeded(186)
	var records: Records = Records.new()
	var state: RunState = RunRules.new_run(rng, records, config)
	assert_true(state.peak_score.is_zero(), "0 at the start of a run")
	var last_peak: BigNum = BigNum.zero()
	var moves: RandomNumberGenerator = RandomNumberGenerator.new()
	moves.seed = 186
	var committed: int = 0
	for action: int in 120:
		var pairs: Array[Vector2i] = F.equal_pairs(state.cells)
		if pairs.is_empty():
			break
		var pick: int = moves.randi_range(0, pairs.size() / 2 - 1) * 2
		var pair: Array[Vector2i] = [pairs[pick], pairs[pick + 1]]
		var result: MoveResult = RunRules.commit_chain(state, records, pair, rng, config)
		assert_true(result.accepted, "the pair commits")
		committed += 1
		var expected_peak: BigNum = state.score if state.score.compare(last_peak) > 0 else last_peak
		assert_true(state.peak_score.equals(expected_peak), "after a chain the peak is the larger of the old peak and the score")
		assert_true(state.peak_score.compare(last_peak) >= 0, "the peak never lowers")
		assert_true(records.best_score.compare(state.peak_score) >= 0, "Best Score is never below the peak")
		last_peak = state.peak_score
		# A spend by hand, as a booster does: the score goes down, the peak stays.
		if moves.randi_range(0, 3) == 0 and state.score.compare(F.big(10)) > 0:
			state.score = state.score.sub(F.big(10))
			RunRules.update_records(state, records, MoveResult.new(), config)
			assert_true(state.peak_score.equals(last_peak), "a spend leaves the peak")
	assert_true(committed > 20, "enough moves were played (%d)" % committed)


func test_records_update_from_takes_the_larger_of_score_and_peak() -> void:
	var records: Records = F.records(100, 1)
	var state: RunState = RunState.create(F.board_d(), F.big(300), PackedInt64Array(), null, 0, 5, 0, null, 0, 0, F.big(500))
	assert_true(records.update_from(state), "the records rose")
	assert_true(records.best_score.equals(F.big(500)), "Best Score is the peak")
	# A version 1 run: peak equals score.
	var v1: RunState = RunState.create(F.board_d(), F.big(800))
	assert_true(Records.new().update_from(v1), "a v1 run still raises it")
	var low: Records = F.records(900, 1)
	low.update_from(v1)
	assert_true(low.best_score.equals(F.big(900)), "900 stays")
	# A state built by hand with no peak set still counts its score.
	var bare: RunState = RunState.new()
	bare.cells = F.board_d()
	bare.score = F.big(77)
	var bare_records: Records = Records.new()
	bare_records.update_from(bare)
	assert_true(bare_records.best_score.equals(F.big(77)), "a bare state's score counts")


# MoveResult and RunSummary

func test_move_result_and_summary_defaults() -> void:
	var result: MoveResult = MoveResult.new()
	assert_null(result.reward, "no reward")
	assert_eq([result.chain_stars_earned, result.chain_free_earned, result.moves_left], [0, 0, -1], "defaults")
	assert_true(result.drop_positions.is_empty(), "no drop positions")
	var summary: RunSummary = RunSummary.new()
	assert_true(summary.peak_score.is_zero(), "peak 0")
	assert_eq(summary.list_place, 0, "no place")


func test_a_refused_chain_has_no_reward() -> void:
	var state: RunState = F.state(F.board_d(), 0)
	var result: MoveResult = RunRules.commit_chain(state, Records.new(), [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], F.seeded(1), config)
	assert_false(result.accepted, "refused")
	assert_null(result.reward, "no reward")
	assert_eq([result.chain_stars_earned, result.chain_free_earned, result.stars_earned, result.free_earned], [0, 0, 0, 0], "nothing earned")


func test_an_accepted_chain_reports_its_reward() -> void:
	var state: RunState = F.state(F.board_p(), 0)
	var chain: Array[Vector2i] = [Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6), Vector2i(2, 5)]
	var result: MoveResult = RunRules.commit_chain(state, Records.new(), chain, F.seeded(2), config)
	assert_not_null(result.reward, "a reward")
	assert_true(result.reward.points.equals(result.points), "points equals reward.points")
	assert_eq(result.moves_left, -1, "moves_left stays -1 in the standard game")
	assert_true(result.drop_positions.is_empty(), "no drop positions in the standard game")


# gravity and settle

func test_gravity_alone_moves_tiles_and_spawns_nothing() -> void:
	var board: PackedInt64Array = F.with_column(F.board_d(), 2, PackedInt64Array([4, 16, 2, 0, 0, 8, 32, 64]))
	var state: RunState = F.state(board, 0)
	var result: MoveResult = MoveResult.new()
	RunRules.gravity(state, result, config)
	assert_eq(F.column_of(state.cells, 2), PackedInt64Array([0, 0, 4, 16, 2, 8, 32, 64]), "the tiles fell, in order")
	assert_true(result.spawn_cells.is_empty(), "no spawns")
	assert_eq(result.fall_from.size(), 3, "three tiles moved")
	assert_eq(result.fall_from[0], Vector2i(2, 2), "lowest tile first")
	assert_eq(result.fall_to[0], Vector2i(2, 4), "to row 4")
	assert_eq(result.cells_after, state.cells, "cells_after is the board")


func test_settle_is_gravity_plus_the_fill() -> void:
	var board: PackedInt64Array = F.with_column(F.board_d(), 2, PackedInt64Array([4, 16, 2, 0, 0, 8, 32, 64]))
	var by_settle: RunState = F.state(board, 0)
	var settle_result: MoveResult = MoveResult.new()
	RunRules.settle(by_settle, settle_result, F.seeded(9), config)
	var by_parts: RunState = F.state(board, 0)
	var parts_result: MoveResult = MoveResult.new()
	RunRules.gravity(by_parts, parts_result, config)
	assert_eq(settle_result.fall_from, parts_result.fall_from, "the same falls")
	assert_eq(settle_result.fall_to, parts_result.fall_to, "to the same cells")
	assert_eq(settle_result.spawn_cells, [Vector2i(2, 0), Vector2i(2, 1)] as Array[Vector2i], "two spawns")
	for cell: Vector2i in settle_result.spawn_cells:
		assert_eq(parts_result.cells_after[CoreRules.index_of(cell, 5)], 0, "gravity left those cells empty")
	assert_eq(settle_result.cells_after, by_settle.cells, "settle's cells_after")

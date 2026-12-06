extends "res://tests/base_test.gd"
## Challenge attempts (GDD D-52, D-53, 22.1, 22.2; docs/ARCHITECTURE.md
## section 18.1, TH28): the worked example CHX with both variations, CH1 to
## CH7, the queue rules, the shape rules of a definition and the chain bonus
## inside a challenge. AT-193 to AT-196 and AT-201. Boards are written in
## tile values here and turned into exponents with F.ev.

const F := preload("res://tests/core/core_fixtures.gd")

var config: GameConfig


func before_each() -> void:
	config = GameConfig.new()


func _chain(cells: Array) -> Array[Vector2i]:
	var chain: Array[Vector2i] = []
	chain.assign(cells)
	return chain


const CHAIN_ONE: Array = [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
const CHAIN_TWO: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]


## A fresh attempt of CHX with its configuration, and the definition.
func _chx(target: int = 85) -> ChallengeState:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.target = F.big(target)
	return ChallengeRules.start(def)


func _play(attempt: ChallengeState, cells: Array) -> MoveResult:
	return ChallengeRules.commit_chain(attempt, _chain(cells), attempt.def.config_for(config))


func _next(attempt: ChallengeState) -> Array[PackedInt64Array]:
	var all: Array[PackedInt64Array] = []
	for column: int in 5:
		all.append(F.vv(attempt.next_tiles(column, 3)))
	return all


func _board(attempt: ChallengeState) -> PackedInt64Array:
	return F.vv(attempt.run.cells)


func _snapshot(attempt: ChallengeState) -> Array:
	return [attempt.run.cells.duplicate(), attempt.run.score, attempt.moves_left, attempt.positions.duplicate(), attempt.status]


func _same_snapshot(a: Array, b: Array) -> bool:
	return a[0] == b[0] and a[1].equals(b[1]) and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]


# The test definition

func test_chx_is_the_gdd_definition() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	assert_true(def.is_valid(), "CHX passes the shape rules")
	assert_eq([def.columns, def.rows, def.moves], [5, 4, 2], "5 columns, 4 rows, 2 moves")
	assert_eq(def.target.to_int(), 85, "target 85")
	assert_eq(F.vv(def.cells), PackedInt64Array([
		2, 4, 2, 4, 2,
		8, 16, 8, 16, 8,
		2, 4, 2, 4, 2,
		8, 8, 8, 16, 8,
	]), "Board X")
	assert_eq(F.vv(def.queues[0]), PackedInt64Array([4, 2, 8, 4, 2, 8]), "column 0")
	assert_eq(F.vv(def.queues[1]), PackedInt64Array([4, 8, 2, 4, 8, 2]), "column 1")
	assert_eq(F.vv(def.queues[2]), PackedInt64Array([8, 2, 4, 8, 2, 4]), "column 2")
	assert_eq(F.vv(def.queues[3]), PackedInt64Array([2, 4, 8, 2, 4, 8]), "column 3")
	assert_eq(F.vv(def.queues[4]), PackedInt64Array([4, 2, 4, 2, 4, 2]), "column 4")
	assert_eq(def.line.size(), 2, "a recorded line of two chains")
	assert_eq(def.line_chain(0), _chain(CHAIN_ONE), "line chain 1 as cells")
	assert_eq(def.line_chain(1), _chain(CHAIN_TWO), "line chain 2 as cells")
	assert_true(def.line_chain(2).is_empty(), "past the line")
	assert_true(def.line_chain(-1).is_empty(), "before the line")


func test_the_catalog_edges() -> void:
	assert_eq(ChallengeCatalog.count(), 30, "30 shipped stops")
	assert_not_null(ChallengeCatalog.get_def(1), "stop 1 exists")
	assert_ne(ChallengeCatalog.get_def(1), ChallengeCatalog.get_def(1), "each call gives a new object")
	assert_null(ChallengeCatalog.get_def(0), "stop 0 is null")
	assert_null(ChallengeCatalog.get_def(31), "stop 31 is null")
	assert_ne(ChallengeCatalog.test_def(), ChallengeCatalog.test_def(), "each call gives a new object")


func test_the_recorded_line_of_chx_replays_to_a_win() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	var attempt: ChallengeState = ChallengeRules.start(def)
	for index: int in def.line.size():
		var result: MoveResult = ChallengeRules.commit_chain(attempt, def.line_chain(index), def.config_for(config))
		assert_true(result.accepted, "line chain %d is valid when played" % index)
	assert_eq(attempt.status, ChallengeState.Status.WON, "won")


# AT-193 and CH1

func test_at_193_the_drops_of_chx() -> void:
	var attempt: ChallengeState = _chx()
	assert_eq(attempt.status, ChallengeState.Status.PLAYING, "playing")
	assert_eq(attempt.moves_left, 2, "2 moves")
	assert_eq(attempt.positions, PackedInt32Array([0, 0, 0, 0, 0]), "positions 0")
	assert_eq(_next(attempt), [PackedInt64Array([4, 2, 8]), PackedInt64Array([4, 8, 2]), PackedInt64Array([8, 2, 4]), PackedInt64Array([2, 4, 8]), PackedInt64Array([4, 2, 4])] as Array[PackedInt64Array], "the Next tiles at the start")

	var first: MoveResult = _play(attempt, CHAIN_ONE)
	assert_true(first.accepted, "chain 1 is valid")
	assert_eq(first.reward.sum.to_int(), 40, "sum 40")
	assert_eq(first.reward.bonus.to_int(), 4, "bonus 4")
	assert_eq(first.points.to_int(), 44, "points 44")
	assert_eq(F.v(first.result_value), 32, "result 32")
	assert_eq(first.result_cell, Vector2i(3, 3), "on (3,3)")
	assert_eq(attempt.run.score.to_int(), 44, "score 44")
	assert_eq(attempt.moves_left, 1, "1 move left")
	assert_eq(first.moves_left, 1, "the result says so")
	assert_eq(attempt.status, ChallengeState.Status.PLAYING, "still playing")
	assert_eq(_board(attempt), PackedInt64Array([
		4, 4, 8, 4, 2,
		2, 4, 2, 16, 8,
		8, 16, 8, 4, 2,
		2, 4, 2, 32, 8,
	]), "the board of 22.1 after move 1")
	assert_eq(attempt.positions, PackedInt32Array([1, 1, 1, 0, 0]), "positions 1, 1, 1, 0, 0")
	assert_eq(first.drop_positions, PackedInt32Array([1, 1, 1, 0, 0]), "the result reports them")
	assert_eq(_next(attempt), [PackedInt64Array([2, 8, 4]), PackedInt64Array([8, 2, 4]), PackedInt64Array([2, 4, 8]), PackedInt64Array([2, 4, 8]), PackedInt64Array([4, 2, 4])] as Array[PackedInt64Array], "the Next tiles after move 1")
	assert_eq(first.spawn_cells, _chain([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]), "drops column by column")
	assert_eq(F.vv(first.spawn_values), PackedInt64Array([4, 4, 8]), "the dropped tiles")
	assert_eq(first.emptied, _chain([Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)]), "emptied cells")
	assert_true(first.cleared_small.is_empty(), "no small tile clearing in a challenge")
	assert_eq(first.cells_after, attempt.run.cells, "cells_after is the board")

	var second: MoveResult = _play(attempt, CHAIN_TWO)
	assert_true(second.accepted, "chain 2 is valid")
	assert_eq(second.reward.sum.to_int(), 36, "sum 36")
	assert_eq(second.reward.bonus.to_int(), 5, "bonus 5")
	assert_eq(second.points.to_int(), 41, "points 41")
	assert_eq(F.v(second.result_value), 32, "result 32 on (1,2)")
	assert_eq(second.result_cell, Vector2i(1, 2), "on (1,2)")
	assert_eq(attempt.run.score.to_int(), 85, "score 85")
	assert_eq(attempt.moves_left, 0, "0 moves left")
	assert_eq(attempt.status, ChallengeState.Status.WON, "won: the score equals the target")
	assert_eq(_board(attempt), PackedInt64Array([
		8, 2, 8, 4, 2,
		2, 8, 2, 16, 8,
		2, 32, 8, 4, 2,
		2, 4, 2, 32, 8,
	]), "the board of 22.1 after move 2: the move still finishes")
	assert_eq(attempt.positions, PackedInt32Array([3, 3, 1, 0, 0]), "positions 3, 3, 1, 0, 0")
	assert_eq(F.vv(attempt.next_tiles(0, 3)), PackedInt64Array([4, 2, 8]), "column 0 Next tiles")
	assert_eq(F.vv(attempt.next_tiles(1, 3)), PackedInt64Array([4, 8, 2]), "column 1 Next tiles")
	assert_eq(second.spawn_cells, _chain([Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]), "the first tile taken lands lowest, columns in order")
	assert_eq(F.vv(second.spawn_values), PackedInt64Array([2, 8, 8, 2]), "2 then 8 in column 0, 8 then 2 in column 1")


# AT-195, CH1 to CH6

func test_ch2_target_90_is_out_of_moves() -> void:
	var attempt: ChallengeState = _chx(90)
	_play(attempt, CHAIN_ONE)
	_play(attempt, CHAIN_TWO)
	assert_eq(attempt.run.score.to_int(), 85, "score 85")
	assert_eq(attempt.moves_left, 0, "0 moves left")
	assert_eq(attempt.status, ChallengeState.Status.LOST_OUT_OF_MOVES, "Out of moves")


func test_ch3_a_board_with_no_valid_move_is_a_loss_with_a_move_left() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.queues[0] = F.ev(PackedInt64Array([8, 2, 8, 4, 2, 8]))
	var attempt: ChallengeState = ChallengeRules.start(def)
	var result: MoveResult = _play(attempt, [Vector2i(0, 3), Vector2i(1, 3)])
	assert_true(result.accepted, "the pair is valid")
	assert_eq(result.points.to_int(), 16, "points 16")
	assert_eq(F.v(result.result_value), 16, "result 16 on (1,3)")
	assert_eq(result.result_cell, Vector2i(1, 3), "on (1,3)")
	assert_eq(attempt.moves_left, 1, "1 move left")
	var column: PackedInt64Array = PackedInt64Array()
	for row: int in 4:
		column.append(F.v(attempt.run.cells[row * 5]))
	assert_eq(column, PackedInt64Array([8, 2, 8, 2]), "column 0 reads 8, 2, 8, 2")
	assert_false(result.has_valid_move, "no valid move")
	assert_eq(attempt.status, ChallengeState.Status.LOST_NO_MOVES, "No moves left")


func test_both_loss_reasons_read_out_of_moves() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.queues[0] = F.ev(PackedInt64Array([8, 2, 8, 4, 2, 8]))
	def.moves = 1
	var attempt: ChallengeState = ChallengeRules.start(def)
	var result: MoveResult = _play(attempt, [Vector2i(0, 3), Vector2i(1, 3)])
	assert_false(result.has_valid_move, "no valid move")
	assert_eq(attempt.moves_left, 0, "and no moves left")
	assert_eq(attempt.status, ChallengeState.Status.LOST_OUT_OF_MOVES, "the reason is Out of moves")


func test_ch4_try_again_gives_the_same_start() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.target = F.big(90)
	var first: ChallengeState = ChallengeRules.start(def)
	var fresh_snapshot: Array = _snapshot(first)
	var first_one: MoveResult = _play(first, CHAIN_ONE)
	_play(first, CHAIN_TWO)
	assert_eq(first.status, ChallengeState.Status.LOST_OUT_OF_MOVES, "lost")
	var again: ChallengeState = ChallengeRules.start(def)
	assert_true(_same_snapshot(_snapshot(again), fresh_snapshot), "the same start: board, score 0, 2 moves, positions 0")
	assert_eq(again.run.score.to_int(), 0, "score 0")
	assert_eq(def.cells, again.run.cells, "the start board")
	var second_one: MoveResult = _play(again, CHAIN_ONE)
	assert_eq(second_one.spawn_values, first_one.spawn_values, "the same drops in the same order")
	assert_eq(second_one.cells_after, first_one.cells_after, "the same board")
	assert_eq(def.cells, ChallengeCatalog.test_def().cells, "the definition was never changed by play")


func test_ch5_target_44_wins_with_a_move_unused() -> void:
	var attempt: ChallengeState = _chx(44)
	_play(attempt, CHAIN_ONE)
	assert_eq(attempt.run.score.to_int(), 44, "score 44")
	assert_eq(attempt.moves_left, 1, "1 move left")
	assert_eq(attempt.status, ChallengeState.Status.WON, "won")


func test_ch6_a_cancelled_chain_is_not_a_move() -> void:
	var attempt: ChallengeState = _chx()
	var before: Array = _snapshot(attempt)
	var result: MoveResult = _play(attempt, [Vector2i(0, 3)])
	assert_false(result.accepted, "a one tile chain is refused")
	assert_eq(result.refusal, &"invalid_chain", "as an invalid chain")
	assert_true(_same_snapshot(_snapshot(attempt), before), "nothing changed")
	assert_eq(attempt.moves_left, 2, "moves left unchanged")
	assert_null(result.reward, "no reward")
	var empty: MoveResult = _play(attempt, [])
	assert_eq(empty.refusal, &"invalid_chain", "an empty list too")


func test_a_win_is_checked_before_the_moves_run_out() -> void:
	var attempt: ChallengeState = _chx(85)
	_play(attempt, CHAIN_ONE)
	assert_eq(attempt.moves_left, 1, "1 left")
	_play(attempt, CHAIN_TWO)
	assert_eq(attempt.moves_left, 0, "0 left")
	assert_eq(attempt.status, ChallengeState.Status.WON, "a win on the last move is a win")


func test_nothing_more_can_be_played_after_the_attempt_ends() -> void:
	var attempt: ChallengeState = _chx(44)
	_play(attempt, CHAIN_ONE)
	var before: Array = _snapshot(attempt)
	var result: MoveResult = _play(attempt, CHAIN_TWO)
	assert_false(result.accepted, "refused")
	assert_eq(result.refusal, &"not_now", "not now")
	assert_true(_same_snapshot(_snapshot(attempt), before), "nothing changed")
	var lost: ChallengeState = _chx(90)
	_play(lost, CHAIN_ONE)
	_play(lost, CHAIN_TWO)
	var lost_before: Array = _snapshot(lost)
	var after: MoveResult = _play(lost, [Vector2i(0, 0), Vector2i(1, 0)])
	assert_eq(after.refusal, &"not_now", "a lost attempt too")
	assert_true(_same_snapshot(_snapshot(lost), lost_before), "unchanged")


func test_refusals_change_nothing() -> void:
	var cases: Array[Array] = [
		[[Vector2i(0, 0), Vector2i(1, 0)]],                       # 2 and 4 are not equal
		[[Vector2i(0, 3), Vector2i(2, 3)]],                       # not touching
		[[Vector2i(0, 3), Vector2i(1, 3), Vector2i(0, 3)]],       # a tile twice
		[[Vector2i(0, 3), Vector2i(5, 3)]],                       # off the board
		[[Vector2i(0, 4), Vector2i(1, 4)]],                       # below the 4 row board
		[[Vector2i(0, 3), Vector2i(1, 3), Vector2i(3, 3)]],       # skips a cell
	]
	for case: Array in cases:
		var attempt: ChallengeState = _chx()
		var before: Array = _snapshot(attempt)
		var result: MoveResult = _play(attempt, case[0])
		assert_false(result.accepted, "%s is refused" % [case[0]])
		assert_eq(result.refusal, &"invalid_chain", "%s: invalid_chain" % [case[0]])
		assert_true(_same_snapshot(_snapshot(attempt), before), "%s changes nothing" % [case[0]])
	var wrong: ChallengeState = _chx()
	var standard: MoveResult = ChallengeRules.commit_chain(wrong, _chain(CHAIN_ONE), config)
	assert_eq(standard.refusal, &"invalid_chain", "the standard config (8 rows) does not fit a 4 row attempt")
	assert_eq(wrong.moves_left, 2, "and changes nothing")
	var no_attempt: MoveResult = ChallengeRules.commit_chain(null, _chain(CHAIN_ONE), config)
	assert_eq(no_attempt.refusal, &"not_now", "no attempt at all")


func test_start_refuses_a_bad_definition() -> void:
	assert_null(ChallengeRules.start(null), "null")
	var bad: ChallengeDef = ChallengeCatalog.test_def()
	bad.moves = 0
	assert_null(ChallengeRules.start(bad), "0 moves")


func test_start_shares_no_array_with_the_definition() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	var attempt: ChallengeState = ChallengeRules.start(def)
	var before: PackedInt64Array = def.cells.duplicate()
	_play(attempt, CHAIN_ONE)
	assert_eq(def.cells, before, "playing never changes the definition's board")
	assert_eq(def.queues[0], ChallengeCatalog.test_def().queues[0], "or its queues")


# AT-194, queues

func test_at_194_a_queue_repeats() -> void:
	# (a) a queue 4, 2, 8 at position 2.
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.queues[0] = F.ev(PackedInt64Array([4, 2, 8]))
	var attempt: ChallengeState = ChallengeRules.start(def)
	attempt.positions[0] = 2
	assert_eq(F.vv(attempt.next_tiles(0, 3)), PackedInt64Array([8, 4, 2]), "(a) Next tiles 8, 4, 2")
	var taken: PackedInt64Array = PackedInt64Array()
	for count: int in 4:
		taken.append(F.v(attempt._take(0)))
	assert_eq(taken, PackedInt64Array([8, 4, 2, 8]), "(a) the 4 tiles taken: 8, 4, 2, 8")
	assert_eq(F.vv(attempt.next_tiles(0, 3)), PackedInt64Array([4, 2, 8]), "(a) then the Next tiles are 4, 2, 8 again")
	assert_eq(attempt.positions[0], 0, "(a) the position is stored modulo the queue length (6 mod 3)")
	# (b) a queue of 6 at position 5.
	var six: ChallengeDef = ChallengeCatalog.test_def()
	six.queues[0] = F.ev(PackedInt64Array([2, 4, 8, 16, 32, 64]))
	var six_attempt: ChallengeState = ChallengeRules.start(six)
	six_attempt.positions[0] = 5
	assert_eq(F.vv(six_attempt.next_tiles(0, 3)), PackedInt64Array([64, 2, 4]), "(b) the tile at 5, then the first, then the second")
	# (c) a queue of 1 tile.
	var one: ChallengeDef = ChallengeCatalog.test_def()
	one.queues[0] = F.ev(PackedInt64Array([4]))
	var one_attempt: ChallengeState = ChallengeRules.start(one)
	assert_eq(F.vv(one_attempt.next_tiles(0, 3)), PackedInt64Array([4, 4, 4]), "(c) 4, 4, 4")
	for count: int in 5:
		assert_eq(F.v(one_attempt._take(0)), 4, "(c) every drop is 4")
		assert_eq(one_attempt.positions[0], 0, "(c) the position stays 0")
	# (d) column 0 of CHX, all drops to position 6, then one more.
	var chx: ChallengeState = _chx()
	for count: int in 6:
		chx._take(0)
	assert_eq(chx.positions[0], 0, "(d) after 6 drops the position wrapped to 0")
	assert_eq(F.v(chx._take(0)), 4, "(d) the tile dropped is the first of the queue, 4")


func test_next_tiles_edge_cases() -> void:
	var attempt: ChallengeState = _chx()
	assert_true(attempt.next_tiles(-1, 3).is_empty(), "column -1")
	assert_true(attempt.next_tiles(5, 3).is_empty(), "column 5")
	assert_true(attempt.next_tiles(0, 0).is_empty(), "count 0")
	assert_true(attempt.next_tiles(0, -2).is_empty(), "negative count")
	assert_eq(F.vv(attempt.next_tiles(0, 8)), PackedInt64Array([4, 2, 8, 4, 2, 8, 4, 2]), "more than the queue wraps")
	assert_eq(F.vv(attempt.next_tiles(0, 1)), PackedInt64Array([4]), "one tile")
	assert_true(ChallengeState.new().next_tiles(0, 3).is_empty(), "a state with no definition")
	assert_eq(ChallengeState.new()._take(0), 0, "and nothing to take")


func test_every_column_takes_from_its_own_queue() -> void:
	var attempt: ChallengeState = _chx()
	attempt._take(2)
	attempt._take(2)
	assert_eq(attempt.positions, PackedInt32Array([0, 0, 2, 0, 0]), "only column 2 moved")


# The shape rules, D-52

func _valid_def() -> ChallengeDef:
	return ChallengeCatalog.test_def()


@warning_ignore("integer_division")
func test_is_valid_accepts_the_allowed_sizes() -> void:
	for rows: int in range(4, 9):
		var def: ChallengeDef = _valid_def()
		def.rows = rows
		var cells: PackedInt64Array = PackedInt64Array()
		for index: int in 5 * rows:
			cells.append(1 + index % 2 + 2 * ((index / 5) % 2))   # a checkerboard-like fill; row pairs differ
		cells[0] = 3
		cells[1] = 3
		def.cells = cells
		assert_true(def.is_valid(), "%d rows" % rows)


func test_is_valid_refuses_every_shape_fault() -> void:
	var faults: Dictionary[String, Callable] = {
		"3 rows": func(def: ChallengeDef) -> void: def.rows = 3,
		"9 rows": func(def: ChallengeDef) -> void: def.rows = 9,
		"4 columns": func(def: ChallengeDef) -> void: def.columns = 4,
		"6 columns": func(def: ChallengeDef) -> void: def.columns = 6,
		"short board": func(def: ChallengeDef) -> void: def.cells = def.cells.slice(0, 19),
		"long board": func(def: ChallengeDef) -> void: def.cells.append(1),
		"an empty cell": func(def: ChallengeDef) -> void: def.cells[4] = 0,
		"a negative cell": func(def: ChallengeDef) -> void: def.cells[4] = -1,
		"a cell past the ceiling": func(def: ChallengeDef) -> void: def.cells[4] = 70000,
		"4 queues": func(def: ChallengeDef) -> void: def.queues.pop_back(),
		"6 queues": func(def: ChallengeDef) -> void: def.queues.append(PackedInt64Array([1])),
		"an empty queue": func(def: ChallengeDef) -> void: def.queues[2] = PackedInt64Array(),
		"a queue tile of 0": func(def: ChallengeDef) -> void: def.queues[1] = PackedInt64Array([1, 0]),
		"a queue tile past the ceiling": func(def: ChallengeDef) -> void: def.queues[1] = PackedInt64Array([1, 65536]),
		"0 moves": func(def: ChallengeDef) -> void: def.moves = 0,
		"negative moves": func(def: ChallengeDef) -> void: def.moves = -3,
		"target 0": func(def: ChallengeDef) -> void: def.target = BigNum.zero(),
		"target null": func(def: ChallengeDef) -> void: def.target = null,
		"no valid move": func(def: ChallengeDef) -> void: def.cells = F.ev(PackedInt64Array([
			2, 4, 2, 4, 2,
			8, 16, 8, 16, 8,
			2, 4, 2, 4, 2,
			8, 16, 8, 16, 8,
		])),
	}
	for label: String in faults:
		var def: ChallengeDef = _valid_def()
		faults[label].call(def)
		assert_false(def.is_valid(), "%s is refused" % label)


func test_config_for_copies_the_base_with_the_challenge_rows() -> void:
	var base: GameConfig = GameConfig.new()
	var def: ChallengeDef = _valid_def()
	def.rows = 6
	var made: GameConfig = def.config_for(base)
	assert_eq([made.rows, made.columns], [6, 5], "6 rows, 5 columns")
	assert_eq(base.rows, 8, "the base is untouched")
	assert_false(made == base, "a copy")
	made.length_bonus_percent[1] = 50
	assert_eq(base.length_bonus_percent[1], 10, "sharing nothing")
	assert_eq(made.cell_count(), 30, "30 cells")


# AT-196, AT-201: no clearing, no stars, no records, the bonus applies

func test_at_196_no_clearing_no_stars_and_the_pair_has_no_bonus() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.cells[15] = 10
	def.cells[16] = 10
	def.target = F.big(5000)
	var attempt: ChallengeState = ChallengeRules.start(def)
	var records: Records = F.records(100, 256)
	var rng: RunRandom = F.seeded(196)
	var rng_state: int = rng.get_state()
	var result: MoveResult = _play(attempt, [Vector2i(0, 3), Vector2i(1, 3)])
	assert_true(result.accepted, "the pair is accepted")
	assert_eq(result.points.to_int(), 2048, "2,048 points: no bonus for a pair")
	assert_eq(F.v(result.result_value), 2048, "2048 on (1,3)")
	assert_eq(F.v(attempt.run.cells[CoreRules.index_of(Vector2i(1, 3), 5)]), 2048, "on the board")
	assert_true(result.cleared_small.is_empty(), "no tile cleared")
	var twos: int = 0
	for exponent: int in attempt.run.cells:
		if exponent == 1:
			twos += 1
	assert_true(twos >= 6, "the six 2s of Board X are still there (%d)" % twos)
	assert_eq([result.stars_earned, result.free_earned, result.chain_stars_earned, result.chain_free_earned], [0, 0, 0, 0], "no stars, no free booster")
	assert_true(result.notice_values.is_empty(), "no clear notice")
	assert_eq(F.v(records.best_tile), 256, "the records are not touched")
	assert_eq(records.best_score.to_int(), 100, "Best Score 100")
	assert_eq(rng.get_state(), rng_state, "the random generator is not used")
	assert_eq(CoreRules.free_held(attempt.run, config), 0, "no free booster held")


func test_at_201_the_bonus_applies_and_stars_do_not() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.cells = F.board_all(4).slice(0, 20)
	def.target = F.big(1000)
	var attempt: ChallengeState = ChallengeRules.start(def)
	var path: Array[Vector2i] = F.snake_from_top(8)
	var result: MoveResult = ChallengeRules.commit_chain(attempt, path, def.config_for(config))
	assert_true(result.accepted, "eight 4s")
	assert_eq(result.points.to_int(), 37, "points 37 (sum 32, bonus 5)")
	assert_eq(attempt.run.score.to_int(), 37, "score 37")
	assert_eq(result.reward.level, 2, "level 2: Great +5")
	assert_eq(result.reward.bonus.to_int(), 5, "bonus 5")
	assert_false(result.reward.star, "no star flag (TH26)")
	assert_false(result.reward.free_booster, "no free booster flag")
	assert_eq([result.stars_earned, result.free_earned, result.chain_stars_earned, result.chain_free_earned], [0, 0, 0, 0], "no stars at all")
	assert_eq(attempt.run.chain_stars, 0, "no chain star kept")
	assert_eq(attempt.run.snapshot_cells.size(), 0, "no Undo snapshot")


func test_a_16_tile_chain_in_a_challenge_has_no_free_booster() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.rows = 6
	def.cells = F.board_all(4).slice(0, 30)
	def.target = F.big(100000)
	var attempt: ChallengeState = ChallengeRules.start(def)
	var result: MoveResult = ChallengeRules.commit_chain(attempt, F.snake_from_top(16), def.config_for(config))
	assert_true(result.accepted, "sixteen 4s on a 6 row board")
	assert_eq(result.reward.level, 4, "level 4")
	assert_false(result.reward.star or result.reward.free_booster, "neither flag")
	assert_true(result.points.equals(result.reward.points), "the points are the reward's")
	assert_eq(result.points.to_int(), 79, "sixteen 4s: sum 64 and bonus 15")


func test_the_chain_bonus_scores_in_a_challenge_with_the_ceiling_test() -> void:
	# The ceiling test uses the points here too (AT-201): a score 4,506 below 2^65600.
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.cells[15] = 10
	def.cells[16] = 10
	def.cells[17] = 10
	def.cells[18] = 10
	var attempt: ChallengeState = ChallengeRules.start(def)
	attempt.run.score = BigNum.pow2(65600).sub(F.big(4506))
	var before: Array = _snapshot(attempt)
	var result: MoveResult = _play(attempt, CHAIN_ONE)
	assert_false(result.accepted, "the points (4,506) would reach 2^65600")
	assert_true(_same_snapshot(_snapshot(attempt), before), "nothing changed")
	attempt.run.score = BigNum.pow2(65600).sub(F.big(4507))
	assert_true(_play(attempt, CHAIN_ONE).accepted, "one point of room more and it commits")


func test_the_attempt_never_uses_a_spawn_window() -> void:
	# A tile of 2^20 on the board would raise the window floor in the standard game and clear small tiles.
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.cells[15] = 20
	def.cells[16] = 20
	def.target = F.big(10000000)
	var attempt: ChallengeState = ChallengeRules.start(def)
	var result: MoveResult = _play(attempt, [Vector2i(0, 3), Vector2i(1, 3)])
	assert_true(result.accepted, "accepted")
	assert_eq(result.floor_after, 0, "no floor is worked out")
	assert_true(result.cleared_small.is_empty(), "no small tile is cleared")
	assert_true(F.all_in(result.spawn_values, PackedInt64Array([2, 4, 8])), "only queue tiles drop")

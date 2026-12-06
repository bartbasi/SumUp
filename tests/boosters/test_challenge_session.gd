extends "res://tests/base_test.gd"
## ChallengeSession (docs/ARCHITECTURE.md 18.2, GDD 22.1 and 22.2, D-52 and
## D-53): CHX played to a win, both loss reasons, restart, leave, refused
## boosters, the signal order, and the Next tiles after each move.
## AT-193, AT-194 (as far as the session shows it), AT-195, AT-196, AT-198
## (session part), AT-201, AT-216 (session part), TH28.

const F := preload("res://tests/core/core_fixtures.gd")
const BF := preload("res://tests/boosters/booster_fixtures.gd")
const WON: ChallengeState.Status = ChallengeState.Status.WON
const OUT_OF_MOVES: ChallengeState.Status = ChallengeState.Status.LOST_OUT_OF_MOVES
const NO_MOVES: ChallengeState.Status = ChallengeState.Status.LOST_NO_MOVES
const PLAYING: ChallengeState.Status = ChallengeState.Status.PLAYING

const CHAIN_1: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
const CHAIN_2: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]

var session: ChallengeSession
var recorder: BF.Recorder


func before_each() -> void:
	session = ChallengeSession.new()
	session.rng.set_seed(5)
	recorder = BF.Recorder.new()


func _started(def: ChallengeDef = null) -> ChallengeSession:
	session.start_challenge(def if def != null else ChallengeCatalog.test_def())
	session.move_shown()
	return session


## CHX with the target changed.
func _chx(target: int) -> ChallengeDef:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.target = F.big(target)
	return def


## CHX where column 0's queue starts 8, 2, 8, 4, 2, 8 (CH3).
func _chx_no_moves(moves: int = 2) -> ChallengeDef:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.queues[0] = PackedInt64Array([3, 1, 3, 2, 1, 3])
	def.moves = moves
	return def


func _commit(chain: Array[Vector2i]) -> MoveResult:
	session.begin_drag()
	return session.commit_chain(chain)


## A board or a list as exponents (the tile 2 is 1, 4 is 2, 8 is 3).
func _board(rows: Array) -> PackedInt64Array:
	return PackedInt64Array(rows)


## The next tiles of every column as arrays of tile values.
func _next_all() -> Array:
	var all: Array = []
	for column: int in 5:
		all.append(Array(F.vv(session.next_tiles(column))))
	return all


# Start

func test_start_challenge_signals_and_state() -> void:
	recorder.watch(session)
	session.start_challenge(ChallengeCatalog.test_def())
	assert_eq(recorder.names, PackedStringArray(["run_started", "status_changed"]), "run_started then status_changed, no save_requested")
	var result: MoveResult = recorder.started[0]
	assert_eq(result.kind, MoveResult.Kind.NEW_RUN, "kind NEW_RUN")
	assert_true(result.accepted, "accepted")
	assert_eq(result.spawn_cells.size(), 20, "every cell is a spawn")
	for position: int in result.spawn_cells.size():
		assert_eq(result.spawn_values[position], session.state.value_at(result.spawn_cells[position]), "spawn %d holds that cell's value" % position)
	assert_eq(result.moves_left, 2, "moves left reported")
	assert_true(session.is_challenge(), "is_challenge")
	assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "PLAYING")
	assert_true(session.is_waiting_for_view(), "waiting for the view until move_shown()")
	assert_false(session.can_start_chain(), "no chain while the board shows")
	session.move_shown()
	assert_true(session.can_start_chain(), "chains work after")
	assert_eq(recorder.names, PackedStringArray(["run_started", "status_changed"]), "move_shown() adds nothing")


func test_start_challenge_sets_the_challenges_board_and_numbers() -> void:
	_started()
	assert_eq(session.config.rows, 4, "the challenge's rows")
	assert_eq(session.config.columns, 5, "five columns")
	assert_eq(session.state.cells, ChallengeCatalog.test_def().cells, "the board is the start board")
	assert_eq(BF.n(session.state.score), 0, "score 0")
	assert_eq(session.moves_left(), 2, "2 moves")
	assert_eq(BF.n(session.target()), 85, "target 85")
	assert_not_null(session.definition(), "definition")
	assert_not_null(session.attempt(), "attempt")
	assert_true(session.state == session.attempt().run, "state is the attempt's run")
	assert_eq(session.attempt().status, PLAYING, "playing")


func test_at_193_next_tiles_at_the_start() -> void:
	_started()
	assert_eq(_next_all(), [[4, 2, 8], [4, 8, 2], [8, 2, 4], [2, 4, 8], [4, 2, 4]], "column 0: 4, 2, 8; column 1: 4, 8, 2; column 2: 8, 2, 4; column 3: 2, 4, 8; column 4: 4, 2, 4")
	assert_eq(session.next_tiles(9).size(), 0, "no such column")
	assert_eq(session.next_tiles(-1).size(), 0, "no such column")


func test_start_with_nothing_or_an_invalid_definition_changes_nothing() -> void:
	recorder.watch(session)
	session.start_challenge(null)
	assert_eq(session.phase(), ChallengeSession.Phase.NONE, "null: still NONE")
	var bad: ChallengeDef = ChallengeCatalog.test_def()
	bad.rows = 3
	session.start_challenge(bad)
	assert_eq(session.phase(), ChallengeSession.Phase.NONE, "invalid: still NONE")
	assert_null(session.definition(), "no definition")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")
	_started()
	_commit(CHAIN_1)
	session.move_shown()
	var before: RunState = session.state.copy()
	recorder.clear()
	session.start_challenge(null)
	session.start_challenge(bad)
	assert_true(session.state.equals(before), "a running attempt goes on")
	assert_eq(session.moves_left(), 1, "with its moves")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")


func test_the_definition_is_not_changed_by_play() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	var cells: PackedInt64Array = def.cells.duplicate()
	session.start_challenge(def)
	session.move_shown()
	_commit(CHAIN_1)
	assert_eq(def.cells, cells, "the definition's board is the start board still")
	assert_eq(def.queues[0], PackedInt64Array([2, 1, 3, 2, 1, 3]), "and its queues")


# CHX played to a win (AT-193, CH1)

func test_at_193_chx_to_a_win() -> void:
	_started()
	recorder.watch(session)
	var first: MoveResult = _commit(CHAIN_1)
	assert_true(first.accepted, "chain 1 commits")
	assert_eq(BF.n(first.points), 44, "sum 40 and bonus 4")
	assert_eq(BF.n(session.state.score), 44, "score 44")
	assert_eq(F.v(first.result_value), 32, "the result is 32 on (3,3)")
	assert_eq(first.result_cell, Vector2i(3, 3), "on (3,3)")
	assert_eq(first.moves_left, 1, "1 move left")
	assert_eq(session.moves_left(), 1, "1 move left")
	assert_eq(first.cells_after, _board([
		2, 2, 3, 2, 1,
		1, 2, 1, 4, 3,
		3, 4, 3, 2, 1,
		1, 2, 1, 5, 3]), "the board of 22.1")
	assert_eq(first.spawn_cells, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i], "the drops, column by column")
	assert_eq(first.spawn_values, _board([2, 2, 3]), "4, 4, 8")
	assert_eq(session.attempt().positions, PackedInt32Array([1, 1, 1, 0, 0]), "positions 1, 1, 1, 0, 0")
	assert_eq(first.drop_positions, PackedInt32Array([1, 1, 1, 0, 0]), "the result reports them")
	assert_eq(_next_all(), [[2, 8, 4], [8, 2, 4], [2, 4, 8], [2, 4, 8], [4, 2, 4]], "Next tiles after chain 1")
	assert_false(first.run_ends, "play goes on")
	assert_eq(recorder.names, PackedStringArray(["move_resolved", "status_changed"]), "an ordinary move: move_resolved, status_changed, no save")
	session.move_shown()
	assert_eq(recorder.names, PackedStringArray(["move_resolved", "status_changed"]), "move_shown() adds nothing on an ordinary move")
	assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "still playing")
	recorder.clear()
	var second: MoveResult = _commit(CHAIN_2)
	assert_true(second.accepted, "chain 2 commits")
	assert_eq(BF.n(second.points), 41, "sum 36 and bonus 5")
	assert_eq(BF.n(session.state.score), 85, "score 85")
	assert_eq(second.cells_after, _board([
		3, 1, 3, 2, 1,
		1, 3, 1, 4, 3,
		1, 5, 3, 2, 1,
		1, 2, 1, 5, 3]), "the board of 22.1 after chain 2")
	assert_eq(second.spawn_cells, [Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)] as Array[Vector2i], "the first tile of a column lands lowest")
	assert_eq(second.spawn_values, _board([1, 3, 3, 1]), "2, 8 then 8, 2")
	assert_eq(session.attempt().positions, PackedInt32Array([3, 3, 1, 0, 0]), "positions 3, 3, 1, 0, 0")
	assert_eq(_next_all()[0], [4, 2, 8], "column 0 reads 4, 2, 8")
	assert_eq(_next_all()[1], [4, 8, 2], "column 1 reads 4, 8, 2")
	assert_eq(session.moves_left(), 0, "0 moves left")
	assert_eq(session.attempt().status, WON, "won: the score equals the target")
	assert_true(second.run_ends, "run_ends is set on the move that ends the attempt")
	assert_false(second.offer_opens, "no offer")
	assert_eq(recorder.names, PackedStringArray(["move_resolved", "status_changed", "save_requested"]), "the winning move also asks for a save, once")
	assert_eq(recorder.ended.size(), 0, "challenge_ended waits for move_shown()")
	assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "the phase waits too")
	assert_true(session.is_waiting_for_view(), "waiting")
	recorder.clear()
	session.move_shown()
	assert_eq(recorder.names, PackedStringArray(["status_changed", "challenge_ended"]), "move_shown(): status_changed then challenge_ended")
	assert_eq(recorder.ended, [WON] as Array[int], "WON")
	assert_eq(session.phase(), ChallengeSession.Phase.ENDED, "ENDED")
	assert_false(session.can_start_chain(), "no more chains")
	assert_eq(recorder.count("run_ended"), 0, "never run_ended")
	assert_eq(recorder.count("offer_changed"), 0, "never offer_changed")
	session.move_shown()
	assert_eq(recorder.ended.size(), 1, "a second move_shown() does nothing")


func test_a_move_after_the_end_is_refused_not_now() -> void:
	_started(_chx(44))
	_commit(CHAIN_1)
	session.move_shown()
	assert_eq(session.attempt().status, WON, "won after the first chain with a move unused (CH5)")
	assert_eq(session.moves_left(), 1, "1 move unused")
	recorder.watch(session)
	var late: MoveResult = _commit(CHAIN_2)
	assert_eq(late.refusal, &"not_now", "refused")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")
	assert_eq(BF.n(session.state.score), 44, "score unchanged")


func test_a_win_asks_for_one_save_even_with_moves_left() -> void:
	_started(_chx(44))
	recorder.watch(session)
	_commit(CHAIN_1)
	assert_eq(recorder.count("save_requested"), 1, "one save on the winning move")
	session.move_shown()
	assert_eq(recorder.count("save_requested"), 1, "none from move_shown()")


# Losses (AT-195, CH2, CH3)

func test_ch2_target_90_loses_out_of_moves() -> void:
	_started(_chx(90))
	_commit(CHAIN_1)
	session.move_shown()
	recorder.watch(session)
	var second: MoveResult = _commit(CHAIN_2)
	assert_eq(BF.n(session.state.score), 85, "score 85")
	assert_eq(session.attempt().status, OUT_OF_MOVES, "lost: out of moves")
	assert_true(second.run_ends, "run_ends")
	assert_eq(recorder.names, PackedStringArray(["move_resolved", "status_changed"]), "no save_requested on a loss")
	session.move_shown()
	assert_eq(recorder.names, PackedStringArray(["move_resolved", "status_changed", "status_changed", "challenge_ended"]), "then status_changed and challenge_ended")
	assert_eq(recorder.ended, [OUT_OF_MOVES] as Array[int], "LOST_OUT_OF_MOVES")
	assert_eq(session.phase(), ChallengeSession.Phase.ENDED, "ENDED")


func test_ch3_no_valid_move_loses_with_a_move_left() -> void:
	_started(_chx_no_moves())
	recorder.watch(session)
	var chain: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3)]
	var result: MoveResult = _commit(chain)
	assert_true(result.accepted, "the pair commits")
	assert_eq(BF.n(session.state.score), 16, "score 16")
	assert_eq(F.v(result.result_value), 16, "result 16 on (1,3)")
	assert_eq(session.moves_left(), 1, "1 move left")
	assert_false(result.has_valid_move, "no valid move")
	var column_zero: Array = []
	for row: int in 4:
		column_zero.append(F.v(session.state.cells[row * 5]))
	assert_eq(column_zero, [8, 2, 8, 2], "column 0 reads 8, 2, 8, 2")
	assert_eq(session.attempt().status, NO_MOVES, "lost: no moves left")
	assert_true(result.run_ends, "run_ends")
	assert_false(result.offer_opens, "never an offer")
	assert_eq(recorder.names, PackedStringArray(["move_resolved", "status_changed"]), "no save_requested on a loss")
	session.move_shown()
	assert_eq(recorder.ended, [NO_MOVES] as Array[int], "LOST_NO_MOVES")
	assert_eq(recorder.count("offer_changed"), 0, "no offer_changed")
	assert_eq(recorder.count("run_ended"), 0, "no run_ended")
	assert_eq(session.phase(), ChallengeSession.Phase.ENDED, "ENDED")


func test_when_both_loss_reasons_hold_the_reason_is_out_of_moves() -> void:
	_started(_chx_no_moves(1))
	var chain: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3)]
	_commit(chain)
	assert_eq(session.moves_left(), 0, "no moves left")
	assert_false(CoreRules.has_valid_move(session.state.cells, session.state.score, session.config), "and no valid move")
	assert_eq(session.attempt().status, OUT_OF_MOVES, "Out of moves")


func test_a_chain_cancelled_at_one_tile_is_not_a_move() -> void:
	_started()
	recorder.watch(session)
	var one: Array[Vector2i] = [Vector2i(0, 3)]
	session.begin_drag()
	var result: MoveResult = session.commit_chain(one)
	assert_false(result.accepted, "refused")
	assert_eq(result.refusal, &"invalid_chain", "invalid_chain")
	assert_eq(session.moves_left(), 2, "moves left unchanged (CH6)")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")
	assert_false(session.is_dragging(), "the drag ended")
	assert_false(session.is_waiting_for_view(), "not waiting")
	var wrong: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	assert_eq(session.commit_chain(wrong).refusal, &"invalid_chain", "2 and 4 do not join")


func test_a_commit_while_the_move_shows_is_refused_not_now() -> void:
	_started()
	_commit(CHAIN_1)
	recorder.watch(session)
	var before: RunState = session.state.copy()
	var again: MoveResult = session.commit_chain(CHAIN_2)
	assert_eq(again.refusal, &"not_now", "not_now")
	assert_false(session.begin_drag(), "no drag")
	assert_true(session.state.equals(before), "nothing changed")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")


func test_a_commit_with_no_attempt_is_refused() -> void:
	var result: MoveResult = session.commit_chain(CHAIN_1)
	assert_eq(result.refusal, &"not_now", "not_now")
	assert_eq(session.phase(), ChallengeSession.Phase.NONE, "NONE")
	assert_false(session.begin_drag(), "no drag")


# Restart and leave (AT-198, CH4)

func test_ch4_restart_after_a_loss_gives_the_same_start() -> void:
	_started(_chx(90))
	_commit(CHAIN_1)
	session.move_shown()
	var first_drops: PackedInt64Array = _commit(CHAIN_2).spawn_values
	session.move_shown()
	assert_eq(session.phase(), ChallengeSession.Phase.ENDED, "lost")
	recorder.watch(session)
	session.restart()
	assert_eq(recorder.names, PackedStringArray(["run_started", "status_changed"]), "restart: run_started, status_changed")
	assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "playing again")
	assert_eq(BF.n(session.state.score), 0, "score 0")
	assert_eq(session.moves_left(), 2, "2 moves")
	assert_eq(session.attempt().positions, PackedInt32Array([0, 0, 0, 0, 0]), "positions 0")
	assert_eq(session.state.cells, ChallengeCatalog.test_def().cells, "the start board")
	assert_eq(BF.n(session.target()), 90, "the same target")
	assert_eq(_next_all(), [[4, 2, 8], [4, 8, 2], [8, 2, 4], [2, 4, 8], [4, 2, 4]], "the Next tiles are the start's")
	session.move_shown()
	_commit(CHAIN_1)
	session.move_shown()
	assert_eq(_commit(CHAIN_2).spawn_values, first_drops, "the same drops come in the same order")


func test_restart_mid_attempt_and_while_the_board_shows() -> void:
	_started()
	_commit(CHAIN_1)
	session.restart()
	assert_eq(session.moves_left(), 2, "back at the start")
	assert_true(session.is_waiting_for_view(), "waiting for the view like a start")
	assert_false(session.is_dragging(), "no drag")
	session.move_shown()
	assert_true(_commit(CHAIN_1).accepted, "the same first chain works again")


func test_restart_with_no_attempt_does_nothing() -> void:
	recorder.watch(session)
	session.restart()
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")
	assert_eq(session.phase(), ChallengeSession.Phase.NONE, "NONE")


func test_leave_drops_the_attempt_quietly() -> void:
	_started()
	_commit(CHAIN_1)
	session.move_shown()
	recorder.watch(session)
	session.leave()
	assert_eq(recorder.names, PackedStringArray(), "no signal")
	assert_eq(session.phase(), ChallengeSession.Phase.NONE, "NONE")
	assert_null(session.definition(), "no definition")
	assert_null(session.attempt(), "no attempt")
	assert_eq(session.moves_left(), 0, "0 moves")
	assert_true(session.target().is_zero(), "target 0")
	assert_eq(session.next_tiles(0).size(), 0, "no Next tiles")
	assert_false(session.is_run_in_progress(), "no run in progress")
	assert_eq(session.commit_chain(CHAIN_1).refusal, &"not_now", "no move")
	session.restart()
	assert_eq(session.phase(), ChallengeSession.Phase.NONE, "restart after leave does nothing")
	session.leave()
	assert_eq(recorder.names, PackedStringArray(), "leave twice is quiet")


func test_leave_cancels_a_drag_and_a_wait_for_the_view() -> void:
	_started()
	session.begin_drag()
	_commit(CHAIN_1)
	session.begin_drag()
	session.leave()
	assert_false(session.is_dragging(), "no drag")
	assert_false(session.is_waiting_for_view(), "not waiting")


func test_a_new_challenge_after_a_win_and_after_leaving() -> void:
	_started(_chx(44))
	_commit(CHAIN_1)
	session.move_shown()
	assert_eq(session.phase(), ChallengeSession.Phase.ENDED, "won")
	_started(_chx(90))
	assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "a next challenge plays")
	assert_eq(BF.n(session.target()), 90, "its target")
	session.leave()
	_started()
	assert_eq(session.moves_left(), 2, "and again after leaving")


func test_a_challenge_with_other_rows_changes_the_boards_shape() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	var tall: ChallengeDef = ChallengeDef.new()
	tall.moves = 3
	tall.target = F.big(100)
	tall.rows = 6
	tall.cells = PackedInt64Array([
		1, 2, 1, 2, 1,
		2, 1, 2, 1, 2,
		1, 2, 1, 2, 1,
		2, 1, 2, 1, 2,
		1, 2, 1, 2, 1,
		2, 2, 1, 2, 1])
	tall.queues = def.queues
	assert_true(tall.is_valid(), "the second definition is valid")
	_started(def)
	assert_eq(session.config.rows, 4, "4 rows")
	_started(tall)
	assert_eq(session.config.rows, 6, "6 rows")
	assert_eq(session.state.cells.size(), 30, "30 cells")
	assert_eq(_next_all()[0].size(), 3, "three Next tiles")


# No boosters, no stars, no records, no random numbers (AT-196)

func test_every_booster_call_is_refused_and_changes_nothing() -> void:
	_started()
	recorder.watch(session)
	var before: RunState = session.state.copy()
	for id: StringName in BoosterRules.ALL:
		assert_null(session.press_booster(id), "%s is refused" % id)
	assert_null(session.tap_cell(Vector2i(0, 0)), "a tap is refused")
	session.cancel_targeting()
	session.end_run()
	assert_true(session.state.equals(before), "the state is unchanged")
	assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "still PLAYING")
	assert_eq(session.targeting_booster(), &"", "no targeting")
	assert_eq(session.booster_statuses().size(), 0, "no booster statuses")
	assert_eq(session.stars(), 0, "no stars")
	assert_eq(session.free_held(), 0, "no free booster")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")
	assert_true(session.can_start_chain(), "the board is still playable")


func test_new_run_resume_and_suspend_do_nothing() -> void:
	_started()
	_commit(CHAIN_1)
	session.move_shown()
	recorder.watch(session)
	var before: RunState = session.state.copy()
	session.start_new_run()
	session.resume(RunState.create(F.board_d(), F.big(10)))
	assert_null(session.suspend(), "suspend gives null")
	assert_true(session.state.equals(before), "the attempt is unchanged")
	assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "PLAYING")
	assert_eq(session.moves_left(), 1, "moves left")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")


func test_at_196_a_challenge_has_no_clearing_stars_records_or_random_numbers() -> void:
	var records: Records = F.records(100, 256)
	var kept: Records = records
	session = ChallengeSession.new(null, null, records)
	session.rng.set_seed(5)
	var rng_state: int = session.rng.get_state()
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.cells = F.changed_exponents(def.cells, {Vector2i(0, 3): 10, Vector2i(1, 3): 10})
	def.target = F.big(5000)
	session.start_challenge(def)
	session.move_shown()
	recorder.watch(session)
	var pair: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3)]
	var result: MoveResult = _commit(pair)
	assert_true(result.accepted, "the pair commits")
	assert_eq(BF.n(result.points), 2048, "2,048 points, no bonus for a pair")
	assert_eq(F.v(session.state.cells[CoreRules.index_of(Vector2i(1, 3), 5)]), 2048, "2048 on (1,3)")
	assert_true(result.cleared_small.is_empty(), "no small tile cleared")
	assert_true(result.notice_values.is_empty(), "no clear notice")
	assert_eq([result.stars_earned, result.free_earned, result.chain_stars_earned, result.chain_free_earned], [0, 0, 0, 0], "no star, no free booster")
	assert_eq(session.stars(), 0, "stars 0")
	assert_eq(BF.count(session.state.cells, 2) >= 6, true, "the six 2s of Board X are still there")
	assert_eq(session.rng.get_state(), rng_state, "the random generator was not used")
	assert_eq(BF.n(kept.best_score), 100, "the handed records: Best Score unchanged")
	assert_eq(F.v(kept.best_tile), 256, "Best Tile unchanged")
	assert_eq(BF.n(session.records.best_score), 0, "the session's own records are private and untouched")
	assert_false(session.records == kept, "the records argument is not used")
	assert_eq(session.state.snapshot_cells.size(), 0, "no Undo snapshot")


func test_play_never_uses_the_random_generator_start_to_win() -> void:
	var rng_state: int = session.rng.get_state()
	_started()
	_commit(CHAIN_1)
	session.move_shown()
	_commit(CHAIN_2)
	session.move_shown()
	session.restart()
	session.leave()
	assert_eq(session.rng.get_state(), rng_state, "the generator state never changed")


# The chain reward (AT-201, DR8)

func _eights_def(length_of_fours: int) -> ChallengeDef:
	var def: ChallengeDef = ChallengeDef.new()
	def.moves = 3
	def.target = F.big(1000)
	def.rows = 4
	var cells: PackedInt64Array = PackedInt64Array([1, 3, 1, 3, 1, 3, 1, 3, 1, 3, 1, 3, 1, 3, 1, 3, 1, 3, 1, 3])
	var path: Array[Vector2i] = F.snake_from_top(20)
	for position: int in length_of_fours:
		var exponent: int = 2 if position < 8 else 3
		cells[CoreRules.index_of(path[position], 5)] = exponent
	def.cells = cells
	def.queues = ChallengeCatalog.test_def().queues
	return def


func test_at_201_eight_fours_score_37_with_no_star() -> void:
	_started(_eights_def(8))
	var chain: Array[Vector2i] = F.snake_from_top(8)
	var shown: ChainReward = session.chain_reward(chain)
	assert_eq([shown.level, BF.n(shown.bonus), BF.n(shown.points)], [2, 5, 37], "Great +5, points 37")
	assert_false(shown.star, "no star mark")
	assert_false(shown.free_booster, "no free booster mark")
	var result: MoveResult = _commit(chain)
	assert_true(result.accepted, "commits")
	assert_eq(BF.n(session.state.score), 37, "score 37 (sum 32, bonus 5)")
	assert_eq([result.reward.level, result.reward.star, result.reward.free_booster], [2, false, false], "level 2, no star")
	assert_eq([result.stars_earned, result.free_earned, result.chain_stars_earned, result.chain_free_earned], [0, 0, 0, 0], "no stars at all")
	assert_eq(session.state.chain_stars, 0, "no chain star")
	assert_eq(session.stars(), 0, "stars 0")


func test_the_16_tile_mark_is_false_in_a_challenge_too() -> void:
	_started(_eights_def(16))
	var shown: ChainReward = session.chain_reward(F.snake_from_top(16))
	assert_not_null(shown, "the chain joins")
	assert_eq(shown.level, 4, "Amazing")
	assert_false(shown.star, "no star")
	assert_false(shown.free_booster, "no free booster")


func test_chain_reward_with_no_attempt_or_a_bad_list_is_null() -> void:
	assert_null(session.chain_reward(CHAIN_1), "no attempt")
	_started()
	assert_null(session.chain_reward([Vector2i(0, 0)] as Array[Vector2i]), "one tile")
	assert_null(session.chain_reward([Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i]), "2 and 4 do not join")
	var reward: ChainReward = session.chain_reward(CHAIN_1)
	assert_eq([reward.level, BF.n(reward.bonus), BF.n(reward.points)], [1, 4, 44], "CHX chain 1: Nice +4, points 44")
	assert_eq(F.v(session.preview_value(CHAIN_1)), 32, "the preview is 32")
	assert_eq(session.joinable_cells([Vector2i(0, 3)] as Array[Vector2i]).size() > 0, true, "the joinable highlight works")


# The base config is not changed

func test_the_given_config_is_never_changed() -> void:
	var base: GameConfig = GameConfig.new()
	session = ChallengeSession.new(base)
	_started()
	assert_eq(base.rows, 8, "the base config keeps its rows")
	assert_eq(session.config.rows, 4, "the session's config has the challenge's")
	assert_true(session.config != base, "a copy")

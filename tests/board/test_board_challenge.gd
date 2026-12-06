extends "res://tests/base_test.gd"
## A ChallengeSession through the board (docs/ARCHITECTURE.md 18.2 and 18.6,
## GDD 22.1 and 22.2): other row counts, drops from spawn_cells, no
## targeting, the show gate and challenge_ended after the last move is shown.

const BF := preload("res://tests/board/board_fixtures.gd")
const ROWS6: int = 6

var rig: BF.Rig = null
var _results: Array[MoveResult] = []
var _ended: Array[int] = []


func after_each() -> void:
	if rig != null:
		rig.free_all()


func _on_resolved(result: MoveResult) -> void:
	_results.append(result)


func _on_ended(status: ChallengeState.Status) -> void:
	_ended.append(status)


func _watch() -> void:
	rig.session.move_resolved.connect(_on_resolved)
	(rig.session as ChallengeSession).challenge_ended.connect(_on_ended)


func _chx_rig(durations: Dictionary[StringName, float] = {}) -> void:
	rig = BF.challenge_rig(ChallengeCatalog.test_def(), durations)
	_watch()


## A 5 by 6 challenge: one move, a pair of 2s on the bottom row reaches 4.
func _def6() -> ChallengeDef:
	var def: ChallengeDef = ChallengeDef.new()
	def.moves = 1
	def.target = BigNum.from_int(4)
	def.columns = 5
	def.rows = ROWS6
	def.cells = PackedInt64Array()
	for row: int in ROWS6:
		for column: int in 5:
			def.cells.append(2 + ((column + 2 * row) % 3))
	def.cells[5 * 5 + 0] = 1
	def.cells[5 * 5 + 1] = 1
	for column: int in 5:
		def.queues.append(PackedInt64Array([2, 3, 4]))
	return def


func _line(index: int) -> Array[Vector2i]:
	return ChallengeCatalog.test_def().line_chain(index)


func test_the_start_board_is_shown_from_spawn_cells() -> void:
	_chx_rig()
	assert_eq(rig.view().setup_rows, 4, "the view has the challenge's 4 rows")
	assert_eq(rig.view().spawns.size(), 1, "the start board spawned once")
	assert_eq((rig.view().spawns[0][0] as Array).size(), 20, "every cell is a spawn")
	assert_eq(rig.view().boards.back(), rig.session.state.cells, "and the board is shown")
	assert_false(rig.board.is_animating(), "at rest")


func test_both_chx_chains_commit_by_pointer_events_and_the_attempt_ends() -> void:
	_chx_rig()
	rig.forget()
	rig.play(_line(0))
	assert_eq(_results.size(), 1, "the first chain committed")
	assert_true(_results[0].accepted, "accepted")
	assert_false(rig.board.is_animating(), "shown")
	assert_eq(_ended.size(), 0, "one move is left")
	assert_eq(rig.view().spawns.size(), 1, "the drops played")
	assert_eq(rig.view().spawns[0][0], _results[0].spawn_cells, "from spawn_cells, in the order given")
	assert_eq(rig.view().spawns[0][1], _results[0].spawn_values, "with their values")
	assert_false(_results[0].spawn_cells.is_empty(), "there were drops")
	rig.play(_line(1))
	assert_eq(_results.size(), 2, "the second chain committed")
	assert_eq(rig.view().spawns[1][0], _results[1].spawn_cells, "its drops too")
	assert_eq(_ended, [ChallengeState.Status.WON] as Array[int], "challenge_ended: won, after the last move was shown")
	assert_eq(rig.finished, 2, "two moves shown")


func test_challenge_ended_comes_after_animation_finished() -> void:
	_chx_rig({&"play_merge": 0.3, &"play_fall": 0.2})
	rig.forget()
	rig.play(_line(0))
	rig.settle()
	rig.play(_line(1))
	assert_eq(_ended.size(), 0, "not while the last move plays")
	assert_true(rig.board.is_animating(), "it plays")
	rig.settle()
	assert_eq(_ended.size(), 1, "once it was shown")
	assert_eq(rig.move_signals, PackedStringArray(["started", "finished", "started", "finished"]), "each move began and finished")


func test_taps_do_nothing_as_targeting() -> void:
	_chx_rig()
	rig.forget()
	var before: PackedInt64Array = rig.session.state.cells.duplicate()
	assert_null(rig.session.press_booster(BoosterRules.HAMMER), "no booster")
	rig.tap(Vector2i(2, 2))
	rig.tap(Vector2i(0, 0))
	assert_eq(_results.size(), 0, "no move")
	assert_eq(rig.session.state.cells, before, "the board is unchanged")
	assert_eq(rig.view().targeting.size(), 0, "the view never showed targeting")
	assert_eq(rig.view().pressed.size(), 0, "and no press")


func test_the_hit_test_uses_the_challenges_rows() -> void:
	_chx_rig()
	rig.down(Vector2i(0, 4))
	assert_eq(rig.view().chain, [] as Array[Vector2i], "row 4 does not exist on a 4 row board")
	rig.move(Vector2i(0, 3))
	assert_eq(rig.view().chain, [Vector2i(0, 3)] as Array[Vector2i], "row 3 is the last row")
	rig.up(Vector2i(0, 3))
	assert_eq(_results.size(), 0, "a single tile commits nothing")


func test_a_six_row_board_plays() -> void:
	var def: ChallengeDef = _def6()
	assert_true(def.is_valid(), "setup: the 6 row challenge is valid")
	rig = BF.challenge_rig(def)
	_watch()
	assert_eq(rig.view().setup_rows, ROWS6, "the view has 6 rows")
	assert_eq((rig.view().spawns[0][0] as Array).size(), 30, "30 cells spawned")
	rig.forget()
	rig.down(Vector2i(0, 4))
	assert_eq(rig.view().chain.size(), 1, "row 4 is on the board now")
	rig.move(Vector2i(0, 6))
	assert_eq(rig.view().chain.size(), 1, "row 6 is still off the board")
	rig.up(Vector2i(0, 4))
	rig.play([Vector2i(0, 5), Vector2i(1, 5)])
	assert_eq(_results.size(), 1, "the pair committed")
	assert_eq(rig.view().spawns[0][0], _results[0].spawn_cells, "drops from spawn_cells")
	assert_eq(_ended, [ChallengeState.Status.WON] as Array[int], "won")


func test_a_held_gate_holds_a_challenge_move() -> void:
	_chx_rig()
	var open: Array[bool] = [false]
	rig.board.set_show_gate(func() -> bool: return open[0])
	rig.forget()
	rig.play(_line(0))
	assert_true(rig.board.is_waiting_for_save(), "the move waits")
	assert_true(rig.board.is_animating(), "input is closed")
	assert_eq(rig.view().effects, PackedStringArray(), "nothing reached the view")
	var calls: int = rig.view().chain_calls
	rig.tap(Vector2i(0, 0))
	assert_eq(rig.view().chain_calls, calls, "no drag starts meanwhile")
	open[0] = true
	rig.board._check_gate()
	assert_false(rig.board.is_animating(), "the gate opened and the move showed")
	assert_eq(rig.move_signals, PackedStringArray(["started", "finished"]), "once")


func test_the_winning_move_waits_for_its_save_and_ends_after() -> void:
	_chx_rig()
	var open: Array[bool] = [true]
	rig.board.set_show_gate(func() -> bool: return open[0])
	rig.play(_line(0))
	rig.board._check_gate()
	open[0] = false
	rig.play(_line(1))
	rig.board._check_gate()
	assert_true(rig.board.is_waiting_for_save(), "the winning move waits")
	assert_eq(_ended.size(), 0, "not ended while held")
	open[0] = true
	rig.board._check_gate()
	assert_eq(_ended, [ChallengeState.Status.WON] as Array[int], "ended once the move was shown")


func test_restart_cuts_and_shows_the_start_board_again() -> void:
	_chx_rig()
	rig.play(_line(0))
	rig.view().clear_log()
	(rig.session as ChallengeSession).restart()
	assert_eq(rig.view().cuts, 1, "the new attempt cuts a reward")
	assert_eq(rig.view().spawns.size(), 1, "and spawns the start board")

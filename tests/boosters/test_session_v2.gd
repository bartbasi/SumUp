extends "res://tests/base_test.gd"
## GameSession in version 2 (docs/ARCHITECTURE.md 18.2): chain_reward for the
## DR1 to DR8 rows of GDD 11.7 (TH26), stars() as S (D-50), the peak score in
## the RunSummary and on resume (D-51), and suspend() with resume() giving the
## same run back (D-56, NV1, AT-212).

const F := preload("res://tests/core/core_fixtures.gd")
const BF := preload("res://tests/boosters/booster_fixtures.gd")

var config: GameConfig
var recorder: BF.Recorder


func before_each() -> void:
	config = GameConfig.new()
	recorder = BF.Recorder.new()


## Board D (no pair) with the snake path from the top set to these exponents.
func _board_with(exponents: Array) -> PackedInt64Array:
	var board: PackedInt64Array = F.board_d()
	var path: Array[Vector2i] = F.snake_from_top(exponents.size())
	for position: int in exponents.size():
		board[CoreRules.index_of(path[position], F.COLUMNS)] = exponents[position]
	return board


func _session_on(exponents: Array, score: int = 0) -> GameSession:
	return BF.ready_session(RunState.create(_board_with(exponents), F.big(score)))


func _repeat(exponent: int, count: int) -> Array:
	var list: Array = []
	for each: int in count:
		list.append(exponent)
	return list


func _path(count: int) -> Array[Vector2i]:
	return F.snake_from_top(count)


# chain_reward (TH26, DR1 to DR8)

func test_dr1_a_three_tile_chain_shows_nothing_extra() -> void:
	var session: GameSession = _session_on([1, 1, 2])
	var reward: ChainReward = session.chain_reward(_path(3))
	assert_not_null(reward, "a reward object for 3 tiles")
	assert_eq([reward.level, reward.mix, reward.length, reward.star, reward.free_booster], [0, 0, 3, false, false], "level 0, no Mix, no marks")
	assert_eq(BF.n(reward.bonus), 0, "no bonus")
	assert_eq(BF.n(reward.points), 8, "points 8")
	assert_eq(F.v(session.preview_value(_path(3))), 8, "the preview stays 8")


func test_dr2_four_tiles_with_three_values() -> void:
	var session: GameSession = _session_on([1, 1, 2, 3])
	var reward: ChainReward = session.chain_reward(_path(4))
	assert_eq([reward.level, reward.mix, reward.star, reward.free_booster], [1, 3, false, false], "Nice, Mix of 3")
	assert_eq(BF.n(reward.bonus), 2, "+2")
	assert_eq(BF.n(reward.points), 18, "points 18")
	assert_eq(F.v(session.preview_value(_path(4))), 16, "the preview shows 16")


func test_dr3_and_dr4_five_tiles_then_back_onto_the_chain() -> void:
	var session: GameSession = _session_on([1, 1, 2, 3, 4])
	var five: ChainReward = session.chain_reward(_path(5))
	assert_eq([five.level, five.mix, BF.n(five.bonus), BF.n(five.points)], [1, 4, 6, 38], "Nice +6, Mix of 4, points 38")
	assert_eq(F.v(session.preview_value(_path(5))), 32, "the preview shows 32")
	var back_to_four: ChainReward = session.chain_reward(_path(4))
	assert_eq([back_to_four.level, back_to_four.mix, BF.n(back_to_four.bonus)], [1, 3, 2], "back to the DR2 view")
	var back_to_three: ChainReward = session.chain_reward(_path(3))
	assert_eq([back_to_three.level, back_to_three.mix], [0, 0], "back onto the 4: no word and no Mix")
	assert_eq(F.v(session.preview_value(_path(3))), 8, "just the preview 8")
	assert_null(session.chain_reward(_path(1)), "one tile: nothing")
	assert_null(session.chain_reward(_path(0)), "no tiles: nothing")


func test_dr5_eight_fours_earn_a_star() -> void:
	var session: GameSession = _session_on(_repeat(2, 8))
	var reward: ChainReward = session.chain_reward(_path(8))
	assert_eq([reward.level, reward.mix, BF.n(reward.bonus), BF.n(reward.points), reward.star, reward.free_booster], [2, 0, 5, 37, true, false], "Great +5 and the star mark")
	var seven: ChainReward = session.chain_reward(_path(7))
	assert_false(seven.star, "7 tiles: no star mark")


func test_dr6_sixteen_tiles_earn_a_star_and_a_free_booster() -> void:
	var session: GameSession = _session_on(_repeat(2, 8) + _repeat(3, 8))
	var reward: ChainReward = session.chain_reward(_path(16))
	assert_eq([reward.level, BF.n(reward.bonus), BF.n(reward.points), reward.star, reward.free_booster], [4, 22, 118, true, true], "Amazing +22, both marks")
	assert_false(session.chain_reward(_path(15)).free_booster, "15 tiles: no free booster mark")


func test_dr7_twenty_tiles_of_the_cb8_chain() -> void:
	var session: GameSession = _session_on(_repeat(53, 4) + _repeat(54, 6) + _repeat(55, 6) + _repeat(56, 4))
	var reward: ChainReward = session.chain_reward(_path(20))
	assert_not_null(reward, "the chain joins")
	assert_eq([reward.level, reward.mix, reward.star, reward.free_booster], [5, 4, true, true], "Incredible, Mix of 4, both marks")
	assert_eq(reward.bonus.to_decimal(), "220496237756059484", "the bonus of CB8")
	assert_eq(reward.points.to_decimal(), "869014584097410908", "the points of CB8")


func test_dr8_the_same_chain_in_a_challenge_has_no_star_mark() -> void:
	# The standard game's session says star for eight 4s; ChallengeSession.chain_reward does not (see test_challenge_session.gd).
	var session: GameSession = _session_on(_repeat(2, 8))
	assert_true(session.chain_reward(_path(8)).star, "the standard game marks it")
	assert_false(session.is_challenge(), "a GameSession is not a challenge")


func test_chain_reward_is_null_for_a_list_the_joining_rule_would_not_build() -> void:
	var session: GameSession = _session_on([1, 2, 3, 4])
	assert_null(session.chain_reward(_path(4)), "1, 2, 3, 4 is not a chain: the first two differ")
	var gap: Array[Vector2i] = [Vector2i(0, 0), Vector2i(4, 4)]
	assert_null(session.chain_reward(gap), "cells that do not touch")
	var twice: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 0)]
	var session_pair: GameSession = _session_on([1, 1])
	assert_null(session_pair.chain_reward(twice), "a cell used twice")


func test_chain_reward_reads_nothing_and_changes_nothing() -> void:
	var session: GameSession = _session_on(_repeat(2, 8))
	var before: RunState = session.state.copy()
	recorder.watch(session)
	session.chain_reward(_path(8))
	assert_true(session.state.equals(before), "the run is unchanged")
	assert_eq(recorder.names, PackedStringArray(), "no signal")


func test_the_chain_star_cap_clears_the_marks() -> void:
	var state: RunState = RunState.create(_board_with(_repeat(2, 16)), F.big(0), PackedInt64Array(), null, 0, 5, 0, null, config.chain_stars_max, 0)
	state.free_used = CoreRules.free_earned_total(state, config)
	var session: GameSession = BF.ready_session(state)
	var reward: ChainReward = session.chain_reward(_path(16))
	assert_false(reward.star, "no star at the cap")
	assert_false(reward.free_booster, "and no free booster")
	assert_eq(reward.level, 4, "the word stays")


func test_the_committed_reward_matches_the_one_shown_before_the_lift() -> void:
	var session: GameSession = _session_on(_repeat(2, 16))
	var shown: ChainReward = session.chain_reward(_path(16))
	session.begin_drag()
	var result: MoveResult = session.commit_chain(_path(16))
	assert_true(result.accepted, "commits")
	assert_eq([result.reward.level, result.reward.star, result.reward.free_booster, BF.n(result.points)], [shown.level, shown.star, shown.free_booster, BF.n(shown.points)], "the same reward")
	assert_eq([result.chain_stars_earned, result.chain_free_earned], [1, 1], "and what it earned")


# stars() and the summary

func test_stars_is_the_d50_total() -> void:
	var state: RunState = RunState.create(F.board_d(), F.big(10), PackedInt64Array(), null, F.e(4096), 5, 0, null, 3, 0)
	var session: GameSession = BF.ready_session(state)
	assert_eq(session.stars(), 5, "2 D-45 stars plus 3 chain stars")
	assert_eq(session.free_held(), 1, "5 divided by 3 is 1 earned")


func test_the_summary_carries_the_peak_score() -> void:
	var state: RunState = RunState.create(BF.board_d1024(), F.big(5000), PackedInt64Array(), null, 0, 5, 0, null, 0, 0, F.big(9000))
	var session: GameSession = BF.ready_session(state)
	recorder.watch(session)
	assert_true(session.is_offer_open(), "the offer is open")
	session.end_run()
	assert_eq(recorder.summaries.size(), 1, "the run ended")
	assert_eq(BF.n(recorder.summaries[0].peak_score), 9000, "the peak, not the score")
	assert_eq(BF.n(recorder.summaries[0].final_score), 5000, "the final score")
	assert_eq(recorder.summaries[0].stars, session.stars(), "the stars are S")


func test_resume_gives_a_state_with_no_peak_its_score() -> void:
	var state: RunState = RunState.create(F.board_d(), F.big(700))
	state.peak_score = null
	var session: GameSession = BF.ready_session(state)
	assert_eq(BF.n(session.state.peak_score), 700, "the peak is the score")
	assert_eq(BF.n(session.records.best_score), 700, "Best Score follows")


func test_resume_never_leaves_the_peak_below_the_score() -> void:
	var state: RunState = RunState.create(F.board_d(), F.big(700))
	state.peak_score = F.big(10)
	var session: GameSession = BF.ready_session(state)
	assert_eq(BF.n(session.state.peak_score), 700, "raised to the score")


func test_resume_keeps_a_peak_above_the_score() -> void:
	var state: RunState = RunState.create(F.board_d(), F.big(700), PackedInt64Array(), null, 0, 5, 0, null, 0, 0, F.big(900))
	var session: GameSession = BF.ready_session(state)
	assert_eq(BF.n(session.state.peak_score), 900, "kept")
	assert_eq(BF.n(session.records.best_score), 900, "Best Score takes the larger of Best Score and the peak (15.1)")


# suspend() and resume() (NV1, AT-212)

## NV1: score 12,400, Undo enabled, free boosters held, 3 or more stars.
func _nv1_session() -> GameSession:
	var board: PackedInt64Array = BF.snapshot_board()
	var state: RunState = RunState.create(board, F.big(12400), BF.snapshot_board(), F.big(44), F.e(16384), 5, 0, null, 1, 0, F.big(12500), 1, 0)
	var session: GameSession = BF.ready_session(state)
	return session


func test_nv1_suspend_then_resume_gives_the_same_run() -> void:
	var session: GameSession = _nv1_session()
	var before: RunState = session.state.copy()
	var free_before: Array[StringName] = BF.free_ids(session)
	var usable_before: Array[StringName] = BF.usable_ids(session)
	var undo_cost: int = BF.price(BoosterRules.UNDO, session.state, session.config)
	assert_true(session.free_held() >= 1, "a free booster is held")
	assert_true(session.stars() >= 3, "3 or more stars")
	recorder.watch(session)
	var held: RunState = session.suspend()
	assert_not_null(held, "the run comes back")
	assert_true(held.equals(before), "it is a copy of the run")
	assert_eq(session.phase(), GameSession.Phase.NONE, "phase NONE")
	assert_false(session.is_run_in_progress(), "no run in progress")
	assert_eq(BF.n(session.state.score), 0, "an empty state")
	assert_true(session.state.cells.is_empty(), "with no board")
	assert_eq(recorder.names, PackedStringArray(["status_changed"]), "only status_changed, never save_requested")
	assert_eq(session.stars(), 0, "no stars read from the empty state")
	session.resume(held)
	session.move_shown()
	assert_true(session.state.equals(before), "the same run, field by field")
	assert_eq(BF.free_ids(session), free_before, "every booster reads Free as before")
	assert_eq(BF.usable_ids(session), usable_before, "the same boosters usable")
	assert_eq(BF.price(BoosterRules.UNDO, session.state, session.config), undo_cost, "Undo at the same cost")
	assert_true(session.state.has_snapshot(), "Undo still has its snapshot")
	assert_eq(session.phase(), GameSession.Phase.PLAYING, "playing")


func test_suspend_returns_a_copy_that_shares_nothing() -> void:
	var session: GameSession = _nv1_session()
	var held: RunState = session.suspend()
	var board: PackedInt64Array = held.cells.duplicate()
	held.cells[0] = 7
	held.snapshot_cells[0] = 7
	session.resume(held)
	assert_ne(session.state.cells[0], board[0], "the session resumed what it was given")
	var other: RunState = _nv1_session().state
	assert_ne(other.cells[0], 7, "and nothing else was changed")


func test_suspend_with_no_run_returns_null() -> void:
	var session: GameSession = GameSession.new()
	recorder.watch(session)
	assert_null(session.suspend(), "no run")
	assert_eq(recorder.names, PackedStringArray(), "nothing emitted")
	assert_eq(session.phase(), GameSession.Phase.NONE, "still NONE")


func test_suspend_after_the_run_ended_returns_null() -> void:
	var session: GameSession = BF.ready_session(F.state(BF.board_d1024(), 5000))
	session.end_run()
	assert_eq(session.phase(), GameSession.Phase.ENDED, "ended")
	assert_null(session.suspend(), "an ended run is not held")
	assert_eq(session.phase(), GameSession.Phase.ENDED, "and stays ended")


func test_suspend_during_targeting_drops_the_targeting_and_charges_nothing() -> void:
	var session: GameSession = _nv1_session()
	var before: RunState = session.state.copy()
	assert_null(session.press_booster(BoosterRules.HAMMER), "enters targeting")
	assert_eq(session.phase(), GameSession.Phase.TARGETING, "targeting")
	recorder.watch(session)
	var held: RunState = session.suspend()
	assert_true(held.equals(before), "nothing charged, no free booster used")
	assert_eq(recorder.names, PackedStringArray(["targeting_changed", "status_changed"]), "targeting ended, then status_changed")
	assert_eq(recorder.targeting[0], [&"", BF.NO_CELL], "targeting ended")
	assert_eq(session.targeting_booster(), &"", "no targeting")
	session.resume(held)
	session.move_shown()
	assert_eq(session.phase(), GameSession.Phase.PLAYING, "playing, the targeting was not restored")
	assert_eq(session.targeting_booster(), &"", "still none")


func test_suspend_in_the_offer_closes_it_and_resume_opens_it_again() -> void:
	var state: RunState = RunState.create(BF.board_d1024(), F.big(5000))
	var session: GameSession = BF.ready_session(state)
	assert_true(session.is_offer_open(), "the offer is open")
	var before: RunState = session.state.copy()
	recorder.watch(session)
	var held: RunState = session.suspend()
	assert_eq(recorder.names, PackedStringArray(["offer_changed", "status_changed"]), "the offer closes, then status_changed")
	assert_eq(recorder.offers[0], [false, &""], "closed")
	assert_false(session.is_offer_open(), "closed")
	session.resume(held)
	session.move_shown()
	assert_true(session.is_offer_open(), "the move check opens it again (GO7)")
	assert_true(session.state.equals(before), "the same run")


func test_suspend_cancels_a_drag_and_a_wait_for_the_view() -> void:
	var session: GameSession = _session_on(_repeat(2, 4), 10)
	session.begin_drag()
	assert_true(session.is_dragging(), "dragging")
	var held: RunState = session.suspend()
	assert_false(session.is_dragging(), "the drag is gone")
	assert_false(session.is_waiting_for_view(), "not waiting")
	assert_not_null(held, "held")
	session.resume(held)
	assert_true(session.is_waiting_for_view(), "resume waits for the view like a launch")
	session.move_shown()
	assert_true(session.can_start_chain(), "play goes on")


func test_suspend_then_start_new_run_works() -> void:
	var session: GameSession = _nv1_session()
	session.suspend()
	session.start_new_run()
	session.move_shown()
	assert_eq(session.phase(), GameSession.Phase.PLAYING, "a new run plays")
	assert_eq(BF.n(session.state.score), 0, "from 0")

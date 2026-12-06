extends "res://tests/base_test.gd"
## Undo and the chain stars (GDD 11.8, D-50, 13.7, 13.9): the examples CS8 to
## CS12 (AT-181, AT-182), undo and redo never farming a star or a free
## booster, the held count never below zero, a spent free booster staying
## spent, and BoosterRules.charge, usability, apply and the bar's Free flag
## agreeing on whether an Undo is free.

const F := preload("res://tests/core/core_fixtures.gd")
const BF := preload("res://tests/boosters/booster_fixtures.gd")
const USABLE: BoosterStatus.Usability = BoosterStatus.Usability.USABLE

var config: GameConfig


func before_each() -> void:
	config = GameConfig.new()


## Board A2 (all 2s) with the given run highest tile (a value) and counts.
func _a2(run_highest: int, chain_stars: int = 0, chain_free: int = 0, used: int = 0, score: int = 100000) -> RunState:
	return RunState.create(F.board_all(2), F.big(score), PackedInt64Array(), null, F.e(run_highest), 5, used, null, chain_stars, chain_free)


## Scripted spawn 2 for every spawn a test will need.
func _rng(seed_value: int = 1) -> RunRandom:
	var rng: RunRandom = F.seeded(seed_value)
	var values: PackedInt64Array = PackedInt64Array()
	values.resize(4000)
	values.fill(1)
	rng.script_spawns(values)
	return rng


func _commit(state: RunState, records: Records, length: int, rng: RunRandom) -> MoveResult:
	return RunRules.commit_chain(state, records, F.snake_from_top(length), rng, config)


func _undo(state: RunState, records: Records, rng: RunRandom) -> MoveResult:
	return BoosterRules.apply(BoosterRules.UNDO, state, records, BF.no_targets(), rng, config)


func _totals(state: RunState) -> Array[int]:
	var totals: Array[int] = [state.chain_stars, state.chain_free, CoreRules.total_stars(state, config), CoreRules.free_earned_total(state, config), state.free_used, CoreRules.free_held(state, config)]
	return totals


## The three answers about an Undo must agree: charge() is zero exactly when the
## apply() that follows reports a free booster used, and usability matches.
func _undo_and_check(state: RunState, records: Records, rng: RunRandom, expect_free: bool) -> MoveResult:
	var charge: BigNum = BoosterRules.charge(BoosterRules.UNDO, state, config)
	assert_eq(charge.is_zero(), expect_free, "charge() says free: %s" % expect_free)
	var held_before: int = CoreRules.free_held(state, config)
	var score_before: BigNum = state.score
	var result: MoveResult = _undo(state, records, rng)
	assert_true(result.accepted, "Undo accepted")
	assert_eq(result.free_used, expect_free, "apply() reports free_used %s" % expect_free)
	assert_true(result.cost.equals(charge), "apply() charged what charge() said")
	assert_eq(result.stars_earned, 0, "an Undo earns no star")
	assert_eq(result.free_earned, 0, "an Undo earns no free booster")
	assert_eq(result.chain_stars_earned, 0, "an Undo earns no chain star")
	assert_true(CoreRules.free_held(state, config) <= held_before, "Undo never raises the held count")
	assert_true(CoreRules.free_held(state, config) >= 0, "never below zero")
	assert_true(state.score.compare(BigNum.zero()) >= 0, "the score stays at 0 or more")
	assert_true(state.score.compare(score_before) < 0, "the score went down by the points and the charge")
	return result


# CS8, AT-181

func test_cs8_undo_of_a_chain_star_is_charged() -> void:
	var state: RunState = _a2(4096, 0, 0, 0, 10000)
	var setup: PackedInt64Array = state.cells.duplicate()
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	var committed: MoveResult = _commit(state, records, 8, rng)
	assert_eq(BF.n(committed.points), 19, "sum 16 and bonus 3")
	assert_eq(_totals(state), [1, 0, 3, 1, 0, 1], "C 1, F 0, S 3, E 1, used 0, held 1")
	assert_eq(state.snapshot_star, 1, "the snapshot keeps the chain star")
	assert_eq(BF.n(state.score), 10019, "score 10,019")
	assert_eq(BoosterRules.usability(BoosterRules.UNDO, state, config), USABLE, "10,019 minus 19 is 10,000")
	assert_false(BF.status_of(BF.ready_session(state), BoosterRules.UNDO).free, "the bar does not read Free for this Undo")
	assert_true(BF.status_of(BF.ready_session(state), BoosterRules.HAMMER).free, "the other boosters do")
	_undo_and_check(state, records, rng, false)
	assert_eq(state.cells, setup, "the board equals the setup board")
	assert_eq(_totals(state), [0, 0, 2, 0, 0, 0], "C 0, S 2, E 0, used 0, held 0")
	assert_eq(BF.n(state.score), 9936, "score 9,936")
	assert_eq(F.v(state.run_highest), 4096, "the run highest tile stays")


func test_at_181_undo_and_redo_twenty_times_never_farm_a_star() -> void:
	var state: RunState = _a2(4096, 0, 0, 0, 10000)
	var setup: PackedInt64Array = state.cells.duplicate()
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	for cycle: int in 20:
		_commit(state, records, 8, rng)
		assert_eq(_totals(state), [1, 0, 3, 1, 0, 1], "cycle %d after the commit: C 1, held 1" % cycle)
		assert_eq(BF.n(state.score), 10019 - cycle * 64, "cycle %d score after the commit" % cycle)
		_undo_and_check(state, records, rng, false)
		assert_eq(_totals(state), [0, 0, 2, 0, 0, 0], "cycle %d after Undo: C 0, held 0" % cycle)
		assert_eq(state.cells, setup, "cycle %d the board is back" % cycle)
	assert_eq(BF.n(state.score), 10000 - 20 * 64, "10,000 minus 20 x 64 is 8,720")
	assert_eq(F.v(state.run_highest), 4096, "the run highest tile stays 4096")
	assert_eq(CoreRules.stars(state.run_highest, config), 2, "the D-45 stars stay 2")


func test_at_181_through_the_session_the_bar_never_reads_free_for_the_charged_undo() -> void:
	var session: GameSession = BF.ready_session(_a2(4096, 0, 0, 0, 10000))
	var values: PackedInt64Array = PackedInt64Array()
	values.resize(2000)
	values.fill(1)
	session.rng.script_spawns(values)
	for cycle: int in 20:
		session.begin_drag()
		assert_true(session.commit_chain(F.snake_from_top(8)).accepted, "cycle %d commit" % cycle)
		session.move_shown()
		assert_eq(session.stars(), 3, "cycle %d: the HUD stars" % cycle)
		assert_eq(session.free_held(), 1, "cycle %d: one held" % cycle)
		var undo: BoosterStatus = BF.status_of(session, BoosterRules.UNDO)
		assert_true(undo.usable, "cycle %d: Undo usable" % cycle)
		assert_false(undo.free, "cycle %d: the Undo is charged, so it is not Free" % cycle)
		assert_true(BF.status_of(session, BoosterRules.SHUFFLE).free, "cycle %d: Shuffle would be free" % cycle)
		var result: MoveResult = session.press_booster(BoosterRules.UNDO)
		assert_not_null(result, "cycle %d: Undo applies" % cycle)
		assert_eq(BF.n(result.cost), 64, "cycle %d: charged 64" % cycle)
		session.move_shown()
		assert_eq(session.stars(), 2, "cycle %d: the HUD star count drops" % cycle)
		assert_eq(session.free_held(), 0, "cycle %d: none held" % cycle)
	assert_eq(BF.n(session.state.score), 8720, "score 8,720")


# CS9, AT-182 (a)

func test_cs9_undo_of_a_chain_that_gave_two_free_boosters() -> void:
	var state: RunState = _a2(4096)
	var setup: PackedInt64Array = state.cells.duplicate()
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	_commit(state, records, 16, rng)
	assert_eq(_totals(state), [1, 1, 3, 2, 0, 2], "C 1, F 1, S 3, E 2, held 2")
	var hammer: MoveResult = BoosterRules.apply(BoosterRules.HAMMER, state, records, BF.targets([Vector2i(2, 3)]), rng, config)
	assert_true(hammer.free_used, "the Hammer is free")
	assert_eq(_totals(state), [1, 1, 3, 2, 1, 1], "used 1, held 1")
	assert_false(BF.status_of(BF.ready_session(state), BoosterRules.UNDO).free, "held 1 minus r 2 is below 1: not Free")
	_undo_and_check(state, records, rng, false)
	assert_eq(state.cells, setup, "the board equals the setup board")
	assert_eq(_totals(state), [0, 0, 2, 0, 0, 0], "C 0, F 0, S 2, E 0, used the smaller of 1 and 0, held 0")


# CS10, AT-182 (b)

func test_cs10_undo_is_free_when_one_stays_held() -> void:
	var state: RunState = _a2(8192)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	assert_eq(CoreRules.free_held(state, config), 1, "1 held from the stars")
	_commit(state, records, 8, rng)
	assert_eq(_totals(state), [1, 0, 4, 1, 0, 1], "C 1, S 4, E 1, held 1")
	assert_true(BF.status_of(BF.ready_session(state), BoosterRules.UNDO).free, "r is 0: Undo reads Free")
	var result: MoveResult = _undo_and_check(state, records, rng, true)
	assert_eq(BF.n(result.cost), 0, "charges 0")
	assert_eq(_totals(state), [0, 0, 3, 1, 1, 0], "C 0, S 3, E 1, used 1, held 0")


# CS11, AT-182 (c)

func test_cs11_undo_when_the_held_one_comes_from_the_chain_star() -> void:
	var state: RunState = _a2(4096, 3, 0, 1)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	assert_eq(_totals(state), [3, 0, 5, 1, 1, 0], "S 5, E 1, held 0 at the start")
	_commit(state, records, 8, rng)
	assert_eq(_totals(state), [4, 0, 6, 2, 1, 1], "C 4, S 6, E 2, held 1")
	_undo_and_check(state, records, rng, false)
	assert_eq(_totals(state), [3, 0, 5, 1, 1, 0], "C 3, S 5, E 1, used 1, held 0")


# CS12, AT-182 (d)

func test_cs12_a_three_tile_chain_takes_nothing_back() -> void:
	var state: RunState = _a2(2, 0, 0, 0, 5000)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	_commit(state, records, 3, rng)
	assert_eq(_totals(state), [0, 0, 0, 0, 0, 0], "a 3 tile chain earns nothing")
	assert_eq(state.snapshot_star + state.snapshot_free, 0, "the snapshot holds no grant")
	_undo_and_check(state, records, rng, false)
	assert_eq(_totals(state), [0, 0, 0, 0, 0, 0], "nothing taken back")


func test_cs12_with_a_free_booster_held_the_undo_of_a_short_chain_is_free() -> void:
	var state: RunState = _a2(8192, 0, 0, 0, 5000)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	_commit(state, records, 3, rng)
	assert_eq(CoreRules.free_held(state, config), 1, "one held")
	assert_true(BF.status_of(BF.ready_session(state), BoosterRules.UNDO).free, "r is 0, so Undo reads Free")
	_undo_and_check(state, records, rng, true)
	assert_eq(_totals(state), [0, 0, 3, 1, 1, 0], "the free booster is used")


# Held minus r, the boundary

func test_a_free_undo_needs_one_left_after_the_grants_go() -> void:
	# D 3 (E 1 from the stars). A 16 tile chain: C 1, F 1, S 4, E 2, held 2. Taking the grants back
	# gives S 3 and F 0, so E falls from 2 to 1 and r is 1. Held 2 minus r 1 is 1: Undo is free.
	var state: RunState = _a2(8192)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	_commit(state, records, 16, rng)
	assert_eq(_totals(state), [1, 1, 4, 2, 0, 2], "C 1, F 1, S 4, E 2, held 2")
	assert_true(BF.status_of(BF.ready_session(state), BoosterRules.UNDO).free, "held 2 minus r 1 is 1: Free")
	_undo_and_check(state, records, rng, true)
	assert_eq(_totals(state), [0, 0, 3, 1, 1, 0], "C 0, F 0, S 3, E 1, used 1, held 0")


func test_undo_with_no_snapshot_follows_the_held_count() -> void:
	var state: RunState = _a2(8192)
	assert_true(BoosterRules.charge(BoosterRules.UNDO, state, config).is_zero(), "r is 0 with no snapshot: free while one is held")
	assert_eq(BoosterRules.usability(BoosterRules.UNDO, state, config), BoosterStatus.Usability.NO_SNAPSHOT, "but there is nothing to undo")
	var refused: MoveResult = _undo(state, Records.new(), _rng())
	assert_eq(refused.refusal, &"no_snapshot", "refused")
	assert_eq(state.free_used, 0, "nothing used")


# A spent free booster stays spent, held never below zero

func test_a_spent_free_booster_stays_spent_after_an_undo() -> void:
	var state: RunState = _a2(8192, 0, 0, 0, 5000)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	var hammer: MoveResult = BoosterRules.apply(BoosterRules.HAMMER, state, records, BF.targets([Vector2i(0, 7)]), rng, config)
	assert_true(hammer.free_used, "the Hammer used the free booster")
	assert_eq(CoreRules.free_held(state, config), 0, "none held")
	_commit(state, records, 8, rng)
	assert_eq(CoreRules.free_held(state, config), 0, "S 4 gives no new one")
	_undo_and_check(state, records, rng, false)
	assert_eq(state.free_used, 1, "the used count is not given back")
	assert_eq(CoreRules.free_held(state, config), 0, "held 0, not 1 and not below")


func test_the_used_count_is_capped_at_earned_when_the_grants_are_taken_back() -> void:
	# A hand made state: chain free 1 earned and used, then its snapshot is undone with a charge.
	var state: RunState = _a2(2, 0, 1, 1, 100000)
	state.snapshot_cells = F.board_all(2)
	state.snapshot_points = F.big(20)
	state.snapshot_free = 1
	state.snapshot_star = 1
	state.chain_stars = 1
	assert_eq(CoreRules.free_held(state, config), 0, "none held")
	var result: MoveResult = _undo(state, Records.new(), _rng())
	assert_true(result.accepted, "Undo accepted, charged")
	assert_false(result.free_used, "not free")
	assert_eq(_totals(state), [0, 0, 0, 0, 0, 0], "used came down to 0, the new earned total")


func test_a_tampered_snapshot_grant_never_makes_a_count_negative() -> void:
	var state: RunState = _a2(2, 0, 0, 0, 100000)
	state.snapshot_cells = F.board_all(2)
	state.snapshot_points = F.big(20)
	state.snapshot_free = 1
	state.snapshot_star = 1
	_undo(state, Records.new(), _rng())
	assert_eq(state.chain_stars, 0, "chain stars stop at 0")
	assert_eq(state.chain_free, 0, "chain free boosters stop at 0")


func test_a_refused_undo_changes_nothing_including_the_counts() -> void:
	var state: RunState = _a2(4096, 0, 0, 0, 30)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	_commit(state, records, 8, rng)
	state.score = F.big(20)
	var before: RunState = state.copy()
	var result: MoveResult = _undo(state, records, rng)
	assert_eq(result.refusal, &"cannot_afford", "score minus points is below the charge")
	assert_true(state.equals(before), "nothing changed")


# The peak score keeps one definition

func test_apply_raises_the_peak_through_update_records_and_undo_never_lowers_it() -> void:
	var state: RunState = _a2(4096, 0, 0, 0, 10000)
	var records: Records = Records.new()
	var rng: RunRandom = _rng()
	_commit(state, records, 8, rng)
	assert_eq(BF.n(state.peak_score), 10019, "the chain raised the peak")
	_undo(state, records, rng)
	assert_eq(BF.n(state.peak_score), 10019, "Undo leaves it")
	assert_eq(BF.n(state.score), 9936, "while the score came down")
	assert_eq(BF.n(records.best_score), 10019, "Best Score follows the peak, never lowered")


# AT-182 (e): property, chains, all five boosters, Undo

func test_at_182_property_held_never_below_zero_and_undo_never_raises_it() -> void:
	for seed_value: int in range(1, 21):
		var pick: RandomNumberGenerator = RandomNumberGenerator.new()
		pick.seed = seed_value
		var state: RunState = _a2(1 << pick.randi_range(1, 14), pick.randi_range(0, 4), pick.randi_range(0, 2), 0, 1000000)
		state.free_used = pick.randi_range(0, CoreRules.free_earned_total(state, config))
		var records: Records = Records.new()
		var rng: RunRandom = _rng(seed_value)
		for step: int in 150:
			var held_before: int = CoreRules.free_held(state, config)
			var action: int = pick.randi_range(0, 9)
			if action < 6:
				var chain: Array[Vector2i] = BF.random_chain(state.cells, state.score, config, pick, 20)
				if chain.size() >= 2:
					RunRules.commit_chain(state, records, chain, rng, config)
			else:
				var id: StringName = BoosterRules.ALL[pick.randi_range(0, 4)]
				var targets: Array[Vector2i] = BF.random_targets(id, config, pick)
				var result: MoveResult = BoosterRules.apply(id, state, records, targets, rng, config)
				if result.accepted and id == BoosterRules.UNDO:
					assert_true(CoreRules.free_held(state, config) <= held_before, "seed %d step %d: Undo raised the held count" % [seed_value, step])
			assert_true(CoreRules.free_held(state, config) >= 0, "seed %d step %d: held below zero" % [seed_value, step])
			assert_true(state.free_used <= CoreRules.free_earned_total(state, config), "seed %d step %d: used above earned" % [seed_value, step])
			assert_true(state.chain_stars >= 0 and state.chain_free >= 0, "seed %d step %d: a chain count below zero" % [seed_value, step])
			assert_true(state.score.compare(BigNum.zero()) >= 0, "seed %d step %d: score below zero" % [seed_value, step])
			assert_true(state.peak_score.compare(state.score) >= 0, "seed %d step %d: peak below score" % [seed_value, step])
			if failures.size() > 0:
				return
			if not CoreRules.has_valid_move(state.cells, state.score, config):
				state = _a2(1 << pick.randi_range(1, 14), 0, 0, 0, 1000000)
				state.free_used = CoreRules.free_earned_total(state, config)


func test_at_182_property_the_same_chain_after_undo_leaves_the_stars_as_after_one_commit() -> void:
	for length: int in [8, 12, 16, 20, 40]:
		var once: RunState = _a2(4096, 1, 0, 0, 100000)
		_commit(once, Records.new(), length, _rng())
		var state: RunState = _a2(4096, 1, 0, 0, 100000)
		var records: Records = Records.new()
		var rng: RunRandom = _rng()
		for rep: int in 3:
			_commit(state, records, length, rng)
			if rep < 2:
				_undo(state, records, rng)
		assert_eq(CoreRules.total_stars(state, config), CoreRules.total_stars(once, config), "length %d: stars" % length)
		assert_eq(state.chain_free, once.chain_free, "length %d: chain free boosters" % length)
		assert_eq(CoreRules.free_earned_total(state, config), CoreRules.free_earned_total(once, config), "length %d: earned" % length)

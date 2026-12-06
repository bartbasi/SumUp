extends "res://tests/base_test.gd"
## Chain stars and chain free boosters (GDD D-50, 11.8; docs/ARCHITECTURE.md
## section 18.1): what a committed chain earns, the totals S and E, the
## snapshot grants, the cap, and what earns nothing. AT-179 to AT-184 and the
## worked examples CS1 to CS12 as far as core owns them. Undo itself is a
## boosters test; here the state it works from is checked.

const F := preload("res://tests/core/core_fixtures.gd")

var config: GameConfig


func before_each() -> void:
	config = GameConfig.new()


## A fresh Board A2 state with the given run highest tile (a value) and chain counts.
func _a2_state(run_highest: int, chain_stars: int = 0, chain_free: int = 0, used: int = 0, score: int = 0) -> RunState:
	return RunState.create(F.board_all(2), F.big(score), PackedInt64Array(), null, F.e(run_highest), 5, used, null, chain_stars, chain_free)


func _commit_path(state: RunState, length: int, seed_value: int = 1, records: Records = null) -> MoveResult:
	var rng: RunRandom = F.seeded(seed_value)
	rng.script_spawns(PackedInt64Array([1]))
	var kept: Records = records if records != null else Records.new()
	return RunRules.commit_chain(state, kept, F.snake_from_top(length), rng, config)


# AT-179

func test_at_179_chain_star_thresholds() -> void:
	# Tiles, chain stars earned, chain free boosters earned, stars after, free boosters held after.
	var table: Array[Array] = [[7, 0, 0, 0, 0], [8, 1, 0, 1, 0], [12, 1, 0, 1, 0], [15, 1, 0, 1, 0], [16, 1, 1, 1, 1], [40, 1, 1, 1, 1]]
	for row: Array in table:
		var state: RunState = _a2_state(2)
		var result: MoveResult = _commit_path(state, row[0])
		assert_true(result.accepted, "%d tiles accepted" % row[0])
		assert_eq(result.chain_stars_earned, row[1], "%d tiles: chain stars earned" % row[0])
		assert_eq(result.chain_free_earned, row[2], "%d tiles: chain free boosters earned" % row[0])
		assert_eq(CoreRules.total_stars(state, config), row[3], "%d tiles: stars after" % row[0])
		assert_eq(CoreRules.free_held(state, config), row[4], "%d tiles: free boosters held after" % row[0])
		assert_eq(state.chain_stars, row[1], "%d tiles: chain_stars saved in the state" % row[0])
		assert_eq(state.chain_free, row[2], "%d tiles: chain_free saved in the state" % row[0])
		assert_eq(result.stars_earned, row[3], "%d tiles: stars_earned counts the chain star" % row[0])
		assert_eq(result.free_earned, row[4], "%d tiles: free_earned counts the chain free booster" % row[0])
		assert_eq(result.reward.star, row[1] == 1, "%d tiles: the reward flags the star" % row[0])
		assert_eq(result.reward.free_booster, row[2] == 1, "%d tiles: and the free booster" % row[0])


func test_cs1_to_cs4_from_a_fresh_start() -> void:
	var cs1: RunState = _a2_state(2)
	_commit_path(cs1, 7)
	assert_eq(CoreRules.total_stars(cs1, config), 0, "CS1: S 0")
	var cs2: RunState = _a2_state(2)
	_commit_path(cs2, 8)
	assert_eq([cs2.chain_stars, CoreRules.total_stars(cs2, config), CoreRules.free_earned_total(cs2, config), CoreRules.free_held(cs2, config)], [1, 1, 0, 0], "CS2: C 1, S 1, E 0, held 0")
	var cs3: RunState = _a2_state(2)
	_commit_path(cs3, 12)
	assert_eq(cs3.chain_stars, 1, "CS3: C 1, not 2")
	var cs4: RunState = _a2_state(2)
	_commit_path(cs4, 16)
	assert_eq([cs4.chain_stars, cs4.chain_free, CoreRules.total_stars(cs4, config), CoreRules.free_earned_total(cs4, config), CoreRules.free_held(cs4, config)], [1, 1, 1, 1, 1], "CS4: C 1, F 1, S 1, E 1, held 1")


# AT-180

func test_at_180_the_totals_and_cs5_to_cs7() -> void:
	var a: RunState = _a2_state(4096)
	var a_result: MoveResult = _commit_path(a, 8)
	assert_eq(CoreRules.stars(a.run_highest, config), 2, "(a) 2 D-45 stars")
	assert_eq([a.chain_stars, CoreRules.total_stars(a, config), CoreRules.free_earned_total(a, config), CoreRules.free_held(a, config)], [1, 3, 1, 1], "(a) CS6: C 1, stars 3, earned 1, held 1")
	assert_eq(a_result.free_earned, 1, "(a) the chain star was the third star, so it earned a free booster")
	var b: RunState = _a2_state(4096)
	var b_result: MoveResult = _commit_path(b, 16)
	assert_eq([b.chain_stars, b.chain_free, CoreRules.total_stars(b, config), CoreRules.free_earned_total(b, config), CoreRules.free_held(b, config)], [1, 1, 3, 2, 2], "(b) CS7: C 1, F 1, stars 3, earned 2, held 2")
	assert_eq(b_result.free_earned, 2, "(b) a 16 tile chain can earn 2 free boosters in one move")
	var c: RunState = _a2_state(1024, 1)
	_commit_path(c, 40)
	assert_eq([c.chain_stars, c.chain_free, CoreRules.total_stars(c, config), CoreRules.free_earned_total(c, config), CoreRules.free_held(c, config)], [2, 1, 2, 1, 1], "(c) CS5: C 2, F 1, stars 2, earned 1, held 1")
	var d: RunState = _a2_state(1024, 2)
	_commit_path(d, 8)
	assert_eq([d.chain_stars, CoreRules.total_stars(d, config), CoreRules.free_earned_total(d, config), CoreRules.free_held(d, config)], [3, 3, 1, 1], "(d) C 3, stars 3, earned 1, held 1")


func test_cs5_a_15_tile_chain_then_a_40_tile_chain() -> void:
	var state: RunState = _a2_state(2)
	_commit_path(state, 15)
	assert_eq(state.chain_stars, 1, "the 15 tile chain: C 1")
	var carried: RunState = _a2_state(2, state.chain_stars, state.chain_free)
	_commit_path(carried, 40)
	assert_eq([carried.chain_stars, carried.chain_free], [2, 1], "the 40 tile chain: C 2, F 1 (not 2)")
	assert_eq([CoreRules.total_stars(carried, config), CoreRules.free_earned_total(carried, config), CoreRules.free_held(carried, config)], [2, 1, 1], "S 2, E 1, held 1")


func test_the_totals_of_the_undo_examples() -> void:
	# Each row: D-45 stars' run highest tile, C, F, used, then S, E, held.
	var rows: Array[Array] = [
		[4096, 0, 0, 0, 2, 0, 0],    # CS8 after Undo: C 0, S 2, E 0
		[4096, 1, 0, 0, 3, 1, 1],    # CS6, CS8 after the commit
		[4096, 1, 1, 1, 3, 2, 1],    # CS9 after the free Hammer
		[4096, 0, 0, 0, 2, 0, 0],    # CS9 after Undo
		[8192, 0, 0, 0, 3, 1, 1],    # CS10 start: 3 D-45 stars, 1 free booster held
		[8192, 1, 0, 0, 4, 1, 1],    # CS10 after the 8 tile chain
		[4096, 3, 0, 1, 5, 1, 0],    # CS11 start: S 5, E 1, used 1
		[4096, 4, 0, 1, 6, 2, 1],    # CS11 after the chain
	]
	for row: Array in rows:
		var state: RunState = RunState.create(F.board_all(2), BigNum.zero(), PackedInt64Array(), null, F.e(row[0]), 5, row[3], null, row[1], row[2])
		var label: String = "run highest %d, C %d, F %d, used %d" % [row[0], row[1], row[2], row[3]]
		assert_eq(CoreRules.total_stars(state, config), row[4], "%s: S" % label)
		assert_eq(CoreRules.free_earned_total(state, config), row[5], "%s: E" % label)
		assert_eq(CoreRules.free_held(state, config), row[6], "%s: held" % label)


func test_the_old_functions_keep_their_meaning() -> void:
	var state: RunState = RunState.create(F.board_all(2), BigNum.zero(), PackedInt64Array(), null, F.e(4096), 5, 0, null, 5, 2)
	assert_eq(CoreRules.stars(state.run_highest, config), 2, "stars: the D-45 stars alone")
	assert_eq(CoreRules.free_earned(state.run_highest, config), 0, "free_earned: what the D-45 stars alone earn")
	assert_eq(CoreRules.total_stars(state, config), 7, "S")
	assert_eq(CoreRules.free_earned_total(state, config), 2 + 2, "E: 7 / 3 and the 2 chain free boosters")
	var odd: GameConfig = GameConfig.new()
	odd.stars_per_free_booster = 0
	assert_eq(CoreRules.free_earned_total(state, odd), 2, "no star price: only the chain free boosters")


# The snapshot (AT-181, AT-182 setup)

func test_at_181_the_snapshot_keeps_what_the_chain_earned() -> void:
	var state: RunState = _a2_state(4096, 0, 0, 0, 10000)
	var result: MoveResult = _commit_path(state, 8)
	assert_eq(result.points.to_int(), 19, "sum 16 and bonus 3")
	assert_eq(F.v(result.result_value), 16, "result 16")
	assert_eq(state.score.to_int(), 10019, "score 10,019")
	assert_eq(state.snapshot_points.to_int(), 19, "the snapshot holds the points")
	assert_eq([state.snapshot_star, state.snapshot_free], [1, 0], "a star grant and no free booster grant")
	assert_eq(F.v(state.run_highest), 4096, "run highest tile stays 4096")
	var long_state: RunState = _a2_state(4096, 0, 0, 0, 10000)
	_commit_path(long_state, 16)
	assert_eq([long_state.snapshot_star, long_state.snapshot_free], [1, 1], "a 16 tile chain grants both")
	assert_eq(long_state.snapshot_points.to_int(), 39, "sixteen 2s: sum 32 and bonus 7 (the smallest free booster chain)")
	var short_state: RunState = _a2_state(4096, 0, 0, 0, 10000)
	_commit_path(short_state, 3)
	assert_eq([short_state.snapshot_star, short_state.snapshot_free], [0, 0], "CS12: a 3 tile chain grants nothing")


func test_a_new_chain_replaces_the_snapshot_grants() -> void:
	var board: PackedInt64Array = F.board_all(2)
	var state: RunState = RunState.create(board, BigNum.zero())
	var rng: RunRandom = F.seeded(5)
	rng.script_spawns(PackedInt64Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]))
	RunRules.commit_chain(state, Records.new(), F.snake_from_top(16), rng, config)
	assert_eq([state.snapshot_star, state.snapshot_free], [1, 1], "after the long chain")
	var pair: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7)]
	state.cells = F.board_all(2)
	RunRules.commit_chain(state, Records.new(), pair, rng, config)
	assert_eq([state.snapshot_star, state.snapshot_free], [0, 0], "the pair's snapshot holds no grants")
	assert_eq([state.chain_stars, state.chain_free], [1, 1], "the totals keep what was earned")


# The cap

func test_the_chain_star_cap() -> void:
	var capped: RunState = _a2_state(2, config.chain_stars_max)
	var result: MoveResult = _commit_path(capped, 16)
	assert_true(result.accepted, "the chain is accepted at the cap")
	assert_eq(capped.chain_stars, config.chain_stars_max, "no star at the cap")
	assert_eq(capped.chain_free, 0, "and no free booster")
	assert_false(result.reward.star or result.reward.free_booster, "the reward says so")
	assert_eq([capped.snapshot_star, capped.snapshot_free], [0, 0], "no grants in the snapshot")
	assert_eq([result.chain_stars_earned, result.chain_free_earned, result.stars_earned, result.free_earned], [0, 0, 0, 0], "nothing earned")
	var below: RunState = _a2_state(2, config.chain_stars_max - 1)
	_commit_path(below, 8)
	assert_eq(below.chain_stars, config.chain_stars_max, "one below the cap earns the last star")
	var small: GameConfig = GameConfig.new()
	small.chain_stars_max = 2
	var two: RunState = _a2_state(2, 1)
	RunRules.commit_chain(two, Records.new(), F.snake_from_top(8), F.seeded(2), small)
	assert_eq(two.chain_stars, 2, "a lowered cap (TH4): the second star")
	var three: RunState = _a2_state(2, 2)
	RunRules.commit_chain(three, Records.new(), F.snake_from_top(8), F.seeded(2), small)
	assert_eq(three.chain_stars, 2, "and no third")


# AT-183

func test_at_183_nothing_else_earns_a_chain_star() -> void:
	var rng: RunRandom = F.seeded(183)
	var records: Records = Records.new()
	var fresh: RunState = RunRules.new_run(rng, records, config)
	assert_eq([fresh.chain_stars, fresh.chain_free, fresh.snapshot_star, fresh.snapshot_free], [0, 0, 0, 0], "a new run starts with none")
	assert_true(fresh.peak_score.is_zero(), "and a peak of 0")
	var seven: RunState = _a2_state(2, 0, 0, 0, 100000)
	var result: MoveResult = _commit_path(seven, 7)
	assert_eq([seven.chain_stars, seven.chain_free, result.chain_stars_earned], [0, 0, 0], "a 7 tile chain")
	# A Hammer by hand: empty a cell, settle, update_records. It earns no chain star.
	var hammer: RunState = _a2_state(2, 0, 0, 0, 100000)
	var hammer_result: MoveResult = MoveResult.new()
	var board: PackedInt64Array = hammer.cells.duplicate()
	board[0] = 0
	hammer.cells = board
	RunRules.settle(hammer, hammer_result, F.seeded(1), config)
	RunRules.update_records(hammer, Records.new(), hammer_result, config)
	assert_eq([hammer.chain_stars, hammer.chain_free, hammer_result.chain_stars_earned], [0, 0, 0], "Hammer")
	# Double on a tile that makes a new highest tile earns a D-45 star only.
	var double: RunState = RunState.create(F.changed(F.board_d(), {Vector2i(0, 7): 1024}), BigNum.zero())
	var double_result: MoveResult = MoveResult.new()
	var doubled: PackedInt64Array = double.cells.duplicate()
	doubled[CoreRules.index_of(Vector2i(0, 7), 5)] = 11
	double.cells = doubled
	RunRules.update_records(double, Records.new(), double_result, config)
	assert_eq(double_result.stars_earned, 1, "a doubled 2K tile earns its D-45 star")
	assert_eq([double.chain_stars, double.chain_free, double_result.chain_stars_earned, double_result.chain_free_earned], [0, 0, 0, 0], "and no chain star")


# AT-184

func test_at_184_a_d45_star_and_a_chain_star_in_one_move() -> void:
	var path: Array[Vector2i] = F.snake_from_top(8)
	var board: PackedInt64Array = F.placed(F.board_d(), path, PackedInt64Array([256, 256, 256, 256, 256, 256, 256, 256]))
	var state: RunState = F.state(board, 0)
	var result: MoveResult = RunRules.commit_chain(state, Records.new(), path, F.seeded(184), config)
	assert_true(result.accepted, "accepted")
	assert_eq(result.reward.sum.to_int(), 2048, "sum 2,048")
	assert_eq(result.reward.bonus.to_int(), 328, "bonus 328 (16 percent)")
	assert_eq(result.points.to_int(), 2376, "points 2,376")
	assert_eq(F.v(result.result_value), 2048, "result 2048 on the last cell")
	assert_eq(result.result_cell, path[7], "on the last cell")
	assert_eq(F.v(result.floor_before), 2, "the floor was 2")
	assert_eq(F.v(result.floor_after), 4, "and rises to 4")
	assert_eq(F.vv(result.notice_values), PackedInt64Array([2]), "notice values: 2")
	assert_false(result.cleared_small.is_empty(), "the 2s clear")
	assert_eq(CoreRules.stars(state.run_highest, config), 1, "D-45 stars 0 to 1")
	assert_eq(state.chain_stars, 1, "C 0 to 1")
	assert_eq(CoreRules.total_stars(state, config), 2, "stars 2")
	assert_eq(CoreRules.free_earned_total(state, config), 0, "free boosters earned 0")
	assert_eq(result.stars_earned, 2, "the move earned both stars")
	assert_eq(result.chain_stars_earned, 1, "one of them the chain star")

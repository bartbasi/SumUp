extends "res://tests/base_test.gd"
## The chain bonus (GDD D-48, 11.6, 11.7; docs/ARCHITECTURE.md section 18.1):
## ChainBonus, ChainReward, the fit tests measuring points, and the commit
## scoring points while the result comes from the sum alone. AT-172 to AT-178
## (the Unit parts) and the worked examples CB1 to CB10, M1 to M11, DR2 to DR8.
## Expected figures are the GDD's own, typed in again, plus a few worked out
## with an independent big integer calculator (marked as such).

const F := preload("res://tests/core/core_fixtures.gd")

var config: GameConfig


func before_each() -> void:
	config = GameConfig.new()


func _values(tiles: Array) -> PackedInt64Array:
	return F.ev(PackedInt64Array(tiles))


func _repeat(tile: int, count: int) -> Array:
	var tiles: Array = []
	for position: int in count:
		tiles.append(tile)
	return tiles


func _n(text: String) -> BigNum:
	return BigNum.parse(text, 30000)


func _below_pow2(bits: int, amount: int) -> BigNum:
	return BigNum.pow2(bits).sub(BigNum.from_int(amount))


# AT-172, the bonus working

## Every row: label, tiles, step, variety, length share, variety share, sum, bonus, points, result tile
## (0 for CB8 and M11, whose results are checked as exponents in the test).
func _worked_examples() -> Array[Array]:
	var cb7: Array = _repeat(4, 8) + _repeat(8, 8)
	var cb8: PackedInt64Array = PackedInt64Array()
	for count: int in 4:
		cb8.append(53)
	for count: int in 6:
		cb8.append(54)
	for count: int in 6:
		cb8.append(55)
	for count: int in 4:
		cb8.append(56)
	return [
		["CB1", [2, 2, 4], 0, 2, 0, 0, "8", "0", "8", 8],
		["CB2", [4, 4, 4, 4], 1, 1, 10, 0, "16", "2", "18", 16],
		["CB3", [8, 8, 16, 32], 1, 3, 10, 5, "64", "10", "74", 64],
		["CB4", [16, 16, 16, 32, 32, 64, 64], 1, 3, 10, 5, "240", "36", "276", 128],
		["CB5", _repeat(4, 8), 2, 1, 16, 0, "32", "5", "37", 32],
		["CB6", [2, 2, 2, 2, 4, 4, 4, 4, 8, 8, 8, 8], 3, 3, 20, 5, "56", "14", "70", 32],
		["CB7", cb7, 4, 2, 23, 0, "96", "22", "118", 64],
		["CB9", [2, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024], 2, 10, 16, 15, "2048", "635", "2683", 2048],
		["CB10", _repeat(2, 40), 10, 1, 35, 0, "80", "28", "108", 64],
		["M1", [2, 2], 0, 1, 0, 0, "4", "0", "4", 4],
		["M2", [2, 2, 2], 0, 1, 0, 0, "6", "0", "6", 4],
		["M3", [4, 4, 8], 0, 2, 0, 0, "16", "0", "16", 16],
		["M4", [2, 2, 2, 2, 2], 1, 1, 10, 0, "10", "1", "11", 8],
		["M5", [2, 2, 4, 8, 16, 32], 1, 5, 10, 10, "64", "13", "77", 64],
		["M6", [8, 8, 8, 16, 16, 32], 1, 3, 10, 5, "88", "13", "101", 64],
		["M7", [2, 2, 2, 2, 2, 2, 2, 2, 4, 4, 8], 2, 3, 16, 5, "32", "7", "39", 32],
		["M8", [2, 2, 4, 4, 4, 8, 8, 16], 2, 4, 16, 8, "48", "12", "60", 32],
		["M9", [512, 512, 1024, 1024], 1, 2, 10, 0, "3072", "307", "3379", 2048],
		["M10", [64, 64, 64, 64], 1, 1, 10, 0, "256", "26", "282", 256],
		["M11", [1 << 62, 1 << 62], 0, 1, 0, 0, "9223372036854775808", "0", "9223372036854775808", 0],
		["CB8", cb8, 5, 4, 26, 8, "648518346341351424", "220496237756059484", "869014584097410908", 0],
	]


func test_at_172_every_worked_example() -> void:
	for example: Array in _worked_examples():
		var label: String = example[0]
		var values: PackedInt64Array
		if label == "CB8":
			values = example[1]
		elif label == "M11":
			values = PackedInt64Array([62, 62])
		else:
			values = _values(example[1])
		var reward: ChainReward = ChainBonus.reward(values, config, true)
		assert_eq(reward.length, values.size(), "%s tiles" % label)
		assert_eq(reward.step, example[2], "%s step" % label)
		assert_eq(reward.variety, example[3], "%s different values" % label)
		assert_eq(reward.length_share, example[4], "%s length share" % label)
		assert_eq(reward.variety_share, example[5], "%s variety share" % label)
		assert_eq(reward.sum.to_decimal(), example[6], "%s sum" % label)
		assert_eq(reward.bonus.to_decimal(), example[7], "%s bonus" % label)
		assert_eq(reward.points.to_decimal(), example[8], "%s points" % label)
		assert_true(ChainBonus.points(values, config).equals(reward.points), "%s: ChainBonus.points agrees" % label)
		var result: int = CoreRules.merge_result(values)
		if label == "CB8":
			assert_eq(result, 59, "CB8 result 2^59 (512Q)")
		elif label == "M11":
			assert_eq(result, 63, "M11 result 2^63")
		else:
			assert_eq(result, F.e(example[9]), "%s result" % label)
		assert_true(CoreRules._points_of(values).equals(reward.sum), "%s: the result comes from the sum" % label)


## The numbers of the GDD's own CB8 working, written out again.
func test_cb8_exact_whole_numbers() -> void:
	var values: PackedInt64Array = PackedInt64Array()
	for exponent: int in [53, 53, 53, 53, 54, 54, 54, 54, 54, 54, 55, 55, 55, 55, 55, 55, 56, 56, 56, 56]:
		values.append(exponent)
	var reward: ChainReward = ChainBonus.reward(values, config, true)
	assert_eq(reward.bonus.to_decimal(), "220496237756059484", "bonus 220,496,237,756,059,484")
	assert_eq(reward.points.to_decimal(), "869014584097410908", "points 869,014,584,097,410,908")
	assert_eq(reward.level, 5, "level 5")
	assert_eq(reward.mix, 4, "Mix of 4")
	assert_true(reward.star and reward.free_booster, "1 star, 1 free booster")
	assert_eq(NumberFormat.score(reward.bonus), "220,496,237B", "the score shows the bonus as 220,496,237B")
	assert_eq(NumberFormat.score(reward.points), "869,014,584B", "and the points as 869,014,584B")


func test_at_172_the_formula_on_its_own() -> void:
	var cases: Array[Array] = [[10, 15, 2], [30, 15, 5], [10, 10, 1], [5, 10, 1], [4, 10, 0], [7, 10, 1], [0, 15, 0], [10, 0, 0]]
	for case: Array in cases:
		var bonus: BigNum = ChainBonus.bonus_of(BigNum.from_int(case[0]), case[1])
		assert_eq(bonus.to_int(), case[2], "sum %d, share %d" % [case[0], case[1]])
	# 2^200 at 10 percent. The numbers come from an independent big integer calculator:
	# (2^200 x 10 + 50) / 100 = 160693804425899027554196209234116260252220299378279283530138.
	var sum: BigNum = BigNum.pow2(200)
	var bonus: BigNum = ChainBonus.bonus_of(sum, 10)
	assert_eq(bonus.to_decimal(), "160693804425899027554196209234116260252220299378279283530138", "2^200 at 10 percent")
	assert_eq(sum.add(bonus).to_decimal(), "1767631848684889303096158301575278862774423293161072118831514", "the points")
	# The formula never rounds through a float: a sum with 20 digits keeps every digit.
	var odd: BigNum = _n("12345678901234567891")
	assert_eq(ChainBonus.bonus_of(odd, 15).to_decimal(), "1851851835185185184", "12345678901234567891 at 15 percent (independent calculator)")


# AT-173

func test_at_173_length_shares() -> void:
	var expected: Dictionary[int, int] = {}
	var table: Array[Array] = [[2, 3, 0], [4, 7, 10], [8, 11, 16], [12, 15, 20], [16, 19, 23], [20, 23, 26], [24, 27, 28], [28, 31, 30], [32, 35, 32], [36, 39, 33], [40, 40, 35]]
	for range_of: Array in table:
		for tiles: int in range(range_of[0], range_of[1] + 1):
			expected[tiles] = range_of[2]
	for tiles: int in range(2, 41):
		var step: int = ChainBonus.step(tiles, config)
		assert_eq(ChainBonus.length_share(step, config), expected[tiles], "%d tiles" % tiles)
	assert_eq(ChainBonus.step(40, config), 10, "40 tiles is step 10")
	assert_eq(ChainBonus.step(3, config), 0, "3 tiles is step 0")
	assert_eq(ChainBonus.length_share(11, config), 35, "a step past the table uses the last value")
	assert_eq(ChainBonus.length_share(1000, config), 35, "far past the table")
	assert_eq(ChainBonus.length_share(-1, config), 0, "below 0 is 0")


func test_at_173_variety_shares_and_totals() -> void:
	var variety_share: Array[int] = [0, 0, 0, 5, 8, 10, 12, 13, 14, 15, 15]   # by v, 0 to 10
	for v: int in range(1, 11):
		assert_eq(ChainBonus.variety_share(v, config), variety_share[v], "variety share for %d values" % v)
	assert_eq(ChainBonus.variety_share(0, config), 0, "0 values")
	assert_eq(ChainBonus.variety_share(50, config), 15, "more than 9 uses the last value")
	# The chain 2, 2, 4, 8 up to 2^v has v + 1 tiles.
	var totals: Dictionary[int, int] = {3: 15, 4: 18, 5: 20, 6: 22, 7: 29, 8: 30, 9: 31, 10: 31}
	for v: int in totals:
		var tiles: PackedInt64Array = PackedInt64Array([1])
		for exponent: int in range(1, v + 1):
			tiles.append(exponent)
		assert_eq(tiles.size(), v + 1, "v %d has v + 1 tiles" % v)
		assert_eq(ChainBonus.variety(tiles), v, "v %d different values" % v)
		assert_eq(ChainBonus.share_of(tiles, config), totals[v], "total share for v %d" % v)
	var two: PackedInt64Array = PackedInt64Array([1, 1, 2])
	assert_eq(ChainBonus.variety(two), 2, "chain 2, 2, 4 has 2 values")
	assert_eq(ChainBonus.variety_share(2, config), 0, "and no variety share")


func test_at_173_three_values_always_mean_four_tiles() -> void:
	# Every list of 2 and 3 tiles the joining rule allows, over exponents 1 to 6.
	for first: int in range(1, 7):
		var lists: Array[PackedInt64Array] = [PackedInt64Array([first, first])]
		for second_step: int in 2:
			lists.append(PackedInt64Array([first, first, first + second_step]))
		for list: PackedInt64Array in lists:
			assert_true(ChainBonus.variety(list) < 3, "%s has fewer than 3 values" % list)
			assert_eq(ChainBonus.variety_share(ChainBonus.variety(list), config), 0, "%s has no variety share" % list)
			assert_eq(ChainBonus.share_of(list, config), 0, "%s has no bonus share" % list)
	# And the other way round: any list the rule builds with 3 or more values has at least 4 tiles.
	for length: int in range(4, 12):
		var chain: PackedInt64Array = PackedInt64Array([1, 1])
		while chain.size() < length:
			chain.append(chain[chain.size() - 1] + 1)
		assert_true(ChainBonus.variety(chain) >= 3, "a climbing chain of %d tiles" % length)


func test_variety_counts_different_values_in_any_order() -> void:
	assert_eq(ChainBonus.variety(PackedInt64Array()), 0, "no tiles")
	assert_eq(ChainBonus.variety(PackedInt64Array([5, 5, 5])), 1, "one value")
	assert_eq(ChainBonus.variety(PackedInt64Array([7, 5, 6, 5, 7])), 3, "three values, any order")


func test_the_bonus_tables_may_be_changed_for_a_test() -> void:
	var custom: GameConfig = GameConfig.new()
	custom.chain_bonus_step_tiles = 2
	custom.length_bonus_percent = PackedInt32Array([0, 20])
	custom.variety_bonus_percent = PackedInt32Array([30])
	var values: PackedInt64Array = PackedInt64Array([1, 1, 2, 3])
	var reward: ChainReward = ChainBonus.reward(values, custom, true)
	assert_eq(reward.step, 2, "4 tiles over steps of 2")
	assert_eq(reward.length_share, 20, "the last value of a short table")
	assert_eq(reward.variety_share, 30, "the only variety value")
	assert_eq(reward.bonus.to_int(), 8, "16 at 50 percent")
	assert_false(custom.length_bonus_percent == config.length_bonus_percent, "the default table is untouched")


# AT-178, the reward table, and TH26

func test_at_178_levels_bonuses_and_flags() -> void:
	# Board A4: a path of L cells, every tile 4. Tiles, step, level, bonus, star, free booster.
	var table: Array[Array] = [
		[2, 0, 0, 0, false, false], [3, 0, 0, 0, false, false],
		[4, 1, 1, 2, false, false], [7, 1, 1, 3, false, false],
		[8, 2, 2, 5, true, false], [11, 2, 2, 7, true, false],
		[12, 3, 3, 10, true, false], [15, 3, 3, 12, true, false],
		[16, 4, 4, 15, true, true], [19, 4, 4, 17, true, true],
		[20, 5, 5, 21, true, true], [40, 10, 5, 56, true, true],
	]
	for row: Array in table:
		var values: PackedInt64Array = _values(_repeat(4, row[0]))
		var reward: ChainReward = ChainBonus.reward(values, config, true)
		assert_eq(reward.step, row[1], "%d tiles: step" % row[0])
		assert_eq(reward.level, row[2], "%d tiles: level" % row[0])
		assert_eq(reward.bonus.to_int(), row[3], "%d tiles: bonus" % row[0])
		assert_eq(reward.star, row[4], "%d tiles: star" % row[0])
		assert_eq(reward.free_booster, row[5], "%d tiles: free booster" % row[0])
		assert_eq(reward.mix, 0, "%d tiles of one value: no Mix" % row[0])
		var challenge: ChainReward = ChainBonus.reward(values, config, false)
		assert_false(challenge.star or challenge.free_booster, "%d tiles in a challenge: no star, no free booster (AT-201)" % row[0])
		assert_eq(challenge.bonus.to_int(), row[3], "%d tiles in a challenge: the same bonus" % row[0])
		assert_eq(challenge.level, row[2], "%d tiles in a challenge: the same level" % row[0])
	var last_level: int = 0
	for tiles: int in range(2, 41):
		var level: int = ChainBonus.reward(_values(_repeat(4, tiles)), config, true).level
		assert_true(level >= last_level, "the level never falls at %d tiles" % tiles)
		assert_true(level <= 5, "level 5 is the top")
		last_level = level


func test_th26_reward_of_a_chain_in_progress_at_177() -> void:
	# AT-177 (M6 dragged): 8, 8, 8, 16, 16, 32. Prefix, preview tile, bonus, Mix.
	var tiles: Array = [8, 8, 8, 16, 16, 32]
	var expected: Array[Array] = [
		[2, 16, 0, 0], [3, 16, 0, 0], [4, 32, 4, 0], [5, 32, 6, 0], [6, 64, 13, 3],
	]
	for row: Array in expected:
		var values: PackedInt64Array = _values(tiles.slice(0, row[0]))
		var reward: ChainReward = ChainBonus.reward(values, config, true)
		assert_eq(F.v(CoreRules.merge_result(values)), row[1], "%d tiles: the preview never includes the bonus" % row[0])
		assert_eq(reward.bonus.to_int(), row[2], "%d tiles: bonus" % row[0])
		assert_eq(reward.mix, row[3], "%d tiles: Mix" % row[0])
	# Back to 5 tiles: Mix gone. Back to 4: "Nice +4". The lift scores 44 points, result 32.
	var four: ChainReward = ChainBonus.reward(_values(tiles.slice(0, 4)), config, true)
	assert_eq(four.points.to_int(), 44, "lifting at 4 tiles scores 44")
	assert_eq(four.level, 1, "Nice")


func test_mix_shows_from_three_values_in_a_dr_example() -> void:
	# DR2: 2, 2, 4, 8 gives "Nice +2" and "Mix of 3". DR3 adds 16: "Nice +6", "Mix of 4".
	var dr2: ChainReward = ChainBonus.reward(_values([2, 2, 4, 8]), config, true)
	assert_eq(dr2.bonus.to_int(), 2, "DR2 bonus")
	assert_eq(dr2.mix, 3, "DR2 Mix of 3")
	assert_eq(dr2.points.to_int(), 18, "DR2 points 18")
	var dr3: ChainReward = ChainBonus.reward(_values([2, 2, 4, 8, 16]), config, true)
	assert_eq(dr3.bonus.to_int(), 6, "DR3 bonus")
	assert_eq(dr3.mix, 4, "DR3 Mix of 4")
	assert_eq(dr3.points.to_int(), 38, "DR3 points 38")
	assert_eq(F.v(CoreRules.merge_result(_values([2, 2, 4, 8, 16]))), 32, "DR3 preview 32")


func test_dr5_to_dr8() -> void:
	var dr5: ChainReward = ChainBonus.reward(_values(_repeat(4, 8)), config, true)
	assert_eq(dr5.bonus.to_int(), 5, "DR5 Great +5")
	assert_true(dr5.star and not dr5.free_booster, "DR5 the star mark only")
	assert_eq(dr5.points.to_int(), 37, "DR5 points 37")
	var dr6: ChainReward = ChainBonus.reward(_values(_repeat(4, 8) + _repeat(8, 8)), config, true)
	assert_eq(dr6.bonus.to_int(), 22, "DR6 Amazing +22")
	assert_true(dr6.star and dr6.free_booster, "DR6 both marks")
	assert_eq(dr6.points.to_int(), 118, "DR6 points 118")
	var dr8: ChainReward = ChainBonus.reward(_values(_repeat(4, 8)), config, false)
	assert_eq(dr8.bonus.to_int(), 5, "DR8 Great +5 in a challenge")
	assert_false(dr8.star, "DR8 no star mark")
	assert_eq(dr8.points.to_int(), 37, "DR8 points 37")


func test_reward_for_no_chain_is_empty() -> void:
	var none: ChainReward = ChainBonus.reward(PackedInt64Array(), config, true)
	assert_eq(none.length, 0, "no tiles")
	assert_true(none.points.is_zero() and none.bonus.is_zero(), "no points")
	assert_false(none.star or none.free_booster, "no star")
	var single: ChainReward = ChainBonus.reward(PackedInt64Array([3]), config, true)
	assert_eq(single.level, 0, "one tile")
	assert_false(single.star, "one tile earns nothing even with a star length of 0")
	var odd: GameConfig = GameConfig.new()
	odd.star_chain_length = 0
	assert_false(ChainBonus.reward(PackedInt64Array([3]), odd, true).star, "a star length of 0 still needs a chain")


# AT-174, the commit

func test_at_174_a_commit_scores_the_points_and_the_result_comes_from_the_sum() -> void:
	var board: PackedInt64Array = F.changed(F.board_d(), {Vector2i(0, 7): 8, Vector2i(1, 7): 8, Vector2i(2, 7): 16, Vector2i(3, 7): 32})
	var state: RunState = F.state(board, 1000)
	var records: Records = F.records(0, 1)
	var chain: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7)]
	var result: MoveResult = RunRules.commit_chain(state, records, chain, F.seeded(174), config)
	assert_true(result.accepted, "accepted")
	assert_eq(result.reward.sum.to_int(), 64, "sum 64")
	assert_eq(result.reward.bonus.to_int(), 10, "bonus 10")
	assert_eq(result.points.to_int(), 74, "points 74")
	assert_eq(state.score.to_int(), 1074, "score 1,074")
	assert_eq(F.v(result.result_value), 64, "result 64")
	assert_eq(F.v(state.value_at(Vector2i(3, 7))), 64, "64 on (3,7)")
	assert_eq(state.snapshot_points.to_int(), 74, "the snapshot holds 74 points")
	assert_eq(records.best_score.to_int(), 1074, "Best Score is 1,074 at once")
	assert_eq(result.reward.step, 1, "step 1")
	assert_eq(result.reward.variety, 3, "variety 3")
	assert_true(result.points.equals(result.reward.points), "points equals reward.points")

	var second_board: PackedInt64Array = F.changed(F.board_d(), {
		Vector2i(0, 7): 16, Vector2i(1, 7): 16, Vector2i(2, 7): 16, Vector2i(3, 7): 32, Vector2i(4, 7): 32,
		Vector2i(4, 6): 64, Vector2i(3, 6): 64})
	var second_state: RunState = F.state(second_board, 0)
	var second_chain: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(4, 6), Vector2i(3, 6)]
	var second: MoveResult = RunRules.commit_chain(second_state, Records.new(), second_chain, F.seeded(175), config)
	assert_true(second.accepted, "the CB4 chain is accepted")
	assert_eq(second.reward.sum.to_int(), 240, "sum 240")
	assert_eq(second.reward.bonus.to_int(), 36, "bonus 36")
	assert_eq(second_state.score.to_int(), 276, "score 276")
	assert_eq(F.v(second.result_value), 128, "the result is 128, not 256: it comes from the sum (276 is above 256)")


func test_a_two_or_three_tile_chain_scores_its_sum() -> void:
	var state: RunState = F.state(F.board_p(), 0)
	var result: MoveResult = RunRules.commit_chain(state, Records.new(), [Vector2i(0, 6), Vector2i(1, 6)] as Array[Vector2i], F.seeded(1), config)
	assert_true(result.accepted, "a pair")
	assert_true(result.reward.bonus.is_zero(), "no bonus")
	assert_eq(result.points.to_int(), 4, "4 points")
	assert_eq(result.reward.level, 0, "no reward level")


# AT-176, the ceiling test uses the points

func _ceiling_board() -> PackedInt64Array:
	return F.changed(F.board_d(), {Vector2i(0, 7): 1024, Vector2i(1, 7): 1024, Vector2i(2, 7): 1024, Vector2i(3, 7): 1024})


func test_at_176_the_ceiling_test_uses_the_points() -> void:
	var three: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7)]
	var four: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7)]
	var edge: Array[Array] = [[4507, true], [4506, false], [4300, false]]
	for row: Array in edge:
		var score: BigNum = _below_pow2(65600, row[0])
		var wording: String = "score 2^65600 - %d" % row[0]
		var board: PackedInt64Array = _ceiling_board()
		var joinable: Array[Vector2i] = CoreRules.joinable_cells(board, score, three, config)
		assert_eq(joinable.has(Vector2i(3, 7)), row[1], "%s: (3,7) joinable" % wording)
		assert_eq(CoreRules.can_join(board, score, three, Vector2i(3, 7), config), row[1], "%s: can_join agrees" % wording)
		assert_eq(CoreRules.step_chain(board, score, three, Vector2i(3, 7), config).size() == 4, row[1], "%s: step_chain agrees" % wording)
		assert_eq(CoreRules.is_valid_chain(board, score, four, config), row[1], "%s: is_valid_chain agrees" % wording)
		assert_true(CoreRules.has_valid_move(board, score, config), "%s: the move check finds a move" % wording)
		var state: RunState = RunState.create(board, score)
		var before: RunState = state.copy()
		var rng: RunRandom = F.seeded(176)
		var result: MoveResult = RunRules.commit_chain(state, Records.new(), four, rng, config)
		assert_eq(result.accepted, row[1], "%s: the four cell commit" % wording)
		if row[1]:
			assert_eq(result.points.to_int(), 4506, "%s: 4,096 plus 410" % wording)
			assert_true(state.score.equals(_below_pow2(65600, 1)), "%s: the score becomes 2^65600 - 1" % wording)
		else:
			assert_eq(result.refusal, &"invalid_chain", "%s: refused" % wording)
			assert_true(state.equals(before), "%s: nothing changed" % wording)
			var three_result: MoveResult = RunRules.commit_chain(state, Records.new(), three, F.seeded(177), config)
			assert_true(three_result.accepted, "%s: the three cell chain is accepted" % wording)
			assert_eq(three_result.points.to_int(), 3072, "%s: 3,072 points, no bonus" % wording)


## The sum alone would fit but the points do not: the fit tests measure points on every path.
## The edge is exact: a score of 2^65600 minus 4,506 or less room refuses the 4 tile chain.
func test_fit_tests_agree_on_the_points_everywhere() -> void:
	var board: PackedInt64Array = _ceiling_board()
	var three: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7)]
	var four: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7)]
	for room: int in range(4503, 4510):
		var score: BigNum = _below_pow2(65600, room)
		var expected: bool = room >= 4507
		var joins: bool = CoreRules.can_join(board, score, three, Vector2i(3, 7), config)
		var valid: bool = CoreRules.is_valid_chain(board, score, four, config)
		var state: RunState = RunState.create(board, score)
		var committed: bool = RunRules.commit_chain(state, Records.new(), four, F.seeded(2), config).accepted
		assert_eq(joins, expected, "room %d: can_join" % room)
		assert_eq(valid, expected, "room %d: the full check" % room)
		assert_eq(committed, expected, "room %d: the commit" % room)
	# Lowered limits (TH4) reach the same edge with plain ints: 2^12 minus 1 is the largest score.
	var small: GameConfig = GameConfig.new()
	small.max_exponent = 20
	small.max_score_bits = 14
	var tiles: Array[Vector2i] = [Vector2i(0, 7), Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7)]
	var tiny_board: PackedInt64Array = F.changed_exponents(F.board_d(), {Vector2i(0, 7): 5, Vector2i(1, 7): 5, Vector2i(2, 7): 5, Vector2i(3, 7): 5})
	# 4 x 32 = 128, bonus (128 x 10 + 50) / 100 = 13, points 141.
	for room: int in [200, 142, 141, 129, 128, 1]:
		var fits: bool = CoreRules.is_valid_chain(tiny_board, BigNum.from_int(16384 - room), tiles, small)
		assert_eq(fits, room >= 142, "lowered limits, room %d (points 141)" % room)

class_name ChainBonus extends RefCounted
## The chain bonus (GDD D-48, section 11.6) and the rewards that go with it
## (D-49, D-50). All static and pure.
##
## A chain scores its sum plus a bonus. The bonus is a share of the sum, in
## percent: a length share by step (tiles divided by CHAIN_BONUS_STEP_TILES)
## plus a variety share for 3 or more different values. It is worked out once,
## to the nearest whole point with halves up: (sum x share + 50) / 100, in
## exact whole number arithmetic. The merge result never uses it (D-02).
## Tile values are exponents (docs/ARCHITECTURE.md section 17).

## VARIETY_MIN_VALUES: fewest different values that earn the variety share.
const VARIETY_MIN_VALUES: int = 3
## The highest reward level (D-49).
const MAX_LEVEL: int = 5


## The step of a chain of this many tiles: length divided by the step size,
## rounded down. 0 when the step size is not positive or the length is 0 or less.
@warning_ignore("integer_division")
static func step(length: int, config: GameConfig) -> int:
	if config.chain_bonus_step_tiles <= 0 or length <= 0:
		return 0
	return length / config.chain_bonus_step_tiles


## The number of different exponents in values.
static func variety(values: PackedInt64Array) -> int:
	if values.is_empty():
		return 0
	var sorted: PackedInt64Array = values.duplicate()
	sorted.sort()
	var count: int = 1
	for position: int in range(1, sorted.size()):
		if sorted[position] != sorted[position - 1]:
			count += 1
	return count


## The length share in percent for a step. 0 below step 1. A step past the
## end of the table uses its last value.
static func length_share(step: int, config: GameConfig) -> int:
	if step < 1 or config.length_bonus_percent.is_empty():
		return 0
	return config.length_bonus_percent[mini(step, config.length_bonus_percent.size() - 1)]


## The variety share in percent. 0 below VARIETY_MIN_VALUES different values.
## More than the table holds uses its last value.
static func variety_share(variety: int, config: GameConfig) -> int:
	if variety < VARIETY_MIN_VALUES or config.variety_bonus_percent.is_empty():
		return 0
	return config.variety_bonus_percent[mini(variety - VARIETY_MIN_VALUES, config.variety_bonus_percent.size() - 1)]


## TH25: the formula on its own. (sum x share + 50) / 100 with whole number
## division, so halves round up. share is 0 or more.
static func bonus_of(sum: BigNum, share: int) -> BigNum:
	if share <= 0:
		return BigNum.zero()
	return sum.times_int(share).add(BigNum.from_int(50)).div_int(100)


## The total share in percent (length plus variety) of a chain with these values.
static func share_of(values: PackedInt64Array, config: GameConfig) -> int:
	return length_share(step(values.size(), config), config) + variety_share(variety(values), config)


## The most any chain can earn as a share, from the tables. CoreRules uses it
## to decide whether its quick fit bounds hold.
static func max_share(config: GameConfig) -> int:
	var longest: int = 0
	for share: int in config.length_bonus_percent:
		longest = maxi(longest, share)
	var widest: int = 0
	for share: int in config.variety_bonus_percent:
		widest = maxi(widest, share)
	return longest + widest


## The points of a chain with these values: the sum plus the bonus. The fit
## tests (docs/ARCHITECTURE.md section 18.1) measure this, not the sum. Every
## value must be positive.
static func points(values: PackedInt64Array, config: GameConfig) -> BigNum:
	var sum: BigNum = CoreRules._points_of(values)
	return sum.add(bonus_of(sum, share_of(values, config)))


## The whole reward. earns_stars is true in the standard game and false in a
## challenge. At the chain star cap (chain_stars >= chain_stars_max) the
## caller clears star and free_booster.
static func reward(values: PackedInt64Array, config: GameConfig, earns_stars: bool) -> ChainReward:
	var result: ChainReward = ChainReward.new()
	result.length = values.size()
	result.step = step(result.length, config)
	result.variety = variety(values)
	result.length_share = length_share(result.step, config)
	result.variety_share = variety_share(result.variety, config)
	result.sum = CoreRules._points_of(values)
	result.bonus = bonus_of(result.sum, result.length_share + result.variety_share)
	result.points = result.sum.add(result.bonus)
	result.level = mini(result.step, MAX_LEVEL)
	result.mix = result.variety if result.variety >= VARIETY_MIN_VALUES else 0
	var is_chain: bool = earns_stars and result.length >= 2
	result.star = is_chain and result.length >= config.star_chain_length
	result.free_booster = is_chain and result.length >= config.free_booster_chain_length
	return result

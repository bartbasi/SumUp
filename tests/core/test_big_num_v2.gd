extends "res://tests/base_test.gd"
## BigNum.times_int and BigNum.div_int (docs/ARCHITECTURE.md section 18.1),
## which the chain bonus needs. Both are exact. The expected decimal strings
## in this file were worked out with an independent big integer calculator.

const POW2_300: String = "2037035976334486086268445688409378161051468393665936250636140449354381299763336706183397376"
const Y: String = "10000000000000000000000000000000000012345"


func _n(text: String) -> BigNum:
	return BigNum.parse(text, 30000)


func test_times_int_small_cases() -> void:
	assert_eq(BigNum.zero().times_int(5).to_decimal(), "0", "0 x 5")
	assert_eq(BigNum.from_int(7).times_int(0).to_decimal(), "0", "7 x 0")
	assert_eq(BigNum.from_int(7).times_int(1).to_decimal(), "7", "7 x 1")
	assert_eq(BigNum.from_int(999999999).times_int(10).to_decimal(), "9999999990", "a carry into a new limb")
	assert_eq(BigNum.from_int(9223372036854775807).times_int(2).to_decimal(), "18446744073709551614", "past 2^63")


func test_times_int_exact_for_large_numbers() -> void:
	var x: BigNum = _n(POW2_300)
	assert_eq(x.times_int(34).to_decimal(), "69259223195372526933127153405918857475749925384641832521628775278048964191953448010235510784", "2^300 x 34")
	assert_eq(x.times_int(1 << 31).to_decimal(), "4374501449566023848745004454235242730706338861786424872851541212819905998398751846447026354046107648", "2^300 x 2^31: past the single pass limit")
	assert_eq(x.times_int((1 << 40) + 7).to_decimal(), "2239744742192063462391783683172323397940511144362009813655650654718244854325641614479220850214890897408", "2^300 x (2^40 + 7)")
	assert_true(BigNum.pow2(300).times_int(34).equals(x.times_int(34)), "pow2 and parse agree")


func test_times_int_by_powers_of_two_near_2_65600() -> void:
	var low: BigNum = BigNum.pow2(65590)
	assert_true(low.times_int(1024).equals(BigNum.pow2(65600)), "2^65590 x 1024 is 2^65600")
	assert_true(BigNum.pow2(65599).times_int(2).equals(BigNum.pow2(65600)), "2^65599 x 2")
	assert_eq(BigNum.pow2(65600).times_int(35).bit_length(), 65606, "2^65600 x 35 has 65,606 bits")
	assert_true(BigNum.pow2(65600).times_int(0).is_zero(), "x 0")
	assert_true(BigNum.pow2(65600).times_int(1).equals(BigNum.pow2(65600)), "x 1")


func test_times_int_leaves_its_input_alone() -> void:
	var x: BigNum = BigNum.from_int(123456789012)
	x.times_int(77)
	assert_eq(x.to_decimal(), "123456789012", "immutable")


func test_div_int_small_cases() -> void:
	assert_eq(BigNum.zero().div_int(7).to_decimal(), "0", "0 / 7")
	assert_eq(BigNum.from_int(7).div_int(1).to_decimal(), "7", "7 / 1")
	assert_eq(BigNum.from_int(7).div_int(2).to_decimal(), "3", "7 / 2 rounds down")
	assert_eq(BigNum.from_int(99).div_int(100).to_decimal(), "0", "99 / 100")
	assert_eq(BigNum.from_int(100).div_int(100).to_decimal(), "1", "100 / 100")
	assert_eq(BigNum.from_int(9223372036854775807).div_int(1000000007).to_decimal(), "9223371972", "the largest int")


func test_div_int_exact_for_large_numbers() -> void:
	var x: BigNum = _n(POW2_300)
	assert_eq(x.div_int(100).to_decimal(), "20370359763344860862684456884093781610514683936659362506361404493543812997633367061833973", "2^300 / 100")
	assert_eq(x.div_int(1 << 31).to_decimal(), "948568795032094272909893509191171341133987714380927500611236528192824358010355712", "2^300 / 2^31")
	assert_eq(x.div_int((1 << 40) + 9).to_decimal(), "1852673427781894156776987657393315450585695138771066007745685833728812328681467", "2^300 / (2^40 + 9): a divisor past the single pass limit")
	var y: BigNum = _n(Y)
	assert_eq(y.div_int(7).to_decimal(), "1428571428571428571428571428571428573192", "y / 7")
	assert_eq(y.div_int(1000000007).to_decimal(), "9999999930000000489999996570000", "y / 1000000007")
	assert_eq(y.div_int((1 << 50) + 3).to_decimal(), "8881784197001228657561896", "y / (2^50 + 3)")
	assert_eq(y.div_int(1 << 58).to_decimal(), "34694469519536141888238", "y / 2^58, the largest divisor")


func test_div_int_near_2_65600_is_exact() -> void:
	var top: BigNum = BigNum.pow2(65600)
	assert_true(top.div_int(1024).equals(BigNum.pow2(65590)), "2^65600 / 1024")
	assert_true(top.div_int(1).equals(top), "/ 1")
	assert_true(top.times_int(100).div_int(100).equals(top), "x 100 / 100 gives it back")
	assert_true(BigNum.pow2(65599).div_int(2).equals(BigNum.pow2(65598)), "2^65599 / 2")
	# One short of a multiple rounds down, the multiple itself is exact.
	var hundred: BigNum = top.times_int(100)
	var just_under: BigNum = hundred.add(BigNum.from_int(99))
	assert_true(just_under.div_int(100).equals(top), "(x * 100 + 99) / 100 is x")
	assert_true(hundred.sub(BigNum.from_int(1)).div_int(100).equals(top.sub(BigNum.from_int(1))), "(x * 100 - 1) / 100 is x - 1")


## The half rounding cases of D-48, through the exact steps the bonus uses:
## (sum x share + 50) / 100.
func test_half_rounding_steps() -> void:
	var cases: Array[Array] = [
		[10, 15, 2], [30, 15, 5], [10, 10, 1], [5, 10, 1], [4, 10, 0], [7, 10, 1],
		[0, 10, 0], [1, 10, 0], [5, 9, 0], [50, 1, 1], [49, 1, 0], [149, 1, 1], [150, 1, 2],
	]
	for case: Array in cases:
		var got: BigNum = BigNum.from_int(case[0]).times_int(case[1]).add(BigNum.from_int(50)).div_int(100)
		assert_eq(got.to_int(), case[2], "(%d x %d + 50) / 100" % [case[0], case[1]])
	# The same at 2^70 scale: sum 5 x 2^70 / 5 ... exact halves stay exact. 2^70 x 25 / 100 = 2^68 exactly.
	var big: BigNum = BigNum.pow2(70).times_int(25).add(BigNum.from_int(50)).div_int(100)
	assert_true(big.equals(BigNum.pow2(68)), "2^70 x 25 percent is 2^68 exactly")


func test_div_int_leaves_its_input_alone() -> void:
	var x: BigNum = BigNum.from_int(123456789012)
	x.div_int(7)
	assert_eq(x.to_decimal(), "123456789012", "immutable")

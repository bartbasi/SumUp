extends "res://tests/base_test.gd"
## Version 2 run file (GDD D-57, AT-191 (t) to (ac), AT-192, docs/ARCHITECTURE.md
## 18.5): format 3 with chain_stars, chain_free, peak_score and the snapshot
## grants star and free. Each fault is tried alone, with every other field valid.
## Data goes through JSON text first, so numbers arrive as floats, as from a file.

const F := preload("res://tests/save/save_fixtures.gd")

var _config: GameConfig = GameConfig.new()


func before_each() -> void:
	_config = GameConfig.new()


## A valid version 2 run: 2 chain stars, 1 chain free booster, a peak of 50,000 above
## the score, run highest 2048 (1 star of D-45), so 3 stars and 2 free boosters earned,
## and a snapshot of 118 points that earned a star and a free booster.
func _state() -> RunState:
	var cells: PackedInt64Array = F.with_cell(F.board_d(), Vector2i(2, 0), 10)
	return RunState.create(cells, BigNum.from_int(41286), F.board_d(), BigNum.from_int(118), 11, 5, 0, BigNum.from_int(38500), 2, 1, BigNum.from_int(50000), 1, 1)


## The valid run as parsed file data. A fresh copy every call.
func _data() -> Dictionary:
	return _through_json(SaveCodec.run_to_data(_state()))


func _through_json(data: Variant) -> Variant:
	return JSON.parse_string(F.to_text(data))


func _load(data: Variant) -> RunState:
	return SaveCodec.data_to_run(data, _config)


func _snapshot(data: Dictionary) -> Dictionary:
	return data["snapshot"]


# Round trips

func test_every_new_field_round_trips() -> void:
	var state: RunState = _state()
	var loaded: RunState = _load(_data())
	assert_true(loaded != null, "loads")
	if loaded == null:
		return
	assert_true(state.equals(loaded), "equals the saved run, field by field")
	assert_eq(loaded.chain_stars, 2, "chain stars")
	assert_eq(loaded.chain_free, 1, "chain free boosters")
	assert_eq(F.text(loaded.peak_score), "50000", "peak score")
	assert_eq(loaded.snapshot_star, 1, "star grant")
	assert_eq(loaded.snapshot_free, 1, "free grant")
	assert_eq(CoreRules.total_stars(loaded, _config), 3, "stars: 1 of D-45 and 2 chain stars")
	assert_eq(CoreRules.free_earned_total(loaded, _config), 2, "free boosters earned: 3 / 3 + 1")


func test_the_file_written_from_code_loads_as_ints_too() -> void:
	assert_true(_state().equals(_load(SaveCodec.run_to_data(_state()))), "ints load")


func test_a_run_with_no_snapshot_round_trips() -> void:
	var state: RunState = _state()
	state.snapshot_cells = PackedInt64Array()
	state.snapshot_points = BigNum.zero()
	state.snapshot_star = 0
	state.snapshot_free = 0
	var data: Dictionary = _through_json(SaveCodec.run_to_data(state))
	assert_eq(typeof(data["snapshot"]), TYPE_NIL, "null snapshot")
	var loaded: RunState = _load(data)
	assert_true(loaded != null and state.equals(loaded), "loads and equals")


func test_the_limits_load() -> void:
	# Chain stars at CHAIN_STARS_MAX, with every chain free booster and all earned used.
	var state: RunState = _state()
	state.chain_stars = _config.chain_stars_max
	state.chain_free = _config.chain_stars_max
	state.free_used = CoreRules.free_earned_total(state, _config)
	var loaded: RunState = _load(_through_json(SaveCodec.run_to_data(state)))
	assert_true(loaded != null and state.equals(loaded), "chain stars at 1,000,000, all free boosters used")
	if loaded != null:
		assert_eq(CoreRules.free_held(loaded, _config), 0, "none held")


func test_peak_score_at_the_ceiling() -> void:
	var top: BigNum = F.pow2_plus(_config.max_score_bits, -1)
	var state: RunState = _state()
	state.peak_score = top
	var loaded: RunState = _load(_through_json(SaveCodec.run_to_data(state)))
	assert_true(loaded != null and loaded.peak_score.equals(top), "2^65600 minus 1 loads exactly")
	var data: Dictionary = _data()
	data["peak_score"] = BigNum.pow2(_config.max_score_bits).to_decimal()
	assert_true(_load(data) == null, "2^65600 refused (AT-191 (x))")


# Refusals, one fault at a time (AT-191 (t) to (ac))

func _assert_refused_with(key: String, values: Array) -> void:
	for value: Variant in values:
		var data: Dictionary = _data()
		data[key] = value
		assert_true(_load(data) == null, "%s = %s (%s) refused" % [key, str(value), type_string(typeof(value))])


func test_at_191_t_chain_stars() -> void:
	_assert_refused_with("chain_stars", [-1, 1.5, 1000001, 0.5, 2.0000001, 1e20, 1e308, -1.0, INF, -INF, NAN, true, false, "2", "", null, [2], {}])
	var top: Dictionary = _data()
	top["chain_stars"] = 1000000
	assert_true(_load(top) != null, "1,000,000 is the limit and loads")
	var one_more: Dictionary = _data()
	one_more["chain_stars"] = 1000001
	assert_true(_load(one_more) == null, "1,000,001 refused")


func test_at_191_u_chain_free_above_chain_stars() -> void:
	_assert_refused_with("chain_free", [3, 4, 1000000, -1, 1.5, 0.5, INF, NAN, true, "1", null, [1], {}])
	var data: Dictionary = _data()
	data["chain_free"] = 2
	assert_true(_load(data) != null, "equal to chain stars loads")


func test_at_191_v_free_used_above_free_boosters_earned() -> void:
	# Earned is (1 + 2) / 3 + 1 = 2.
	for used: int in [0, 1, 2]:
		var data: Dictionary = _data()
		data["free_used"] = used
		var loaded: RunState = _load(data)
		assert_true(loaded != null and loaded.free_used == used, "%d used of 2 loads" % used)
	_assert_refused_with("free_used", [3, 4, 1000, -1, 1.5, 2.0000001, true, "2", null, [], {}])


func test_free_used_counts_chain_stars_and_chain_free() -> void:
	# No chain stars and no chain free booster: 1 star of D-45, nothing earned.
	var state: RunState = _state()
	state.chain_stars = 0
	state.chain_free = 0
	state.snapshot_star = 0
	state.snapshot_free = 0
	var data: Dictionary = _through_json(SaveCodec.run_to_data(state))
	data["free_used"] = 1
	assert_true(_load(data) == null, "1 used with none earned")
	# 2 chain stars make 3 stars: one free booster from stars.
	data["chain_stars"] = 2
	assert_true(_load(data) != null, "1 used with 1 earned from stars")
	data["free_used"] = 2
	assert_true(_load(data) == null, "2 used with 1 earned")
	# A chain free booster adds one more.
	data["chain_free"] = 1
	assert_true(_load(data) != null, "2 used with 1 from stars and 1 chain free booster")
	data["free_used"] = 3
	assert_true(_load(data) == null, "3 used with 2 earned")


func test_at_191_w_peak_score_below_the_score() -> void:
	_assert_refused_with("peak_score", ["41285", "0", "1"])
	var equal: Dictionary = _data()
	equal["peak_score"] = "41286"
	assert_true(_load(equal) != null, "a peak equal to the score loads")


func test_at_191_x_bad_peak_score_text() -> void:
	var ceiling: String = BigNum.pow2(_config.max_score_bits).to_decimal()
	_assert_refused_with("peak_score", [ceiling, "-1", "-50000", "050000", "", " 50000", "50000 ", "5e4", "+50000", "50000.0", "0x1F", String.chr(0xFF15) + String.chr(0xFF10), 50000, 50000.0, true, null, [], {}, ["50000"], "9".repeat(19749), "9".repeat(250000)])


func test_at_191_y_a_free_grant_without_a_star_grant() -> void:
	var data: Dictionary = _data()
	_snapshot(data)["star"] = 0
	assert_true(_load(data) == null, "free 1 with star 0")


func test_at_191_z_a_star_grant_with_chain_stars_0() -> void:
	var data: Dictionary = _data()
	data["chain_stars"] = 0
	data["chain_free"] = 0
	_snapshot(data)["free"] = 0
	assert_true(_load(data) == null, "star 1 with chain stars 0")
	# Control: with 1 chain star the same file loads.
	data["chain_stars"] = 1
	assert_true(_load(data) != null, "star 1 with chain stars 1")


func test_at_191_aa_a_star_grant_with_18_points() -> void:
	var data: Dictionary = _data()
	_snapshot(data)["free"] = 0
	_snapshot(data)["points"] = "18"
	assert_true(_load(data) == null, "star 1 with points 18")
	_snapshot(data)["points"] = "19"
	assert_true(_load(data) != null, "star 1 with points 19 and chain stars 2 (valid control)")
	data["chain_stars"] = 1
	data["chain_free"] = 0
	assert_true(_load(data) != null, "star 1 with points 19 and chain stars 1 (valid control)")


func test_at_191_ab_a_free_grant_with_38_points() -> void:
	var data: Dictionary = _data()
	_snapshot(data)["points"] = "38"
	assert_true(_load(data) == null, "free 1 with points 38")
	_snapshot(data)["points"] = "39"
	assert_true(_load(data) != null, "free 1 with points 39 (valid control)")
	data["chain_stars"] = 1
	data["chain_free"] = 1
	assert_true(_load(data) != null, "free 1, points 39, chain stars 1 and chain free 1 (valid control)")


func test_a_free_grant_needs_a_chain_free_booster() -> void:
	var data: Dictionary = _data()
	data["chain_free"] = 0
	assert_true(_load(data) == null, "free 1 with chain free 0")


func test_at_191_ac_bad_grants() -> void:
	for key: String in ["star", "free"]:
		for value: Variant in [2, 3, -1, 1.5, 0.5, 1.0000001, INF, NAN, true, false, "1", "0", "", null, [1], [], {}, 1e20]:
			var data: Dictionary = _data()
			_snapshot(data)[key] = value
			assert_true(_load(data) == null, "snapshot %s = %s (%s) refused" % [key, str(value), type_string(typeof(value))])


func test_grants_of_0_load_whatever_the_counts() -> void:
	var data: Dictionary = _data()
	data["chain_stars"] = 0
	data["chain_free"] = 0
	_snapshot(data)["star"] = 0
	_snapshot(data)["free"] = 0
	_snapshot(data)["points"] = "4"
	var loaded: RunState = _load(data)
	assert_true(loaded != null, "no grants, no chain stars, points 4")
	if loaded != null:
		assert_eq(loaded.snapshot_star, 0, "star grant 0")
		assert_eq(loaded.snapshot_free, 0, "free grant 0")


# Keys

func test_the_snapshot_keys_of_format_3_are_exact() -> void:
	for key: String in ["star", "free"]:
		var data: Dictionary = _data()
		_snapshot(data).erase(key)
		assert_true(_load(data) == null, "snapshot without %s" % key)
	var extra: Dictionary = _data()
	_snapshot(extra)["bonus"] = 1
	assert_true(_load(extra) == null, "an extra snapshot key")
	var old_snapshot: Dictionary = _data()
	old_snapshot["snapshot"] = {"cells": _snapshot(_data())["cells"], "points": "118"}
	assert_true(_load(old_snapshot) == null, "a format 3 run with a format 2 snapshot")


func test_grants_in_an_older_snapshot_are_refused() -> void:
	var data: Dictionary = _through_json(F.format_2_data(_state()))
	assert_true(_load(data) != null, "the format 2 file loads")
	_snapshot(data)["star"] = 1
	assert_true(_load(data) == null, "format 2 with star in the snapshot")
	var format_1: Dictionary = _through_json(F.format_1_data(_state()))
	assert_true(_load(format_1) != null, "the format 1 file loads")
	_snapshot(format_1)["free"] = 0
	assert_true(_load(format_1) == null, "format 1 with free in the snapshot")


# Older files (AT-192)

func test_format_2_loads_with_no_chain_counts_and_no_grants() -> void:
	var old: RunState = _state()
	var data: Dictionary = _through_json(F.format_2_data(old))
	assert_false(data.has("chain_stars") or data.has("chain_free") or data.has("peak_score"), "the file has none of the new keys")
	var loaded: RunState = _load(data)
	assert_true(loaded != null, "loads")
	if loaded == null:
		return
	assert_eq(loaded.chain_stars, 0, "chain stars 0")
	assert_eq(loaded.chain_free, 0, "chain free boosters 0")
	assert_true(loaded.peak_score.equals(loaded.score), "peak score equals the score")
	assert_eq(loaded.snapshot_star, 0, "no star grant")
	assert_eq(loaded.snapshot_free, 0, "no free grant")
	assert_eq(F.text(loaded.snapshot_points), "118", "the snapshot points are kept as plain points")
	assert_eq(loaded.free_used, 0, "free used as saved")
	assert_eq(F.text(loaded.best_at_start), "38500", "best at start as saved")


func test_format_1_loads_with_no_chain_counts_and_no_grants() -> void:
	var loaded: RunState = _load(_through_json(F.format_1_data(_state())))
	assert_true(loaded != null, "loads")
	if loaded == null:
		return
	assert_eq(loaded.chain_stars, 0, "chain stars 0")
	assert_eq(loaded.chain_free, 0, "chain free boosters 0")
	assert_true(loaded.peak_score.equals(loaded.score), "peak score equals the score")
	assert_eq(loaded.free_used, 0, "free used 0")
	assert_true(loaded.best_at_start == null, "best at start unknown")


func test_format_2_free_used_limit_is_the_d45_limit() -> void:
	# Run highest 2048 earns no free booster by itself: 1 used is refused in format 2.
	var data: Dictionary = _through_json(F.format_2_data(_state()))
	data["free_used"] = 1
	assert_true(_load(data) == null, "format 2 has no chain free boosters to count")


# Writing refuses what would not load back

func test_run_to_data_writes_a_state_that_breaks_a_rule_but_it_never_loads() -> void:
	var bad_peak: RunState = _state()
	bad_peak.peak_score = BigNum.from_int(5)
	assert_true(_load(_through_json(SaveCodec.run_to_data(bad_peak))) == null, "a peak below the score")
	var bad_free: RunState = _state()
	bad_free.chain_free = 3
	assert_true(_load(_through_json(SaveCodec.run_to_data(bad_free))) == null, "chain free above chain stars")
	var bad_grant: RunState = _state()
	bad_grant.snapshot_free = 1
	bad_grant.snapshot_star = 0
	assert_true(_load(_through_json(SaveCodec.run_to_data(bad_grant))) == null, "a free grant with no star grant")
	var null_peak: RunState = _state()
	null_peak.peak_score = null
	var data: Dictionary = SaveCodec.run_to_data(null_peak)
	assert_eq(typeof(data["peak_score"]), TYPE_NIL, "a null peak is written as null")
	assert_true(_load(_through_json(data)) == null, "and never loads")


func test_loaded_state_does_not_share_the_input() -> void:
	var data: Dictionary = _data()
	var loaded: RunState = _load(data)
	assert_true(loaded != null, "loads")
	_snapshot(data)["star"] = 0
	data["chain_stars"] = 0
	assert_eq(loaded.snapshot_star if loaded != null else -1, 1, "the grant did not move")
	assert_eq(loaded.chain_stars if loaded != null else -1, 2, "the chain stars did not move")

extends "res://tests/base_test.gd"
## The beaten list and the map's open rule (GDD D-55, 22.4, 15.1; docs/
## ARCHITECTURE.md section 18.1, TH30): ChallengeProgress. AT-207, the core
## half of AT-191 (m to s) and the worked examples MP1 to MP8. The map's
## screens are a ui test. The stop count is passed in, so these run with 30
## whatever the catalog holds.

var config: GameConfig


func before_each() -> void:
	config = GameConfig.new()


func _progress(beaten: Array) -> ChallengeProgress:
	var progress: ChallengeProgress = ChallengeProgress.new()
	progress.set_beaten(PackedInt32Array(beaten))
	return progress


func _range(first: int, last: int) -> Array:
	var stops: Array = []
	for stop: int in range(first, last + 1):
		stops.append(stop)
	return stops


## The stops (1 to 30) in each state, as lists.
func _states(progress: ChallengeProgress) -> Dictionary[int, Array]:
	var found: Dictionary[int, Array] = {
		ChallengeProgress.StopState.BEATEN: [],
		ChallengeProgress.StopState.NEXT: [],
		ChallengeProgress.StopState.OPEN: [],
		ChallengeProgress.StopState.LOCKED: [],
	}
	for stop: int in range(1, 31):
		found[progress.state_of(stop, 30, config)].append(stop)
	return found


func _assert_map(beaten: Array, next: Array, open: Array, locked: Array, label: String) -> void:
	var states: Dictionary[int, Array] = _states(_progress(beaten))
	assert_eq(states[ChallengeProgress.StopState.BEATEN], beaten, "%s: beaten" % label)
	assert_eq(states[ChallengeProgress.StopState.NEXT], next, "%s: next" % label)
	assert_eq(states[ChallengeProgress.StopState.OPEN], open, "%s: open" % label)
	assert_eq(states[ChallengeProgress.StopState.LOCKED], locked, "%s: locked" % label)


# MP1 to MP8, AT-207

func test_mp1_a_new_player() -> void:
	_assert_map([], [1], [2, 3, 4], _range(5, 30), "MP1")


func test_mp2() -> void:
	_assert_map([1, 2, 3], [4], [5, 6, 7], _range(8, 30), "MP2")


func test_mp3_a_stop_beaten_out_of_order() -> void:
	_assert_map([1, 2, 3, 5], [4], [6, 7, 8], _range(9, 30), "MP3")


func test_mp4() -> void:
	_assert_map([1, 2, 3, 5, 6, 7], [4], [8, 9, 10], _range(11, 30), "MP4")


func test_mp5_stuck_on_4() -> void:
	_assert_map([1, 2, 3, 5, 6, 7, 8], [4], [9, 10, 11], _range(12, 30), "MP5")


func test_mp6() -> void:
	_assert_map(_range(1, 10), [11], [12, 13, 14], _range(15, 30), "MP6")


func test_mp7_one_left() -> void:
	_assert_map(_range(1, 29), [30], [], [], "MP7")


func test_mp8_all_beaten() -> void:
	_assert_map(_range(1, 30), [], [], [], "MP8")
	assert_eq(_progress(_range(1, 30)).next_stop(30), 0, "no next stop")


func test_at_207_beaten_2_and_3() -> void:
	_assert_map([2, 3], [1], [4, 5, 6], _range(7, 30), "beaten {2, 3}")


func test_at_207_the_open_rule_holds_for_every_state() -> void:
	# A stop that is not beaten is open exactly when at most 3 unbeaten stops come before it.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 207
	for trial: int in 200:
		var beaten: Array = []
		for stop: int in range(1, 31):
			if rng.randi_range(0, 2) == 0:
				beaten.append(stop)
		var progress: ChallengeProgress = _progress(beaten)
		for stop: int in range(1, 31):
			var state: ChallengeProgress.StopState = progress.state_of(stop, 30, config)
			if beaten.has(stop):
				assert_eq(state, ChallengeProgress.StopState.BEATEN, "beaten stays beaten")
				continue
			var before: int = 0
			for other: int in range(1, stop):
				if not beaten.has(other):
					before += 1
			if before == 0:
				assert_eq(state, ChallengeProgress.StopState.NEXT, "no unbeaten stop before it: next")
			elif before <= 3:
				assert_eq(state, ChallengeProgress.StopState.OPEN, "%d unbeaten before: open" % before)
			else:
				assert_eq(state, ChallengeProgress.StopState.LOCKED, "%d unbeaten before: locked" % before)


## Beating stops only when they are open reaches exactly the sets the save check accepts,
## and a stop that is locked never gets in.
func test_at_207_a_thousand_random_reachable_sets() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2070
	for trial: int in 1000:
		var progress: ChallengeProgress = ChallengeProgress.new()
		for step: int in rng.randi_range(0, 45):
			var stop: int = rng.randi_range(1, 30)
			var state: ChallengeProgress.StopState = progress.state_of(stop, 30, config)
			if state == ChallengeProgress.StopState.LOCKED:
				continue
			progress.mark_beaten(stop)
		assert_true(ChallengeProgress.is_reachable(progress.beaten(), 30, config), "trial %d: %s is reachable" % [trial, progress.beaten()])
		var count: int = progress.beaten_count()
		assert_eq(count, progress.beaten().size(), "the count")


func test_a_set_built_through_locked_stops_is_not_reachable() -> void:
	# Beating a locked stop would give a set the save check refuses.
	assert_false(ChallengeProgress.is_reachable(PackedInt32Array([5]), 30, config), "{5}")
	assert_false(ChallengeProgress.is_reachable(PackedInt32Array([1, 2, 3, 9]), 30, config), "{1, 2, 3, 9}")


# Reading and writing the list

func test_mark_beaten() -> void:
	var progress: ChallengeProgress = ChallengeProgress.new()
	assert_false(progress.is_beaten(1), "nothing beaten")
	assert_true(progress.mark_beaten(3), "3 is new")
	assert_false(progress.mark_beaten(3), "3 again is not")
	assert_true(progress.mark_beaten(1), "1")
	assert_true(progress.mark_beaten(2), "2")
	assert_eq(progress.beaten(), PackedInt32Array([1, 2, 3]), "ascending whatever the order")
	assert_eq(progress.beaten_count(), 3, "3 beaten")
	assert_true(progress.is_beaten(2), "2 is beaten")
	assert_false(progress.is_beaten(4), "4 is not")
	assert_false(progress.mark_beaten(0), "stop 0 is refused")
	assert_false(progress.mark_beaten(-4), "a negative stop is refused")
	assert_eq(progress.beaten_count(), 3, "and changed nothing")


func test_beaten_returns_a_copy() -> void:
	var progress: ChallengeProgress = _progress([1, 2])
	var list: PackedInt32Array = progress.beaten()
	list.append(9)
	list[0] = 7
	assert_eq(progress.beaten(), PackedInt32Array([1, 2]), "the stored list is untouched")


func test_next_stop() -> void:
	assert_eq(ChallengeProgress.new().next_stop(30), 1, "1 for a new player")
	assert_eq(_progress([1, 2, 4]).next_stop(30), 3, "the lowest unbeaten")
	assert_eq(_progress(_range(1, 30)).next_stop(30), 0, "0 when all are beaten")
	assert_eq(ChallengeProgress.new().next_stop(0), 0, "0 with no stops at all")
	assert_eq(_progress([1, 2]).next_stop(2), 0, "a catalog of 2 stops, both beaten")


func test_set_beaten_sorts_and_drops_repeats_and_bad_numbers() -> void:
	var progress: ChallengeProgress = ChallengeProgress.new()
	progress.set_beaten(PackedInt32Array([3, 1, 3, 0, -2, 2]))
	assert_eq(progress.beaten(), PackedInt32Array([1, 2, 3]), "sorted, no repeats, no stop below 1")
	progress.set_beaten(PackedInt32Array())
	assert_eq(progress.beaten_count(), 0, "replaced, not added to")


func test_set_beaten_does_not_share_the_callers_array() -> void:
	var input: PackedInt32Array = PackedInt32Array([1, 2])
	var progress: ChallengeProgress = ChallengeProgress.new()
	progress.set_beaten(input)
	input[0] = 9
	assert_eq(progress.beaten(), PackedInt32Array([1, 2]), "unchanged")


func test_copy_shares_nothing() -> void:
	var progress: ChallengeProgress = _progress([1, 2])
	var copy: ChallengeProgress = progress.copy()
	copy.mark_beaten(3)
	assert_eq(progress.beaten(), PackedInt32Array([1, 2]), "the original is untouched")
	assert_eq(copy.beaten(), PackedInt32Array([1, 2, 3]), "the copy changed")


func test_state_of_outside_the_catalog_is_locked() -> void:
	var progress: ChallengeProgress = ChallengeProgress.new()
	assert_eq(progress.state_of(0, 30, config), ChallengeProgress.StopState.LOCKED, "stop 0")
	assert_eq(progress.state_of(31, 30, config), ChallengeProgress.StopState.LOCKED, "stop 31")
	assert_eq(progress.state_of(-1, 30, config), ChallengeProgress.StopState.LOCKED, "stop -1")
	assert_eq(progress.state_of(1, 0, config), ChallengeProgress.StopState.LOCKED, "an empty catalog")


func test_the_open_distance_is_a_tunable() -> void:
	var wide: GameConfig = GameConfig.new()
	wide.map_open_ahead = 5
	var progress: ChallengeProgress = ChallengeProgress.new()
	assert_eq(progress.state_of(6, 30, wide), ChallengeProgress.StopState.OPEN, "5 ahead are open")
	assert_eq(progress.state_of(7, 30, wide), ChallengeProgress.StopState.LOCKED, "the 7th is not")
	assert_true(ChallengeProgress.is_reachable(PackedInt32Array([6]), 30, wide), "and {6} is reachable")


# AT-191 (m) to (s), the beaten list check

func test_at_191_the_beaten_list_check() -> void:
	for good: Array in [[], [4], [1, 2, 3, 5, 6, 7], [2, 3], _range(1, 30), [3, 2, 1]]:
		assert_true(ChallengeProgress.is_reachable(PackedInt32Array(good), 30, config), "%s is valid" % [good])
	var faults: Dictionary[String, Array] = {
		"(m) the number 0": [0],
		"(n) the number 31": [31],
		"(o) a repeat": [3, 3],
		"(r) {5}": [5],
		"(s) {8}": [8],
		"a negative number": [-1, 1],
		"beaten out of reach": [1, 2, 3, 4, 9],
	}
	for label: String in faults:
		assert_false(ChallengeProgress.is_reachable(PackedInt32Array(faults[label]), 30, config), "%s is refused" % label)


func test_is_reachable_follows_the_count() -> void:
	assert_true(ChallengeProgress.is_reachable(PackedInt32Array([2]), 2, config), "2 of 2")
	assert_false(ChallengeProgress.is_reachable(PackedInt32Array([3]), 2, config), "3 of 2")
	assert_false(ChallengeProgress.is_reachable(PackedInt32Array([1]), 0, config), "no catalog")
	var hostile: PackedInt32Array = PackedInt32Array()
	hostile.resize(100000)
	hostile.fill(7)
	assert_false(ChallengeProgress.is_reachable(hostile, 30, config), "a hostile list of 100,000 repeats is refused at once")

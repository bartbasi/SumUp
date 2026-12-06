extends "res://tests/base_test.gd"
## The 30 shipped challenges (GDD 22.3, AT-202 to AT-206). The data is written by the
## Java generator in tools/challenges/java. The report it writes (tools/challenges/report.json)
## holds the slow measures (exact OPT, 10,000 playouts, shuffles, blind, bonus off). This file
## checks the structure, replays every recorded line on ChallengeRules, checks G1 and G2
## in GDScript, and checks that the report records every criterion and every ladder step.

const Greedy := preload("res://tools/challenges/greedy.gd")
const SimScript := preload("res://tools/challenges/sim.gd")
const REPORT: String = "res://tools/challenges/report.json"

## GDD 22.3, stops 1 to 30.
const MOVES: Array = [3, 3, 5, 3, 5, 3, 10, 5, 3, 10, 5, 3, 5, 10, 3, 5, 10, 3, 5, 10, 3, 10, 5, 3, 10, 5, 10, 5, 10, 10]
const TIERS: Array = [1, 1, 1, 2, 1, 2, 1, 2, 3, 1, 2, 3, 3, 2, 4, 3, 2, 4, 4, 3, 5, 3, 4, 5, 4, 5, 4, 5, 5, 5]
const ROWS: Array = [5, 5, 5, 5, 5, 5, 6, 5, 5, 6, 5, 5, 6, 6, 5, 6, 6, 5, 6, 6, 5, 6, 6, 5, 6, 6, 6, 6, 6, 6]
## The highest tile as an exponent per tier (16, 16, 32, 32, 64).
const TOP_EXPONENT: Array = [4, 4, 5, 5, 6]

const CRITERIA: Array = [
	"target_share_of_opt", "opt_or_bf", "g1_share_of_target", "g2_share_of_target", "l2_below_target",
	"r_reaches_target", "r_same_win_count_twice", "dead_first_moves", "chains_using_dropped_tile",
	"order_shuffles_below_target", "drop_blind_below_target", "bonus_off_below_target",
	"variety_chain_4_tiles_3_values", "long_chain_in_line", "strong_form_fewer_moves_below_target",
	"weak_form_line_without_last_chain_below_target", "beatable_line_replays", "structure_and_stop_table",
]


func _config() -> GameConfig:
	return GameConfig.new()


func test_at_202_the_shipped_data_is_valid() -> void:
	assert_eq(ChallengeCatalog.count(), 30, "30 stops")
	assert_null(ChallengeCatalog.get_def(0))
	assert_null(ChallengeCatalog.get_def(31))
	var counts: Dictionary = {3: 0, 5: 0, 10: 0}
	for stop: int in range(1, ChallengeCatalog.count() + 1):
		var def: ChallengeDef = ChallengeCatalog.get_def(stop)
		var where: String = "stop %d" % stop
		assert_not_null(def, where)
		if def == null:
			continue
		assert_eq(def.stop, stop, where + " number")
		assert_eq(def.moves, MOVES[stop - 1], where + " moves")
		assert_eq(def.rows, ROWS[stop - 1], where + " rows")
		assert_eq(def.tier, TIERS[stop - 1], where + " tier")
		assert_eq(def.columns, 5, where + " columns")
		assert_true(def.is_valid(), where + " is a valid definition")
		counts[def.moves] += 1
		var top: int = TOP_EXPONENT[def.tier - 1]
		assert_eq(def.cells.size(), def.rows * 5, where + " cells")
		assert_eq(def.queues.size(), 5, where + " queues")
		var seen: Dictionary = {}
		for tile: int in def.cells:
			assert_true(tile >= 1 and tile <= top, where + " board tile in range")
			seen[tile] = true
		for queue: PackedInt64Array in def.queues:
			assert_true(queue.size() >= 6 and queue.size() <= 30, where + " queue length")
			for tile: int in queue:
				assert_true(tile >= 1 and tile <= top, where + " queue tile in range")
				seen[tile] = true
		for exponent: int in range(1, top + 1):
			assert_true(seen.has(exponent), where + " holds the value 2^%d" % exponent)
		assert_true(CoreRules.has_valid_move(def.cells, BigNum.zero(), def.config_for(_config())), where + " has a valid move")
		assert_false(def.target.is_zero(), where + " target")
	assert_eq(counts[3], 10)
	assert_eq(counts[5], 10)
	assert_eq(counts[10], 10)


func test_at_203_every_recorded_line_wins() -> void:
	var config: GameConfig = _config()
	for stop: int in range(1, ChallengeCatalog.count() + 1):
		var def: ChallengeDef = ChallengeCatalog.get_def(stop)
		var where: String = "stop %d" % stop
		var attempt: ChallengeState = ChallengeRules.start(def)
		assert_not_null(attempt, where + " starts")
		if attempt == null:
			continue
		assert_true(def.line.size() >= 1 and def.line.size() <= def.moves, where + " line length")
		var before_last: BigNum = BigNum.zero()
		for index: int in def.line.size():
			before_last = attempt.run.score
			var result: MoveResult = ChallengeRules.commit_chain(attempt, def.line_chain(index), def.config_for(config))
			assert_true(result.accepted, where + " chain %d is valid when played" % index)
			if not result.accepted:
				break
			if index < def.line.size() - 1:
				assert_eq(attempt.status, ChallengeState.Status.PLAYING, where + " still playing")
		assert_eq(attempt.status, ChallengeState.Status.WON, where + " is won after the line")
		# The weak form of criterion 2: the line without its last chain is below the target.
		assert_true(before_last.compare(def.target) < 0, where + " needs its last chain")


func test_at_205_the_solver_is_right_on_a_known_board() -> void:
	var def: ChallengeDef = ChallengeCatalog.test_def()
	def.moves = 1
	var queues: Array[PackedInt32Array] = []
	for queue: PackedInt64Array in def.queues:
		var copy: PackedInt32Array = PackedInt32Array()
		for tile: int in queue:
			copy.append(tile)
		queues.append(copy)
	var sim: RefCounted = SimScript.make(def.rows, queues)
	var cells: PackedInt32Array = PackedInt32Array()
	for tile: int in def.cells:
		cells.append(tile)
	var moves: PackedInt64Array = sim.enumerate(cells)
	var points: Array = []
	for index: int in moves.size() / 4:
		points.append(moves[index * 4 + 2])
	points.sort()
	assert_eq(points, [16, 16, 16, 16, 24, 24, 32, 44], "the 8 distinct first moves of CHX")
	assert_eq(Greedy.play(def, false), 44, "G1 picks the 44 point chain")
	assert_eq(Greedy.play(def, true), 44, "G2 picks the 44 point chain")
	# A 1 move challenge with target 45 cannot be won: the best chain is 44.
	assert_true(points[points.size() - 1] < 45, "OPT 44 is below 45")


func test_at_206_the_path_ramps_and_mixes_the_lengths() -> void:
	var expected: Array = [3, 3, 5, 3, 5, 3, 10, 5, 3, 10, 5, 3, 5, 10, 3, 5, 10, 3, 5, 10, 3, 10, 5, 3, 10, 5, 10, 5, 10, 10]
	var last_tier: Dictionary = {3: 0, 5: 0, 10: 0}
	for stop: int in range(1, ChallengeCatalog.count() + 1):
		var def: ChallengeDef = ChallengeCatalog.get_def(stop)
		assert_eq(def.moves, expected[stop - 1], "stop %d moves" % stop)
		assert_true(def.tier >= last_tier[def.moves], "stop %d: the tier never falls inside its length" % stop)
		last_tier[def.moves] = def.tier
		if stop >= 3:
			var a: int = ChallengeCatalog.get_def(stop - 2).moves
			var b: int = ChallengeCatalog.get_def(stop - 1).moves
			assert_false(a == b and b == def.moves, "no three in a row of one length at stop %d" % stop)
		if stop <= 6:
			assert_true(def.tier <= 2, "the first 6 stops are tier 1 or 2")
		if stop >= 26:
			assert_true(def.tier >= 4, "the last 5 stops are tier 4 or 5")


func _report() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REPORT))
	if parsed is Dictionary:
		return parsed
	return {}


## The number at the start of a text such as "at least 6", "70%" or "3 of 10". -1 when none.
func _number(text: String) -> float:
	var digits: String = ""
	var started: bool = false
	for index: int in text.length():
		var character: String = text[index]
		if (character >= "0" and character <= "9") or (started and character == "."):
			digits += character
			started = true
		elif started:
			break
	return float(digits) if digits != "" else -1.0


func test_at_204_the_report_records_every_criterion_and_every_ladder_step() -> void:
	var report: Dictionary = _report()
	assert_true(report.has("stops"), "the report loads")
	if not report.has("stops"):
		return
	var stops: Array = report["stops"]
	assert_eq(stops.size(), 30, "one entry per stop")
	for entry: Dictionary in stops:
		var stop: int = int(entry["stop"])
		var where: String = "stop %d" % stop
		assert_true(entry.has("claim") and entry.has("search_seconds") and entry.has("boards_tried"), where + ": claim, search time, boards tried")
		assert_true(bool(entry["solved"]), where + " is solved: every criterion holds at the threshold used")
		var def: ChallengeDef = ChallengeCatalog.get_def(stop)
		var tier: int = def.tier
		var length_index: int = 0 if def.moves == 3 else (1 if def.moves == 5 else 2)
		var by_name: Dictionary = {}
		for criterion: Dictionary in entry["criteria"]:
			by_name[criterion["name"]] = criterion
		var steps_seen: Dictionary = {}
		for name: String in CRITERIA:
			assert_true(by_name.has(name), where + ": the report lists " + name)
			if not by_name.has(name):
				continue
			var criterion: Dictionary = by_name[name]
			var status: String = criterion["status"]
			assert_ne(status, "NOT MET", where + ": " + name + " holds at the threshold used")
			if status.begins_with("met by ladder step "):
				steps_seen[int(status.substr(19).split(" ")[0])] = true
			else:
				assert_eq(status, "met as written", where + ": " + name + " status")
				assert_eq(criterion["written"], criterion["used"], where + ": " + name + " used the written threshold")
		# Every ladder step used is recorded in the entry and shows on a criterion, and the other way round.
		var ladder: Dictionary = entry["ladder"]
		for step_key: String in ladder.keys():
			var step: int = int(step_key.substr(5))
			assert_true(steps_seen.has(step), where + ": ladder step %d is used and shows on a criterion" % step)
		for step: int in steps_seen.keys():
			assert_true(ladder.has("step_%d" % step), where + ": criterion cites ladder step %d, which the entry records" % step)
		# The target is the rounded up share of OPT or BF.
		var share: float = _number(by_name["target_share_of_opt"]["used"])
		var opt: int = int(entry["opt_or_bf"])
		assert_eq(int(entry["target"]), (int(share) * opt + 99) / 100, where + ": target is the rounded up share")
		assert_eq(int(entry["target"]), def.target.to_int(), where + ": the report and the data agree on the target")
		# Floors: a used threshold never passes its floor (22.3).
		var floors: Dictionary = {
			"order_shuffles_below_target": 5.0,
			"chains_using_dropped_tile": [1.0, 2.0, 3.0][length_index],
		}
		for name: String in floors.keys():
			assert_true(_number(by_name[name]["used"]) >= floors[name], where + ": " + name + " stays at or above its floor")
		assert_true(_number(by_name["target_share_of_opt"]["used"]) >= [70.0, 70.0, 60.0][length_index], where + ": share floor")
		assert_true(_number(by_name["dead_first_moves"]["used"]) >= [40.0, 30.0, 20.0][length_index], where + ": dead move floor")
		assert_true(_number(by_name["g1_share_of_target"]["used"]) <= 95.0, where + ": G share cap")
		assert_true(_number(by_name["r_reaches_target"]["used"]) <= 10.0, where + ": R cap")
		# The claim kind is right for the length.
		if def.moves == 10:
			assert_true(String(entry["claim"]).begins_with("best found"), where + ": 10 move stops say best found")
		elif not ladder.has("step_1"):
			assert_true(String(entry["claim"]).begins_with("exact"), where + ": exact claim")
		assert_true(tier >= 1)


func test_at_204_greedy_fails_in_gdscript_and_matches_the_report() -> void:
	var report: Dictionary = _report()
	if not report.has("stops"):
		fail("the report does not load")
		return
	for entry: Dictionary in report["stops"]:
		var stop: int = int(entry["stop"])
		var def: ChallengeDef = ChallengeCatalog.get_def(stop)
		var g1: int = Greedy.play(def, false)
		var g2: int = Greedy.play(def, true)
		assert_true(g1 < def.target.to_int(), "stop %d: G1 below the target" % stop)
		assert_true(g2 < def.target.to_int(), "stop %d: G2 below the target" % stop)
		assert_eq(g1, int(entry["g1"]), "stop %d: GDScript G1 equals the Java G1" % stop)
		assert_eq(g2, int(entry["g2"]), "stop %d: GDScript G2 equals the Java G2" % stop)

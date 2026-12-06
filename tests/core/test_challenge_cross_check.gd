extends "res://tests/base_test.gd"
## The Java solver's simulation against the game's rules. The fixture
## tests/core/fixtures/challenge_cross_check.json is written by
## tools/challenges/java/Fixture.java: random challenge definitions and random
## lines (plain, long chains of 4 to 16 tiles and more, 3 or more values, wrapped
## queues, dead ends, refused chains). Every step is replayed on ChallengeRules and
## every field is compared. If they ever disagree, the Java is wrong.

const FIXTURE: String = "res://tests/core/fixtures/challenge_cross_check.json"


func _load() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(FIXTURE)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	return parsed


func _longs(source: Array) -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array()
	for value: Variant in source:
		out.append(int(value))
	return out


func _def_of(data: Dictionary) -> ChallengeDef:
	var def: ChallengeDef = ChallengeDef.new()
	def.moves = int(data["moves"])
	def.rows = int(data["rows"])
	def.columns = 5
	def.target = BigNum.from_int(int(data["target"]))
	def.cells = _longs(data["cells"])
	var queues: Array[PackedInt64Array] = []
	for queue: Variant in data["queues"]:
		queues.append(_longs(queue))
	def.queues = queues
	return def


func _status_code(status: ChallengeState.Status) -> int:
	return int(status)


func test_at_cross_check_java_matches_challenge_rules() -> void:
	var data: Dictionary = _load()
	assert_true(data.has("cases"), "the fixture loads")
	if not data.has("cases"):
		return
	var config: GameConfig = GameConfig.new()
	var steps: int = 0
	var refused: int = 0
	var longest: int = 0
	for case_index: int in data["cases"].size():
		var data_case: Dictionary = data["cases"][case_index]
		var def: ChallengeDef = _def_of(data_case)
		var attempt: ChallengeState = ChallengeRules.start(def)
		if attempt == null:
			fail("case %d: the definition is refused" % case_index)
			return
		for step_index: int in data_case["steps"].size():
			var step: Dictionary = data_case["steps"][step_index]
			var chain: Array[Vector2i] = []
			for cell_index: Variant in step["chain"]:
				chain.append(CoreRules.cell_of(int(cell_index), 5))
			var where: String = "case %d step %d" % [case_index, step_index]
			var before: PackedInt64Array = attempt.run.cells.duplicate()
			var result: MoveResult = ChallengeRules.commit_chain(attempt, chain, def.config_for(config))
			if not bool(step["valid"]):
				refused += 1
				if result.accepted or attempt.run.cells != before:
					fail(where + ": a refused chain was accepted or changed the board")
					return
				continue
			steps += 1
			longest = maxi(longest, chain.size())
			if not result.accepted:
				fail(where + ": the rules refused a chain the Java plays")
				return
			if attempt.run.score.to_decimal() != str(int(step["score"])):
				fail(where + ": score " + attempt.run.score.to_decimal() + " expected " + str(int(step["score"])))
				return
			if result.points.to_decimal() != str(int(step["points"])):
				fail(where + ": points " + result.points.to_decimal() + " expected " + str(int(step["points"])))
				return
			if attempt.moves_left != int(step["moves_left"]):
				fail(where + ": moves left")
				return
			if _status_code(attempt.status) != int(step["status"]):
				fail(where + ": status %d expected %d" % [_status_code(attempt.status), int(step["status"])])
				return
			if attempt.run.cells != _longs(step["cells"]):
				fail(where + ": the board differs")
				return
			var positions: PackedInt64Array = _longs(step["positions"])
			for column: int in 5:
				if attempt.positions[column] != positions[column]:
					fail(where + ": the queue position of column %d" % column)
					return
	assert_true(steps > 2000, "enough steps were replayed (%d)" % steps)
	assert_true(refused > 100, "refused chains were replayed (%d)" % refused)
	assert_true(longest >= 16, "chains of 16 tiles or more were replayed")

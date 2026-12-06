extends "res://tests/base_test.gd"
## Random play on ChallengeSession: a few thousand legal moves over many seeds
## and definitions. It never errors, every attempt ends in WON or one of the
## two losses, the signals follow the contract on every move, and a restart
## replays the same drops (D-52: a challenge has no random part).

const F := preload("res://tests/core/core_fixtures.gd")
const BF := preload("res://tests/boosters/booster_fixtures.gd")

var total_moves: int = 0


## A random valid definition: 4 to 8 rows of tiles 2 to 32, five queues of 1 to 9
## tiles, 1 to 10 moves and a target some moves away.
func _random_def(pick: RandomNumberGenerator) -> ChallengeDef:
	var def: ChallengeDef = ChallengeDef.new()
	def.rows = pick.randi_range(4, 8)
	def.moves = pick.randi_range(1, 10)
	def.target = F.big(pick.randi_range(1, 600))
	var top: int = pick.randi_range(2, 5)
	for attempt: int in 50:
		def.cells = PackedInt64Array()
		for index: int in def.rows * 5:
			def.cells.append(pick.randi_range(1, top))
		if def.is_valid():
			break
	def.queues = []
	for column: int in 5:
		var queue: PackedInt64Array = PackedInt64Array()
		for position: int in pick.randi_range(1, 9):
			queue.append(pick.randi_range(1, top))
		def.queues.append(queue)
	return def


## Plays one attempt to its end with random chains, checking every move. Returns the
## final status, or -1 when a check failed.
func _play(session: ChallengeSession, recorder: BF.Recorder, pick: RandomNumberGenerator, label: String) -> int:
	var last_score: BigNum = BigNum.zero()
	var last_moves: int = session.moves_left()
	for step: int in 40:
		if session.attempt().status != ChallengeState.Status.PLAYING:
			break
		var chain: Array[Vector2i] = BF.random_chain(session.state.cells, session.state.score, session.config, pick, 6)
		if chain.size() < 2:
			fail("%s: no chain on a board the attempt calls playable" % label)
			return -1
		if pick.randi_range(0, 6) == 0:
			var junk: Array[Vector2i] = [chain[0]]
			var before: RunState = session.state.copy()
			assert_eq(session.commit_chain(junk).refusal, &"invalid_chain", "%s: a one tile chain is refused" % label)
			assert_true(session.state.equals(before), "%s: and changes nothing" % label)
		recorder.clear()
		session.begin_drag()
		var result: MoveResult = session.commit_chain(chain)
		if not result.accepted:
			fail("%s: a chain from joinable_cells was refused: %s" % [label, result.refusal])
			return -1
		total_moves += 1
		assert_eq(session.moves_left(), last_moves - 1, "%s: one move used" % label)
		last_moves = session.moves_left()
		assert_true(session.state.score.compare(last_score) > 0, "%s: the score went up" % label)
		last_score = session.state.score
		assert_eq(result.moves_left, session.moves_left(), "%s: the result reports the moves left" % label)
		assert_eq(result.drop_positions, session.attempt().positions, "%s: and the positions" % label)
		assert_false(session.state.cells.has(0), "%s: the board is full after the drops" % label)
		assert_eq(session.state.cells.size(), session.config.cell_count(), "%s: the board keeps its size" % label)
		var won: bool = session.attempt().status == ChallengeState.Status.WON
		assert_eq(recorder.count("save_requested"), 1 if won else 0, "%s: save_requested exactly on a win" % label)
		assert_eq(recorder.count("run_ended") + recorder.count("offer_changed") + recorder.count("challenge_ended"), 0, "%s: nothing ends before the view shows it" % label)
		assert_eq(result.run_ends, session.attempt().status != ChallengeState.Status.PLAYING, "%s: run_ends marks the last move" % label)
		assert_true(session.is_waiting_for_view(), "%s: waiting for the view" % label)
		session.move_shown()
		if session.attempt().status == ChallengeState.Status.PLAYING:
			assert_eq(session.phase(), ChallengeSession.Phase.PLAYING, "%s: still playing" % label)
			assert_eq(recorder.count("challenge_ended"), 0, "%s: no end yet" % label)
	var status: ChallengeState.Status = session.attempt().status
	assert_true(status != ChallengeState.Status.PLAYING, "%s: the attempt ended" % label)
	assert_eq(session.phase(), ChallengeSession.Phase.ENDED, "%s: ENDED" % label)
	assert_eq(recorder.ended, [status] as Array[int], "%s: challenge_ended once with the status" % label)
	assert_eq(recorder.count("run_ended"), 0, "%s: never run_ended" % label)
	assert_eq(recorder.count("offer_changed"), 0, "%s: never offer_changed" % label)
	if status == ChallengeState.Status.WON:
		assert_true(session.state.score.compare(session.target()) >= 0, "%s: a win reached the target" % label)
	else:
		assert_true(session.state.score.compare(session.target()) < 0, "%s: a loss is below the target" % label)
		assert_true(session.moves_left() == 0 or not CoreRules.has_valid_move(session.state.cells, session.state.score, session.config), "%s: a loss has a reason" % label)
		if session.moves_left() == 0:
			assert_eq(status, ChallengeState.Status.LOST_OUT_OF_MOVES, "%s: no moves left reads Out of moves" % label)
	return status


func test_random_play_over_seeds() -> void:
	var counts: Dictionary = {}
	for seed_value: int in range(1, 201):
		var pick: RandomNumberGenerator = RandomNumberGenerator.new()
		pick.seed = seed_value
		var def: ChallengeDef = _random_def(pick)
		if not def.is_valid():
			continue
		var session: ChallengeSession = ChallengeSession.new()
		session.rng.set_seed(seed_value)
		var rng_state: int = session.rng.get_state()
		var recorder: BF.Recorder = BF.Recorder.new()
		recorder.watch(session)
		session.start_challenge(def)
		session.move_shown()
		var first_cells: PackedInt64Array = session.state.cells.duplicate()
		# Three tries of the same definition: the same random plan of chains gives the same result.
		var outcomes: Array[int] = []
		for attempt: int in 3:
			var plan: RandomNumberGenerator = RandomNumberGenerator.new()
			plan.seed = seed_value * 7
			var status: int = _play(session, recorder, plan, "seed %d try %d" % [seed_value, attempt])
			outcomes.append(status)
			counts[status] = int(counts.get(status, 0)) + 1
			if failures.size() > 0:
				return
			session.restart()
			session.move_shown()
			assert_eq(session.state.cells, first_cells, "seed %d: restart gives the start board" % seed_value)
			assert_eq(session.attempt().positions, PackedInt32Array([0, 0, 0, 0, 0]), "seed %d: and the start positions" % seed_value)
			recorder.clear()
		assert_eq(outcomes[0], outcomes[1], "seed %d: the same moves give the same result" % seed_value)
		assert_eq(outcomes[1], outcomes[2], "seed %d: every time" % seed_value)
		assert_eq(session.rng.get_state(), rng_state, "seed %d: the random generator was never used" % seed_value)
		session.leave()
		assert_eq(session.phase(), ChallengeSession.Phase.NONE, "seed %d: left" % seed_value)
	assert_true(total_moves >= 2000, "a few thousand legal moves were played: %d" % total_moves)
	assert_true(counts.has(ChallengeState.Status.WON) and counts.has(ChallengeState.Status.LOST_OUT_OF_MOVES), "wins and out of moves losses both happened: %s" % str(counts))
	print("    challenge random play: %d moves, outcomes %s" % [total_moves, str(counts)])

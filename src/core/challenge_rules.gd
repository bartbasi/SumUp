class_name ChallengeRules extends RefCounted
## Playing a challenge attempt (GDD D-53, TH28). All static. No random
## numbers, no records, no files: a challenge has no boosters, no Undo, no
## stars, no small tile clearing and no spawn window. The chain rules, the
## merge result and the chain bonus are the standard game's.


## A fresh attempt at its start: the start board, score 0, all the moves,
## every queue position 0. null when the definition does not pass is_valid().
static func start(def: ChallengeDef) -> ChallengeState:
	if def == null or not def.is_valid():
		return null
	var attempt: ChallengeState = ChallengeState.new()
	attempt.def = def
	attempt.run = RunState.create(def.cells, BigNum.zero(), PackedInt64Array(), null, 0, def.columns)
	attempt.moves_left = def.moves
	attempt.positions = PackedInt32Array()
	attempt.positions.resize(def.columns)
	attempt.positions.fill(0)
	attempt.status = ChallengeState.Status.PLAYING
	return attempt


## D-53 steps 1 to 6. Refuses (&"invalid_chain", or &"not_now" when the attempt is over) and changes nothing.
## config is def.config_for(the game's config). Uses no random numbers and touches no records.
## The result lists the drops in the order they left the queues: column by column from the left,
## the lowest landing cell first (spawn_cells, spawn_values), and reports moves_left and drop_positions.
static func commit_chain(attempt: ChallengeState, chain: Array[Vector2i], config: GameConfig) -> MoveResult:
	var result: MoveResult = MoveResult.new()
	result.kind = MoveResult.Kind.CHAIN
	result.chain = chain.duplicate()
	if attempt == null or attempt.def == null:
		result.refusal = &"not_now"
		return result
	var run: RunState = attempt.run
	result.cells_before = run.cells.duplicate()
	result.cells_after = run.cells.duplicate()
	result.moves_left = attempt.moves_left
	result.drop_positions = attempt.positions.duplicate()
	if attempt.status != ChallengeState.Status.PLAYING or attempt.moves_left < 1:
		result.refusal = &"not_now"
		return result
	var shaped: bool = RunRules._fits(run, config) and config.rows == attempt.def.rows
	if not shaped or not CoreRules.is_valid_chain(run.cells, run.score, chain, config):
		result.refusal = &"invalid_chain"
		result.has_valid_move = CoreRules.has_valid_move(run.cells, run.score, config)
		return result

	var values: PackedInt64Array = RunRules._values_of(run, chain, config)
	var reward: ChainReward = ChainBonus.reward(values, config, false)
	var last: Vector2i = chain[chain.size() - 1]
	var value: int = CoreRules.merge_result(values)
	# Step 1: the points, sum plus bonus.
	run.score = run.score.add(reward.points)
	run.peak_score = run.score
	# Step 2: the result on the last cell, the other chain cells emptied.
	var board: PackedInt64Array = run.cells.duplicate()
	board[CoreRules.index_of(last, config.columns)] = value
	for position: int in chain.size() - 1:
		var cell: Vector2i = chain[position]
		board[CoreRules.index_of(cell, config.columns)] = 0
		result.emptied.append(cell)
	run.cells = board
	# Step 3: gravity. Step 4: the drops from the queues.
	RunRules.gravity(run, result, config)
	_drop(attempt, result, config)
	# Step 5: one move used. Step 6: win and loss, the win first.
	attempt.moves_left -= 1
	if run.score.compare(attempt.def.target) >= 0:
		attempt.status = ChallengeState.Status.WON
	elif attempt.moves_left < 1:
		attempt.status = ChallengeState.Status.LOST_OUT_OF_MOVES
	elif not CoreRules.has_valid_move(run.cells, run.score, config):
		attempt.status = ChallengeState.Status.LOST_NO_MOVES

	result.accepted = true
	result.points = reward.points
	result.reward = reward
	result.result_cell = last
	result.result_value = value
	result.cells_after = run.cells.duplicate()
	result.has_valid_move = CoreRules.has_valid_move(run.cells, run.score, config)
	result.moves_left = attempt.moves_left
	result.drop_positions = attempt.positions.duplicate()
	return result


## D-52: each column with empty cells (all at the top after gravity) takes its
## queue's next tiles in order. The first lands lowest, the next above it.
static func _drop(attempt: ChallengeState, result: MoveResult, config: GameConfig) -> void:
	var run: RunState = attempt.run
	var board: PackedInt64Array = run.cells.duplicate()
	for column: int in config.columns:
		var landing: int = config.rows - 1
		while landing >= 0 and board[CoreRules.index_of(Vector2i(column, landing), config.columns)] != 0:
			landing -= 1
		while landing >= 0:
			var tile: int = attempt._take(column)
			var cell: Vector2i = Vector2i(column, landing)
			board[CoreRules.index_of(cell, config.columns)] = tile
			result.spawn_cells.append(cell)
			result.spawn_values.append(tile)
			landing -= 1
	run.cells = board

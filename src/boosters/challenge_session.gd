class_name ChallengeSession extends GameSession
## One challenge attempt (GDD D-52, D-53, docs/ARCHITECTURE.md section 18.2).
## A GameSession, so BoardController and the screens drive it through the same
## methods and signals. Phases are NONE, PLAYING and ENDED only.
##
## It never uses the random generator, never touches the records and never
## emits run_ended or offer_changed. save_requested comes on the winning move
## only (the App marks the stop beaten on it, D-57). challenge_ended comes
## from move_shown(), after the view showed the last move.
##
## Order of signals for a move that is accepted: move_resolved, status_changed,
## and on a win save_requested, as in a run (flow rule 2). The board's show
## gate holds the move until the save handlers have run.

signal challenge_ended(status: ChallengeState.Status)    # after the view showed the last move: WON or one of the two losses

var _base_config: GameConfig
var _def: ChallengeDef = null
var _attempt: ChallengeState = null


## The same arguments as GameSession so a caller can build either one. The
## records argument is ignored: a challenge has a private Records that nothing
## reads or saves.
@warning_ignore("shadowed_variable")
func _init(config: GameConfig = null, rng: RunRandom = null, _records: Records = null) -> void:
	super(config, rng, Records.new())
	_base_config = self.config


## A fresh attempt. Does nothing for a null or invalid definition (the running
## attempt, if any, goes on). Emits run_started (every cell a spawn) and
## status_changed, and waits for move_shown(). No save_requested.
func start_challenge(def: ChallengeDef) -> void:
	var fresh: ChallengeState = ChallengeRules.start(def)
	if fresh == null:
		return
	_leave_flow(Phase.PLAYING)
	_def = def
	_attempt = fresh
	config = def.config_for(_base_config)
	state = fresh.run
	var result: MoveResult = MoveResult.new()
	result.kind = MoveResult.Kind.NEW_RUN
	result.accepted = true
	result.cells_before = state.cells.duplicate()
	result.cells_after = state.cells.duplicate()
	for column: int in config.columns:
		for row: int in config.rows:
			var cell: Vector2i = Vector2i(column, row)
			result.spawn_cells.append(cell)
			result.spawn_values.append(state.value_at(cell))
	result.has_valid_move = CoreRules.has_valid_move(state.cells, state.score, config)
	result.moves_left = _attempt.moves_left
	result.drop_positions = _attempt.positions.duplicate()
	_phase = Phase.PLAYING
	_waiting = true
	run_started.emit(result)
	status_changed.emit()


## D-53 Tries: the same challenge from its start. Does nothing with no attempt.
func restart() -> void:
	if _def == null:
		return
	start_challenge(_def)


## Drops the attempt: phase NONE and an empty state. No signal but what
## leaving the flow emits.
func leave() -> void:
	_leave_flow(Phase.NONE)
	_def = null
	_attempt = null
	state = _empty_state()


## The challenge being played, or null with no attempt.
func definition() -> ChallengeDef:
	return _def


## The attempt, or null with none. Read only outside this class.
func attempt() -> ChallengeState:
	return _attempt


func moves_left() -> int:
	return _attempt.moves_left if _attempt != null else 0


## The score to reach, or 0 with no attempt.
func target() -> BigNum:
	return _def.target if _def != null else BigNum.zero()


## The next config.next_tiles_shown tiles of the column's queue, the next to
## drop first. Empty with no attempt or for a column that does not exist.
func next_tiles(column: int) -> PackedInt64Array:
	if _attempt == null:
		return PackedInt64Array()
	return _attempt.next_tiles(column, config.next_tiles_shown)


func is_challenge() -> bool:
	return true


## A challenge has no new run: start_challenge() is the way in.
func start_new_run() -> void:
	pass


## A challenge is never saved, so there is nothing to resume.
func resume(_saved: RunState) -> void:
	pass


## A challenge is not held by Home. Returns null.
func suspend() -> RunState:
	return null


## D-49 before the lift, as in a run, but no star and no free booster (D-53).
func chain_reward(chain: Array[Vector2i]) -> ChainReward:
	var values: PackedInt64Array = _built_values(chain)
	if values.is_empty():
		return null
	return ChainBonus.reward(values, config, false)


## D-53. Commits the chain through ChallengeRules. Refused with &"not_now"
## outside PLAYING or while waiting for the view, and with &"invalid_chain" for
## a chain the rules refuse; neither emits anything. An accepted move emits
## move_resolved and status_changed, and save_requested when it won.
func commit_chain(chain: Array[Vector2i]) -> MoveResult:
	_dragging = false
	if _attempt == null or _phase != Phase.PLAYING or _waiting:
		var refused: MoveResult = MoveResult.new()
		refused.kind = MoveResult.Kind.CHAIN
		refused.refusal = &"not_now"
		refused.chain = chain.duplicate()
		refused.cells_before = state.cells.duplicate()
		refused.cells_after = state.cells.duplicate()
		refused.has_valid_move = CoreRules.has_valid_move(state.cells, state.score, config)
		return refused
	var result: MoveResult = ChallengeRules.commit_chain(_attempt, chain, config)
	if not result.accepted:
		return result
	result.run_ends = _attempt.status != ChallengeState.Status.PLAYING
	_waiting = true
	move_resolved.emit(result)
	status_changed.emit()
	if _attempt.status == ChallengeState.Status.WON:
		save_requested.emit()
	return result


## A challenge has no boosters.
func press_booster(_id: StringName) -> MoveResult:
	return null


## A challenge has no targeting.
func tap_cell(_cell: Vector2i) -> MoveResult:
	return null


func booster_statuses() -> Array[BoosterStatus]:
	var none: Array[BoosterStatus] = []
	return none


func stars() -> int:
	return 0


func free_held() -> int:
	return 0


## The view finished showing the last move. If the attempt is over the phase
## becomes ENDED and challenge_ended is emitted; otherwise play goes on.
func move_shown() -> void:
	if not _waiting:
		return
	_waiting = false
	if _attempt == null or _attempt.status == ChallengeState.Status.PLAYING:
		return
	_leave_flow(Phase.ENDED)
	status_changed.emit()
	challenge_ended.emit(_attempt.status)

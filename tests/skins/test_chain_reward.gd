extends "res://tests/base_test.gd"
## The chain reward on the board (DESIGN_SYSTEM.md 15.3, 15.5, ARCHITECTURE.md
## 18.3): set_chain_reward before the lift and play_reward after it, in every
## skin, on boards of 5 columns by 5, 6 and 8 rows.

const CommonBoardView: GDScript = preload("res://src/skins/common/common_board_view.gd")
const COLUMNS: int = 5
## L6 (DESIGN_SYSTEM.md 15.2): the board part runs at most this long.
const LIMIT_BOARD_TOTAL: float = 1.8
const LIMIT_SHAKE_PX: float = 10.0
const LIMIT_BREATH: float = 1.014
const FRAME: float = 1.0 / 60.0

var _nodes: Array[Node] = []


func after_each() -> void:
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.free()
	_nodes.clear()


func test_play_reward_at_every_level_on_5_by_5_5_by_6_and_5_by_8_boards() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		for rows: int in [5, 6, 8]:
			var board: CommonBoardView = _board(skin_id, rows)
			var base_children: int = board.get_child_count()
			for level: int in range(1, 6):
				board.set_board(_filled(rows, 3))
				var chain: Array[Vector2i] = _chain(4 + level, rows)
				var length: float = board.play_reward(_reward(level, level + 4), chain, chain.back())
				var label: String = "%s %d rows level %d" % [skin_id, rows, level]
				assert_true(length > 0.0 and length <= LIMIT_BOARD_TOTAL, "%s: returns %.2f s, at most 1.8" % [label, length])
				assert_eq(board.get_child_count(), base_children + 1, "%s: one layer node" % label)
				_run(board, length)
				assert_eq(board.get_child_count(), base_children, "%s: no node left after the return time" % label)
				for index: int in COLUMNS * rows:
					assert_eq(board.value_at(Vector2i(index % COLUMNS, index / COLUMNS)), 3, "%s: tile %d untouched" % [label, index])


func test_level_5_at_step_10_returns_at_most_1_8_seconds_in_every_skin() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		board.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(40, 8)
		var length: float = board.play_reward(_reward(5, 10), chain, chain.back())
		assert_true(length <= LIMIT_BOARD_TOTAL, "%s: %.3f s" % [skin_id, length])
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var row: Dictionary = skin.motion_spec(&"reward_5")
		var expected: float = float(row["delay"]) + float(row["duration"]) + float(row.get("time_step", 0.0)) * 5.0
		assert_true(length >= expected - 0.0001, "%s: at least the row's own length %.3f" % [skin_id, expected])


func test_level_0_and_a_missing_result_cell_play_nothing() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		var base_children: int = board.get_child_count()
		var chain: Array[Vector2i] = _chain(3, 8)
		assert_eq(board.play_reward(_reward(0, 0), chain, chain.back()), 0.0, "%s level 0" % skin_id)
		assert_eq(board.play_reward(_reward(3, 5), chain, Vector2i(-1, -1)), 0.0, "%s no result cell" % skin_id)
		assert_eq(board.get_child_count(), base_children, "%s nothing added" % skin_id)


func test_board_motion_stays_inside_the_limits() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		board.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(40, 8)
		var length: float = board.play_reward(_reward(5, 10), chain, chain.back())
		var most: float = 0.0
		var biggest: float = 1.0
		var moved: bool = false
		var steps: int = ceili(length / FRAME) + 2
		for i: int in steps:
			board.advance_effects(FRAME)
			most = maxf(most, board._motion_shift.length())
			biggest = maxf(biggest, board._motion_scale)
			if board._motion_shift != Vector2.ZERO or board._motion_scale != 1.0:
				moved = true
		assert_true(most <= LIMIT_SHAKE_PX + 0.001, "%s: moves at most %.2f px" % [skin_id, most])
		assert_true(biggest <= LIMIT_BREATH + 0.00001, "%s: zooms at most %.4f" % [skin_id, biggest])
		assert_true(moved, "%s: the board moves at level 5" % skin_id)
		assert_eq(board._motion_shift, Vector2.ZERO, "%s: back at rest" % skin_id)
		assert_eq(board._motion_scale, 1.0, "%s: back to scale 1" % skin_id)


func test_the_next_move_cuts_the_reward_in_0_12_seconds() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		var base_children: int = board.get_child_count()
		board.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(20, 8)
		board.play_reward(_reward(5, 7), chain, chain.back())
		board.advance_effects(0.3)
		assert_eq(board.get_child_count(), base_children + 1, "%s plays" % skin_id)
		var next: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
		board.set_chain(next, Vector2(-1.0, -1.0))
		board.advance_effects(0.11)
		assert_eq(board.get_child_count(), base_children + 1, "%s still fading at 0.11 s" % skin_id)
		board.advance_effects(0.02)
		assert_eq(board.get_child_count(), base_children, "%s gone after 0.12 s" % skin_id)
		assert_eq(board._motion_shift, Vector2.ZERO, "%s the board is at rest" % skin_id)


func test_set_board_setup_and_a_resize_leave_the_reward_safe() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		var base_children: int = board.get_child_count()
		board.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(12, 8)
		board.play_reward(_reward(4, 3), chain, chain.back())
		board.advance_effects(0.3)
		board.set_board(_filled(8, 4))
		assert_eq(board.get_child_count(), base_children + 1, "%s set_board does not cut a reward over the board" % skin_id)
		assert_eq(board.value_at(Vector2i(0, 0)), 4, "%s the new board shows" % skin_id)
		board.size = board.size * 0.8
		board.advance_effects(0.3)
		board.setup(SkinCatalog.get_skin(skin_id), COLUMNS, 6)
		assert_eq(board.get_child_count(), base_children, "%s setup frees the layer" % skin_id)
		assert_eq(board._motion_scale, 1.0, "%s setup restores the board" % skin_id)


func test_a_second_reward_cuts_the_first() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		var base_children: int = board.get_child_count()
		board.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(12, 8)
		board.play_reward(_reward(3, 3), chain, chain.back())
		board.advance_effects(0.1)
		var merging: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
		board.play_merge(merging, Vector2i(1, 0), 4)
		var length: float = board.play_reward(_reward(2, 2), merging, Vector2i(1, 0))
		assert_eq(board.get_child_count(), base_children + 2, "%s the old one fades while the new one plays" % skin_id)
		_run(board, maxf(length, 0.2))
		assert_eq(board.get_child_count(), base_children, "%s every layer is freed" % skin_id)


func test_set_chain_reward_0_restores_todays_look() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var plain: CommonBoardView = _board(skin_id, 8)
		var rewarded: CommonBoardView = _board(skin_id, 8)
		plain.set_board(_filled(8, 3))
		rewarded.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(6, 8)
		plain.set_chain(chain, Vector2(-1.0, -1.0))
		rewarded.set_chain(chain, Vector2(-1.0, -1.0))
		rewarded.set_chain_reward(5, 3)
		rewarded.advance_effects(0.5)
		var shown: bool = false
		for cell: Vector2i in chain:
			shown = shown or rewarded._item_keys[(cell.y * COLUMNS + cell.x) * CommonBoardView.KEY_SIZE + 9] == 5.0
		assert_true(shown, "%s: chained tiles show level 5" % skin_id)
		assert_eq(rewarded._line_level(), 5, "%s: the line shows level 5" % skin_id)
		rewarded.set_chain_reward(0, 0)
		plain.advance_effects(0.5)
		rewarded.advance_effects(0.5)
		assert_eq(rewarded._line_level(), 0, "%s: the line is back" % skin_id)
		assert_eq(rewarded._item_keys, plain._item_keys, "%s: every tile's look key is today's" % skin_id)
		assert_false(rewarded.has_running_effects(), "%s: nothing runs" % skin_id)
		# Emptying the chain also returns to today's look.
		rewarded.set_chain_reward(3, 0)
		var none: Array[Vector2i] = []
		rewarded.set_chain(none, Vector2(-1.0, -1.0))
		assert_eq(rewarded._line_level(), 0, "%s: an empty chain is level 0" % skin_id)


func test_only_a_rise_in_level_plays_the_cue() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		board.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(6, 8)
		board.set_chain(chain, Vector2(-1.0, -1.0))
		assert_true(board._cue_start < 0.0, "%s: no cue at level 0" % skin_id)
		board.set_chain_reward(1, 0)
		assert_true(board._cue_start >= 0.0, "%s: level 1 plays the cue" % skin_id)
		board.advance_effects(0.05)
		var started: float = board._cue_start
		board.set_chain_reward(1, 0)
		board.set_chain_reward(1, 3)
		assert_eq(board._cue_start, started, "%s: the same level does not restart it" % skin_id)
		board.advance_effects(0.8)
		assert_true(board._cue_start < 0.0, "%s: the cue ends" % skin_id)
		board.set_chain_reward(2, 3)
		assert_true(board._cue_start >= 0.0, "%s: level 2 plays it again" % skin_id)
		board.advance_effects(0.8)
		board.set_chain_reward(1, 0)
		assert_true(board._cue_start < 0.0, "%s: a fall plays nothing" % skin_id)


func test_a_reward_never_changes_the_tiles_or_blocks_effects() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var board: CommonBoardView = _board(skin_id, 8)
		board.set_board(_filled(8, 3))
		var chain: Array[Vector2i] = _chain(20, 8)
		board.play_reward(_reward(5, 8), chain, chain.back())
		assert_false(board.has_running_effects(), "%s: the reward is not a tile effect" % skin_id)
		var spawned: Array[Vector2i] = [Vector2i(0, 0)]
		board.play_spawn(spawned, PackedInt64Array([2]))
		assert_true(board.has_running_effects(), "%s: a spawn runs over the reward" % skin_id)
		board.advance_effects(1.0)
		assert_eq(board.value_at(Vector2i(0, 0)), 2, "%s: the spawn landed" % skin_id)


func test_cut_reward_fades_a_playing_reward_in_0_12_seconds() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		for rows: int in [5, 6, 8]:
			var board: CommonBoardView = _board(skin_id, rows)
			var base_children: int = board.get_child_count()
			board.set_board(_filled(rows, 3))
			var chain: Array[Vector2i] = _chain(20, rows)
			board.play_reward(_reward(5, 7), chain, chain.back())
			board.advance_effects(0.3)
			board.cut_reward()
			board.advance_effects(0.11)
			assert_eq(board.get_child_count(), base_children + 1, "%s %d rows: fading" % [skin_id, rows])
			board.advance_effects(0.02)
			assert_eq(board.get_child_count(), base_children, "%s %d rows: no node left after the fade" % [skin_id, rows])
			assert_eq(board._motion_scale, 1.0, "%s %d rows: board at rest" % [skin_id, rows])
			assert_eq(board.value_at(Vector2i(0, 0)), 3, "%s %d rows: tiles untouched" % [skin_id, rows])


func test_cut_reward_is_safe_with_none_twice_and_after_setup() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var board: CommonBoardView = SkinCatalog.make_board_view(skin) as CommonBoardView
		_nodes.append(board)
		board.effects_paused = true
		board.setup(skin, COLUMNS, 6)
		var base_children: int = board.get_child_count()
		board.cut_reward()
		board.cut_reward()
		assert_eq(board.get_child_count(), base_children, "%s: right after setup" % skin_id)
		board.set_board(_filled(6, 3))
		var chain: Array[Vector2i] = _chain(12, 6)
		board.play_reward(_reward(3, 3), chain, chain.back())
		board.cut_reward()
		board.cut_reward()
		board.advance_effects(0.2)
		assert_eq(board.get_child_count(), base_children, "%s: twice in a row" % skin_id)
		board.cut_reward()
		assert_eq(board.get_child_count(), base_children, "%s: none playing" % skin_id)


func _run(board: CommonBoardView, seconds: float) -> void:
	var steps: int = ceili(seconds / FRAME)
	var done: float = 0.0
	for i: int in steps:
		board.advance_effects(FRAME)
		done += FRAME
	# Floating point may leave a hair of the last frame.
	board.advance_effects(maxf(seconds - done, 0.0) + 0.0001)


func _board(skin_id: StringName, rows: int) -> CommonBoardView:
	var skin: SkinData = SkinCatalog.get_skin(skin_id)
	var board: CommonBoardView = SkinCatalog.make_board_view(skin) as CommonBoardView
	board.effects_paused = true
	board.setup(skin, COLUMNS, rows)
	var width: float = float(ProjectSettings.get_setting("display/window/size/viewport_width")) - 2.0 * skin.num(&"board_margin")
	board.size = Vector2(width, board.preferred_height(width))
	_nodes.append(board)
	return board


func _filled(rows: int, value: int) -> PackedInt64Array:
	var cells: PackedInt64Array = PackedInt64Array()
	cells.resize(COLUMNS * rows)
	cells.fill(value)
	return cells


## A snaking chain of count cells that fits a board of this many rows.
func _chain(count: int, rows: int) -> Array[Vector2i]:
	var chain: Array[Vector2i] = []
	for i: int in mini(count, COLUMNS * rows):
		var row: int = i / COLUMNS
		var column: int = i % COLUMNS if row % 2 == 0 else COLUMNS - 1 - i % COLUMNS
		chain.append(Vector2i(column, row))
	return chain


func _reward(level: int, step: int) -> ChainReward:
	var reward: ChainReward = ChainReward.new()
	reward.level = level
	reward.step = step
	reward.length = step * 4
	return reward

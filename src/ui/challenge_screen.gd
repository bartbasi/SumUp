class_name ChallengeScreen extends Control
## The challenge play screen (GDD 22.2 and D-53, DESIGN_SYSTEM.md 15.4 and
## 15.6). Top to bottom inside the safe area and the content column (2.8):
## the challenge HUD (which challenge, the score, the target, the moves left,
## Pause), the reward band (the free row the reward lane plays in, a row the
## lane height tall), the Next tiles lined up with the board's columns, and
## the board, bottom anchored. No booster bar, no stars, no Best Score and no
## coffee button. The backdrop fills the whole screen.
##
## The board takes the widest size inside board_margin for which the whole
## stack fits. The HUD keeps its preferred height; any slack on a width bound
## screen sits between the HUD and the band. The content column follows the
## board (15.18).
##
## Nothing shows before the board does: a move's score, moves left and Next
## tiles show at the board's move_started (which waits at the show gate until
## the save has landed), never before. A new attempt shows at once.
## A challenge has no save of its own: the App marks a win beaten.

signal pause_requested()

const BOARD_SCENE: PackedScene = preload("res://scenes/board/board.tscn")
const Copy: GDScript = preload("res://src/ui/screen_copy.gd")
const UiParts: GDScript = preload("res://src/ui/ui_parts.gd")

var _session: ChallengeSession = null
var _settings: Settings = null
var _audio: AudioService = null
var _skin: SkinData = null
var _backdrop: SkinBackdrop = null
var _hud: SkinChallengeHud = null
var _next: SkinNextTiles = null
var _board: BoardController = null
var _reward: SkinReward = null
var _preview: SkinTileView = null
var _probe: SkinBoardView = null
var _probe_key: String = ""
var _band: Rect2 = Rect2()
var _column: Rect2 = Rect2()
var _stop_count: int = -1
var _chain_preview: int = 0
var _shown_score: BigNum = null
var _shown_moves: int = 0
var _pending: MoveResult = null
var _reward_held: ChainReward = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(session: ChallengeSession, settings: Settings, audio: AudioService, skin: SkinData) -> void:
	_session = session
	_settings = settings
	_audio = audio
	_skin = skin
	_board = BOARD_SCENE.instantiate() as BoardController
	_board.name = "Board"
	_board.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(_board)
	_board.setup(session, skin, audio)
	_board.chain_changed.connect(_on_chain_changed)
	_board.move_started.connect(_on_move_started)
	if _board.has_signal(&"chain_reward_changed"):
		_board.connect(&"chain_reward_changed", _on_chain_reward_changed)
	session.run_started.connect(_on_run_started)
	session.move_resolved.connect(_on_move_resolved)
	_build_skinned(skin)
	_show_attempt()


## How many challenges there are, for "Challenge 7 of 30". Without a call it
## is the shipped count.
func set_stop_count(count: int) -> void:
	_stop_count = count
	_show_attempt()


func apply_skin(skin: SkinData) -> void:
	_skin = skin
	_board.set_skin(skin)
	_build_skinned(skin)
	_show_attempt()


func board() -> BoardController:
	return _board


func next_tiles() -> SkinNextTiles:
	return _next


func hud() -> SkinChallengeHud:
	return _hud


func reward() -> SkinReward:
	return _reward


## The score and the moves left the HUD shows now. For tests.
func shown_score() -> BigNum:
	return _shown_score


func shown_moves_left() -> int:
	return _shown_moves


## The reward band's rect in this screen's coordinates. For tests.
func band_rect() -> Rect2:
	return _band


func _build_skinned(skin: SkinData) -> void:
	for old: Control in [_backdrop, _hud, _next, _reward]:
		if old != null:
			remove_child(old)
			old.queue_free()
	_free_probe()
	_preview = null
	_backdrop = UiKit.make_backdrop(skin)
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	move_child(_backdrop, 0)
	_hud = UiKit.make_challenge_hud(skin)
	_hud.name = "Hud"
	add_child(_hud)
	_hud.pause_pressed.connect(_on_pause_pressed)
	var slot: Control = _hud.preview_slot()
	if slot != null:
		_preview = SkinCatalog.make_tile_view(skin)
		_preview.name = "Preview"
		_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if UiParts.ruled(skin):
			# Slate's slot meets the rule and the screen edge: keep the tile
			# space_xs clear of both (15.17).
			var gap: float = skin.num(&"space_xs")
			_preview.offset_left = gap
			_preview.offset_right = -gap
			_preview.offset_top = gap
			_preview.offset_bottom = -gap
		_preview.visible = false
		slot.add_child(_preview)
	_next = UiKit.make_next_tiles(skin)
	_next.name = "NextTiles"
	add_child(_next)
	_reward = UiKit.make_reward(skin)
	_reward.name = "Reward"
	_reward.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_reward)
	_shown_score = null
	_layout()


## Gives the HUD and the Next tiles the attempt now in the session (or
## nothing, before one starts) and shows its score, moves left and tiles.
func _show_attempt() -> void:
	if _hud == null or _session == null:
		return
	var def: ChallengeDef = _session.definition()
	if def == null:
		return
	var count: int = _stop_count if _stop_count >= 0 else ChallengeCatalog.count()
	_hud.set_challenge(def.stop, count, def.moves, def.target)
	_next.setup(_skin, _session.config.columns, _session.config.next_tiles_shown)
	_layout()
	if _pending != null and _shown_score != null:
		_present(_shown_score, _shown_moves, false)
		_next.set_tiles(_tiles_now())
		return
	_present(_session.state.score, _session.moves_left(), false)
	_next.set_tiles(_tiles_now())


func _tiles_now() -> Array[PackedInt64Array]:
	var tiles: Array[PackedInt64Array] = []
	for column: int in _session.config.columns:
		tiles.append(_session.next_tiles(column))
	return tiles


func _present(score: BigNum, moves_left: int, count: bool) -> void:
	var from: BigNum = score
	if count and _shown_score != null and score.compare(_shown_score) > 0:
		from = _shown_score
	_hud.set_progress(score, moves_left)
	if is_inside_tree():
		Motion.count_up(_hud.score_label(), _skin, from, score)
	_shown_score = score
	_shown_moves = moves_left


func _on_run_started(_result: MoveResult) -> void:
	_pending = null
	_reward_held = null
	_chain_preview = 0
	_rebuild_reward()
	_shown_score = null
	_show_attempt()
	_show_context("")


func _on_move_resolved(result: MoveResult) -> void:
	_pending = result
	_reward_held = result.reward


## The board's gate opened and the move begins to show: the score counts up,
## the moves left and the Next tiles move, and the reward plays.
func _on_move_started() -> void:
	var result: MoveResult = _pending
	_pending = null
	var reward: ChainReward = _reward_held
	_reward_held = null
	if result == null:
		return
	if reward != null and reward.level >= 1:
		_reward.play(reward)
	_present(_session.state.score, result.moves_left, true)
	var taken: PackedInt32Array = PackedInt32Array()
	taken.resize(_session.config.columns)
	taken.fill(0)
	for cell: Vector2i in result.spawn_cells:
		if cell.x >= 0 and cell.x < taken.size():
			taken[cell.x] += 1
	_next.play_advance(_tiles_now(), taken)


func _on_chain_reward_changed(reward: ChainReward) -> void:
	_reward.show_progress(reward)


func _on_chain_changed(chain: Array[Vector2i], preview_value: int) -> void:
	_chain_preview = preview_value
	_show_context(Copy.chain(chain.size()) if preview_value > 0 else "")


func _show_context(text: String) -> void:
	if _hud == null:
		return
	_hud.set_context(text, false)
	if _preview != null:
		_preview.visible = _chain_preview > 0
		_preview.set_value(_chain_preview)


func _rebuild_reward() -> void:
	if _reward == null:
		return
	var index: int = _reward.get_index()
	remove_child(_reward)
	_reward.queue_free()
	_reward = UiKit.make_reward(_skin)
	_reward.name = "Reward"
	_reward.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_reward)
	move_child(_reward, index)


func _on_pause_pressed() -> void:
	pause_requested.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
		_layout()


func _exit_tree() -> void:
	_free_probe()


func _free_probe() -> void:
	if _probe != null and is_instance_valid(_probe):
		_probe.free()
	_probe = null
	_probe_key = ""


func _layout() -> void:
	if _skin == null or _hud == null or not is_inside_tree():
		return
	var screen: Rect2 = get_global_rect()
	var safe: Rect2 = SafeArea.viewport_safe_rect(get_viewport())
	layout_in(screen, safe)


## Lays the screen out for its own rect and the safe area, in the same
## (global) coordinates (15.18). The board gets the largest width at which the
## HUD (at its preferred height), the reward band, the Next tiles and the board
## fit the safe height with their gap, never wider than the safe width less 2 x
## board_margin. The content column then follows this board: the smaller of the
## safe width and the board width plus 2 x board_margin, centered. _layout
## calls it; tests call it with rects of their own, since headless tests never
## enter the scene tree.
func layout_in(screen: Rect2, safe: Rect2) -> void:
	if _skin == null or _hud == null or _next == null:
		return
	var margin: float = _skin.num(&"board_margin")
	var gap: float = _skin.num(&"space_s")
	var hud_height: float = _hud.preferred_height()
	var band: float = _skin.num(&"reward_lane_height")
	var fixed: float = hud_height + band + gap
	var width: float = maxf(0.0, safe.size.x - margin * 2.0)
	if fixed + _stack_height(width) > safe.size.y:
		width = _width_for(safe.size.y - fixed, width)
	var column_width: float = minf(safe.size.x, width + margin * 2.0)
	var inner: Rect2 = Rect2(safe.position.x + (safe.size.x - column_width) * 0.5 - screen.position.x, safe.position.y - screen.position.y, column_width, safe.size.y)
	_column = Rect2(inner.position + screen.position, inner.size)
	var board_height: float = _board.preferred_height(width)
	var next_height: float = _next.preferred_height(width)
	var board_top: float = inner.end.y - board_height
	var next_top: float = board_top - next_height
	var band_top: float = next_top - band
	_hud.position = inner.position
	_hud.size = Vector2(inner.size.x, maxf(0.0, minf(hud_height, band_top - gap - inner.position.y)))
	_board.position = Vector2(inner.position.x + (inner.size.x - width) * 0.5, board_top)
	_board.size = Vector2(width, board_height)
	_next.position = Vector2(inner.position.x, next_top)
	_next.size = Vector2(inner.size.x, next_height)
	_band = Rect2(inner.position.x, band_top, inner.size.x, band)
	_line_up_columns()
	_reward.set_areas(_global_of(Rect2(_board.position, _board.size), screen), _global_of(_band, screen))
	_update_clear_rects(screen)


## The content column this screen laid out in, in global coordinates. For tests.
func column_rect() -> Rect2:
	return _column


## The next tiles' x of the first column's center and the pitch, from a probe
## view built like the board's, so they line up with the board's columns.
func _line_up_columns() -> void:
	var columns: int = _session.config.columns
	var rows: int = _session.config.rows
	var key: String = "%s:%d:%d" % [_skin.id, columns, rows]
	if _probe == null or _probe_key != key:
		_free_probe()
		_probe = SkinCatalog.make_board_view(_skin)
		_probe.setup(_skin, columns, rows)
		_probe_key = key
	_probe.size = _board.size
	var first: Vector2 = _probe.cell_rect(Vector2i(0, 0)).get_center()
	var pitch: Vector2 = _probe.cell_pitch()
	_next.set_columns(_board.position.x + first.x - _next.position.x, pitch.x)


## The whole stack's height below the HUD gap at board width: the band is in
## fixed; this is the Next tiles and the board.
func _stack_height(width: float) -> float:
	return _next.preferred_height(width) + _board.preferred_height(width)


## The board width at which the stack is height tall, at most width. Both
## heights grow with the width, so a bisection finds it.
func _width_for(height: float, width: float) -> float:
	var low: float = 0.0
	var high: float = width
	for step: int in 24:
		var middle: float = (low + high) * 0.5
		if _stack_height(middle) > height:
			high = middle
		else:
			low = middle
	return low


func _global_of(rect: Rect2, screen: Rect2) -> Rect2:
	return Rect2(rect.position + screen.position, rect.size)


func _update_clear_rects(screen: Rect2) -> void:
	if _backdrop == null or not is_inside_tree():
		return
	var clear: Array[Rect2] = [_global_of(Rect2(_hud.position, _hud.size), screen), _global_of(Rect2(_next.position, _next.size), screen), _global_of(_band, screen), _global_of(Rect2(_board.position, _board.size), screen)]
	_backdrop.set_clear_rects(clear)

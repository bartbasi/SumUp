extends RefCounted
## Helpers for the version 2 ui tests: a catalog of copies of CHX numbered 1 to
## 30 (the catalog seam, App.defs_source), a started App that uses it, and
## pointer events for the real board. Not a test file.

const U: GDScript = preload("res://tests/ui/ui_fixtures.gd")
const APP_SCENE: PackedScene = preload("res://scenes/ui/app.tscn")

const MOVE_PATTERN: Array[int] = [3, 3, 5, 3, 5, 3, 10, 5, 3, 10]
## CHX chains (column, row): move 1 and move 2 of GDD 22.1.
const CHAIN_ONE: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
const CHAIN_TWO: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]


## A copy of CHX as stop number stop. Its moves and target keep CHX's (2 and
## 85) so a win is two known chains; moves_shown only changes what the map and
## the card show, through map_moves().
static func def_copy(stop: int, moves: int = 2, target: int = 85) -> ChallengeDef:
	var source: ChallengeDef = ChallengeCatalog.test_def()
	var def: ChallengeDef = ChallengeDef.new()
	def.stop = stop
	def.tier = source.tier
	def.moves = moves
	def.target = BigNum.from_int(target)
	def.columns = source.columns
	def.rows = source.rows
	def.cells = source.cells.duplicate()
	for queue: PackedInt64Array in source.queues:
		def.queues.append(queue.duplicate())
	for chain: PackedInt32Array in source.line:
		def.line.append(chain.duplicate())
	return def


## Stops 1 to count, CHX copies with the move limits 3, 3, 5, 3, 5 ... cycling
## for the map and the card, and targets stop x 100.
static func defs(count: int = 30) -> Array[ChallengeDef]:
	var list: Array[ChallengeDef] = []
	for stop: int in range(1, count + 1):
		var def: ChallengeDef = def_copy(stop)
		def.target = BigNum.from_int(stop * 100 if stop > 1 else 85)
		def.moves = MOVE_PATTERN[(stop - 1) % MOVE_PATTERN.size()]
		list.append(def)
	return list


## Stops 1 to count that play as CHX: 2 moves and a target of 85.
static func playable_defs(count: int = 30) -> Array[ChallengeDef]:
	var list: Array[ChallengeDef] = []
	for stop: int in range(1, count + 1):
		list.append(def_copy(stop))
	return list


## A started App saving into folder whose map and challenges use list.
static func start_app(folder: String, quits: Array[int], list: Array[ChallengeDef], date: String = "2026-12-05") -> App:
	var app: App = APP_SCENE.instantiate() as App
	app.save_folder = folder
	app.quit_handler = func() -> void: quits.append(1)
	app.today = func() -> String: return date
	app.defs_source = func() -> Array[ChallengeDef]: return list
	app.start()
	return app


## The center of a cell in the board's own coordinates.
static func cell_point(board: BoardController, cell: Vector2i) -> Vector2:
	board.notification(Control.NOTIFICATION_RESIZED)
	var found: Array[Node] = board.find_children("*", "SkinBoardView", true, false)
	var view: SkinBoardView = found[0] as SkinBoardView
	view.size = board.size
	return view.position + BoardGeometry.cell_center(cell, view.grid_origin(), view.cell_pitch())


static func _touch(at: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	return event


static func _drag(at: Vector2) -> InputEventScreenDrag:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = 0
	event.position = at
	return event


## Drags a chain over the cells with real pointer events and lifts on the last.
static func drag_chain(board: BoardController, chain: Array[Vector2i]) -> void:
	board._gui_input(_touch(cell_point(board, chain[0]), true))
	for index: int in range(1, chain.size()):
		board._gui_input(_drag(cell_point(board, chain[index])))
	board._gui_input(_touch(cell_point(board, chain[chain.size() - 1]), false))


## Lays the challenge screen out as a phone's, and the play screen too.
static func lay_out(app: App, canvas: Vector2 = Vector2(1080.0, 2400.0)) -> void:
	var safe: Rect2 = Rect2(0.0, 120.0, canvas.x, canvas.y - 186.0)
	if app.challenge_screen() != null:
		var screen: ChallengeScreen = app.challenge_screen()
		U.fit(screen, canvas)
		screen.layout_in(Rect2(Vector2.ZERO, canvas), SafeArea.column_in(safe, app.skin))
	if app.game_screen() != null:
		var game: GameScreen = app.game_screen()
		U.fit(game, canvas)
		game.layout_in(Rect2(Vector2.ZERO, canvas), SafeArea.column_in(safe, app.skin), safe)


## The save lands, the board's gate check runs (a held move starts).
static func gate(app: App) -> void:
	U.settle(app)
	if app.challenge_screen() != null:
		app.challenge_screen().board()._check_gate()
	if app.game_screen() != null:
		app.game_screen().board()._check_gate()


## Runs the board's frames until its move has been shown (the session's
## move_shown then follows, as the board calls it).
static func finish_move(app: App) -> void:
	var board: BoardController = app.challenge_screen().board() if app.challenge_screen() != null else app.game_screen().board()
	for frame: int in 900:
		if not board.is_animating():
			return
		board._process(1.0 / 60.0)


## Plays one chain through pointer events and shows the move to its end.
static func play_chain(app: App, chain: Array[Vector2i]) -> void:
	drag_chain(app.challenge_screen().board(), chain)
	gate(app)
	finish_move(app)


## The bytes of a file in folder, or an empty array when it is missing.
static func bytes_of(folder: String, file_name: String) -> PackedByteArray:
	var path: String = folder.path_join(file_name)
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)


## Every file of the saved run (main, temp and last good copy), by name.
static func run_files(folder: String) -> Dictionary[String, PackedByteArray]:
	var found: Dictionary[String, PackedByteArray] = {}
	for suffix: String in ["", ".tmp", ".bak"]:
		found["run.json" + suffix] = bytes_of(folder, "run.json" + suffix)
	return found

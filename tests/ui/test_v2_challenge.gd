extends "res://tests/base_test.gd"
## Challenges through the App (GDD 22.2, D-53, D-57, flow 17 to 20; AT-195 to
## AT-201, AT-213, AT-215, AT-216, NV3 to NV5): a challenge won and lost with
## real pointer events on the real board, copies of CHX as the stops
## (v2_fixtures.gd), restart, Map, Next challenge, the standard run's files
## byte for byte, and the skin switch on every new screen.

const U := preload("res://tests/ui/ui_fixtures.gd")
const V := preload("res://tests/ui/v2_fixtures.gd")
const CoffeeButton := preload("res://src/ui/coffee_button.gd")

const PHONE: Vector2 = Vector2(1080.0, 2400.0)
const WIDE: Vector2 = Vector2(1998.0, 2400.0)

var _dir: String = ""
var _app: App = null
var _quits: Array[int] = []
var _sent: Array[String] = []


func before_each() -> void:
	_dir = U.make_temp_dir()
	_quits = []
	_sent = []
	_app = null
	CoffeeButton.opener = _capture
	Motion.bind_tweens = false


func after_each() -> void:
	if _app != null and is_instance_valid(_app) and _app.save != null:
		_app.save.set_hold(false)
	U.stop_app(_app)
	U.remove_temp_dir(_dir)
	CoffeeButton.use_system_opener()
	Motion.bind_tweens = true


func _capture(address: String) -> Error:
	_sent.append(address)
	return OK


func _start(list: Array[ChallengeDef] = V.playable_defs()) -> App:
	_app = V.start_app(_dir, _quits, list)
	return _app


func _back(app: App) -> void:
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


## Splash, Challenges, the stop's card, Play; the challenge laid out, its start
## board shown. The stop must be open.
func _play_stop(app: App, stop: int) -> void:
	if app.map_screen() == null:
		app.splash_screen().challenges_chosen.emit()
	app.map_screen().tap_stop(stop)
	app.map_screen().card_play_button().pressed.emit()
	_show_start(app)


func _show_start(app: App) -> void:
	V.lay_out(app)
	V.gate(app)
	V.finish_move(app)


func _chain(app: App, cells: Array[Vector2i]) -> void:
	V.play_chain(app, cells)


func _saved_run() -> RunState:
	var state: RunState = U.run(U.with_cell(U.board_p(), Vector2i(0, 0), 13), 12400, U.snapshot_board(), 40, 13, 0, 9000)
	U.save_game(_dir, state, 12400, 13)
	return state


func _profile_now() -> Dictionary:
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	var service: SaveService = SaveService.new(_dir)
	service.set_stop_count(30)
	service.load_profile(settings, records, list, progress)
	return {"records": records, "list": list, "progress": progress, "settings": settings}


func _tiles(app: App) -> Array[PackedInt64Array]:
	return app.challenge_screen().next_tiles().shown_tiles()


const START_TILES: Array[Array] = [[2, 1, 3], [2, 3, 1], [3, 1, 2], [1, 2, 3], [2, 1, 2]]
const AFTER_ONE: Array[Array] = [[1, 3, 2], [3, 1, 2], [1, 2, 3], [1, 2, 3], [2, 1, 2]]


func _same_tiles(tiles: Array[PackedInt64Array], expected: Array[Array]) -> bool:
	if tiles.size() != expected.size():
		return false
	for column: int in tiles.size():
		if Array(tiles[column]) != expected[column]:
			return false
	return true


# A win, end to end (AT-195 CH1, AT-197, AT-216, NV3)

func test_a_challenge_won_through_pointer_events() -> void:
	var saved: RunState = _saved_run()
	var run_before: Dictionary[String, PackedByteArray] = V.run_files(_dir)
	var before: Dictionary = _profile_now()
	var app: App = _start()
	_play_stop(app, 1)
	var screen: ChallengeScreen = app.challenge_screen()
	assert_not_null(screen, "the challenge screen")
	assert_eq(app.challenge_stop(), 1, "stop 1")
	assert_eq(screen.shown_score().to_int(), 0, "score 0")
	assert_eq(screen.shown_moves_left(), 2, "2 moves")
	assert_true(_same_tiles(_tiles(app), START_TILES), "the Next tiles at the start (CHX)")

	# Move 1: nothing shows before the board does.
	V.drag_chain(screen.board(), V.CHAIN_ONE)
	assert_true(screen.board().is_waiting_for_save(), "the move waits at the show gate")
	assert_eq(screen.shown_score().to_int(), 0, "the HUD still shows 0")
	assert_eq(screen.shown_moves_left(), 2, "and 2 moves left")
	assert_true(_same_tiles(_tiles(app), START_TILES), "and the old Next tiles")
	V.gate(app)
	assert_eq(screen.shown_score().to_int(), 44, "at move_started: 44")
	assert_eq(screen.shown_moves_left(), 1, "1 move left")
	assert_true(_same_tiles(_tiles(app), AFTER_ONE), "the Next tiles advanced (AT-193)")
	V.finish_move(app)
	assert_true(app.open_panels().is_empty(), "play goes on")

	# Move 2, the win: the beaten list is written before the win panel shows.
	app.save.set_hold(true)
	V.drag_chain(screen.board(), V.CHAIN_TWO)
	assert_true(app.challenges.is_beaten(1), "marked beaten at once")
	assert_eq(_profile_now()["progress"].beaten(), PackedInt32Array(), "but the profile is not on disk yet")
	screen.board()._check_gate()
	assert_true(screen.board().is_waiting_for_save(), "(d) the move waits while the writer is held back")
	assert_eq(screen.shown_score().to_int(), 44, "the HUD has not moved")
	assert_null(app.top_panel(), "and the win screen has not shown")
	app.save.set_hold(false)
	U.settle(app)
	assert_eq(_profile_now()["progress"].beaten(), PackedInt32Array([1]), "the stop is on disk")
	assert_null(app.top_panel(), "still no panel until the board shows the move")
	screen.board()._check_gate()
	assert_eq(screen.shown_score().to_int(), 85, "85 reaches the target")
	V.finish_move(app)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_not_null(panel, "the win panel")
	assert_eq(panel.title_text(), "Challenge beaten", "Challenge beaten")
	assert_eq(panel.score_text(), "85 of 85", "the score and the target")
	assert_eq(panel.entries(), PackedStringArray(["Next challenge", "Map"]), "Next challenge and Map")
	assert_not_null(panel.stamp(), "the win stamp")

	# Map: the stop is lit, and the standard run is as it was.
	panel.map_chosen.emit()
	assert_null(app.challenge_screen(), "the challenge screen is gone")
	assert_not_null(app.map_screen(), "the map")
	assert_eq(app.map_screen().progress_text(), "1 of 30", "1 of 30")
	assert_eq(app.challenges.state_of(1, 30, app.config), ChallengeProgress.StopState.BEATEN, "stop 1 is lit")
	assert_eq(app.challenge_session.definition(), null, "the attempt is dropped")
	_back(app)
	U.settle(app)
	assert_eq(V.run_files(_dir), run_before, "the run's files are byte for byte as before (NV3)")
	var after: Dictionary = _profile_now()
	assert_eq(U.text(after["records"].best_score), U.text(before["records"].best_score), "Best Score unchanged")
	assert_eq(after["records"].best_tile, before["records"].best_tile, "Best Tile unchanged")
	assert_eq(after["list"].rows.size(), before["list"].rows.size(), "the list unchanged")
	assert_eq(after["progress"].beaten(), PackedInt32Array([1]), "only the beaten list changed")
	U.play(app)
	assert_true(app.session.state.equals(saved), "PLAY gives the saved run")


func test_winning_a_beaten_stop_changes_no_file() -> void:
	var app: App = _start()
	app.challenges.set_beaten(PackedInt32Array([1]))
	app.save.save_profile(app.settings, app.records, app.high_scores, app.challenges)
	var profile: PackedByteArray = V.bytes_of(_dir, "profile.json")
	_play_stop(app, 1)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	assert_true(app.top_panel() is ChallengeEndPanel, "won")
	U.settle(app)
	assert_eq(V.bytes_of(_dir, "profile.json"), profile, "the profile is byte for byte the same")


# Losses (AT-195 CH2, CH3)

func test_a_loss_out_of_moves_then_try_again() -> void:
	var list: Array[ChallengeDef] = V.playable_defs()
	list[0] = V.def_copy(1, 2, 90)
	var app: App = _start(list)
	var profile: PackedByteArray = V.bytes_of(_dir, "profile.json")
	_play_stop(app, 1)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_eq(panel.title_text(), "Out of moves", "Out of moves")
	assert_eq(panel.score_text(), "85 of 90", "85 of 90")
	assert_eq(panel.entries(), PackedStringArray(["Try again", "Map"]), "Try again and Map")
	assert_null(panel.stamp(), "no stamp on a loss")
	assert_false(app.challenges.is_beaten(1), "nothing beaten")
	panel.retry_chosen.emit()
	assert_true(app.open_panels().is_empty(), "the panel closes")
	V.gate(app)
	V.finish_move(app)
	assert_eq(app.challenge_session.state.score.to_int(), 0, "CH4: score 0")
	assert_eq(app.challenge_session.moves_left(), 2, "all the moves")
	assert_eq(app.challenge_session.attempt().positions, PackedInt32Array([0, 0, 0, 0, 0]), "queue positions 0")
	assert_eq(app.challenge_screen().shown_moves_left(), 2, "the HUD says 2")
	assert_true(_same_tiles(_tiles(app), START_TILES), "the same Next tiles as at first")
	U.settle(app)
	assert_eq(V.bytes_of(_dir, "profile.json"), profile, "(b) nothing in any file changes")


func test_a_loss_with_no_moves_left() -> void:
	var def: ChallengeDef = V.def_copy(1)
	def.queues[0] = PackedInt64Array([3, 1, 3, 2, 1, 3])
	var list: Array[ChallengeDef] = V.playable_defs()
	list[0] = def
	var app: App = _start(list)
	_play_stop(app, 1)
	var short: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3)]
	_chain(app, short)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_not_null(panel, "the attempt ends with a move left")
	assert_eq(panel.title_text(), "No moves left", "No moves left")
	assert_eq(app.challenge_session.moves_left(), 1, "1 move left")


# Next challenge and Map (AT-199)

func test_at_199_next_challenge_after_stop_7_and_only_map_after_stop_30() -> void:
	var app: App = _start()
	app.challenges.set_beaten(PackedInt32Array([1, 2, 3, 4, 5, 6]))
	_play_stop(app, 7)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_eq(panel.entries(), PackedStringArray(["Next challenge", "Map"]), "after stop 7: Next challenge and Map")
	panel.next_chosen.emit()
	assert_eq(app.challenge_stop(), 8, "Next challenge plays stop 8")
	assert_eq(app.challenge_session.definition().stop, 8, "in the session too")
	_show_start(app)
	assert_eq(app.challenge_screen().shown_score().to_int(), 0, "from the start")
	assert_true(app.open_panels().is_empty(), "the panel closed")
	U.stop_app(app)
	_app = null
	U.remove_temp_dir(_dir)
	_dir = U.make_temp_dir()
	var last: App = _start()
	last.challenges.set_beaten(PackedInt32Array(range(1, 30)))
	_play_stop(last, 30)
	_chain(last, V.CHAIN_ONE)
	_chain(last, V.CHAIN_TWO)
	var end: ChallengeEndPanel = last.top_panel() as ChallengeEndPanel
	assert_eq(end.entries(), PackedStringArray(["Map"]), "after stop 30: Map only")
	assert_eq(last.map_screen(), null, "the map is not up yet")


func test_at_199_next_after_a_stop_beaten_out_of_order() -> void:
	var app: App = _start()
	app.challenges.set_beaten(PackedInt32Array([1, 2, 3]))
	_play_stop(app, 6)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_eq(panel.entries().size(), 2, "Next challenge is offered")
	panel.next_chosen.emit()
	assert_eq(app.challenge_stop(), 7, "stop 7 opened by beating 6 plays")


func test_at_199_back_on_the_end_panel_goes_to_the_map() -> void:
	var app: App = _start()
	_play_stop(app, 1)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	assert_true(app.top_panel() is ChallengeEndPanel, "the win panel")
	_back(app)
	assert_null(app.challenge_screen(), "back leaves the attempt")
	assert_not_null(app.map_screen(), "and shows the map")
	assert_true(app.open_panels().is_empty(), "the panel is gone")
	assert_true(_quits.is_empty(), "no quit")
	_back(app)
	assert_true(app.splash_screen().visible, "back on the map returns to the splash")


# Pause in a challenge (AT-198, AT-213, NV4, NV5)

func test_at_198_restart_from_pause_and_map_from_pause() -> void:
	var app: App = _start()
	_play_stop(app, 4)
	_chain(app, V.CHAIN_ONE)
	assert_eq(app.challenge_screen().shown_score().to_int(), 44, "after 1 move")
	app.open_pause()
	var pause: PausePanel = app.top_panel() as PausePanel
	pause.restart_chosen.emit()
	assert_true(app.open_panels().is_empty(), "Restart closes Pause, with no question")
	V.gate(app)
	V.finish_move(app)
	assert_eq(app.challenge_session.state.score.to_int(), 0, "score 0")
	assert_eq(app.challenge_session.moves_left(), 2, "all the moves")
	assert_true(_same_tiles(_tiles(app), START_TILES), "the same Next tiles")
	assert_eq(app.challenge_screen().shown_score().to_int(), 0, "and the HUD shows 0")
	_chain(app, V.CHAIN_ONE)
	app.open_pause()
	(app.top_panel() as PausePanel).map_chosen.emit()
	assert_null(app.challenge_screen(), "Map leaves with no question")
	assert_not_null(app.map_screen(), "the map shows")
	assert_null(app.challenge_session.definition(), "the attempt is dropped")
	assert_false(app.challenges.is_beaten(4), "nothing beaten")
	app.map_screen().tap_stop(4)
	app.map_screen().card_play_button().pressed.emit()
	_show_start(app)
	assert_eq(app.challenge_session.state.score.to_int(), 0, "the stop starts from the beginning")
	assert_eq(app.challenge_session.moves_left(), 2, "with all its moves")


func test_at_213_info_and_settings_open_from_a_challenge_pause_and_return() -> void:
	var app: App = _start()
	_play_stop(app, 1)
	_chain(app, V.CHAIN_ONE)
	app.open_pause()
	var pause: PausePanel = app.top_panel() as PausePanel
	pause.info_chosen.emit()
	assert_true(app.top_panel() is InfoPanel, "Info opens")
	_back(app)
	assert_true(app.top_panel() is PausePanel, "back returns to Pause")
	pause.settings_chosen.emit()
	assert_true(app.top_panel() is SettingsPanel, "Settings opens")
	_back(app)
	assert_true(app.top_panel() is PausePanel, "back returns to Pause")
	assert_eq(app.challenge_session.state.score.to_int(), 44, "the attempt is unchanged")
	_back(app)
	assert_true(app.open_panels().is_empty(), "Resume")
	assert_eq(app.challenge_session.moves_left(), 1, "the attempt goes on exactly")


# Lifecycle (flow 18)

func test_lifecycle_in_a_challenge_cancels_the_drag_saves_the_profile_and_never_the_run() -> void:
	_saved_run()
	var run_before: Dictionary[String, PackedByteArray] = V.run_files(_dir)
	var app: App = _start()
	assert_true(app.has_held_run(), "a run is held at launch")
	_play_stop(app, 1)
	var board: BoardController = app.challenge_screen().board()
	var down: InputEventScreenTouch = InputEventScreenTouch.new()
	down.position = V.cell_point(board, V.CHAIN_ONE[0])
	down.pressed = true
	board._gui_input(down)
	var step: InputEventScreenDrag = InputEventScreenDrag.new()
	step.position = V.cell_point(board, V.CHAIN_ONE[1])
	board._gui_input(step)
	app.settings.set_sound_on(false)
	for what: int in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_CLOSE_REQUEST]:
		app.notification(what)
		U.settle(app)
		assert_eq(V.run_files(_dir), run_before, "notification %d: the run's files are untouched" % what)
	assert_eq(app.challenge_session.moves_left(), 2, "the drag was cancelled: no move")
	assert_false(_profile_now()["settings"].sound_on, "the profile was saved")
	assert_true(app.has_held_run(), "the run is still held")


func test_a_challenge_never_changes_the_run_or_records_in_any_step() -> void:
	_saved_run()
	var run_before: Dictionary[String, PackedByteArray] = V.run_files(_dir)
	var records_before: Dictionary = _profile_now()
	var list: Array[ChallengeDef] = V.playable_defs()
	list[1] = V.def_copy(2, 2, 90)
	var app: App = _start(list)
	_play_stop(app, 1)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	(app.top_panel() as ChallengeEndPanel).map_chosen.emit()
	_play_stop(app, 2)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	(app.top_panel() as ChallengeEndPanel).retry_chosen.emit()
	app.open_pause()
	(app.top_panel() as PausePanel).restart_chosen.emit()
	app.open_pause()
	(app.top_panel() as PausePanel).map_chosen.emit()
	U.settle(app)
	assert_eq(V.run_files(_dir), run_before, "the run file and its copies are byte for byte as before")
	var after: Dictionary = _profile_now()
	assert_eq(U.text(after["records"].best_score), U.text(records_before["records"].best_score), "Best Score")
	assert_eq(after["records"].best_tile, records_before["records"].best_tile, "Best Tile")
	assert_eq(after["list"].rows.size(), records_before["list"].rows.size(), "the list")
	assert_eq(after["progress"].beaten(), PackedInt32Array([1]), "only stop 1, on its first win")


# What the challenge screen shows (AT-200, AT-215)

func test_at_200_the_screen_has_no_bar_stars_or_coffee_button() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		U.stop_app(_app)
		U.remove_temp_dir(_dir)
		_dir = U.make_temp_dir()
		var settings: Settings = Settings.new()
		settings.set_skin_id(skin_id)
		U.save_game(_dir, null, 0, 0, settings)
		var app: App = _start()
		_play_stop(app, 1)
		var screen: ChallengeScreen = app.challenge_screen()
		assert_true(screen.hud() is SkinChallengeHud, "%s: the challenge HUD" % skin_id)
		assert_eq(screen.find_children("*", "SkinBoosterBar", true, false).size(), 0, "%s: no booster bar" % skin_id)
		assert_eq(screen.find_children("*", "SkinHud", true, false).size(), 0, "%s: no run HUD (no stars, no Best Score)" % skin_id)
		for node: Node in screen.find_children("*", "", true, false):
			var script: Script = node.get_script() as Script
			assert_false(script != null and script.resource_path.ends_with("coffee_button.gd"), "%s: no coffee button" % skin_id)
		assert_eq(screen.board().find_children("*", "SkinBoardView", true, false).size(), 1, "%s: one board view" % skin_id)
		assert_eq(screen.next_tiles().shown_tiles().size(), 5, "%s: Next tiles over 5 columns" % skin_id)
		assert_eq(screen.next_tiles().shown_tiles()[0].size(), 3, "%s: 3 deep" % skin_id)
	_app = null if _app == null else _app


func test_at_215_the_pause_row_hands_off_once_and_no_new_screen_has_a_button() -> void:
	var app: App = _start()
	app.splash_screen().high_scores_chosen.emit()
	for node: Node in app.top_panel().find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		assert_false(script != null and script.resource_path.ends_with("coffee_button.gd"), "no coffee button on the list")
	_back(app)
	_play_stop(app, 1)
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	for node: Node in app.top_panel().find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		assert_false(script != null and script.resource_path.ends_with("coffee_button.gd"), "no coffee button on the win panel")
	_back(app)
	for node: Node in app.map_screen().find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		assert_false(script != null and script.resource_path.ends_with("coffee_button.gd"), "no coffee button on the map")
	app.map_screen().tap_stop(2)
	app.map_screen().card_play_button().pressed.emit()
	_show_start(app)
	app.open_pause()
	var pause: PausePanel = app.top_panel() as PausePanel
	pause.coffee_button().call(&"_on_tapped")
	assert_eq(_sent, ["https://buymeacoffee.com/playinc"] as Array[String], "one hand off with the one address")
	assert_true(app.top_panel() is PausePanel, "Pause as it was")
	assert_eq(app.challenge_session.moves_left(), 2, "the attempt continues")


# Layout

func test_the_challenge_stack_fits_inside_the_column_in_every_skin_and_shape() -> void:
	var shapes: Array[Dictionary] = [
		{"canvas": PHONE, "safe": Rect2(0.0, 120.0, 1080.0, 2214.0)},
		{"canvas": Vector2(1350.0, 2400.0), "safe": Rect2(0.0, 90.0, 1350.0, 2130.0)},
		{"canvas": WIDE, "safe": Rect2(0.0, 120.0, WIDE.x, 2214.0)},
		{"canvas": Vector2(1812.0, 2176.0), "safe": Rect2(0.0, 85.0, 1812.0, 2033.0)},
	]
	for skin_id: StringName in SkinCatalog.IDS:
		for rows: int in [5, 6]:
			for shape: Dictionary in shapes:
				U.stop_app(_app)
				U.remove_temp_dir(_dir)
				_dir = U.make_temp_dir()
				var settings: Settings = Settings.new()
				settings.set_skin_id(skin_id)
				U.save_game(_dir, null, 0, 0, settings)
				var def: ChallengeDef = V.def_copy(1)
				def.rows = rows
				def.cells = PackedInt64Array()
				for index: int in 5 * rows:
					def.cells.append(1 if (index % 2 == 0) else 2)
				def.cells[0] = 1
				def.cells[1] = 1
				var list: Array[ChallengeDef] = V.playable_defs()
				list[0] = def
				var app: App = _start(list)
				_play_stop(app, 1)
				var skin: SkinData = app.skin
				var canvas: Vector2 = shape["canvas"]
				var safe: Rect2 = shape["safe"]
				var screen: ChallengeScreen = app.challenge_screen()
				U.fit(screen, canvas)
				screen.layout_in(Rect2(Vector2.ZERO, canvas), safe)
				var column: Rect2 = screen.column_rect()
				var label: String = "%s %d rows %s" % [skin_id, rows, canvas]
				var board: Rect2 = Rect2(screen.board().position, screen.board().size)
				var hud: Rect2 = Rect2(screen.hud().position, screen.hud().size)
				var next: Rect2 = Rect2(screen.next_tiles().position, screen.next_tiles().size)
				var band: Rect2 = screen.band_rect()
				assert_true(board.position.x >= column.position.x - 0.5 and board.end.x <= column.end.x + 0.5, "%s: the board is inside the column" % label)
				assert_true(hud.position.x >= column.position.x - 0.5 and hud.end.x <= column.end.x + 0.5, "%s: the HUD too" % label)
				assert_true(next.position.x >= column.position.x - 0.5 and next.end.x <= column.end.x + 0.5, "%s: and the Next tiles" % label)
				assert_true(board.end.y <= column.end.y + 0.5, "%s: the board ends inside the safe area (%d of %d)" % [label, roundi(board.end.y), roundi(column.end.y)])
				assert_true(hud.position.y >= column.position.y - 0.5, "%s: the HUD starts inside the safe area" % label)
				assert_true(hud.end.y <= band.position.y + 0.5, "%s: the HUD ends above the reward band" % label)
				assert_true(band.end.y <= next.position.y + 0.5, "%s: the band is above the Next tiles" % label)
				assert_true(next.end.y <= board.position.y + 0.5, "%s: the Next tiles are above the board" % label)
				assert_near(band.size.y, skin.num(&"reward_lane_height"), 0.01, "%s: the band is the lane's height" % label)
				var margin: float = skin.num(&"board_margin")
				assert_true(column.position.x >= safe.position.x - 0.5 and column.end.x <= safe.end.x + 0.5, "%s: the column is inside the safe width" % label)
				assert_true(column.position.y >= safe.position.y - 0.5 and column.end.y <= safe.end.y + 0.5, "%s: and the safe height" % label)
				assert_near(column.size.x, minf(safe.size.x, board.size.x + 2.0 * margin), 0.5, "%s: the column follows the board (15.18)" % label)
				assert_true(board.size.x <= safe.size.x - 2.0 * margin + 0.5, "%s: the board is no wider than the safe width less the margins" % label)
				assert_near(hud.size.y, screen.hud().preferred_height(), 0.5, "%s: the HUD keeps its preferred height" % label)
				var free: float = safe.end.y - board.end.y
				assert_near(free, 0.0, 0.5, "%s: the board sits on the safe bottom" % label)
				if board.size.x < safe.size.x - 2.0 * margin - 1.0:
					# Height bound: no dead height between the HUD and the band beyond the gap.
					assert_near(band.position.y - hud.end.y, skin.num(&"space_s"), 1.0, "%s: no slack above the band when height bound" % label)
				var pitch: float = (screen.next_tiles().get(&"_pitch") as float)
				assert_true(pitch > 0.0, "%s: the Next tiles have the board's column pitch" % label)
	_app = null if _app == null else _app


func test_a_five_row_stop_gets_a_larger_tile_than_a_six_row_stop_on_the_smallest_phone() -> void:
	var canvas: Vector2 = Vector2(1350.0, 2400.0)
	var safe: Rect2 = Rect2(0.0, 90.0, 1350.0, 2130.0)
	for skin_id: StringName in SkinCatalog.IDS:
		var pitches: Dictionary[int, float] = {}
		for rows: int in [5, 6]:
			U.stop_app(_app)
			U.remove_temp_dir(_dir)
			_dir = U.make_temp_dir()
			var settings: Settings = Settings.new()
			settings.set_skin_id(skin_id)
			U.save_game(_dir, null, 0, 0, settings)
			var def: ChallengeDef = V.def_copy(1)
			def.rows = rows
			def.cells = PackedInt64Array()
			for index: int in 5 * rows:
				def.cells.append(1 if (index % 2 == 0) else 2)
			def.cells[0] = 1
			def.cells[1] = 1
			var list: Array[ChallengeDef] = V.playable_defs()
			list[0] = def
			var app: App = _start(list)
			_play_stop(app, 1)
			var screen: ChallengeScreen = app.challenge_screen()
			U.fit(screen, canvas)
			screen.layout_in(Rect2(Vector2.ZERO, canvas), safe)
			pitches[rows] = screen.next_tiles().get(&"_pitch") as float
			print("tile pitch %s %d rows 1350 x 2400: %.1f" % [skin_id, rows, pitches[rows]])
		assert_true(pitches[5] > pitches[6] + 1.0, "%s: 5 rows %.1f is larger than 6 rows %.1f" % [skin_id, pitches[5], pitches[6]])
	_app = null if _app == null else _app


func test_the_next_tiles_line_up_with_the_board_columns() -> void:
	var app: App = _start()
	_play_stop(app, 1)
	var screen: ChallengeScreen = app.challenge_screen()
	var next: SkinNextTiles = screen.next_tiles()
	var board: BoardController = screen.board()
	var first: float = float(next.get(&"_first_x"))
	var found: Array[Node] = board.find_children("*", "SkinBoardView", true, false)
	var view: SkinBoardView = found[0] as SkinBoardView
	view.size = board.size
	var expected: float = board.position.x + view.cell_rect(Vector2i(0, 0)).get_center().x - next.position.x
	assert_near(first, expected, 0.01, "column 0's center")
	assert_near(float(next.get(&"_pitch")), view.cell_pitch().x, 0.01, "the column pitch")


# The skin switch (flow 20)

func test_a_skin_switch_reaches_every_new_screen() -> void:
	var app: App = _start()
	var nova: StringName = &"nova"
	app.splash_screen().challenges_chosen.emit()
	var map_view_script: Script = app.map_screen().map_view().get_script() as Script
	assert_true(not map_view_script.resource_path.contains("nova"), "the map starts in Gumdrop")
	app.settings.set_skin_id(nova)
	assert_true((app.map_screen().map_view().get_script() as Script).resource_path.contains("nova"), "the map is in Nova")
	app.map_screen().tap_stop(1)
	app.map_screen().card_play_button().pressed.emit()
	_show_start(app)
	app.settings.set_skin_id(&"slate")
	assert_true((app.challenge_screen().hud().get_script() as Script).resource_path.contains("slate"), "the challenge HUD is in Slate")
	assert_true((app.challenge_screen().reward().get_script() as Script).resource_path.contains("slate"), "and the reward lane")
	assert_eq(app.challenge_screen().shown_moves_left(), 2, "the attempt is intact")
	assert_true(_same_tiles(_tiles(app), START_TILES), "with its Next tiles")
	_chain(app, V.CHAIN_ONE)
	_chain(app, V.CHAIN_TWO)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_eq(panel.title_text(), SkinCatalog.get_skin(&"slate").cased(&"title", "Challenge beaten"), "the win panel in Slate's case")
	app.settings.set_skin_id(&"gumdrop")
	assert_eq(panel.title_text(), SkinCatalog.get_skin(&"gumdrop").cased(&"title", "Challenge beaten"), "a switch reaches the open panel")
	assert_eq(panel.entries().size(), 2, "with its buttons")
	panel.map_chosen.emit()
	app.map_screen().close_button().pressed.emit()
	app.splash_screen().high_scores_chosen.emit()
	var list: HighScoresPanel = app.top_panel() as HighScoresPanel
	app.settings.set_skin_id(nova)
	assert_eq(list.title_text(), SkinCatalog.get_skin(nova).cased(&"title", "High scores"), "the list is in Nova's case")


func test_the_reward_lane_is_fed_while_dragging_in_a_challenge() -> void:
	# Eight 4s in a snake path (CB5): "Great +5" and no star mark in a challenge (AT-201).
	var def: ChallengeDef = V.def_copy(1, 3, 1000)
	def.cells = PackedInt64Array()
	for index: int in 20:
		def.cells.append(2)
	var list: Array[ChallengeDef] = V.playable_defs()
	list[0] = def
	var app: App = _start(list)
	_play_stop(app, 1)
	var board: BoardController = app.challenge_screen().board()
	var path: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(4, 1), Vector2i(3, 1), Vector2i(2, 1)]
	var down: InputEventScreenTouch = InputEventScreenTouch.new()
	down.position = V.cell_point(board, path[0])
	down.pressed = true
	board._gui_input(down)
	for index: int in range(1, path.size()):
		var step: InputEventScreenDrag = InputEventScreenDrag.new()
		step.position = V.cell_point(board, path[index])
		board._gui_input(step)
	var shown: PackedStringArray = app.challenge_screen().reward().shown_text()
	assert_true(shown.has("Great +5"), "Great +5 shows while dragging (%s)" % str(shown))
	for line: String in shown:
		assert_false(line.contains("star") or line.contains("Free"), "no star or free booster mark in a challenge")
	var up: InputEventScreenTouch = InputEventScreenTouch.new()
	up.position = V.cell_point(board, path[path.size() - 1])
	board._gui_input(up)
	V.gate(app)
	assert_eq(app.challenge_session.state.score.to_int(), 37, "points 37: sum 32 and bonus 5")
	assert_eq(app.challenge_session.stars(), 0, "no stars")


# M4: the win stamp's place (15.17)

func test_m4_the_stamp_is_left_in_slate_and_centered_elsewhere() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var host: Control = U.stage(Vector2i(1080, 2400), skin_id)
		var panel: ChallengeEndPanel = (load("res://scenes/ui/challenge_end_panel.tscn") as PackedScene).instantiate() as ChallengeEndPanel
		host.add_child(panel)
		panel.setup(skin)
		panel.show_result(ChallengeState.Status.WON, 1, BigNum.from_int(85), BigNum.from_int(85), true, 30)
		var holder: HBoxContainer = panel.find_child("StampHolder", true, false) as HBoxContainer
		assert_not_null(holder, "%s: a stamp holder" % skin_id)
		assert_false(holder.clip_contents, "%s: the burst is not clipped" % skin_id)
		var expected: int = BoxContainer.ALIGNMENT_BEGIN if skin_id == &"slate" else BoxContainer.ALIGNMENT_CENTER
		assert_eq(holder.alignment, expected, "%s: the stamp's alignment" % skin_id)
		# Where the container would put it, from its sizes: the left edge for Slate.
		var stamp: Control = panel.stamp()
		var width: float = 800.0
		var x: float = 0.0 if holder.alignment == BoxContainer.ALIGNMENT_BEGIN else (width - stamp.custom_minimum_size.x) * 0.5
		assert_eq(x == 0.0, skin_id == &"slate", "%s: x is %d, at the text edge only in Slate" % [skin_id, roundi(x)])
		assert_eq(stamp.custom_minimum_size.x, skin.num(&"win_stamp"), "%s: the stamp keeps its size" % skin_id)
		U.free_stage(host)

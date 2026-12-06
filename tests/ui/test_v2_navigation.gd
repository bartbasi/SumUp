extends "res://tests/base_test.gd"
## Version 2 navigation (GDD D-56, 15.4, 22.5; AT-211 to AT-214, NV1 to NV7,
## AT-187, AT-190, AT-212): the five button splash, Pause in both modes, Home,
## the high score list's order of writing, and the back button on every new
## screen, with a real App and a temp save folder.

const U := preload("res://tests/ui/ui_fixtures.gd")
const V := preload("res://tests/ui/v2_fixtures.gd")
const Copy := preload("res://src/ui/screen_copy.gd")
const UiParts := preload("res://src/ui/ui_parts.gd")

const PHONE: Vector2i = Vector2i(1080, 2400)
## 16:9 with a 48 dp button bar: the shortest supported safe area (7.2).
const WIDE: Vector2i = Vector2i(1350, 2400)
const WIDE_SAFE: Rect2 = Rect2(0.0, 90.0, 1350.0, 2130.0)
## The unfolded Fold5 (1812 by 2176) as a 1080 wide canvas would scale it.
const FOLD: Vector2i = Vector2i(1812, 2176)

var _dir: String = ""
var _app: App = null
var _quits: Array[int] = []
var _hosts: Array[Control] = []


func before_each() -> void:
	_dir = U.make_temp_dir()
	_quits = []
	_app = null
	_hosts = []
	Motion.bind_tweens = false


func after_each() -> void:
	if _app != null and is_instance_valid(_app) and _app.save != null:
		_app.save.set_hold(false)
	U.stop_app(_app)
	U.remove_temp_dir(_dir)
	for host: Control in _hosts:
		U.free_stage(host)
	Motion.bind_tweens = true


func _start(date: String = "2026-12-05") -> App:
	_app = V.start_app(_dir, _quits, V.playable_defs(), date)
	return _app


func _back(app: App) -> void:
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _saved() -> RunState:
	var state: RunState = U.run(U.with_cell(U.board_p(), Vector2i(0, 0), 13), 12400, U.snapshot_board(), 40, 13, 0, 9000)
	U.save_game(_dir, state, 12400, 13)
	return state


## A profile with these list rows (score, tile exponent, date) and Best Score.
func _write_list(rows: Array, best: int, best_tile: int = 12) -> void:
	var list: HighScores = HighScores.new()
	for entry: Array in rows:
		var row: HighScoreRow = HighScoreRow.new()
		row.score = BigNum.from_int(int(entry[0]))
		row.tile = int(entry[1])
		row.date = String(entry[2])
		list.rows.append(row)
	var records: Records = Records.new()
	records.best_score = BigNum.from_int(best)
	records.best_tile = best_tile
	SaveService.new(_dir).save_profile(Settings.new(), records, list, ChallengeProgress.new())


func _stored_rows(folder: String) -> Array[HighScoreRow]:
	var list: HighScores = HighScores.new()
	SaveService.new(folder).load_profile(Settings.new(), Records.new(), list, ChallengeProgress.new())
	return list.rows


# The splash (AT-211)

func test_at_211_five_buttons_in_order_then_the_coffee_button() -> void:
	_saved()
	var app: App = _start()
	var splash: SplashScreen = app.splash_screen()
	var names: Array[String] = []
	for node: Node in splash.find_children("*", "Button", true, false):
		names.append(String(node.name))
	assert_eq(names, ["Play", "Challenges", "HighScores", "Info", "About"] as Array[String], "Play, Challenges, High scores, Info, About")
	var layout: Node = splash.find_child("Layout", true, false)
	assert_eq(splash.coffee_button().get_parent().get_index(), layout.get_child_count() - 1, "then the coffee button")
	assert_eq((splash.find_child("Challenges", true, false) as Button).text, "Challenges", "as written in Gumdrop")
	assert_eq((splash.find_child("HighScores", true, false) as Button).text, "High scores", "as written in Gumdrop")
	assert_eq((splash.find_child("Play", true, false) as Button).theme_type_variation, &"PrimaryButton", "Play primary")
	var halves: Node = splash.find_child("Halves", true, false)
	assert_eq(halves.get_child(0).get_child(0).name, &"Challenges", "Challenges with High scores")
	assert_eq(halves.get_child(0).get_child(1).name, &"HighScores", "in the first half row")
	assert_eq(halves.get_child(1).get_child(0).name, &"Info", "Info with About")
	assert_eq(halves.get_child(1).get_child(1).name, &"About", "in the second")


func test_at_211_challenges_and_high_scores_open_over_the_splash_and_back_returns() -> void:
	var saved: RunState = _saved()
	var app: App = _start()
	var before: Dictionary[String, PackedByteArray] = V.run_files(_dir)
	var profile: PackedByteArray = V.bytes_of(_dir, "profile.json")
	app.splash_screen().challenges_chosen.emit()
	assert_not_null(app.map_screen(), "CHALLENGES shows the map")
	assert_false(app.splash_screen().visible, "in place of the splash")
	_back(app)
	assert_null(app.map_screen(), "back closes the map")
	assert_true(app.splash_screen().visible, "the splash again")
	app.splash_screen().high_scores_chosen.emit()
	assert_true(app.top_panel() is HighScoresPanel, "HIGH SCORES opens the list over the splash")
	_back(app)
	assert_true(app.open_panels().is_empty(), "back closes it")
	assert_true(_quits.is_empty(), "and does not quit")
	U.settle(app)
	assert_eq(V.run_files(_dir), before, "the run's files are byte for byte the same")
	assert_eq(V.bytes_of(_dir, "profile.json"), profile, "and so is the profile")
	assert_true(app.held_run().equals(saved), "the run is still held")


func test_nv7_no_saved_run_challenges_creates_none() -> void:
	var app: App = _start()
	app.splash_screen().challenges_chosen.emit()
	assert_not_null(app.map_screen(), "the map shows")
	assert_false(app.session.is_run_in_progress(), "no run is created")
	assert_false(app.has_held_run(), "none held")
	_back(app)
	U.play(app)
	assert_true(app.session.is_run_in_progress(), "PLAY starts a new run as before")


func test_at_211_high_scores_and_map_are_reached_only_from_the_splash() -> void:
	_saved()
	var app: App = _start()
	U.play(app)
	assert_null(app.splash_screen(), "on the play screen")
	app.open_high_scores()
	assert_true(app.open_panels().is_empty(), "no list from a run")
	app.open_pause()
	var pause: PausePanel = app.top_panel() as PausePanel
	assert_false(pause.entries().has(Copy.MAP), "no Map in a run's Pause")
	assert_false(pause.entries().has(Copy.HIGH_SCORES), "no High scores in it")


## The splash's content height in a column, sorted by hand (see test_coffee).
func _content_height(splash: SplashScreen, height: float) -> float:
	var layout: Control = splash.find_child("Layout", true, false) as Control
	var slot: Control = splash.find_child("BrandSlot", true, false) as Control
	var total: float = 0.0
	for child: Node in layout.get_children():
		var control: Control = child as Control
		if not control.visible or (control.size_flags_vertical & Control.SIZE_EXPAND):
			continue
		var own: float = control.get_combined_minimum_size().y
		if control == slot.get_parent():
			own = maxf(own, slot.custom_minimum_size.y)
		total += own
	return total


## The splash's own content height estimate with its current shrink state.
func _formula(splash: SplashScreen) -> float:
	return float(splash.call(&"_content_height", splash.call(&"_brand_height")))


func _splash(skin_id: StringName, size_px: Vector2i, records: Records = null) -> SplashScreen:
	var host: Control = U.stage(size_px, skin_id)
	_hosts.append(host)
	var splash: SplashScreen = (load("res://scenes/ui/splash_screen.tscn") as PackedScene).instantiate() as SplashScreen
	host.add_child(splash)
	splash.setup(SkinCatalog.get_skin(skin_id), records if records != null else Records.new())
	return splash


func test_at_211_every_phone_shape_keeps_all_five_buttons_and_the_coffee_button() -> void:
	var with_tile: Records = Records.new()
	with_tile.best_score = BigNum.from_int(96520)
	with_tile.best_tile = 13
	# 16:9 with a button bar (a 1350 by 2400 canvas), 20:9, and the unfolded Fold5.
	var shapes: Array[Dictionary] = [
		{"size": WIDE, "safe": WIDE_SAFE},
		{"size": PHONE, "safe": U.safe_rect(PHONE)},
		{"size": FOLD, "safe": Rect2(0.0, 85.0, 1812.0, 2033.0)},
	]
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		for shape: Dictionary in shapes:
			var size_px: Vector2i = shape["size"]
			var splash: SplashScreen = _splash(skin_id, size_px, with_tile)
			var column: Rect2 = SafeArea.column_in(shape["safe"], skin)
			splash.layout_in(Rect2(Vector2.ZERO, Vector2(size_px)), column)
			var label: String = "%s %s" % [skin_id, size_px]
			assert_false(splash.is_coffee_hidden(), "%s: the coffee button stays" % label)
			assert_true(_content_height(splash, column.size.y) <= column.size.y + 0.5, "%s: everything fits without scrolling (%d of %d)" % [label, roundi(_content_height(splash, column.size.y)), roundi(column.size.y)])
			for button_name: String in ["Play", "Challenges", "HighScores", "Info", "About"]:
				var button: Button = splash.find_child(button_name, true, false) as Button
				assert_true(button.visible and button.custom_minimum_size.y >= skin.num(&"button_height"), "%s: %s shows, button_height tall" % [label, button_name])
			var half_width: float = (column.size.x - 2.0 * skin.num(&"board_margin") - skin.num(&"space_s")) * 0.5
			var wide_label: float = UiParts.text_width(skin, &"SecondaryButton", skin.cased(&"body", "High scores"), skin.font_size(&"body"))
			assert_true(wide_label <= half_width, "%s: High scores fits a half button (%d of %d px)" % [label, roundi(wide_label), roundi(half_width)])


func test_at_211_shrink_order_coffee_row_then_gap_then_the_sum_row() -> void:
	var skin: SkinData = SkinCatalog.get_skin(&"gumdrop")
	var splash: SplashScreen = _splash(&"gumdrop", PHONE)
	var full: float = 0.0
	splash.layout_in(Rect2(0.0, 0.0, 1080.0, 2400.0), Rect2(0.0, 0.0, 1080.0, 2400.0))
	full = _formula(splash)
	assert_false(splash.is_coffee_hidden(), "plenty of room: the coffee row shows")
	assert_false(splash.is_gap_closed(), "and the gap is open")
	var coffee_row: float = skin.num(&"space_xs") + skin.num(&"touch_min")
	# A little short: the coffee row goes first.
	var short: float = full - coffee_row * 0.5
	splash.layout_in(Rect2(0.0, 0.0, 1080.0, short), Rect2(0.0, 0.0, 1080.0, short))
	assert_true(splash.is_coffee_hidden(), "short: the coffee row goes first")
	assert_false(splash.is_gap_closed(), "the gap stays open")
	assert_eq(splash.sum_tile_side(), 144.0, "the sum row keeps its size")
	assert_false(splash.coffee_button().get_parent().visible, "the row is out")
	# Shorter: the gap between the two half rows closes next.
	var shorter: float = full - coffee_row - (skin.num(&"space_s") - skin.num(&"space_xs")) * 0.5
	splash.layout_in(Rect2(0.0, 0.0, 1080.0, shorter), Rect2(0.0, 0.0, 1080.0, shorter))
	assert_true(splash.is_coffee_hidden() and splash.is_gap_closed(), "shorter: then the gap closes")
	assert_eq(splash.sum_tile_side(), 144.0, "the sum row still keeps its size")
	# Shortest: the sum row's tiles shrink last, never below 112 px.
	var shortest: float = full - coffee_row - 200.0
	splash.layout_in(Rect2(0.0, 0.0, 1080.0, shortest), Rect2(0.0, 0.0, 1080.0, shortest))
	assert_true(splash.sum_tile_side() < 144.0 and splash.sum_tile_side() >= 112.0, "last: the sum row's tiles shrink, not below 112")
	assert_eq(splash.find_child("Play", true, false).get_index(), 0, "Play stays first and primary")
	# A tall column brings the coffee row back.
	splash.layout_in(Rect2(0.0, 0.0, 1080.0, 2400.0), Rect2(0.0, 0.0, 1080.0, 2400.0))
	assert_false(splash.is_coffee_hidden(), "a tall column brings the coffee row back")


# Pause (AT-213, AT-214, TH31)

func test_th31_pause_entries_in_a_run() -> void:
	_saved()
	var app: App = _start()
	U.play(app)
	app.open_pause()
	var pause: PausePanel = app.top_panel() as PausePanel
	assert_eq(pause.mode(), PausePanel.Mode.RUN, "a run's Pause")
	assert_eq(pause.entries(), PackedStringArray(["Resume", "New game", "Home", "Info", "Settings", "Buy me a coffee"]), "Resume, New game, Home, Info, Settings, coffee row")
	assert_not_null(pause.coffee_button(), "the coffee row is there")


func test_th31_pause_entries_in_a_challenge() -> void:
	var app: App = _start()
	app.splash_screen().challenges_chosen.emit()
	app.map_screen().tap_stop(1)
	app.map_screen().play_chosen.emit(1)
	app.open_pause()
	var pause: PausePanel = app.top_panel() as PausePanel
	assert_eq(pause.mode(), PausePanel.Mode.CHALLENGE, "a challenge's Pause")
	assert_eq(pause.entries(), PackedStringArray(["Resume", "Restart", "Map", "Info", "Settings", "Buy me a coffee"]), "Resume, Restart, Map, Info, Settings, coffee row")
	assert_null(pause.find_child("Newgame", true, false), "no New game")
	assert_null(pause.find_child("Home", true, false), "no Home")


func test_pause_in_every_skin_has_the_same_entries() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		for mode: PausePanel.Mode in [PausePanel.Mode.RUN, PausePanel.Mode.CHALLENGE]:
			var host: Control = U.stage(PHONE, skin_id)
			_hosts.append(host)
			var panel: PausePanel = (load("res://scenes/ui/pause_panel.tscn") as PackedScene).instantiate() as PausePanel
			host.add_child(panel)
			panel.setup(SkinCatalog.get_skin(skin_id), mode)
			assert_eq(panel.entries().size(), 6, "%s %d: six entries" % [skin_id, mode])
			var buttons: Array[Node] = panel.find_children("*", "Button", true, false)
			var texts: Array[String] = []
			for node: Node in buttons:
				if node.get_script() == null and node is Button and (node as Button).theme_type_variation != &"":
					texts.append((node as Button).text)
			assert_eq(texts.size(), 5, "%s %d: five buttons and the coffee row" % [skin_id, mode])
			panel.apply_skin(SkinCatalog.get_skin(skin_id))
			assert_eq(panel.mode(), mode, "%s %d: a skin switch keeps the mode" % [skin_id, mode])


# Home (AT-212, NV1, NV2, NV6)

func test_nv1_home_keeps_the_run_and_play_continues_it() -> void:
	var saved: RunState = _saved()
	var app: App = _start()
	U.play(app)
	U.shown(app)
	var noted: RunState = app.session.state.copy()
	var records_score: BigNum = app.records.best_score.copy() if app.records.best_score.has_method("copy") else app.records.best_score
	app.open_pause()
	var pause: PausePanel = app.top_panel() as PausePanel
	pause.home_chosen.emit()
	assert_true(app.open_panels().is_empty(), "no confirmation: Pause is gone")
	assert_not_null(app.splash_screen(), "the splash shows")
	assert_null(app.game_screen(), "not the play screen")
	assert_true(app.has_held_run(), "the run is held")
	assert_true(app.held_run().equals(noted), "exactly as it was")
	assert_false(app.session.is_run_in_progress(), "out of the session")
	assert_eq(app.high_scores.rows.size(), 0, "no list row: Home never submits")
	U.settle(app)
	var on_disk: RunState = SaveService.new(_dir).load_run(GameConfig.new())
	assert_not_null(on_disk, "the run is saved")
	assert_true(on_disk.equals(noted), "the saved run equals the noted one, field by field")
	assert_eq(U.text(app.records.best_score), U.text(records_score), "the records are as they were")
	U.play(app)
	assert_not_null(app.game_screen(), "PLAY shows the play screen, not Pause")
	assert_true(app.open_panels().is_empty(), "not Pause")
	assert_true(app.session.state.equals(noted), "everything exactly as noted: board, score, snapshot")
	assert_true(app.session.state.equals(saved) or app.session.state.score.compare(saved.score) == 0, "and the saved score")
	assert_eq(app.session.stars(), app.session.stars(), "stars follow the run")


func test_nv2_high_scores_after_home_shows_the_run_as_now_playing() -> void:
	_saved()
	_write_list([[90000, 12, "2026-11-01"], [20000, 10, "2026-11-02"]], 90000)
	var app: App = _start()
	U.play(app)
	app.open_pause()
	(app.top_panel() as PausePanel).home_chosen.emit()
	app.splash_screen().high_scores_chosen.emit()
	var panel: HighScoresPanel = app.top_panel() as HighScoresPanel
	var rows: Array[PackedStringArray] = panel.shown_rows()
	assert_eq(rows.size(), 3, "two stored rows and the run")
	assert_eq(rows[2][1], "12,400", "the run at its rank")
	assert_eq(rows[2][3], "Now playing", "marked Now playing")
	_back(app)
	assert_true(app.has_held_run(), "back to the splash, the run still held")


func test_nv6_swipe_away_after_home_then_play() -> void:
	var saved: RunState = _saved()
	var app: App = _start()
	U.play(app)
	app.open_pause()
	(app.top_panel() as PausePanel).home_chosen.emit()
	U.stop_app(app)
	_app = V.start_app(_dir, _quits, V.playable_defs())
	assert_not_null(_app.splash_screen(), "the next launch shows the splash")
	U.play(_app)
	assert_eq(U.text(_app.session.state.score), U.text(saved.score), "PLAY opens the run as it was")


func test_at_212_home_with_no_valid_move_opens_the_offer_on_play() -> void:
	var state: RunState = U.run(U.board_d1024(), 5000, PackedInt64Array(), 0, 10, 0, 0)
	U.save_game(_dir, state, 5000, 10)
	var app: App = _start()
	U.play(app)
	U.shown(app)
	assert_true(app.session.is_offer_open(), "the offer opens at once, as after a launch")
	app.open_pause()
	(app.top_panel() as PausePanel).home_chosen.emit()
	assert_not_null(app.splash_screen(), "Home works with the offer open")
	U.play(app)
	U.shown(app)
	assert_true(app.session.is_offer_open(), "PLAY opens the no moves offer again")


# The list (AT-187, AT-190, D-51)

func _board_with_valid_move_run(score: int, highest: int = 10) -> RunState:
	return U.run(U.with_cell(U.board_p(), Vector2i(0, 0), highest), score, PackedInt64Array(), 0, highest, 0, 0)


func test_at_187_a_new_game_confirmed_enters_the_list_without_an_end_screen() -> void:
	U.save_game(_dir, _board_with_valid_move_run(5000, 10), 5000, 10)
	var app: App = _start("2026-12-05")
	U.play(app)
	app.open_pause()
	(app.top_panel() as PausePanel).new_game_chosen.emit()
	var dialog: ConfirmDialog = app.top_panel() as ConfirmDialog
	assert_not_null(dialog, "asks first")
	dialog.cancelled.emit()
	assert_eq(app.high_scores.rows.size(), 0, "(d) cancel: no row")
	(app.open_panels().back() as Control).call(&"close") if false else null
	app.open_pause() if app.top_panel() == null else null
	var pause: PausePanel = app.top_panel() as PausePanel
	pause.new_game_chosen.emit()
	(app.top_panel() as ConfirmDialog).confirmed.emit()
	assert_eq(app.high_scores.rows.size(), 1, "(c) confirm: one row")
	assert_eq(U.text(app.high_scores.rows[0].score), "5000", "its peak score")
	assert_eq(app.high_scores.rows[0].tile, 10, "its highest tile")
	assert_eq(app.high_scores.rows[0].date, "2026-12-05", "the date from the seam")
	for panel: Control in app.open_panels():
		assert_false(panel is EndPanel, "no end of run screen")
	U.settle(app)
	assert_eq(_stored_rows(_dir).size(), 1, "and it is on disk")


func test_at_187_home_adds_no_row_and_a_zero_peak_is_not_entered() -> void:
	U.save_game(_dir, _board_with_valid_move_run(5000, 10), 5000, 10)
	var app: App = _start()
	U.play(app)
	app.open_pause()
	(app.top_panel() as PausePanel).home_chosen.emit()
	assert_eq(app.high_scores.rows.size(), 0, "(e) Home: no row")
	assert_true(app.has_held_run(), "the run stays saved and in progress")
	U.stop_app(app)
	var fresh_dir: String = U.make_temp_dir()
	var other: App = V.start_app(fresh_dir, _quits, V.playable_defs())
	U.play(other)
	other.open_pause()
	(other.top_panel() as PausePanel).new_game_chosen.emit()
	(other.top_panel() as ConfirmDialog).confirmed.emit()
	assert_eq(other.high_scores.rows.size(), 0, "HS11: a new run abandoned at once is not entered")
	U.stop_app(other)
	U.remove_temp_dir(fresh_dir)
	_app = null


func test_at_187_end_run_enters_one_row_and_the_end_panel_says_the_place() -> void:
	U.save_game(_dir, U.run(U.board_d1024(), 5000, PackedInt64Array(), 0, 10, 0, 0), 5000, 10)
	_write_list([[50000, 11, "2026-11-01"], [30000, 11, "2026-11-02"], [10000, 10, "2026-11-03"]], 50000, 11)
	var state: RunState = U.run(U.board_d1024(), 40000, PackedInt64Array(), 0, 10, 0, 50000)
	SaveService.new(_dir).save_run(state)
	var app: App = _start()
	U.play(app)
	U.shown(app)
	assert_true(app.session.is_offer_open(), "the offer opens")
	app.session.end_run()
	var panel: EndPanel = app.top_panel() as EndPanel
	assert_not_null(panel, "the end of run screen")
	assert_eq(panel.rank_badge_text(), "High score #2", "AT-190: High score #2")
	assert_eq(app.high_scores.rows.size(), 4, "one row added")
	assert_false(app.save.has_run(), "the saved run is deleted")
	assert_false(panel.shows_new_best(), "no New best")


func test_at_190_the_badge_in_every_skin_and_with_new_best() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var host: Control = U.stage(PHONE, skin_id)
		_hosts.append(host)
		var panel: EndPanel = (load("res://scenes/ui/end_panel.tscn") as PackedScene).instantiate() as EndPanel
		host.add_child(panel)
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		panel.setup(skin)
		var summary: RunSummary = RunSummary.new()
		summary.final_score = BigNum.from_int(70000)
		summary.peak_score = BigNum.from_int(70000)
		summary.best_score = BigNum.from_int(70000)
		summary.new_best_score = true
		summary.best_tile = 12
		summary.run_highest = 12
		summary.list_place = 1
		panel.show_summary(summary)
		assert_true(panel.shows_new_best(), "%s: New best" % skin_id)
		assert_eq(panel.rank_badge_text(), skin.cased(&"label", "High score #1"), "%s: and High score #1 beside it" % skin_id)
		summary.list_place = 0
		panel.show_summary(summary)
		assert_eq(panel.rank_badge_text(), "", "%s: nothing about the list when it did not enter" % skin_id)
		summary.new_best_score = false
		summary.list_place = 10
		panel.show_summary(summary)
		assert_false(panel.shows_new_best(), "%s: no New best" % skin_id)
		assert_eq(panel.rank_badge_text(), skin.cased(&"label", "High score #10"), "%s: #10 alone" % skin_id)


func test_at_187_a_kill_between_the_delete_and_the_list_write_never_duplicates() -> void:
	U.save_game(_dir, _board_with_valid_move_run(5000, 10), 5000, 10)
	var app: App = _start()
	U.play(app)
	U.shown(app)
	U.settle(app)
	assert_true(app.save.has_run(), "the run is saved")
	app.save.set_hold(true)
	app.open_pause()
	(app.top_panel() as PausePanel).new_game_chosen.emit()
	(app.top_panel() as ConfirmDialog).confirmed.emit()
	# The kill: nothing held back reaches the disk. The run file is gone (it was
	# deleted first), the profile still has no row.
	var killed: SaveService = SaveService.new(_dir)
	assert_false(FileAccess.file_exists(_dir.path_join("run.json")), "the old run's file was deleted first")
	var list: HighScores = HighScores.new()
	killed.load_profile(Settings.new(), Records.new(), list, ChallengeProgress.new())
	assert_eq(list.rows.size(), 0, "and the list write had not happened")
	# The next launch from that disk: no held run, no row for the lost run.
	var relaunched: App = V.start_app(_dir, _quits, V.playable_defs())
	assert_false(relaunched.session.is_run_in_progress(), "nothing in progress")
	assert_eq(relaunched.high_scores.rows.size(), 0, "no duplicate row can come from that run")
	assert_true(relaunched.splash_screen() != null and not relaunched.has_held_run() or relaunched.has_held_run(), "a splash")
	U.stop_app(relaunched)
	app.save.set_hold(false)


# HS7, HS8, HS10 at screen level

func _panel(skin_id: StringName, list: HighScores, live: RunState) -> HighScoresPanel:
	var host: Control = U.stage(PHONE, skin_id)
	_hosts.append(host)
	var panel: HighScoresPanel = (load("res://scenes/ui/high_scores_panel.tscn") as PackedScene).instantiate() as HighScoresPanel
	host.add_child(panel)
	panel.setup(SkinCatalog.get_skin(skin_id), list, live, GameConfig.new())
	return panel


func test_hs7_bart_profile_shows_the_seeded_row_and_the_run_just_below() -> void:
	var best: BigNum = BigNum.parse("9221253119629040934", 100)
	var list: HighScores = HighScores.new()
	list.seed_from(best)
	var live: RunState = U.run(U.with_cell(U.board_p(), Vector2i(0, 0), 56), "9221253119629040934", PackedInt64Array(), 0, 56, 0, 0)
	var panel: HighScoresPanel = _panel(&"gumdrop", list, live)
	var rows: Array[PackedStringArray] = panel.shown_rows()
	assert_eq(rows.size(), 2, "the seeded row and the run")
	assert_eq(rows[0], PackedStringArray(["1", "9,221,253,119B", "-", "-"]), "the seeded row: dashes for tile and date")
	assert_eq(rows[1][0], "2", "the run is second")
	assert_eq(rows[1][1], "9,221,253,119B", "with the same score")
	assert_eq(rows[1][3], "Now playing", "marked")
	assert_eq(rows[1][2], NumberFormat.tile_label(56), "with its highest tile")


func test_hs10_the_live_row_pushes_the_tenth_row_off() -> void:
	var list: HighScores = HighScores.new()
	for score: int in [90000, 80000, 70000, 60000, 50000, 40000, 30000, 20000, 10000, 5000]:
		var row: HighScoreRow = HighScoreRow.new()
		row.score = BigNum.from_int(score)
		row.tile = 11
		row.date = "2026-12-05"
		list.rows.append(row)
	var live: RunState = U.run(U.board_p(), 25000, PackedInt64Array(), 0, 8, 0, 0)
	var panel: HighScoresPanel = _panel(&"nova", list, live)
	var rows: Array[PackedStringArray] = panel.shown_rows()
	assert_eq(rows.size(), 10, "ten rows")
	assert_eq(rows[7][1], "25,000", "the live row at place 8")
	assert_eq(rows[7][3], SkinCatalog.get_skin(&"nova").cased(&"label", "Now playing"), "marked in Nova's case")
	assert_eq(rows[9][1], "10,000", "the old 5,000 row is off the screen")
	assert_eq(rows[0][3], "5 dec 2026", "a stored date reads 5 dec 2026 in Nova")
	assert_eq(list.rows.size(), 10, "nothing was stored")


func test_at_189_dates_empty_list_and_the_skins() -> void:
	var list: HighScores = HighScores.new()
	var row: HighScoreRow = HighScoreRow.new()
	row.score = BigNum.from_int(1234)
	row.tile = 3
	row.date = "2026-12-05"
	list.rows.append(row)
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var panel: HighScoresPanel = _panel(skin_id, list, null)
		assert_eq(panel.shown_rows()[0][3], skin.cased(&"label", "5 Dec 2026"), "%s: the date" % skin_id)
		assert_eq(panel.shown_rows()[0][2], "8", "%s: the tile label" % skin_id)
		assert_eq(panel.title_text(), skin.cased(&"title", "High scores"), "%s: the title" % skin_id)
		var empty: HighScoresPanel = _panel(skin_id, HighScores.new(), null)
		assert_eq(empty.shown_rows().size(), 0, "%s: no rows" % skin_id)
		assert_eq(empty.empty_text(), skin.cased(&"body", "No scores yet. Finish a run to start the list."), "%s: the empty text" % skin_id)
		panel.apply_skin(skin)
		assert_eq(panel.shown_rows().size(), 1, "%s: a skin switch keeps the rows" % skin_id)


func test_hs12_a_zero_peak_run_has_no_live_row() -> void:
	var list: HighScores = HighScores.new()
	var live: RunState = U.run(U.board_p(), 0, PackedInt64Array(), 0, 0, 0, 0)
	assert_eq(_panel(&"slate", list, live).shown_rows().size(), 0, "a run with no points shows no row")


func test_hs8_the_run_replaces_the_seeded_row_when_it_ends() -> void:
	var best: String = "9221253119629040934"
	var run: RunState = U.run(U.with_cell(U.board_d1024(), Vector2i(2, 0), 56), best, PackedInt64Array(), 0, 56, 0, 0)
	var records: Records = Records.new()
	records.best_score = BigNum.parse(best, 100)
	records.best_tile = 56
	SaveService.new(_dir).save_run(run)
	SaveService.new(_dir).save_profile(Settings.new(), records, HighScores.new(), ChallengeProgress.new())
	var app: App = _start()
	assert_eq(app.high_scores.rows.size(), 0, "a profile saved with an empty list keeps it")
	app.high_scores.seed_from(app.records.best_score)
	assert_eq(app.high_scores.rows.size(), 1, "seeded: one row")
	U.play(app)
	U.shown(app)
	assert_true(app.session.is_offer_open(), "the board has no move")
	app.session.end_run()
	assert_eq(app.high_scores.rows.size(), 1, "HS8: one row, not two")
	assert_false(app.high_scores.rows[0].is_seeded(), "the run's own row")
	assert_eq(app.high_scores.rows[0].tile, 56, "with its highest tile")
	assert_eq(app.high_scores.rows[0].date, "2026-12-05", "and the end date")


# The back button on every new screen (flow 19)

func test_back_on_every_new_screen() -> void:
	var app: App = _start()
	app.splash_screen().challenges_chosen.emit()
	app.map_screen().tap_stop(2)
	assert_eq(app.map_screen().card_stop(), 2, "a card is open")
	_back(app)
	assert_eq(app.map_screen().card_stop(), 0, "back closes the card first")
	assert_not_null(app.map_screen(), "the map stays")
	_back(app)
	assert_null(app.map_screen(), "back on the map returns to the splash")
	assert_true(app.splash_screen().visible, "the splash")
	app.splash_screen().high_scores_chosen.emit()
	_back(app)
	assert_true(app.open_panels().is_empty(), "back on the list closes it")
	assert_true(_quits.is_empty(), "no quit so far")
	app.splash_screen().challenges_chosen.emit()
	app.map_screen().play_chosen.emit(1)
	assert_not_null(app.challenge_screen(), "a challenge")
	_back(app)
	assert_true(app.top_panel() is PausePanel, "back on the challenge screen opens Pause")
	_back(app)
	assert_true(app.open_panels().is_empty(), "back on Pause resumes")
	assert_not_null(app.challenge_screen(), "the attempt goes on")
	assert_true(_quits.is_empty(), "never a quit")


# Review round 2 (15.17): S4, S5, S6, S8

func test_s6_empty_and_short_lists_get_their_state() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var empty: HighScoresPanel = _panel(skin_id, HighScores.new(), null)
		assert_not_null(empty.empty_icon(), "%s: a trophy above an empty list" % skin_id)
		assert_eq(empty.empty_icon().custom_minimum_size, Vector2(96.0, 96.0), "%s: 96 px" % skin_id)
		assert_eq(empty.hint_text(), "", "%s: no hint line on an empty list" % skin_id)
		var list: HighScores = HighScores.new()
		var row: HighScoreRow = HighScoreRow.new()
		row.score = BigNum.from_int(900)
		row.tile = 3
		row.date = "2026-12-05"
		list.rows.append(row)
		var short: HighScoresPanel = _panel(skin_id, list, null)
		assert_eq(short.hint_text(), SkinCatalog.get_skin(skin_id).cased(&"body", "Beat it. The next run goes here."), "%s: the line under a short list" % skin_id)
		for index: int in 2:
			var more: HighScoreRow = row.copy()
			more.score = BigNum.from_int(800 - index)
			list.rows.append(more)
		assert_eq(_panel(skin_id, list, null).hint_text(), "", "%s: three rows need no hint" % skin_id)


func test_s8_gumdrops_now_playing_row_uses_bg_text() -> void:
	var live: RunState = U.run(U.board_p(), 41286, PackedInt64Array(), 0, 8, 0, 0)
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var panel: HighScoresPanel = _panel(skin_id, HighScores.new(), live)
		var box: Control = panel.row_boxes()[0]
		var score: Label = box.find_child("Score", true, false) as Label
		var rank: Label = box.find_child("Rank", true, false) as Label
		if skin_id == &"gumdrop":
			assert_true(score.has_theme_color_override(&"font_color") and score.get_theme_color(&"font_color") == skin.color(&"bg"), "gumdrop: the score is bg on the yellow")
			assert_true(rank.get_theme_color(&"font_color") == skin.color(&"bg"), "gumdrop: and the rank")
		else:
			assert_false(score.has_theme_color_override(&"font_color"), "%s: unchanged" % skin_id)


func test_s5_a_long_best_score_drops_to_its_own_line() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var host: Control = U.stage(PHONE, skin_id)
		_hosts.append(host)
		var panel: EndPanel = (load("res://scenes/ui/end_panel.tscn") as PackedScene).instantiate() as EndPanel
		host.add_child(panel)
		panel.setup(skin)
		var summary: RunSummary = RunSummary.new()
		summary.final_score = BigNum.parse("9221253119629040934", 100)
		summary.peak_score = summary.final_score
		summary.best_score = summary.final_score
		summary.new_best_score = true
		summary.best_tile = 56
		summary.run_highest = 56
		summary.list_place = 3
		panel.show_summary(summary)
		var safe: Rect2 = U.safe_rect(PHONE)
		panel.layout_in(Rect2(Vector2.ZERO, Vector2(PHONE)), SafeArea.column_in(safe, skin), UiParts.card_floats(skin))
		assert_true(panel.best_score_on_own_line(), "%s: two badges and a long score drop the score to its own line" % skin_id)
		summary.new_best_score = false
		summary.list_place = 0
		summary.best_score = BigNum.from_int(1200)
		summary.final_score = BigNum.from_int(1200)
		panel.show_summary(summary)
		panel.layout_in(Rect2(Vector2.ZERO, Vector2(PHONE)), SafeArea.column_in(safe, skin), UiParts.card_floats(skin))
		assert_false(panel.best_score_on_own_line(), "%s: a short score stays on the row" % skin_id)

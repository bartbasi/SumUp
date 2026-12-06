extends "res://tests/base_test.gd"
## Review round 3 and its follow ups: the won panel on the last stop (15.18),
## Pause locked between a challenge's ending move and its end panel (QA26-02),
## and the catalog count guard (a catalog change can never silently empty a
## player's beaten list).

const U := preload("res://tests/ui/ui_fixtures.gd")
const V := preload("res://tests/ui/v2_fixtures.gd")
const Copy := preload("res://src/ui/screen_copy.gd")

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
	for host: Control in _hosts:
		U.free_stage(host)
	if _app != null and is_instance_valid(_app) and _app.save != null:
		_app.save.set_hold(false)
	U.stop_app(_app)
	U.remove_temp_dir(_dir)
	Motion.bind_tweens = true


func _start(list: Array[ChallengeDef] = V.playable_defs()) -> App:
	_app = V.start_app(_dir, _quits, list)
	return _app


func _back(app: App) -> void:
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _play_stop(app: App, stop: int) -> void:
	if app.map_screen() == null:
		app.splash_screen().challenges_chosen.emit()
	app.map_screen().tap_stop(stop)
	app.map_screen().card_play_button().pressed.emit()
	V.lay_out(app)
	V.gate(app)
	V.finish_move(app)


# The won panel on the last stop (R3-S2)

func _panel(skin_id: StringName, status: ChallengeState.Status, stop: int, has_next: bool, all_beaten: bool) -> ChallengeEndPanel:
	var host: Control = U.stage(Vector2i(1080, 2400), skin_id)
	_hosts.append(host)
	var panel: ChallengeEndPanel = (load("res://scenes/ui/challenge_end_panel.tscn") as PackedScene).instantiate() as ChallengeEndPanel
	host.add_child(panel)
	panel.setup(SkinCatalog.get_skin(skin_id))
	panel.show_result(status, stop, BigNum.from_int(5000), BigNum.from_int(4838), has_next, 30, all_beaten)
	return panel


func _which(panel: ChallengeEndPanel) -> Label:
	return panel.find_child("Which", true, false) as Label


func test_the_last_stop_won_with_every_stop_beaten_reads_all_30_beaten_in_lit() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var panel: ChallengeEndPanel = _panel(skin_id, ChallengeState.Status.WON, 30, false, true)
		var which: Label = _which(panel)
		assert_not_null(which, "%s: the label line" % skin_id)
		assert_eq(which.text, skin.cased(&"label", "All 30 beaten"), "%s: All 30 beaten" % skin_id)
		assert_eq(which.get_theme_color(&"font_color"), skin.color(&"lit"), "%s: in the lit color" % skin_id)


func test_the_last_stop_won_with_earlier_stops_open_keeps_challenge_30_of_30() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var panel: ChallengeEndPanel = _panel(skin_id, ChallengeState.Status.WON, 30, false, false)
		assert_eq(_which(panel).text, skin.cased(&"label", "Challenge 30 of 30"), "%s: Challenge 30 of 30" % skin_id)
		assert_false(_which(panel).has_theme_color_override(&"font_color"), "%s: no lit override" % skin_id)


func test_a_win_with_a_next_stop_and_a_loss_never_read_all_beaten() -> void:
	var skin: SkinData = SkinCatalog.get_skin(&"gumdrop")
	var win: ChallengeEndPanel = _panel(&"gumdrop", ChallengeState.Status.WON, 7, true, true)
	assert_eq(_which(win).text, skin.cased(&"label", "Challenge 7 of 30"), "a win with a next stop")
	var lost: ChallengeEndPanel = _panel(&"gumdrop", ChallengeState.Status.LOST_OUT_OF_MOVES, 30, false, true)
	assert_eq(_which(lost).text, skin.cased(&"label", "Challenge 30 of 30"), "a loss on the last stop")


func test_the_app_tells_the_panel_when_every_stop_is_beaten() -> void:
	var app: App = _start()
	app.challenges.set_beaten(PackedInt32Array(range(1, 30)))
	_play_stop(app, 30)
	V.play_chain(app, V.CHAIN_ONE)
	V.play_chain(app, V.CHAIN_TWO)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_eq(_which(panel).text, app.skin.cased(&"label", "All 30 beaten"), "the last stop won with the rest beaten")
	U.stop_app(app)
	_app = null
	U.remove_temp_dir(_dir)
	_dir = U.make_temp_dir()
	var open: App = _start()
	open.challenges.set_beaten(PackedInt32Array([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28]))
	_play_stop(open, 30)
	V.play_chain(open, V.CHAIN_ONE)
	V.play_chain(open, V.CHAIN_TWO)
	var second: ChallengeEndPanel = open.top_panel() as ChallengeEndPanel
	assert_eq(_which(second).text, open.skin.cased(&"label", "Challenge 30 of 30"), "stop 30 won with stop 29 open keeps the plain line")


# Pause is locked until the end panel shows (QA26-02)

func _ended_app(target: int) -> App:
	var list: Array[ChallengeDef] = V.playable_defs()
	list[0] = V.def_copy(1, 2, target)
	var app: App = _start(list)
	_play_stop(app, 1)
	V.play_chain(app, V.CHAIN_ONE)
	return app


func _check_locked(app: App, label: String) -> void:
	app.open_pause()
	assert_null(app.top_panel(), "%s: Pause does not open" % label)
	_back(app)
	assert_null(app.top_panel(), "%s: back does not open Pause" % label)
	assert_not_null(app.challenge_screen(), "%s: back does not leave the screen" % label)
	assert_null(app.map_screen(), "%s: and does not show the map" % label)
	assert_true(_quits.is_empty(), "%s: or quit" % label)
	app.challenge_screen().hud().pause_pressed.emit()
	assert_null(app.top_panel(), "%s: the Pause button does nothing" % label)


func test_pause_and_back_are_ignored_while_the_winning_move_shows() -> void:
	var app: App = _ended_app(85)
	V.drag_chain(app.challenge_screen().board(), V.CHAIN_TWO)
	assert_eq(app.challenge_session.attempt().status, ChallengeState.Status.WON, "won at the commit")
	_check_locked(app, "before the gate")
	V.gate(app)
	_check_locked(app, "during the animation")
	V.finish_move(app)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_not_null(panel, "the end panel shows when the animation ends")
	assert_eq(panel.title_text(), "Challenge beaten", "the win panel")
	assert_true(app.challenges.is_beaten(1), "the stop is beaten")


func test_pause_and_back_are_ignored_while_the_losing_move_shows() -> void:
	var app: App = _ended_app(90)
	V.drag_chain(app.challenge_screen().board(), V.CHAIN_TWO)
	assert_eq(app.challenge_session.attempt().status, ChallengeState.Status.LOST_OUT_OF_MOVES, "lost at the commit")
	V.gate(app)
	_check_locked(app, "lost")
	V.finish_move(app)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	assert_not_null(panel, "the end panel shows")
	assert_eq(panel.title_text(), "Out of moves", "the loss panel")


func test_app_pause_and_resume_in_that_window_still_end_with_the_end_panel() -> void:
	var app: App = _ended_app(85)
	V.drag_chain(app.challenge_screen().board(), V.CHAIN_TWO)
	V.gate(app)
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	app.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_null(app.top_panel(), "nothing opens on the way")
	V.finish_move(app)
	assert_true(app.top_panel() is ChallengeEndPanel, "the end panel shows on return")


func test_pause_opens_again_after_try_again_and_in_a_running_attempt() -> void:
	var app: App = _ended_app(90)
	V.play_chain(app, V.CHAIN_TWO)
	var panel: ChallengeEndPanel = app.top_panel() as ChallengeEndPanel
	panel.retry_chosen.emit()
	V.gate(app)
	V.finish_move(app)
	app.open_pause()
	assert_true(app.top_panel() is PausePanel, "Pause opens in the fresh attempt")
	_back(app)
	assert_null(app.top_panel(), "back closes it")
	_back(app)
	assert_true(app.top_panel() is PausePanel, "back opens it again")


# The catalog count guard

func test_the_shipped_catalog_has_30_stops_and_every_part_follows_it() -> void:
	assert_eq(ChallengeCatalog.count(), 30, "the catalog has 30 stops")
	assert_eq(MapScreen.catalog_definitions().size(), 30, "the map builds 30 stops from it")
	for stop: int in range(1, 31):
		assert_eq(ChallengeCatalog.get_def(stop).stop, stop, "stop %d is in place" % stop)
	var all: PackedInt32Array = PackedInt32Array(range(1, 31))
	var progress: ChallengeProgress = ChallengeProgress.new()
	progress.set_beaten(all)
	# The codec's default stop count (no argument) is the catalog's count.
	var data: Dictionary = SaveCodec.profile_to_data(Settings.new(), Records.new(), HighScores.new(), progress)
	var loaded: ChallengeProgress = ChallengeProgress.new()
	var problems: PackedStringArray = SaveCodec.data_to_profile(data, Settings.new(), Records.new(), HighScores.new(), loaded)
	assert_true(problems.is_empty(), "the profile with all 30 beaten loads clean (%s)" % str(problems))
	assert_eq(loaded.beaten(), all, "all 30 are still beaten")
	assert_eq(loaded.beaten_count(), 30, "30 beaten")


func test_a_profile_with_all_30_beaten_survives_the_service_and_the_map_says_all_beaten() -> void:
	var progress: ChallengeProgress = ChallengeProgress.new()
	progress.set_beaten(PackedInt32Array(range(1, 31)))
	var service: SaveService = SaveService.new(_dir)
	assert_true(service.save_profile(Settings.new(), Records.new(), HighScores.new(), progress), "saved with the default stop count")
	var again: SaveService = SaveService.new(_dir)
	var back: ChallengeProgress = ChallengeProgress.new()
	again.load_profile(Settings.new(), Records.new(), HighScores.new(), back)
	assert_eq(back.beaten(), PackedInt32Array(range(1, 31)), "all 30 beaten after the load")
	var host: Control = U.stage(Vector2i(1080, 2400), &"gumdrop")
	_hosts.append(host)
	var map: MapScreen = (load("res://scenes/ui/map_screen.tscn") as PackedScene).instantiate() as MapScreen
	host.add_child(map)
	map.setup(SkinCatalog.get_skin(&"gumdrop"), back, GameConfig.new())
	assert_eq(map.progress_text(), Copy.ALL_BEATEN % 30, "the map shows All 30 beaten")
	assert_eq(map.progress_text(), "All 30 beaten", "as written")

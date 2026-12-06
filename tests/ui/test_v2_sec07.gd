extends "res://tests/base_test.gd"
## SEC-07 through the App: a run that ends while the phone clock reads a date
## the list refuses enters the list with the nearest real date, and the next
## launch finds the newest profile, list included.

const U := preload("res://tests/ui/ui_fixtures.gd")
const V := preload("res://tests/ui/v2_fixtures.gd")

var _dir: String = ""
var _app: App = null
var _quits: Array[int] = []


func before_each() -> void:
	_dir = U.make_temp_dir()
	_quits = []
	_app = null
	Motion.bind_tweens = false


func after_each() -> void:
	U.stop_app(_app)
	U.remove_temp_dir(_dir)
	Motion.bind_tweens = true


func test_real_date_takes_the_nearest_real_one() -> void:
	assert_eq(App.real_date("2026-12-05"), "2026-12-05", "a real date stays")
	assert_eq(App.real_date("1970-01-01"), "2000-01-01", "a 1970 clock")
	assert_eq(App.real_date("1999-12-31"), "2000-01-01", "before 2000")
	assert_eq(App.real_date(""), "2000-01-01", "empty")
	assert_eq(App.real_date("garbage"), "2000-01-01", "garbage")
	assert_eq(App.real_date("2026-13-45"), "2000-01-01", "an impossible date")
	assert_eq(App.real_date("-0001-01-01"), "2000-01-01", "a negative year")
	assert_eq(App.real_date("10000-01-01"), "9999-12-31", "year 10000")
	assert_eq(App.real_date("99999999-01-01"), "9999-12-31", "a far year")
	assert_eq(App.real_date("9999999999-01-01"), "9999-12-31", "a 10 digit year")
	assert_eq(App.real_date("%s-01-01" % "9".repeat(30)), "9999-12-31", "a 30 digit year")
	assert_eq(App.real_date("%s-01-01" % "1".repeat(300)), "9999-12-31", "a 300 digit year")
	assert_eq(App.real_date("+10000-01-01"), "2000-01-01", "a sign is unreadable")
	assert_eq(App.real_date(" 10000-01-01"), "2000-01-01", "a space is unreadable")
	assert_eq(App.real_date("1e5-01-01"), "2000-01-01", "not digits only")
	assert_eq(App.real_date("9999-12-31"), "9999-12-31", "the last real date stays")


func test_real_date_with_a_zero_padded_year() -> void:
	# Not a real date (the list takes exactly four digits), so it never passes
	# through. Its value decides: 2026 is not above 9999, so the nearest real
	# date is the floor; a padded year that is above 9999 gives the ceiling.
	assert_eq(App.real_date("0002026-01-01"), "2000-01-01", "padded 2026 is not a real date")
	assert_eq(App.real_date("0010000-01-01"), "9999-12-31", "padded 10000 is above 9999")
	assert_eq(App.real_date("%s9999-01-01" % "0".repeat(40)), "2000-01-01", "padded 9999 is not above 9999")
	assert_eq(App.real_date("0000-00-00"), "2000-01-01", "all zeros")


func test_the_app_hands_the_list_only_real_dates() -> void:
	var cases: Dictionary[String, String] = {"1970-01-01": "2000-01-01", "": "2000-01-01", "garbage": "2000-01-01", "10000-01-01": "9999-12-31", "2026-12-05": "2026-12-05"}
	for clock: String in cases:
		U.stop_app(_app)
		U.remove_temp_dir(_dir)
		_dir = U.make_temp_dir()
		U.save_game(_dir, U.run(U.board_d1024(), 5000, PackedInt64Array(), 0, 10, 0, 0), 5000, 10)
		_app = V.start_app(_dir, _quits, V.playable_defs(), clock)
		U.play(_app)
		U.shown(_app)
		_app.session.end_run()
		assert_eq(_app.high_scores.rows.size(), 1, "'%s': the run entered" % clock)
		assert_eq(_app.high_scores.rows[0].date, cases[clock], "'%s' is stored as %s" % [clock, cases[clock]])


func _launch_state() -> Array:
	var settings: Settings = Settings.new()
	var records: Records = Records.new()
	var list: HighScores = HighScores.new()
	var progress: ChallengeProgress = ChallengeProgress.new()
	var service: SaveService = SaveService.new(_dir)
	service.set_stop_count(30)
	service.load_profile(settings, records, list, progress)
	return [settings, records, list, progress]


func test_sec07_a_run_ending_with_a_1970_clock_keeps_the_list_and_the_newest_profile() -> void:
	# The run first (it writes a profile of its own), then the older profile.
	# A run with a highest tile above Best Tile, as a hand edit would leave it.
	U.save_game(_dir, U.run(U.board_d1024(), 6000, PackedInt64Array(), 0, 40, 0, 4000), 6000, 40)
	var rows: HighScores = HighScores.new()
	for score: int in [4000, 3000]:
		var row: HighScoreRow = HighScoreRow.new()
		row.score = BigNum.from_int(score)
		row.tile = 8
		row.date = "2026-11-30"
		rows.rows.append(row)
	var records: Records = Records.new()
	records.best_score = BigNum.from_int(4000)
	records.best_tile = 9
	var settings: Settings = Settings.new()
	settings.set_skin_id(&"slate")
	var seed_service: SaveService = SaveService.new(_dir)
	seed_service.set_stop_count(30)
	assert_true(seed_service.save_profile(settings, records, rows, ChallengeProgress.new()), "an older profile")
	_app = V.start_app(_dir, _quits, V.playable_defs(), "1970-01-01")
	_app.settings.set_skin_id(&"nova")
	_app.challenges.set_beaten(PackedInt32Array([1, 2]))
	U.play(_app)
	U.shown(_app)
	assert_true(_app.session.is_offer_open() or _app.top_panel() is EndPanel, "the run ends")
	if _app.session.is_offer_open():
		_app.session.end_run()
	U.settle(_app)
	_app.save.flush()
	var loaded: Array = _launch_state()
	var now: Records = loaded[1]
	var list: HighScores = loaded[2]
	assert_eq((loaded[0] as Settings).skin_id, &"nova", "the newest skin")
	assert_eq(now.best_score.to_int(), 6000, "the newest Best Score, no roll back")
	assert_eq((loaded[3] as ChallengeProgress).beaten(), PackedInt32Array([1, 2]), "the beaten stops")
	assert_eq(list.rows.size(), 3, "the list has all three rows")
	assert_eq(list.rows[0].score.to_int(), 6000, "the new run is first")
	assert_eq(list.rows[0].date, "2000-01-01", "with the nearest real date")
	assert_true(list.rows[0].tile <= now.best_tile, "and a tile the records allow")

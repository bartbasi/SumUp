extends "res://tests/base_test.gd"
## The challenge map screen (GDD 22.4 and D-55; AT-207 to AT-210, TH30,
## MP1 to MP8, NV7). The map takes its definitions through
## MapScreen.use_definitions (App.defs_source in the App): copies of CHX
## numbered 1 to 30 (v2_fixtures.gd). The real catalog is empty until the 30
## stops land, so the empty map is tested too.

const U := preload("res://tests/ui/ui_fixtures.gd")
const V := preload("res://tests/ui/v2_fixtures.gd")
const UiCopy := preload("res://src/design/shared/ui_copy.gd")

const PHONE: Vector2i = Vector2i(1080, 2400)
const WIDE: Vector2i = Vector2i(1998, 2400)

var _hosts: Array[Control] = []
var _config: GameConfig = GameConfig.new()


func before_each() -> void:
	_hosts = []
	Motion.bind_tweens = false


func after_each() -> void:
	for host: Control in _hosts:
		U.free_stage(host)
	Motion.bind_tweens = true


func _progress(stops: Array) -> ChallengeProgress:
	var progress: ChallengeProgress = ChallengeProgress.new()
	var list: PackedInt32Array = PackedInt32Array()
	for stop: Variant in stops:
		list.append(int(stop))
	progress.set_beaten(list)
	return progress


func _map(skin_id: StringName, progress: ChallengeProgress, count: int = 30, size_px: Vector2i = PHONE) -> MapScreen:
	var host: Control = U.stage(size_px, skin_id)
	_hosts.append(host)
	var map: MapScreen = (load("res://scenes/ui/map_screen.tscn") as PackedScene).instantiate() as MapScreen
	map.use_definitions(V.defs(count))
	host.add_child(map)
	map.setup(SkinCatalog.get_skin(skin_id), progress, _config)
	var safe: Rect2 = U.safe_rect(size_px)
	U.fit(map, Vector2(size_px))
	map.layout_in(Rect2(Vector2.ZERO, Vector2(size_px)), safe, SafeArea.column_in(safe, SkinCatalog.get_skin(skin_id)))
	return map


func _range(first: int, last: int) -> Array:
	var list: Array = []
	for stop: int in range(first, last + 1):
		list.append(stop)
	return list


# AT-207: the states, through what a tap does.

func _kinds(map: MapScreen, progress: ChallengeProgress) -> Dictionary[String, PackedInt32Array]:
	var kinds: Dictionary[String, PackedInt32Array] = {"beaten": PackedInt32Array(), "next": PackedInt32Array(), "open": PackedInt32Array(), "locked": PackedInt32Array()}
	for stop: int in range(1, 31):
		match progress.state_of(stop, 30, _config):
			ChallengeProgress.StopState.BEATEN:
				kinds["beaten"].append(stop)
			ChallengeProgress.StopState.NEXT:
				kinds["next"].append(stop)
			ChallengeProgress.StopState.OPEN:
				kinds["open"].append(stop)
			_:
				kinds["locked"].append(stop)
	return kinds


func test_at_207_a_tap_follows_the_state_for_mp1_to_mp8() -> void:
	var cases: Array[Dictionary] = [
		{"beaten": [], "next": 1, "open": [2, 3, 4], "locked": [5, 30]},
		{"beaten": [1, 2, 3], "next": 4, "open": [5, 6, 7], "locked": [8, 30]},
		{"beaten": [1, 2, 3, 5], "next": 4, "open": [6, 7, 8], "locked": [9, 30]},
		{"beaten": [2, 3], "next": 1, "open": [4, 5, 6], "locked": [7, 30]},
		{"beaten": _range(1, 29), "next": 30, "open": [], "locked": []},
		{"beaten": _range(1, 30), "next": 0, "open": [], "locked": []},
	]
	for entry: Dictionary in cases:
		var progress: ChallengeProgress = _progress(entry["beaten"])
		var map: MapScreen = _map(&"gumdrop", progress)
		var label: String = str(entry["beaten"])
		assert_eq(progress.next_stop(30), int(entry["next"]), "%s: the Next stop" % label)
		for stop: int in entry["open"]:
			map.tap_stop(stop)
			assert_eq(map.card_stop(), stop, "%s: stop %d opens a card" % [label, stop])
		for stop: int in entry["locked"]:
			map.tap_stop(stop)
			assert_eq(map.card_stop(), 0, "%s: locked stop %d opens none" % [label, stop])
			assert_eq(map.message_text(), UiCopy.locked_message(SkinCatalog.get_skin(&"gumdrop")), "%s: and shows the message" % label)
		for stop: int in entry["beaten"]:
			map.tap_stop(stop)
			assert_eq(map.card_stop(), stop, "%s: beaten stop %d opens a card" % [label, stop])


func test_at_207_a_locked_stop_cannot_be_started() -> void:
	var dir: String = U.make_temp_dir()
	var quits: Array[int] = []
	var app: App = V.start_app(dir, quits, V.defs())
	app.splash_screen().challenges_chosen.emit()
	app.map_screen().play_chosen.emit(9)
	assert_null(app.challenge_screen(), "a locked stop is refused")
	assert_eq(app.challenge_stop(), 0, "nothing started")
	app.map_screen().play_chosen.emit(4)
	assert_not_null(app.challenge_screen(), "stop 4 is open for a new player, so it starts")
	assert_eq(app.challenge_stop(), 4, "stop 4 is the one playing")
	U.stop_app(app)
	U.remove_temp_dir(dir)


# AT-208: the card and the message.

func test_at_208_the_card_the_message_and_closing() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		var map: MapScreen = _map(skin_id, _progress([1, 2, 3]))
		var plays: Array[int] = []
		map.play_chosen.connect(func(stop: int) -> void: plays.append(stop))
		for stop: int in [2, 4, 6]:
			map.tap_stop(stop)
			var def: ChallengeDef = map.definition_of(stop)
			var lines: PackedStringArray = map.card_lines()
			assert_true(lines.has(UiCopy.stop_card_title(skin, &"label", stop)), "%s %d: Challenge N" % [skin_id, stop])
			assert_true(lines.has(UiCopy.stop_card_moves(skin, &"label", def.moves)), "%s %d: the moves" % [skin_id, stop])
			assert_true(lines.has(UiCopy.reach(skin, def.target)), "%s %d: Reach, in the score format" % [skin_id, stop])
			assert_eq(lines.has(skin.cased(&"label", "Beaten")), stop == 2, "%s %d: Beaten only on stop 2" % [skin_id, stop])
			assert_not_null(map.card_play_button(), "%s %d: a Play button" % [skin_id, stop])
		assert_true(map.close_card(), "%s: back closes the card" % skin_id)
		assert_false(map.close_card(), "%s: and says so only once" % skin_id)
		assert_true(plays.is_empty(), "%s: closing starts nothing" % skin_id)
		map.tap_stop(6)
		var outside: InputEventMouseButton = InputEventMouseButton.new()
		outside.button_index = MOUSE_BUTTON_LEFT
		outside.pressed = true
		(map.find_child("Catcher", true, false) as Control).gui_input.emit(outside)
		assert_eq(map.card_stop(), 0, "%s: tapping outside closes it" % skin_id)
		assert_true(plays.is_empty(), "%s: and starts nothing" % skin_id)
		map.tap_stop(6)
		map.card_play_button().pressed.emit()
		assert_eq(plays, [6] as Array[int], "%s: Play starts the stop" % skin_id)
		assert_eq(map.card_stop(), 0, "%s: the card closes" % skin_id)
		map.tap_stop(9)
		assert_eq(map.card_stop(), 0, "%s: locked: no card" % skin_id)
		assert_eq(map.message_text(), UiCopy.locked_message(skin), "%s: the message" % skin_id)
		map.end_message()
		assert_eq(map.message_text(), "", "%s: it goes away" % skin_id)


func test_at_208_the_card_moves_use_the_stop_move_limit() -> void:
	var map: MapScreen = _map(&"slate", _progress([]))
	map.tap_stop(1)
	assert_true(map.card_lines().has("3 MOVES"), "Slate: 3 MOVES")
	map.tap_stop(3)
	assert_true(map.card_lines().has("5 MOVES"), "stop 3 has 5 moves")


func test_a_skin_switch_keeps_the_open_card() -> void:
	var map: MapScreen = _map(&"gumdrop", _progress([1]))
	map.tap_stop(2)
	map.apply_skin(SkinCatalog.get_skin(&"nova"))
	assert_eq(map.card_stop(), 2, "the card stays open")
	assert_true(map.card_lines().has("challenge 2"), "in the new skin's case")
	assert_not_null(map.map_view(), "a new map view")


# AT-209: progress.

func test_at_209_progress_text() -> void:
	var progress: ChallengeProgress = _progress([])
	var map: MapScreen = _map(&"gumdrop", progress)
	assert_eq(map.progress_text(), "0 of 30", "0 of 30")
	progress.mark_beaten(1)
	map.refresh()
	assert_eq(map.progress_text(), "1 of 30", "1 of 30")
	progress.mark_beaten(2)
	progress.mark_beaten(3)
	map.refresh()
	assert_eq(map.progress_text(), "3 of 30", "3 of 30")
	var all: MapScreen = _map(&"slate", _progress(_range(1, 30)))
	assert_eq(all.progress_text(), "All 30 beaten", "all beaten")
	assert_true((all.find_child("Progress", true, false) as Label).text.contains("30 OF 30"), "the count line reads 30 of 30")
	assert_true((all.find_child("AllBeaten", true, false) as Label).visible, "and All 30 beaten shows")
	for stop: int in range(1, 31):
		all.tap_stop(stop)
		assert_eq(all.card_stop(), stop, "stop %d opens a card when all are beaten" % stop)
	var partial: MapScreen = _map(&"nova", _progress([1]))
	assert_false((partial.find_child("AllBeaten", true, false) as Label).visible, "no All beaten note yet")


func test_at_209_the_next_stop_is_in_view_when_it_opens() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		for beaten: Array in [[], _range(1, 9), _range(1, 29), _range(1, 30)]:
			var map: MapScreen = _map(skin_id, _progress(beaten))
			map.scroll().size = Vector2(1080.0, 1500.0)
			var offset: int = map.next_scroll_offset()
			var progress: ChallengeProgress = _progress(beaten)
			var stop: int = progress.next_stop(30)
			if stop == 0:
				stop = 30
			var center: float = map.map_view().stop_center(stop).y
			assert_true(center >= float(offset) and center <= float(offset) + 1500.0, "%s %d beaten: stop %d (y %d) is inside the view at %d" % [skin_id, beaten.size(), stop, roundi(center), offset])
			assert_true(map.map_view().custom_minimum_size.y > 0.0, "%s: the path has its height" % skin_id)


# The empty map (the catalog has no stops yet).

func test_an_empty_catalog_shows_the_map_with_no_stops() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var map: MapScreen = _map(skin_id, _progress([]), 0)
		assert_eq(map.progress_text(), "0 of 0", "%s: 0 of 0" % skin_id)
		map.tap_stop(1)
		map.tap_stop(0)
		map.tap_stop(-4)
		assert_eq(map.card_stop(), 0, "%s: no card" % skin_id)
		assert_eq(map.message_text(), "", "%s: no message" % skin_id)
		assert_eq(map.next_scroll_offset(), 0, "%s: nothing to scroll to" % skin_id)
		map.scroll_to_next()
		map.refresh()
		map.apply_skin(SkinCatalog.get_skin(skin_id))
		assert_false((map.find_child("AllBeaten", true, false) as Label).visible, "%s: not All 0 beaten" % skin_id)


func test_the_app_reads_the_shipped_catalog_when_no_seam_is_set() -> void:
	var dir: String = U.make_temp_dir()
	var app: App = U.start_app(dir, [] as Array[int])
	app.splash_screen().challenges_chosen.emit()
	var count: int = ChallengeCatalog.count()
	assert_eq(app.map_screen().progress_text(), "0 of %d" % count, "the shipped count, 0 of 0 until the stops land")
	assert_eq(app.map_screen().definitions().size(), count, "the shipped definitions")
	U.stop_app(app)
	U.remove_temp_dir(dir)


# Layout.

func test_the_map_lays_out_inside_the_content_column() -> void:
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		for size_px: Vector2i in [PHONE, WIDE]:
			var map: MapScreen = _map(skin_id, _progress([]), 30, size_px)
			var safe: Rect2 = U.safe_rect(size_px)
			var column: Rect2 = SafeArea.column_in(safe, skin)
			var page: Control = map.find_child("Page", true, false) as Control
			assert_near(page.position.x, column.position.x, 0.01, "%s %s: the page starts at the column" % [skin_id, size_px])
			assert_near(page.size.x, column.size.x, 0.01, "%s %s: and is as wide" % [skin_id, size_px])
			assert_near(page.position.y, column.position.y, 0.01, "%s %s: below the safe area's top" % [skin_id, size_px])
			if size_px.x > 1500:
				assert_true(column.size.x < float(size_px.x), "%s: the column is narrower than a wide screen" % skin_id)
			var card: Control = map.card_panel()
			map.tap_stop(1)
			assert_near(card.offset_left, column.position.x + skin.num(&"board_margin"), 0.01, "%s %s: the card inside the column" % [skin_id, size_px])
			assert_true(map.close_button().custom_minimum_size.y >= skin.num(&"touch_min") - 0.5, "%s: the Home button is touch_min" % skin_id)


func test_no_coffee_button_on_the_map() -> void:
	var map: MapScreen = _map(&"gumdrop", _progress([]))
	for node: Node in map.find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		assert_false(script != null and script.resource_path.ends_with("coffee_button.gd"), "no coffee button")

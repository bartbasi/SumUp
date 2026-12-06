class_name App extends Control
## The root of the game (docs/ARCHITECTURE.md section 11), scenes/ui/app.tscn.
## Creates GameConfig, Records, Settings, SaveService, AudioService and
## GameSession once and passes them down. Loads the profile and the saved
## run, routes between screens, applies the skin's theme, saves on
## save_requested and on lifecycle events, and handles the back button.
##
## Flow:
## - Start (flow 1, D-47): the profile loads first, before any listener is
##   connected. Then the saved run is loaded and checked (a broken one is
##   deleted) and folded into the records, and the splash shows, at every
##   launch. The valid run is held, untouched, until Play. A return from the
##   background is not a launch: nothing here runs again.
## - Play (flow 2): resumes the held run, or starts a new one when there is
##   none. Home on the end of run panel shows the splash again, with no run.
## - Saving: on save_requested, the run (only while one is in progress) and
##   the profile are queued, so SaveService writes them off the move's frame.
##   On app pause, focus loss and close, after the drag and targeting are
##   cancelled (GDD 13.1), they are written at once, after anything queued.
## - Run end: the saved run is deleted, the profile saved, EndPanel shown.
## - The show gate (QA6-06): the board shows a move only once SaveService is
##   idle, so the player never sees a move that is not on disk.
## - Info opens over the splash or Pause; About over the splash or Settings,
##   and a license text inside About (flow 11 and 12).
## - Back: cancel targeting; else close the top panel (an open license text
##   inside About first; closing Pause resumes); else on the play screen open
##   Pause; else (the splash, the end of run panel) quit after saving, which
##   leaves a held run saved as it was. On desktop, Escape does the same.
## - Version 2 (docs/ARCHITECTURE.md 18.7, flow 13 to 21): the splash has five
##   buttons. Challenges shows MapScreen in place of the splash (the splash
##   stays, hidden, with the held run). A challenge plays on ChallengeScreen
##   with one ChallengeSession; a win marks the stop beaten and queues the
##   profile before the win panel shows. A challenge never reads or writes
##   the saved run, a held run included. Home in Pause saves the run, takes it
##   out of the session and shows the splash holding it. A run enters the high
##   score list on run_ended and on New game confirmed (the saved run is
##   deleted first, then the list is written).
## - Skin switch: a new theme, apply_skin on every live screen and panel, and
##   a cross-fade from a still of the old look over the new skin's
##   skin_switch motion.

const GAME_SCENE: PackedScene = preload("res://scenes/ui/game_screen.tscn")
const SPLASH_SCENE: PackedScene = preload("res://scenes/ui/splash_screen.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/pause_panel.tscn")
const SETTINGS_SCENE: PackedScene = preload("res://scenes/ui/settings_panel.tscn")
const CONFIRM_SCENE: PackedScene = preload("res://scenes/ui/confirm_dialog.tscn")
const END_SCENE: PackedScene = preload("res://scenes/ui/end_panel.tscn")
const INFO_SCENE: PackedScene = preload("res://scenes/ui/info_panel.tscn")
const ABOUT_SCENE: PackedScene = preload("res://scenes/ui/about_panel.tscn")
const HIGH_SCORES_SCENE: PackedScene = preload("res://scenes/ui/high_scores_panel.tscn")
const MAP_SCENE: PackedScene = preload("res://scenes/ui/map_screen.tscn")
const CHALLENGE_SCENE: PackedScene = preload("res://scenes/ui/challenge_screen.tscn")
const CHALLENGE_END_SCENE: PackedScene = preload("res://scenes/ui/challenge_end_panel.tscn")
const Copy: GDScript = preload("res://src/ui/screen_copy.gd")

## Test seam: the save folder. Tests set a temp folder inside user:// before
## the App enters the tree. The game never changes it.
var save_folder: String = "user://"
## Test seam: when valid, called instead of quitting, so a test can see the
## quit without ending the test run. The game never sets it.
var quit_handler: Callable = Callable()
## Test seam (TH27): returns the local date as "YYYY-MM-DD". The game never changes it.
var today: Callable = func() -> String: return Time.get_date_string_from_system()
## Test seam: when valid, returns the Array[ChallengeDef] the map and the
## challenges use, stop 1 first, in place of ChallengeCatalog. The game never sets it.
var defs_source: Callable = Callable()

var config: GameConfig = null
var records: Records = null
## Version 2 (D-51, D-55): the high score list and the beaten challenges. Loaded with the profile and saved with it.
var high_scores: HighScores = null
var challenges: ChallengeProgress = null
var settings: Settings = null
var save: SaveService = null
var audio: AudioService = null
var session: GameSession = null
var challenge_session: ChallengeSession = null
var skin: SkinData = null

var _screen_layer: Control = null
var _panel_layer: Control = null
var _game: GameScreen = null
var _splash: SplashScreen = null
var _map: MapScreen = null
var _challenge: ChallengeScreen = null
## The stop being played, 0 outside a challenge.
var _challenge_stop: int = 0
## The valid saved run loaded at launch, held until Play (flow 1 and 2).
var _held_run: RunState = null
## Open panels, the top one last.
var _panels: Array[Control] = []
var _still: TextureRect = null
## True while saves of the run, or of the profile, keep failing, so each
## failure is logged once, not on every move (SEC-04: a file that cannot be
## opened blocks saves for the whole session).
var _run_save_failing: bool = false
var _profile_save_failing: bool = false


func _ready() -> void:
	start()


## Builds everything and shows the first screen. _ready calls it. Headless
## tests run before the scene tree starts, so they call it themselves. Safe
## to call twice: the second call does nothing.
func start() -> void:
	if session != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	config = GameConfig.new()
	records = Records.new()
	high_scores = HighScores.new()
	challenges = ChallengeProgress.new()
	settings = Settings.new()
	save = SaveService.new(save_folder)
	if defs_source.is_valid():
		# The test seam: the beaten list is checked against these stops.
		save.set_stop_count(_defs().size())
	save.load_profile(settings, records, high_scores, challenges)
	skin = SkinCatalog.get_skin(settings.skin_id)
	if skin.id != settings.skin_id:
		settings.set_skin_id(skin.id)
	audio = AudioService.new()
	audio.name = "Audio"
	add_child(audio)
	audio.set_enabled(settings.sound_on)
	session = GameSession.new(config, null, records)
	challenge_session = ChallengeSession.new(config)
	theme = UiKit.build_theme(skin)
	_screen_layer = _layer("Screens")
	_panel_layer = _layer("Panels")

	settings.sound_changed.connect(_on_sound_changed)
	settings.skin_changed.connect(_on_skin_changed)
	session.save_requested.connect(_on_save_requested)
	session.run_ended.connect(_on_run_ended)
	challenge_session.save_requested.connect(_on_challenge_save_requested)
	challenge_session.challenge_ended.connect(_on_challenge_ended)
	if is_inside_tree():
		get_tree().quit_on_go_back = false

	# Flow 1: load and check the saved run (a broken one is deleted), fold it
	# into the records so the splash shows them up to date (GDD 15.1), and
	# hold it until Play. The splash shows at every launch.
	_held_run = save.load_run(config)
	if _held_run != null and records.update_from(_held_run):
		_queue_profile()
	_show_splash()


# Reads for tests.

func game_screen() -> GameScreen:
	return _game


func splash_screen() -> SplashScreen:
	return _splash


func map_screen() -> MapScreen:
	return _map


func challenge_screen() -> ChallengeScreen:
	return _challenge


## The run the splash holds for Play, or null. For tests.
func held_run() -> RunState:
	return _held_run


## The stop being played, 0 outside a challenge.
func challenge_stop() -> int:
	return _challenge_stop


## True while the splash holds a saved run for Play.
func has_held_run() -> bool:
	return _held_run != null


## The open panels, the top one last.
func open_panels() -> Array[Control]:
	return _panels.duplicate()


func top_panel() -> Control:
	return _panels.back() if not _panels.is_empty() else null


# Screens.

func _show_game() -> void:
	_free_map()
	_free_challenge()
	if _splash != null:
		_screen_layer.remove_child(_splash)
		_splash.queue_free()
		_splash = null
	if _game != null:
		return
	_game = GAME_SCENE.instantiate() as GameScreen
	_game.name = "Game"
	_screen_layer.add_child(_game)
	_game.setup(session, settings, audio, skin)
	_game.board().set_show_gate(save.is_idle)
	_game.pause_requested.connect(open_pause)
	_sync_cover()


## Shows the splash anew, with its entrance (launch and Home).
func _show_splash() -> void:
	_free_map()
	_free_challenge()
	if _game != null:
		_screen_layer.remove_child(_game)
		_game.queue_free()
		_game = null
	if _splash == null:
		_splash = SPLASH_SCENE.instantiate() as SplashScreen
		_splash.name = "Splash"
		_screen_layer.add_child(_splash)
		_splash.play_chosen.connect(_on_play)
		_splash.info_chosen.connect(open_info)
		_splash.about_chosen.connect(open_about)
		_splash.settings_chosen.connect(open_settings)
		_splash.challenges_chosen.connect(_show_map)
		_splash.high_scores_chosen.connect(open_high_scores)
	_splash.visible = true
	_splash.setup(skin, records)
	_splash.play_entrance()


## Flow 2: Play resumes the held run exactly, or starts a new one. Ignored
## while a panel covers the splash.
func _on_play() -> void:
	if _splash == null or not _panels.is_empty():
		return
	var held: RunState = _held_run
	_held_run = null
	if held == null:
		_start_new_game()
		return
	_show_game()
	session.resume(held)


func _start_new_game() -> void:
	_held_run = null
	_close_all_panels()
	_show_game()
	session.start_new_run()


func _free_map() -> void:
	if _map != null:
		_screen_layer.remove_child(_map)
		_map.queue_free()
		_map = null


func _free_challenge() -> void:
	if _challenge != null:
		_screen_layer.remove_child(_challenge)
		_challenge.queue_free()
		_challenge = null
	_challenge_stop = 0


# Challenges (flow 16 and 17).

## The challenges, stop 1 first: the test seam, or the shipped catalog.
func _defs() -> Array[ChallengeDef]:
	if defs_source.is_valid():
		var made: Variant = defs_source.call()
		var out: Array[ChallengeDef] = []
		if made is Array:
			for item: Variant in made:
				if item is ChallengeDef:
					out.append(item)
		return out
	return MapScreen.catalog_definitions()


func _def_of(stop: int) -> ChallengeDef:
	for def: ChallengeDef in _defs():
		if def.stop == stop:
			return def
	return null


## Flow 16: the map in place of the splash. The splash stays, hidden, holding
## the saved run; its files are not touched.
func _show_map() -> void:
	if _splash == null and _map == null and _challenge == null:
		return
	if _map != null or not _panels.is_empty():
		return
	_free_challenge()
	if _splash != null:
		_splash.visible = false
	_map = MAP_SCENE.instantiate() as MapScreen
	_map.name = "Map"
	_map.use_definitions(_defs())
	_screen_layer.add_child(_map)
	_map.setup(skin, challenges, config)
	_map.play_chosen.connect(_start_challenge)
	_map.closed.connect(_close_map)
	_map.play_in()


## Back from the map: the splash again, at rest.
func _close_map() -> void:
	_free_map()
	if _splash != null:
		_splash.visible = true
	else:
		_show_splash()


## Flow 17: Play on a stop's card. A locked or unknown stop is refused.
func _start_challenge(stop: int) -> void:
	var def: ChallengeDef = _def_of(stop)
	if def == null or challenges.state_of(stop, _defs().size(), config) == ChallengeProgress.StopState.LOCKED:
		return
	_free_map()
	_close_all_panels()
	if _challenge == null:
		_challenge = CHALLENGE_SCENE.instantiate() as ChallengeScreen
		_challenge.name = "Challenge"
		_screen_layer.add_child(_challenge)
		_challenge.setup(challenge_session, settings, audio, skin)
		_challenge.board().set_show_gate(save.is_idle)
		_challenge.pause_requested.connect(open_pause)
	_challenge.set_stop_count(_defs().size())
	_challenge_stop = stop
	challenge_session.start_challenge(def)


## A win (the only challenge move that asks to save): the stop is beaten and
## the profile is queued. The board holds the move until it is on disk, so the
## win panel only ever shows after the beaten list was written (D-57).
func _on_challenge_save_requested() -> void:
	var def: ChallengeDef = challenge_session.definition()
	if def == null or def.stop < 1 or def.stop > _defs().size():
		return
	challenges.mark_beaten(def.stop)
	_queue_profile()


func _on_challenge_ended(status: ChallengeState.Status) -> void:
	var def: ChallengeDef = challenge_session.definition()
	if def == null:
		return
	_close_all_panels()
	var panel: ChallengeEndPanel = _open_panel(CHALLENGE_END_SCENE) as ChallengeEndPanel
	panel.setup(skin)
	var has_next: bool = _def_of(def.stop + 1) != null
	var count: int = _defs().size()
	var every: bool = count > 0
	for stop: int in range(1, count + 1):
		if not challenges.is_beaten(stop):
			every = false
			break
	panel.show_result(status, def.stop, challenge_session.state.score, def.target, has_next, count, every)
	panel.next_chosen.connect(_next_challenge)
	panel.retry_chosen.connect(_retry_challenge)
	panel.map_chosen.connect(_leave_to_map)
	panel.play_in()


## Next challenge: the stop after this one, which is open or beaten by the rule
## of D-55. A locked one (a damaged state) goes to the map instead.
func _next_challenge() -> void:
	var next_stop: int = _challenge_stop + 1
	if _def_of(next_stop) == null or challenges.state_of(next_stop, _defs().size(), config) == ChallengeProgress.StopState.LOCKED:
		_leave_to_map()
		return
	_close_all_panels()
	_challenge_stop = next_stop
	challenge_session.start_challenge(_def_of(next_stop))


## Try again, and Restart in Pause: the attempt from its start, no question.
func _retry_challenge() -> void:
	_close_all_panels()
	challenge_session.restart()


## Map: the attempt is dropped with no question and the map shows.
func _leave_to_map() -> void:
	_close_all_panels()
	if _challenge != null:
		_challenge.board().cancel_drag()
	challenge_session.leave()
	_free_challenge()
	_show_map()


## Flow 15: the list over the splash, with the held run as the live row.
func open_high_scores() -> void:
	if _splash == null or not _splash.visible or top_panel() is HighScoresPanel:
		return
	var panel: HighScoresPanel = _open_panel(HIGH_SCORES_SCENE) as HighScoresPanel
	panel.setup(skin, high_scores, _held_run, config)
	panel.closed.connect(_close_panel.bind(panel))
	panel.play_in()


# Panels.

func _open_panel(scene: PackedScene) -> Control:
	var panel: Control = scene.instantiate() as Control
	_panel_layer.add_child(panel)
	_panels.append(panel)
	_sync_cover()
	return panel


func _close_panel(panel: Control) -> void:
	if not _panels.has(panel):
		return
	_panels.erase(panel)
	panel.call(&"close")
	_sync_cover()


## The play screen's coffee button hides while any panel is open over it
## (GDD 15.5, DESIGN_SYSTEM.md 7.15).
func _sync_cover() -> void:
	if _game != null:
		_game.set_covered(not _panels.is_empty())


func _close_all_panels() -> void:
	while not _panels.is_empty():
		_close_panel(_panels.back())


## QA26-02: true from the committing move of a challenge that ended (won or
## lost) until its end panel shows. Pause cannot open then and back does
## nothing, so the player always sees the result. A Pause already open cannot
## be in this state: a commit cannot happen under an open panel.
func _challenge_over() -> bool:
	if _challenge == null or challenge_session == null:
		return false
	var attempt: ChallengeState = challenge_session.attempt()
	return attempt != null and attempt.status != ChallengeState.Status.PLAYING


## Opens Pause over the play screen (flow 9). The drag and targeting are
## cancelled first. Ignored when a panel is already open.
func open_pause() -> void:
	if (_game == null and _challenge == null) or not _panels.is_empty():
		return
	if _challenge_over():
		return
	_interrupt()
	var pause: PausePanel = _open_panel(PAUSE_SCENE) as PausePanel
	pause.setup(skin, PausePanel.Mode.CHALLENGE if _challenge != null else PausePanel.Mode.RUN)
	pause.resume_chosen.connect(_close_panel.bind(pause))
	if _challenge != null:
		pause.restart_chosen.connect(_retry_challenge)
		pause.map_chosen.connect(_leave_to_map)
	else:
		pause.new_game_chosen.connect(_ask_new_game)
		pause.home_chosen.connect(_go_home_from_run)
	pause.settings_chosen.connect(open_settings)
	pause.info_chosen.connect(open_info)
	pause.play_in()


func open_settings() -> void:
	var panel: SettingsPanel = _open_panel(SETTINGS_SCENE) as SettingsPanel
	panel.setup(skin, settings)
	panel.closed.connect(_close_panel.bind(panel))
	panel.about_chosen.connect(open_about)
	panel.play_in()


## Flow 11 (D-44): Info over the splash or Pause. Only its buttons open it.
## Closing it returns to where it was opened; from Pause the run stays
## paused.
func open_info() -> void:
	if top_panel() is InfoPanel:
		return
	var panel: InfoPanel = _open_panel(INFO_SCENE) as InfoPanel
	panel.setup(skin)
	panel.closed.connect(_close_panel.bind(panel))
	panel.play_in()


## Flow 12: About over the splash or Settings. Its license rows open their
## texts inside it.
func open_about() -> void:
	if top_panel() is AboutPanel:
		return
	var panel: AboutPanel = _open_panel(ABOUT_SCENE) as AboutPanel
	panel.setup(skin)
	panel.closed.connect(_close_panel.bind(panel))
	panel.play_in()


## New game from Pause: asks first while a run is in progress (D-34).
func _ask_new_game() -> void:
	if not session.is_run_in_progress():
		_start_new_game()
		return
	var dialog: ConfirmDialog = _open_panel(CONFIRM_SCENE) as ConfirmDialog
	dialog.setup(skin, Copy.CONFIRM_TITLE, Copy.CONFIRM_BODY, Copy.NEW_GAME, Copy.CANCEL)
	dialog.confirmed.connect(_confirm_new_game)
	dialog.cancelled.connect(_close_panel.bind(dialog))
	dialog.play_in()


# Session events.

## A move resolved (D-33). The data is checked and encoded now; the files are
## written off this frame by SaveService's writer, well before the move's
## animation ends (QA4-02).
func _on_save_requested() -> void:
	if session.is_run_in_progress():
		_note_run_save(save.queue_run(session.state))
	_note_profile_save(save.queue_profile(settings, records, high_scores, challenges))


## The run and the profile, written now after anything queued; the run only
## while one is in progress, so an ended run is never written again. For app
## pause, focus loss, close and quit, when the process may end at any moment.
func _save_all() -> void:
	# A challenge never writes a run file, and a held run is left as it is (flow 18).
	if _challenge == null and session.is_run_in_progress():
		_note_run_save(save.save_run(session.state))
	_note_profile_save(save.save_profile(settings, records, high_scores, challenges))


## Logs the first of a row of failed run saves.
func _note_run_save(ok: bool) -> void:
	if not ok and not _run_save_failing:
		push_warning("App: the run could not be saved")
	_run_save_failing = not ok


## Logs the first of a row of failed profile saves.
func _note_profile_save(ok: bool) -> void:
	if not ok and not _profile_save_failing:
		push_warning("App: the profile could not be saved")
	_profile_save_failing = not ok


## Flow 6: delete the saved run, save the profile, show the end of run panel.
## delete_run waits for any queued write, so the ended run cannot come back.
func _on_run_ended(summary: RunSummary) -> void:
	save.delete_run()
	summary.list_place = _submit_to_list(summary.peak_score, summary.run_highest)
	_queue_profile()
	_close_all_panels()
	var panel: EndPanel = _open_panel(END_SCENE) as EndPanel
	panel.setup(skin)
	panel.show_summary(summary)
	panel.new_game_chosen.connect(_start_new_game)
	panel.home_chosen.connect(_go_home)
	panel.play_in()


## Flow 14 (D-51): a run enters the list. The caller deleted the saved run
## first, so a kill between the two never leaves a run that could end twice.
## Returns the place (0 when it did not enter).
func _submit_to_list(peak: BigNum, tile: int) -> int:
	if peak == null:
		return 0
	return high_scores.submit(peak, tile, real_date(str(today.call())), config)


## A date the list accepts (SEC-07): the text when HighScores.is_real_date
## takes it, else the nearest real one. "2000-01-01" for a year before 2000 or
## anything unreadable, "9999-12-31" for a year after 9999. Every row that
## enters the list gets a real date, so the saved profile always loads back.
static func real_date(text: String) -> String:
	if HighScores.is_real_date(text):
		return text
	var head: String = text.get_slice("-", 0)
	if _year_above_max(head):
		return "9999-12-31"
	return "2000-01-01"


## True for a year written in digits only that is above HighScores.MAX_YEAR,
## however many digits it has. Compared as text (digit count after the leading
## zeros, then by value), so a very long string is never turned into an int.
static func _year_above_max(head: String) -> bool:
	if head.is_empty():
		return false
	for position: int in head.length():
		var code: int = head.unicode_at(position)
		if code < 48 or code > 57:
			return false
	var digits: String = head.lstrip("0")
	var limit: String = str(HighScores.MAX_YEAR)
	if digits.length() != limit.length():
		return digits.length() > limit.length()
	return digits > limit


## New game confirmed in Pause (D-34): the discarded run enters the list,
## its file deleted first, the list written next, then the new run starts.
func _confirm_new_game() -> void:
	if session.is_run_in_progress():
		var state: RunState = session.state
		var peak: BigNum = state.peak_score if state.peak_score != null else state.score
		save.delete_run()
		_submit_to_list(peak, state.run_highest)
		_queue_profile()
	_start_new_game()


## Flow 13 (D-56): Home in a run's Pause. The drag and targeting are dropped,
## the run and the profile are saved at once, the run leaves the session and
## is held as at launch, and the splash shows. Nothing enters the list.
func _go_home_from_run() -> void:
	if _game == null or not session.is_run_in_progress():
		return
	_close_all_panels()
	_interrupt()
	_save_all()
	var suspended: RunState = session.suspend()
	if suspended != null:
		_held_run = suspended
	_show_splash()


## Home on the end of run panel: the splash, with no run to hold.
func _go_home() -> void:
	_close_all_panels()
	_held_run = null
	_show_splash()


# Settings events.

func _on_sound_changed(on: bool) -> void:
	audio.set_enabled(on)
	_queue_profile()


func _queue_profile() -> void:
	_note_profile_save(save.queue_profile(settings, records, high_scores, challenges))


func _on_skin_changed(skin_id: StringName) -> void:
	_cover_with_still()
	skin = SkinCatalog.get_skin(skin_id)
	theme = UiKit.build_theme(skin)
	if _game != null:
		_game.apply_skin(skin)
	if _splash != null:
		_splash.apply_skin(skin)
	if _map != null:
		_map.apply_skin(skin)
	if _challenge != null:
		_challenge.apply_skin(skin)
	for panel: Control in _panels:
		panel.call(&"apply_skin", skin)
	_fade_still()
	_queue_profile()


## A still of the current frame on top of everything, so the switch reads as
## one cross-fade (ARCHITECTURE.md section 12). Skipped where nothing renders.
func _cover_with_still() -> void:
	if _still != null:
		_still.queue_free()
		_still = null
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	_still = TextureRect.new()
	_still.name = "SkinSwitchStill"
	_still.texture = ImageTexture.create_from_image(image)
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_still)


func _fade_still() -> void:
	if _still == null:
		return
	var still: TextureRect = _still
	var tween: Tween = Motion.tween_for(still, skin, &"skin_switch")
	tween.tween_property(still, "modulate:a", 0.0, skin.duration(&"skin_switch"))
	tween.tween_callback(still.queue_free)
	_still = null


# Lifecycle and the back button.

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PREDELETE:
			# Nothing queued is lost when the App goes away.
			if save != null:
				save.flush()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			if session != null:
				_interrupt()
				_save_all()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if session != null:
				_on_back()


## QA4-05: on desktop, Escape does what Android's back button does (flow 10),
## so Pause can be reached while the offer hides the HUD. Android sends its
## back button as NOTIFICATION_WM_GO_BACK_REQUEST and never takes this path.
func _unhandled_key_input(event: InputEvent) -> void:
	if session == null or OS.has_feature("android"):
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
	_on_back()


## Drops a drag and targeting with no penalty (GDD 13.1).
func _interrupt() -> void:
	if _game != null:
		_game.board().cancel_drag()
	if _challenge != null:
		_challenge.board().cancel_drag()
	session.cancel_targeting()


## Flow 10: cancel targeting; else close the top panel (ConfirmDialog, an
## open license text inside AboutPanel, AboutPanel, InfoPanel,
## SettingsPanel, PausePanel, where closing Pause resumes); else on the play
## screen (offer included) open Pause; else, on the splash or the end of run
## panel, quit after saving. A held run is not in progress, so its file stays
## exactly as it was.
func _on_back() -> void:
	if session.targeting_booster() != &"":
		session.cancel_targeting()
		return
	var top: Control = top_panel()
	if top is AboutPanel and (top as AboutPanel).close_license():
		return
	if top is ConfirmDialog or top is AboutPanel or top is InfoPanel or top is SettingsPanel or top is PausePanel or top is HighScoresPanel:
		_close_panel(top)
		return
	if top is ChallengeEndPanel:
		_leave_to_map()
		return
	if top == null and _map != null:
		if not _map.close_card():
			_close_map()
		return
	if top == null and _challenge_over():
		return
	if top == null and (_game != null or _challenge != null):
		open_pause()
		return
	_save_all()
	if quit_handler.is_valid():
		quit_handler.call()
	elif is_inside_tree():
		get_tree().quit()


func _layer(layer_name: String) -> Control:
	var layer: Control = Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	return layer

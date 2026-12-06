extends SceneTree
## Round 2 review captures of the version 2 screens, driven through the real
## App (scenes/ui/app.tscn) in a SubViewport of a phone's size. Needs a window,
## so run it without --headless, from the repo root:
##   godot --path . --script res://tools/v2_screens_capture.gd -- --out <folder> [--shapes a,b] [--pages a,b] [--skins a,b] [--sheets]
## Options:
##   --out <folder>   where the PNGs go (absolute, required). Never inside the repo's
##                    scenes or src; docs/design/v2 is fine (docs/ has a .gdignore).
##   --shapes <list>  from p1920, short, mid, tall, fold (default: all five)
##   --pages <list>   page names (see PAGES; default: all)
##   --skins <list>   gumdrop, slate, nova (default: all)
##   --real           use the shipped challenge catalog (round 3) instead of the made up stops
##   --prefix <text>  file name start (default review2_)
##   --sheet-out <f>  where the sheets go (default: --out)
##   --no-single      write only the sheets, not the single PNGs
##   --sheets         also write one sheet per page and shape with the skins side by
##                    side (Gumdrop, Slate, Nova), as review2_sheet_<page>_<shape>.png
## It never touches the game's own save: every page gets a throwaway save folder
## inside user:// (review2_<pid>_<n>), removed afterwards, and the App's date and
## the challenge list come from its test seams (App.today, App.defs_source).
## Besides the PNGs it prints lines starting with "A|" (an audit finding: a label
## that is cut off, a text outside the screen or the safe area, a touch target
## under touch_min, two texts on top of each other) and "M|" (a measurement).

const APP_SCENE: PackedScene = preload("res://scenes/ui/app.tscn")

## Phone shapes, in the game's own canvas units (DESIGN_SYSTEM.md 2.2: 1080 by 2400
## base, expanded sideways on wider phones). The insets are top and bottom.
##   p1920  a 1080 by 1920 canvas with the button bar (the strict height test)
##   short  16:9, 360 by 640 dp: 1350 by 2400, status 24 dp, button bar 48 dp
##   mid    18:9, 360 by 720 dp: 1200 by 2400, status 24 dp, gesture bar 22 dp
##   tall   20:9, 1080 by 2400, status 40 dp, gesture bar 22 dp
##   fold   Fold5 inner screen: 1999 by 2400, status 85 px, gesture hint 58 px (as 7.15)
const SHAPES: Dictionary = {
	"p1920": [Vector2i(1080, 1920), Vector2(72.0, 144.0)],
	"short": [Vector2i(1350, 2400), Vector2(90.0, 180.0)],
	"mid": [Vector2i(1200, 2400), Vector2(80.0, 73.0)],
	"tall": [Vector2i(1080, 2400), Vector2(120.0, 66.0)],
	"fold": [Vector2i(1999, 2400), Vector2(94.0, 64.0)],
}
const PAGES: PackedStringArray = [
	"splash", "pause_run", "pause_challenge",
	"hs_empty", "hs_one", "hs_ten", "hs_long",
	"end_both", "end_long",
	"map_start", "map_mid", "map_locked", "map_all",
	"ch_start5", "ch_start6", "ch_long", "ch_drag", "ch_reward", "ch_after", "ch_restart", "ch_progress", "ch_pop", "ch_level5",
	"win_mid", "win_rest", "win_last", "loss_moves", "loss_nomoves",
	"info_a", "info_b", "info_c",
	"r3_map0", "r3_map12", "r3_map30", "r3_card1", "r3_card21", "r3_card30", "r3_locked",
	"r3_ch30", "r3_ch1", "r3_win30", "r3_loss30", "r3_winlast", "r3_winopen", "r3_hsten", "r3_splash",
]
## The shapes that are about height rather than width run only the pages whose layout
## depends on it, unless --pages names others.
const SHORT_PAGES: PackedStringArray = ["splash", "pause_run", "pause_challenge", "ch_start5", "ch_start6", "map_start", "end_both", "win_rest"]
const SHORT_SHAPES: PackedStringArray = ["short", "mid"]
const SKIN_ORDER: PackedStringArray = ["gumdrop", "slate", "nova"]

## The Phase 1 mid game board (scenes/ui/review/ui_review.gd), as tile values.
const MID_GAME: Array[int] = [
	2, 16, 4, 2, 8,
	4, 1024, 64, 8, 2,
	16, 128, 2, 32, 4,
	2, 4, 512, 16, 64,
	32, 8, 8, 2, 16,
	4, 2048, 16, 4, 2,
	8, 2, 32, 256, 8,
	64, 4, 2, 8, 4,
]

var _out: String = ""
var _vp: SubViewport = null
var _app: App = null
var _folder: String = ""
var _skin: SkinData = null
var _shape: String = ""
var _canvas: Vector2i = Vector2i(1080, 2400)
var _insets: Vector2 = Vector2.ZERO
var _safe: Rect2 = Rect2()
var _defs: Array[ChallengeDef] = []
var _made: int = 0
var _images: Dictionary = {}
var _written: int = 0
var _findings: int = 0
var _page: String = ""
var _real: bool = false
var _prefix: String = "review2_"
var _sheet_out: String = ""
var _singles: bool = true


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await process_frame


func _run() -> void:
	var options: Dictionary = _options(OS.get_cmdline_user_args())
	_out = String(options.get("out", ""))
	if _out.is_empty():
		print("v2_screens_capture: --out <folder> is required")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_real = options.has("real")
	_prefix = String(options.get("prefix", "review2_"))
	_sheet_out = String(options.get("sheet-out", _out))
	_singles = not options.has("no-single")
	DirAccess.make_dir_recursive_absolute(_sheet_out)
	var shapes: PackedStringArray = _list(options, "shapes", PackedStringArray(SHAPES.keys()))
	var pages: PackedStringArray = _list(options, "pages", PAGES)
	var skins: PackedStringArray = _list(options, "skins", SKIN_ORDER)
	_defs = _make_defs()
	_vp = SubViewport.new()
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_2d = Viewport.MSAA_DISABLED
	_vp.disable_3d = true
	root.add_child(_vp)
	await _frames(3)
	for shape: String in shapes:
		var spec: Array = SHAPES[shape]
		_shape = shape
		_canvas = spec[0]
		_insets = spec[1]
		_safe = Rect2(0.0, _insets.x, float(_canvas.x), float(_canvas.y) - _insets.x - _insets.y)
		var shape_pages: PackedStringArray = pages
		if not options.has("pages") and SHORT_SHAPES.has(shape):
			shape_pages = SHORT_PAGES
		for page: String in shape_pages:
			_page = page
			_images[page] = {}
			for skin_id: String in skins:
				await Callable(self, "_p_" + page).call(StringName(skin_id))
				await _end()
			if options.has("sheets"):
				_sheet(page, skins)
	SafeArea.simulated_insets = Vector2(-1.0, -1.0)
	print("v2_screens_capture: %d PNGs written, %d audit findings." % [_written, _findings])
	quit(0)


func _options(args: PackedStringArray) -> Dictionary:
	var found: Dictionary = {}
	var i: int = 0
	while i < args.size():
		var key: String = args[i].trim_prefix("--")
		if key == "sheets" or key == "real" or key == "no-single":
			found[key] = true
			i += 1
		else:
			found[key] = args[i + 1] if i + 1 < args.size() else ""
			i += 2
	return found


func _list(options: Dictionary, key: String, all: PackedStringArray) -> PackedStringArray:
	if not options.has(key):
		return all
	return String(options[key]).split(",", false)


# Defs: 30 stops of 5 columns and 5 or 6 rows (tiles 2 to 2K), made for the review.

func _make_defs() -> Array[ChallengeDef]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261206
	var list: Array[ChallengeDef] = []
	var moves: Array[int] = [3, 5, 10]
	for stop: int in range(1, 31):
		var target: int = 400 + stop * stop * 900
		list.append(_def(stop, 5 if stop % 2 == 1 else 6, moves[(stop - 1) % 3], target, rng, 0))
	list[6] = _def(7, 5, 10, 180000, rng, 0)
	list[7] = _def(8, 6, 10, 250000, rng, 0)
	list[8] = _def(9, 5, 5, 12345678, rng, 0)
	list[9] = _def(10, 6, 10, 150000, rng, 15)
	list[10] = _def(11, 5, 10, 150000, rng, 20)
	list[29] = _def(30, 6, 10, 1234567, rng, 0)
	return list


func _def(stop: int, rows: int, moves: int, target: int, rng: RandomNumberGenerator, snake: int) -> ChallengeDef:
	var def: ChallengeDef = ChallengeDef.new()
	def.stop = stop
	def.tier = (stop - 1) / 10 + 1
	def.moves = moves
	def.target = BigNum.from_int(target)
	def.columns = 5
	def.rows = rows
	for column: int in 5:
		var queue: PackedInt64Array = PackedInt64Array()
		for k: int in 8:
			queue.append(rng.randi_range(1, 4))
		def.queues.append(queue)
	for attempt: int in 60:
		def.cells = PackedInt64Array()
		for i: int in 5 * rows:
			def.cells.append(rng.randi_range(1, 11))
		if snake > 0:
			var cells: Array[Vector2i] = _snake(rows, snake)
			for k: int in cells.size():
				def.cells[cells[k].y * 5 + cells[k].x] = k / 5 + 1 if snake == 20 else [1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4][k]
		if def.is_valid():
			break
	return def


## The first count cells of a snake over the board from the bottom left: the bottom
## row left to right, the one above right to left, and so on.
func _snake(rows: int, count: int = 15) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var row: int = rows - 1
	var forward: bool = true
	while cells.size() < count and row >= 0:
		for i: int in 5:
			cells.append(Vector2i(i if forward else 4 - i, row))
		forward = not forward
		row -= 1
	cells.resize(mini(cells.size(), count))
	return cells


# Setup and teardown of one page.

## Starts a fresh App for skin_id in a throwaway save folder. opts: "best" (int),
## "tile" (exponent), "run" (RunState saved first), "rows" (Array of [digits, tile, date]
## filled in after the start).
func _begin(skin_id: StringName, opts: Dictionary = {}) -> void:
	_skin = SkinCatalog.get_skin(skin_id)
	_vp.size = _canvas
	SafeArea.simulated_insets = _insets
	_made += 1
	_folder = "user://review2_%d_%d" % [OS.get_process_id(), _made]
	DirAccess.make_dir_recursive_absolute(_folder)
	var settings: Settings = Settings.new()
	settings.set_skin_id(skin_id)
	var records: Records = Records.new()
	records.best_score = BigNum.from_int(int(opts.get("best", 0)))
	records.best_tile = int(opts.get("tile", 0))
	var service: SaveService = SaveService.new(_folder)
	service.save_profile(settings, records, HighScores.new(), ChallengeProgress.new())
	if opts.has("run"):
		var state: RunState = opts["run"] as RunState
		if state.best_at_start == null:
			state.best_at_start = records.best_score
		service.save_run(state)
	service.flush()
	_app = APP_SCENE.instantiate() as App
	_app.save_folder = _folder
	_app.today = func() -> String: return "2026-12-05"
	if not _real:
		_app.defs_source = func() -> Array[ChallengeDef]: return _defs
	_vp.add_child(_app)
	await _frames(3)


func _end() -> void:
	if _app != null and is_instance_valid(_app):
		if _app.save != null:
			_app.save.flush()
		_vp.remove_child(_app)
		_app.free()
	_app = null
	if not _folder.is_empty():
		for file_name: String in DirAccess.get_files_at(_folder):
			DirAccess.remove_absolute(_folder.path_join(file_name))
		DirAccess.remove_absolute(_folder)
	_folder = ""
	await _frames(1)


func _mid_run(score: int, highest: int) -> RunState:
	var cells: PackedInt64Array = PackedInt64Array()
	for value: int in MID_GAME:
		cells.append(SkinData.exponent_of(value))
	var state: RunState = RunState.create(cells, BigNum.from_int(score), PackedInt64Array(), null, highest)
	return state


func _shot(name: String, audit: bool = true) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var image: Image = _vp.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	if _singles:
		var file_name: String = "%s%s_%s_%s.png" % [_prefix, name, _skin.id, _shape]
		image.save_png(_out.path_join(file_name))
		_written += 1
	if not _images.has(name):
		_images[name] = {}
	(_images[name] as Dictionary)[String(_skin.id)] = image
	if audit:
		_audit(name)


func _sheet(name: String, skins: PackedStringArray) -> void:
	for key: String in _images.keys():
		var by_skin: Dictionary = _images[key]
		if by_skin.size() < skins.size():
			continue
		var scale: float = minf(0.5, 700.0 / float(_canvas.x))
		var one_w: int = roundi(float(_canvas.x) * scale)
		var one_h: int = roundi(float(_canvas.y) * scale)
		var sheet: Image = Image.create(one_w * skins.size() + 12 * (skins.size() - 1), one_h, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.5, 0.5, 0.5, 1.0))
		for i: int in skins.size():
			var small: Image = (by_skin[skins[i]] as Image).duplicate() as Image
			small.resize(one_w, one_h, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(small, Rect2i(0, 0, one_w, one_h), Vector2i(i * (one_w + 12), 0))
		sheet.save_png(_sheet_out.path_join("%ssheet_%s_%s.png" % [_prefix, key, _shape]))
		_written += 1
	_images.clear()


# Audit.

func _faded(control: Control) -> bool:
	var node: Node = control
	while node != null and node != _app:
		if node is CanvasItem and (node as CanvasItem).modulate.a < 0.5:
			return true
		node = node.get_parent()
	return false


func _in_scroll(control: Control) -> bool:
	var node: Node = control.get_parent()
	while node != null and node != _app:
		if node is ScrollContainer:
			return true
		node = node.get_parent()
	return false


func _text_rect(label: Label) -> Rect2:
	var font: Font = label.get_theme_font(&"font")
	var size_px: int = label.get_theme_font_size(&"font_size")
	var rect: Rect2 = label.get_global_rect()
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return rect
	var width: float = minf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x, rect.size.x)
	var height: float = font.get_height(size_px)
	var x: float = rect.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (rect.size.x - width) * 0.5
	elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += rect.size.x - width
	return Rect2(x, rect.position.y + (rect.size.y - height) * 0.5, width, height)


func _audit(name: String) -> void:
	if _app == null:
		return
	var tag: String = "%s/%s/%s" % [name, _skin.id, _shape]
	var touch: float = _skin.num(&"touch_min")
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(_canvas))
	var texts: Array[Label] = []
	var rects: Array[Rect2] = []
	for node: Node in _app.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if not control.is_visible_in_tree() or control.size.x < 1.0 or control.size.y < 1.0 or _faded(control):
			continue
		if control is Label:
			var label: Label = control as Label
			if label.text.strip_edges().is_empty():
				continue
			var rect: Rect2 = label.get_global_rect()
			var font: Font = label.get_theme_font(&"font")
			var size_px: int = label.get_theme_font_size(&"font_size")
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var wide: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
				if wide > rect.size.x + 1.0:
					_find(tag, "cut off: '%s' needs %.0f px, has %.0f" % [label.text, wide, rect.size.x])
			elif label.get_visible_line_count() < label.get_line_count():
				_find(tag, "cut off lines: '%s' shows %d of %d" % [label.text.left(30), label.get_visible_line_count(), label.get_line_count()])
			if not _in_scroll(label):
				if rect.position.x < -1.0 or rect.end.x > float(_canvas.x) + 1.0:
					_find(tag, "outside the screen sideways: '%s' %s" % [label.text.left(30), rect])
				if rect.position.y < _safe.position.y - 1.0 or rect.end.y > _safe.end.y + 1.0:
					_find(tag, "outside the safe area: '%s' y %.0f to %.0f (safe %.0f to %.0f)" % [label.text.left(30), rect.position.y, rect.end.y, _safe.position.y, _safe.end.y])
				texts.append(label)
				rects.append(_text_rect(label))
		elif control is BaseButton:
			var rect_b: Rect2 = control.get_global_rect()
			if minf(rect_b.size.x, rect_b.size.y) < touch - 0.5 and screen.intersects(rect_b):
				_find(tag, "touch target %s %.0f by %.0f under touch_min %.0f" % [control.name, rect_b.size.x, rect_b.size.y, touch])
	for i: int in texts.size():
		for j: int in range(i + 1, texts.size()):
			if texts[i].is_ancestor_of(texts[j]) or texts[j].is_ancestor_of(texts[i]):
				continue
			var overlap: Rect2 = rects[i].intersection(rects[j])
			if overlap.size.x > 3.0 and overlap.size.y > 3.0:
				_find(tag, "texts overlap: '%s' and '%s' (%.0f by %.0f px)" % [texts[i].text.left(24), texts[j].text.left(24), overlap.size.x, overlap.size.y])


func _find(tag: String, text: String) -> void:
	_findings += 1
	print("A|%s|%s" % [tag, text])


func _measure(text: String) -> void:
	print("M|%s/%s/%s|%s" % [_page, _skin.id, _shape, text])


# Navigation helpers.

func _play_run(score: int = 41286) -> void:
	_app.splash_screen().play_chosen.emit()
	await _wait(0.9)


## Splash, Challenges, stop's card, Play. Stops before it are beaten.
func _open_stop(stop: int) -> void:
	var beaten: PackedInt32Array = PackedInt32Array()
	for k: int in range(1, stop):
		beaten.append(k)
	_app.challenges.set_beaten(beaten)
	_app.splash_screen().challenges_chosen.emit()
	await _wait(0.5)
	_app.map_screen().tap_stop(stop)
	await _wait(0.3)
	_app.map_screen().card_play_button().pressed.emit()
	await _wait(1.0)
	for i: int in 400:
		if _app.challenge_screen() == null or not _app.challenge_screen().board().is_animating():
			break
		await process_frame
	await _wait(0.3)


func _beat(count: int) -> void:
	var beaten: PackedInt32Array = PackedInt32Array()
	for k: int in range(1, count + 1):
		beaten.append(k)
	_app.challenges.set_beaten(beaten)


func _big(digits: int, lead: String = "9") -> BigNum:
	return BigNum.parse(lead.repeat(digits), digits + 2)


func _row(score: BigNum, tile: int, date: String) -> HighScoreRow:
	var row: HighScoreRow = HighScoreRow.new()
	row.score = score
	row.tile = tile
	row.date = date
	return row


# Pages.

func _p_splash(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _wait(1.3)
	var splash: SplashScreen = _app.splash_screen()
	var screen_h: float = float(_canvas.y)
	_measure("brand center %.1f%% of the screen, brand %s" % [splash.brand_rect().get_center().y / screen_h * 100.0, splash.brand_rect()])
	_measure("coffee hidden %s, gap closed %s, coffee %s" % [splash.is_coffee_hidden(), splash.is_gap_closed(), splash.coffee_button().get_global_rect()])
	for node: Node in splash.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		if button.is_visible_in_tree():
			_measure("button %s %s" % [button.name, button.get_global_rect()])
	await _shot("splash")


func _p_pause_run(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13, "run": _mid_run(41286, 11)})
	await _wait(0.3)
	await _play_run()
	_app.open_pause()
	await _wait(0.7)
	_pause_metrics()
	await _shot("pause_run")


func _p_pause_challenge(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(8)
	_app.open_pause()
	await _wait(0.7)
	_pause_metrics()
	await _shot("pause_challenge")


func _pause_metrics() -> void:
	var pause: PausePanel = _app.top_panel() as PausePanel
	if pause == null:
		_find("pause", "no Pause panel")
		return
	var coffee: Control = pause.coffee_button()
	_measure("entries %s, panel %s, coffee %s visible %s" % [pause.entries(), pause.panel().get_global_rect(), coffee.get_global_rect() if coffee != null else Rect2(), coffee != null and coffee.is_visible_in_tree()])


func _open_scores() -> void:
	_app.splash_screen().high_scores_chosen.emit()
	await _wait(0.8)


func _p_hs_empty(skin_id: StringName) -> void:
	await _begin(skin_id)
	await _wait(1.0)
	await _open_scores()
	await _shot("hs_empty")


func _p_hs_one(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _wait(1.0)
	_app.high_scores.seed_from(BigNum.from_int(96520))
	await _open_scores()
	await _shot("hs_one")


func _p_hs_ten(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 152340, "tile": 14, "run": _mid_run(41286, 11)})
	await _wait(1.0)
	var scores: Array[int] = [152340, 120880, 98210, 77650, 61200, 52800, 39900, 31100, 24500, 18800]
	var dates: Array[String] = ["2026-12-05", "2026-12-03", "2026-11-28", "2026-11-21", "2026-11-14", "2026-11-02", "2026-10-27", "2026-10-19", "2026-10-10", "2026-09-30"]
	var tiles: Array[int] = [11, 10, 10, 9, 9, 8, 8, 7, 7, 6]
	_app.high_scores.rows = []
	for i: int in scores.size():
		_app.high_scores.rows.append(_row(BigNum.from_int(scores[i]), tiles[i], dates[i]))
	await _open_scores()
	var panel: HighScoresPanel = _app.top_panel() as HighScoresPanel
	if panel != null:
		_measure("rows %d, first shown %s, now row %s" % [panel.shown_rows().size(), panel.shown_rows()[0], panel.shown_rows()[5]])
	await _shot("hs_ten")


func _p_hs_long(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 1})
	await _wait(1.0)
	var digits: Array[int] = [100, 60, 40, 30, 28, 26, 24, 22, 21, 20]
	_app.high_scores.rows = []
	for i: int in digits.size():
		_app.high_scores.rows.append(_row(_big(digits[i], "9" if i % 2 == 0 else "8"), 66 - i * 2, "2026-12-%02d" % (5 - i / 2)))
	await _open_scores()
	var panel: HighScoresPanel = _app.top_panel() as HighScoresPanel
	if panel != null:
		_measure("first row %s, last row %s" % [panel.shown_rows()[0], panel.shown_rows()[9]])
	await _shot("hs_long")


func _p_end_both(skin_id: StringName) -> void:
	var run: RunState = _mid_run(76410, 11)
	run.best_at_start = BigNum.from_int(70000)
	await _begin(skin_id, {"best": 70000, "tile": 13, "run": run})
	await _wait(0.3)
	await _play_run()
	var summary: RunSummary = RunSummary.new()
	summary.final_score = BigNum.from_int(76410)
	summary.best_score = BigNum.from_int(76410)
	summary.peak_score = BigNum.from_int(76410)
	summary.best_tile = 13
	summary.run_highest = 11
	summary.new_best_score = true
	_app._on_run_ended(summary)
	await _wait(0.9)
	var panel: EndPanel = _app.top_panel() as EndPanel
	if panel != null:
		_measure("rank badge '%s', new best %s, panel %s" % [panel.rank_badge_text(), panel.shows_new_best(), panel.panel().get_global_rect()])
	await _shot("end_both")


## The widest case: a 40 digit best score with both badges, the list place 10.
func _p_end_long(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 70000, "tile": 13, "run": _mid_run(76410, 11)})
	await _wait(0.3)
	await _play_run()
	_app.high_scores.rows = []
	for i: int in 9:
		_app.high_scores.rows.append(_row(_big(50), 60, "2026-12-01"))
	var summary: RunSummary = RunSummary.new()
	summary.final_score = _big(40, "8")
	summary.best_score = _big(40, "8")
	summary.peak_score = _big(40, "8")
	summary.best_tile = 66
	summary.run_highest = 64
	summary.new_best_score = true
	_app._on_run_ended(summary)
	await _wait(0.9)
	var panel: EndPanel = _app.top_panel() as EndPanel
	if panel != null:
		_measure("rank badge '%s', new best %s" % [panel.rank_badge_text(), panel.shows_new_best()])
	await _shot("end_long")


func _map_scene(skin_id: StringName, beaten: int) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _wait(0.9)
	_beat(beaten)
	_app.splash_screen().challenges_chosen.emit()
	await _wait(1.0)
	var map: MapScreen = _app.map_screen()
	_measure("progress '%s', all label visible %s" % [map.progress_text(), map.find_child("AllBeaten", true, false).is_visible_in_tree()])


func _p_map_start(skin_id: StringName) -> void:
	await _map_scene(skin_id, 0)
	await _shot("map_start")


func _p_map_mid(skin_id: StringName) -> void:
	await _map_scene(skin_id, 12)
	_app.map_screen().tap_stop(13)
	await _wait(0.7)
	var map: MapScreen = _app.map_screen()
	_measure("card %s lines %s" % [map.card_panel().get_global_rect(), map.card_lines()])
	await _shot("map_mid")


func _p_map_locked(skin_id: StringName) -> void:
	await _map_scene(skin_id, 12)
	_app.map_screen().tap_stop(20)
	await _wait(0.45)
	_measure("message '%s'" % _app.map_screen().message_text())
	await _shot("map_locked")


func _p_map_all(skin_id: StringName) -> void:
	await _map_scene(skin_id, 30)
	await _shot("map_all")


# The challenge screen.

func _challenge_metrics() -> void:
	var screen: ChallengeScreen = _app.challenge_screen()
	if screen == null:
		_find(_page, "no challenge screen")
		return
	var hud: Rect2 = screen.hud().get_global_rect()
	var band: Rect2 = Rect2(screen.band_rect().position + screen.get_global_rect().position, screen.band_rect().size)
	var next: Rect2 = screen.next_tiles().get_global_rect()
	var board: Rect2 = screen.board().get_global_rect()
	var view: SkinBoardView = screen.board().find_children("*", "SkinBoardView", true, false)[0] as SkinBoardView
	var pitch: Vector2 = view.cell_pitch()
	var worst: float = 0.0
	for column: int in 5:
		var next_x: float = screen.next_tiles().get_global_rect().position.x + screen.next_tiles().slot_rect(column, 0).get_center().x
		var board_x: float = view.get_global_rect().position.x + view.cell_rect(Vector2i(column, 0)).get_center().x
		worst = maxf(worst, absf(next_x - board_x))
	_measure("hud %s, band %s, next %s, board %s" % [hud, band, next, board])
	_measure("tile pitch %.0f px, next tiles off their columns by at most %.1f px, hud preferred %.0f, hud actual %.0f" % [pitch.x, worst, screen.hud().preferred_height(), hud.size.y])
	if hud.end.y > band.position.y + 0.5:
		_find(_page, "HUD %.0f overlaps the reward band at %.0f" % [hud.end.y, band.position.y])
	if band.end.y > next.position.y + 0.5:
		_find(_page, "reward band overlaps the Next tiles")
	if pitch.x < 140.0:
		_find(_page, "tile pitch %.0f under 140" % pitch.x)


func _p_ch_start5(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(7)
	_challenge_metrics()
	await _shot("ch_start5")


func _p_ch_start6(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(8)
	_challenge_metrics()
	await _shot("ch_start6")


func _p_ch_long(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(9)
	_challenge_metrics()
	await _shot("ch_long")


func _touch(at: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	return event


func _drag_event(at: Vector2) -> InputEventScreenDrag:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = 0
	event.position = at
	return event


func _cell_point(board: BoardController, cell: Vector2i) -> Vector2:
	var view: SkinBoardView = board.find_children("*", "SkinBoardView", true, false)[0] as SkinBoardView
	return view.position + BoardGeometry.cell_center(cell, view.grid_origin(), view.cell_pitch())


## Presses on the first cell and slides over count cells of the snake, without lifting.
func _slide(count: int) -> void:
	var board: BoardController = _app.challenge_screen().board()
	var cells: Array[Vector2i] = _snake(_app.challenge_session.config.rows, count)
	board._gui_input(_touch(_cell_point(board, cells[0]), true))
	for i: int in range(1, count):
		board._gui_input(_drag_event(_cell_point(board, cells[i])))
		await process_frame


## Adds the cell at index count minus 1 to a chain already slid over count minus 1.
func _slide_more(count: int) -> void:
	var board: BoardController = _app.challenge_screen().board()
	var cells: Array[Vector2i] = _snake(_app.challenge_session.config.rows, count)
	board._gui_input(_drag_event(_cell_point(board, cells[count - 1])))
	await process_frame


func _lift(count: int) -> void:
	var board: BoardController = _app.challenge_screen().board()
	var cells: Array[Vector2i] = _snake(_app.challenge_session.config.rows, count)
	board._gui_input(_touch(_cell_point(board, cells[count - 1]), false))


func _p_ch_drag(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(10)
	await _slide(9)
	await _wait(0.7)
	var lane: SkinReward = _app.challenge_screen().reward()
	_measure("lane shown %s, text %s, rect %s" % [lane.is_shown(), lane.shown_text(), lane.lane_rect()])
	await _shot("ch_drag")


## Slides and lifts a 13 tile chain (level 3), then waits until the reward plays.
func _chain_and_play() -> void:
	await _slide(13)
	await _wait(0.3)
	_lift(13)
	var lane: SkinReward = _app.challenge_screen().reward()
	for i: int in 240:
		await process_frame
		if lane.play_length() > 0.0:
			break


func _p_ch_reward(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(10)
	await _chain_and_play()
	var lane: SkinReward = _app.challenge_screen().reward()
	for i: int in 240:
		if lane.play_time() >= 0.45:
			break
		await process_frame
	_measure("play length %.2f, at %.2f, text %s, lane %s" % [lane.play_length(), lane.play_time(), lane.drawn_text(), lane.lane_rect()])
	await _shot("ch_reward")


func _p_ch_after(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(10)
	await _chain_and_play()
	await _wait(3.6)
	await _shot("ch_after")


## Half way to the target with 2 moves left: how the progress reads.
func _p_ch_progress(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(10)
	_app.challenge_screen().hud().set_progress(BigNum.from_int(96000), 2)
	await _wait(0.6)
	await _shot("ch_progress")


## The lane at play times 0.25 to 1.2 s after a level 3 chain: its width over time.
func _p_ch_pop(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(10)
	await _chain_and_play()
	var lane: SkinReward = _app.challenge_screen().reward()
	var targets: Array[float] = [0.25, 0.4, 0.6, 0.9]
	var widths: PackedStringArray = PackedStringArray()
	for t: float in targets:
		for i: int in 240:
			if lane.play_time() >= t:
				break
			await process_frame
		await _frames(2)
		widths.append("%.2f s: lane %s" % [lane.play_time(), lane.lane_rect()])
		await _shot("ch_pop_%d" % roundi(t * 100.0), false)
	_measure("lane over time: %s" % " | ".join(widths))


## A 20 tile chain on a 5 row board: level 5, before the lift and in the lane and
## the board part after it.
func _p_ch_level5(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(11)
	await _slide(19)
	await _wait(0.3)
	await _slide_more(20)
	await _wait(0.7)
	await _shot("ch_l5_drag")
	_lift(20)
	var lane: SkinReward = _app.challenge_screen().reward()
	for i: int in 240:
		await process_frame
		if lane.play_length() > 0.0:
			break
	for t: float in [0.35, 0.55, 0.8]:
		for i: int in 240:
			if lane.play_time() >= t:
				break
			await process_frame
		await _shot("ch_l5_play_%d" % roundi(t * 100.0), false)
	_measure("level 5: play length %.2f, text %s" % [lane.play_length(), lane.drawn_text()])


## (e): restarts from Pause while a reward plays, and watches the lane for 12 frames.
func _p_ch_restart(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(10)
	await _chain_and_play()
	var lane: SkinReward = _app.challenge_screen().reward()
	for i: int in 120:
		if lane.play_time() >= 0.3:
			break
		await process_frame
	_app._retry_challenge()
	var seen: PackedStringArray = PackedStringArray()
	for i: int in 12:
		await process_frame
		var now: SkinReward = _app.challenge_screen().reward()
		seen.append("%s/%s" % [now.is_shown(), now.drawn_text().size()])
		if i == 1:
			await _shot("ch_restart")
	_measure("lane after restart (shown/lines per frame): %s, old lane freed %s" % [", ".join(seen), not is_instance_valid(lane) or lane.is_queued_for_deletion()])
	# And a start from the map.
	_app._leave_to_map()
	await _wait(0.5)
	_app.map_screen().tap_stop(10)
	await _wait(0.2)
	_app.map_screen().card_play_button().pressed.emit()
	var seen2: PackedStringArray = PackedStringArray()
	for i: int in 12:
		await process_frame
		var cs: ChallengeScreen = _app.challenge_screen()
		if cs != null:
			seen2.append("%s/%s" % [cs.reward().is_shown(), cs.reward().drawn_text().size()])
	_measure("lane at a start from the map: %s" % ", ".join(seen2))


# Win and loss panels.

func _end_panel(status: ChallengeState.Status, stop: int, score: int) -> void:
	await _open_stop(stop)
	_app.challenge_session.state.score = BigNum.from_int(score)
	_app._on_challenge_ended(status)


func _p_win_mid(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(8)
	_app.challenge_session.state.score = BigNum.from_int(257400)
	_app._on_challenge_ended(ChallengeState.Status.WON)
	await _wait(0.16)
	await _shot("win_mid", false)
	await _wait(0.2)
	await _shot("win_mid2", false)
	_audit_win()


func _audit_win() -> void:
	var panel: ChallengeEndPanel = _app.top_panel() as ChallengeEndPanel
	if panel != null:
		_measure("title '%s', score '%s', entries %s, panel %s, stamp %s" % [panel.title_text(), panel.score_text(), panel.entries(), panel.panel().get_global_rect(), panel.stamp().get_global_rect() if panel.stamp() != null else Rect2()])


func _p_win_rest(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(8)
	_app.challenge_session.state.score = BigNum.from_int(257400)
	_app._on_challenge_ended(ChallengeState.Status.WON)
	await _wait(2.6)
	await _shot("win_rest")


func _p_win_last(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(30)
	_app.challenge_session.state.score = BigNum.from_int(1250000)
	_app._on_challenge_ended(ChallengeState.Status.WON)
	await _wait(2.6)
	_audit_win()
	await _shot("win_last")


func _p_loss_moves(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(8)
	_app.challenge_session.state.score = BigNum.from_int(181300)
	_app._on_challenge_ended(ChallengeState.Status.LOST_OUT_OF_MOVES)
	await _wait(1.0)
	_audit_win()
	await _shot("loss_moves")


func _p_loss_nomoves(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(9)
	_app.challenge_session.state.score = BigNum.from_int(4100000)
	_app._on_challenge_ended(ChallengeState.Status.LOST_NO_MOVES)
	await _wait(1.0)
	_audit_win()
	await _shot("loss_nomoves")


# Info, the new sections.

func _info_at(skin_id: StringName, heading: String, name: String) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _wait(1.0)
	_app.open_info()
	await _wait(0.6)
	var info: InfoPanel = _app.top_panel() as InfoPanel
	info.finish()
	await _wait(0.8)
	var scroll: ScrollContainer = info.scroll()
	var wanted: String = _skin.cased(&"heading", heading)
	for node: Node in info.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.text.begins_with(wanted):
			var top: float = label.get_global_rect().position.y - scroll.get_global_rect().position.y + float(scroll.scroll_vertical)
			scroll.scroll_vertical = maxi(0, roundi(top) - 24)
			break
	await _wait(0.3)
	await _shot(name)


func _p_info_a(skin_id: StringName) -> void:
	await _info_at(skin_id, "Chain bonus", "info_a")


func _p_info_b(skin_id: StringName) -> void:
	await _info_at(skin_id, "Challenges", "info_b")


func _p_info_c(skin_id: StringName) -> void:
	await _info_at(skin_id, "The map", "info_c")


# Round 3: the real catalog (run with --real).

func _beat_list(stops: Array[int]) -> void:
	var beaten: PackedInt32Array = PackedInt32Array()
	for k: int in stops:
		beaten.append(k)
	_app.challenges.set_beaten(beaten)


func _upto(count: int, skip: int = 0) -> Array[int]:
	var out: Array[int] = []
	for k: int in range(1, count + 1):
		if k != skip:
			out.append(k)
	return out


func _map_page(skin_id: StringName, beaten: Array[int], tap: int, wait_after: float, name: String) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _wait(0.9)
	_beat_list(beaten)
	_app.splash_screen().challenges_chosen.emit()
	await _wait(1.0)
	var map: MapScreen = _app.map_screen()
	var all_label: Node = map.find_child("AllBeaten", true, false)
	_measure("progress '%s', all label visible %s" % [map.progress_text(), all_label != null and (all_label as Control).is_visible_in_tree()])
	if tap > 0:
		map.tap_stop(tap)
		await _wait(wait_after)
		if map.card_panel() != null:
			_measure("card %s lines %s" % [map.card_panel().get_global_rect(), map.card_lines()])
		else:
			_measure("message '%s'" % map.message_text())
	await _shot(name)


func _p_r3_map0(skin_id: StringName) -> void:
	await _map_page(skin_id, [], 0, 0.0, "map0")


func _p_r3_map12(skin_id: StringName) -> void:
	await _map_page(skin_id, _upto(13, 5), 0, 0.0, "map12")


func _p_r3_map30(skin_id: StringName) -> void:
	await _map_page(skin_id, _upto(30), 0, 0.0, "map30")


func _p_r3_card1(skin_id: StringName) -> void:
	await _map_page(skin_id, [], 1, 0.7, "card1")


func _p_r3_card21(skin_id: StringName) -> void:
	await _map_page(skin_id, _upto(20), 21, 0.7, "card21")


func _p_r3_card30(skin_id: StringName) -> void:
	await _map_page(skin_id, _upto(29), 30, 0.7, "card30")


func _p_r3_locked(skin_id: StringName) -> void:
	await _map_page(skin_id, _upto(13, 5), 25, 0.45, "locked")


func _p_r3_ch30(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(30)
	_challenge_metrics()
	await _shot("ch30")


func _p_r3_ch1(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(1)
	_challenge_metrics()
	await _shot("ch1")


func _p_r3_win30(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(30)
	_app.challenge_session.state.score = BigNum.from_int(5120)
	_app._on_challenge_ended(ChallengeState.Status.WON)
	await _wait(2.6)
	_audit_win()
	await _shot("win30")


func _p_r3_loss30(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(30)
	_app.challenge_session.state.score = BigNum.from_int(4210)
	_app._on_challenge_ended(ChallengeState.Status.LOST_OUT_OF_MOVES)
	await _wait(1.2)
	_audit_win()
	await _shot("loss30")


## Stop 30 won with every stop beaten: the line must read "All 30 beaten". The real
## game marks the stop beaten on the win's save request, so the page does the same.
func _p_r3_winlast(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(30)
	_app.challenge_session.state.score = BigNum.from_int(4838)
	_app._on_challenge_save_requested()
	_app._on_challenge_ended(ChallengeState.Status.WON)
	await _wait(2.6)
	_audit_win()
	await _shot("winlast")


## Stop 30 won while stop 29 is still open: the line must keep "Challenge 30 of 30".
func _p_r3_winopen(skin_id: StringName) -> void:
	await _begin(skin_id, {"best": 96520, "tile": 13})
	await _open_stop(30)
	_beat_list(_upto(28))
	_app.challenge_session.state.score = BigNum.from_int(4838)
	_app._on_challenge_save_requested()
	_app._on_challenge_ended(ChallengeState.Status.WON)
	await _wait(2.6)
	_audit_win()
	await _shot("winopen")


func _p_r3_hsten(skin_id: StringName) -> void:
	await _p_hs_ten(skin_id)


func _p_r3_splash(skin_id: StringName) -> void:
	await _p_splash(skin_id)

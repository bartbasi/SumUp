class_name MapScreen extends Control
## The challenge map (GDD 22.4 and D-55, DESIGN_SYSTEM.md 15.8): a screen like
## the splash, in place of it. Over the skin's backdrop, inside the safe area
## and the content column: a header with a Home button (top left, touch_min)
## that closes the map, the title, and the progress line ("12 of 30", plus
## "All 30 beaten" when every stop is beaten); then the skin's SkinMapView in
## a vertical scroll that opens with the Next stop in view.
##
## Tapping a stop:
## - Beaten, Next or Open: a card opens over the map (number, moves, target,
##   a "Beaten" mark when it is, and Play). Tapping outside it, or back,
##   closes it and starts nothing. Play reports play_chosen(stop).
## - Locked: no card. A short message shows and goes away by itself (toast).
## The map changes nothing by itself. It works with any stop count, 0 included.
##
## The definitions come from ChallengeCatalog unless use_definitions() hands
## it others first (the test seam; the game never calls it).

signal play_chosen(stop: int)
signal closed()

const UiParts: GDScript = preload("res://src/ui/ui_parts.gd")
const Copy: GDScript = preload("res://src/ui/screen_copy.gd")
const UiCopy: GDScript = preload("res://src/design/shared/ui_copy.gd")

var _skin: SkinData = null
var _progress: ChallengeProgress = null
var _config: GameConfig = null
var _defs: Array[ChallengeDef] = []
var _defs_given: bool = false
var _backdrop: SkinBackdrop = null
var _page: VBoxContainer = null
var _title: Label = null
var _count_label: Label = null
var _bar: ProgressBar = null
var _toast_scrim: ColorRect = null
var _toast_holder: Control = null
var _card_pad: Control = null
var _toast_pad: Control = null
var _close_button: BaseButton = null
var _scroll: ScrollContainer = null
var _view: SkinMapView = null
var _catcher: Control = null
var _card: PanelContainer = null
var _toast: PanelContainer = null
var _toast_label: Label = null
var _toast_tween: Tween = null
var _card_stop: int = 0
var _message: String = ""
var _closing: bool = false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Test seam: the definitions to show, stop 1 first. Call before setup. With no
## call the map reads ChallengeCatalog.
func use_definitions(defs: Array[ChallengeDef]) -> void:
	_defs = defs.duplicate()
	_defs_given = true


func setup(skin: SkinData, progress: ChallengeProgress, config: GameConfig) -> void:
	_skin = skin
	_progress = progress
	_config = config
	if not _defs_given:
		_defs = catalog_definitions()
	_card_stop = 0
	_message = ""
	_build()
	refresh()


## The shipped challenges, stop 1 first.
static func catalog_definitions() -> Array[ChallengeDef]:
	var defs: Array[ChallengeDef] = []
	for stop: int in range(1, ChallengeCatalog.count() + 1):
		var def: ChallengeDef = ChallengeCatalog.get_def(stop)
		if def != null:
			defs.append(def)
	return defs


func apply_skin(skin: SkinData) -> void:
	var open_stop: int = _card_stop
	setup(skin, _progress, _config)
	if open_stop > 0:
		_open_card(open_stop)


func is_closing() -> bool:
	return _closing


## Fades the screen in over screen_fade.
func play_in() -> void:
	if _skin == null or not is_inside_tree():
		return
	modulate.a = 0.0
	Motion.fade(self, _skin, 1.0)


## Fades the screen out and frees it. It stops taking input at once.
func close() -> void:
	if _closing:
		return
	_closing = true
	UiParts.ignore_input(self)
	if not is_inside_tree() or _skin == null:
		queue_free()
		return
	var tween: Tween = Motion.fade(self, _skin, 0.0)
	tween.finished.connect(queue_free)


## After a win: states, progress and the lit stops again.
func refresh() -> void:
	if _view == null:
		return
	var count: int = _defs.size()
	var states: PackedInt32Array = PackedInt32Array()
	for stop: int in range(1, count + 1):
		states.append(int(_progress.state_of(stop, count, _config)))
	_view.set_states(states)
	var beaten: int = _beaten_in_range()
	# All beaten: "All 30 beaten" takes the place of "30 of 30" (15.17).
	var all: bool = count > 0 and beaten >= count
	_count_label.text = _skin.cased(&"label", progress_text())
	if all:
		_count_label.add_theme_color_override(&"font_color", _skin.color(&"lit"))
	else:
		_count_label.remove_theme_color_override(&"font_color")
	_bar.max_value = maxf(1.0, float(count))
	_bar.value = float(beaten)


## TH30. What a tap on stop does (see the header). A stop outside the map does nothing.
func tap_stop(stop: int) -> void:
	if _closing or stop < 1 or stop > _defs.size():
		return
	if _progress.state_of(stop, _defs.size(), _config) == ChallengeProgress.StopState.LOCKED:
		close_card()
		_show_message()
		return
	_open_card(stop)


## TH30. The stop whose card is open, 0 for none.
func card_stop() -> int:
	return _card_stop


## Back: closes the open card. True when one was open.
func close_card() -> bool:
	if _card_stop == 0:
		return false
	_card_stop = 0
	_card.visible = false
	_catcher.visible = false
	return true


## TH30. The locked message while it shows, else "".
func message_text() -> String:
	return _message


## The fraction of the progress bar that is filled, 0 to 1.
func progress_fraction() -> float:
	return _bar.value / _bar.max_value if _bar != null and _bar.max_value > 0.0 else 0.0


func progress_bar() -> ProgressBar:
	return _bar


## TH30. What the progress slot shows: "12 of 30", or "All 30 beaten" when
## every stop is beaten (as written, before the skin's case).
func progress_text() -> String:
	var count: int = _defs.size()
	var beaten: int = _beaten_in_range()
	if count > 0 and beaten >= count:
		return Copy.ALL_BEATEN % count
	return Copy.PROGRESS % [beaten, count]


## The message goes away (its hold ended, or a test ends it).
func end_message() -> void:
	_message = ""
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = null
	if _toast_holder != null:
		_toast_holder.visible = false


## The Play button of the open card, or null. For tests.
func card_play_button() -> Button:
	return _card.find_child("Play", true, false) as Button if _card != null and _card_stop > 0 else null


## The lines the open card shows, top to bottom, as written. For tests.
func card_lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if _card_stop == 0:
		return lines
	for node: Node in _card.find_children("*", "Label", true, false):
		lines.append((node as Label).text)
	return lines


func card_panel() -> PanelContainer:
	return _card


func map_view() -> SkinMapView:
	return _view


func scroll() -> ScrollContainer:
	return _scroll


func close_button() -> BaseButton:
	return _close_button


## The definitions shown. For tests.
func definitions() -> Array[ChallengeDef]:
	return _defs


## The definition of a stop, or null.
func definition_of(stop: int) -> ChallengeDef:
	for def: ChallengeDef in _defs:
		if def.stop == stop:
			return def
	return null


## Scrolls so the Next stop (or the top stop when all are beaten) is in view,
## centered. Works from the sizes it has now; the screen calls it after a
## layout and when it opens.
func scroll_to_next() -> void:
	if _view == null or _defs.is_empty():
		return
	_scroll.scroll_vertical = next_scroll_offset()


## The scroll offset that centers the Next stop (the top stop when all are
## beaten) in the scroll area, within the path's height. 0 with no stops.
func next_scroll_offset() -> int:
	if _view == null or _defs.is_empty():
		return 0
	var stop: int = _progress.next_stop(_defs.size())
	if stop == 0:
		stop = _defs.size()
	var wanted: float = _view.stop_center(stop).y - _scroll.size.y * 0.5
	var limit: float = maxf(0.0, _view.custom_minimum_size.y - _scroll.size.y)
	return roundi(clampf(wanted, 0.0, limit))


func _beaten_in_range() -> int:
	var count: int = 0
	for stop: int in range(1, _defs.size() + 1):
		if _progress.is_beaten(stop):
			count += 1
	return count


func _build() -> void:
	var skin: SkinData = _skin
	UiParts.clear(self)
	_card = null
	_toast = null
	_backdrop = UiKit.make_backdrop(skin)
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	var margin: float = skin.num(&"board_margin")
	_page = UiParts.vbox(0.0)
	_page.name = "Page"
	add_child(_page)

	var header_box: MarginContainer = _margins(UiParts.icon_button_inset(skin), margin)
	_page.add_child(header_box)
	var header: HBoxContainer = UiParts.hbox(skin.num(&"space_s"))
	header.name = "Header"
	header.custom_minimum_size = Vector2(0.0, skin.num(&"touch_min"))
	header_box.add_child(header)
	_close_button = UiParts.icon_button(skin, &"home")
	_close_button.name = "Close"
	_close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_close_button.pressed.connect(_on_close)
	header.add_child(_close_button)
	_title = UiParts.label(skin, &"TitleLabel", Copy.CHALLENGES, HORIZONTAL_ALIGNMENT_LEFT)
	_title.name = "Title"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_count_label = UiParts.label(skin, &"CaptionLabel", "", HORIZONTAL_ALIGNMENT_RIGHT)
	_count_label.name = "Progress"
	header.add_child(_count_label)
	if UiParts.ruled(skin):
		var rule_box: MarginContainer = _margins(margin, margin)
		rule_box.add_child(UiParts.divider())
		_page.add_child(rule_box)
	var bar_box: MarginContainer = _margins(margin, margin)
	bar_box.add_theme_constant_override(&"margin_top", roundi(skin.num(&"space_xs")))
	bar_box.add_theme_constant_override(&"margin_bottom", roundi(skin.num(&"space_s")))
	_page.add_child(bar_box)
	_bar = ProgressBar.new()
	_bar.name = "ProgressBar"
	_bar.theme_type_variation = &"MapProgress"
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size = Vector2(0.0, skin.num(&"space_xs"))
	bar_box.add_child(_bar)

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = UiParts.SCROLL_DEADZONE
	_scroll.follow_focus = false
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(_scroll)
	var moves: PackedInt32Array = PackedInt32Array()
	for def: ChallengeDef in _defs:
		moves.append(def.moves)
	_view = UiKit.make_map_view(skin)
	_view.name = "MapView"
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.setup(skin, moves)
	_view.stop_pressed.connect(tap_stop)
	_scroll.add_child(_view)

	# The card and the locked message sit on the shared dialog sheet over the
	# skin's scrim, so the path never shows through (15.17).
	var scrim: ColorRect = ColorRect.new()
	scrim.color = skin.color(&"scrim")
	_catcher = scrim
	_catcher.name = "Catcher"
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catcher.visible = false
	_catcher.gui_input.connect(_on_catcher_input)
	add_child(_catcher)
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.theme_type_variation = &"CardPanel"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.visible = false
	add_child(_card)
	_toast_holder = Control.new()
	_toast_holder.name = "ToastHolder"
	_toast_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_holder.visible = false
	add_child(_toast_holder)
	_toast_scrim = ColorRect.new()
	_toast_scrim.name = "ToastScrim"
	_toast_scrim.color = skin.color(&"scrim")
	_toast_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toast_holder.add_child(_toast_scrim)
	_toast = PanelContainer.new()
	_toast.name = "Toast"
	_toast.theme_type_variation = &"CardPanel"
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_holder.add_child(_toast)
	var toast_column: VBoxContainer = UiParts.vbox(0.0)
	_toast.add_child(toast_column)
	_toast_label = UiParts.paragraph(skin, &"BodyLabel", "", HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.text = UiCopy.locked_message(skin)
	toast_column.add_child(_toast_label)
	_toast_pad = _pad()
	toast_column.add_child(_toast_pad)
	_layout()


func _open_card(stop: int) -> void:
	var def: ChallengeDef = definition_of(stop)
	if def == null:
		return
	end_message()
	var skin: SkinData = _skin
	UiParts.clear(_card)
	_card_stop = stop
	var sheet: VBoxContainer = UiParts.vbox(0.0)
	_card.add_child(sheet)
	var column: VBoxContainer = UiParts.vbox(skin.num(&"space_s"))
	sheet.add_child(column)
	_card_pad = _pad()
	sheet.add_child(_card_pad)
	var top: HBoxContainer = UiParts.hbox(skin.num(&"space_s"))
	column.add_child(top)
	var title: Label = UiParts.label(skin, &"TitleLabel", "", HORIZONTAL_ALIGNMENT_LEFT)
	title.name = "Title"
	title.text = UiCopy.stop_card_title(skin, &"label", stop)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if _progress.is_beaten(stop):
		var mark: PanelContainer = UiParts.badge(skin, Copy.BEATEN)
		mark.name = "BeatenMark"
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(mark)
	var reach: Label = UiParts.label(skin, &"BodyLabel", "", HORIZONTAL_ALIGNMENT_LEFT)
	reach.name = "Target"
	reach.text = UiCopy.reach(skin, def.target)
	column.add_child(reach)
	var moves: Label = UiParts.label(skin, &"BodyLabel", "", HORIZONTAL_ALIGNMENT_LEFT)
	moves.name = "Moves"
	moves.text = UiCopy.stop_card_moves(skin, &"label", def.moves)
	column.add_child(moves)
	var play: Button = UiParts.button(skin, &"PrimaryButton", Copy.PLAY_STOP)
	play.name = "Play"
	play.pressed.connect(_on_play.bind(stop))
	column.add_child(play)
	_card.visible = true
	_catcher.visible = true
	_layout()
	if is_inside_tree():
		_card.modulate.a = 0.0
		Motion.dialog_in(_card, skin)


func _show_message() -> void:
	_message = _toast_label.text
	_toast_holder.visible = true
	_layout()
	if not is_inside_tree():
		return
	var spec: Dictionary = _skin.motion_spec(&"toast")
	_toast_holder.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = Motion.tween_for(self, _skin, &"toast")
	_toast_tween.tween_property(_toast_holder, "modulate:a", 1.0, float(spec.get("duration", 0.0)))
	_toast_tween.tween_interval(float(spec.get("hold", 0.0)))
	_toast_tween.tween_property(_toast_holder, "modulate:a", 0.0, float(spec.get("out", 0.0)))
	_toast_tween.tween_callback(end_message)


func _on_play(stop: int) -> void:
	if _closing:
		return
	close_card()
	play_chosen.emit(stop)


func _on_close() -> void:
	if not _closing:
		closed.emit()


func _on_catcher_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		close_card()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
		_layout()


func _layout() -> void:
	if _page == null or _skin == null or not is_inside_tree():
		return
	var safe: Rect2 = SafeArea.viewport_safe_rect(get_viewport())
	layout_in(get_global_rect(), safe, SafeArea.column_in(safe, _skin))
	var whole: Array[Rect2] = [get_global_rect()]
	_backdrop.set_clear_rects(whole)
	scroll_to_next.call_deferred()


## Lays the screen out for a screen rect, a safe rect and a content column, all
## in the same (global) coordinates (tests call it with rects of their own).
func layout_in(screen: Rect2, safe: Rect2, column: Rect2) -> void:
	if _page == null or _skin == null:
		return
	_page.position = column.position - screen.position
	_page.size = Vector2(column.size.x, maxf(0.0, safe.end.y - column.position.y))
	_view.custom_minimum_size = Vector2(0.0, _view.preferred_height(column.size.x))
	var margin: float = _skin.num(&"board_margin")
	var inner: Rect2 = Rect2(column.position - screen.position, column.size)
	var floats: bool = UiParts.card_floats(_skin)
	var below: float = maxf(0.0, screen.end.y - safe.end.y)
	for sheet: Control in [_card, _toast]:
		if sheet == null:
			continue
		var side: float = margin if floats else 0.0
		sheet.anchor_left = 0.0
		sheet.anchor_right = 1.0
		sheet.anchor_top = 1.0
		sheet.anchor_bottom = 1.0
		sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
		sheet.offset_left = inner.position.x + side
		sheet.offset_right = -(maxf(0.0, screen.size.x - inner.end.x) + side)
		# A floating card (Gumdrop) sits margin above the safe area's bottom; a
		# sheet (Slate, Nova) reaches the screen's bottom edge and pads its
		# content by the bottom inset.
		sheet.offset_bottom = -(below + margin) if floats else 0.0
		sheet.offset_top = sheet.offset_bottom
	for pad: Control in [_card_pad, _toast_pad]:
		if pad != null:
			pad.custom_minimum_size = Vector2(0.0, 0.0 if floats else below)


## The empty strip at the bottom of a sheet, as tall as the bottom inset.
func _pad() -> Control:
	var pad: Control = Control.new()
	pad.name = "InsetPad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pad


func _margins(left: float, right: float) -> MarginContainer:
	var box: MarginContainer = MarginContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"margin_left", roundi(left))
	box.add_theme_constant_override(&"margin_right", roundi(right))
	return box

class_name HighScoresPanel extends "res://src/ui/reading_screen.gd"
## The high score list (GDD 11.9 and D-51, DESIGN_SYSTEM.md 15.9): a reading
## screen titled "High scores", read only. One row per entry of
## HighScores.shown_rows(live, config): the rank, the score in the score
## format, a mini tile of the run's highest tile and the date as "5 Dec 2026".
## The live row (the held run) shows "Now playing" in place of the date: a
## badge in Gumdrop, an accent label in Slate and Nova. A seeded row shows a
## plain hyphen for its tile and its date. An empty list shows one line of
## text. Opened from the splash only; its close control and back return there.

const UiCopy: GDScript = preload("res://src/design/shared/ui_copy.gd")
## DESIGN_SYSTEM.md 7.9: the mini tile in a list row.
const MINI_TILE: float = 96.0
## DESIGN_SYSTEM.md 15.17: the trophy above an empty list, and the lists that get a hint.
const EMPTY_ICON: float = 96.0
const SHORT_LIST_ROWS: int = 3

var _high_scores: HighScores = null
var _live: RunState = null
var _config: GameConfig = null
var _rows: Array[HighScoreRow] = []
var _shown: Array[PackedStringArray] = []
var _score_labels: Array[Label] = []
var _row_boxes: Array[Control] = []
var _empty: Label = null
var _empty_icon: SkinIcon = null
var _hint: Label = null


func setup(skin: SkinData, high_scores: HighScores, live: RunState, config: GameConfig) -> void:
	_high_scores = high_scores
	_live = live
	_config = config
	_frame(skin, Copy.HIGH_SCORES)
	_sections.add_theme_constant_override(&"separation", roundi(skin.num(&"space_xs")))
	_rows = high_scores.shown_rows(live, config)
	_shown = []
	_score_labels = []
	_row_boxes = []
	_empty = null
	_empty_icon = null
	if _rows.is_empty():
		_sections.add_child(UiParts.spacer(skin.num(&"space_xl")))
		_empty_icon = UiKit.make_icon(skin)
		_empty_icon.name = "EmptyIcon"
		_empty_icon.custom_minimum_size = Vector2(EMPTY_ICON, EMPTY_ICON)
		_empty_icon.size = Vector2(EMPTY_ICON, EMPTY_ICON)
		_empty_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_empty_icon.set_icon(&"trophy")
		_empty_icon.set_look(SkinIcon.LOOK_NORMAL)
		_empty_icon.set_color(skin.color(&"ink_muted"))
		_sections.add_child(_empty_icon)
		_empty = UiParts.paragraph(skin, &"MutedLabel", Copy.NO_SCORES, HORIZONTAL_ALIGNMENT_CENTER)
		_empty.name = "Empty"
		_sections.add_child(_empty)
	for index: int in _rows.size():
		_sections.add_child(_row(skin, index + 1, _rows[index]))
	_hint = null
	if not _rows.is_empty() and _rows.size() < SHORT_LIST_ROWS:
		_sections.add_child(UiParts.spacer(skin.num(&"space_l")))
		_hint = UiParts.paragraph(skin, &"MutedLabel", Copy.SHORT_LIST, HORIZONTAL_ALIGNMENT_CENTER)
		_hint.name = "Hint"
		_sections.add_child(_hint)
	_quiet(_sections)
	_layout()


func apply_skin(skin: SkinData) -> void:
	setup(skin, _high_scores, _live, _config)


## TH27. Per row, as shown: [rank, score, tile, date]. The tile is a tile label
## or "-"; the date is "5 Dec 2026" (cased by the skin), "Now playing" for the
## live row or "-".
func shown_rows() -> Array[PackedStringArray]:
	return _shown


## The empty list text as shown, or "". For tests.
func empty_text() -> String:
	return _empty.text if _empty != null else ""


## The line under a short list ("Beat it. ..."), or "". For tests.
func hint_text() -> String:
	return _hint.text if _hint != null else ""


## The trophy above an empty list, or null. For tests.
func empty_icon() -> SkinIcon:
	return _empty_icon


## The row boxes, in order. For tests.
func row_boxes() -> Array[Control]:
	return _row_boxes


func _row(skin: SkinData, rank: int, row: HighScoreRow) -> Control:
	var box: PanelContainer = PanelContainer.new()
	box.name = "Row%d" % rank
	box.theme_type_variation = &"HighScoreRowNow" if row.live else &"HighScoreRow"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = UiParts.hbox(skin.num(&"space_s"))
	box.add_child(line)
	var rank_label: Label = UiParts.label(skin, &"BodyLabel", str(rank), HORIZONTAL_ALIGNMENT_LEFT)
	rank_label.name = "Rank"
	rank_label.custom_minimum_size = Vector2(skin.num(&"list_rank_w"), 0.0)
	# Gumdrop's Now playing row is yellow: its text is bg on it (15.17).
	var on_yellow: bool = row.live and skin.id == &"gumdrop"
	if on_yellow:
		rank_label.add_theme_color_override(&"font_color", skin.color(&"bg"))
	line.add_child(rank_label)
	var score: Label = UiParts.label(skin, &"BodyLabel", NumberFormat.score(row.score), HORIZONTAL_ALIGNMENT_LEFT)
	score.name = "Score"
	score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score.clip_text = true
	if on_yellow:
		score.add_theme_color_override(&"font_color", skin.color(&"bg"))
	line.add_child(score)
	_score_labels.append(score)
	var tile_text: String = Copy.DASH
	if row.is_seeded():
		var dash: Label = UiParts.label(skin, &"BodyLabel", Copy.DASH, HORIZONTAL_ALIGNMENT_CENTER)
		dash.name = "Tile"
		dash.add_theme_color_override(&"font_color", skin.color(&"ink_muted"))
		dash.custom_minimum_size = Vector2(MINI_TILE, 0.0)
		line.add_child(dash)
	else:
		tile_text = NumberFormat.tile_label(row.tile)
		var mini: SkinTileView = UiParts.tile(skin, row.tile, MINI_TILE)
		mini.name = "Tile"
		mini.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(mini)
	var date_text: String = Copy.DASH
	var date_node: Control = null
	if row.live:
		date_text = skin.cased(&"label", Copy.NOW_PLAYING)
		if skin.id == &"gumdrop":
			date_node = UiParts.badge(skin, Copy.NOW_PLAYING)
		else:
			var accent: Label = UiParts.label(skin, &"CaptionLabel", Copy.NOW_PLAYING, HORIZONTAL_ALIGNMENT_RIGHT)
			accent.add_theme_color_override(&"font_color", skin.color(&"accent"))
			date_node = accent
	elif row.is_seeded():
		var dash_date: Label = UiParts.label(skin, &"CaptionLabel", Copy.DASH, HORIZONTAL_ALIGNMENT_RIGHT)
		dash_date.add_theme_color_override(&"font_color", skin.color(&"ink_muted"))
		date_node = dash_date
	else:
		date_text = _date_text(skin, row.date)
		date_node = UiParts.label(skin, &"CaptionLabel", row.date, HORIZONTAL_ALIGNMENT_RIGHT)
		(date_node as Label).text = date_text
	date_node.name = "Date"
	date_node.custom_minimum_size = Vector2(skin.num(&"list_date_w"), 0.0)
	line.add_child(date_node)
	_shown.append(PackedStringArray([str(rank), NumberFormat.score(row.score), tile_text, date_text]))
	_row_boxes.append(box)
	return box


## "5 Dec 2026" from "2026-12-05", in the skin's case.
func _date_text(skin: SkinData, date: String) -> String:
	var parts: PackedStringArray = date.split("-")
	if parts.size() != 3:
		return Copy.DASH
	return UiCopy.date_text(skin, int(parts[2]), int(parts[1]), int(parts[0]))


func layout_in(screen: Rect2, safe: Rect2, column: Rect2) -> void:
	super.layout_in(screen, safe, column)
	if _skin == null:
		return
	_fit_scores(column.size.x)


## Keeps a long score inside its slot: the column less the margins, the row's
## padding, the rank, the tile, the date and the gaps (never wider than the
## column, whatever the score).
func _fit_scores(column_width: float) -> void:
	var skin: SkinData = _skin
	var gap: float = skin.num(&"space_s")
	var pad: float = 0.0
	if not _row_boxes.is_empty():
		pad = UiParts.panel_padding(_row_boxes[0], &"HighScoreRow")
	var room: float = column_width - 2.0 * skin.num(&"board_margin") - pad - skin.num(&"list_rank_w") - MINI_TILE - skin.num(&"list_date_w") - 3.0 * gap
	for label: Label in _score_labels:
		UiParts.fit_label(skin, label, room, skin.font_size(&"body"))

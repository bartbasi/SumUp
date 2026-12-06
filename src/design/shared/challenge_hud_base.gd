extends SkinChallengeHud
## What the three challenge HUDs share (DESIGN_SYSTEM.md 15.6): the texts, the
## numbers behind them, the score label and its fit, the pause button and the
## progress share. Each skin extends this, lays out its own parts in _layout()
## and draws them in _draw().
##
## Nothing here takes input but the pause button.

const UiCopy: GDScript = preload("res://src/design/shared/ui_copy.gd")
const FontMetrics: GDScript = preload("res://src/design/shared/font_metrics.gd")

## The moves left that show in the accent color: the last three (15.6).
const LAST_MOVES: int = 3

var _skin: SkinData = null
var _pause: Control = null
var _score: Label = null
var _title_text: String = ""
var _reach_text: String = ""
var _caption_text: String = ""
var _moves_text: String = "0"
var _score_text: String = "0"
var _stop: int = 1
var _count: int = 30
var _total_moves: int = 0
var _moves_left: int = 0
var _target: BigNum = BigNum.zero()
var _score_value: BigNum = BigNum.zero()
var _context: String = ""
var _highlight: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(skin: SkinData) -> void:
	_skin = skin
	if _pause == null:
		_pause = _make_pause()
		_pause.name = "Pause"
		_pause.connect(&"tapped", _on_pause_tapped)
		add_child(_pause)
		_score = Label.new()
		_score.name = "Score"
		_score.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_score)
		_make_parts()
	_pause.call(&"setup", skin)
	_score.add_theme_font_override(&"font", skin.font(&"display"))
	_score.add_theme_color_override(&"font_color", skin.color(&"ink"))
	_score.text = _score_text
	_texts()
	_on_setup()
	_layout()


func set_challenge(stop: int, count: int, moves: int, target: BigNum) -> void:
	_stop = stop
	_count = count
	_total_moves = maxi(moves, 0)
	_moves_left = _total_moves
	_target = target if target != null else BigNum.zero()
	_score_value = BigNum.zero()
	_texts()
	_score_text = NumberFormat.score(_score_value)
	_score.text = _score_text
	_layout()


func set_progress(score: BigNum, moves_left: int) -> void:
	_score_value = score if score != null else BigNum.zero()
	_moves_left = maxi(moves_left, 0)
	_texts()
	_score_text = NumberFormat.score(_score_value)
	_score.text = _score_text
	_layout()


func set_context(text: String, highlight: bool) -> void:
	if not _has_context():
		return
	_context = _skin.cased(&"label", text) if _skin != null else text
	_highlight = highlight
	_layout()


func preview_slot() -> Control:
	return null


func score_label() -> Label:
	return _score


func preferred_height() -> float:
	return _skin.num(&"challenge_hud_height") if _skin != null else 0.0


## The texts as the HUD shows them: the title, the target line, the moves left
## as a number, and the moves caption. For tests and screens' accessibility.
func shown_texts() -> PackedStringArray:
	return PackedStringArray([_title_text, _reach_text, _moves_text, _caption_text])


## The score text shown now. For tests.
func score_text() -> String:
	return _score_text


## The share of the target reached, 0 to 1.
func progress_share() -> float:
	if _target.is_zero():
		return 0.0
	if _score_value.compare(_target) >= 0:
		return 1.0
	if not _target.fits_int() or not _score_value.fits_int():
		return 0.0
	return clampf(float(_score_value.to_int()) / float(_target.to_int()), 0.0, 1.0)


## Whether the moves left are among the last three, which show in the accent.
func last_moves() -> bool:
	return _moves_left <= LAST_MOVES


# Hooks each skin gives.

## The skin's pause button (a PressButton with a setup(skin) method).
func _make_pause() -> Control:
	return null


## Called once, after the pause button and the score label exist: makes the
## skin's own parts.
func _make_parts() -> void:
	pass


## Called by setup() after the shared parts, for the skin's tokens.
func _on_setup() -> void:
	pass


## Whether the skin has a context row (Slate).
func _has_context() -> bool:
	return false


## Lays out the skin's parts from this control's rect. Ends with queue_redraw().
func _layout() -> void:
	pass


func _texts() -> void:
	_moves_text = str(_moves_left)
	if _skin != null:
		_title_text = UiCopy.challenge_title(_skin, _stop, _count)
		_reach_text = UiCopy.reach(_skin, _target)
		_caption_text = UiCopy.moves_caption(_skin)


# Helpers.

func _on_pause_tapped() -> void:
	pause_pressed.emit()


## The score's font size for a slot this wide: the display size, shrunk until
## it fits, never below display_fit_min unless the text still does not fit,
## then shrunk further (the QA6-10 rule of the run HUD).
func _fit_score_size(text: String, slot_width: float) -> int:
	var fitted: int = _skin.font_size(&"display")
	if slot_width <= 0.0:
		return fitted
	fitted = _skin.score_font_size(text, slot_width)
	var display: Font = _skin.font(&"display")
	var width: float = display.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
	if width <= slot_width:
		return fitted
	fitted = maxi(floori(float(fitted) * slot_width / width), 1)
	width = display.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
	while width > slot_width and fitted > 1:
		fitted -= 1
		width = display.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
	return fitted


## Puts the score label at the font size that fits slot (a rect), its digits
## centered on the vertical middle of slot (cap height), and aligned as asked.
func _place_score(slot: Rect2, alignment: HorizontalAlignment) -> void:
	var fitted: int = _fit_score_size(_score_text, slot.size.x)
	var baseline: float = slot.get_center().y + FontMetrics.CAP_HEIGHT * float(fitted) * 0.5
	_apply_score(fitted, slot.position.x, slot.size.x, baseline, alignment)


## Puts the score label at the font size that fits width, on baseline.
func _place_score_on(x: float, width: float, baseline: float, alignment: HorizontalAlignment) -> void:
	_apply_score(_fit_score_size(_score_text, width), x, width, baseline, alignment)


func _apply_score(fitted: int, x: float, width: float, baseline: float, alignment: HorizontalAlignment) -> void:
	var display: Font = _skin.font(&"display")
	_score.add_theme_font_size_override(&"font_size", fitted)
	_score.horizontal_alignment = alignment
	_score.position = Vector2(x, baseline - display.get_ascent(fitted))
	_score.size = Vector2(maxf(width, 0.0), display.get_height(fitted))


## The baseline that centers a line of font at size on the y of a middle line.
static func _centered_baseline(font: Font, font_size: int, middle: float) -> float:
	return middle + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5


func _text_width(font: Font, text: String, font_size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_POST_ENTER_TREE:
		_layout()

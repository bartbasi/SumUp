extends "res://src/design/shared/challenge_hud_base.gd"
## Slate's challenge HUD (DESIGN_SYSTEM.md 15.6), left aligned, at least
## challenge_hud_height tall, laid out from its own rect:
## - the caption line: "CHALLENGE 7 OF 30" in the label role,
##   ink_muted, from board_margin. While dragging, set_context() puts the chain
##   text in its place (ink; a hint highlighted on a badge bar), as the run
##   HUD's context row does. The pause icon is at the top right, no container;
## - the score at display size from board_margin, its digits space_xs under
##   the caption line, fitted to the width left of the pause button;
## - at the bottom, the moves row, hint_height tall, with a progress rule above
##   it (a line track, an accent fill as long as the share of the target):
##   "MOVES LEFT" in the label role ink_muted, the number in the title role
##   (ink, or accent for the last three moves), and at the right the merge
##   preview slot, a hint_height square (preview_slot()), with the target
##   "REACH 150,000" in the body role (ink) just left of the slot.
## Text pairs: ink and ink_muted on bg, accent on bg, badge_ink on badge.

const PauseButton: GDScript = preload("res://src/design/slate/slate_pause_button.gd")

var _slot: Control = null
var _caption_origin: Vector2 = Vector2.ZERO
var _caption_size: Vector2 = Vector2.ZERO
var _row_rect: Rect2 = Rect2()
var _rule_track: Rect2 = Rect2()
var _rule_fill: Rect2 = Rect2()
var _moves_caption_origin: Vector2 = Vector2.ZERO
var _moves_origin: Vector2 = Vector2.ZERO
var _reach_origin: Vector2 = Vector2.ZERO
var _reach_px: int = 0


func _make_pause() -> Control:
	return PauseButton.new()


func _make_parts() -> void:
	_slot = Control.new()
	_slot.name = "PreviewSlot"
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slot)


func _has_context() -> bool:
	return true


func preview_slot() -> Control:
	return _slot


## The context text as shown, cased. For tests.
func context_text() -> String:
	return _context


## The line the caption row shows now: the context while there is one, else the
## title and the target. For tests.
func caption_line() -> String:
	if not _context.is_empty():
		return _context
	return _title_text


func _layout() -> void:
	if _skin == null or _pause == null:
		return
	var margin: float = _skin.num(&"board_margin")
	var touch: float = _skin.num(&"touch_min")
	var icon: float = _skin.num(&"icon_hud")
	var row: float = _skin.num(&"hint_height")
	var gap: float = _skin.num(&"space_xs")
	var label: Font = _skin.font(&"label")
	var label_px: int = _skin.font_size(&"label")
	_pause.position = Vector2(size.x - margin - (touch + icon) * 0.5, 0.0)
	_pause.size = Vector2(touch, touch)

	# The caption line.
	_caption_origin = Vector2(margin, label.get_ascent(label_px))
	_caption_size = Vector2(_pause.position.x - margin, label.get_height(label_px))

	# The score: digits start space_xs under the caption line.
	var display_px: int = _skin.font_size(&"display")
	var baseline: float = label.get_height(label_px) + gap + FontMetrics.CAP_HEIGHT * float(display_px)
	var slot_w: float = _pause.position.x - margin - _skin.num(&"space_s")
	_place_score_on(margin, slot_w, baseline, HORIZONTAL_ALIGNMENT_LEFT)

	# The moves row at the bottom, the progress rule right above it.
	var row_top: float = maxf(size.y - row, baseline)
	_row_rect = Rect2(0.0, row_top, size.x, row)
	var thin: float = _skin.num(&"map_line")
	var thick: float = _skin.num(&"map_line_lit")
	var width: float = size.x - margin * 2.0
	_rule_track = Rect2(margin, row_top - thin, width, thin)
	_rule_fill = Rect2(margin, row_top - thick, width * progress_share(), thick)
	_slot.position = Vector2(size.x - margin - row, row_top)
	_slot.size = Vector2(row, row)
	var middle: float = row_top + row * 0.5
	var title_px: int = _skin.font_size(&"title")
	_moves_caption_origin = Vector2(margin, _centered_baseline(label, label_px, middle))
	var caption_w: float = _text_width(label, _caption_text, label_px)
	_moves_origin = Vector2(margin + caption_w + _skin.num(&"space_s"), middle + FontMetrics.CAP_HEIGHT * float(title_px) * 0.5)
	# The target in the body role at the right of the row, left of the preview slot.
	var body: Font = _skin.font(&"body")
	_reach_px = _skin.font_size(&"body")
	var room: float = _slot.position.x - _skin.num(&"space_s") - (_moves_origin.x + _text_width(_skin.font(&"title"), _moves_text, title_px) + _skin.num(&"space_m"))
	while _reach_px > label_px and _text_width(body, _reach_text, _reach_px) > room:
		_reach_px -= 1
	var reach_w: float = _text_width(body, _reach_text, _reach_px)
	_reach_origin = Vector2(_slot.position.x - _skin.num(&"space_s") - reach_w, _centered_baseline(body, _reach_px, middle))
	queue_redraw()


func _draw() -> void:
	if _skin == null:
		return
	var label: Font = _skin.font(&"label")
	var label_px: int = _skin.font_size(&"label")
	var ink: Color = _skin.color(&"ink")
	var muted: Color = _skin.color(&"ink_muted")
	if _context.is_empty():
		draw_string(label, _caption_origin, _title_text, HORIZONTAL_ALIGNMENT_LEFT, _caption_size.x, label_px, muted)
	elif _highlight:
		draw_rect(Rect2(0.0, 0.0, _caption_origin.x + _caption_size.x, _caption_size.y), _skin.color(&"badge"))
		draw_string(label, _caption_origin, _context, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_px, _skin.color(&"badge_ink"))
	else:
		draw_string(label, _caption_origin, _context, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_px, ink)
	draw_rect(_rule_track, _skin.color(&"line"))
	if _rule_fill.size.x > 0.0:
		draw_rect(_rule_fill, _skin.color(&"accent"))
	draw_string(label, _moves_caption_origin, _caption_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_px, muted)
	draw_string(_skin.font(&"body"), _reach_origin, _reach_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _reach_px, ink)
	var moves_ink: Color = _skin.color(&"accent") if last_moves() else ink
	draw_string(_skin.font(&"title"), _moves_origin, _moves_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _skin.font_size(&"title"), moves_ink)

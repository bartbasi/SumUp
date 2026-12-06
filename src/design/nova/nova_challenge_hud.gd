extends "res://src/design/shared/challenge_hud_base.gd"
## Nova's challenge HUD (DESIGN_SYSTEM.md 15.6), no containers, at least
## challenge_hud_height tall, laid out from its own rect:
## - the top row: the status line "challenge 7 of 30" in the
##   label role, ink_muted, centered at the very top (the score has no room
##   beside the rings), and the moves as a small ring at the left margin (hud_ring wide,
##   a faint ring in line with an arc of the moves left in ink, or accent for
##   the last three, the number inside it in the body role), the pause ring at
##   the right margin as on the run HUD;
## - the score centered in the display role in a slot kept clear of both rings,
##   shrunk if it must to stay under the status line;
## - under it the target "reach 150,000" in the body role, ink_muted, and a thin progress line: a faint track in line and a rounded accent
##   fill as long as the share of the target reached.
## The moves ring carries the caption "moves" under it (label role, ink_muted).
## Nova shows the merge preview on the board, so it has no preview slot.
## Text pairs: ink, ink_muted and accent on bg_glow.

const PauseButton: GDScript = preload("res://src/design/nova/nova_pause_button.gd")
const ThemeKit: GDScript = preload("res://src/design/shared/theme_kit.gd")

## Points of the moves ring's arcs.
const ARC_POINTS: int = 48

var _track: StyleBoxFlat = null
var _fill: StyleBoxFlat = null
var _ring_center: Vector2 = Vector2.ZERO
var _ring_radius: float = 0.0
var _status_origin: Vector2 = Vector2.ZERO
var _status_text: String = ""
var _caption_origin: Vector2 = Vector2.ZERO
var _reach_origin: Vector2 = Vector2.ZERO
var _number_origin: Vector2 = Vector2.ZERO
var _track_rect: Rect2 = Rect2()
var _fill_rect: Rect2 = Rect2()


func _make_pause() -> Control:
	return PauseButton.new()


func _on_setup() -> void:
	var thin: float = _skin.num(&"map_line")
	_track = ThemeKit.box(_skin.color(&"line"), thin * 0.5)
	_fill = ThemeKit.box(_skin.color(&"accent"), thin * 0.5)


## The status line as shown. For tests.
func status_text() -> String:
	return _status_text


func _layout() -> void:
	if _skin == null or _pause == null:
		return
	var margin: float = _skin.num(&"board_margin")
	var touch: float = _skin.num(&"touch_min")
	var ring: float = _skin.num(&"hud_ring")
	var gap: float = _skin.num(&"space_xs")
	var body: Font = _skin.font(&"body")
	var body_px: int = _skin.font_size(&"body")
	var label: Font = _skin.font(&"label")
	var label_px: int = _skin.font_size(&"label")
	_pause.position = Vector2(size.x - margin - (touch + ring) * 0.5, 0.0)
	_pause.size = Vector2(touch, touch)

	# The moves ring at the left margin, on the pause ring's middle line.
	_ring_radius = ring * 0.5
	_ring_center = Vector2(margin + _ring_radius, touch * 0.5)
	_number_origin = Vector2(_ring_center.x - _text_width(body, _moves_text, body_px) * 0.5, _centered_baseline(body, body_px, _ring_center.y))

	# The status line, centered between the rings.
	_status_text = _title_text
	var line_w: float = _text_width(label, _status_text, label_px)
	_status_origin = Vector2((size.x - line_w) * 0.5, label.get_ascent(label_px) + gap)

	# The progress line at the bottom, the score above it with its comma tail.
	var thin: float = _skin.num(&"map_line")
	var line_y: float = size.y - _skin.num(&"space_s") - thin
	var width: float = size.x - margin * 2.0
	_track_rect = Rect2(margin, line_y, width, thin)
	_fill_rect = Rect2(margin, line_y, maxf(width * progress_share(), thin), thin)
	# The target in the body role just above the progress line, then the score,
	# shrunk if it must so its digits stay under the status line.
	var reach_base: float = line_y - gap
	_reach_origin = Vector2((size.x - _text_width(body, _reach_text, body_px)) * 0.5, reach_base)
	var reach_top: float = reach_base - FontMetrics.CAP_HEIGHT * float(body_px)
	var status_bottom: float = label.get_ascent(label_px) + gap + label.get_descent(label_px)
	var room_h: float = reach_top - gap * 2.0 - status_bottom
	var height_px: int = maxi(floori(room_h / (FontMetrics.CAP_HEIGHT + FontMetrics.COMMA_DEPTH)), 1)
	var clear: float = margin + ring + gap
	var slot_w: float = size.x - clear * 2.0
	var fitted: int = mini(_fit_score_size(_score_text, slot_w), height_px)
	var baseline: float = reach_top - gap - FontMetrics.COMMA_DEPTH * float(fitted)
	_apply_score(fitted, clear, slot_w, baseline, HORIZONTAL_ALIGNMENT_CENTER)
	# The moves caption under the ring.
	_caption_origin = Vector2(_ring_center.x - _text_width(label, _caption_text, label_px) * 0.5, _ring_center.y + _ring_radius + gap + label.get_ascent(label_px))
	queue_redraw()


func _draw() -> void:
	if _skin == null:
		return
	var ring_w: float = _skin.num(&"ring_width")
	var ink: Color = _skin.color(&"ink")
	var tone: Color = _skin.color(&"accent") if last_moves() else ink
	draw_circle(_ring_center, _ring_radius - ring_w * 0.5, _skin.color(&"line"), false, ring_w, true)
	if _total_moves > 0 and _moves_left > 0:
		var share: float = minf(float(_moves_left) / float(_total_moves), 1.0)
		draw_arc(_ring_center, _ring_radius - ring_w * 0.5, -PI * 0.5, -PI * 0.5 + TAU * share, ARC_POINTS, tone, ring_w, true)
	draw_string(_skin.font(&"body"), _number_origin, _moves_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _skin.font_size(&"body"), tone)
	draw_string(_skin.font(&"label"), _status_origin, _status_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _skin.font_size(&"label"), _skin.color(&"ink_muted"))
	draw_string(_skin.font(&"label"), _caption_origin, _caption_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _skin.font_size(&"label"), _skin.color(&"ink_muted"))
	draw_string(_skin.font(&"body"), _reach_origin, _reach_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _skin.font_size(&"body"), _skin.color(&"ink_muted"))
	draw_style_box(_track, _track_rect)
	if progress_share() > 0.0:
		draw_style_box(_fill, _fill_rect)

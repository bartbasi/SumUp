extends "res://src/design/shared/challenge_hud_base.gd"
## Gumdrop's challenge HUD (DESIGN_SYSTEM.md 15.6), laid out from its own rect
## (the content column), at least challenge_hud_height tall:
## - the top row like the run HUD's: the round pause button on the left, then
##   the title pill ("Challenge 7 of 30", body role, ink on surface) and, at
##   the right margin, the Moves pill ("Moves" in the label role ink_muted and
##   the number in the body role, ink, or accent for the last three moves);
## - the score centered in the display role, in the free space between the top
##   row and the target pill;
## - at the bottom, the target pill, full width: "Reach 150,000" in the body
##   role (ink on surface) and under it a thin progress bar in accent, as long
##   as the share of the target reached.
## Candy pills: surface with a surface_lip lip, like the run HUD's. Gumdrop
## shows the merge preview on the board, so it has no preview slot.
## Text pairs: ink and ink_muted on surface, accent on surface.

const Candy: GDScript = preload("res://src/design/gumdrop/gumdrop_candy.gd")
const PauseButton: GDScript = preload("res://src/design/gumdrop/gumdrop_pause_button.gd")
const ThemeKit: GDScript = preload("res://src/design/shared/theme_kit.gd")

var _pill: StyleBoxFlat = null
var _track: StyleBoxFlat = null
var _fill: StyleBoxFlat = null
var _title_rect: Rect2 = Rect2()
var _moves_rect: Rect2 = Rect2()
var _target_rect: Rect2 = Rect2()
var _bar_rect: Rect2 = Rect2()
var _title_origin: Vector2 = Vector2.ZERO
var _caption_origin: Vector2 = Vector2.ZERO
var _number_origin: Vector2 = Vector2.ZERO
var _reach_origin: Vector2 = Vector2.ZERO


func _make_pause() -> Control:
	return PauseButton.new()


func _on_setup() -> void:
	_pill = Candy.raised(_skin.color(&"surface"), _skin.color(&"surface_lip"), _skin.num(&"pill_radius"), _skin.num(&"button_lip"))
	var bar_radius: float = _skin.num(&"space_xs") * 0.5
	_track = ThemeKit.box(_skin.color(&"line"), bar_radius)
	_fill = ThemeKit.box(_skin.color(&"accent"), bar_radius)


## The pills' rects (title, moves, target), local. For tests.
func pill_rects() -> Array[Rect2]:
	return [_title_rect, _moves_rect, _target_rect]


func _layout() -> void:
	if _skin == null or _pause == null:
		return
	var margin: float = _skin.num(&"board_margin")
	var face: float = _skin.num(&"hud_button_face")
	var touch: float = _skin.num(&"touch_min")
	var lip: float = _skin.num(&"button_lip")
	var pad: float = _skin.num(&"space_s")
	var gap: float = _skin.num(&"space_xs")
	var pill_h: float = _skin.num(&"pill_height")
	var body: Font = _skin.font(&"body")
	var body_px: int = _skin.font_size(&"body")
	var label: Font = _skin.font(&"label")
	var label_px: int = _skin.font_size(&"label")
	_pause.position = Vector2(margin + face * 0.5 - touch * 0.5, 0.0)
	_pause.size = Vector2(touch, touch)

	# The top row: pills centered on the pause face, texts on one baseline.
	var pill_face: float = pill_h - lip
	var pill_top: float = face * 0.5 - pill_face * 0.5
	var baseline: float = _centered_baseline(body, body_px, pill_top + pill_face * 0.5)
	var title_x: float = maxf(margin + face + pad, _pause.position.x + touch)
	var title_w: float = pad * 2.0 + _text_width(body, _title_text, body_px)
	_title_rect = Rect2(title_x, pill_top, title_w, pill_h)
	_title_origin = Vector2(title_x + pad, baseline)
	var caption_w: float = _text_width(label, _caption_text, label_px)
	var number_w: float = _text_width(body, _moves_text, body_px)
	var moves_w: float = pad + caption_w + gap + number_w + pad
	_moves_rect = Rect2(size.x - margin - moves_w, pill_top, moves_w, pill_h)
	_caption_origin = Vector2(_moves_rect.position.x + pad, baseline)
	_number_origin = Vector2(_caption_origin.x + caption_w + gap, baseline)

	# The target pill at the bottom, its progress bar under the text.
	var target_y: float = maxf(size.y - pad - pill_h, pill_top + pill_h)
	_target_rect = Rect2(margin, target_y, size.x - margin * 2.0, pill_h)
	var bar_h: float = gap
	var bar_y: float = target_y + pill_face - gap - bar_h
	var bar_w: float = _target_rect.size.x - pad * 2.0
	_bar_rect = Rect2(margin + pad, bar_y, bar_w, bar_h)
	var text_middle: float = target_y + (bar_y - gap - target_y) * 0.5
	_reach_origin = Vector2(margin + (_target_rect.size.x - _text_width(body, _reach_text, body_px)) * 0.5, _centered_baseline(body, body_px, text_middle))

	# The score, centered in what is left between the two rows.
	var free_top: float = pill_top + pill_h + gap
	var free_bottom: float = target_y - gap
	_place_score(Rect2(margin, free_top, size.x - margin * 2.0, maxf(free_bottom - free_top, 0.0)), HORIZONTAL_ALIGNMENT_CENTER)
	queue_redraw()


func _draw() -> void:
	if _skin == null:
		return
	var ink: Color = _skin.color(&"ink")
	var body: Font = _skin.font(&"body")
	var body_px: int = _skin.font_size(&"body")
	draw_style_box(_pill, _title_rect)
	draw_string(body, _title_origin, _title_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, body_px, ink)
	draw_style_box(_pill, _moves_rect)
	draw_string(_skin.font(&"label"), _caption_origin, _caption_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _skin.font_size(&"label"), _skin.color(&"ink_muted"))
	var moves_ink: Color = _skin.color(&"accent") if last_moves() else ink
	draw_string(body, _number_origin, _moves_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, body_px, moves_ink)
	draw_style_box(_pill, _target_rect)
	draw_string(body, _reach_origin, _reach_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, body_px, ink)
	draw_style_box(_track, _bar_rect)
	var share: float = progress_share()
	if share > 0.0:
		draw_style_box(_fill, Rect2(_bar_rect.position, Vector2(maxf(_bar_rect.size.x * share, _bar_rect.size.y), _bar_rect.size.y)))

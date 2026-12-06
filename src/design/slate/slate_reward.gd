extends "res://src/design/shared/reward_base.gd"
## Slate's reward lane (DESIGN_SYSTEM.md 15.4): the middle of the context row
## while dragging, reward_lane_left from the content's left edge and
## reward_lane_right from its right edge (the "CHAIN n" text and the preview
## slot stay free), the word on the first line and the marks on the second.
## After the lift, and on the challenge screen, it is one line over the whole
## row, left aligned inside reward_lane_pad. Level 1 is plain paper text on
## the backdrop (reward_1). From level 2 a flat bar in the level color sits
## behind the text, at least lane_fill high (more when the text needs it) and
## never taller than the lane, and the text turns ink_dark. Square, flat, no
## shadow: the pop is a cut.

const SlateIcon: GDScript = preload("res://src/design/slate/slate_icon.gd")


func _word_role() -> StringName:
	return &"label"


func _star_def() -> Dictionary:
	return SlateIcon.STAR


func _two_line_allowed() -> bool:
	return true


func _centered() -> bool:
	return false


func _lane_base(lifted: bool) -> Rect2:
	var hud: Rect2 = _hud_local()
	var margin: float = _skin.num(&"board_margin")
	var height: float = _skin.num(&"reward_lane_height")
	var top: float = hud.end.y - height - _skin.num(&"reward_lane_top")
	if _band:
		top = hud.position.y + (hud.size.y - height) * 0.5
	var left: float = hud.position.x + margin
	var width: float = hud.size.x - margin * 2.0
	if not lifted:
		var inset_left: float = _skin.num(&"reward_lane_left")
		var inset_right: float = _skin.num(&"reward_lane_right")
		left += inset_left
		width -= inset_left + inset_right
	return Rect2(left, top, width, height)


func _lane_pad(lifted: bool) -> float:
	return _skin.num(&"reward_lane_pad") if lifted else _skin.num(&"space_s")


func _bar_height(level_now: int, needed: float) -> float:
	if level_now < 2:
		return 0.0
	var fill: float = float(_skin.motion_spec(LEVEL_MOTIONS[level_now - 1]).get("lane_fill", 0.0))
	if fill <= 0.0:
		return 0.0
	return minf(maxf(fill, needed + _skin.num(&"space_xs") * 2.0), _skin.num(&"reward_lane_height"))


func _ink(level_now: int) -> Color:
	if level_now < 2:
		return _skin.color(&"reward_1")
	return _skin.color(&"ink_dark")


func _paint_lane(_lane_rect: Rect2, bar: Rect2, alpha: float) -> void:
	if bar.size.y <= 0.0:
		return
	draw_rect(bar, Color(_skin.color(LEVEL_COLORS[_shown_level() - 1]), alpha))

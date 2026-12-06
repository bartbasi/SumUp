extends "res://src/design/shared/map_base.gd"
## Slate's challenge map (DESIGN_SYSTEM.md 15.8): flat square stops on a thin
## rule. A stop is a square with a line outline: beaten filled in lit (number
## ink_dark), open in surface_raised, locked in surface with disabled_ink,
## next in surface_raised with a thick accent outline and a badge bar tag
## (badge_ink on badge). The path is a thin line, the lit part a thicker one in
## lit. The light is a quick fade of the fill.

const SlateIcon: GDScript = preload("res://src/design/slate/slate_icon.gd")


func _make_icon() -> SkinIcon:
	return SlateIcon.new()


func _number_color(state: int) -> Color:
	match state:
		BEATEN:
			return _skin.color(&"ink_dark")
		LOCKED:
			return _skin.color(&"disabled_ink")
	return _skin.color(&"ink")


func _draw_path() -> void:
	if _path_all.size() < 2:
		return
	draw_polyline(_path_all, _skin.color(&"line"), _skin.num(&"map_line"), true)
	if _path_lit.size() >= 2:
		draw_polyline(_path_lit, _skin.color(&"lit"), _skin.num(&"map_line_lit"), true)


func _draw_face(center: Vector2, side: float, state: int, _glow: float) -> void:
	var rect: Rect2 = Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))
	var face: Color = _skin.color(&"surface_raised")
	match state:
		BEATEN:
			face = _skin.color(&"lit")
		LOCKED:
			face = _skin.color(&"surface")
	if state == BEATEN and _light < 1.0 and _is_lighting(center):
		face = _skin.color(&"surface_raised").lerp(face, _light)
	draw_rect(rect, face)
	var line: float = _skin.num(&"hairline")
	if state == NEXT:
		draw_rect(rect.grow(-_skin.num(&"focus_width") * 0.5), _skin.color(&"accent"), false, _skin.num(&"focus_width"))
	elif state != BEATEN:
		draw_rect(rect.grow(-line * 0.5), _skin.color(&"line"), false, line)


func _is_lighting(center: Vector2) -> bool:
	return _light_stop > 0 and _centers[_light_stop - 1].is_equal_approx(center)

extends "res://src/design/shared/map_base.gd"
## Gumdrop's challenge map (DESIGN_SYSTEM.md 15.8): round candy stops on a fat
## rope. A stop is a disc with a darker lip along its bottom edge, like the
## raised buttons: beaten in lit (lip surface_lip), open in surface_raised,
## locked flat in surface, next in surface_raised with an accent ring and a
## badge pill tag. The light that turns a stop on pops its scale to the peak
## (back out). Numbers: ink_dark on lit, ink on surface_raised, disabled_ink on
## surface (listed pairs).

const GumdropIcon: GDScript = preload("res://src/design/gumdrop/gumdrop_icon.gd")
const Candy: GDScript = preload("res://src/design/gumdrop/gumdrop_candy.gd")

var _tag_box: StyleBoxFlat = null


func _make_icon() -> SkinIcon:
	return GumdropIcon.new()


func _on_setup() -> void:
	_tag_box = Candy.badge(_skin, _skin.font(&"label").get_height(_skin.font_size(&"label")) + _skin.num(&"space_xs"))


func _face_lip() -> float:
	return _skin.num(&"button_lip")


func _number_color(state: int) -> Color:
	match state:
		BEATEN:
			return _skin.color(&"ink_dark")
		LOCKED:
			return _skin.color(&"disabled_ink")
	return _skin.color(&"ink")


func _light_scale(t: float) -> float:
	var peak: float = float(_skin.motion_spec(&"map_light").get("peak_scale", 1.0))
	# Up to the peak and back: 0 and 1 are both rest.
	return 1.0 + (peak - 1.0) * sin(clampf(t, 0.0, 1.0) * PI)


func _draw_path() -> void:
	if _path_all.size() < 2:
		return
	draw_polyline(_path_all, _skin.color(&"line"), _skin.num(&"map_line"), true)
	if _path_lit.size() >= 2:
		draw_polyline(_path_lit, _skin.color(&"lit"), _skin.num(&"map_line_lit"), true)


func _draw_face(center: Vector2, side: float, state: int, _glow: float) -> void:
	var radius: float = side * 0.5
	var lip: float = _skin.num(&"button_lip")
	var face: Color = _skin.color(&"surface_raised")
	var lip_color: Color = _skin.color(&"surface_lip")
	match state:
		BEATEN:
			face = _skin.color(&"lit")
		LOCKED:
			face = _skin.color(&"surface")
			lip = 0.0
	if lip > 0.0:
		draw_circle(center + Vector2(0.0, lip), radius, lip_color, true, -1.0, true)
	draw_circle(center, radius, face, true, -1.0, true)
	if state == NEXT:
		var width: float = _skin.num(&"focus_width")
		draw_circle(center, radius - width * 0.5, _skin.color(&"accent"), false, width, true)


func _draw_tag_box(rect: Rect2) -> void:
	draw_style_box(_tag_box, rect)

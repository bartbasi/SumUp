extends "res://src/design/shared/map_base.gd"
## Nova's challenge map (DESIGN_SYSTEM.md 15.8): ring stops on a thin glowing
## line, no containers. A stop is a ring in line: beaten filled in lit (number
## ink_dark), open a ring in ink with a surface_raised center, locked a faint
## ring on a surface disc with disabled_ink, next scaled with an accent ring and a badge tag. The
## light that turns a stop on is a glow that swells to map_light's peak_glow and
## fades (a ring halo in lit).

const NovaIcon: GDScript = preload("res://src/design/nova/nova_icon.gd")
const HALO_STEPS: int = 4


func _make_icon() -> SkinIcon:
	return NovaIcon.new()


func _number_color(state: int) -> Color:
	match state:
		BEATEN:
			return _skin.color(&"ink_dark")
		LOCKED:
			return _skin.color(&"disabled_ink")
	return _skin.color(&"ink")


func _light_glow(t: float) -> float:
	var peak: float = float(_skin.motion_spec(&"map_light").get("peak_glow", 1.0))
	return peak * sin(clampf(t, 0.0, 1.0) * PI)


func _draw_path() -> void:
	if _path_all.size() < 2:
		return
	draw_polyline(_path_all, _skin.color(&"line"), _skin.num(&"map_line"), true)
	if _path_lit.size() >= 2:
		draw_polyline(_path_lit, _skin.color(&"lit"), _skin.num(&"map_line_lit"), true)


func _draw_face(center: Vector2, side: float, state: int, glow: float) -> void:
	var radius: float = side * 0.5
	var width: float = _skin.num(&"ring_width")
	if glow > 0.0:
		var halo: Color = _skin.color(&"lit")
		for step: int in HALO_STEPS:
			var share: float = float(step + 1) / float(HALO_STEPS)
			halo.a = 0.22 * glow / 1.8 * (1.0 - share * 0.7)
			draw_circle(center, radius * (1.0 + 0.5 * share * glow / 1.8), halo, true, -1.0, true)
	match state:
		BEATEN:
			draw_circle(center, radius, _skin.color(&"lit"), true, -1.0, true)
		LOCKED:
			draw_circle(center, radius, _skin.color(&"surface"), true, -1.0, true)
			draw_circle(center, radius - width * 0.5, _skin.color(&"line"), false, width, true)
		NEXT:
			draw_circle(center, radius, _skin.color(&"surface_raised"), true, -1.0, true)
			draw_circle(center, radius - width, _skin.color(&"accent"), false, width * 1.5, true)
		_:
			draw_circle(center, radius, _skin.color(&"surface_raised"), true, -1.0, true)
			draw_circle(center, radius - width * 0.5, _skin.color(&"ink"), false, width, true)

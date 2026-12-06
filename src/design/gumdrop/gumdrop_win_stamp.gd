extends "res://src/design/shared/win_stamp_base.gd"
## Gumdrop's win stamp (DESIGN_SYSTEM.md 15.7): a candy disc in lit on a
## surface_lip lip with a fat ink_dark tick, popping in with an elastic out
## while 24 dots fly outward and 2 rings expand (win_pop). Dots alternate lit
## and accent and shrink as they travel; rings fade as they widen.

const GumdropIcon: GDScript = preload("res://src/design/gumdrop/gumdrop_icon.gd")


func _make_icon() -> SkinIcon:
	return GumdropIcon.new()


func _burst_total() -> float:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var rings: float = float(spec.get("rings", 0.0))
	return maxf(float(spec.get("dot_time", 0.0)), (rings - 1.0) * float(spec.get("ring_gap", 0.0)) + float(spec.get("ring_time", 0.0)))


func _paint_body(item: Control) -> void:
	var side: float = item.size.x
	var lip: float = _skin.num(&"button_lip")
	var radius: float = side * 0.5 - lip * 0.5
	var center: Vector2 = item.size * 0.5 - Vector2(0.0, lip * 0.5)
	item.draw_circle(center + Vector2(0.0, lip), radius, _skin.color(&"surface_lip"), true, -1.0, true)
	item.draw_circle(center, radius, _skin.color(&"lit"), true, -1.0, true)


func _draw_burst(time: float) -> void:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var center: Vector2 = size * 0.5
	var radius: float = size.x * 0.5
	var dots: int = int(spec.get("dots", 0.0))
	var dot_time: float = float(spec.get("dot_time", 0.0))
	var reach: float = float(spec.get("dot_reach", 1.0))
	var dot_size: float = float(spec.get("dot_size", 0.0)) * size.x
	var e: float = _eased(0.0, dot_time)
	var fade: float = _linear(0.0, dot_time)
	for i: int in dots:
		var angle: float = TAU * float(i) / float(maxi(dots, 1))
		var color: Color = _skin.color(&"lit") if i % 2 == 0 else _skin.color(&"accent")
		draw_circle(center + Vector2.from_angle(angle) * radius * lerpf(1.0, reach, e), dot_size * (1.0 - fade), color, true, -1.0, true)
	var rings: int = int(spec.get("rings", 0.0))
	var ring_reach: float = float(spec.get("ring_reach", 1.0))
	for i: int in rings:
		var delay: float = float(i) * float(spec.get("ring_gap", 0.0))
		var ring_time: float = float(spec.get("ring_time", 0.0))
		var p: float = _linear(delay, ring_time)
		if p <= 0.0 or p >= 1.0:
			continue
		var color: Color = _skin.color(&"lit")
		color.a = 1.0 - p
		var ring_radius: float = radius * lerpf(1.0, ring_reach, _eased(delay, ring_time))
		draw_circle(center, ring_radius, color, false, _skin.num(&"focus_width"), true)

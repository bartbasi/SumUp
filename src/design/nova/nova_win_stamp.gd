extends "res://src/design/shared/win_stamp_base.gd"
## Nova's win stamp (DESIGN_SYSTEM.md 15.7): a ring in lit around a lit tick,
## popping in with a sine out while 4 rings expand far and 32 sparks fly out
## (win_pop). Rings are thin accent lines that fade as they widen; sparks are
## short lit strokes that shorten as they travel.

const NovaIcon: GDScript = preload("res://src/design/nova/nova_icon.gd")


func _make_icon() -> SkinIcon:
	return NovaIcon.new()


func _tick_color() -> Color:
	return _skin.color(&"lit")


func _burst_total() -> float:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var rings: float = float(spec.get("rings", 0.0))
	return maxf(float(spec.get("spark_time", 0.0)), (rings - 1.0) * float(spec.get("ring_gap", 0.0)) + float(spec.get("ring_time", 0.0)))


func _paint_body(item: Control) -> void:
	var width: float = _skin.num(&"ring_width")
	var radius: float = item.size.x * 0.5 - width * 0.5
	item.draw_circle(item.size * 0.5, radius, _skin.color(&"lit"), false, width, true)


func _draw_burst(_time: float) -> void:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var center: Vector2 = size * 0.5
	var radius: float = size.x * 0.5
	var rings: int = int(spec.get("rings", 0.0))
	var ring_reach: float = float(spec.get("ring_reach", 1.0))
	var ring_time: float = float(spec.get("ring_time", 0.0))
	var width: float = _skin.num(&"ring_width")
	for i: int in rings:
		var delay: float = float(i) * float(spec.get("ring_gap", 0.0))
		var p: float = _linear(delay, ring_time)
		if p <= 0.0 or p >= 1.0:
			continue
		var color: Color = _skin.color(&"accent")
		color.a = 1.0 - p
		draw_circle(center, radius * lerpf(1.0, ring_reach, _eased(delay, ring_time)), color, false, width, true)
	var sparks: int = int(spec.get("sparks", 0.0))
	var spark_time: float = float(spec.get("spark_time", 0.0))
	var reach: float = float(spec.get("spark_reach", 1.0))
	var e: float = _eased(0.0, spark_time)
	var fade: float = _linear(0.0, spark_time)
	if sparks <= 0 or fade >= 1.0:
		return
	var color: Color = _skin.color(&"lit")
	color.a = 1.0 - fade
	var length: float = radius * 0.25 * (1.0 - fade)
	for i: int in sparks:
		# Every other spark flies farther, so the burst is not one ring.
		var angle: float = TAU * float(i) / float(sparks)
		var span: float = reach if i % 2 == 0 else lerpf(1.0, reach, 0.6)
		var dir: Vector2 = Vector2.from_angle(angle)
		var from: Vector2 = center + dir * radius * lerpf(1.0, span, e)
		draw_line(from, from + dir * length, color, width, true)

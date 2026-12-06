extends "res://src/design/shared/win_stamp_base.gd"
## Slate's win stamp (DESIGN_SYSTEM.md 15.7): a flat square in lit with an
## ink_dark tick, popping in with an expo out while 3 square frames grow from
## it and 2 rules run out to its sides (win_pop). Frames and rules fade as they
## go. Nothing bounces.

const SlateIcon: GDScript = preload("res://src/design/slate/slate_icon.gd")

## The stamp tick's stroke in px.
const TICK_STROKE: float = 6.0


func _make_icon() -> SkinIcon:
	return SlateIcon.new()


func _burst_total() -> float:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var frames: float = float(spec.get("frames", 0.0))
	return maxf(float(spec.get("rule_time", 0.0)), (frames - 1.0) * float(spec.get("frame_gap", 0.0)) + float(spec.get("frame_time", 0.0)))


func _icon_tick() -> bool:
	return false


func _paint_body(item: Control) -> void:
	item.draw_rect(Rect2(Vector2.ZERO, item.size), _skin.color(&"lit"))
	# The tick: half the stamp's side wide, a 6 px stroke, square ends.
	var half: float = item.size.x * 0.25
	var c: Vector2 = item.size * 0.5
	var points: PackedVector2Array = PackedVector2Array([c + Vector2(-half, 0.0), c + Vector2(-half * 0.333, half * 0.667), c + Vector2(half, -half * 0.667)])
	item.draw_polyline(points, _skin.color(&"ink_dark"), TICK_STROKE, false)


func _draw_burst(_time: float) -> void:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var center: Vector2 = size * 0.5
	var frames: int = int(spec.get("frames", 0.0))
	var reach: float = float(spec.get("frame_reach", 1.0))
	var frame_time: float = float(spec.get("frame_time", 0.0))
	var line: float = _skin.num(&"map_line_lit")
	for i: int in frames:
		var delay: float = float(i) * float(spec.get("frame_gap", 0.0))
		var p: float = _linear(delay, frame_time)
		if p <= 0.0 or p >= 1.0:
			continue
		var side: float = size.x * lerpf(1.0, reach, _eased(delay, frame_time))
		var color: Color = _skin.color(&"lit")
		color.a = 1.0 - p
		draw_rect(Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), color, false, line)
	var rules: int = int(spec.get("rules", 0.0))
	var rule_time: float = float(spec.get("rule_time", 0.0))
	var p_rule: float = _linear(0.0, rule_time)
	if p_rule > 0.0 and p_rule < 1.0:
		var run: float = size.x * 0.6 * _eased(0.0, rule_time)
		var color: Color = _skin.color(&"accent")
		color.a = 1.0 - p_rule
		for i: int in rules:
			var dir: float = -1.0 if i % 2 == 0 else 1.0
			var y: float = center.y
			var start: float = center.x + dir * (size.x * 0.5 + _skin.num(&"space_s"))
			draw_line(Vector2(start, y), Vector2(start + dir * run, y), color, line)

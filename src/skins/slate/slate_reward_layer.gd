extends "res://src/skins/common/reward_layer.gd"
## Slate's cut frames (DESIGN_SYSTEM.md 15.5): square frames grow from the
## result tile, rules cross the board, and at level 5 an edge frame lights the
## board. Hard and fast, quart out, nothing soft. The board part of level 4 and
## 5 also drops once and returns (the jolt, never an oscillation). Everything
## is _draw, with no particles.

## The edge frame rises in this long, then falls over the rest of edge_time.
const EDGE_RISE: float = 0.08
## The rules fade over the last share of their time.
const RULE_FADE_FROM: float = 0.6

var _color: Color = Color.WHITE
var _frame_count: int = 0
var _total: float = 0.0


func _build() -> void:
	_total = num("duration") + num("time_step") * float(extra_steps)
	_color = skin.color(StringName("reward_%d" % level))
	_frame_count = roundi(scaled(num("frames") + floorf(float(extra_steps) * num("frame_step"))))


## One drop of the board and one return, each jolt_time long (L4: it turns
## once, after 0.12 s).
func _step(local: float) -> void:
	var drop: float = (num("jolt") + num("jolt_step") * float(extra_steps)) * _intensity()
	var jolt_time: float = num("jolt_time")
	if drop <= 0.0 or jolt_time <= 0.0 or local <= 0.0 or local >= jolt_time * 2.0:
		return
	var amount: float = eased(local / jolt_time) if local < jolt_time else 1.0 - eased((local - jolt_time) / jolt_time)
	board_shift = Vector2(0.0, drop * amount)


func _draw_effect(local: float) -> void:
	var width: float = maxf(2.0, skin.num(&"chain_ring") * unit)
	_draw_rules(local, width)
	# Frames: square outlines growing from the result tile's edge, one after another.
	var frame_time: float = num("frame_time")
	if _frame_count > 0 and frame_time > 0.0:
		var gap: float = fitted_gap(num("frame_gap"), _frame_count, frame_time, _total)
		var reach: float = num("frame_reach") * side
		var tile: Rect2 = Rect2(result_center - Vector2(side, side) * 0.5, Vector2(side, side))
		for i: int in _frame_count:
			var progress: float = span(local, gap * float(i), frame_time)
			if progress <= 0.0 or progress >= 1.0:
				continue
			var color: Color = _color
			color.a = 1.0 - progress
			draw_rect(tile.grow(reach * eased(progress)), color, false, width)
	if num("edge") > 0.0:
		var edge_time: float = num("edge_time")
		var amount: float = envelope(local, 0.0, EDGE_RISE, edge_time - EDGE_RISE)
		if amount > 0.0:
			var color: Color = _color
			color.a = amount
			# Inside the board rect, so the edge never covers more than the board (L2).
			var edge_width: float = width * 2.0
			draw_rect(board_rect.grow(-edge_width * 0.5), color, false, edge_width)


## A thin rule through the result tile along its row, and its column from
## level 4, running to the board's edges from the tile.
func _draw_rules(local: float, width: float) -> void:
	var rules: int = int(num("rules"))
	var rule_time: float = num("rule_time")
	if rules <= 0 or rule_time <= 0.0:
		return
	var progress: float = span(local, 0.0, rule_time)
	if progress <= 0.0 or progress >= 1.0:
		return
	var reach: float = eased(progress)
	var color: Color = _color
	color.a = 1.0 - clampf((progress - RULE_FADE_FROM) / (1.0 - RULE_FADE_FROM), 0.0, 1.0)
	var thin: float = maxf(1.0, width * 0.5)
	var from_x: float = result_center.x - (result_center.x - board_rect.position.x) * reach
	var to_x: float = result_center.x + (board_rect.end.x - result_center.x) * reach
	draw_line(Vector2(from_x, result_center.y), Vector2(to_x, result_center.y), color, thin)
	if rules >= 2:
		var from_y: float = result_center.y - (result_center.y - board_rect.position.y) * reach
		var to_y: float = result_center.y + (board_rect.end.y - result_center.y) * reach
		draw_line(Vector2(result_center.x, from_y), Vector2(result_center.x, to_y), color, thin)

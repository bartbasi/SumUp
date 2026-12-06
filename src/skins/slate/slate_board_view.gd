extends "res://src/skins/common/common_board_view.gd"
## The Slate board (DESIGN_SYSTEM.md 5.7): flat tiles on the bare background,
## no tray. An empty cell shows a hairline frame. The chain is a straight
## paper line with a dark edge and square nodes, drawn node to node in one
## piece with no tail to the finger. No preview on the board: the HUD's
## context row shows it. Fast, exact motion: wipes and cuts, nothing bounces.
##
## Layers: back (empty frames), under (resting tiles' fills and frames),
## line, tiles (resting tiles' nodes, label plates and numbers; moving tiles
## whole), top (the press and selection brackets). So the order is fills,
## frames, line, nodes, label plates, numbers.

const SlateTilePainter: GDScript = preload("res://src/skins/slate/slate_tile_painter.gd")
## First reward level that shows corner brackets on the chain (pre_brackets).
const REWARD_BRACKETS_FROM: int = 3
const SlateRewardLayer: GDScript = preload("res://src/skins/slate/slate_reward_layer.gd")

var _tiles: SlateTilePainter = null
var _from_scale_y: float = 0.0
var _flash: float = 0.0
var _flash_cut: float = 0.0


func _make_painter() -> TilePainter:
	return SlateTilePainter.new() as TilePainter


func _setup_look() -> void:
	_tiles = _painter as SlateTilePainter
	_from_scale_y = MotionMath.extra(skin, &"spawn", "from_scale_y")
	_flash = MotionMath.extra(skin, &"merge_pop", "flash")
	_flash_cut = skin.num(&"flash_cut")


func _make_reward_layer() -> RewardLayer:
	return SlateRewardLayer.new() as RewardLayer


func _line_has_tail() -> bool:
	return false


func _travel_follows_path() -> bool:
	return false


func _line_cuts_on_merge() -> bool:
	return true


# Effects.

## Wipes down from the top edge.
func _spawn_frame(fx: TileFx, progress: float) -> void:
	fx.scale.y *= lerpf(_from_scale_y, 1.0, MotionMath.eased(skin, &"spawn", progress))
	fx.pivot = Vector2(0.0, -0.5)


## The result shows paper while the flash level is at least flash_cut, then
## cuts to its own color.
func _pop_frame(fx: TileFx, progress: float) -> void:
	var level: float = _flash * (1.0 - MotionMath.eased(skin, &"merge_pop", progress))
	if level >= _flash_cut:
		fx.flash = true
	fx.raise_layer(TileFx.LAYER_TOP)


## Wipes up to nothing, pivot at the top.
func _clear_frame(fx: TileFx, progress: float) -> void:
	fx.scale.y *= 1.0 - MotionMath.eased(skin, &"clear", progress)
	fx.pivot = Vector2(0.0, -0.5)


## A tile wiping in shows its empty frame behind it.
func _shows_empty(index: int) -> bool:
	var fx: TileFx = _fx[index]
	return _cells[index] <= 0 or fx.hidden or fx.offset != Vector2.ZERO or fx.scale.y < 1.0


## The top layer follows the chained tiles' fade while reward brackets show.
func _top_animates() -> bool:
	return _reward_level >= REWARD_BRACKETS_FROM and _chain_fade.is_moving()


# Tiles.

func _draw_item(tile: RID, under: RID, value: int, chain_amount: float, join: float, _press: float, _select: float, flash: bool, _glow: float, moving: bool) -> void:
	if moving:
		_tiles.draw_whole(tile, Transform2D.IDENTITY, value, flash, chain_amount, join)
		return
	_tiles.draw_body(under, Transform2D.IDENTITY, value, flash, chain_amount, join)
	_tiles.draw_marks(tile, Transform2D.IDENTITY, value, flash, chain_amount, join)


# Layers.

func _draw_layer(layer: int, item: CanvasItem) -> void:
	var canvas: RID = item.get_canvas_item()
	match layer:
		LAYER_BACK:
			for index: int in cell_count:
				if _empty_mask[index] != 0:
					_tiles.draw_empty(canvas, _rect_of(index))
		LAYER_LINE:
			_draw_line(item)
		LAYER_TOP:
			_draw_brackets(canvas)


## Press feedback and Swap's selection: corner brackets, plus the selected
## frame. They hold still.
func _draw_brackets(canvas: RID) -> void:
	_draw_reward_brackets(canvas)
	for index: int in cell_count:
		var press: float = _press_fade.value[index]
		var select: float = _select_fade.value[index]
		if press <= 0.0 and select <= 0.0:
			continue
		var rect: Rect2 = _rect_of(index)
		if select > 0.0:
			_tiles.draw_selected_frame(canvas, rect, select)
		_tiles.draw_brackets(canvas, rect, maxf(press, select))


## The reward's brackets on the chained tiles (DESIGN_SYSTEM.md 15.3): on the
## last tile from level 3 (pre_brackets 1), on every chained tile from level 4
## (2), with a second outer bracket at level 5 (pre_double).
func _draw_reward_brackets(canvas: RID) -> void:
	var level: int = _reward_level
	if level < REWARD_BRACKETS_FROM or _chain.is_empty():
		return
	var mode: int = roundi(_tiles.reward_extra(level, "pre_brackets"))
	if mode <= 0:
		return
	var color: Color = _tiles.reward_color(level)
	var double: bool = _tiles.reward_extra(level, "pre_double") > 0.0
	var first: int = 0 if mode >= 2 else _chain.size() - 1
	for i: int in range(first, _chain.size()):
		var index: int = _index_of(_chain[i])
		var amount: float = _chain_fade.value[index]
		if amount <= 0.0:
			continue
		var rect: Rect2 = _rect_of(index)
		_tiles.draw_brackets(canvas, rect, amount, color)
		if double:
			_tiles.draw_brackets(canvas, rect, amount, color, skin.num(&"target_ring") * _unit * 2.0)


## The chain line node to node: the chain_edge line first, then the chain
## line on top. The segment to a tile that is joining grows in with it.
func _draw_line(item: CanvasItem) -> void:
	var count: int = _build_line_points()
	if count < 2:
		return
	var level: int = _line_level()
	# The line follows the lowered nodes of levels 4 and 5.
	item.draw_set_transform(_tiles.line_drop(level))
	var widths: Vector2 = _tiles.line_widths(level)
	var core: float = widths.x
	var outer: float = core + 2.0 * widths.y
	var edge_color: Color = skin.color(&"chain_edge")
	var core_color: Color = skin.color(&"chain") if level < 1 else _tiles.reward_color(level)
	for pass_index: int in 2:
		var width: float = outer if pass_index == 0 else core
		var color: Color = edge_color if pass_index == 0 else core_color
		for i: int in count - 1:
			var from: Vector2 = _line_points[i]
			var joined: float = _chain_fade.value[_index_of(_line_cells[_line_owner[i + 1]])]
			item.draw_line(from, from.lerp(_line_points[i + 1], joined), color, width, true)
	_draw_scan(item, core, outer, edge_color, core_color)
	item.draw_set_transform(Vector2.ZERO)


## The cue (15.3): a segment of scan_len of the line runs it from the first node
## to the last, linear, thicker than the line and edged like it.
func _draw_scan(item: CanvasItem, core: float, outer: float, edge_color: Color, core_color: Color) -> void:
	var progress: float = _cue_progress()
	if progress < 0.0 or _line_level() < 1:
		return
	var length: float = MotionMath.extra(skin, &"reward_cue", "scan_len")
	var start: float = lerpf(-length, 1.0, progress)
	var points: int = _line_slice(start, start + length)
	if points < 2:
		return
	# The scan is thicker than the line by its two edges.
	var widen: float = outer - core
	for pass_index: int in 2:
		var width: float = outer + widen if pass_index == 0 else core + widen
		var color: Color = edge_color if pass_index == 0 else core_color
		for i: int in points - 1:
			item.draw_line(_slice[i], _slice[i + 1], color, width, false)

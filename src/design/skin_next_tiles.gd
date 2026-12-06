class_name SkinNextTiles extends Control
## The next tiles of every column of a challenge (docs/ARCHITECTURE.md 18.4,
## DESIGN_SYSTEM.md 15.6): up to three real tiles stacked above each board
## column, scaled down (next_scale_1 to 3) and fading (next_alpha_2, 3), the
## next to drop nearest the board. They are drawn by the skin's own tile view,
## so a number always shows. Screens get one from UiKit.make_next_tiles().
##
## Every size, gap and timing comes from the skin's tokens (next_*,
## next_advance), so one class serves the three skins. It lays out from its
## own rect: the stack sits at the bottom of it, space next_gap above the
## board, and the columns follow set_columns(). It never takes input.
##
## Tiles are exponents (the tile is 2^k, docs/ARCHITECTURE.md 17); a column
## with fewer tiles than shown leaves its upper slots empty.

## Most tiles shown above a column.
const SHOWN_MAX: int = 3
## Where a view remembers the tile it shows.
const VALUE_KEY: StringName = &"next_tile_value"

var _skin: SkinData = null
var _columns: int = 0
var _shown: int = 0
var _first_x: float = 0.0
var _pitch: float = 0.0
var _tiles: Array[PackedInt64Array] = []
## Resting views by column and slot (index column x shown + slot), and the
## ghosts that carry a leaving tile down to the board.
var _views: Array[SkinTileView] = []
var _ghosts: Array[SkinTileView] = []
## Slot metrics for the current rect, nearest slot first.
var _slot_y: PackedFloat32Array = PackedFloat32Array()
var _slot_side: PackedFloat32Array = PackedFloat32Array()
var _slot_alpha: PackedFloat32Array = PackedFloat32Array()
var _dirty: bool = true

var _tween: Tween = null
var _from_tiles: Array[PackedInt64Array] = []
var _taken: PackedInt32Array = PackedInt32Array()
var _advance_total: float = 0.0
## True after an advance started, until the next rest, so a test can seek it.
var _seekable: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## columns tile stacks of shown tiles each (1 to 3).
func setup(skin: SkinData, columns: int, shown: int) -> void:
	_stop_advance()
	for view: SkinTileView in _views:
		view.queue_free()
	for view: SkinTileView in _ghosts:
		view.queue_free()
	_views.clear()
	_ghosts.clear()
	_skin = skin
	_columns = maxi(columns, 0)
	_shown = clampi(shown, 1, SHOWN_MAX)
	_tiles.clear()
	for c: int in _columns:
		_tiles.append(PackedInt64Array())
	for c: int in _columns:
		for slot: int in _shown:
			_views.append(_new_view())
			_ghosts.append(_new_view())
	_slot_y.resize(_shown)
	_slot_side.resize(_shown)
	_slot_alpha.resize(_shown)
	_dirty = true
	_apply_rest()


## Where the board's columns are, in this control's x: the first column's
## center and the distance from one column to the next (the board's pitch).
func set_columns(first_center_x: float, pitch_x: float) -> void:
	_first_x = first_center_x
	_pitch = pitch_x
	_dirty = true
	if _tween == null:
		_apply_rest()


## One array per column, the next to drop first. Shows them at once (a running
## advance ends first).
func set_tiles(tiles: Array[PackedInt64Array]) -> void:
	_stop_advance()
	_tiles = _copy_tiles(tiles)
	_apply_rest()


## After a move: taken[c] tiles left column c for the board, the stack slides
## down by that many, and tiles enters at the top. The tiles show their new
## values from now on (shown_tiles() answers at once). Returns the seconds
## until everything is still.
func play_advance(tiles: Array[PackedInt64Array], taken: PackedInt32Array) -> float:
	_stop_advance()
	var any: bool = false
	for count: int in taken:
		any = any or count > 0
	var before: Array[PackedInt64Array] = _tiles
	_tiles = _copy_tiles(tiles)
	if _skin == null or not any or _views.is_empty():
		_apply_rest()
		return 0.0
	_from_tiles = before
	_taken = taken
	var spec: Dictionary = _skin.motion_spec(&"next_advance")
	_advance_total = float(spec.get("duration", 0.0)) + float(spec.get("stagger", 0.0)) * float(maxi(_columns - 1, 0))
	if _advance_total <= 0.0 or not _can_tween():
		_apply_rest()
		return _advance_total
	if _dirty:
		_relayout()
	_seekable = true
	_begin_ghosts()
	_render_advance(0.0)
	_tween = create_tween() if Motion.bind_tweens else (Engine.get_main_loop() as SceneTree).create_tween()
	_tween.tween_method(_render_advance, 0.0, _advance_total, _advance_total)
	_tween.tween_callback(_finish_advance)
	return _advance_total


## The tiles of each column as shown (at most shown of them), the next to drop
## first. A running advance counts as finished.
func shown_tiles() -> Array[PackedInt64Array]:
	var out: Array[PackedInt64Array] = []
	for column: PackedInt64Array in _tiles:
		out.append(column.slice(0, _shown))
	return out


## The height the stacks need for a board this wide (its columns, gaps and
## padding as the board draws them): the three tiles at their scales, the gaps
## between them and the one above the board, and next_pad on top. With width 0
## the pitch from set_columns() is used.
func preferred_height(width: float) -> float:
	if _skin == null:
		return 0.0
	var side: float = _tile_side(width)
	var total: float = _skin.num(&"next_pad")
	var gap: float = _skin.num(&"next_gap")
	for slot: int in _shown:
		total += side * _scale(slot) + gap
	return total


## The tile view of a column's slot (0 is the nearest the board), at rest. For tests.
func tile_view(column: int, slot: int) -> SkinTileView:
	return _views[column * _shown + slot]


## The rest rect of a slot of a column, local. For tests.
func slot_rect(column: int, slot: int) -> Rect2:
	if _dirty:
		_relayout()
	var side: float = _slot_side[slot]
	var center: Vector2 = Vector2(_first_x + _pitch * float(column), _slot_y[slot])
	return Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))


## Whether an advance is running.
func is_advancing() -> bool:
	return _tween != null


## Puts a started advance at t seconds in, with no clock running. For tests
## and review captures.
func seek_advance(t: float) -> void:
	if _tween == null and not _seekable:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_seekable = true
	_render_advance(clampf(t, 0.0, _advance_total))


func _new_view() -> SkinTileView:
	var view: SkinTileView = SkinCatalog.make_tile_view(_skin)
	view.visible = false
	add_child(view)
	return view


func _copy_tiles(tiles: Array[PackedInt64Array]) -> Array[PackedInt64Array]:
	var out: Array[PackedInt64Array] = []
	for c: int in _columns:
		out.append(tiles[c].duplicate() if c < tiles.size() else PackedInt64Array())
	return out


func _scale(slot: int) -> float:
	return _skin.num(StringName("next_scale_%d" % (slot + 1)))


func _alpha(slot: int) -> float:
	return 1.0 if slot == 0 else _skin.num(StringName("next_alpha_%d" % (slot + 1)))


## A board tile's side for a board this wide, or from the stored pitch.
func _tile_side(width: float) -> float:
	var gap: float = _skin.num(&"board_gap")
	if width > 0.0 and _columns > 0:
		var padding: float = _skin.num(&"board_padding")
		return maxf((width - padding * 2.0 - gap * float(_columns - 1)) / float(_columns), 0.0)
	return maxf(_pitch - gap, 0.0)


func _relayout() -> void:
	_dirty = false
	if _skin == null:
		return
	var side: float = maxf(_pitch - _skin.num(&"board_gap"), 0.0)
	var gap: float = _skin.num(&"next_gap")
	var edge: float = size.y - gap
	for slot: int in _shown:
		var tile: float = side * _scale(slot)
		_slot_side[slot] = tile
		_slot_y[slot] = edge - tile * 0.5
		_slot_alpha[slot] = _alpha(slot)
		edge -= tile + gap


## Everything at rest: each view at its slot with its tile, or hidden.
func _apply_rest() -> void:
	_seekable = false
	if _skin == null:
		return
	if _dirty:
		_relayout()
	for view: SkinTileView in _ghosts:
		view.visible = false
	for c: int in _columns:
		for slot: int in _shown:
			var view: SkinTileView = _views[c * _shown + slot]
			var column: PackedInt64Array = _tiles[c]
			if slot >= column.size() or column[slot] <= 0:
				view.visible = false
				continue
			var center: Vector2 = Vector2(_first_x + _pitch * float(c), _slot_y[slot])
			_place(view, center, _slot_side[slot], _slot_alpha[slot], column[slot])


func _place(view: SkinTileView, center: Vector2, side: float, alpha: float, value: int) -> void:
	var edge: float = maxf(side, 0.0)
	view.visible = edge > 0.0 and alpha > 0.0
	view.size = Vector2(edge, edge)
	view.position = center - Vector2(edge, edge) * 0.5
	view.modulate.a = clampf(alpha, 0.0, 1.0)
	_show_value(view, value)


## Gives each ghost the tile that leaves its column, ready for the render.
func _begin_ghosts() -> void:
	for c: int in _columns:
		var leaving: int = mini(_taken[c] if c < _taken.size() else 0, _from_tiles[c].size())
		for slot: int in _shown:
			var ghost: SkinTileView = _ghosts[c * _shown + slot]
			if slot < leaving and _from_tiles[c][slot] > 0:
				_show_value(ghost, _from_tiles[c][slot])
			else:
				ghost.visible = false


## The advance at t seconds: every column on its own clock, staggered.
func _render_advance(t: float) -> void:
	var spec: Dictionary = _skin.motion_spec(&"next_advance")
	var seconds: float = float(spec.get("duration", 0.0))
	var stagger: float = float(spec.get("stagger", 0.0))
	var leave: float = float(spec.get("leave", 0.0))
	var from_scale: float = maxf(float(spec.get("from_scale", 1.0)), Motion.MIN_SCALE)
	var trans: Tween.TransitionType = int(spec.get("trans", Tween.TRANS_LINEAR)) as Tween.TransitionType
	var ease_type: Tween.EaseType = int(spec.get("ease", Tween.EASE_OUT)) as Tween.EaseType
	for c: int in _columns:
		var local: float = clampf(t - stagger * float(c), 0.0, seconds)
		var e: float = float(Tween.interpolate_value(0.0, 1.0, local, seconds, trans, ease_type)) if seconds > 0.0 else 1.0
		var n: int = _taken[c] if c < _taken.size() else 0
		var old_count: int = _from_tiles[c].size()
		var x: float = _first_x + _pitch * float(c)
		for slot: int in _shown:
			var view: SkinTileView = _views[c * _shown + slot]
			var column: PackedInt64Array = _tiles[c]
			if slot >= column.size() or column[slot] <= 0:
				view.visible = false
				continue
			var source: int = slot + n
			if source < old_count and source < _shown:
				_place(view, Vector2(x, lerpf(_slot_y[source], _slot_y[slot], e)), lerpf(_slot_side[source], _slot_side[slot], e), lerpf(_slot_alpha[source], _slot_alpha[slot], e), column[slot])
			else:
				_place(view, Vector2(x, _slot_y[slot]), _slot_side[slot] * lerpf(from_scale, 1.0, e), _slot_alpha[slot] * clampf(e, 0.0, 1.0), column[slot])
		var leaving: int = mini(n, old_count)
		for slot: int in _shown:
			var ghost: SkinTileView = _ghosts[c * _shown + slot]
			if slot >= leaving or slot >= _shown:
				ghost.visible = false
				continue
			var fade: float = 1.0 - (clampf(local / leave, 0.0, 1.0) if leave > 0.0 else 1.0)
			var drop: float = _slot_side[slot] + _skin.num(&"next_gap")
			var value: int = _from_tiles[c][slot]
			if value <= 0:
				ghost.visible = false
				continue
			_place_ghost(ghost, Vector2(x, _slot_y[slot] + drop * e), _slot_side[slot], _slot_alpha[slot] * fade)


## Gives a view its tile once: setting the same value again is skipped.
func _show_value(view: SkinTileView, value: int) -> void:
	if int(view.get_meta(VALUE_KEY, -1)) == value:
		return
	view.set_meta(VALUE_KEY, value)
	view.set_value(value)


func _place_ghost(ghost: SkinTileView, center: Vector2, side: float, alpha: float) -> void:
	ghost.visible = alpha > 0.0 and side > 0.0
	ghost.size = Vector2(side, side)
	ghost.position = center - Vector2(side, side) * 0.5
	ghost.modulate.a = clampf(alpha, 0.0, 1.0)


func _finish_advance() -> void:
	_tween = null
	_apply_rest()


func _stop_advance() -> void:
	if _tween != null:
		if _tween.is_valid():
			_tween.kill()
		_tween = null
		_apply_rest()


func _can_tween() -> bool:
	return not Motion.bind_tweens or is_inside_tree()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED:
			_dirty = true
			if _tween == null:
				_apply_rest()
		NOTIFICATION_PREDELETE:
			if _tween != null and _tween.is_valid():
				_tween.kill()

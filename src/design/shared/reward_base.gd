extends SkinReward
## What the three reward lanes share (DESIGN_SYSTEM.md 15.4): the state of the
## lane, its layout from the rects it is given, the word's fit, the marks, the
## drag steps and the timeline of a play. Each skin extends this and gives the
## hooks at the end: where its lane sits, how it paints, its colors.
##
## One Control, drawn by _draw() only: no child nodes, nothing allocated per
## frame. The lane is a small view model (word line, Mix, star and free marks)
## and a few floats the motion drives. While dragging, tweens move the floats;
## during a play they are a pure function of one clock (_set_play_t), so a test
## or a review capture can seek to any time with seek_play().
##
## Safe in any order of calls: play while a drag shows, null during a play, a
## second play during the star beat (it queues), a new chain during a play (the
## lane cuts to it), a skin switch (setup() starts clean) and a resize.
## It never takes input and frees nothing it does not own: it only draws.

const StarShape: GDScript = preload("res://src/design/shared/star_shape.gd")
const FontMetrics: GDScript = preload("res://src/design/shared/font_metrics.gd")

## The level colors and motion rows, by level 1 to 5.
const LEVEL_COLORS: Array[StringName] = [&"reward_1", &"reward_2", &"reward_3", &"reward_4", &"reward_5"]
const LEVEL_MOTIONS: Array[StringName] = [&"reward_1", &"reward_2", &"reward_3", &"reward_4", &"reward_5"]
## The items of a line, in reading order.
const ITEM_WORD: int = 0
const ITEM_MIX: int = 1
const ITEM_STAR: int = 2
const ITEM_FREE: int = 3
const ITEM_COUNT: int = 4
## The shortest reading of Mix: a chain of fewer different values shows none.
const MIX_MIN: int = 3

enum Phase { NONE, DRAG, PLAY }

var _skin: SkinData = null
## The areas the screen gave, global, and whether they are the challenge band.
var _board_rect: Rect2 = Rect2()
var _hud_rect: Rect2 = Rect2()
var _band: bool = false

var _phase: int = Phase.NONE
var _shown: bool = false
var _leaving: bool = false
var _dirty: bool = true

# The view model.
var _level: int = 1
var _step: int = 0
var _word: String = ""
var _old_word: String = ""
var _mix_text: String = ""
var _beat2: bool = false
## The width of the first beat's pill, which the second beat keeps at least.
var _first_w: float = 0.0
var _want: PackedByteArray = PackedByteArray([0, 0, 0, 0])
## Presence of each item, 0 to 1 (more than 1 while a pop overshoots).
var _item_p: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _item_text: PackedStringArray = PackedStringArray(["", "", "", ""])
var _item_x: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _item_w: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _item_on: PackedByteArray = PackedByteArray([0, 0, 0, 0])
## Scale a mark starts at when it pops in (reward_pop or reward_beat).
var _mark_from: float = 1.0

# Motion floats.
var _appear: float = 1.0
var _leave: float = 0.0
var _cut: float = 1.0
var _settle: float = 0.0
var _peak: float = 1.0
var _clock: float = 0.0

# Layout, local to this control.
var _lane: Rect2 = Rect2()
var _bar: Rect2 = Rect2()
var _word_px: int = 1
var _word_room: float = 0.0
var _baseline: float = 0.0
var _baseline2: float = 0.0
var _group_x0: float = 0.0
var _group_x1: float = 0.0
var _icon_side: float = 0.0
var _gap: float = 0.0

# Fonts and cached tokens.
var _word_font: Font = null
var _label_font: Font = null
var _label_px: int = 1
var _star_poly: PackedVector2Array = PackedVector2Array()
var _xf: Transform2D = Transform2D.IDENTITY

# The play.
var _play_lines: PackedStringArray = PackedStringArray()
var _play_star: bool = false
var _play_free: bool = false
var _play_mix: String = ""
var _play_word: String = ""
## Timeline ends: delay, pop, hold, beat, beat hold, out (total).
var _tl: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _play_t: float = 0.0
var _queued: ChainReward = null

var _tween_appear: Tween = null
var _tween_leave: Tween = null
var _tween_cut: Tween = null
var _tween_play: Tween = null
var _tween_items: Array[Tween] = [null, null, null, null]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(skin: SkinData) -> void:
	_stop_motion()
	_skin = skin
	_phase = Phase.NONE
	_shown = false
	_leaving = false
	_queued = null
	_word_font = skin.font(_word_role())
	_label_font = skin.font(&"label")
	_label_px = skin.font_size(&"label")
	_icon_side = skin.num(&"reward_mark_icon")
	_gap = skin.num(&"space_s")
	var star: PackedVector2Array = StarShape.outline(_star_def())
	_star_poly = PackedVector2Array()
	_star_poly.resize(star.size())
	for i: int in star.size():
		_star_poly[i] = star[i] - Vector2(12.0, 12.0)
	_on_setup()
	_dirty = true
	_sync_process()
	queue_redraw()


func set_areas(board_rect: Rect2, hud_rect: Rect2) -> void:
	_board_rect = board_rect
	_hud_rect = hud_rect
	_band = _skin != null and hud_rect.size.y > 0.0 and hud_rect.size.y <= _skin.num(&"reward_lane_height") + 1.0
	_dirty = true
	queue_redraw()


func show_progress(reward: ChainReward) -> void:
	if _skin == null:
		return
	if reward == null or reward.level < 1:
		if _phase == Phase.DRAG and _shown and not _leaving:
			_begin_leave()
		return
	if _phase == Phase.PLAY:
		# A new chain starts: the lane cuts over to it, the old text is gone at once.
		_end_play(false)
	_drag_to(reward)


func play(reward: ChainReward) -> float:
	if _skin == null or reward == null or reward.level < 1:
		return 0.0
	if _phase == Phase.PLAY and _in_star_beat():
		_queued = reward
		return maxf(_tl[5] - _play_t, 0.0) + _plan(reward, false)
	return _start_play(reward)


func shown_text() -> PackedStringArray:
	if _phase == Phase.PLAY:
		return _play_lines
	var lines: PackedStringArray = PackedStringArray()
	if _phase != Phase.DRAG or _leaving:
		return lines
	if _want[ITEM_WORD] == 1:
		lines.append(_word)
	if _want[ITEM_MIX] == 1:
		lines.append(_mix_text)
	if _want[ITEM_STAR] == 1:
		lines.append(UiCopy.star_mark(_skin))
	if _want[ITEM_FREE] == 1:
		lines.append(UiCopy.free_mark(_skin))
	return lines


# Test and capture helpers.

## The lines drawn right now (a line fading in or out counts while it has any
## presence), for tests that seek a play.
func drawn_text() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if not _shown:
		return lines
	if _dirty:
		_relayout()
	for i: int in ITEM_COUNT:
		if _item_on[i] == 1 and _item_p[i] > 0.0:
			lines.append(_item_text[i])
	return lines


## Puts a running or finished play at t seconds after play(), with no clock
## running. For tests and review captures; the play's own clock does this.
func seek_play(t: float) -> void:
	_kill(_tween_play)
	_tween_play = null
	if _phase == Phase.PLAY:
		_set_play_t(clampf(t, 0.0, _tl[5]))


## Seconds a started play lasts: delay, pop, hold, the star beat and its hold
## when there is one, and the way out.
func play_length() -> float:
	return _tl[5] if _phase == Phase.PLAY else 0.0


## Seconds into the running play.
func play_time() -> float:
	return _play_t


## The word's font size now, after the fit.
func word_size() -> int:
	if _dirty:
		_relayout()
	return _word_px


## The lane's rect, local.
func lane_rect() -> Rect2:
	if _dirty:
		_relayout()
	return _lane


## The x span of what the lane writes, local: where the first item starts and
## the last one ends.
func content_span() -> Vector2:
	if _dirty:
		_relayout()
	return Vector2(_group_x0, _group_x1)


## The room the word had, in px.
func word_room() -> float:
	if _dirty:
		_relayout()
	return _word_room


## The bar behind the text, local (empty when the skin has none). For tests.
func bar_rect() -> Rect2:
	if _dirty:
		_relayout()
	return _bar


## The width of the word line at its fitted size.
func word_width() -> float:
	if _dirty:
		_relayout()
	return _item_w[ITEM_WORD]


## Whether the lane is in the challenge band.
func in_band() -> bool:
	return _band


## Whether a lane (or a play waiting its delay) has anything on screen.
func is_shown() -> bool:
	return _shown


## The reward waiting behind a star beat, or null.
func queued() -> ChainReward:
	return _queued


# Hooks each skin gives.

## Reads the skin's own tokens after setup().
func _on_setup() -> void:
	pass


## The type role of the word.
func _word_role() -> StringName:
	return &"title"


## The skin icon class's STAR dictionary (the mark's star).
func _star_def() -> Dictionary:
	return {}


## Whether the drag layout puts the word and the marks on two lines (Slate).
func _two_line_allowed() -> bool:
	return false


## Whether the lane shrinks to its content (Nova, Gumdrop's second beat).
func _compact(_second_beat: bool) -> bool:
	return false


## Whether the items sit centered in the lane, else from its left padding.
func _centered() -> bool:
	return true


## The lane at full width, local, for the current mode (band, run, drag or lifted).
func _lane_base(_lifted: bool) -> Rect2:
	return Rect2()


## Padding between the lane's edge and its items.
func _lane_pad(_lifted: bool) -> float:
	return _skin.num(&"reward_lane_pad")


## The part of the lane's height the text is centered in.
func _face_height(lane: Rect2) -> float:
	return lane.size.y


## A bar behind the text for a level: its height given what the text needs, 0
## for none (Slate).
func _bar_height(_level_now: int, _needed: float) -> float:
	return 0.0


## The color of the text and the marks at a level.
func _ink(_level_now: int) -> Color:
	return Color.WHITE


## Whether a level's look moves with the clock (Gumdrop's level 5 fill).
func _animated(_level_now: int) -> bool:
	return false


## Paints the lane's own shapes (pill, bar, glow) in the group's transform.
func _paint_lane(_lane_rect: Rect2, _bar_rect: Rect2, _alpha: float) -> void:
	pass


# Intensity (L7).

## 1 for the full effect. A future reduced effects setting returns less, and
## every level then collapses to its level 1 look through _shown_level().
func _intensity() -> float:
	return 1.0


func _shown_level() -> int:
	return _level if _intensity() >= 1.0 else 1


# The drag.

func _drag_to(reward: ChainReward) -> void:
	var line: String = UiCopy.reward_line(_skin, reward.level, reward.bonus)
	var mix: String = UiCopy.reward_mix(_skin, reward.mix) if reward.mix >= MIX_MIN else ""
	var fresh: bool = not _shown or _leaving or _phase != Phase.DRAG
	_phase = Phase.DRAG
	_beat2 = false
	_level = reward.level
	_step = reward.step
	_mix_text = mix
	if fresh:
		_kill_items()
		_kill(_tween_leave)
		_leaving = false
		_leave = 0.0
		_word = line
		_old_word = ""
		_cut = 1.0
		_want[ITEM_WORD] = 1
		_want[ITEM_MIX] = 1 if not mix.is_empty() else 0
		_want[ITEM_STAR] = 1 if reward.star else 0
		_want[ITEM_FREE] = 1 if reward.free_booster else 0
		for i: int in ITEM_COUNT:
			_item_p[i] = float(_want[i])
		_mark_from = _from_scale(&"reward_pop")
		_peak = 1.0
		_settle = 0.0
		_shown = true
		_start_appear()
	else:
		if line != _word:
			_old_word = _word
			_word = line
			_start_cut()
		_mark_from = _from_scale(&"reward_pop")
		_set_want(ITEM_MIX, not mix.is_empty())
		_set_want(ITEM_STAR, reward.star)
		_set_want(ITEM_FREE, reward.free_booster)
	_dirty = true
	_sync_process()
	queue_redraw()


func _begin_leave() -> void:
	_leaving = true
	_kill(_tween_appear)
	if not _can_tween():
		_finish_leave()
		return
	_kill(_tween_leave)
	_tween_leave = Motion.tween_for(self, _skin, &"reward_out")
	_tween_leave.tween_method(_set_leave, _leave, 1.0, _skin.duration(&"reward_out"))
	_tween_leave.tween_callback(_finish_leave)


func _finish_leave() -> void:
	_tween_leave = null
	_leaving = false
	_shown = false
	_phase = Phase.NONE
	_kill_items()
	_sync_process()
	queue_redraw()


func _start_appear() -> void:
	_kill(_tween_appear)
	_appear = 0.0
	if not _can_tween():
		_appear = 1.0
		return
	_tween_appear = Motion.tween_for(self, _skin, &"reward_pop")
	_tween_appear.tween_method(_set_appear, 0.0, 1.0, _skin.duration(&"reward_pop"))


func _start_cut() -> void:
	_kill(_tween_cut)
	_cut = 0.0
	if not _can_tween():
		_cut = 1.0
		return
	_tween_cut = Motion.tween_for(self, _skin, &"reward_cut")
	_tween_cut.tween_method(_set_cut, 0.0, 1.0, _skin.duration(&"reward_cut"))


## Asks for an item to show or go. A mark pops in with reward_pop; a lost one
## leaves with reward_out and keeps its room until it has gone.
func _set_want(item: int, on: bool) -> void:
	var now: bool = _want[item] == 1
	if now == on:
		return
	_want[item] = 1 if on else 0
	_kill(_tween_items[item])
	_tween_items[item] = null
	var from: float = _item_p[item]
	if not _can_tween():
		_item_p[item] = 1.0 if on else 0.0
		return
	if on:
		_item_p[item] = 0.0
		_tween_items[item] = Motion.tween_for(self, _skin, &"reward_pop")
		_tween_items[item].tween_method(_set_item_p.bind(item), 0.0, 1.0, _skin.duration(&"reward_pop"))
	else:
		_tween_items[item] = Motion.tween_for(self, _skin, &"reward_out")
		_tween_items[item].tween_method(_set_item_p.bind(item), from, 0.0, _skin.duration(&"reward_out"))
		_tween_items[item].tween_callback(_item_gone)


func _item_gone() -> void:
	_dirty = true
	queue_redraw()


func _set_item_p(value: float, item: int) -> void:
	_item_p[item] = value
	queue_redraw()


func _set_appear(value: float) -> void:
	_appear = value
	queue_redraw()


func _set_leave(value: float) -> void:
	_leave = value
	queue_redraw()


func _set_cut(value: float) -> void:
	_cut = value
	queue_redraw()


# The play.

## Plans the timeline for reward into _tl and returns its length. Does not show.
func _plan(reward: ChainReward, commit: bool) -> float:
	var row: StringName = LEVEL_MOTIONS[clampi(reward.level, 1, 5) - 1]
	var spec: Dictionary = _skin.motion_spec(row)
	var delay: float = float(spec.get("delay", 0.0))
	var pop: float = _skin.duration(&"reward_pop")
	var hold: float = float(spec.get("lane_hold", 0.0)) + float(spec.get("hold_step", 0.0)) * float(maxi(reward.step - 5, 0))
	var beat: bool = reward.star or reward.free_booster
	var beat_in: float = _skin.duration(&"reward_beat") if beat else 0.0
	var beat_hold: float = float(_skin.motion_spec(&"reward_beat").get("hold", 0.0)) if beat else 0.0
	var out: float = _skin.duration(&"reward_out")
	var ends: PackedFloat32Array = PackedFloat32Array([delay, delay + pop, delay + pop + hold, 0.0, 0.0, 0.0])
	ends[3] = ends[2] + beat_in
	ends[4] = ends[3] + beat_hold
	ends[5] = ends[4] + out
	if commit:
		_tl = ends
	return ends[5]


func _start_play(reward: ChainReward) -> float:
	_stop_motion()
	_first_w = 0.0
	_queued = null
	_phase = Phase.PLAY
	_leaving = false
	_shown = false
	_level = reward.level
	_step = reward.step
	_play_word = UiCopy.reward_line(_skin, reward.level, reward.bonus)
	_play_mix = UiCopy.reward_mix(_skin, reward.mix) if reward.mix >= MIX_MIN else ""
	_play_star = reward.star
	_play_free = reward.free_booster
	_play_lines = PackedStringArray([_play_word])
	if not _play_mix.is_empty():
		_play_lines.append(_play_mix)
	if _play_star:
		_play_lines.append(UiCopy.star_mark(_skin))
	if _play_free:
		_play_lines.append(UiCopy.free_mark(_skin))
	var total: float = _plan(reward, true)
	_peak = float(_skin.motion_spec(LEVEL_MOTIONS[clampi(reward.level, 1, 5) - 1]).get("lane_peak", 1.0))
	_play_t = 0.0
	_set_play_t(0.0)
	if _can_tween():
		_tween_play = Motion.tween_for(self, _skin, &"reward_cut")
		_tween_play.set_trans(Tween.TRANS_LINEAR)
		_tween_play.tween_method(_set_play_t, 0.0, total, total)
		_tween_play.tween_callback(_on_play_done)
	_sync_process()
	return total


## Sets every float of the lane to what the play looks like t seconds in.
func _set_play_t(t: float) -> void:
	_play_t = t
	_clock = t
	var delay: float = _tl[0]
	var pop_end: float = _tl[1]
	var hold_end: float = _tl[2]
	var beat_end: float = _tl[3]
	var beat_hold_end: float = _tl[4]
	var has_beat: bool = _play_star or _play_free
	var was_shown: bool = _shown
	var was_beat: bool = _beat2
	_leave = 0.0
	_cut = 1.0
	_settle = 0.0
	if t < delay:
		_shown = false
		queue_redraw()
		return
	_shown = true
	var in_beat: bool = has_beat and t >= hold_end
	_beat2 = in_beat
	if t < pop_end:
		_appear = _eased(&"reward_pop", t - delay)
	else:
		_appear = 1.0
		if t < hold_end:
			_settle = clampf((t - pop_end) / maxf(hold_end - pop_end, 0.0001), 0.0, 1.0)
		else:
			_settle = 1.0
	# The items: the first beat holds the word and Mix, the second the two marks.
	_want[ITEM_WORD] = 0 if in_beat else 1
	_want[ITEM_MIX] = 1 if (not in_beat and not _play_mix.is_empty()) else 0
	_want[ITEM_STAR] = 1 if (in_beat and _play_star) else 0
	_want[ITEM_FREE] = 1 if (in_beat and _play_free) else 0
	_word = _play_word
	_mix_text = _play_mix
	for i: int in ITEM_COUNT:
		_item_p[i] = float(_want[i])
	if in_beat:
		var mark: float = _eased(&"reward_beat", t - hold_end) if t < beat_end else 1.0
		_item_p[ITEM_STAR] = mark
		_item_p[ITEM_FREE] = mark
		_mark_from = _from_scale(&"reward_beat")
	# The way out starts where the last beat holds.
	var out_from: float = beat_hold_end if has_beat else hold_end
	if t >= out_from:
		_leave = _eased(&"reward_out", t - out_from)
	if t >= _tl[5]:
		_shown = false
	if not was_shown or was_beat != _beat2:
		_dirty = true
	queue_redraw()


func _on_play_done() -> void:
	_tween_play = null
	_end_play(true)


## Ends a play: the lane goes. With start_queue, a reward waiting behind it starts.
func _end_play(start_queue: bool) -> void:
	_kill(_tween_play)
	_tween_play = null
	_phase = Phase.NONE
	_shown = false
	_beat2 = false
	_sync_process()
	queue_redraw()
	var waiting: ChainReward = _queued
	_queued = null
	if start_queue and waiting != null:
		_start_play(waiting)


## Whether the running play is in its star beat (the one thing a new play waits for).
func _in_star_beat() -> bool:
	return (_play_star or _play_free) and _play_t >= _tl[2] and _play_t < _tl[4]


# Layout.

func _hud_local() -> Rect2:
	var rect: Rect2 = _hud_rect
	if rect.size == Vector2.ZERO:
		return Rect2(Vector2.ZERO, size)
	if is_inside_tree():
		return get_global_transform().affine_inverse() * rect
	return rect


func _word_size_for(level: int, step: int) -> int:
	var base: float = _skin.num(StringName("reward_word_%d" % clampi(level, 1, 5)))
	if level >= 5 and step > 5:
		base = minf(base + _skin.num(&"reward_word_step") * float(step - 5), _skin.num(&"reward_word_cap"))
	return roundi(base)


## The largest font size from max_size down to the word minimum at which text
## fits room; the minimum when nothing does.
func _fit(font: Font, text: String, max_size: int, room: float) -> int:
	var least: int = roundi(_skin.num(&"reward_word_min"))
	var top: int = maxi(max_size, least)
	var fitted: int = top
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
	if width <= room:
		return fitted
	fitted = clampi(floori(float(fitted) * room / width), least, top)
	width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
	while width > room and fitted > least:
		fitted -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x
	return fitted


func _text_w(text: String) -> float:
	return _label_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _label_px).x


func _relayout() -> void:
	_dirty = false
	if _skin == null:
		return
	var lifted: bool = _phase == Phase.PLAY or _band
	var level: int = _shown_level()
	var xs: float = _skin.num(&"space_xs")
	var two_line: bool = _two_line_allowed() and not lifted
	var pad: float = _lane_pad(lifted)
	var base: Rect2 = _lane_base(lifted)
	# What each item says, and which ones have room reserved.
	_item_text[ITEM_WORD] = _word
	_item_text[ITEM_MIX] = _mix_text
	_item_text[ITEM_STAR] = UiCopy.star_mark(_skin) if _beat2 else UiCopy.star_short(_skin)
	_item_text[ITEM_FREE] = UiCopy.free_mark(_skin) if _beat2 else UiCopy.free_cost(_skin, &"label")
	for i: int in ITEM_COUNT:
		_item_on[i] = 1 if (_want[i] == 1 or _item_p[i] > 0.0) else 0
	if _beat2:
		_item_on[ITEM_WORD] = 0
		_item_on[ITEM_MIX] = 0
	# Widths of everything but the word.
	_item_w[ITEM_MIX] = _text_w(_item_text[ITEM_MIX]) if _item_on[ITEM_MIX] == 1 else 0.0
	for mark: int in [ITEM_STAR, ITEM_FREE]:
		_item_w[mark] = (_icon_side + xs + _text_w(_item_text[mark])) if _item_on[mark] == 1 else 0.0
	var word_on: bool = _item_on[ITEM_WORD] == 1
	var target_px: int = _word_size_for(level, _step)
	var others: float = 0.0
	var count: int = 0
	for i: int in range(1, ITEM_COUNT):
		if _item_on[i] == 1:
			others += _item_w[i]
			count += 1
	# A stacked layout needs a second line; with only the word showing it is one line.
	two_line = two_line and count > 0
	# The room of the word: the lane inside its padding, less everything beside it.
	var inner: float = base.size.x - pad * 2.0
	if two_line:
		_word_room = inner
	else:
		var beside: int = count + (1 if word_on else 0)
		_word_room = inner - others - _gap * float(maxi(beside - 1, 0))
	_word_px = _fit(_word_font, _word, target_px, _word_room) if word_on else target_px
	_item_w[ITEM_WORD] = _word_font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _word_px).x if word_on else 0.0
	# The lane: full width, or the width of its content.
	var group_w: float = 0.0
	if two_line:
		group_w = _item_w[ITEM_WORD]
	else:
		group_w = _item_w[ITEM_WORD] + others + _gap * float(maxi(count + (1 if word_on else 0) - 1, 0))
	_lane = base
	if _compact(_beat2):
		var wanted: float = minf(group_w + pad * 2.0, base.size.x)
		if _beat2:
			wanted = minf(maxf(wanted, _first_w), base.size.x)
		elif _phase == Phase.PLAY:
			_first_w = wanted
		_lane = Rect2(base.position.x + (base.size.x - wanted) * 0.5, base.position.y, wanted, base.size.y)
	# Vertical: one baseline, or two lines.
	var face_cy: float = _lane.position.y + _face_height(_lane) * 0.5
	var word_asc: float = _word_font.get_ascent(_word_px)
	var word_desc: float = _word_font.get_descent(_word_px)
	var label_asc: float = _label_font.get_ascent(_label_px)
	var label_desc: float = _label_font.get_descent(_label_px)
	var needed: float = 0.0
	if two_line:
		var h1: float = _word_font.get_height(_word_px)
		var h2: float = _label_font.get_height(_label_px)
		needed = h1 + xs + h2
		var top: float = face_cy - needed * 0.5
		_baseline = top + word_asc
		_baseline2 = top + h1 + xs + label_asc
	else:
		var asc: float = word_asc if word_on else label_asc
		var desc: float = word_desc if word_on else label_desc
		needed = _word_font.get_height(_word_px) if word_on else _label_font.get_height(_label_px)
		_baseline = face_cy + (asc - desc) * 0.5
		_baseline2 = _baseline
	_bar = Rect2()
	var bar_h: float = _bar_height(level, needed)
	if bar_h > 0.0:
		_bar = Rect2(_lane.position.x, _lane.get_center().y - bar_h * 0.5, _lane.size.x, bar_h)
	# Horizontal positions.
	var x: float = _lane.position.x + pad
	if _centered():
		x = _lane.position.x + (_lane.size.x - group_w) * 0.5
	_group_x0 = x
	if two_line:
		_item_x[ITEM_WORD] = x
		_group_x1 = x + _item_w[ITEM_WORD]
		var x2: float = x
		for i: int in range(1, ITEM_COUNT):
			if _item_on[i] == 1:
				_item_x[i] = x2
				x2 += _item_w[i] + _gap
		_group_x1 = maxf(_group_x1, x2 - _gap)
	else:
		for i: int in ITEM_COUNT:
			if _item_on[i] == 1:
				_item_x[i] = x
				x += _item_w[i] + _gap
		_group_x1 = x - _gap
	if count == 0 and not word_on:
		_group_x1 = _group_x0


## The transform of the lane group now: the pop scale about the lane's center,
## which may grow the lane in height but never past the content column in width.
func _pop_transform() -> Transform2D:
	var scale_now: float = _group_scale()
	var center: Vector2 = _lane.get_center()
	var column_w: float = _lane_base(_phase == Phase.PLAY or _band).size.x
	var scale_x: float = minf(scale_now, column_w / maxf(_lane.size.x, 1.0))
	return Transform2D.IDENTITY.translated(-center).scaled(Vector2(scale_x, scale_now)).translated(center + Vector2(0.0, _group_offset()))


## The lane's rect as drawn now, with the pop applied. For tests.
func pop_rect() -> Rect2:
	if _dirty:
		_relayout()
	return _pop_transform() * _lane

# Drawing.

func _group_alpha() -> float:
	var from_alpha: float = float(_skin.motion_spec(&"reward_pop").get("from_alpha", 0.0))
	var shown: float = lerpf(from_alpha, 1.0, clampf(_appear, 0.0, 1.0))
	return shown * (1.0 - clampf(_leave, 0.0, 1.0))


func _group_scale() -> float:
	var from_scale: float = _from_scale(&"reward_pop")
	var peak: float = lerpf(_peak, 1.0, _settle)
	return lerpf(from_scale, peak, _appear)


func _group_offset() -> float:
	var spec: Dictionary = _skin.motion_spec(&"reward_pop")
	var offset: float = (1.0 - clampf(_appear, 0.0, 1.0)) * float(spec.get("from_offset", 0.0))
	offset -= _leave * float(_skin.motion_spec(&"reward_out").get("rise", 0.0))
	return offset


func _from_scale(motion_name: StringName) -> float:
	return maxf(float(_skin.motion_spec(motion_name).get("from_scale", 1.0)), Motion.MIN_SCALE)


## The eased progress 0 to 1 (a spring may pass 1) of a motion at elapsed seconds.
func _eased(motion_name: StringName, elapsed: float) -> float:
	var spec: Dictionary = _skin.motion_spec(motion_name)
	var seconds: float = float(spec.get("duration", 0.0))
	if seconds <= 0.0:
		return 1.0
	var at: float = clampf(elapsed, 0.0, seconds)
	return float(Tween.interpolate_value(0.0, 1.0, at, seconds, int(spec.get("trans", Tween.TRANS_LINEAR)) as Tween.TransitionType, int(spec.get("ease", Tween.EASE_OUT)) as Tween.EaseType))


func _draw() -> void:
	if _skin == null or not _shown:
		return
	if _dirty:
		_relayout()
	var alpha: float = _group_alpha()
	if alpha <= 0.0:
		return
	_xf = _pop_transform()
	draw_set_transform_matrix(_xf)
	_paint_lane(_lane, _bar, alpha)
	var ink: Color = _ink(_shown_level())
	ink.a *= alpha
	if _item_on[ITEM_WORD] == 1:
		var word_ink: Color = ink
		if _cut < 1.0 and not _old_word.is_empty():
			var old_ink: Color = ink
			old_ink.a *= 1.0 - _cut
			draw_string(_word_font, Vector2(_item_x[ITEM_WORD], _baseline), _old_word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _word_px, old_ink)
			word_ink.a *= _cut
		draw_string(_word_font, Vector2(_item_x[ITEM_WORD], _baseline), _word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _word_px, word_ink)
	var line2: float = _baseline2
	if _item_on[ITEM_MIX] == 1:
		_draw_mark_text(ITEM_MIX, line2, ink)
	for mark: int in [ITEM_STAR, ITEM_FREE]:
		if _item_on[mark] == 1:
			_draw_mark_text(mark, line2, ink)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## One mark or the Mix text, popping around its own center. A star mark draws
## its star first, then its words.
func _draw_mark_text(item: int, baseline: float, ink: Color) -> void:
	var p: float = _item_p[item]
	if p <= 0.0:
		return
	var x: float = _item_x[item]
	var w: float = _item_w[item]
	var center: Vector2 = Vector2(x + w * 0.5, baseline - FontMetrics.CAP_HEIGHT * float(_label_px) * 0.5)
	var k: float = maxf(lerpf(_mark_from, 1.0, p), Motion.MIN_SCALE)
	var tint: Color = ink
	tint.a *= clampf(p, 0.0, 1.0)
	# The pop scales around the mark's own center, inside the lane's transform.
	var popped: Transform2D = _xf * (Transform2D(0.0, Vector2(k, k), 0.0, center) * Transform2D(0.0, -center))
	if item == ITEM_MIX:
		draw_set_transform_matrix(popped)
		draw_string(_label_font, Vector2(x, baseline), _item_text[item], HORIZONTAL_ALIGNMENT_LEFT, -1.0, _label_px, tint)
	else:
		var unit: float = _icon_side / 24.0
		draw_set_transform_matrix(popped * Transform2D(0.0, Vector2(unit, unit), 0.0, Vector2(x + _icon_side * 0.5, center.y)))
		draw_colored_polygon(_star_poly, tint)
		draw_set_transform_matrix(popped)
		draw_string(_label_font, Vector2(x + _icon_side + _skin.num(&"space_xs"), baseline), _item_text[item], HORIZONTAL_ALIGNMENT_LEFT, -1.0, _label_px, tint)
	draw_set_transform_matrix(_xf)


# Clock and housekeeping.

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


## The process callback runs only while a level's look moves with the clock.
func _sync_process() -> void:
	set_process(_skin != null and _phase == Phase.DRAG and _shown and not _leaving and _animated(_shown_level()))


func _can_tween() -> bool:
	return not Motion.bind_tweens or is_inside_tree()


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _kill_items() -> void:
	for i: int in ITEM_COUNT:
		_kill(_tween_items[i])
		_tween_items[i] = null


func _stop_motion() -> void:
	_kill(_tween_appear)
	_kill(_tween_leave)
	_kill(_tween_cut)
	_kill(_tween_play)
	_tween_appear = null
	_tween_leave = null
	_tween_cut = null
	_tween_play = null
	_kill_items()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED:
			_dirty = true
			queue_redraw()
		NOTIFICATION_PREDELETE:
			_stop_motion()

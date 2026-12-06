extends SkinMapView
## What the three challenge maps share (DESIGN_SYSTEM.md 15.8): the winding
## geometry, the path, the numbers, labels, tags and icons, the tap reading and
## the light that turns a stop on. Each skin extends this and draws the stop
## faces and the path style in its own hooks.
##
## Everything is drawn in _draw() from arrays built when the width, the moves
## or the states change, so a redraw allocates nothing but the label strings
## cached then. Taps are read in _gui_input without accepting any event, so the
## scroll container above still sees every drag; a press that moved more than
## TAP_SLOP is a drag, not a tap.

const UiCopy: GDScript = preload("res://src/design/shared/ui_copy.gd")
const TapInput: GDScript = preload("res://src/design/shared/tap_input.gd")
const FontMetrics: GDScript = preload("res://src/design/shared/font_metrics.gd")

## Distance in pixels a press may travel and still be a tap.
const TAP_SLOP: float = 24.0
## Path samples per stop gap.
const PATH_STEPS: int = 10
## The state ChallengeProgress.StopState has.
const BEATEN: int = 0
const NEXT: int = 1
const OPEN: int = 2
const LOCKED: int = 3

var _skin: SkinData = null
var _moves: PackedInt32Array = PackedInt32Array()
var _states: PackedInt32Array = PackedInt32Array()
var _centers: PackedVector2Array = PackedVector2Array()
var _labels: PackedStringArray = PackedStringArray()
var _numbers: PackedStringArray = PackedStringArray()
var _path_all: PackedVector2Array = PackedVector2Array()
var _path_lit: PackedVector2Array = PackedVector2Array()
var _tag_text: String = ""
var _width: float = 0.0
var _tick: SkinIcon = null
var _lock: SkinIcon = null
var _tap: TapInput = TapInput.new()
var _press_at: Vector2 = Vector2.ZERO
var _travel: float = 0.0
var _light_stop: int = 0
var _light: float = 1.0
var _light_total: float = 0.0
var _tween: Tween = null
## Whether set_states() was called yet: the first call only sets the scene.
var _has_states: bool = false


func _init() -> void:
	# PASS: events are offered here and then go on to the scroll container.
	mouse_filter = Control.MOUSE_FILTER_PASS


func setup(skin: SkinData, moves: PackedInt32Array) -> void:
	_skin = skin
	_moves = moves
	_tag_text = UiCopy.next_tag(skin)
	if _tick == null:
		_tick = _make_icon()
		_lock = _make_icon()
	_tick.setup(skin)
	_tick.set_icon(&"tick")
	_lock.setup(skin)
	_lock.set_icon(&"lock")
	var states: PackedInt32Array = PackedInt32Array()
	for i: int in moves.size():
		states.append(_states[i] if i < _states.size() else (NEXT if i == 0 else LOCKED))
	_states = states
	_on_setup()
	_rebuild()


func set_states(states: PackedInt32Array) -> void:
	var first: bool = not _has_states
	_has_states = true
	if _skin == null:
		_states = states
		return
	var turned: int = 0
	for i: int in mini(_states.size(), states.size()):
		if _states[i] == NEXT and states[i] == BEATEN:
			turned = i + 1
	var padded: PackedInt32Array = PackedInt32Array()
	for i: int in _moves.size():
		padded.append(states[i] if i < states.size() else LOCKED)
	_states = padded
	_build_path()
	if turned > 0 and not first:
		_start_light(turned)
	queue_redraw()


func stop_center(stop: int) -> Vector2:
	if _skin == null or stop < 1 or stop > _moves.size():
		return Vector2.ZERO
	if _centers.size() != _moves.size() or not is_equal_approx(size.x, _width):
		_rebuild()
	return _centers[stop - 1]


func preferred_height(width: float) -> float:
	if _skin == null or _moves.is_empty():
		return 0.0
	return _skin.num(&"map_pad") * 2.0 + _skin.num(&"map_pitch") * float(_moves.size() - 1)


## The light of the stop that just turned beaten, 0 to 1 over map_light's
## duration, and which stop. For tests and captures.
func light_stop() -> int:
	return _light_stop


func light_progress() -> float:
	return _light


## Puts the light at t seconds in, with no clock running.
func seek_light(t: float) -> void:
	_kill_light()
	_set_light(clampf(t, 0.0, _light_total))


## The rect of every stop's label, local. For tests.
func label_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _skin == null:
		return out
	if _centers.size() != _moves.size() or not is_equal_approx(size.x, _width):
		_rebuild()
	var font: Font = _skin.font(&"label")
	var px: int = _skin.font_size(&"label")
	for i: int in _centers.size():
		var lw: float = font.get_string_size(_labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
		var side: float = _skin.num(&"stop_size") * (_skin.num(&"stop_next_scale") if _states[i] == NEXT else 1.0)
		var x: float = _label_x(_centers[i], side, lw)
		var h: float = font.get_height(px)
		out.append(Rect2(x, _centers[i].y - h * 0.5, lw, h))
	return out


## The path polyline. For tests.
func path_points() -> PackedVector2Array:
	return _path_all


## The stops as drawn: numbers, labels, tag text. For tests.
func label_text(stop: int) -> String:
	return _labels[stop - 1] if stop >= 1 and stop <= _labels.size() else ""


func state_of(stop: int) -> int:
	return _states[stop - 1] if stop >= 1 and stop <= _states.size() else LOCKED


## The stop under a point of this control, or 0. Locked stops count.
func stop_at(point: Vector2) -> int:
	if _skin == null:
		return 0
	var reach: float = maxf(_skin.num(&"stop_size"), _skin.num(&"touch_min")) * 0.5
	var best: int = 0
	var best_gap: float = INF
	for i: int in _centers.size():
		var gap: float = point.distance_to(_centers[i])
		var limit: float = reach
		if _states[i] == NEXT:
			limit = reach * _skin.num(&"stop_next_scale")
		if gap <= limit and gap < best_gap:
			best = i + 1
			best_gap = gap
	return best


# Skin hooks.

func _make_icon() -> SkinIcon:
	return null


func _on_setup() -> void:
	pass


## Draws a stop's face (and its ring or glow) at center, side wide.
func _draw_face(_center: Vector2, _side: float, _state: int, _glow: float) -> void:
	pass


## Draws the path: all of it, then the lit part.
func _draw_path() -> void:
	pass


## The color of the number on a face of this state.
func _number_color(_state: int) -> Color:
	return _skin.color(&"ink")


## The light's growth of a stop: 1 at rest, up to the skin's peak.
func _light_scale(_t: float) -> float:
	return 1.0


## The glow of a stop's light, 0 for skins that grow instead.
func _light_glow(_t: float) -> float:
	return 0.0


# Layout.

func _rebuild() -> void:
	if _skin == null:
		return
	_width = size.x
	var count: int = _moves.size()
	_centers.resize(count)
	_labels.resize(count)
	_numbers.resize(count)
	var pad: float = _skin.num(&"map_pad")
	var pitch: float = _skin.num(&"map_pitch")
	var height: float = preferred_height(_width)
	custom_minimum_size = Vector2(0.0, height)
	var role: StringName = &"label"
	for i: int in count:
		_centers[i] = _point_at(float(i + 1), _width, height, pad, pitch)
		_numbers[i] = str(i + 1)
		_labels[i] = UiCopy.stop_card_moves(_skin, role, _moves[i])
	_build_path()
	queue_redraw()


func _point_at(index: float, width: float, height: float, pad: float, pitch: float) -> Vector2:
	var x: float = width * 0.5 + _skin.num(&"map_amplitude") * width * sin(index * _skin.num(&"map_phase"))
	var y: float = height - pad - (index - 1.0) * pitch
	return Vector2(x, y)


## The whole path and its lit part (from stop 1 up to the next stop).
func _build_path() -> void:
	_path_all.clear()
	_path_lit.clear()
	var count: int = _moves.size()
	if _skin == null or count < 2:
		return
	var height: float = preferred_height(_width)
	var pad: float = _skin.num(&"map_pad")
	var pitch: float = _skin.num(&"map_pitch")
	var lit_to: int = 1
	for i: int in count:
		if _states[i] == BEATEN or _states[i] == NEXT:
			lit_to = i + 1
	var steps: int = (count - 1) * PATH_STEPS
	for s: int in steps + 1:
		var index: float = 1.0 + float(s) / float(PATH_STEPS)
		var point: Vector2 = _point_at(index, _width, height, pad, pitch)
		_path_all.append(point)
		if index <= float(lit_to) + 0.0001:
			_path_lit.append(point)


# Drawing.

func _draw() -> void:
	if _skin == null or _centers.size() != _moves.size():
		return
	_draw_path()
	var number_font: Font = _skin.font(&"title")
	var number_px: int = _skin.font_size(&"title")
	var label_font: Font = _skin.font(&"label")
	var label_px: int = _skin.font_size(&"label")
	var base: float = _skin.num(&"stop_size")
	var icon_side: float = base * 0.32
	for i: int in _centers.size():
		var state: int = _states[i]
		var scale: float = _skin.num(&"stop_next_scale") if state == NEXT else 1.0
		var glow: float = 0.0
		if i + 1 == _light_stop:
			scale *= _light_scale(_light)
			glow = _light_glow(_light)
		var side: float = base * scale
		var center: Vector2 = _centers[i]
		_draw_face(center, side, state, glow)
		var mark: bool = state == BEATEN or state == LOCKED
		var number_y: float = center.y - (side * 0.15 if mark else 0.0)
		var ink: Color = _number_color(state)
		var text: String = _numbers[i]
		var w: float = number_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, number_px).x
		var baseline: float = number_y + FontMetrics.CAP_HEIGHT * float(number_px) * 0.5
		draw_string(number_font, Vector2(center.x - w * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, number_px, ink)
		if mark:
			var icon: SkinIcon = _tick if state == BEATEN else _lock
			icon.size = Vector2(icon_side, icon_side)
			icon.call(&"draw_on", self, Vector2(center.x - icon_side * 0.5, center.y + side * 0.24 - icon_side * 0.5), ink)
		var label: String = _labels[i]
		var lw: float = label_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_px).x
		# Beside the stop, its middle on the stop's center, space_m off the
		# edge, on the side toward the middle of the map so it stays inside the
		# content column and clear of the path, which leaves up and down.
		var label_x: float = _label_x(center, side, lw)
		var label_base: float = center.y + (label_font.get_ascent(label_px) - label_font.get_descent(label_px)) * 0.5
		draw_string(label_font, Vector2(label_x, label_base), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label_px, _skin.color(&"ink_muted"))
		if state == NEXT:
			_draw_tag(center, side, label_font, label_px)


## Extra depth under a face (Gumdrop's lip),
func _face_lip() -> float:
	return 0.0


func _label_x(center: Vector2, side: float, label_width: float) -> float:
	var gap: float = _skin.num(&"space_m")
	if center.x > _width * 0.5:
		return center.x - side * 0.5 - gap - label_width
	return center.x + side * 0.5 + gap


func _draw_tag(center: Vector2, side: float, font: Font, font_px: int) -> void:
	var pad: float = _skin.num(&"space_s")
	var tw: float = font.get_string_size(_tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px).x
	var rect: Rect2 = Rect2(Vector2.ZERO, Vector2(tw + pad * 2.0, font.get_height(font_px) + _skin.num(&"space_xs")))
	rect.position = Vector2(center.x - rect.size.x * 0.5, center.y - side * 0.5 - _skin.num(&"space_xs") - rect.size.y)
	_draw_tag_box(rect)
	draw_string(font, Vector2(rect.position.x + pad, rect.position.y + (rect.size.y - font.get_height(font_px)) * 0.5 + font.get_ascent(font_px)), _tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px, _skin.color(&"badge_ink"))


func _draw_tag_box(rect: Rect2) -> void:
	draw_rect(rect, _skin.color(&"badge"))


# The light.

func _start_light(stop: int) -> void:
	_kill_light()
	_light_stop = stop
	var spec: Dictionary = _skin.motion_spec(&"map_light")
	_light_total = float(spec.get("duration", 0.0))
	_set_light(0.0)
	if _light_total <= 0.0 or (Motion.bind_tweens and not is_inside_tree()):
		_set_light(_light_total)
		return
	_tween = create_tween() if Motion.bind_tweens else (Engine.get_main_loop() as SceneTree).create_tween()
	_tween.tween_method(_set_light, 0.0, _light_total, _light_total)
	_tween.tween_callback(_end_light)


## The light at t seconds: the spec's easing over its duration gives _light,
## 0 at the start and 1 at the end, so a skin's peak is its own curve of that.
func _set_light(t: float) -> void:
	var spec: Dictionary = _skin.motion_spec(&"map_light")
	var trans: Tween.TransitionType = int(spec.get("trans", Tween.TRANS_LINEAR)) as Tween.TransitionType
	var ease_type: Tween.EaseType = int(spec.get("ease", Tween.EASE_OUT)) as Tween.EaseType
	_light = float(Tween.interpolate_value(0.0, 1.0, t, _light_total, trans, ease_type)) if _light_total > 0.0 else 1.0
	queue_redraw()


func _end_light() -> void:
	_tween = null
	_light_stop = 0
	queue_redraw()


func _kill_light() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


# Input.

func _gui_input(event: InputEvent) -> void:
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null:
		if _tap.held:
			_travel += drag.relative.length()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if _tap.held and motion.device != InputEvent.DEVICE_ID_EMULATION:
			_travel += motion.relative.length()
		return
	var result: int = _tap.read(event, size)
	if result == TapInput.PRESSED:
		_press_at = _event_position(event)
		_travel = 0.0
	elif result == TapInput.TAPPED:
		var at: Vector2 = _event_position(event)
		var moved: float = maxf(_travel, at.distance_to(_press_at))
		if moved <= TAP_SLOP:
			var stop: int = stop_at(_press_at)
			if stop > 0:
				stop_pressed.emit(stop)
	# No event is accepted, so the scroll container reads every drag.


static func _event_position(event: InputEvent) -> Vector2:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		return touch.position
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		return button.position
	return Vector2.ZERO


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED:
			if _skin != null and not is_equal_approx(size.x, _width):
				_rebuild()
		NOTIFICATION_PREDELETE:
			_kill_light()

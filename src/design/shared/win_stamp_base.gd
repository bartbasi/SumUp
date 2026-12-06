extends SkinWinStamp
## What the three win stamps share (DESIGN_SYSTEM.md 15.7): the pop of the stamp
## body, the clock, and the burst timeline. The body is a child control scaled
## from win_pop's from_scale; the burst is drawn by this control around it. The
## timeline is time pure: play() starts one clock, seek_play(t) sets a time with
## no clock, so tests and captures show any moment.

const FontMetrics: GDScript = preload("res://src/design/shared/font_metrics.gd")

## The body: a child that calls back to the skin to draw itself.
class Body extends Control:
	var paint: Callable = Callable()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)

var _skin: SkinData = null
var _body: Body = null
var _tick: SkinIcon = null
var _t: float = 0.0
var _total: float = 0.0
var _tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(skin: SkinData) -> void:
	_skin = skin
	var side: float = skin.num(&"win_stamp")
	custom_minimum_size = Vector2(side, side)
	size = Vector2(side, side)
	if _body == null:
		_body = Body.new()
		_body.name = "Body"
		_body.paint = _paint_body
		add_child(_body)
		_tick = _make_icon()
		_body.add_child(_tick)
	_body.size = Vector2(side, side)
	_body.pivot_offset = Vector2(side, side) * 0.5
	_tick.setup(skin)
	_tick.set_icon(&"tick")
	var tick_side: float = side * 0.5
	_tick.size = Vector2(tick_side, tick_side)
	_tick.position = (Vector2(side, side) - Vector2(tick_side, tick_side)) * 0.5
	_tick.set_color(_tick_color())
	_tick.visible = _icon_tick()
	_total = _timeline_total()
	_t = _total
	_apply()


func play() -> float:
	if _skin == null:
		return 0.0
	_kill()
	_t = 0.0
	_apply()
	if _total <= 0.0 or (Motion.bind_tweens and not is_inside_tree()):
		_t = _total
		_apply()
		return _total
	_tween = create_tween() if Motion.bind_tweens else (Engine.get_main_loop() as SceneTree).create_tween()
	_tween.tween_method(_set_time, 0.0, _total, _total)
	_tween.tween_callback(_done)
	return _total


## Puts the stamp at t seconds into its play, with no clock running.
func seek_play(t: float) -> void:
	_kill()
	_t = clampf(t, 0.0, _total)
	_apply()


## The length of one play in seconds.
func total_time() -> float:
	return _total


## The opacity of the body now.
func body_alpha() -> float:
	return _body.modulate.a if _body != null else 1.0


## The scale of the body now.
func body_scale() -> float:
	return _body.scale.x if _body != null else 1.0


# Skin hooks.

func _make_icon() -> SkinIcon:
	return null


## Whether the tick is the icon; a skin that draws its own tick says false.
func _icon_tick() -> bool:
	return true


func _tick_color() -> Color:
	return _skin.color(&"ink_dark")


## Seconds the burst needs after the pop starts.
func _burst_total() -> float:
	return 0.0


## Draws the burst at t seconds (this control's space).
func _draw_burst(_time: float) -> void:
	pass


## Draws the stamp's body on item (its own space).
func _paint_body(_item: Control) -> void:
	pass


# Timeline.

func _timeline_total() -> float:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	return maxf(float(spec.get("duration", 0.0)), _burst_total())


## Eased 0 to 1 progress of a part that starts at delay and takes time.
func _eased(delay: float, time: float) -> float:
	if time <= 0.0:
		return 1.0
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var trans: Tween.TransitionType = int(spec.get("trans", Tween.TRANS_LINEAR)) as Tween.TransitionType
	var ease_type: Tween.EaseType = int(spec.get("ease", Tween.EASE_OUT)) as Tween.EaseType
	var local: float = clampf(_t - delay, 0.0, time)
	return float(Tween.interpolate_value(0.0, 1.0, local, time, trans, ease_type))


## Plain 0 to 1 progress of a part, for fades.
func _linear(delay: float, time: float) -> float:
	if time <= 0.0:
		return 1.0
	return clampf((_t - delay) / time, 0.0, 1.0)


func _set_time(t: float) -> void:
	_t = t
	_apply()


func _apply() -> void:
	var spec: Dictionary = _skin.motion_spec(&"win_pop")
	var from_scale: float = maxf(float(spec.get("from_scale", 1.0)), Motion.MIN_SCALE)
	var e: float = _eased(0.0, float(spec.get("duration", 0.0)))
	var pop: float = lerpf(from_scale, 1.0, e)
	_body.scale = Vector2(pop, pop)
	# Skins with no from_scale (Slate, Nova) pop in by fading alone.
	_body.modulate.a = clampf(e * 2.0, 0.0, 1.0)
	queue_redraw()


func _done() -> void:
	_tween = null


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _draw() -> void:
	if _skin != null and _t < _total:
		_draw_burst(_t)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_kill()

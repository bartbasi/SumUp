extends "res://src/skins/common/reward_layer.gd"
## Gumdrop's sugar burst (DESIGN_SYSTEM.md 15.5): candy dots in the tile ramp
## colors, rings, an outline wave through the cells the chain ran over, glints,
## a tint over the tray and a small shake at the top. Quad out throughout.
## Dots are the one CPUParticles2D; rings, the wave, glints and the tint are
## _draw.

## Shake path, in shares of its amplitude, one point per turn (L4: each turn
## takes shake_time / 4 = 0.07 s, so the board never turns faster).
const SHAKE_PATH: PackedFloat32Array = [0.0, 1.0, -0.8, 0.5, 0.0]
## Where the glints sit round the result tile, in turns, and how long each lasts.
const GLINT_TURNS: PackedFloat32Array = [0.08, 0.41, 0.75]
const GLINT_TIME: float = 0.30
const GLINT_GAP: float = 0.08
## Distance of a glint from the tile center, in tile sides, and its arm length.
const GLINT_RADIUS: float = 0.62
const GLINT_ARM: float = 0.16
const WAVE_ALPHA: float = 0.55
## The pulse is this many tile sides wide at rest, and grows by the wave scale
## (1.06 to 1.14) over WAVE_GAIN times its excess.
const WAVE_REACH: float = 1.1
const WAVE_GAIN: float = 4.0

var _ring_count: int = 0
var _tint_box: StyleBoxFlat = null
var _color: Color = Color.WHITE
var _total: float = 0.0
var _glint_points: PackedVector2Array = PackedVector2Array()
var _glint_colors: PackedColorArray = PackedColorArray()


func _build() -> void:
	_total = num("duration") + num("time_step") * float(extra_steps)
	_color = skin.color(StringName("reward_%d" % level))
	_ring_count = roundi(scaled(num("rings") + floorf(float(extra_steps) * num("ring_step"))))
	_prepare_rings(_ring_count)
	_tint_box = StyleBoxFlat.new()
	_tint_box.anti_aliasing = true
	var count: int = roundi(scaled(num("dots") + float(extra_steps) * num("dots_step")))
	var seconds: float = num("dot_time") + num("time_step") * float(extra_steps)
	_make_particles(count, num("dot_size") * side, (num("dot_reach") + num("reach_step") * float(extra_steps)) * side, seconds, skin.tile_fill, false)


func _step(local: float) -> void:
	var amplitude: float = (num("shake") + num("shake_step") * float(extra_steps)) * _intensity()
	var shake_time: float = num("shake_time")
	if amplitude > 0.0 and shake_time > 0.0 and local > 0.0 and local < shake_time:
		var turns: int = SHAKE_PATH.size() - 1
		var position: float = local / shake_time * float(turns)
		var index: int = mini(int(position), turns - 1)
		var share: float = lerpf(SHAKE_PATH[index], SHAKE_PATH[index + 1], position - float(index))
		board_shift = Vector2(amplitude * share, 0.0)


func _draw_effect(local: float) -> void:
	# Tint first, under everything else.
	var tint: float = num("tint") * _intensity()
	if tint > 0.0:
		var amount: float = envelope(local, 0.0, num("tint_in"), num("tint_out"))
		if amount > 0.0:
			var tint_color: Color = _color
			tint_color.a = tint * amount
			_tint_box.bg_color = tint_color
			_tint_box.set_corner_radius_all(roundi(skin.num(&"tray_radius") * unit))
			_tint_box.draw(get_canvas_item(), board_rect)
	_draw_wave(local)
	_draw_rings(local)
	_draw_glints(local)


## A soft pulse of the level's color on each cell the chain ran over, one after
## the other along the chain, swelling to the wave scale and back in wave_time.
## One texture, so every pulse is one draw call.
func _draw_wave(local: float) -> void:
	var count: int = chain_centers.size()
	var wave_time: float = num("wave_time")
	if count == 0 or wave_time <= 0.0:
		return
	var stagger: float = fitted_gap(num("wave_stagger"), count, wave_time, _total)
	var peak: float = num("wave") - 1.0
	var texture: Texture2D = soft_texture()
	for i: int in count:
		var progress: float = span(local, stagger * float(i), wave_time)
		if progress <= 0.0 or progress >= 1.0:
			continue
		var pulse: float = sin(PI * progress)
		var grown: float = side * (WAVE_REACH + peak * pulse * WAVE_GAIN)
		var color: Color = _color
		color.a = WAVE_ALPHA * pulse
		draw_texture_rect(texture, Rect2(chain_centers[i] - Vector2(grown, grown) * 0.5, Vector2(grown, grown)), false, color)


## Rings grow from the result tile's edge to ring_reach tile sides, quad out,
## fading as they go. All rings are one mesh and one draw call.
func _draw_rings(local: float) -> void:
	var ring_time: float = num("ring_time")
	if _ring_count <= 0 or ring_time <= 0.0:
		return
	var gap: float = fitted_gap(num("ring_gap"), _ring_count, ring_time, _total)
	var reach: float = num("ring_reach") * side
	var width: float = num("ring_w") * unit
	for i: int in _ring_count:
		var progress: float = span(local, gap * float(i), ring_time)
		if progress <= 0.0 or progress >= 1.0:
			_hide_ring(i)
			continue
		var color: Color = _color
		color.a = 1.0 - progress
		_set_ring(i, result_center, lerpf(side * 0.5, reach, eased(progress)), width, color)
	_draw_rings_mesh()


## Small four point sparkles round the result tile, one after another, in one
## draw call.
func _draw_glints(local: float) -> void:
	var count: int = mini(roundi(scaled(num("glints"))), GLINT_TURNS.size())
	if count <= 0:
		return
	var white: Color = skin.color(&"shine")
	_glint_points.resize(count * 4)
	_glint_colors.resize(count * 2)
	var shown: bool = false
	for i: int in count:
		var progress: float = span(local, GLINT_GAP * float(i), GLINT_TIME)
		var pulse: float = sin(PI * progress) if progress > 0.0 and progress < 1.0 else 0.0
		var angle: float = TAU * GLINT_TURNS[i]
		var center: Vector2 = result_center + Vector2(cos(angle), sin(angle)) * side * GLINT_RADIUS
		var arm: float = side * GLINT_ARM * pulse
		var color: Color = white
		color.a = pulse
		shown = shown or pulse > 0.0
		_glint_points[i * 4] = center - Vector2(arm, 0.0)
		_glint_points[i * 4 + 1] = center + Vector2(arm, 0.0)
		_glint_points[i * 4 + 2] = center - Vector2(0.0, arm)
		_glint_points[i * 4 + 3] = center + Vector2(0.0, arm)
		_glint_colors[i * 2] = color
		_glint_colors[i * 2 + 1] = color
	if shown:
		draw_multiline_colors(_glint_points, _glint_colors, maxf(1.0, num("ring_w") * 0.4 * unit), true)

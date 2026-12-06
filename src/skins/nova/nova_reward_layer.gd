extends "res://src/skins/common/reward_layer.gd"
## Nova's bloom (DESIGN_SYSTEM.md 15.5): rings expand, sparks drift, the result
## orb blooms, a faint wash lies over the board and, at the top, the board
## breathes by a hair. Slow, soft, sine out. Sparks are the one
## CPUParticles2D; the rest is _draw.

## The breath rises in this long and returns over breath_time (L5: at most 1.014).
const BREATH_RISE: float = 0.30
## The bloom's halo reaches this many orb radii per point of bloom, at its peak.
const BLOOM_REACH: float = 0.65
const BLOOM_ALPHA: float = 0.55
## Share of ring_time the bloom takes.
const BLOOM_SHARE: float = 0.8

var _color: Color = Color.WHITE
var _ring_count: int = 0
var _total: float = 0.0


func _build() -> void:
	_color = skin.color(StringName("reward_%d" % level))
	var cap: int = roundi(num("ring_cap"))
	_ring_count = mini(roundi(scaled(num("rings") + floorf(float(extra_steps) * num("ring_step")))), cap if cap > 0 else 99)
	var spark_seconds: float = num("spark_time") + num("time_step") * float(extra_steps)
	# Sparks may outlast the row's length at the low levels (spark_time 1.10
	# against a length of 0.90), so the layer lives until its last part ends.
	life = maxf(life, delay + spark_seconds)
	_total = life - delay
	_prepare_rings(_ring_count)
	var count: int = roundi(scaled(num("sparks") + float(extra_steps) * num("sparks_step")))
	var white: Color = skin.color(StringName("reward_5"))
	_make_particles(count, num("spark_size") * unit, num("spark_reach") * side, spark_seconds, PackedColorArray([_color, white, _color.lerp(white, 0.5)]), false)


func _step(local: float) -> void:
	var breath: float = num("breath") - 1.0
	var breath_time: float = num("breath_time")
	if breath <= 0.0 or local <= 0.0 or local >= BREATH_RISE + breath_time:
		return
	var amount: float = 0.0
	if local < BREATH_RISE:
		amount = eased(local / BREATH_RISE)
	else:
		amount = 1.0 - eased((local - BREATH_RISE) / breath_time)
	board_scale = 1.0 + breath * _intensity() * amount


func _draw_effect(local: float) -> void:
	var wash: float = num("wash") * _intensity()
	if wash > 0.0:
		var amount: float = envelope(local, 0.0, num("wash_in"), num("wash_out"))
		if amount > 0.0:
			var color: Color = _color
			color.a = wash * amount
			draw_texture_rect(soft_texture(), board_rect, false, color)
	_draw_bloom(local)
	_draw_rings(local)


## A halo of the level's light round the result orb, swelling and fading.
func _draw_bloom(local: float) -> void:
	var progress: float = span(local, 0.0, num("ring_time") * BLOOM_SHARE)
	if progress <= 0.0 or progress >= 1.0:
		return
	var pulse: float = sin(PI * progress)
	var radius: float = side * 0.5 * (1.0 + num("bloom") * BLOOM_REACH * pulse)
	var color: Color = _color
	color.a = BLOOM_ALPHA * pulse
	draw_texture_rect(soft_texture(), Rect2(result_center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


## Rings from the orb's edge out to ring_reach orbs, sine out, fading. All rings are one mesh and one draw call.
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

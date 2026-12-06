extends Control
## The board's part of a chain reward after the lift (DESIGN_SYSTEM.md 15.5):
## one Control laid over the board, drawn in _draw, plus at most one
## CPUParticles2D for the dots or sparks. The board view makes one per reward,
## steps it on its own clock with advance(), and frees it when advance() says
## it is over or cut() has faded it out (15.2 L6: at most 1.8 s). The skins
## extend this and draw their own look in _draw_effect().
##
## The layer is a layer above the tiles: it never touches a tile. Its only
## reach into the board is board_shift and board_scale, which the view applies
## to the whole tile stack (L4 and L5 limits, checked by tools/reward_check.gd).
##
## Times are seconds from the lift. Nothing runs before the skin's `delay`.

## The fade that cuts a reward when the next move starts (DESIGN_SYSTEM.md 15.5).
const CUT_FADE: float = 0.12
const SOFT_SIZE: int = 64
## Points round a ring, vertex rows across it, and the soft edge in px.
const RING_POINTS: int = 72
const RING_ROWS: int = 4
const RING_FEATHER: float = 0.75
## The level the reward is at its strongest at, and the step the per step
## extras start above (GDD 11.6).
const TOP_LEVEL: int = 5
const BASE_STEP: int = 5

static var _dot_texture: ImageTexture = null
static var _soft_texture: ImageTexture = null

var skin: SkinData = null
var level: int = 1
## Steps above 5, level 5 only: each adds its "per step" amounts.
var extra_steps: int = 0
var delay: float = 0.0
## Seconds since the lift.
var time: float = 0.0
## Seconds from the lift until the layer has nothing left to show.
var life: float = 0.0
var board_shift: Vector2 = Vector2.ZERO
var board_scale: float = 1.0

# Geometry, set by the view every frame, so a resize moves the effect with the board.
var result_center: Vector2 = Vector2.ZERO
var side: float = 1.0
var unit: float = 1.0
var board_rect: Rect2 = Rect2()
var chain_centers: PackedVector2Array = PackedVector2Array()
## The cells the reward is for, so the view can follow a resize.
var chain_cells: Array[Vector2i] = []
var result_cell: Vector2i = Vector2i(-1, -1)

var _row: Dictionary = {}
## Every ring of a reward is one triangle mesh, so all rings are one draw call.
## A ring is a band of RING_POINTS steps with four vertex rows across it (soft
## outer edge, outer edge, inner edge, soft inner edge). A ring that is not
## showing collapses to its center, so the arrays never change size.
var _ring_indices: PackedInt32Array = PackedInt32Array()
var _ring_points: PackedVector2Array = PackedVector2Array()
var _ring_colors: PackedColorArray = PackedColorArray()
var _ring_slots: int = 0
var _cut_at: float = -1.0
var _particles: CPUParticles2D = null
var _particles_started: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Begins the reward. step is the chain's step; it only counts at level 5. Call
## set_geometry() first: the particles are sized from the tile side.
func start(p_skin: SkinData, p_level: int, step: int) -> void:
	skin = p_skin
	level = clampi(p_level, 1, TOP_LEVEL)
	extra_steps = maxi(step - BASE_STEP, 0) if level == TOP_LEVEL else 0
	_row = skin.motion_spec(StringName("reward_%d" % level))
	delay = num("delay")
	life = return_time()
	time = 0.0
	_build()


## Seconds from the lift until the board is free of the reward: delay plus the
## row's length at this step. Every part of the effect ends by then.
func return_time() -> float:
	return delay + num("duration") + num("time_step") * float(extra_steps)


## The effect scale for every count and amplitude (DESIGN_SYSTEM.md 15.2 L7).
## 1 while v2 has no reduced effects setting. A setting would return less here
## and every effect would follow, down to the level 1 look at 0.
func _intensity() -> float:
	return 1.0


## A count or an amplitude after the effect scale.
func scaled(value: float) -> float:
	return value * _intensity()


## Fades the reward out over CUT_FADE and then ends it. The board is not
## touched; only the layer goes.
func cut() -> void:
	if _cut_at < 0.0:
		_cut_at = time
		if _particles != null:
			_particles.emitting = false


func is_cut() -> bool:
	return _cut_at >= 0.0


## Steps the reward. Returns false when it is over and the view should free it.
func advance(delta: float) -> bool:
	time += delta
	var fade: float = 1.0
	if _cut_at >= 0.0:
		fade = 1.0 - (time - _cut_at) / CUT_FADE
		if fade <= 0.0:
			board_shift = Vector2.ZERO
			board_scale = 1.0
			return false
	elif time >= life:
		board_shift = Vector2.ZERO
		board_scale = 1.0
		return false
	modulate.a = fade
	board_shift = Vector2.ZERO
	board_scale = 1.0
	_step(time - delay)
	board_shift *= fade
	board_scale = 1.0 + (board_scale - 1.0) * fade
	if _particles != null:
		_particles.position = result_center
		if not _particles_started and time >= delay and _cut_at < 0.0:
			_particles_started = true
			_particles.emitting = true
	queue_redraw()
	return true


## The geometry the effect draws in, from the view. Cheap; called each frame.
func set_geometry(p_center: Vector2, p_side: float, p_unit: float, p_board: Rect2) -> void:
	result_center = p_center
	side = p_side
	unit = p_unit
	board_rect = p_board


## Nodes this layer holds, itself included, for tests.
func node_count() -> int:
	return 1 + get_child_count()


func _draw() -> void:
	if skin == null:
		return
	var local: float = time - delay
	if local < 0.0:
		return
	_draw_effect(local)


## A number of the row, 0 when the skin does not list it.
func num(key: String) -> float:
	return float(_row.get(key, 0.0))


## 0 to 1 progress of something that starts at start and runs for length.
static func span(local: float, start: float, length: float) -> float:
	if length <= 0.0:
		return 1.0 if local >= start else 0.0
	return clampf((local - start) / length, 0.0, 1.0)


## The row's easing of a 0 to 1 progress.
func eased(progress: float) -> float:
	var trans: Tween.TransitionType = int(_row.get("trans", Tween.TRANS_LINEAR)) as Tween.TransitionType
	var ease_type: Tween.EaseType = int(_row.get("ease", Tween.EASE_OUT)) as Tween.EaseType
	return float(Tween.interpolate_value(0.0, 1.0, clampf(progress, 0.0, 1.0), 1.0, trans, ease_type))


## One rise and one fall, 0 to 1 to 0: rise_time up, then fall_time down.
## Starts at start (L1 and L2: one rise, one fall, in sequence).
static func envelope(local: float, start: float, rise_time: float, fall_time: float) -> float:
	var t: float = local - start
	if t <= 0.0:
		return 0.0
	if t < rise_time:
		return t / maxf(rise_time, 0.0001)
	var down: float = 1.0 - (t - rise_time) / maxf(fall_time, 0.0001)
	return clampf(down, 0.0, 1.0)


## Spacing that keeps count things that each last each_time inside total
## seconds, never wider than the skin's gap.
static func fitted_gap(gap: float, count: int, each_time: float, total: float) -> float:
	if count <= 1:
		return gap
	return minf(gap, maxf(total - each_time, 0.0) / float(count - 1))


## Makes room for count rings, all hidden.
func _prepare_rings(count: int) -> void:
	_ring_slots = maxi(count, 0)
	var verts: int = _ring_slots * RING_POINTS * RING_ROWS
	_ring_points.resize(verts)
	_ring_colors.resize(verts)
	_ring_points.fill(Vector2.ZERO)
	_ring_colors.fill(Color(1.0, 1.0, 1.0, 0.0))
	_ring_indices.clear()
	for slot: int in _ring_slots:
		var base: int = slot * RING_POINTS * RING_ROWS
		for i: int in RING_POINTS:
			var next: int = (i + 1) % RING_POINTS
			for row: int in RING_ROWS - 1:
				var a: int = base + i * RING_ROWS + row
				var b: int = base + next * RING_ROWS + row
				_ring_indices.append_array(PackedInt32Array([a, b, a + 1, b, b + 1, a + 1]))


## Shows ring slot as a circle width px wide.
func _set_ring(slot: int, center: Vector2, radius: float, width: float, color: Color) -> void:
	var base: int = slot * RING_POINTS * RING_ROWS
	var half: float = maxf(width * 0.5, RING_FEATHER)
	var clear: Color = color
	clear.a = 0.0
	var outer_soft: float = radius + half + RING_FEATHER
	var outer: float = radius + half - RING_FEATHER
	var inner: float = maxf(radius - half + RING_FEATHER, 0.0)
	var inner_soft: float = maxf(radius - half - RING_FEATHER, 0.0)
	for i: int in RING_POINTS:
		var angle: float = TAU * float(i) / float(RING_POINTS)
		var direction: Vector2 = Vector2(cos(angle), sin(angle))
		var at: int = base + i * RING_ROWS
		_ring_points[at] = center + direction * outer_soft
		_ring_points[at + 1] = center + direction * outer
		_ring_points[at + 2] = center + direction * inner
		_ring_points[at + 3] = center + direction * inner_soft
		_ring_colors[at] = clear
		_ring_colors[at + 1] = color
		_ring_colors[at + 2] = color
		_ring_colors[at + 3] = clear


## Hides ring slot.
func _hide_ring(slot: int) -> void:
	var base: int = slot * RING_POINTS * RING_ROWS
	if _ring_colors[base + 1].a == 0.0:
		return
	for k: int in RING_POINTS * RING_ROWS:
		_ring_points[base + k] = Vector2.ZERO
		_ring_colors[base + k] = Color(1.0, 1.0, 1.0, 0.0)


## Draws every ring in one call.
func _draw_rings_mesh() -> void:
	if _ring_slots > 0:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _ring_indices, _ring_points, _ring_colors)


## Per skin: set life and make the particles.
func _build() -> void:
	pass


## Per skin: set board_shift and board_scale for this moment.
func _step(_local: float) -> void:
	pass


## Per skin: draw the effect at local seconds after the delay.
func _draw_effect(_local: float) -> void:
	pass


## One CPUParticles2D that bursts once from the result tile when the delay is
## over. count dots of px size, flying at most reach_px out over seconds with
## a quad out slow down, fading as they go. colors is the random pick of dot
## colors (each at full alpha).
func _make_particles(count: int, px: float, reach_px: float, seconds: float, colors: PackedColorArray, soft: bool) -> void:
	if count <= 0 or seconds <= 0.0:
		return
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = count
	particles.lifetime = seconds
	particles.lifetime_randomness = 0.0
	particles.local_coords = true
	particles.texture = soft_texture() if soft else dot_texture()
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = maxf(side * 0.3, 1.0)
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	# Velocity falls linearly to 0 at the end, so a particle goes v * seconds / 2.
	var fastest: float = 2.0 * reach_px / seconds
	particles.initial_velocity_max = fastest
	particles.initial_velocity_min = fastest * 0.55
	particles.damping_min = fastest / seconds
	particles.damping_max = fastest / seconds
	var scale_px: float = px / float(SOFT_SIZE)
	particles.scale_amount_min = scale_px
	particles.scale_amount_max = scale_px
	var gradient: Gradient = Gradient.new()
	var offsets: PackedFloat32Array = PackedFloat32Array()
	for i: int in colors.size():
		offsets.append(float(i) / float(maxi(colors.size() - 1, 1)))
	gradient.offsets = offsets
	gradient.colors = colors
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	particles.color_initial_ramp = gradient
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	particles.color_ramp = fade
	add_child(particles)
	_particles = particles


## A hard edged disc, 1 px soft, white, for dots.
static func dot_texture() -> ImageTexture:
	if _dot_texture == null:
		_dot_texture = _make_texture(false)
	return _dot_texture


## A soft round glow, white, for blooms, washes and sparks.
static func soft_texture() -> ImageTexture:
	if _soft_texture == null:
		_soft_texture = _make_texture(true)
	return _soft_texture


static func _make_texture(soft: bool) -> ImageTexture:
	var image: Image = Image.create(SOFT_SIZE, SOFT_SIZE, false, Image.FORMAT_RGBA8)
	var half: float = float(SOFT_SIZE) * 0.5
	for y: int in SOFT_SIZE:
		for x: int in SOFT_SIZE:
			var distance: float = Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var alpha: float = 0.0
			if soft:
				var edge: float = clampf(1.0 - distance, 0.0, 1.0)
				alpha = edge * edge * (3.0 - 2.0 * edge)
			else:
				alpha = clampf((1.0 - distance) * half, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)

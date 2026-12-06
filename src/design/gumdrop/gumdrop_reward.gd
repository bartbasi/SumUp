extends "res://src/design/shared/reward_base.gd"
## Gumdrop's reward lane (DESIGN_SYSTEM.md 15.4): a candy pill in the HUD's top
## row band, full content width (reward_lane_top under the HUD's top,
## reward_lane_height tall, reward_lane_pad inside), its fill the level color
## with a darker lip, its text and star in ink_dark, the word in the title
## role. At level 5 the fill runs through the tile ramp colors 2, 4, 8 and so
## on, one color every RAMP_STEP seconds (L1), with a rim in reward_5 (the
## halo of the level row). The second beat shrinks the pill to its content.
## On the challenge screen the same pill sits centered in the band.

const Candy: GDScript = preload("res://src/design/gumdrop/gumdrop_candy.gd")
const GumdropIcon: GDScript = preload("res://src/design/gumdrop/gumdrop_icon.gd")
const ThemeKit: GDScript = preload("res://src/design/shared/theme_kit.gd")

## Seconds each ramp color of level 5 holds (DESIGN_SYSTEM.md 15.4). The spec
## gives this timing in its text and no token carries it yet.
const RAMP_STEP: float = 0.5
## The ramp colors the fill walks: the tiles 2 to 1024, exponents 1 to 10.
const RAMP_LAST: int = 10

var _pill: StyleBoxFlat = null
var _rim: StyleBoxFlat = null


func _on_setup() -> void:
	var lip: float = _skin.num(&"button_lip")
	var radius: float = _skin.num(&"reward_lane_height") * 0.5
	_pill = Candy.raised(Color.WHITE, Color.WHITE, radius, lip)
	_rim = ThemeKit.outline(Color.WHITE, _skin.num(&"hairline"), radius + _skin.num(&"hairline"))


func _word_role() -> StringName:
	return &"title"


func _star_def() -> Dictionary:
	return GumdropIcon.STAR


func _compact(_second_beat: bool) -> bool:
	# Both beats keep the full width, so no part of the HUD shows beside the pill.
	return false


func _lane_base(_lifted: bool) -> Rect2:
	var hud: Rect2 = _hud_local()
	var margin: float = _skin.num(&"board_margin")
	var height: float = _skin.num(&"reward_lane_height")
	var top: float = hud.position.y + _skin.num(&"reward_lane_top")
	if _band:
		top = hud.position.y + (hud.size.y - height) * 0.5
	return Rect2(hud.position.x + margin, top, hud.size.x - margin * 2.0, height)


func _face_height(lane: Rect2) -> float:
	return lane.size.y - _skin.num(&"button_lip")


func _ink(_level_now: int) -> Color:
	return _skin.color(&"ink_dark")


func _animated(level_now: int) -> bool:
	return level_now >= 5


## The pill's fill: the level color, or at level 5 the ramp color of the clock.
func _fill() -> Color:
	var level: int = _shown_level()
	if level >= 5:
		var step: int = int(floor(_clock / RAMP_STEP)) % RAMP_LAST
		return _skin.fill_for(1 + step)
	return _skin.color(LEVEL_COLORS[level - 1])


func _paint_lane(lane: Rect2, _bar_rect: Rect2, alpha: float) -> void:
	var fill: Color = _fill()
	_pill.bg_color = Color(fill, alpha)
	_pill.border_color = Color(fill.darkened(_skin.num(&"lip_darken")), alpha)
	draw_style_box(_pill, lane)
	var halo: float = float(_skin.motion_spec(LEVEL_MOTIONS[_shown_level() - 1]).get("halo", 0.0))
	if halo > 0.0:
		_rim.border_color = Color(_skin.color(&"reward_5"), alpha)
		draw_style_box(_rim, lane.grow(_skin.num(&"hairline")))

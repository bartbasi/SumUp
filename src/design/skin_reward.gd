class_name SkinReward extends Control
## The chain reward lane of one skin (docs/ARCHITECTURE.md 18.4, DESIGN_SYSTEM.md
## 15.4): the step word with its bonus, "Mix of N", and the star and free
## booster marks, shown while dragging and after the lift. Each skin
## subclasses it in src/design/<id>/. Screens get one from UiKit.make_reward()
## and use only the methods below.
##
## It is one overlay over the play screen: add it above the board and the HUD,
## size it to cover them (full rect), and call set_areas() on every layout.
## It never takes input and never blocks it (mouse filter ignore), and it
## draws only inside the lane its skin reserves, so it never covers the board,
## the finger area or the score.
##
## On the challenge screen pass the free band (the lane's own row, between the
## HUD and the next tiles, DESIGN_SYSTEM.md 15.4) as hud_rect: a rect no taller
## than reward_lane_height is read as that band, and the lane fills it.


const UiCopy: GDScript = preload("res://src/design/shared/ui_copy.gd")


## The words of the reward levels, plain and uncased: "" for 0, then Nice,
## Great, Superb, Amazing, Incredible (TH26). Lines the player reads are cased
## with the skin's rule.
static func word(level: int) -> String:
	var words: PackedStringArray = UiCopy.REWARD_WORDS
	if level < 1 or level >= words.size():
		return ""
	return words[level]


func setup(_skin: SkinData) -> void:
	_missing(&"setup")


## Where the lane may sit, as global rects: the board's, and the HUD's (the
## free band on the challenge screen). Call again on every layout.
func set_areas(_board_rect: Rect2, _hud_rect: Rect2) -> void:
	_missing(&"set_areas")


## While dragging: shows the reward the chain would earn now. null, or a reward
## of level 0, hides the lane. A running play is not interrupted by null; a new
## chain (a shown reward) takes the lane over with a cut.
func show_progress(_reward: ChainReward) -> void:
	_missing(&"show_progress")


## After the lift, for level 1 and up: plays the lane's part of the reward and
## returns the seconds until the lane is clear again (at most 2.8, L6).
func play(_reward: ChainReward) -> float:
	_missing(&"play")
	return 0.0


## The lines of the reward as the player reads them, in order: "Great +5",
## "Mix of 3", "+1 star", "Free booster" (TH26). While dragging, the lines
## showing now; during a play, every line the play shows.
func shown_text() -> PackedStringArray:
	_missing(&"shown_text")
	return PackedStringArray()


func _missing(method: StringName) -> void:
	var script: Script = get_script() as Script
	var path: String = script.resource_path if script != null else "?"
	push_error("%s does not implement SkinReward.%s()" % [path, method])

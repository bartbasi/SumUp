class_name SkinChallengeHud extends Control
## The challenge play screen's top of one skin (docs/ARCHITECTURE.md 18.4,
## DESIGN_SYSTEM.md 15.6): which challenge, the score, the target, the moves
## left and Pause. Each skin subclasses it in src/design/<id>/. Screens get one
## from UiKit.make_challenge_hud(), place it full width of the content column
## with its top on the safe area's top and height preferred_height() (more is
## fine: it stretches), and use only the signal and methods below.
##
## The HUD ignores the mouse except on its pause button. It lays out from its
## own rect only.

## The HUD's pause button was tapped.
signal pause_pressed()


func setup(_skin: SkinData) -> void:
	_missing(&"setup")


## Which challenge this is, how many there are, the move limit and the target.
## Resets the score to 0 and the moves left to moves.
func set_challenge(_stop: int, _count: int, _moves: int, _target: BigNum) -> void:
	_missing(&"set_challenge")


## The score and the moves left, and with them the progress toward the target.
## The score's size fits its slot (DESIGN_SYSTEM.md 2.6). To count the score
## up, call this with the new values first, then Motion.count_up on
## score_label().
func set_progress(_score: BigNum, _moves_left: int) -> void:
	_missing(&"set_progress")


## The context line while dragging ("Chain 6", highlight false) or a hint
## (highlight true), as SkinHud has it. A skin with no context row ignores it.
func set_context(_text: String, _highlight: bool) -> void:
	_missing(&"set_context")


## Where the screen puts a SkinTileView merge preview, sized to fill it. null
## when the skin shows the preview on the board.
func preview_slot() -> Control:
	_missing(&"preview_slot")
	return null


## The score label, for Motion.count_up.
func score_label() -> Label:
	_missing(&"score_label")
	return null


## The least height the HUD needs: the skin's challenge_hud_height.
func preferred_height() -> float:
	_missing(&"preferred_height")
	return 0.0


func _missing(method: StringName) -> void:
	var script: Script = get_script() as Script
	var path: String = script.resource_path if script != null else "?"
	push_error("%s does not implement SkinChallengeHud.%s()" % [path, method])

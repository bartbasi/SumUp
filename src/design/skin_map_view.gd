class_name SkinMapView extends Control
## The challenge map of one skin (docs/ARCHITECTURE.md 18.4, DESIGN_SYSTEM.md
## 15.8): a winding path of the challenge stops, stop 1 at the bottom. It is
## tall and a scroll container scrolls it. Each skin subclasses it in
## src/design/<id>/. Screens get one from UiKit.make_map_view().
##
## Stops are numbered from 1, like ChallengeProgress and the stop cards:
## stop_pressed(1) is the bottom stop. set_states() takes one state per stop in
## order, so states[0] is stop 1. The view draws everything itself in a few
## draw calls and reports taps; it never accepts input events, so a vertical
## drag still reaches the scroll container and scrolls it, and a drag is never
## a tap.

## A stop was tapped, locked ones too: the screen decides what a tap does. Once
## per tap, by finger or mouse.
signal stop_pressed(stop: int)


## moves[i] is stop i + 1's move limit; the stops are as many as moves has.
func setup(_skin: SkinData, _moves: PackedInt32Array) -> void:
	_missing(&"setup")


## One ChallengeProgress.StopState per stop. A stop that turned from NEXT to
## BEATEN lights up (map_light).
func set_states(_states: PackedInt32Array) -> void:
	_missing(&"set_states")


## The center of stop (1 to the count), in this control's space, for scrolling
## the Next stop into view.
func stop_center(_stop: int) -> Vector2:
	_missing(&"stop_center")
	return Vector2.ZERO


## The height the whole path needs for this width. The view also sets its
## minimum height to it, so a scroll container sizes itself from it.
func preferred_height(_width: float) -> float:
	_missing(&"preferred_height")
	return 0.0


func _missing(method: StringName) -> void:
	var script: Script = get_script() as Script
	var path: String = script.resource_path if script != null else "?"
	push_error("%s does not implement SkinMapView.%s()" % [path, method])

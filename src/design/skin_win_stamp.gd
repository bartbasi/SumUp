class_name SkinWinStamp extends Control
## The stamp and burst of the "Challenge beaten" panel (DESIGN_SYSTEM.md 15.7,
## docs/ARCHITECTURE.md 18.4): a stamp with a tick pops in while the skin's burst
## plays, once. Each skin subclasses it in src/design/<id>/. Screens get one
## from UiKit.make_win_stamp(), put it where the stamp goes and give it
## win_stamp square (the control's size is set by setup()).
##
## It never takes input and draws only; the burst reaches beyond its rect.


func setup(_skin: SkinData) -> void:
	_missing(&"setup")


## Plays the pop and the burst once and returns its length in seconds. The
## stamp stays shown after it. A second call plays it again.
func play() -> float:
	_missing(&"play")
	return 0.0


func _missing(method: StringName) -> void:
	var script: Script = get_script() as Script
	var path: String = script.resource_path if script != null else "?"
	push_error("%s does not implement SkinWinStamp.%s()" % [path, method])

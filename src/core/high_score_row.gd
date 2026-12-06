class_name HighScoreRow extends RefCounted
## One row of the high score list (GDD D-51, docs/ARCHITECTURE.md section 18.1).
## Plain data. The seeded row of a version 1 profile has tile 0 and no date.

var score: BigNum = BigNum.zero()   # the run's peak score
var tile: int = 0                   # the run's highest tile, an exponent; 0 for the seeded row
var date: String = ""               # "YYYY-MM-DD"; "" for the seeded row and the live row
var live: bool = false              # the "Now playing" row; never stored


## True for the row made from a version 1 profile's Best Score: no tile and no date.
func is_seeded() -> bool:
	return tile == 0 and date == "" and not live


func copy() -> HighScoreRow:
	var other: HighScoreRow = HighScoreRow.new()
	other.score = score
	other.tile = tile
	other.date = date
	other.live = live
	return other


func equals(other: HighScoreRow) -> bool:
	return other != null and score.equals(other.score) and tile == other.tile and date == other.date and live == other.live

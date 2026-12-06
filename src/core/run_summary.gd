class_name RunSummary extends RefCounted
## What the end of run screen shows (GDD 12.3). GameSession fills it in. It
## lives in core so the ui area depends on core only.

var final_score: BigNum = BigNum.zero()
var best_score: BigNum = BigNum.zero()
var best_tile: int        # an exponent
var run_highest: int      # an exponent
var stars: int            # D-45: this run's stars
var new_best_score: bool  # this run set the Best Score (the New best badge)
var no_moves_left: bool   # the run ended because nothing was usable (12.2 step 3)
var peak_score: BigNum = BigNum.zero()   # version 2: the highest score the run reached (set by GameSession)
var list_place: int = 0   # version 2: the run's place in the high score list, 1 to 10, or 0 (set by the App)

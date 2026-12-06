class_name ChainReward extends RefCounted
## What a chain earns beyond its sum (GDD D-48 to D-50), for a chain in
## progress or a committed one (TH25, TH26). Plain data. ChainBonus.reward
## builds it. points is the sum plus the bonus; the merge result comes from
## the sum alone.

var length: int = 0             # tiles
var step: int = 0               # length / chain_bonus_step_tiles, rounded down
var variety: int = 0            # different values
var length_share: int = 0       # percent
var variety_share: int = 0      # percent
var sum: BigNum = BigNum.zero() # the chain's sum; the merge result comes from this alone
var bonus: BigNum = BigNum.zero()    # (sum x share + 50) / 100
var points: BigNum = BigNum.zero()   # sum + bonus
var level: int = 0              # D-49 reward level: 0 for step 0, then 1 to 5 (step 5 and up is level 5)
var mix: int = 0                # variety when it is 3 or more, else 0 ("Mix of N")
var star: bool = false          # D-50: earns (or would earn) a chain star. Always false in a challenge.
var free_booster: bool = false  # D-50: earns (or would earn) a chain free booster. Always false in a challenge.

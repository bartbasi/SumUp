# Brief: tile-board-artist, version 2 (2026-12-05)

## Task
Build the board side of the chain reward and the version 2 skin tokens, in all three skins (Gumdrop, Slate, Nova), exactly as docs/DESIGN_SYSTEM.md section 15 says.

## Files you may touch
src/skins/ (skin.gd, the three skin folders, the board views, their .tres and .uid), scenes/skins/, tests/skins/. Nothing else. Do not edit tools/ (the designer owns tools/v2_spec.gd).

## Read first
CLAUDE.md, docs/ARCHITECTURE.md 18.3 and 18.4, docs/GDD.md 11.6 to 11.8, DESIGN_SYSTEM.md 15.2 (limits), 15.3 (before the lift), 15.5 (after the lift), 15.12 (tokens), 15.13 (cost).

## Contract (SkinBoardView)
- `set_chain_reward(level: int, mix: int) -> void`: level 0 to 5, mix 0 or 3 or more. Level 0 is today's look. Called while dragging, kept until the next call. Includes the cue (`reward_cue`) when the level rises.
- `play_reward(reward: ChainReward, chain: Array, result_cell: Vector2i) -> float`: plays `reward_<level>` at the result cell and, from level 2, the chain's tiles. Returns the time until the board may take input, at most 1.8 s. Level 0 and 1 to 3 tile chains do nothing new. Above step 5 (level 5) add the per step extras. The next move cuts it with a 0.12 s fade.

## Tokens
Add to src/skins/skin.gd `SHARED_PALETTE`, `SHARED_NUMBERS` and `MOTION_NAMES` the names of `tools/v2_spec.gd` (`PALETTE_NAMES`, `NUMBER_NAMES`, `MOTION_NAMES`). Write every value into the three .tres from `V2Spec.palette()`, `numbers()` and `motion()`, extras included. Motion extras keep the key names of the spec. Never hand pick a value.

## Rules
Everything drawn in code, no image, no new shader beyond Compatibility. Obey limits L1 to L7 of 15.2. Use one `_intensity()` for the effect scale. One CPUParticles2D per particle layer, `_draw` for rings, frames and rules. Free every layer when the reward ends.

## Proof
1. Tests in tests/skins/: tokens in the resources equal `V2Spec` (palette, numbers, motion with extras); `validate()` passes; `play_reward` returns at most 1.8 s for level 5 at step 10 in each skin; `set_chain_reward(0, 0)` restores the old look; no node left after the return time.
2. Commands: `godot --headless --path . --script res://tools/reward_check.gd` (the last line of each skin must say the resource holds exactly the version 2 values) and `contrast_check.gd`.
3. A capture of each level 1 to 5 in each skin, if you can run with a window (report where you wrote them; docs/design/ is not yours, so the designer moves them).

Report: files, command results, open questions, contract change requests. Do not commit.

# Version 2 review, round 1: the reward and the components as built

From the senior-graphic-designer, 2026-12-06. Reviewed on the `v2` branch (committed up to 7b883c7) against docs/DESIGN_SYSTEM.md section 15. Components only: the reward before and after the lift, the reward lane, the challenge HUD, the next tiles, the map, the win stamp and the new icons. The screens (map screen, challenge screen, high score list, splash, Pause) get their own review later.

## Verdict

| Builder | Verdict |
|---|---|
| tile-board-artist (src/skins/) | **Pass with 1 Must fix (a token) and 2 Should fix.** |
| ui-motion-artist (src/design/) | **Pass with 2 Must fix and 4 Should fix.** |

The idea works. Each skin's reward is in its own character: Gumdrop a sugar burst with a rainbow pill, Slate a cut frame and a colored bar, Nova a soft bloom of light. Level 1 is a small nod in all three (a thin ring, a single frame, a faint bloom, a word) and level 5 is an event (rings, sparks, wash, shake or jolt or breath, a white rimmed or full width lane). The numbers stay readable on every tile in every capture. Nothing is too loud: every layer is under the limits and `reward_check` proves it.

## Checks run

| Command | Result |
|---|---|
| `godot --headless --path . --script res://tools/reward_check.gd` | `PASS: 56 checks, 0 failed.` (level 5, step 10, star and free booster: 2.68 s in the lane, limit 2.8; board part 1.64 s, limit 1.8) |
| `godot --headless --path . --script res://tools/contrast_check.gd` | `PASS: 196702 pairs checked in 3 skins, 0 failed.` (52 are version 2) |
| `godot --headless --path . --script res://tools/label_check.gd` | `PASS: 277 checks, 0 failed.` |

## Captures

The builders' captures are copied to docs/design/v2/ as `builder_<skin>_level<N>_before|after.png` (levels 1 and 5), `builder_<skin>_map_test_data.png` and `builder_<skin>_stamp_mid.png`. Mine come from `godot --path . --script res://tools/v2_review_capture.gd` (needs a window) and are `review1_<skin>_lanes_drag.png` (the lane at levels 1 to 5, level 5 at step 10 with a star and a free booster), `review1_<skin>_lane_beat2.png` (the second beat), `review1_<skin>_icons.png` (36, 56 and 96 px), `review1_<skin>_hud_long.png` (a 19 digit target), `review1_<skin>_map_first.png` and `review1_<skin>_map_last.png` (real move counts 3, 5, 10). Each lane row in `lanes_drag` sits under a real HUD of the skin, so it shows where the lane lands.

## Rulings on the builders' open points

| | Question | Ruling |
|---|---|---|
| a | The board draws nothing for Mix. | **Keep as built.** Mix is a lane mark only. The lane already says "Mix of N" next to the word, and a second board mark would show one fact twice. Spec amended (15.3). |
| b | Nova level 1 and 2 sparks outlast the row (1.10 and 1.00 against 0.90 and 1.00). | **Keep.** The layer lives until its last part ends (1.34 s at most, inside L6), `play_reward` still returns delay plus the length, and the next move cuts the sparks. Spec amended (15.5). |
| c | Shape constants that are not tokens. | **Fine as named code constants.** Times, counts, amplitudes and alphas are tokens and stay tokens (that is what `reward_check` holds to L2, L4, L6); the shake path, glint places, bloom reach, breath rise and edge rise are shape and may be tuned in code while the check passes. Spec amended (15.5). |
| d | Gumdrop's wave drawn as a ripple of soft pulses. | **Keep.** The chain's tiles are merging away at the lift, so a ripple on their cells is the honest version. It reads as candy light on the tray in the level 3 capture. Spec wording amended. |
| e | No looping pulse on the Next stop. | **Keep.** A loop would redraw the whole map every frame, and the pink, accent and cyan rings plus the "Next" tag already mark it. The screen must scroll to it on open. Spec amended (15.8). |
| f | Slate's and Nova's stamps fade in, only Gumdrop scales. | **Keep.** A cut for Slate and a fade for Nova are those skins' own motion. Spec amended (15.7). |
| g | Slate's lock icon is small and reads like a bin. | **Change.** Confirmed in `review1_slate_icons.png`: an outlined body with a square shackle is a bin or a bag. See U4. |
| h | Tap slop hard coded at 18 px. | **Keep as a code constant, raise to 24 px.** It is input behavior, not a look, so not a token. Android's touch slop is 8 dp, about 22 px on a 1080 px canvas, so 18 px would turn light taps into drags. See U5. |
| i | Map label placement, and "11 moves". | **The 11 is test data** (`5 + i % 7` in the builder's capture script; real stops are 3, 5 and 10). **The placement is wrong; change.** Labels sit under and to the side of a stop, halfway to the next one, so they read as belonging to either. With real data they also run into the path: Nova's "10 moves" under stop 3 and Gumdrop's "7 moves" under stop 3 are crossed by the line (`review1_nova_map_first.png`, `builder_gumdrop_map_test_data.png`). Move them beside the stop. See U1. |
| j | Level 5 near white in Gumdrop and Nova. | **Keep.** In `builder_gumdrop_level5_before.png` the near white rope reads as the hot top of the scale and the chained tiles keep their own color inside it. The lane keeps color at level 5 (Gumdrop's rainbow pill, Slate's orange, Nova's glow). One small note for Nova, N3 below. |

## 1. tile-board-artist (src/skins/)

### T1. Must fix: Nova `reward_lane_top` 108 to 132
Evidence: `review1_nova_lanes_drag.png`, all five rows. The pill is 64 px high and starts 108 px under the top of the HUD. The score digits end about 105 px down, so the pill touches them, and the status line ("star 0, best 99,999") sits 150 to 180 px down, so the lower half of it shows under the pill like cut off text. The pill's middle must sit on the status line's middle.
Change: `reward_lane_top` in src/skins/nova/nova.tres from `108.0` to `132.0`. Nothing else moves. After it lands I change the one line in tools/v2_spec.gd (until then `reward_check` compares against 108 and would fail).

### T2. Should fix: Slate's board part is a hairline
Evidence: `builder_slate_level5_after.png` against `builder_slate_level5_before.png`. Before the lift the level 5 line is 18 px wide with 44 px nodes and double brackets; after the lift the frames and rules are 2 to 3 px, so the biggest reward gets a quieter board part than the chain that earned it. Level 1 is fine as a thin nod.
Change in src/skins/slate/slate_reward_layer.gd (`_draw_effect`, `_draw_rules`): the frame width is `chain_ring * unit` (6 px, now half of it), the rules are `chain_ring * 0.5 * unit` (3 px, now a quarter), the edge frame is `chain_ring * 2.0 * unit` (12 px), drawn inside the board rect so L5 stays under the board's area (L2). Keep the alpha fade. Re-run `reward_check` (L2 reads the edge).

### T3. Should fix: Slate level 4 and 5 nodes touch the numbers
Evidence: `builder_slate_level5_before.png`, tiles "32", "16", "256" in the chain: the 44 px node starts at the foot of the top left number. The numbers stay legible, but the node should not touch them.
Change: draw the node centers 6 percent of the tile side lower than the tile center (the line follows them), or if that moves the line off the tile too much, lower `pre_node` for level 4 and 5 to 38 and 40. If you take the token route tell me and I change tools/v2_spec.gd with it.

### T4. Nice to have: Gumdrop dots are small
Evidence: `builder_gumdrop_level5_after.png`. The 36 sprinkles are about 12 px on a 1080 canvas, so the sugar burst is mostly rings and shake. If it feels thin on the phone, `dot_size` 0.09 to 0.12 for levels 3 to 5.

### T5. Nice to have: Nova's level 5 beam is a grey band
Evidence: `builder_nova_level5_before.png`. White at 0.75 alpha over the navy backdrop is a pale grey band 150 px wide, more fog than light. A bright core line (`reward_5`, alpha 1, 0.3 of the glow width) on top would make it a beam. Not needed for v2 if it costs a draw call per segment.

## 2. ui-motion-artist (src/design/)

### U1. Must fix: the map's move labels (ruling i)
Files: src/design/shared/map_base.gd (`_draw`, `LABEL_SHIFT`).
Evidence: `review1_nova_map_first.png` (stop 3, "10 moves" crossed by the line), `builder_gumdrop_map_test_data.png` (stop 3 "7 moves", and "5 moves" under stop 8 sits halfway to stop 7), `review1_slate_map_last.png`.
Change: draw the label beside the stop, not under it. Vertically: the label's middle on the stop's center (the Next stop uses its scaled size). Horizontally: `space_m` from the stop's edge, to the left when the stop is right of the map's middle, to the right otherwise, so it stays inside the content column. The path leaves the stop up and down, so at the stop's own height it is clear. Remove `LABEL_SHIFT`. Check with 3, 5 and 10 moves at the 1080 canvas that the widest label ("10 moves", Slate "10 MOVES") never leaves `board_margin` on either side, and that the Next tag above the stop does not move.

### U2. Must fix: Slate's one line bar is as tall as a two line bar
Files: src/design/slate/slate_reward.gd (`_bar_height`), src/design/shared/reward_base.gd (`_relayout`, the `needed` it passes).
Evidence: `review1_slate_lanes_drag.png`, level 2 "GREAT +220": the bar is 110 px high with one line at the top and an empty lower half. The spec is `lane_fill` 56 px at level 2 and 72 at level 3.
Change: `needed` is the height of the lines actually showing (one line when only the word shows, two when Mix or a mark shows), the bar is `max(lane_fill, needed + 2 * space_xs)` and a single line is centered in it. Levels 3 to 5 with two lines stay as they are.

### U3. Should fix: the second beat pill shows pieces of the HUD (Gumdrop, Nova)
Files: src/design/gumdrop/gumdrop_reward.gd and src/design/nova/nova_reward.gd (`_compact`), src/design/shared/reward_base.gd.
Evidence: `review1_gumdrop_lane_beat2.png`: the "+1 star, Free booster" pill is narrower than the first beat's, and "est 99,999" and half of the star counter show on both sides of it like a mistake. Nova does the same once T1 is fixed if the best line is long.
Change: in the second beat the pill keeps at least the width of the first beat's pill (Gumdrop: the full content width as in the drag; Nova: the wider of the two). The marks stay centered in it.

### U4. Should fix: three icons
Files: src/design/slate/slate_icon.gd, src/design/gumdrop/gumdrop_icon.gd, src/design/shared/map_base.gd (`icon_side`).
Evidence: `review1_slate_icons.png`, `review1_gumdrop_icons.png`.
- Slate `lock`: draw the body as a solid square (about 60 percent of the height) and the shackle as a narrow square U (about 50 percent of the width, 40 percent of the height) in the same stroke. A solid body and a shackle is what reads as a padlock at 36 px. In the map, make the lock `stop_size * 0.32` (it is 0.26, 39 px in a 150 px stop) in all three skins.
- Slate `map`: the staircase is built from overlapping squares and looks ragged at every size. Draw it as one stepped polyline, 3 steps, with a square node at each corner, the same way the chain line is drawn.
- Gumdrop `retry`: the arrowhead floats above the end of the arc. Attach it at the arc's end, pointing along the tangent, with its base on the stroke.

### U5. Should fix: map tap slop 18 to 24 px (ruling h)
File: src/design/shared/map_base.gd, `TAP_SLOP` 18.0 to 24.0. Keep it a named constant. Keep the existing test of a tap and a drag, and move its drag distance past 24 if it sits between 18 and 24.

### U6. Should fix: Slate's stamp tick is small
File: src/design/slate/slate_win_stamp.gd. Evidence: `builder_slate_stamp_mid.png`, `slate_stamp_end.png`: the tick is about 64 px in a 168 px square. Make it half the stamp's side wide (84 px), stroke 6 px, still `ink_dark` on `lit`.

### N1. Nice to have: Nova's challenge status line with a very long target
Evidence: `review1_nova_hud_long.png`. With a 19 digit target "reach 9,223,372,036B" runs to the edge of the pause ring and almost touches the moves ring. Real targets are far shorter, so only if it is cheap: shrink the status line to the room between the two rings, as the lane does with its word.

### N2. Nice to have: Nova's lane at level 1
Evidence: `review1_nova_lanes_drag.png`. A `surface` pill with light blue text on a navy backdrop is the quietest lane of the three. That suits a nod, but the pill is nearly invisible. If it should show more, `glow` for level 1 from 0.35 to 0.45. No other change.

## Is it what Bart asked for

"When a player does well the system rewards him, and the reward grows with the chain."
- Gumdrop: yes, the clearest. Mint pill and a small ring at level 1, a rainbow pill with a white rim, 72 px and up word, three rings, 36 sprinkles, a tint and a 6 px shake at level 5.
- Slate: yes in the lane (plain text to a 112 px orange bar), but the board part after the lift is too thin (T2). With T2 it is a hard, quick, geometric event, which suits Slate.
- Nova: yes on the board (rings, sparks and a bloom are the best single frame of the three), a gentle lane. Fix T1 or the lane looks glued to the score.
- Too loud: nothing. Too slow: nothing; the longest reward is 2.68 s in the lane and the next chain cuts it in 0.08 s, and the board is free when the merge ends. In the way of the next drag: no. The layers ignore the mouse, the board shake is at most 10 px for 0.28 s and is cut over 0.12 s when a new chain starts.

## For the screens developer

- The lane is one full rect Control above the board and the HUD. Call `set_areas(board_rect, hud_rect)` on every layout with global rects. `hud_rect` must be the real HUD rect: in Slate it must include the context row (the lane sits at the HUD's bottom edge), in Gumdrop and Nova it must start at the HUD's top (the lane is placed from it).
- On the challenge screen pass the free band as `hud_rect`: a rect no taller than `reward_lane_height` (88, 112, 64 px, plus 1) directly above the next tiles. Anything taller is read as a run HUD and the lane would cover the score.
- The lane covers the top row of the Gumdrop HUD (Pause, stars, Best) and the status line of the Nova HUD while it shows. It ignores the mouse, so Pause stays tappable. Do not move anything into those bands.
- Slate's lane takes the context row. While a chain is dragged keep text out of the middle of that row (224 px from the left, 176 px from the right are the two free ends).
- Board: call `set_chain_reward(level, mix)` on every chain change, `play_reward(...)` after the lift, and `cut_reward()` when the next move starts. Do not wait for `play_reward`'s return value to take input.
- Map: put it in a ScrollContainer, call `set_states` once for the first state (no light plays then), scroll to `stop_center(next)`, and connect `stop_pressed`. Let drags through; the map never accepts an event.
- Next tiles: call `set_columns` with the board's own column pitch, reserve `preferred_height`, and leave the lane's band between the HUD and them (the builders' `_challenge_top` captures put them too close).
- Win stamp: call `play()` once when the panel opens.

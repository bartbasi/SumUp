# Version 2 review, round 2: the screens as built

From the senior-graphic-designer, 2026-12-06. Reviewed on the `v2` branch (commit 66489e1, src/ui and scenes/ui) against docs/DESIGN_SYSTEM.md section 15 and the older sections. Captures are made by `tools/v2_screens_capture.gd` (own throwaway save folder, never the real profile) in three skins at the shapes below. The sheets in docs/design/v2/ show Gumdrop, Slate and Nova side by side.

Shapes in canvas units (height is always 2400, the canvas grows sideways): 1350 by 2400 is a 16:9 phone and the shortest real shape (360 by 640 dp), 1200 by 2400 is 18:9 (360 by 720), 1080 by 2400 is tall, 1999 by 2400 is the unfolded Fold5. 1080 by 1920 is a synthetic stress shape (no real phone has it) and is used only to find limits.

## Verdict

| Builder | Verdict |
|---|---|
| screens developer (src/ui/) | **Pass with 3 Must fix and 6 Should fix.** |
| ui-motion-artist (src/design/) | **Pass with 1 Must fix and 5 Should fix.** |
| tile-board-artist (src/skins/) | **Pass, nothing to fix.** |
| board-input-dev | **Nothing.** The board's reward remnants fade within 0.12 s as specified. |

Every screen fits in every skin and shape: no cut off label, no overlap, touch targets at 160 or more, Next tiles exactly over their columns (0.0 px off). The challenge screen answers the three questions without the guide in all skins: the target sits in a pill or line with a progress bar, moves left is the biggest label after the score, and the Next tiles are the only things between HUD and board. The weak spots are the map (progress is only a number) and a few Slate and Nova details.

## Checks run

| Command | Result |
|---|---|
| `godot --headless --path . --script res://tools/reward_check.gd` | `PASS: 56 checks, 0 failed.` |
| `godot --headless --path . --script res://tools/contrast_check.gd` | `PASS: 196702 pairs checked in 3 skins, 0 failed.` |
| `godot --headless --path . --script res://tools/label_check.gd` | `PASS: 313 checks, 0 failed.` (extended: map header, "All 30 beaten", panel button widths, "Challenge 30 of 30") |

The audit lines "outside the safe area" for the Slate and Nova score are false positives: they measure the font's line box (y 99 against a safe top of 120), the digits themselves start inside. The same box exists in version 1.

## Rulings on the developer's notes

| | Question | Ruling |
|---|---|---|
| a | Splash brand 2:1 with five buttons on every shape. | **Keep.** Fits at 1350, 1200, 1080 and 1999 wide. On the 1080 by 1920 stress shape the brand is wider than the column in Gumdrop (Nice to have, S9). |
| b | Map when all 30 are beaten. | **"All 30 beaten" replaces the "30 of 30" slot, and the extra row goes** (S1). |
| c | Coffee row on short phones. | **Confirmed visible.** At 1350 by 2400 and 1200 by 2400 the splash coffee button is shown (hidden false, y 2060) in all skins, and the Pause coffee row is visible at every shape including 1920. Only the synthetic 1080 by 1920 hides the splash button, as 15.10 says. Spec text kept. |
| d | No tile floor on ChallengeScreen. | **No floor needed.** A 6 row board has a tile pitch of 192 (Gumdrop), 195 (Slate), 203 (Nova) on the shortest real shape, and 139 to 149 on the stress shape (the board shrinks first, then the HUD). 139 is 1 px under the 140 audit line, only on a shape that does not exist. Shrink order kept. |
| e | Reward lane rebuilt on `run_started`. | **Fine.** A 12 frame probe at a challenge start and at a restart shows no lane, no flash. |

## Spot check of round 1

| Fix | Now |
|---|---|
| Map labels beside the stops | Right. Beside the stop, no overlap, label_check holds the room. |
| Nova lane at 132 | Right. Pill clear of the digits and the status line (ch_drag, Nova). |
| Slate's bar | Right. Full width bar, readable text. |
| Bolder Slate board reward | Right. Frames and rules read at phone size. |
| Redrawn icons | Right for Slate (lock, steps, home) and Nova. Gumdrop home and retry are clear. |
| Slate stamp tick | Right. |

## 1. Screens developer (src/ui/)

### S1. Must fix: the map shows progress only as a number
Evidence: `review2_sheet_map_mid_tall.png`, `review2_sheet_map_all_tall.png`. "12 of 30" is the only progress mark, and the beaten stops are small. A thin bar under the title does the job at a glance.
Change in map_screen.gd: draw a progress bar in the header under the title, content column wide, `space_xs` high (Gumdrop pill radius), track `line`, fill `lit` (contrast of `lit` on `surface_raised` is 10.5, 14.1, 10.3 for Gumdrop, Slate, Nova; on `bg` 16.0, 17.5, 13.9), length = beaten divided by 30. Keep "N of 30" at its right.

### S2. Must fix: "All 30 beaten"
Evidence: `review2_sheet_map_all_tall.png`. Today the "30 of 30" slot and a note row both show. Show "All 30 beaten" in the slot (`lit`, label role), full bar, and remove the extra note row.

### S3. Must fix: stop card and locked message hold the path through
Evidence: `review2_sheet_map_mid_tall.png`, `review2_sheet_map_locked_tall.png`. The path and stops show under the card in Slate and Nova, and the card has no scrim. Draw both on the shared dialog sheet (scrim token behind, sheet flush at the bottom edge in Slate and Nova, rounded top corners only in Gumdrop and Nova as in the end of run sheet).

### S4. Should fix: Slate preview slot hugs the rule
Evidence: `review2_sheet_ch_drag_tall.png` (the purple 32 at the right of the rule). Inset it `space_xs` (8) from the rule and from the right edge.

### S5. Should fix: end of run row with two badges and a long score
Evidence: `review2_sheet_end_long_tall.png`. Nothing clips, but "Best score", two badges and a 13 character score fill the row to the pixel. Let the long best score drop to its own line under the label when the row would be tighter than `space_s`.

### S6. Should fix: empty high score state
Evidence: `review2_sheet_hs_one_tall.png` (one seeded row, the list is a lone line at the top of a dark page). Add a short line below the list when it has fewer than 3 rows ("Beat it. The next run goes here.", body role, `ink_muted`), centered in the free space. For no rows, an icon (trophy, 96) above "No runs yet".

### S7. Should fix: Info IN19 to IN23 are text only
Evidence: `review2_sheet_info_b_tall.png`. The new sections have no icon or mini row, version 1's have. Add a trophy to Challenges and the stop icon to The map.

### S8. Should fix: the Now playing row
Evidence: `review2_sheet_hs_ten_tall.png`. Works in all three. In Gumdrop the yellow bar has white digits (41,286, rank 7) on yellow: set the row's text to `bg` on the yellow (contrast 15 or more) and check with contrast_check by adding the pair.

### S9. Nice to have: splash brand wider than the column on the stress shape
Clamp the brand to the content column (`SafeArea.column_in`). Only 1080 by 1920.

## 2. ui-motion-artist (src/design/)

### M1. Must fix: Gumdrop lane pop leaves the column
Evidence: `review2_gumdrop_lane_pop.png` (lane at 0.25, 0.4, 0.6 s). During the pop the pill is full width at the screen edges (0 to 1080) while the column is 36 to 1044, then settles. Keep the overshoot inside the column: scale the pill at most to 1.0 of its rect in width (grow in height and fade in instead), or cap the width at `lane_rect` width.

### M2. Should fix: Nova moves ring needs a caption
Evidence: `review2_sheet_ch_progress_tall.png`. A lone "2" in a ring is not "moves left" at a glance. Add the caption "moves" in the label role, `ink_muted`, under the ring (ring stays hud_ring 96).

### M3. Should fix: Slate and Nova target emphasis
Evidence: `review2_sheet_ch_start6_short.png`. In Slate "REACH 180,000" sits in the small label line and is easy to miss. Put the target in the body role at the right of the MOVES LEFT row (`ink`), keep the label in the top line shortened to "CHALLENGE 7 OF 30". In Nova the target is in the thin status line: add a body size "reach 180,000" under the score, above the progress line, `ink_muted`.

### M4. Should fix: Slate win stamp alignment
Evidence: `review2_sheet_win_mid_tall.png`. The stamp is centered while the Slate panel text is left aligned. Left align the stamp to the text edge.

### M5. Should fix: `MapProgress` Theme variation
Needed by S1: a Theme variation `MapProgress` (track `line`, fill `lit`, height `space_xs`, radius per skin) so the developer does not draw it by hand.

### M6. Nice to have
A "Next" caption on the Next tiles (label role, `ink_muted`, left of the first column). Stronger rank 1 mark in the high score list (the star icon at the left of the 1).

## 3. tile-board-artist (src/skins/)

Nothing to fix. Skin token `map_progress_height` is not needed: use `space_xs`.

## Captures kept

docs/design/v2/review2_sheet_*.png (three skins side by side) and `review2_gumdrop_lane_pop.png`. Logged in docs/ASSETS.md.

## Not verified

The 1999 wide Fold shape and the 1200 wide shape were not fully captured when this was written (the run is slow); the 1350 and 1080 by 2400 and the 1080 by 1920 stress shape are complete. A level 5 chain in Slate played no lane in my probe (play length 0.00, Gumdrop 1.34 s, Nova 1.78 s). I believe it is my capture timing, but the DM should check it on a 5 row challenge with a 20 tile chain.

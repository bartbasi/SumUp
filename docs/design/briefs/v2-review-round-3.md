# Version 2 review, round 3: the real 30 stops

From the senior-graphic-designer, 2026-12-06. Reviewed on the `v2` branch (head a892c8f) with the shipped catalog (`ChallengeCatalog`, targets 358 to 4838, 5 columns by 5 or 6 rows, 3, 5 or 10 moves). Captures by `tools/v2_screens_capture.gd --real` (own throwaway save folder), three skins side by side, in docs/design/v2/ as `review3_sheet_<page>_<shape>.png`.

Shapes (canvas units, height 2400): `short` 1350 by 2400 is the smallest phone (360 by 640 dp), `tall` 1080 by 2400, `fold` 1999 by 2400 is the unfolded Fold5 (1812 by 2176 px).

## Verdict

**Pass. Nothing in Must. Two Should (one layout, one text).** The real numbers fit every slot: "Reach 4,838", "Reach 1,187", "10 moves", "Challenge 30 of 30", "5,120 of 4,838", "All 30 beaten", in all three skins and all three shapes. No clipping, no overlap, touch targets at touch_min or more, Next tiles exactly over their columns (0.0 px off). The audit printed one finding type only: the known Slate score line box "outside the safe area" (y 73 or 99 against a safe top of 94 or 120), a false positive explained in round 2.

## Checks run

| Command | Result |
|---|---|
| `godot --headless --path . --script res://tools/reward_check.gd` | `PASS: 56 checks, 0 failed.` |
| `godot --headless --path . --script res://tools/contrast_check.gd` | `PASS: 196702 pairs checked in 3 skins, 0 failed.` |
| `godot --headless --path . --script res://tools/label_check.gd` | `PASS: 313 checks, 0 failed.` |

The three checks do not read the catalog (they use their own worst case strings), so the 30 real stops changed nothing in them. The real strings were checked by eye and by the capture audit instead.

## Captures looked at

| What | Files (`docs/design/v2/`) |
|---|---|
| Map, 0 beaten, 12 beaten with stop 5 skipped, all 30 beaten | `review3_sheet_map0_*`, `map12_*`, `map30_*` for `short`, `tall`, `fold` |
| Stop card 1 (468), 21 (3 moves, 1,187), 30 (10 moves, 4,838), locked message (stop 25 with 12 beaten) | `review3_sheet_card1_*`, `card21_*`, `card30_*`, `locked_*` for `short`, `tall`, `fold` |
| Challenge start, stop 30 (6 rows, 10 moves) and stop 1 (5 rows, 3 moves) | `review3_sheet_ch30_short`, `ch30_fold`, `ch1_short`, `ch1_fold` |
| End panel won and lost on stop 30, won on the last stop (no next) | `review3_sheet_win30_*`, `loss30_*`, `winlast_*` for `tall`, `fold` |
| High scores (10 rows, "Now playing" in row 7) and splash on the Fold | `review3_sheet_hs_ten_fold`, `review3_sheet_splash_fold` |

## What is good

- Challenge screen answers the three questions in every skin: target (pill with bar, rule line, or "reach" line), moves left, and three Next tiles exactly over the columns. Nova's "moves" caption (M2) and Slate's body role target (M3) work with "4,838".
- Map: progress bar, "All 30 beaten" in the slot, the skipped stop 5 is the marked Next, stops 6 to 13 stay lit, labels beside the stops. Stop card and locked message sit on the scrim, flush at the bottom in Slate and Nova.
- Gumdrop "Now playing" row now has dark text on the yellow (S8 held). The high score list and splash are clean on the Fold: content column centered, brand fits, coffee button visible.

## Fix list

### Must

Nothing.

### Should

**R3-S1. The challenge board does not use the free height (owner: ui-systems-dev, src/ui/challenge_screen.gd; board-input-dev only if the board needs a size input).**
Evidence: `review3_sheet_ch1_short.png` against `review3_sheet_ch30_short.png`. On the smallest phone the 5 row board has the same tile pitch as the 6 row one (192, 195, 203) and the screen shows a dead gap of 244 px (Gumdrop) between the HUD and the reward band, plus a HUD stretched from 380 to 527. Measured by the capture: Gumdrop stop 1 HUD ends at y 617, the band starts at 861; stop 30 HUD ends 540, band 669. That is 391 px (5 rows) and 199 px (6 rows) of height the board could use, while the board is only 979 px wide on a 1350 screen. On the Fold the HUD is stretched to 453 to 536 px for the same reason (`review3_sheet_ch1_fold.png`).
Change (rule in DESIGN_SYSTEM.md 15.18): the HUD keeps `preferred_height()` (380, 350, 260), and the board gets the rest. Tile pitch = the largest at which HUD, band, Next tiles and the board fit the safe height with `space_m` gaps, capped at (safe width minus 2 x `board_margin`) divided by 5. The content column follows the board as on the run (2.8). Expected pitch on 1350 by 2400: about 250 at 5 rows and 215 at 6 rows in Gumdrop (now 192); Slate and Nova in the same range. On 1080 by 2400 nothing changes (width bound at about 201). On the Fold the 5 row board grows to about 255 and the column to about 1400 px. Never below 140 px; shrink order unchanged. Proof: capture `ch1` and `ch30` on `short`, `mid`, `tall`, `fold` and `p1920`; `tile pitch` measure up, `hud actual` equal to `hud preferred`, 0 audit findings, Next tiles 0.0 px off their columns.

**R3-S2. Won panel on the last stop says nothing about finishing the game (owner: ui-systems-dev, src/ui/challenge_end_panel.gd).**
Evidence: `review3_sheet_winlast_fold.png`, `review3_sheet_winlast_tall.png`. Beating stop 30 shows the same panel as any win, with only "Map". The label line reads "Challenge 30 of 30".
Change: when the stop is the last, the label line reads "All 30 beaten" (Slate: "ALL 30 BEATEN", Nova: "all 30 beaten" through the skin's case rule), colored `lit`, label role. Nothing else changes (no new button, no animation).

### Nice to have (new)

- **R3-N1 Nova target line too close to its rule (owner: ui-motion-artist, src/design).** `review3_sheet_ch30_short.png`, Nova. "reach 4,838" sits about 8 px above the progress line. Make the gap 16 px.
- **R3-N2 Slate "Now playing" row is faint (owner: tile-board-artist or ui-motion-artist, whoever draws the row).** `review3_sheet_hs_ten_fold.png`, Slate. The row fill is almost the page color; only the orange words mark it. Add a 4 px `accent` bar at the left edge of the row.
- **R3-N3 Fold, 5 rows (owner: ui-systems-dev).** Covered by R3-S1; if the column is kept narrow there, center HUD, band, Next tiles and board as one group rather than stretching the HUD.

### Carried over, still open (Nice to have)

| Id | Owner | What |
|---|---|---|
| T4 | tile-board-artist | Gumdrop sprinkles small: `dot_size` 0.09 to 0.12 for levels 3 to 5, if thin on the phone. |
| T5 | tile-board-artist | Nova level 5 beam is a grey band: add a bright core line (`reward_5`, alpha 1, 0.3 of the glow width), only if no extra draw call per segment. |
| N1 | ui-motion-artist | Nova status line with a 19 digit target. Retired: the real targets reach 4,838, so it can never happen. |
| N2 | tile-board-artist | Nova lane at level 1 is the quietest: `glow` 0.35 to 0.45. |
| S9 | ui-systems-dev | Splash brand wider than the column on the synthetic 1080 by 1920 shape: clamp to `SafeArea.column_in`. |
| M6 | ui-motion-artist | A "Next" caption on the Next tiles (label role, `ink_muted`, left of the first column); a stronger rank 1 mark in the high score list. |

## Ruling

DESIGN_SYSTEM.md 15.18 records R3-S1 and R3-S2 as rules, and that nothing else in the real stops needs a ruling.

## Best six for Bart

1. `docs/design/v2/review3_sheet_map12_short.png` (map, 12 beaten, a skipped stop)
2. `docs/design/v2/review3_sheet_card30_short.png` (stop card, 10 moves, 4,838)
3. `docs/design/v2/review3_sheet_ch30_short.png` (challenge start, stop 30)
4. `docs/design/v2/review3_sheet_win30_tall.png` (won panel)
5. `docs/design/v2/review3_sheet_map30_tall.png` (all 30 beaten)
6. `docs/design/v2/review3_sheet_hs_ten_fold.png` (high scores on the unfolded Fold)

## Confirm pass (2026-12-06, after commit b12023f)

Captured with the real catalog on 1350, 1080 and 1999 wide shapes, three skins side by side: review3_sheet_ch1, ch30, winlast, winopen, loss30 and pause_challenge (docs/design/v2/). The audit printed only the known Slate score line box finding (false positive, round 2). Next tiles sit 0.0 px off their columns everywhere. Pitch (5 rows stop 1 / 6 rows stop 30): 1350 wide Gumdrop 249 / 215, Slate 254 / 224, Nova 252 / 239; 1080 wide 198 / 198, 200 / 200, 198 / 198 (width limited); 1999 wide 266 / 231, 277 / 239, 294 / 254.

- **R3-S1 confirmed.** HUD, reward band, Next tiles and board do not overlap, the board ends on the safe bottom, nothing leaves the safe area, and the unfolded Fold shape is centered and not crowded. The HUD does not feel cramped by the larger tiles.
- **R3-S2 confirmed.** Stop 30 won with every stop beaten reads "All 30 beaten" in `lit` in all three skins. With stop 29 still open it keeps "Challenge 30 of 30". The capture page had not marked the stop beaten as the real save request does; tools/v2_screens_capture.gd now does (page r3_winlast), and a new page r3_winopen covers the open case.
- **Gap ruling.** `space_s` between the HUD and the reward band is accepted. 15.18 is corrected to say so, with the measured pitches.
- **New items.** No Must, no Should. Suggestion only: on 1080 wide phones the width limit decides the pitch, so spare height (about 650 px with a 5 row board) sits above the Next tiles and the board rides low. That is good for the thumb and the reward band uses part of it; no change asked.
- **Not captured.** A reward on the new layout: a long chain needs a board where the chain sums are legal, and the real stops give no cheap fixed chain. The reward band keeps its place in the metrics (HUD end to band start, band end to Next start) and the audit found no overlap.

# SumUp: Game Design Document

Owner: lead-game-designer. Status: approved by Bart at Hard Stop 1 on 2026-10-10. Decisions D-38 to D-43 were added after Hard Stop 1: they write out the three additions Bart made to v1 scope and close two gaps found in the design review. Decisions D-44 to D-46 were added on 2026-10-13 at Bart's request: How to play, stars and free boosters. On 2026-10-14 Bart replaced the main menu with a splash screen (D-47) and How to play with the INFO guide (D-44, rewritten). On 2026-10-17 Bart changed the copyright line to "Copyright 2026 Play, Inc." and added a Buy me a coffee button to the splash and About (D-47, section 15.5). On 2026-10-21 Bart removed the 64 bit limit after reaching it in real play: the score and tiles have no fixed size, with a far ceiling against tampered saves (D-37), and long scores and very large tiles get new display rules (D-31, D-32). On 2026-12-05 Bart asked for version 2: a chain bonus with visible rewards, stars and a free booster from long chains, a high score list, 30 challenges with fixed drops, and a map. Decisions D-48 to D-57 write those rules down (sections 11.6 to 11.9, 15, 22). They are new and need Bart's sign-off.

This document turns section 3 of docs/BRIEF.md into exact rules. The rules Bart confirmed are copied unchanged in section 4. Every gap the brief leaves open is settled here as a numbered designer decision (D-01, D-02, ...) with its reasoning and worked examples. Every tunable number lives in one table in section 18. Section 19 is the acceptance test list (AT-01, AT-02, ...) that QA walks and developers turn into unit tests. Section 20 lists the test hooks those tests need from the code. Section 21 holds the exact INFO guide text.

All rules here describe the rules model only. They do not depend on any screen. Level goals were not part of version 1 and nothing here is designed for them. Version 2 adds challenges (section 22): short puzzles with a fixed score target, fixed drops and a move limit. They are separate from the standard game and share only the chain rules, the merge result and the chain bonus.

## 1. Decision summary

One line per designer decision. Bart signed off on D-01 to D-37 at Hard Stop 1. D-38 to D-47 were added afterwards (section 1.1). D-48 to D-57 are the version 2 decisions of 2026-12-05 and wait for Bart's sign-off. D-04, D-15, D-25, D-31, D-32 and D-37 were rewritten on 2026-10-21, when the 64 bit limit was removed (section 1.1).

| ID | Decision | Section |
|---|---|---|
| D-01 | The board stays 5 columns by 8 rows. | 5 |
| D-02 | A merge rounds down: the result is the largest power of two that is not more than the chain's sum. | 7 |
| D-03 | While dragging, from 2 tiles on, the player sees the value the chain would make. It updates on every added or removed tile and is hidden at 1 tile. | 7 |
| D-04 | A tile that would break the chain rules, the ceiling included (D-37), does not join. The chain is valid at every moment, so the only cancel case is lifting with 1 tile. | 6 |
| D-05 | Dragging back onto the previous tile removes the last tile. Other tiles already in the chain are ignored. | 6 |
| D-06 | The chain path may cross itself. Leaving the board keeps the chain. Lifting anywhere commits a chain of 2 or more. | 6 |
| D-07 | A tile joins only when the finger is within 0.42 of the tile pitch from its center, so diagonal moves never catch the side tiles. | 6 |
| D-08 | Only the first finger counts. Booster taps are ignored while a chain is being dragged. | 6 |
| D-09 | A committed chain resolves in a fixed order: snapshot, score (sum plus chain bonus, D-48), place result, clear the chain, clear small tiles (D-38), gravity, spawn, records and stars (chain stars too, D-50), save, move check. | 8 |
| D-10 | Spawn window: four values in a row, the top one is the larger of 16 and highest tile divided by 64. Weights 40, 30, 20, 10 from smallest to largest. | 9 |
| D-11 | The spawn window is worked out from the board at the moment of spawning, after gravity. A merge or Hammer that changes the highest tile changes the window at once. | 9 |
| D-12 | Empty cells fill column by column from the left, and from the top row down inside each column. | 9 |
| D-13 | Replaced by D-38 at Hard Stop 1. (It said tiles smaller than the spawn window stay on the board.) | 9.4 |
| D-14 | Starting board: 40 tiles drawn from the starting spawn window, redrawn until it has a valid chain, with a fixed fallback after 100 tries. | 10 |
| D-15 | A board has a valid move if and only if two touching tiles (eight directions) have the same value and that pair fits under the ceiling (D-37): its merge is at most 2^65535 and its points keep the score below 2^65600. | 12 |
| D-16 | Best Score updates live whenever the current score goes above it. Confirmed by Bart at Hard Stop 1. | 11 |
| D-17 | Best Tile is the highest value ever on the board, from any source (merge, Double, spawn). It never goes down. | 11 |
| D-18 | Only committed chains add points (the sum plus the chain bonus, D-48). Boosters never add points. | 11 |
| D-19 | No moves left: the run pauses on an offer of every booster the player can afford and use, with one suggested rescue marked (D-42). The run ends only when the player taps End run, or at once if nothing is usable. | 12 |
| D-20 | Cost basis B is the larger of the highest tile on the board and 128. Hammer costs B, Swap B, Shuffle B, Double 2 times B, Undo half of B. | 13.2 |
| D-21 | A cost is read from the board when the booster is used and charged only when its effect applies. | 13.1 |
| D-22 | Targeting: tap the booster to enter, tap it again to cancel, tap another booster to switch. Nothing is charged until the effect applies. | 13.1 |
| D-23 | Hammer removes the tile, the tiles above fall one cell, and one new tile spawns at the top of that column. | 13.3 |
| D-24 | Swap works on any two tiles anywhere. Tapping the selected tile again deselects it. A tile with the same value as the selected one cannot be picked. | 13.4 |
| D-25 | Shuffle always leaves at least one valid chain when the board holds two tiles of equal value whose pair fits (D-15). Every board real play reaches holds such a pair, except at the ceiling. | 13.5 |
| D-26 | Double doubles one tile in place. No gravity and no spawn, unless the Double raises the spawn window and small tiles clear (D-38). | 13.6 |
| D-27 | Undo goes back one step only. It restores the board from before the last chain and takes that chain's points (bonus included) off the score. Every cost paid since then stays spent, including Undo's own cost. It also takes back the chain star and chain free booster that chain earned (D-50). | 13.7 |
| D-28 | Undo is affordable only when the score minus the last chain's points is at least the Undo cost. | 13.7 |
| D-29 | Undo does not lower Best Score or Best Tile and does not rewind the random number generator. | 13.7 |
| D-30 | Score never goes below zero: the rules model refuses any booster the player cannot afford. It never clamps a negative score to zero. | 13.8 |
| D-31 | Tile labels: the full number up to 1024. From 2048 up, a number from 1 to 512 plus one suffix per step of 1024: K, M, B, T, Q (2^56 is 64Q), then two lowercase letters aa to zz, then three (aaa and on), never using l or o. At most 4 characters up to 512Q; 5 from 128aa; 6 from 128aaa. | 14 |
| D-32 | The score and Best Score show in full with commas up to 10 digits (9,999,999,999). Past that, whole groups of three digits are dropped, never rounded up, and the same suffix sequence marks how many: 9,221,253,119B. Booster costs and the merge preview use the tile label format. | 14 |
| D-33 | The run (including this run's highest tile) saves as soon as each move resolves, and when the app is paused. The board starts showing a move only once its save has finished, so the player never sees a result that was not saved. A drag in progress and targeting mode are not saved. | 15 |
| D-34 | Starting a new game while a run is in progress asks for confirmation, then discards the saved run. | 15 |
| D-35 | One move at a time: no new chain or booster is accepted until the previous move has finished on screen. | 15 |
| D-36 | The click plays for every tile added to a chain, including the first, and once on commit. Never on backtrack or cancel. | 16 |
| D-37 | Rewritten 2026-10-21. The score and every tile are exact with no 64 bit limit, and tiles keep doubling past 2^62. A far ceiling remains: no tile above 2^65535 and no score of 2^65600 or more. Joining, the highlight, the move check, usability and the commit all apply the same ceiling test, so the run can always go on or end. | 5, 13.1 |
| D-38 | Small tile clearing: when a chain or a Double raises the spawn window's smallest value, every tile below the new smallest value clears at once, scores nothing, and the board refills (gravity, then spawns) before the move check. Replaces D-13. | 9.4 |
| D-39 | Hammer, Swap, Shuffle and Undo never trigger clearing. Undo brings back tiles the undone chain cleared. Clearing never touches Best Tile or this run's highest tile. A Hammer that lowers the highest tile lets smaller values spawn again until the window rises again. | 9.4 |
| D-40 | While dragging, exactly the tiles that would join if the finger moved onto them now are highlighted (D-04). Tiles already in the chain, including the backtrack tile, are never highlighted. | 6.7 |
| D-41 | This run's highest tile is the highest value on the board at any time this run, from any source. Hammer and Undo never lower it. It is saved with the run and shown on the end of run screen with the final score, Best Score, Best Tile, New game and the button back to the splash (D-47). | 11.4, 12.3 |
| D-42 | The no moves offer marks Shuffle as the suggested rescue when it is usable, otherwise Undo when it is usable, otherwise nothing. | 12.2 |
| D-43 | Hammer and Double act on one tap, and Swap acts on the tap of its second tile. There is no select then confirm step. A highlight under a pressed finger is press feedback only. | 13.1 |
| D-44 | INFO (replaces How to play, 2026-10-14): one guide of 23 short sections of fixed text (IN17, big numbers, added on 2026-10-21, and IN18 to IN23 for version 2) covering every rule the player meets, five with an example row of real tiles in the current skin. It opens only from INFO on the splash or in Pause, and back returns to where it was opened. | 21 |
| D-45 | Stars: one star for each value that leaves the spawn window for the first time in a run, from the first 2K tile on. The count is worked out from this run's highest tile and never stored, so Hammer, Undo and loading can never add one twice (128K gives 7 stars). A floor rise that removes no tile still earns its star. Every star move shows the clear notice with the stars earned. Version 2 adds chain stars on top of these (D-50). | 11.5 |
| D-46 | Free boosters: every 3 stars earn one, with no cap (stars now include chain stars, and a chain of 16 or more earns one more, D-50). While one is held, the next booster used is free whatever the score, and other conditions still apply. Cancelling targeting keeps it, Undo never gives one back, unused ones end with the run. The run saves how many were used. | 13.9 |
| D-47 | Splash screen (replaces the main menu, 2026-10-14): it shows at every launch of the app, with or without a saved run, and from the end of run screen. It holds the Settings gear, Best Score, Best Tile and three buttons: PLAY continues the saved run or starts a new one, INFO opens the guide, ABOUT opens About. Below them sits a small Buy me a coffee button (2026-10-17, section 15.5). Back on it quits. Coming back to an app still running in the background does not show it. Version 2 changes its buttons (D-56). | 15.4 |
| D-48 | Chain bonus (2026-12-05): a chain scores its sum plus a bonus, which is a percent of the sum rounded to the nearest whole point, halves up. The percent is a length share (4 to 7 tiles 10, 8 to 11 tiles 16, then 20, 23, 26, 28, 30, 32, 33, 35 at 40 tiles) plus a variety share for 3 or more different values (5, 8, 10, 12, 13, 14, then 15 for 9 or more). The merge result still comes from the sum alone. Standard game and challenges. | 11.6 |
| D-49 | What the player sees of the bonus: while dragging, the step word, the bonus so far, "Mix of N" and the star and free booster marks; on commit a reward that grows with the step (Nice, Great, Superb, Amazing, Incredible) plus Mix, star and free booster moments. 2 and 3 tile chains stay as quiet as today. No new sound. | 11.7 |
| D-50 | Chain stars: a chain of 8 or more tiles earns 1 star, always just one; 16 or more also earns 1 free booster. Stars = D-45 stars + chain stars. Free boosters earned = stars divided by 3, rounded down, + chain free boosters. Both chain counts are saved. Undo takes back what the undone chain earned, never raises the held count and never takes it below zero. No stars or free boosters in challenges. | 11.8, 13.9 |
| D-51 | High score list: the 10 best runs of the standard game on this phone, each with the run's peak score, highest tile and end date. A date the list would refuse (phone clock wrong) becomes the nearest real one: 9999-12-31 above year 9999, otherwise 2000-01-01. A run enters when it ends or is given up with New game. A version 1 profile starts with one row holding its Best Score. The list screen also shows the run in progress as a live row, so the top row always matches Best Score. Challenges never touch it. | 11.9 |
| D-52 | A challenge is a fixed puzzle: a board of 5 columns by 5 or 6 rows, 3, 5 or 10 moves, a target score and one fixed queue of drops per column. Tiles enter a column from the top, so the first tile in the queue lands lowest. The next 3 of every column show above it. A queue that runs out repeats from its start. | 22.1 |
| D-53 | Challenge rules: the chain rules, merge result and chain bonus of the standard game, nothing else. No boosters, stars, clearing or records. Won the moment a resolved move leaves the score at the target or above, lost when the moves run out or no move is left. Free retries. An attempt is never saved; only "beaten" is kept, per challenge. | 22.2 |
| D-54 | Difficulty: each of the 30 stops has a tier and must pass measurable criteria (greedy and lookahead players fail, most first moves are dead, the drops and their order matter, the bonus matters). The core-logic-dev's solver proves the best score exactly for 3 and 5 moves, and proves only beatability for 10 moves. | 22.3 |
| D-55 | The map: 30 stops on a winding path, beaten, next, open and locked. A stop is open when at most 3 unbeaten stops come before it. Tapping an open stop shows its number, moves and target, then Play. Progress reads "N of 30", and "All 30 beaten" once every stop is beaten (no Next marker then, every stop stays playable). | 22.4 |
| D-56 | Entry points: the splash gets Challenges and High scores (order Play, Challenges, High scores, Info, About). Pause in a standard run gets a Home choice that saves and shows the splash, where Play continues the run. Pause in a challenge offers Resume, Restart and Map. | 22.5, 15.4 |
| D-57 | Saving for version 2: the run saves chain stars, chain free boosters, the peak score and what the Undo snapshot's chain earned; the profile saves the high score list and the beaten challenges. A save from version 1 loads with chain stars 0, peak score equal to its score, a list seeded from Best Score and no challenges beaten. | 15.1 |

### 1.1 Sign-off

- Bart approved every rule in this document as recommended at Hard Stop 1 on 2026-10-10.
- **Q1 resolved:** Best Score updates live (D-16 stands).
- Bart added three things to v1 scope: small tiles clear automatically as the game moves up, as in 2248 (D-38 and D-39, replacing D-13); tiles that could join next are highlighted while dragging (D-40); the end of run screen shows this run's highest tile (D-41).
- Not added: a confirm step before Shuffle and Undo.
- D-42 and D-43 settle two gaps found in the Phase 1 design review.
- On 2026-10-13 Bart approved fixing security finding SEC-01 (two touching 2^62 tiles in a hand edited save could never end the run). D-37 now lists every rule at the 64 bit limit, and D-04, D-15, D-25, the 13.1 usability rule and Double's targets follow it. Tests AT-143 and AT-144. (On 2026-10-21 the limit moved to the far ceiling; the principle stands.)
- On 2026-10-13 Bart approved fixing every QA Phase 6 finding. In this document: AT-57 now uses Board P (QA Q1); the run saves the Best Score when it began, for the New best badge (12.3, 15.1, QA6-03, AT-145); and a move shows only once its save has finished (D-33, 15.1, QA6-06, AT-146).
- On 2026-10-13 Bart added three more things to v1 scope: a How to play screen (D-44), stars (D-45) and free boosters (D-46). He also added an About screen in Settings. It holds no game rules, so it has no D number; its acceptance tests are AT-140 to AT-142. D-44 to D-46 go to Bart for review through the DM.
- On 2026-10-14 Bart replaced the main menu with a splash screen that shows every time the app opens, with PLAY, INFO and ABOUT (D-47, section 15.4). It replaces his 2026-10-11 rule that reopening the app with a saved run goes straight back into the run. INFO is one full guide to the game and replaces How to play everywhere, Pause included (D-44 and section 21, rewritten). Every test that started from the main menu or relied on reopening straight into the run now goes through the splash. New tests AT-147 to AT-153. After QA's SPL-01, 15.1 also says which saved copy of the run loads (the last good copy of SEC-02, which Bart approved), with examples LG1 to LG4, and AT-154 tests it. D-44 and D-47 go to Bart for review through the DM, with one point to confirm: "every time the app opens" is read as every launch, not every return from the background (15.4).
- On 2026-10-17 Bart incorporated as Play, Inc. The attribution in About now reads "Copyright 2026 Play, Inc." exactly (AT-141). "Made by Bart Basi" stays. The same day he added a Buy me a coffee button at the bottom of the splash and a support block with the same button in About (section 15.5). The button hands one fixed https address to the phone's browser; the game itself still sends and receives nothing. It holds no game rules, so it has no new D number; D-47 now lists it. New tests AT-155 to AT-158. The INFO guide (section 21) says nothing about being offline or collecting no data, so it stays accurate as written.
- On 2026-10-21 Bart reached the 64 bit score limit in real play. His saved run had a score of 9,221,253,119,629,040,934 on a board of mostly 2^56 tiles. The smallest join on it (two 2^50) would score 2^51, which no longer fit under 2^63 minus 1, so every chain was refused while the joinable highlight still showed. The old D-37 had said only a hand edited save could come near the limit; that was wrong (D-37 explains why). Bart approved all the recommendations ("approve all recommendations"): the score is kept exactly with no 64 bit limit; tiles keep doubling past 2^62; a far ceiling remains only against tampered saves (MAX_EXPONENT 65535, MAX_SCORE_BITS 65600); long scores show at most 10 digits plus a letter (D-32); tile labels continue past T with Q and then a letter scheme (D-31). Rewritten: D-04, D-15, D-25, D-31, D-32, D-37, the 6.1 and 6.7 joining and highlight lists, 13.1 usability, 13.2 costs, 13.5 Shuffle's fallback, 13.6 Double's targets, 15.1 save ranges, sections 17 and 18. The save format does not change, and every earlier save loads unchanged, Bart's included. AT-143 and AT-144 now test the new ceiling; AT-85 to AT-88, AT-95, AT-117 and AT-56 are updated; AT-159 to AT-169 are new.
- Also on 2026-10-21 Bart asked for the Buy me a coffee button on the play screen too, never in the way of play (section 15.5, placement in DESIGN_SYSTEM.md 7.15). It holds no game rules, so it has no D number. It shows only where the screen has spare room, hides while the offer, Pause, targeting, the new game confirmation or the end of run screen is open, and fires only on its own tap. AT-155 and AT-157 are updated; AT-170 and AT-171 are new. Bart then approved a quiet Buy me a coffee row in the Pause panel too: coming back from the browser shows Pause as it was, run untouched (AT-155, AT-157, AT-171 (d)).
- On 2026-10-21 (QA Lows) Bart approved fixing the six Low QA findings. In this document: AT-170 (a) no longer expects a fixed score of 5,008, because the slide to the button can pass over tiles that join or backtrack; the chain as built commits as usual (D-06) and no hand off happens (QA21-01). AT-168 now says the automated unit test may run at least 10 seeds instead of 200, with every other part as written (500 actions, all five boosters, every touching neighbor, the highlight checked after boosters too); the full 200 seed run is QA's check at each review (QA21-02). The automated test may also steer half its drag starts and finger moves toward joinable tiles so it reaches the ceiling; QA's run stays purely random. AT-166 now reads the tile suffix from the label of exponent 10s + 1 minus its leading "2", since 2^10 shows in full as "1024" and gave no suffix for s = 1 (found by the core-logic-dev).
- On 2026-12-05 Bart asked for version 2 (D-48 to D-57, waiting for his sign-off). Chain bonus for long and varied chains with visible rewards that grow with the chain (D-48, D-49); a star for a chain of 8 or more tiles and a free booster use for 16 or more, which Bart chose over 9 and 17 (D-50); a high score list (D-51); 30 challenges of 3, 5 and 10 moves with fixed drops shown as Next tiles (D-52 to D-54, Bart's choices); a map as a challenge path (D-55); and a way into both from the splash, with Home in Pause (D-56, the DM's addition the same day). Saving is D-57. Where the designer departed from the DM's first recommendation: the bonus rounds to the nearest point, not down, because four 2s would score no bonus at all (11.6); Undo is charged normally when every free booster held would be taken back by it, so a long chain cannot be redone for free new tiles (11.8); the high score list shows the run in progress as a live row, so Best Score and the top row always agree (11.9). Existing tests whose numbers change because of the bonus were updated in place (AT-17, AT-20, AT-25, AT-26, AT-79, AT-81, AT-100, AT-170). New tests AT-172 to AT-218. Update 2026-12-06: a high score date the list would refuse becomes the nearest real one, 9999-12-31 or 2000-01-01 (11.9, AT-218); the map shows "All 30 beaten" in place of "30 of 30" (D-55, AT-209); the Java challenge tool's working definitions are adopted in 22.3, and undo and redo of a free booster chain is accepted as a known edge (CS13, SEC-09). Open for Bart: how often free boosters will come from chain stars (section 17.1) is the least certain number in this document, and is the first thing to check in play.

### 1.2 Decisions highlighted for Hard Stop 1

These settled gaps the brief left open and shape how the game feels, so they were pointed out to Bart at Hard Stop 1:

- D-02 (round down): makes progress steadier and the late game tenser than rounding up.
- D-20 (costs scale with the highest tile): a booster costs about the same share of a typical score all run.
- D-27 (Undo after a booster): Undo also reverts any booster used after the last chain, and that booster's cost stays spent. This stops "booster then Undo" from being free.
- A-1 (screen sizes, changed after the design review): full spec (56 dp tiles, 12 dp digits) on 18:9 phones (360 x 720 dp) and taller, nearly every phone sold since about 2018. 16:9 phones still work, with smaller tiles of about 45 to 53 dp and labels scaled to fit.

## 2. Assumptions

| ID | Assumption | Why it matters |
|---|---|---|
| A-1 | Full spec on 18:9 phones (360 x 720 dp) and taller, which is nearly every phone sold since about 2018: tiles at least 56 dp and label digits at least 12 dp tall on every label with no letter or one capital suffix (every label up to 512Q). Labels with lowercase letters (from 1aa on) keep digits at least 15 percent of the tile side (2026-10-21, section 14.1). 16:9 phones (360 x 640 dp) are still supported with smaller tiles, about 45 to 53 dp depending on the direction and on whether the phone shows on-screen buttons. There, labels keep the same share of the tile side as on the skin's own full spec tile (section 14.1). If the chosen direction misses 56 dp at 18:9, its HUD and booster bar are slimmed in Phase 2. | Number labels (section 14) must be readable at these sizes. |
| A-2 | The typical scores in section 17 are estimates from a simple model, not playtest data. | Booster costs are tuned against them. They should be checked in Phase 4 play and retuned in section 18 if needed. |

## 3. Terms and notation

| Term | Meaning |
|---|---|
| Cell (c, r) | Column c from 0 (left) to 4 (right), row r from 0 (top) to 7 (bottom). Gravity pulls toward row 7. |
| Touching | Two different cells whose column and row each differ by at most 1. Each cell touches up to 8 others. |
| Chain | The ordered list of cells the finger has joined in one drag. |
| Sum | The total of the values in a chain. |
| H | The value of the highest tile on the board right now. |
| B | The booster cost basis, the larger of H and 128 (section 13.2). |
| Label | The text shown on a tile for its value (section 14). |
| Move | A committed chain, or one use of a booster (Undo included). |
| Resolved | The rules model has fully applied a move, including gravity and spawns. |
| Spawn window | The four values that new tiles can have right now (section 9). |
| Window floor | The smallest value in the spawn window: the larger of 16 and H / 64, divided by 8. It is 2 until H reaches 2048, then H / 512. |
| Joinable tile | A tile that would join the chain if the finger moved onto it now (section 6.1). |
| Run highest tile | The highest value that has been on the board at any time during this run (section 11.4). |
| Stars | The stars of D-45 (how many values have left the spawn window for the first time this run, worked out from the run highest tile, section 11.5) plus the chain stars (section 11.8). |
| Free booster | One booster use that charges nothing. Every 3 stars earn one, and a chain of 16 or more tiles earns one more (sections 11.8 and 13.9). |
| Chain star | A star earned by one chain of 8 or more tiles (D-50). Counted and saved, unlike the stars of D-45. |
| Step | A chain's length divided by 4, rounded down. It sets the length share of the chain bonus (D-48). |
| Variety | How many different tile values a chain holds. 3 or more earns the variety share (D-48). |
| Chain bonus | The extra points a chain of 4 or more tiles scores on top of its sum (D-48). |
| Points | What a committed chain adds to the score: its sum plus its chain bonus. |
| Peak score | The highest score a run has held after any resolved move (section 11.9). |
| Challenge | A fixed puzzle of 3, 5 or 10 moves with a target score (section 22). |
| Queue | The fixed list of tiles that drop into one column of a challenge (section 22.1). |
| Stop | One challenge on the map (section 22.4). |
| Charge | What a booster use takes from the score: its cost (section 13.2), or 0 when a free booster is used. |
| Valid move | Any chain of 2 or more tiles that the player could commit right now. |
| Exponent | The k of a tile 2^k. The code keeps tiles as exponents (docs/ARCHITECTURE.md section 17). |
| Ceiling | The far limit of D-37: no tile above 2^MAX_EXPONENT (2^65535), and the score always below 2^MAX_SCORE_BITS (2^65600). |
| Fits | A chain fits when its merge result is at most 2^65535 and the score plus its points (sum plus chain bonus, D-48) stays below 2^65600 (D-37). |

## 4. Confirmed rules (copied unchanged from docs/BRIEF.md, section 3)

These are Bart's words. Nothing in this document changes them. Sections 5 to 16 only fill the gaps.

**Board.** A grid of numbered tiles. Every value is a power of two. 5 columns by 8 rows unless the designer has a strong reason to change it.

**Making a chain.** The player drags a finger across tiles that touch, in any of eight directions (including diagonals). A tile cannot be used twice in one chain.

- The chain must start with two tiles of equal value.
- Each next tile must equal the previous tile or be double it.
- Lifting the finger with a chain of 2 or more commits it. Lifting on an invalid chain cancels with no penalty.

**Merge result.** The connected values are summed and converted to a power of two. Designer decides the rounding rule (round down or round up to a power of two) and shows at least six worked examples. The live result shows as a preview while dragging.

**After a merge.** The result lands on the last tile of the chain. Other chain tiles clear, tiles above fall down, and new tiles spawn from the top. Designer decides the spawn table: which values can spawn and how that range moves up as the board's highest tile grows.

**Score.** Each committed chain adds the sum of its tile values to the score. Track Best Score and Best Tile separately, because spending on boosters lowers the final score.

*Version 2 (2026-12-05) adds to this, it does not remove it:* a committed chain of 4 or more tiles also adds a chain bonus (D-48). Where this section says "the sum" for score, read "the points", which is the sum plus the bonus.

**Game over.** No valid chain exists on the board. Designer decides how the game-over moment offers any booster the player can still afford (Shuffle is the obvious rescue) before the run ends.

**Boosters.** Paid from current score. A booster the player cannot afford is visibly disabled. Score can never go below zero.

| Booster | Effect | Target |
|---|---|---|
| Hammer | Destroys one tile; tiles above fall, a new tile spawns | One tile |
| Swap | Swaps two tiles | Two tiles |
| Shuffle | Randomly rearranges the whole board | None |
| Double | Doubles one tile's value | One tile |
| Undo | Restores board and score to before the last chain. The Undo cost stays spent. | None |

Designer decides each booster's cost (flat, or scaled to board progress) with reasoning and examples from an early, mid and late game. Targeting boosters can be cancelled by tapping the booster again.

**Number display.** Large values abbreviate (for example 1024 stays, 2048 becomes 2K). Designer decides the exact threshold and format, and it must stay readable on the smallest tile size we support.

**Persistence.** The current run saves automatically and resumes after the app is closed or killed. Settings (sound on or off, selected skin) and Best Score and Best Tile persist.

## 5. Board

**D-01. The board is 5 columns by 8 rows (40 cells).**

Reasoning:

- It is the proven layout for this mechanic, and the brief's default.
- On an 18:9 or taller phone 360 dp wide, a tile is at least 56 dp (assumption A-1), above the 48 dp Android touch target, so diagonal drags stay accurate. On 16:9 phones tiles drop to about 45 to 53 dp; the hit radius (D-07) scales with the tile.
- 40 cells hold the full late game spread: four spawn values plus about seven levels of larger tiles up to the highest tile (section 9), with room left to maneuver. Fewer cells would end runs too early. More columns would push tiles under 56 dp.

Rules:

- Every cell holds exactly one tile whenever no move is resolving. Empty cells exist only inside a resolving move (between clearing and spawning).
- Every value is a power of two, from 2 up to the ceiling, 2^65535 (D-37).

**D-37. The score and tile values have no fixed size limit, with one far ceiling (rewritten 2026-10-21).**

Bart's decision (2026-10-21): the score is kept exactly with no 64 bit limit, and tiles keep doubling past 2^62. A far ceiling remains only to refuse tampered saves.

**What went wrong with the old rule.** The old D-37 kept values and the score in 64 bit integers and said a run "would need billions of moves" to get near the limit, so that "only a hand edited save" could. That was wrong, and Bart hit the limit in real play: score 9,221,253,119,629,040,934, highest tile 2^56. The mistake: the spawn window rises with the highest tile (D-10), so every doubling of H takes about the same number of moves (about 190 in the section 17 model), and the score grows in step with H (each chain pays its full sum). The score therefore doubles about once per doubling of H, and 64 bits only hold about 63 doublings. Bart went from a highest tile of 2^17 (128K) to 2^56 in about a week, 39 doublings. At that pace the old limit was days away, not billions of moves.

**Rules.**

- Every tile value, sum, cost and score is exact. No floats anywhere. The code keeps a tile as its exponent k and the score as an exact whole number of any length (docs/ARCHITECTURE.md section 17).
- Tiles keep doubling past 2^62. Two 2^62 tiles merge into 2^63 like any other pair.
- The ceiling, two constants in section 18:
  - MAX_EXPONENT = 65535: no tile is ever above 2^65535.
  - MAX_SCORE_BITS = 65600: the score is always below 2^65600, a number of 19,748 digits.
- A chain **fits** when both hold: its merge result (D-02) is at most 2^65535, and the score plus its points (its sum plus its chain bonus, D-48) stays below 2^65600. A pair has no bonus, so for a pair the points are the sum.

**How far away the ceiling is.** These are estimates, written out so nobody repeats the old mistake:

| Measure | Value |
|---|---|
| Doublings of the highest tile from Bart's 2^56 to 2^65535 | 65,479 |
| At Bart's pace, 39 doublings in about a week | about 1,680 weeks, about 32 years of play at that pace |
| In moves, at about 190 moves per doubling (section 17) | about 12.4 million moves |
| Nonstop, day and night, one move every 2 seconds | about 9 to 10 months |

So no person playing normally will reach the tile ceiling, but it is decades of play, not "impossible". A program playing nonstop could reach it within a year. That is why the rules at the ceiling below are real rules that must work, not dead code.

The score ceiling is much further. At the tile ceiling a typical score is about 18 times 2^65535 (section 17), or about 128 times it at Bart's own ratio, so below 2^65543. No chain can pay 2^65537 or more (its sum is below 2^65536 or its result would pass the tile ceiling, and the bonus is at most half the sum), so climbing from there to 2^65600 would take about 2^64 more chains. Only a tampered save can bring the score near 2^65600.

Why keep a ceiling at all: a tampered save could otherwise hand the game a number with millions of digits, and every save check, display and sum would have to cope with it. The ceiling keeps every number the game handles to a known size. 65535 also keeps an exponent small, and 65600 leaves 65 bits of room above the largest tile, so the score ceiling never decides anything in real play.

**Each rule at the ceiling.** The SEC-01 principle stands: the joining rule, the highlight, the move check and usability always agree with what the commit refuses, so the run can always go on or end.

- Joining (D-04): a tile joins only if the chain with it still fits. The highlight (D-40) uses the same test, so it never shows a tile that the commit would refuse. On 2026-10-21 the highlight left out the score part of this test, so Bart's board showed joinable tiles that every commit refused. That cannot happen now.
- Commit (6.1): a chain that does not fit is refused and changes nothing. Because joining already applies the test, a chain the player can drag always commits.
- Move check (D-15): a touching equal pair counts as a move only when it fits. A longer chain from the same pair has a bigger sum and a result at least as big, so if the pair does not fit, no chain from it does.
- Double (13.6): a target must be below 2^65535.
- Costs (13.2): the largest possible cost is Double when H is 2^65535: 2 x 2^65535 = 2^65536. Every cost is far below the score ceiling, so a cost is affordable exactly when the score covers it (D-30). The old rule that a cost could itself pass the limit is gone.
- Usability (13.1): a booster that could do nothing on the board is not usable, even when affordable or free. On an all 2^65535 board only Hammer can act.
- A board where the score blocks every pair: no move, so the offer opens (D-19). Every pair pays at most 2^65536, so the score is then at least 2^65600 minus 2^65536, far above every cost (section 18 keeps this true if the constants change). Every booster that can act is affordable, each use lowers the score, and End run is always there. One Shuffle or Hammer usually lowers the score enough for the small pairs to fit again (AT-167).
- A board of 2^65535 tiles only: no pair fits, so the offer opens or the run ends (AT-144). In real play this is how a run that reached the ceiling would end.
- Saves (15.1): a saved tile above 2^65535, or a saved score of 2^65600 or more, is refused.

Reasoning: the rules model must refuse a move it cannot make, and every rule the player sees must agree with that refusal. Otherwise a run sits in a state the rules call playable while nothing can be played. That was security finding SEC-01 (two touching 2^62 tiles counted as a move, fixed on 2026-10-13), and on 2026-10-21 it was Bart's real run, where the highlight and the move check did not include the score test. Moving the ceiling from 64 bits to 2^65535 changes the numbers, not the principle.

## 6. Making a chain

### 6.1 Joining rule (D-04)

The chain starts at the first tile the finger is over: the tile under the touch down point, or, if the touch lands in a gap, the first tile the finger then enters. That tile is the chain's first tile (length 1).

As the finger moves, a tile T joins the chain only if all of these hold:

1. T touches the chain's last tile (eight directions).
2. T is not already in the chain.
3. If the chain has 1 tile: T's value equals the last tile's value.
4. If the chain has 2 or more tiles: T's value equals the last tile's value, or is exactly double it.
5. The chain with T added fits (D-37): its merge result is at most 2^65535, and the score plus its points (sum plus chain bonus, D-48) stays below 2^65600. A chain can fail this only at the ceiling: with tiles near 2^65535, or with a score within the chain's points of 2^65600. A longer chain can fail this although its first two tiles fit, because each added tile raises the sum and can raise the bonus (AT-176).

If any condition fails, nothing happens. The finger may pass over T, and the chain stays as it was. Because a breaking tile can never join, the chain is valid at every moment once it has 2 tiles. The only "invalid chain" the player can lift on is a chain of 1 tile, which cancels with no penalty: board, score and Undo state stay exactly as they were.

Reasoning: refusing a bad tile is easier to read than letting it join and then failing the whole chain on lift. The player never loses a long chain to one slip.

The rules model also checks any chain handed to it before committing. A list of cells is a valid chain if and only if:

- it has 2 or more cells, all different;
- each cell touches the one before it;
- the second value equals the first;
- every later value equals the value before it or is double it;
- it fits (D-37): its merge result is at most 2^65535, and the score plus its points (sum plus chain bonus) stays below 2^65600.

An invalid list is refused and changes nothing. Joining (condition 5 above) and this check use the same fit test, so a chain the player built by dragging is never refused at the commit.

### 6.2 Backtracking (D-05)

- If the finger moves onto the tile just before the last one, the last tile leaves the chain. Repeating this can shrink the chain back to its first tile.
- The first tile never leaves the chain during a drag. Lifting with only the first tile cancels.
- Moving onto any other tile already in the chain does nothing.
- A tile removed by backtracking can join again later in the same drag, following 6.1.

### 6.3 Path, leaving the board, lifting (D-06)

- The path may cross itself, for example (1,1) to (2,2) and later (2,1) to (1,2). The only rule is that each tile is used once.
- If the finger leaves the board, the chain stays as it is. Tiles join again when the finger comes back over a touching tile.
- Lifting the finger anywhere, on or off the board, commits a chain of 2 or more tiles and cancels a chain of 1.
- There is no limit on chain length other than the 40 cells.

### 6.4 Hit area (D-07)

The tile pitch is the distance between the centers of two side by side cells. The finger is "over" a tile only when it is within 0.42 times the pitch of that tile's center.

Reasoning: when the finger slides diagonally from one tile center to the next, its closest approach to the two side tiles' centers is 0.71 times the pitch. A radius of 0.42 leaves a clear margin, so a diagonal move never catches a side tile by accident. Between hit areas there are small dead zones where nothing happens.

Worked examples (pitch 60 dp, so the radius is 25.2 dp):

| Finger position relative to a tile center | Over that tile? |
|---|---|
| 20 dp to the right | Yes |
| 25 dp up | Yes |
| 27 dp to the left | No |
| 18 dp right and 18 dp down (25.5 dp away) | No |
| On the corner point shared by four cells (42.4 dp from each center) | No, over none of them |

### 6.5 One finger (D-08)

- Only the first finger that touches the board counts. Other fingers are ignored until it lifts.
- While a chain is being dragged, taps on booster buttons are ignored.
- If the app loses focus or the pause screen opens during a drag, the drag is cancelled with no penalty.

### 6.6 Worked examples

Part of a board (all other cells do not matter here):

```
         c1   c2   c3
row 5:    4    8   16
row 6:    2    2    4
row 7:    8   32    8
```

| # | Finger path | What happens | Chain after | Preview |
|---|---|---|---|---|
| C1 | (1,6) | First tile | 2 | none |
| C2 | then (2,6) | 2 equals 2, joins | 2, 2 | 4 |
| C3 | then (3,6) | 4 is double 2, joins | 2, 2, 4 | 8 |
| C4 | then (2,7) | 32 is 8 times 4, does not join | 2, 2, 4 | 8 |
| C5 | then (2,5) | Touches (3,6) diagonally, 8 is double 4, joins | 2, 2, 4, 8 | 16 |
| C6 | then (1,5) | 4 is half of 8, does not join | 2, 2, 4, 8 | 16 |
| C7 | then (3,5) | 16 is double 8, joins | 2, 2, 4, 8, 16 | 32 |
| C8 | then back to (2,5) | Previous tile, so 16 leaves | 2, 2, 4, 8 | 16 |
| C9 | then (2,6) | Already in the chain, not the previous tile, ignored | 2, 2, 4, 8 | 16 |
| C10 | lift | Commits: sum 16, chain bonus 2 (4 tiles, 3 different values, D-48), points +18, result 16 placed on (2,5), then gravity (section 8) | | |

A second drag on the same board: start at (1,6) = 2, move to (1,5) = 4. The 4 does not join because the first two tiles must be equal. Lift: the chain has 1 tile, so it cancels. Nothing changes.

### 6.7 Joinable highlight (D-40)

While a chain is being dragged, every joinable tile is highlighted, and no other tile. A tile is joinable when the joining rule (6.1) would let it join if the finger moved onto it now:

1. It touches the chain's last tile (eight directions).
2. It is not already in the chain.
3. Chain of 1 tile: its value equals the first tile's value.
4. Chain of 2 or more tiles: its value equals the last tile's value or is exactly double it.
5. The chain with it added fits (D-37, condition 5 of 6.1, with the chain bonus in the points). Added on 2026-10-21: before, the highlight left this out, and on Bart's board it showed tiles that every commit then refused.

Further rules:

- The set is worked out again every time the chain changes: a tile joins, or a backtrack removes one. Finger movement that changes nothing (passing over a tile that cannot join, or the dead zones of D-07) does not change it.
- Tiles already in the chain are never highlighted as joinable. That includes the tile just before the last one, which a backtrack would return to (D-05). The look of chain tiles is unchanged by this rule.
- After a backtrack, the set comes from the new last tile. The tile that just left the chain is highlighted again if it is joinable from there.
- If no tile is joinable, nothing is highlighted. The player can backtrack or lift.
- No highlight before the first tile is touched, after the finger lifts, in targeting mode, or during the no moves offer.
- The highlight is only a display. It does not change hit testing: a tile still joins only when the finger is within the D-07 radius.
- The player can rely on it both ways: a highlighted tile always joins when the finger reaches it, and a tile that is not highlighted never does. A chain built only from highlighted tiles always commits on lift (AT-168).
- How the highlight looks is a design system choice.

Worked examples on Board P (section 19.0):

| # | Chain so far (cells) | Last tile | Highlighted | Why the other touching tiles are not |
|---|---|---|---|---|
| HL1 | (1,6) | 2 | (0,6), (2,6) | The other neighbors are 4, 8 or 32. A double does not count yet at 1 tile. |
| HL2 | (1,6), (2,6) | 2 | (1,5), (3,6) (both 4) | (1,6) is in the chain (it is the backtrack tile). 8, 16 and 32 are more than double. |
| HL3 | (1,6), (2,6), (3,6) | 4 | (2,5), (4,5), (3,7), (4,7) (all 8) | (4,6) = 2 is half. (3,5) = 16 and (2,7) = 32 are too big. |
| HL4 | (1,6), (2,6), (3,6), (2,5) | 8 | (3,5) (16) | Its free neighbors are 2s and 4s. Three neighbors are in the chain. |
| HL5 | (1,6), (2,6), (3,6), (2,5), (3,5) | 16 | none | No free neighbor is 16 or 32. |
| HL6 | backtrack from HL5 onto (2,5) | 8 | (3,5) | Same as HL4: the 16 that just left is joinable again. |
| HL7 | (2,7) | 32 | none | No neighbor is 32. |

## 7. Merge result and preview

### 7.1 Rounding (D-02)

**The result is the largest power of two that is not more than the sum.**

Developers compute it with integer bit operations (keep the highest set bit of the sum), never with floating point logarithms. With tiles kept as exponents, the result's exponent is the bit length of the exact sum minus 1 (docs/ARCHITECTURE.md section 17).

Two facts follow and are useful for tests:

- The result is never more than the sum.
- The result is always at least double the last tile of the chain. Reason: before the last tile (value M) the chain already holds at least M. The smallest case is a, a, 2a, 4a, ..., M/2, which sums to exactly M. So the sum is at least 2M.

Reasoning for rounding down rather than up:

1. A merge never creates value. The total value on the board can only stay the same or drop through a merge, so only spawns add value. Difficulty is then set by one thing, the spawn table, which makes it predictable and tunable.
2. The rule is easy to read: the result is at least double the biggest tile, and more only when the sum reaches the next power of two. Planning chains whose sums land on a power of two is the skill the game teaches.
3. Long chains still pay. Every tile adds its full value to the score and frees a cell.
4. Rounding up inflates fast. Five 2s would make 16, and long chains of small tiles would jump several levels at once. The highest tile would race ahead of the rest of the board and the late game would lose its tension.

### 7.2 Worked examples

| # | Chain in drag order | Sum | Result (round down) | Round up would give | Sum added to the score (version 2 adds the chain bonus on top: see below) |
|---|---|---|---|---|---|
| M1 | 2, 2 | 4 | 4 (sum is already a power of two) | 4 | 4 |
| M2 | 2, 2, 2 | 6 | 4 | 8 | 6 |
| M3 | 4, 4, 8 | 16 | 16 (sum is already a power of two) | 16 | 16 |
| M4 | 2, 2, 2, 2, 2 | 10 | 8 | 16 | 10 |
| M5 | 2, 2, 4, 8, 16, 32 (four doubling steps) | 64 | 64 | 64 | 64 |
| M6 | 8, 8, 8, 16, 16, 32 | 88 | 64 | 128 | 88 |
| M7 | 2, 2, 2, 2, 2, 2, 2, 2, 4, 4, 8 (long chain, 11 tiles) | 32 | 32 | 32 | 32 |
| M8 | 2, 2, 4, 4, 4, 8, 8, 16 (three doubling steps) | 48 | 32 | 64 | 48 |
| M9 | 512, 512, 1024, 1024 | 3072 | 2048, shown as 2K | 4096 | 3072 |
| M10 | 64, 64, 64, 64 | 256 | 256 | 256 | 256 |
| M11 | 2^62, 2^62 (past the old 64 bit limit, D-37) | 2^63 | 2^63, shown as 8aa | 2^63 | 2^63 (9,223,372,036,854,775,808) |

Check of the "at least double the last tile" fact: M2 last tile 2, result 4. M6 last tile 32, result 64. M8 last tile 16, result 32. M9 last tile 1024, result 2048.

Version 2 (D-48): the merge result comes from the sum alone, as above. The points added to the score are the sum plus the chain bonus. Chains of 2 or 3 tiles (M1, M2, M3, M11) have no bonus. The others, with the bonus:

| # | Tiles | Different values | Length share | Variety share | Bonus | Points added |
|---|---|---|---|---|---|---|
| M1 | 2 | 1 | 0 | 0 | 0 | 4 |
| M2 | 3 | 1 | 0 | 0 | 0 | 6 |
| M3 | 3 | 2 | 0 | 0 | 0 | 16 |
| M4 | 5 | 1 | 10 | 0 | 1 | 11 |
| M5 | 6 | 5 | 10 | 10 | 13 | 77 |
| M6 | 6 | 3 | 10 | 5 | 13 | 101 |
| M7 | 11 | 3 | 16 | 5 | 7 | 39 |
| M8 | 8 | 4 | 16 | 8 | 12 | 60 |
| M9 | 4 | 2 | 10 | 0 | 307 | 3,379 |
| M10 | 4 | 1 | 10 | 0 | 26 | 282 |
| M11 | 2 | 1 | 0 | 0 | 0 | 2^63 |

(Shares in percent. The working is in 11.6.)

### 7.3 Live preview (D-03)

- From the moment the chain has 2 tiles, the player sees the result value of the current chain, as a tile label (section 14).
- It updates after every tile added or removed.
- It is hidden when the chain has 1 tile, and removed when the finger lifts (commit or cancel).
- The player must always be able to see which tiles are in the chain and in what order, and the preview must not sit under the finger. Where and how it is drawn is a design system choice.

Worked example, dragging chain M8 one tile at a time:

| Step | Chain so far | Sum | Preview |
|---|---|---|---|
| 1 | 2 | 2 | none |
| 2 | 2, 2 | 4 | 4 |
| 3 | 2, 2, 4 | 8 | 8 |
| 4 | 2, 2, 4, 4 | 12 | 8 (unchanged: this tile adds points but does not raise the result) |
| 5 | 2, 2, 4, 4, 4 | 16 | 16 |
| 6 | 2, 2, 4, 4, 4, 8 | 24 | 16 |
| 7 | 2, 2, 4, 4, 4, 8, 8 | 32 | 32 |
| 8 | 2, 2, 4, 4, 4, 8, 8, 16 | 48 | 32 |
| 9 | backtrack off the 16 | 32 | 32 |

## 8. Resolving a committed chain

**D-09. A committed chain resolves in this exact order:**

1. Undo snapshot: store the board as it is now, the chain's points (its sum plus its chain bonus, D-48) and what the chain is about to earn: whether it earns a chain star and a chain free booster (D-50). This replaces any older snapshot (section 13.7).
2. Add the points to the score. The merge result in step 3 comes from the sum alone, not from the points (D-02).
3. Put the result value (section 7) in the chain's last cell.
4. Empty every other cell of the chain. Then small tile clearing (D-38, section 9.4): if this chain raised the window floor, also empty every cell whose value is below the new window floor.
5. Gravity: in each column, tiles move straight down to fill the empty cells below them, keeping their order. The result tile falls too if cells below it were emptied.
6. Spawn: fill every empty cell (section 9). After gravity all empty cells are at the top of their columns.
7. Records: Best Score becomes the larger of Best Score and the score. Best Tile becomes the larger of Best Tile and H. The run highest tile updates here too (D-41), and with it the stars and the free boosters earned (D-45, D-46). The run's peak score becomes the larger of itself and the score (section 11.9). If the chain had 8 or more tiles it earns its chain star, and with 16 or more also its chain free booster (D-50).
8. Save the run (section 15).
9. Move check: if the board has no valid move, open the no moves offer (section 12).

Steps 1 to 9 happen at once in the rules model. Animations play afterwards and never change the outcome.

Gravity worked examples. Values are listed top (row 0) to bottom (row 7).

**G1. Straight down, result does not move.** Column 2 holds 4, 16, 2, 8, 8, 8, 32, 64. Chain (2,3), (2,4), (2,5), values 8, 8, 8. Sum 24, result 16, points +24.

| Stage | Column 2, rows 0 to 7 |
|---|---|
| After steps 3 and 4 | 4, 16, 2, empty, empty, 16, 32, 64 |
| After gravity | empty, empty, 4, 16, 2, 16, 32, 64 |
| After spawn | new, new, 4, 16, 2, 16, 32, 64 |

**G2. The result tile falls.** Column 0 holds 2, 4, 8, 16, 32, 8, 4, 4. Chain (0,7), (0,6), (0,5), values 4, 4, 8. Sum 16, result 16 on (0,5), points +16.

| Stage | Column 0, rows 0 to 7 |
|---|---|
| After steps 3 and 4 | 2, 4, 8, 16, 32, 16, empty, empty |
| After gravity | empty, empty, 2, 4, 8, 16, 32, 16 |
| After spawn | new, new, 2, 4, 8, 16, 32, 16 |

**G3. Across columns.** Chain (1,6) = 2, (2,7) = 2, (3,6) = 4. Sum 8, result 8 on (3,6), points +8. Cell (1,6) empties: column 1 rows 0 to 5 fall one row and (1,0) spawns. Cell (2,7) empties: column 2 rows 0 to 6 fall one row and (2,0) spawns. Column 3 does not move. Spawn order: (1,0) first, then (2,0).

## 9. Spawning

### 9.1 Spawn window (D-10)

Let H be the highest tile on the board.

- Top = the larger of 16 and H / 64.
- The window is Top / 8, Top / 4, Top / 2 and Top.
- Weights, smallest value first: 40, 30, 20, 10.
- One draw: pick a whole number n from 0 to 99 with equal chance. 0 to 39 gives the smallest value, 40 to 69 the second, 70 to 89 the third, 90 to 99 the top value.
- The average spawned value is 2.6 times the smallest window value.

| Highest tile H | Spawn window (40, 30, 20, 10) | Average spawn |
|---|---|---|
| 2 to 1024 | 2, 4, 8, 16 | 5.2 |
| 2048 (2K) | 4, 8, 16, 32 | 10.4 |
| 4096 (4K) | 8, 16, 32, 64 | 20.8 |
| 8192 (8K) | 16, 32, 64, 128 | 41.6 |
| 16384 (16K) | 32, 64, 128, 256 | 83.2 |
| 32768 (32K) | 64, 128, 256, 512 | 166.4 |
| 65536 (64K) | 128, 256, 512, 1024 | 332.8 |
| 131072 (128K) | 256, 512, 1024, 2048 | 665.6 |
| 262144 (256K) | 512, 1024, 2048, 4096 | 1331.2 |
| 524288 (512K) | 1024, 2048, 4096, 8192 | 2662.4 |
| 1048576 (1M) | 2048, 4096, 8192, 16384 | 5324.8 |
| Each further doubling of H | The window moves up one step | Doubles |

Reasoning:

- The starting window of 2 to 16 gives plenty of equal pairs, and four values in a row give chains steps to climb.
- The window stays put until H reaches 2048, so players learn on small numbers. After that it moves up one step each time H doubles. The gap between new tiles and the highest tile stays fixed (H / 512 to H / 64), so each new record takes about the same amount of play, and long runs never stall grinding 2s toward a million.
- The smallest value is the most common, so equal pairs stay common and a board rarely dies by plain bad luck.
- Four values, not more: every extra value makes equal pairs rarer.

### 9.2 When the window is worked out (D-11)

The window is worked out once at the start of each spawn step, from the board after gravity. Spawns in the same step cannot change it: a spawn is never above Top, and Top is 16 or H / 64. The same applies to the spawn after a Hammer (section 13.3) and to the starting board (section 10), which counts as H below 16.

| # | Situation | H when spawning | Window |
|---|---|---|---|
| S1 | H is 1024. The player merges 1024, 1024 into 2048. | 2048 | 4, 8, 16, 32 |
| S2 | H is 4096 (only one), next highest 1024. The player hammers the 4096. | 1024 | 2, 4, 8, 16 |
| S3 | H is 2048. The player merges 2, 2, 2 elsewhere. | 2048 | 4, 8, 16, 32 |
| S4 | H is 131072. The player merges 65536, 65536 into 131072. | 131072 | 256, 512, 1024, 2048 |

### 9.3 Fill order (D-12)

Empty cells fill column by column from column 0 to column 4, and inside a column from the top row down. One draw per cell, in that order. This fixes the order of random draws, so a seeded run always repeats.

Worked example: after gravity the empty cells are (3,0), (1,0) and (1,1). The next three draws give 8, 2 and 4. Result: (1,0) = 8, (1,1) = 2, (3,0) = 4.

### 9.4 Small tile clearing (D-38 and D-39, replacing D-13)

D-13 (small tiles stay) was replaced at Hard Stop 1. Bart asked for small tiles to clear automatically as the game moves up, as in 2248.

**D-38. Trigger and effect.**

- The window floor (section 3) is worked out from the board before a move and again right after the move's result is in place: after the chain's result is placed and its other cells emptied, or after a Double.
- If the floor went up, every tile on the board whose value is below the new floor is removed at once. A big jump can clear several values in one go (example CL3).
- Only a committed chain or a Double triggers it. Undo can also raise H, when it brings back a tile that was hammered after the chain, but Undo never triggers clearing (D-39).
- Cleared tiles score no points (D-18 stands: only chains add points).
- The clear happens inside the move, before gravity (step 4 of section 8). Then gravity, spawns, records, save and the move check run as usual. H does not change during clearing or gravity, so the spawn window for the refill is the new one. New tiles are never below the floor.
- Clearing never removes the result tile or the doubled tile. They are the new H, and after a rise the floor is H / 512.
- The move check runs after the refill, so clearing can create a valid move (CL1, CL2) or leave the board with none.
- The player must see which values were cleared and that they no longer spawn. How this is shown is a design system choice. It is part of the move's animation, so D-35 applies.

**D-39. Interaction with other rules.**

| Rule | What happens |
|---|---|
| Hammer | Never triggers clearing: removing a tile cannot raise H. Hammering the highest tile can lower the floor, so smaller values can spawn again. They clear again when the floor rises again (CL4). |
| Swap, Shuffle | Never trigger clearing. Values do not change. |
| Double | Triggers clearing when it raises the floor, which happens only when it doubles the highest tile past a step. The Double then gets gravity and spawns (CL2). |
| Undo | Never triggers clearing. It restores the snapshot board exactly, so tiles that the undone chain cleared come back (CL5). The restored board's own floor is the floor it had before. |
| Best Tile, run highest tile | Never affected. Cleared tiles are always far below H. |
| Score | Not affected. Cleared tiles add no points and cost nothing. |
| Starting board, loading a saved run | No clearing. Neither is a move that raises the floor. |

In real play the board therefore never holds a tile below the current window floor. After a Hammer lowers the floor, smaller values may spawn again, but they are inside the new window.

**How this compares with 2248.** In 2248, when the player reaches a new top tile, the smallest value on the board is removed, stops spawning, and the board refills. D-38 does the same. Differences, and why:

1. When it happens. 2248 does not document its exact milestones, so we cannot copy them. D-38 ties the clear to our spawn window (D-10), so a value clears at the very moment it stops spawning: each time H doubles from 2048 on. One rule covers both.
2. Points. Cleared tiles score nothing, so the score still counts only the chains the player made (D-18). We do not know for sure whether 2248 awards anything here.
3. Hammer. Our window follows the current board (D-11), so hammering the highest tile lets the smaller value back until the highest tile climbs again. Every rule stays a function of the board alone, so Undo and saving need no extra state.
4. Presentation. The game does not stop for an announcement. The player sees the clear as part of the move.

None of this conflicts with the brief.

Worked examples. Boards D and E are defined in section 19.0.

- **CL1. Clearing creates the only valid move.** Board E with (0,3) = 2, (4,6) = 1024 and (4,7) = 1024. Score 10,000. H = 1024, floor 2. The only valid move is the 1024 pair. The player merges (4,6), (4,7):
  1. Score 12,048. The result 2048 goes on (4,7), and (4,6) is emptied.
  2. H is now 2048, so the floor rises from 2 to 4. The 2 on (0,3) is cleared.
  3. Gravity: column 0 rows 0 to 2 fall one row, and column 4 rows 0 to 5 fall one row.
  4. Spawn (0,0), then (4,0), from 4, 8, 16, 32 (say 8 and 8).
  5. Column 0 now reads 8, 4, 8, 4, 4, 8, 4, 8, so (0,3) and (0,4) are both 4. That is the only valid move. Without the clear, the board would have none.
- **CL2. Clearing after a Double.** Board E with (0,3) = 2 and (2,0) = 1024. Score 5,000. The board has no valid move, so the no moves offer is open. The player uses Double on (2,0):
  1. Cost 2,048, so the score is 2,952. The tile becomes 2048.
  2. The floor rises from 2 to 4 and the 2 on (0,3) is cleared.
  3. Column 0 falls one row and (0,0) refills (say 8).
  4. (0,3) and (0,4) are both 4. The board has a valid move and the offer closes.
- **CL3. Two values at once.** Board D with (0,7), (1,7), (2,7) and (3,7) all 1024. Score 0. H = 1024, floor 2. The player merges the four 1024s (sum 4,096, bonus 410, points 4,506). Result 4096 on (3,7), score 4,506. The floor rises from 2 to 8, so all twelve 2s and all eight 4s of Board D clear. With the three emptied chain cells, 23 cells refill from 8, 16, 32, 64.
- **CL4. Hammer lowers the floor, then a chain raises it again.** Board E with (2,7) = 2048, (4,6) = 1024 and (4,7) = 1024. Score 10,000.
  1. The player hammers the 2048 (cost 2,048, score 7,952). H drops to 1024 and the floor to 2. Column 2 falls one row, and the new tile at (2,0) can be a 2 (say it is).
  2. The player merges the 1024 pair. H is 2048 again and the floor rises to 4, so the 2 on (2,0) clears. Score 10,000.
- **CL5. Undo after a clear.** Right after CL1, the player uses Undo. Cost 1,024 (B = 2048). The board returns to the CL1 setup, including the 2 on (0,3). Score 12,048 minus 2,048 minus 1,024 = 8,976.

### 9.5 Random numbers

Each run has one seedable random number generator, used for the starting board, spawns and Shuffle, in the order the moves happen. A new run takes a fresh random seed. Tests set the seed so results repeat. The generator's state is not saved; a resumed run takes a fresh random seed. This cannot be exploited, because every random result is saved the moment its move resolves (section 15).

## 10. Starting board

**D-14. The starting board is built like this:**

1. Fill all 40 cells in fill order (9.3) with draws from the starting window: 2, 4, 8, 16 with weights 40, 30, 20, 10.
2. If the board has a valid move (section 12.1), use it.
3. If not, redraw all 40 cells. At most 100 attempts in total.
4. If all 100 attempts fail, take the last attempt and set (1,7) to the value of (0,7). Those two cells touch, so the board now has a valid move.

A new run starts with score 0 and no Undo snapshot. Best Tile is updated from the starting board (step 7 of section 8 applies once to the new board).

Reasoning: a run must never start dead. A random board from this window almost never lacks a move, so step 4 exists only so the rule always finishes and can be tested.

Worked examples:

- ST1: the first attempt has two touching 4s. It is used as is.
- ST2: a test forces every attempt to come out as Board D (section 19), which has no valid move. After 100 attempts, (1,7) is set to the value of (0,7), which is 8. Cells (0,7) and (1,7) are now both 8 and form a valid move.

## 11. Score, Best Score and Best Tile

### 11.1 Score (D-18)

- A committed chain adds its points to the score. Points are the chain's sum plus its chain bonus (D-48, section 11.6). A chain of 2 or 3 tiles has no bonus, so its points are its sum. Corrected on 2026-12-05: before, a chain added only its sum.
- Boosters never add points. Hammer, Swap, Shuffle and Double only cost points.
- Undo takes away the points of the chain it undoes, bonus included (section 13.7).
- A new run starts at 0.

Worked example: score 0. Chain 2, 2, 2 adds 6 (score 6). Chain 4, 4, 8 adds 16 (score 22). Chain 8, 8 adds 16 (score 38). Chain 2, 2, 2, 2 (sum 8, 4 tiles, bonus 1) adds 9 (score 47).

### 11.2 Best Score (D-16)

After every resolved move, if the score is higher than Best Score, Best Score becomes the score. Best Score never goes down. It is saved with the settings, outside the run.

Reasoning: it needs no definition of when a run "ends" (game over, abandoned with New game, app uninstalled mid-run), and the player sees a new record the moment it happens. Spending still has a real cost: every point spent must be earned back before the run can set a higher record.

Bart confirmed the live rule at Hard Stop 1 (Q1). The table compares it with the alternative he considered, where Best Score updates only when a run ends, from the final score.

| # | Situation | Best Score with the live rule (D-16) | With the end of run alternative |
|---|---|---|---|
| B1 | Best Score 10,000. The run reaches 10,500. | 10,500 at once | Still 10,000 |
| B2 | Then the player spends 2,048 on Double. Score 8,452. | Stays 10,500 | Still 10,000 |
| B3 | The run ends at 9,000. | Stays 10,500 | Still 10,000 (9,000 is lower) |
| B4 | The run ends at 12,000. | 12,000 (already set live) | 12,000 |

### 11.3 Best Tile (D-17)

After every resolved move, and after the starting board is made, if H is higher than Best Tile, Best Tile becomes H. Best Tile never goes down. It counts every tile that was really on the board, however it got there: merge, Double, spawn or the starting board. It is saved with the settings, outside the run.

Reasoning: the rule matches what the player saw. A Double tile was paid for with score, and that tile can go on to merge into bigger ones. Excluding booster tiles would mean tracking where every tile came from.

| # | Situation | Best Tile after |
|---|---|---|
| T1 | Best Tile 4096. A merge makes 8192. | 8192 |
| T2 | The player uses Double on the 8192. | 16384 |
| T3 | The player hammers the 16384. H drops to 4096. | 16384 |
| T4 | A chain makes 32768, then the player uses Undo. | 32768 |

Before the first run ever, Best Score and Best Tile are both 0. After the first starting board appears, Best Tile is that board's highest tile (at most 16).

### 11.4 This run's highest tile (D-41)

- The run highest tile is the highest value that has been on the board at any time during this run, from any source: starting board, spawn, merge or Double.
- It is set from the starting board when a run begins. After that it is updated at the same moments as Best Tile (step 7 of section 8, after every resolved move): if H is higher, it becomes H.
- It never goes down. Hammer (even on the highest tile) and Undo do not lower it. Small tile clearing never touches it (D-39).
- It belongs to the run. It is saved with the run (section 15.1), restored on resume, and replaced when a new run starts. Best Tile is always at least as high.
- The end of run screen shows it (section 12.3). Showing it anywhere else is not required.

Reasoning: it uses the same rule as Best Tile, limited to one run, so the player sees how far this run got even after a Hammer or an Undo took the tile away.

| # | Situation | Run highest tile after | Best Tile after (was 8192) |
|---|---|---|---|
| RH1 | A new run starts. The starting board's highest tile is 16. | 16 | 8192 |
| RH2 | Merges make a 2048. | 2048 | 8192 |
| RH3 | Double turns the 2048 into 4096. | 4096 | 8192 |
| RH4 | The player hammers the 4096. H drops to 1024. | 4096 | 8192 |
| RH5 | Later a chain makes 16384, then the player uses Undo. | 16384 | 16384 |
| RH6 | The run ends. The end of run screen shows final score, Best Score, Best Tile 16K and run highest tile 16K. | 16384 | 16384 |
| RH7 | New game. The new starting board's highest tile is 8. | 8 | 16384 |

### 11.5 Stars (D-45)

Bart's request (2026-10-13): a star each time a low number is removed for the first time in a run. Hammer and Undo can never earn a star twice. The HUD shows the stars.

**D-45. The star count.**

- A value leaves the spawn window when the window floor rises above it (D-38). From the first 2K tile on, each doubling of the highest tile moves the floor up one step, so one more value leaves: 2 at 2K, 4 at 4K, 8 at 8K, and so on.
- Stars = how many times the window floor of the run highest tile has doubled above its starting value of 2. With the values in section 18: 0 while the run highest tile is 1024 or less, otherwise log2(run highest tile) minus 10.
- The count depends on the run highest tile alone (D-41). It is worked out whenever it is needed and never stored.
- **Version 2 (D-50):** this count is now called the D-45 stars. A run also earns chain stars from long chains (section 11.8). They are counted and saved. The stars the player sees and the stars that earn free boosters are the D-45 stars plus the chain stars. Every table in this section that says "Stars" or "Free boosters earned" assumes 0 chain stars and 0 chain free boosters, which is the case in every example here. "A star" in the rest of this section means a D-45 star, and the clear notice below shows D-45 stars only; chain stars have their own reward (D-49).

| Run highest tile | Its window floor | Stars | Free boosters earned (D-46) |
|---|---|---|---|
| 1024 or less | 2 | 0 | 0 |
| 2048 (2K) | 4 | 1 | 0 |
| 4096 (4K) | 8 | 2 | 0 |
| 8192 (8K) | 16 | 3 | 1 |
| 16384 (16K) | 32 | 4 | 1 |
| 32768 (32K) | 64 | 5 | 1 |
| 65536 (64K) | 128 | 6 | 2 |
| 131072 (128K) | 256 | 7 | 2 |
| 262144 (256K) | 512 | 8 | 2 |
| 524288 (512K) | 1024 | 9 | 3 |
| 1048576 (1M) | 2048 | 10 | 3 |
| 2^56 (64Q, Bart's run on 2026-10-21) | 2^47 | 46 | 15 |
| 2^62 (the old 64 bit edge) | 2^53 | 52 | 17 |
| 2^65535 (the ceiling, D-37) | 2^65526 | 65,525 | 21,841 |

**When a star is earned.**

- A move earns stars when it raises the run highest tile far enough that the count goes up. The stars earned by that move are the count after it minus the count before it. This is worked out at step 7 of section 8, with the other records.
- Only a committed chain or a Double can do this:
  - A spawn is never above the larger of 16 and H / 64, so it can never add a star.
  - Hammer only removes a tile. Swap and Shuffle keep every value.
  - Undo restores a board from earlier in the run, so it never holds a tile above the run highest tile (the save check in 15.1 holds this for loaded runs too).
- A move that earns a star always raises the window floor, because the new floor is above the floor of every earlier board in the run. So a star always comes with that move's D-38 clear: the moment a low number is removed, as Bart described.

**Every case.**

| Case | Stars | Why |
|---|---|---|
| Two values at once (CL3: four 1024s make 4096) | 2 in one move | The floor jumps from 2 to 8, so 2 and 4 both leave. |
| Hammer lowers the floor, then a chain raises it again (CL4) | No new star | Hammer never lowers the run highest tile, so the count stays. The chain only brings H back to a level the run already had. It still clears small tiles and shows the clear notice, without a star. |
| Undo after a chain that earned a star (CL5) | The star stays | Undo never lowers the run highest tile (D-29, D-41). Making the same chain again earns nothing. |
| A Double that raises the floor (CL2, DB2) | 1 | The doubled tile is the new run highest tile. A Double raises it one step at most. |
| The starting board | 0 | Its highest tile is 16 at most. |
| Loading a saved run | No new star | The count comes from the saved run highest tile. Loading is not a move, so nothing is earned and no notice shows. |
| A floor rise that removes no tile | 1 all the same | See below. |
| A new run highest tile of 1024 or less | 0 | The floor stays 2 until the first 2K. |

**A floor rise that removes no tile still earns its star.** Sometimes the board holds no tile of the value that leaves the window (example SC7). The star is earned all the same:

1. The value is gone from the game either way: it no longer spawns. That is what the star marks.
2. Missing a star because the board happened to hold none of that value would feel random, and the player could not see why.
3. The count stays a function of the run highest tile, so it needs no saved state of its own and cannot be gamed.

**The star moment: what the player sees.**

- A move that earns at least one star always shows the clear notice (AT-104), even when it removed no tile.
- The notice names every value that left the spawn window in that move: each value from the floor before the move up to half the new floor. For CL3 that is 2 and 4 ("No more 2s or 4s"). For SC7 it is 2, although no 2 was on the board. It also shows how many stars the move earned.
- Values in the notice use tile labels (D-31). The plural "s" follows a label that ends in a digit or a capital suffix ("No more 2s", "No more 8Qs"), but never a lowercase suffix ("No more 64aa", "No more 1as"), so "1as" never reads "1ass" (2026-10-21). The rest of the wording is DESIGN_SYSTEM.md's.
- A move that clears small tiles but earns no star (CL4, or a chain made again after an Undo) shows the notice with the same values rule and no star.
- A move that raised the floor but removed no tile and earned no star shows no notice. This can only happen after a Hammer or an Undo lowered the floor.
- The HUD shows this run's star count during play, in every skin. It shows the new count by the time input reopens after the move (D-35). Neither the notice nor the count ever holds input.
- No sound (the brief allows only the click), no pause and no extra screen.
- How the stars and the notice look is a design system choice.

**Reasoning: the count comes from the run highest tile.** The DM suggested this. I checked it and adopted it:

- The run highest tile never goes down. Hammer and Undo cannot lower it (D-41), so no level can be counted twice.
- It only rises through a chain or a Double, the same two moves that trigger clearing (D-38). A star and a clear always come together.
- It is already saved with the run and checked on load. Stars need no new saved field, cannot drift from the board, and a reopened run shows the same stars.
- Counting stars as events and saving the count would give the same numbers in every case above, but needs one more saved value and one more check.

**Worked examples.** Boards D and E are in section 19.0, and CL1 to CL5 in section 9.4.

| # | Situation | Run highest tile | Stars | Notice |
|---|---|---|---|---|
| SC1 | A new run starts. Its highest tile is 16 at most. | 16 at most | 0 | none |
| SC2 | CL1: the 1024 pair makes the first 2048 and clears the 2 on (0,3). | 1024, then 2048 | 0, then 1 | "No more 2s", one star |
| SC3 | CL3: four 1024s make 4096. | 1024, then 4096 | 0, then 2 | "No more 2s or 4s", two stars |
| SC4 | CL4 step 1: Hammer on the 2048. H drops to 1024. | 2048, stays 2048 | 1, stays 1 | none |
| SC5 | CL4 step 2: the 1024 pair makes 2048 again and clears the 2 on (2,0). | stays 2048 | stays 1 | "No more 2s", no star |
| SC6 | CL5: Undo right after CL1, then the same chain again. | stays 2048 | stays 1 | The Undo: none. The chain: "No more 2s", no star |
| SC7 | Board E with (4,6) = 1024 and (4,7) = 1024. Board E has no 2s. The pair makes 2048 and clears nothing. | 1024, then 2048 | 0, then 1 | "No more 2s", one star |
| SC8 | CL2: Double on the 1024 makes 2048 and clears the 2. | 1024, then 2048 | 0, then 1 | "No more 2s", one star |
| SC9 | A 512 pair makes the run's first 1024. | 512, then 1024 | 0 | none |
| SC10 | The app reopens a saved run whose run highest tile is 131072. | 131072 | 7 on load | none |

**Bart's phone run** reached a highest tile of 131072 (128K). Under D-45 that gives 7 stars:

| Run highest tile reached | 2K | 4K | 8K | 16K | 32K | 64K | 128K |
|---|---|---|---|---|---|---|---|
| Value that left the window | 2 | 4 | 8 | 16 | 32 | 64 | 128 |
| Stars | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| Free boosters earned (D-46) | 0 | 0 | 1 | 1 | 1 | 2 | 2 |

The next star would have come at 256K. The third free booster would have come at 512K (9 stars).

### 11.6 Chain bonus (D-48)

Bart's request (2026-12-05): connecting longer chains gives extra points, in steps at 4, 8, 12, 16, 20, 24, 28 tiles and so on, growing logarithmically. A chain of at least 4 tiles with more than 2 different numbers gets a further bonus, and more different numbers score higher.

**D-48. The chain bonus.** It applies to every committed chain in the standard game and in challenges (D-53).

Definitions, for the chain as it is when the finger lifts:

- L: the number of tiles in the chain.
- Step = L divided by 4, rounded down. A chain of 40 tiles is step 10, the highest the board allows. If the board ever grows, steps above 10 use the step 10 value.
- Variety v: the number of different tile values in the chain. A chain starts with two equal tiles and every later tile equals the last or doubles it, so the values form a run of consecutive powers of two. A chain with v different values has at least v + 1 tiles, so 3 or more different values always means at least 4 tiles. The brief's "at least 4 tiles" condition is therefore met whenever the variety share applies, and the rules model does not need a separate check.

Two tables, both in section 18:

| Step | Tiles | Length share (percent of the sum) |
|---|---|---|
| 0 | 2 to 3 | 0 |
| 1 | 4 to 7 | 10 |
| 2 | 8 to 11 | 16 |
| 3 | 12 to 15 | 20 |
| 4 | 16 to 19 | 23 |
| 5 | 20 to 23 | 26 |
| 6 | 24 to 27 | 28 |
| 7 | 28 to 31 | 30 |
| 8 | 32 to 35 | 32 |
| 9 | 36 to 39 | 33 |
| 10 | 40 | 35 |

| Different values v | Variety share (percent of the sum) |
|---|---|
| 1 or 2 | 0 |
| 3 | 5 |
| 4 | 8 |
| 5 | 10 |
| 6 | 12 |
| 7 | 13 |
| 8 | 14 |
| 9 or more | 15 |

The length share follows 10 times log2(1 + step), rounded. The variety share follows 5 times log2(v minus 1), rounded, and stops at 15 from 9 different values on. The most a chain can earn is 35 + 15 = 50 percent of its sum.

**The bonus.** Add the two shares (in percent). Take that share of the sum once, rounded to the nearest whole point, with exact halves rounding up:

bonus = (sum x share + 50) divided by 100, as a whole number division.

**Points** = sum + bonus. The player scores the points. The merge result still comes from the sum alone (D-02), so the bonus never makes a bigger tile. Everything is exact whole number arithmetic with no floats, like the rest of the score (D-37). The score ceiling test uses the points (section 5, 6.1, AT-176).

Reasoning:

1. A share of the sum, not a flat number. Tiles reach 2^56 and beyond, so a flat bonus would mean nothing late in a run, or too much early. A share keeps the bonus worth the same fraction of a chain at every size.
2. Logarithmic, as Bart asked. The first step (4 tiles) gives 10 percent. The next four steps add 6, 4, 3 and 3 points of share. Doubling the step count adds about 10 points of share, so long chains pay more but never run away.
3. Two shares added, then one rounding. The player sees one bonus number and it matches one rounding. Two separate bonuses would round twice and could add up to a different number than the combined share.
4. Round to nearest, not down. This is a change from the DM's first idea (round down). The smallest chain with a bonus, four 2s, has a sum of 8, and 10 percent of 8 is 0.8. Rounding down would give 0 and the player would reach a bonus step and score nothing for it. Rounding to nearest gives every chain of 4 or more tiles a bonus of at least 1: the smallest sum is 8 and the smallest share is 10 percent, so 0.8 rounds to 1.
5. Variety is its own share. Bart asked that different numbers score higher, and a chain that climbs through 4 values is harder to plan than one made of one value. 5 percent for the first extra value is about half of the first length step, so variety matters but a longer chain still pays more.
6. Pairs and triples have no bonus. A plain 2 or 3 tile chain scores exactly as in version 1. Version 1 players keep the feel of the basic move, and the bonus rewards going beyond it.

Worked examples. The chain is in drag order. Shares are percent. "Earns" is from D-50.

| # | Chain | Tiles | Step | v | Length share | Variety share | Share | Sum | Bonus | Points | Result | Earns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CB1 | 2, 2, 4 | 3 | 0 | 2 | 0 | 0 | 0 | 8 | 0 | 8 | 8 | none |
| CB2 | 4, 4, 4, 4 | 4 | 1 | 1 | 10 | 0 | 10 | 16 | 2 | 18 | 16 | none |
| CB3 | 8, 8, 16, 32 | 4 | 1 | 3 | 10 | 5 | 15 | 64 | 10 | 74 | 64 | none |
| CB4 | 16, 16, 16, 32, 32, 64, 64 | 7 | 1 | 3 | 10 | 5 | 15 | 240 | 36 | 276 | 128 | none |
| CB5 | eight 4s | 8 | 2 | 1 | 16 | 0 | 16 | 32 | 5 | 37 | 32 | 1 star |
| CB6 | 2, 2, 2, 2, 4, 4, 4, 4, 8, 8, 8, 8 | 12 | 3 | 3 | 20 | 5 | 25 | 56 | 14 | 70 | 32 | 1 star |
| CB7 | eight 4s, then eight 8s | 16 | 4 | 2 | 23 | 0 | 23 | 96 | 22 | 118 | 64 | 1 star, 1 free booster |
| CB8 | four 2^53, six 2^54, six 2^55, four 2^56 | 20 | 5 | 4 | 26 | 8 | 34 | 648,518,346,341,351,424 | 220,496,237,756,059,484 | 869,014,584,097,410,908 | 2^59 (512Q) | 1 star, 1 free booster |
| CB9 | 2, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024 | 11 | 2 | 10 | 16 | 15 | 31 | 2,048 | 635 | 2,683 | 2048 | none |
| CB10 | all 40 tiles of Board A2 (AT-25) | 40 | 10 | 1 | 35 | 0 | 35 | 80 | 28 | 108 | 64 | 1 star, 1 free booster |

Check of the working, so the numbers can be turned into tests straight away:

- CB2: 16 x 10 = 160, plus 50 is 210, divided by 100 is 2.
- CB3: 64 x 15 = 960, plus 50 is 1,010, divided by 100 is 10.
- CB4: 240 x 15 = 3,600, plus 50 is 3,650, divided by 100 is 36. The sum is 48 + 64 + 128 = 240, and the largest power of two not above it is 128.
- CB5: 32 x 16 = 512, plus 50 is 562, divided by 100 is 5.
- CB6: 56 x 25 = 1,400, plus 50 is 1,450, divided by 100 is 14. The sum is 8 + 16 + 32 = 56.
- CB7: 96 x 23 = 2,208, plus 50 is 2,258, divided by 100 is 22. The sum is 32 + 64 = 96.
- CB8: the sum is 4 x 2^53 + 6 x 2^54 + 6 x 2^55 + 4 x 2^56 = 72 x 2^53 (4 + 12 + 24 + 32 = 72), and 2^53 is 9,007,199,254,740,992, so the sum is 648,518,346,341,351,424. The share is 34, and 72 x 34 = 2,448, so the bonus is 2,448 x 2^53 divided by 100, rounded. 2,448 x 9,007,199,254,740,992 = 22,049,623,775,605,948,416. Plus 50 is 22,049,623,775,605,948,466, divided by 100 and cut is 220,496,237,756,059,484. The points are 648,518,346,341,351,424 + 220,496,237,756,059,484 = 869,014,584,097,410,908. The result is the largest power of two not above 72 x 2^53, which is 64 x 2^53 = 2^59. The score shows the bonus as 220,496,237B and the points as 869,014,584B (D-32).
- CB9: the sum is 2 + (2 + 4 + 8 + ... + 1024) = 2 + 2,046 = 2,048. 2,048 x 31 = 63,488, plus 50 is 63,538, divided by 100 is 635. The tile count is 11, so the step is 2.
- CB10: 80 x 35 = 2,800, plus 50 is 2,850, divided by 100 is 28.

Rounding at the halves, as formula checks (AT-172, no chain has these exact sums and shares): a sum of 10 with a share of 15 percent is 1.5 and rounds up to 2. A sum of 30 with 15 percent is 4.5 and rounds up to 5. A sum of 10 with 10 percent is exactly 1. A sum of 5 with 10 percent is 0.5 and rounds up to 1.

### 11.7 What the player sees of the bonus (D-49)

Bart's request: the game rewards good chains visibly, and the reward grows with the chain, so that when a player does well the system rewards him. A plain 2 or 3 tile chain stays as quiet as today. Sound is not part of this request: there are no new sounds, and the click rules of section 16 do not change.

**D-49. Before the lift.** While a chain is being dragged, the player is told these things, worked out again after every tile joins or leaves the chain (as the preview is, D-03). Where and how they look is a design system choice.

1. Bonus step. From 4 tiles on, the step word of the table below and the bonus points the chain would add right now, for example "Great +5". It disappears if a backtrack takes the chain below 4 tiles. A short cue marks the moment a new step is reached (at 4, 8, 12 tiles and so on). The cue is not a sound.
2. Variety. From 3 different values on, "Mix of N", where N is the number of different values. It changes when N changes and goes away when a backtrack brings N below 3.
3. Star and free booster. From 8 tiles on, a star mark that says this chain will earn a star. From 16 tiles on, a free booster mark too. Neither shows in a challenge (D-53). They go away if a backtrack takes the chain below 8 or 16.
4. The merge preview (D-03) stays exactly as it is. It shows the tile the sum makes. The bonus is shown beside it, never mixed into it.
5. A chain of 2 or 3 tiles shows nothing of the above.

**The reward levels.** The step sets the level. Rewards grow with the step: the size, brightness and length of the effect never get smaller as the step rises, and each change of word is a clear step up. The senior graphic designer chooses the look in every skin.

| Step | Tiles | Reward level | Word | Extra moments on top |
|---|---|---|---|---|
| 0 | 2 to 3 | none | none | none |
| 1 | 4 to 7 | 1 | Nice | Mix of N when v is 3 or more |
| 2 | 8 to 11 | 2 | Great | the star moment |
| 3 | 12 to 15 | 3 | Superb | the star moment |
| 4 | 16 to 19 | 4 | Amazing | the star moment and the free booster moment |
| 5 to 10 | 20 to 40 | 5 | Incredible | the star moment and the free booster moment |

Mix of N can show at any level from 1 on. Within level 5 the strength keeps growing with the step, so a 40 tile chain is the strongest reward in the game.

**After the lift.** When a chain of 4 or more tiles commits, the reward plays with the move's animation:

1. The word of its level and the bonus points, as "<Word> +<bonus>". The bonus is written in the score format (D-32), so a large bonus shows as in "Incredible +220,496,237B".
2. "Mix of N" when N is 3 or more.
3. "+1 star" when the chain earns a chain star (8 or more tiles, standard game only).
4. "Free booster" when it earns a chain free booster (16 or more tiles, standard game only).
5. The score counts up by the points, bonus included.

Rules for the reward:

- It is part of the move's animation (D-35). It never holds input longer than the move's own animation and it is never a separate screen.
- It plays no sound. The commit click (D-36) is the only sound.
- It changes nothing in the rules. It follows the move result (TH12), which reports the step, the variety, the bonus and what was earned.
- The clear notice of D-38 and D-45 stays as it is. It shows only for cleared values and D-45 stars. If one move has both a clear notice and a reward, the player sees both. Which shows first is a design system choice.
- A chain of 2 or 3 tiles shows no word, no bonus and no extra moment, as in version 1.
- In a challenge the words, the bonus points and Mix of N show. The star and free booster marks and moments do not, because those do not exist there.

Worked examples, on a board where each chain can be dragged:

| # | The player drags | The player sees while dragging | And after the lift |
|---|---|---|---|
| DR1 | 2, 2, 4 | the preview 8. Nothing else. | Nothing extra. Points 8. |
| DR2 | 2, 2, 4, 8 | At the 4th tile: the cue, "Nice +2" and "Mix of 3". The preview shows 16. | "Nice +2", "Mix of 3". Points 18. |
| DR3 | 2, 2, 4, 8, 16 | "Nice +6" and "Mix of 4" (sum 32, share 10 + 8 = 18 percent, 576 + 50 = 626, divided by 100 is 6). The preview shows 32. | "Nice +6", "Mix of 4". Points 38. |
| DR4 | DR3, then back onto the 8 | Back to the DR2 view: "Nice +2", "Mix of 3". Back onto the 4: no word and no Mix, just the preview 8. | n/a |
| DR5 | eight 4s (CB5) | At the 8th tile: the cue, "Great +5" and the star mark. | "Great +5", "+1 star". Points 37. |
| DR6 | eight 4s then eight 8s (CB7) | At the 16th tile: "Amazing +22", the star mark and the free booster mark. | "Amazing +22", "+1 star", "Free booster". Points 118. |
| DR7 | CB8, 20 tiles | At the 20th tile: "Incredible +220,496,237B", "Mix of 4" and both marks. | The same, with the strongest moment so far. Points 869,014,584B. |
| DR8 | CB5 in a challenge | "Great +5". No star mark. | "Great +5". No star. Points 37. |

### 11.8 Chain stars and the free booster use from chains (D-50)

Bart's request: a chain of 8 or more tiles earns a star, and a chain of 16 or more also earns a free use of a booster (his choice of "at 8 and 16"). The DM's first idea was kept, with one added rule that stops a farm (Undo, below).

**D-50. Earning.**

- A committed chain of 8 or more tiles earns 1 chain star. It is always one star, whatever the length: 8 tiles, 12 tiles and 40 tiles earn 1 each.
- A committed chain of 16 or more tiles also earns 1 chain free booster use. It also earns its chain star, so it is 1 star and 1 free booster.
- It is worked out at step 7 of section 8, with the other records, so the move check right after already counts it.
- Only a committed chain in the standard game earns them. Hammer, Swap, Shuffle and Double do not. The starting board and loading a saved run do not. Undo never earns anything. Challenges have no stars and no free boosters (D-53).

**D-50. The totals.**

- D-45 stars: the stars of section 11.5, worked out from the run highest tile, never saved.
- Chain stars C: counted over the run and saved with it.
- Stars S = D-45 stars + C. The HUD shows S. Hammer and Undo still can never earn a D-45 star twice.
- Chain free boosters F: counted over the run and saved with it.
- Free boosters earned E = S divided by 3 rounded down, plus F.
- Free boosters used U: as today (D-46), saved with the run.
- Free boosters held = E minus U. It is never below zero (every rule below keeps U at or below E).

So a chain star counts toward the "every 3 stars" free boosters like any other star, and a 16 tile chain adds one free booster on top of that. A 16 tile chain can therefore earn 2 free boosters in one move, when its star is the third of a group.

**D-50. The cap.** C is at most CHAIN_STARS_MAX (1,000,000, section 18). At the cap a chain earns no star and no free booster. This takes about a year of nonstop long chains, so it exists only to bound a tampered save.

**D-50. Undo.** Undo must never farm stars or free boosters, so it takes back what the chain it undoes earned.

1. The Undo snapshot also holds what its chain earned: whether it earned a chain star (0 or 1), and whether it earned a chain free booster (0 or 1).
2. Is Undo free? Let r be how far E falls when the undone chain's earnings are taken back in step 4: E before the Undo minus E after step 4. Undo uses a held free booster only when at least 1 would still be held after r are taken away (held minus r is 1 or more). Otherwise Undo is charged its cost as normal. This stops "make a 16 tile chain, use its free booster on an Undo, make the chain again" from re-rolling the new tiles for nothing. D-28 still applies: the score minus the chain's points must cover the cost.
3. The board and score are restored as in 13.7.
4. C goes down by the chain star the undone chain earned and F by its chain free booster. The D-45 stars do not change, because the run highest tile never goes down (D-41).
5. U becomes the smaller of U (after Undo's own use, if it used one) and the new E. So the held count can only go down, never up, and never below zero. A free booster that was already spent stays spent: it is not given back, and when the undone chain gave it, the loss shows up as a smaller held count, not a negative one.
6. Making the same chain again earns the star and the free booster again. Undo and redo therefore leave the stars and the free boosters exactly as they were before the undone chain, minus nothing but Undo's own cost. They can never be farmed.

Worked examples. D is the D-45 stars, C and F the chain counts, U the used count. S = D + C, E = (S divided by 3, rounded down) + F, held = E minus U.

| # | Situation | Result |
|---|---|---|
| CS1 | D 0, C 0, F 0, U 0. A chain of 7 tiles. | Nothing earned. S 0. |
| CS2 | Same start. A chain of 8 tiles. | C 1, S 1, E 0, held 0. The move result reports 1 chain star. |
| CS3 | Same start. A chain of 12 tiles. | C 1, not 2. |
| CS4 | Same start. A chain of 16 tiles (CB7). | C 1, F 1, S 1, E 0 + 1 = 1, held 1. Every booster reads Free. |
| CS5 | Same start. A chain of 15, then a chain of 40 tiles. | The 15 tile chain: C 1. The 40 tile chain: C 2, F 1 (not 2). S 2, E 1, held 1. |
| CS6 | D 2 (run highest tile 4096), C 0, F 0, U 0. A chain of 8 tiles. | C 1, S 3, E 1, held 1. The chain star is the third star, so it earns a free booster. |
| CS7 | D 2, C 0, F 0, U 0. A chain of 16 tiles. | C 1, F 1, S 3, E 1 + 1 = 2, held 2. |
| CS8 | CS6, then Undo. The chain earned 1 star and no free booster. | E would fall from 1 to 0, so r is 1 and held minus r is 0: Undo is not free and is charged. After: C 0, S 2, E 0, U 0, held 0. Making the chain again: C 1, held 1. Repeating undo and redo 20 times ends with C 1, held 1 each time. |
| CS9 | CS7, then Hammer (free, so U 1, held 1), then Undo. | The Hammer is undone with the board. r is 2 (E falls from 2 to 0). Held 1 minus 2 is below 1, so Undo is charged. After: C 0, F 0, S 2, E 0. U becomes the smaller of 1 and 0, which is 0. Held 0. Nothing is given back, and held never went above 1 or below 0. |
| CS10 | D 3 (E 1 from the stars), C 0, F 0, U 0, so 1 held from before. A chain of 8 tiles. | C 1, S 4, E 1 (4 divided by 3 is 1). The chain earned no free booster, so r would be 0. Held 1. Undo is then free: held minus r is 1. After: U 1, C 0, S 3, E 1, held 0. |
| CS11 | D 2, C 3 (S 5, E 1), F 0, U 1 (so held 0). A chain of 8 tiles. | C 4, S 6, E 2, held 1. Undo: E falls from 2 to 1, r is 1, held minus r is 0, so Undo is charged. After: C 3, S 5, E 1, U 1, held 0. |
| CS12 | The last chain had 3 tiles. | It earned nothing, so Undo takes back nothing (r is 0) and works as before D-50. |
| CS13 | CS7 (held 2), then a free Double (U 1, held 1), then Undo, then the same 16 tile chain again, repeated. | Undo is charged (r is 2). After it: C 0, F 0, E 0, U 0 (the cap, step 5), held 0. The chain again: C 1, F 1, E 2, U 0, held 2. So each cycle gives one more free booster for one paid Undo. Accepted as a known edge (SEC-09). |

**Why CS13 is accepted (2026-12-06).** Step 5 caps U down, so the free booster used before the Undo is forgiven, and a long chain can be undone and redone for a new free booster. Each cycle costs a paid Undo and a chain of 16 tiles or more. The Undo restores the board from before the chain, so a free Hammer, Swap or Shuffle leaves nothing behind. Only a free Double can leave a higher run highest tile (D-41) and its D-45 stars, once, because the restored board cannot be doubled further. A paid Double allows the same in version 1, so the gain is no new power, and closing it would need a second counter in the saved run, which the run format must not change for. The saved run stays valid: U is always from 0 to E.

**What the player sees.** The HUD shows S and the free boosters held, as before (D-46). A chain star and free booster moment are part of the reward (D-49). The HUD star count drops when Undo takes a chain star back. No notice is shown for that.

### 11.9 High score list (D-51)

Bart's request: the player has a high score list. The DM read it as the best runs of the standard game on this phone, fully offline. The no network rule stands: nothing is sent anywhere.

**D-51. What the list holds.** The 10 best runs of the standard game that ended on this phone (HIGH_SCORE_ROWS, section 18). Each row holds:

- the score: the run's peak score (below), as an exact number;
- the run's highest tile (D-41), as an exponent;
- the date the run ended, as the phone's local date, stored as year, month and day.

The list screen shows the rank (1 to 10), the score in the score format (D-32), the highest tile as a tile label (D-31) and the date as day, short month name and year, for example "5 Dec 2026" (the same on every phone, because the game cannot read the phone's own date format). The stored date stays year, month and day. A row with no tile and no date (the seeded row below) shows a dash in both places.

**The peak score.** Best Score updates live (D-16), so a run's entry must be the highest score the run reached, not what was left after boosters. Every run therefore keeps a peak score:

- It starts at 0 when the run starts.
- At step 7 of section 8 and after every booster, it becomes the larger of itself and the score. (After a booster the score only goes down, so this changes nothing there; the rule is the same for every move and keeps one definition.)
- It is saved with the run (section 15.1) and restored on resume.
- It is the same moment D-16 uses for Best Score, so Best Score is never lower than any peak score.

**When a run enters the list.**

- When the run ends: the player chose End run in the no moves offer, or nothing was usable (12.3).
- When the run is given up with New game in Pause, after the player confirms (D-34, 15.2). The discarded run counts like any other.
- Not when the player taps Home in Pause (D-56). That run is still in progress.
- Not when a damaged save is discarded at launch (15.1). That run is lost with its file.
- Not for a challenge, ever (D-53).

The run enters if its peak score is at least 1 and either the list holds fewer than 10 rows, or the peak score is higher than the score of the 10th row. An equal score does not push out the 10th row. When the 11th row would appear, the lowest row drops off the list for good.

**The date is always real (SEC-07, 2026-12-06).** Every row that enters the list gets a real date, one the list accepts (a real calendar date, year 2000 to 9999, DATE_MIN_YEAR and DATE_MAX_YEAR). The date is read from the phone when the run ends. If it is not a real date the list accepts, the row gets the nearest real one: "9999-12-31" when the year is above 9999, and "2000-01-01" in every other case (a year before 2000, a negative year, a date that does not exist, or a clock that cannot be read). So a wrong phone clock never costs the player the row, and never makes the profile fail its checks (D-57). Examples: "2026-12-05" stays; "1970-01-01" becomes "2000-01-01"; "10000-01-01" becomes "9999-12-31"; "garbage", "" and "2026-13-45" become "2000-01-01". A row that has a tile always has a date. Only the seeded row has neither.

**Order and ties.** Rows are sorted by score, highest first. When two rows have the same score, the one that reached it first stays higher. The new run goes below any row with an equal score.

**Order of writing.** The saved run is deleted first, then the list is written. A kill in between loses that one entry and never makes a duplicate (a run that is still saved could otherwise end a second time).

**The seeded row (version 1 players).** A version 1 profile has only Best Score and Best Tile, which may come from different runs, so no tile or date can be known. When a profile has no list and Best Score is above 0, the list starts with one seeded row: the score is the Best Score, the tile and date are empty and shown as dashes. A profile with Best Score 0 starts with an empty list. Best Tile is not used for the row.

A run whose peak score equals the seeded row's score exactly replaces that row. It is almost certainly the run that set the record, and its own row has the tile and the date. A run with a higher peak enters above it as usual. A run with a lower peak enters below it or not at all, by the rule above.

**How the list and Best Score agree.**

- Best Score is at least the top row's score, always. Both come from the same peaks.
- While a standard run is in progress or saved, the list screen shows it as one extra row marked "Now playing", at the place its peak score would rank, with its peak score and its run highest tile and no date. It is not stored. The screen shows the 10 best of the stored rows and this live row together. A live row that would rank below the 10th place is not shown. The live row is also left out while the run's peak score is 0, just as a run with no points never enters the list.
- With the live row, the top row of the screen equals Best Score whenever a run set it.
- The one case where they can differ is a run lost with a damaged save (15.1): its peak is in Best Score but never reached the list.

**The end of run screen** (12.3) shows the run's place when it entered the list: "High score #n", with n from 1 to 10. It shows nothing about the list when the run did not enter. It does not replace the New best badge: a run that sets a new Best Score shows both, as #1.

**Where it is reached.** From the splash only (D-56). It is read only. It changes nothing.

**Challenges never touch the list or the records.**

Worked examples. A list of 10 rows: 90,000, 80,000, 70,000, 60,000, 50,000, 40,000, 30,000, 20,000, 10,000, 5,000.

| # | Situation | Result |
|---|---|---|
| HS1 | First run ever ends with a peak score of 5,000 (empty list, Best Score was 0). | The list holds one row, 5,000. The end of run screen says "High score #1". |
| HS2 | A run ends with a peak of 5,000. | Equal to the 10th row, so it does not enter. No place on the end of run screen. |
| HS3 | A run ends with a peak of 5,001. | It enters at 10th place. The old 5,000 row drops off. "High score #10". |
| HS4 | A run ends with a peak of 25,000. | It enters at 8th place, between 30,000 and 20,000. The 20,000, 10,000 rows move down one place and the old 5,000 row drops off. "High score #8". |
| HS5 | A run reached 12,000, spent on boosters down to 3,000, and the player chose New game and confirmed. | Its entry is 12,000, with the highest tile the run ever reached (D-41). |
| HS6 | The list holds a 20,000 row from an earlier run. A new run ends with a peak of 20,000, the list has room. | The new row goes below the old one. |
| HS7 | Bart's version 1 profile: Best Score 9,221,253,119,629,040,934, Best Tile 2^56, saved run with the same score. First start of version 2. | The list has one seeded row: 9,221,253,119B, dashes for tile and date. The list screen also shows the saved run as "Now playing" with the same peak score, which has the same score and, as ties go to the older row, ranks just below the seeded row. |
| HS8 | HS7, then that run ends with a peak score of exactly 9,221,253,119,629,040,934. | It replaces the seeded row: the row now shows the run's highest tile and the end date. One row, not two. |
| HS9 | HS7, but the run reaches a peak of 10^19 before it ends. | A new row 10^19 above the seeded row. Two rows. |
| HS10 | The player is mid run with a peak of 25,000 and opens High scores from the splash (via Home, D-56). | The list shows 10 rows: the 25,000 "Now playing" at 8th place, and the stored rows below it with the old 10th row, 5,000, pushed off the screen. Nothing was stored. |
| HS11 | A new run is abandoned with New game right away, peak score 0. | Not entered. |
| HS12 | Best Score is 50,000 and the top row is 50,000. The run in progress reaches 60,000. | Best Score 60,000. The list screen shows 60,000 "Now playing" on top. They agree. |

## 12. Game over

### 12.1 What counts as a valid move (D-15)

A board has a valid move if and only if two touching tiles (eight directions) have the same value, and that pair fits (D-37). A pair of two 2^k tiles fits when both hold:

- k is below 65535, so its merge, 2^(k+1), is at most 2^65535;
- the score plus the pair's sum, 2^(k+1), stays below 2^65600.

Reason: every valid chain starts with two touching equal tiles, and any two such tiles that fit are already a valid chain. A longer chain from the same pair has a larger sum and a result at least as large, so if the pair does not fit, no chain from it does. So the move check never needs to search for longer chains. Checking each cell against its right, lower left, lower and lower right neighbors covers every touching pair once. The fit test is the one the rules model applies before committing and while joining (6.1). Without it, a board could hold pairs that count as moves but can never be committed, so the offer never opens and the run can never end. That happened twice: security finding SEC-01 (two touching 2^62 tiles, 2026-10-13) and Bart's real run on 2026-10-21 (pairs whose points no longer fit the score).

| # | Board | Valid move? |
|---|---|---|
| V1 | Board D (section 19) | No |
| V2 | Board D with (2,0) changed to 4 | Yes: (1,0) and (2,0) are both 4, side by side |
| V3 | Board D with (1,1) changed to 2 | Yes: (0,0) and (1,1) are both 2, diagonal |
| V4 | Board D with (0,0) changed to 8 | Yes: (0,0) and (0,1) are both 8, one above the other |
| V5 | Board D with (0,0) and (2,0) changed to 4096 | No: the two 4096 tiles are two cells apart |
| V6 | Board D with (0,7) and (1,7) changed to 2^62 | Yes: they merge into 2^63, an ordinary tile since 2026-10-21 (before, this was the SEC-01 board and not a move) |
| V7 | Board D with (0,7) and (1,7) changed to 2^65535 | No: they touch, but their merge, 2^65536, passes the ceiling |
| V8 | Board D with (0,7) and (1,7) changed to 2^65534 | Yes: their merge is 2^65535, exactly the ceiling |
| V9 | Board D with (0,7) and (1,7) changed to 1024, score 2^65600 minus 2,048 | No: the pair's 2,048 points would take the score to 2^65600 |
| V10 | As V9, score 2^65600 minus 2,049 | Yes: the score after would be 2^65600 minus 1 |
| V11 | Bart's run on 2026-10-21: mostly 2^56 tiles, smallest touching pair two 2^50, score 9,221,253,119,629,040,934 | Yes: the pair pays 2^51, and the score after, about 9.22 x 10^18, is far below 2^65600. Under the old 64 bit rule every chain on this board was refused |

### 12.2 The no moves offer (D-19)

When the move check after a move, or after loading a saved run, finds no valid move:

1. Chain input stops. The board stays visible so the player can judge which booster would help.
2. The game works out which boosters are usable now. A booster is usable when it is affordable and could act on this board (section 13.1). Undo also needs a snapshot (section 13.7). A held free booster makes every booster affordable (D-46). Hammer can always act, so while a free booster is held the run never ends at once.
3. If none is usable, the run ends at once (12.3). The player sees that it ended because no moves were left.
4. Otherwise the player sees: that no moves are left; every booster with its cost, usable ones enabled and the rest visibly disabled; the suggested rescue marked (D-42, below); and an End run choice.
5. Choosing Shuffle or Undo applies it at once. Choosing Hammer, Swap or Double enters targeting on the board. Cancelling targeting (tapping the booster again) returns to the offer with nothing charged.
6. After any booster resolves, the move check runs again. If a valid move exists, play goes on normally. If not, the offer opens again with costs and usability worked out afresh.
7. End run ends the run.

The offer has no time limit. The run never ends without the player choosing End run, unless nothing is usable.

The offer cannot repeat forever. End run is always there. Every booster it allows does something to the board (13.1), and every use either lowers the score by at least 64 or spends a free booster. Only chains raise the score, and a booster earns at most one star (a Double on the highest tile), a third of a free booster. So a run of boosters with no chain in between always runs out.

Which boosters can rescue:

| Booster | Can it make a valid move? |
|---|---|
| Shuffle | Always, while two tiles share a value whose pair fits (D-15, section 13.5). This is why it is the suggested rescue: it needs no planning at a tense moment. |
| Swap | Yes, whenever two tiles share a value whose pair fits (D-15): swap one of them next to the other. Needs the player to spot it. |
| Undo | Yes: the board before the last chain had a valid move, the chain itself. The score after Undo is never higher than before that chain, so the chain still fits (D-37). |
| Double | If some tile touches a tile of double its value and that pair fits (doubling a 2^65534 next to a 2^65535 makes no move). Or if doubling the highest tile raises the window floor, and the clear and refill make a pair (D-38, example CL2). |
| Hammer | Sometimes, through the fall and the new tile. Not guaranteed. |

All usable boosters are offered, because the brief says any booster the player can still afford. The game does not judge whether a choice will help. It only leaves out a booster that could do nothing at all (13.1), which only happens on a hand edited board or at the tile ceiling (D-37).

**D-42. The suggested rescue.** The offer marks at most one booster as the suggested rescue:

1. Shuffle, if it is usable.
2. Otherwise Undo, if it is usable.
3. Otherwise none. Any other usable booster is still offered, just not marked.

Reasoning: these are the two rescues that always produce a valid move without the player having to plan anything. Shuffle comes first because it keeps the last chain's points. With the costs in section 13.2, Shuffle is unusable only when the score is below B and no free booster is held (D-46). Hammer and Swap (B) and Double (2B) are then unusable too, so Undo (B / 2) is the only booster that can still be offered, and case 3 means the run ends at once. Case 3 only matters if the costs are retuned, or at the ceiling on a board where all 40 tiles are equal and no pair fits (all 2^65535, or a score so close to 2^65600 that no pair fits): there Shuffle cannot act (13.1), Hammer may still be usable, and nothing is marked (AT-144).

| # | Usable boosters | Marked |
|---|---|---|
| SR1 | All five (GO1) | Shuffle |
| SR2 | Undo only (GO2) | Undo |
| SR3 | Hammer, Swap, Shuffle (GO4, no Undo snapshot) | Shuffle |
| SR4 | None (GO3) | No offer, the run ends |

### 12.3 When the run ends

- The saved run is deleted. Best Score and Best Tile are already up to date and stay saved.
- The end of run screen shows the final score, Best Score, Best Tile, this run's highest tile (D-41), New game and a button that goes to the splash (D-47). It replaces the old Main menu button; the suggested label is "Home" (the wording is DESIGN_SYSTEM.md's). New game starts a new run at once, with no confirmation, because no run is in progress any more.
- It also shows the New best badge when this run set a new Best Score: the Best Score now is higher than the Best Score when this run began. The run saves that starting value (section 15.1), so closing and reopening the app mid run does not lose the badge. A run whose score only equalled the old record gets no badge.
- Version 2: the run is entered in the high score list if it qualifies (section 11.9, D-51), after its saved file is deleted. The end of run screen then shows "High score #n" with the run's place. It shows nothing about the list when the run did not enter. This also applies when the run is given up with New game (15.2), which has no end of run screen.
- Nothing more can be done with that run.

### 12.4 Worked examples

All examples have H = 1024, so B = 1024. Costs: Hammer 1,024, Swap 1,024, Shuffle 1,024, Double 2,048, Undo 512. No free booster is held in any of them. With one held, GO3 and GO6 would open the offer instead (example FB8).

| # | Situation | What the player sees and does | Result |
|---|---|---|---|
| GO1 | Score 5,000. Last chain gave 40 points. No moves. | All five usable. Shuffle marked as the suggested rescue. Taps Shuffle. | Score 3,976. Board has a valid move. Play goes on. |
| GO2 | Score 600. Last chain gave 40 points. No moves. | Hammer, Swap, Shuffle and Double disabled. Undo usable (600 minus 40 is 560, at least 512) and marked as the suggested rescue (D-42). Taps Undo. | Board from before the last chain. Score 600 minus 40 minus 512 = 48. Play goes on. |
| GO3 | Score 300. Last chain gave 40 points. No moves. | Nothing usable (300 minus 40 is 260, below 512). | Run ends at once. Final score 300. |
| GO4 | Score 1,500. No Undo snapshot (Undo was just used). No moves. | Hammer, Swap, Shuffle usable. Double and Undo disabled. Picks Hammer, then taps Hammer again. | Back at the offer. Score still 1,500. |
| GO5 | Same as GO4, after the cancel. | Picks Swap, then taps a 32 and a 4 that touches another 32. | The two 32s now touch. Score 476. Play goes on. |
| GO6 | Same as GO4, but the player hammers a 4 and the board still has no move. | Offer opens again. Every cost is at least 512, score is 476. | Nothing usable, so the run ends at once. Final score 476. |
| GO7 | The app is closed while the offer is open. | On reopening, the splash shows (D-47). The player taps PLAY, the run loads and the move check finds no move. | The offer opens again, unchanged. |

## 13. Boosters

### 13.1 General rules (D-21, D-22, D-43)

- Each booster always shows its current cost, or Free while a free booster is held (D-46).
- A booster is usable when it is affordable: the score is at least its cost, or a free booster is held (D-46). Undo has its own check (13.7). A booster that is not usable is visibly disabled, and tapping it does nothing.
- A booster must also be able to act on the current board. Swap and Shuffle need two tiles of different value: otherwise Swap has no legal pair (D-24) and every arrangement is the same board. Double needs a tile below 2^65535 (13.6). Hammer can always act. Every board real play reaches below the ceiling passes this; only a hand edited board or one at the ceiling, such as all 40 tiles at 2^65535, can fail it (D-37). Reason: a booster the player can tap always does something, and a free booster is never spent on nothing.
- The cost is read from the board at the moment of use (D-21). It is charged in the same step as the effect, never before. A free booster charges 0 instead (D-46).
- Boosters can be used any time during play when no chain is being dragged and no move is still finishing on screen (D-35), and during the no moves offer.
- Shuffle and Undo have no target. Tapping them applies them at once.
- Hammer and Double need one tile. Swap needs two tiles. Tapping one of them enters targeting mode:
  - Nothing is charged. The player sees which booster is active.
  - While targeting, dragging does not build a chain. A tap on a tile (finger down and up on the same tile) picks it as a target. A drag that ends on a different tile picks nothing.
  - D-43: the effect applies on the tap itself, when the finger lifts. Hammer and Double act on their one tap. Swap acts on the tap of its second tile. There is no select then confirm step.
  - Swap's first tile is the only selection state in targeting. It stays selected until the second tile is tapped, the selected tile is tapped again, or targeting is cancelled (13.4).
  - While a finger is down on a tile in targeting mode, the tile may be highlighted as press feedback. It means only "this is the tile under your finger". Lifting on that tile applies the booster. Lifting anywhere else does nothing.
  - Tapping the same booster again cancels targeting. Nothing is charged.
  - Tapping a different usable booster cancels the first (nothing charged) and activates the second.
  - Taps outside the board and outside the booster buttons do nothing.
  - The Android back button cancels targeting first, before any other back action.
  - Pausing, or the app losing focus or closing, cancels targeting. Targeting is never saved.
- No move can happen while targeting, so the score and costs cannot change and the charge always succeeds.

### 13.2 Costs (D-20)

**Cost basis B is the larger of H (the highest tile on the board) and 128.**

| Booster | Cost | Late game cost in average moves of income (section 17) |
|---|---|---|
| Hammer | B | about 10 |
| Swap | B | about 10 |
| Shuffle | B | about 10 |
| Double | 2 x B | about 20 |
| Undo | B / 2 | about 5 |

Reasoning:

- Flat costs fail. Any flat price is either out of reach early or meaningless late, when scores run into the millions.
- Scaled to H, not to the score. The score grows in step with H (about 18 times H in the late game, section 17), so prices tied to H keep the same weight all run. A price that is a share of the score would always be affordable and would charge a careful player more. H rises only through play, and spending points does not lower it (only hammering the highest tile does), so spending lowers the score while prices stay put. Heavy spending runs out quickly.
- Costs are always powers of two, so they use the same label format as tiles (for example 64K) and stay short on the booster bar.
- Undo is cheapest. It fixes a slip of the finger, and the undone chain's points are lost too, so its real price is higher than shown.
- Hammer, Swap and Shuffle cost the same. Each fixes one problem. Shuffle is the guaranteed rescue, Swap is precise but needs a plan, Hammer clears one tile.
- Double costs most. It is the only booster that adds value to the board, and doubling the right tile can skip many moves of building.
- The 128 floor makes boosters a real choice from the first minute instead of free.

Examples from an early, a mid and a late game. Typical scores come from the model in section 17.

| Stage | H | Typical score | B | Hammer, Swap, Shuffle | Double | Undo | Hammer as share of score |
|---|---|---|---|---|---|---|---|
| First minutes | 32 | about 200 | 128 | 128 | 256 | 64 | 64 percent |
| Early | 256 | about 3,500 | 256 | 256 | 512 | 128 | 7.3 percent |
| Mid | 4096 (4K) | about 75,000 | 4096 | 4,096 (4K) | 8,192 (8K) | 2,048 (2K) | 5.5 percent |
| Late | 131072 (128K) | about 2,400,000 | 131072 | 131,072 (128K) | 262,144 (256K) | 65,536 (64K) | 5.5 percent |
| Very late (Bart's run, 2026-10-21) | 2^56 (64Q) | model about 1.3 x 10^18; Bart's real score 9,221,253,119,629,040,934 | 2^56 | 2^56 (64Q) | 2^57 (128Q) | 2^55 (32Q) | 5.5 percent by the model; 0.8 percent of Bart's real score |

Costs have no upper limit (D-37). The largest cost the game can ever show is Double when H is 2^65535: 2^65536, label 64kiv (14.1). It is far below the score ceiling, so a cost is affordable exactly when the score covers it.

In the first minutes boosters are a big decision (the score barely covers one). From the early game on, a Hammer costs about 5 to 7 percent of a typical score and a Double about 11 to 15 percent, so a player can afford a handful of rescues but not a habit.

Price changes during a run:

- Mid game, score 75,000. The player buys a Shuffle: score 70,904. Prices stay at 4,096 because H did not change.
- H is 1024 and the player merges two 1024s into 2048. Right after, Hammer goes from 1,024 to 2,048 and Double from 2,048 to 4,096.
- H is 4096 with only one such tile, next highest 1024. The player hammers the 4096 for 4,096. Right after, Hammer costs 1,024.

### 13.3 Hammer (D-23)

Target: any one tile, including the highest.

Effect, in order:

1. Charge B.
2. Empty the target cell.
3. Gravity in that column: the tiles above fall one cell.
4. Spawn one tile at the top of that column, from the window worked out after step 3 (9.2).
5. Records, save and move check, as steps 7 to 9 of section 8.

The Undo snapshot is not changed (13.7). Hammer never triggers small tile clearing, because removing a tile cannot raise H (D-39).

Worked examples:

- HM1: score 3,000, H = 1024. Column 3 holds 2, 8, 4, 16, 64, 8, 32, 2 (rows 0 to 7). Hammer on (3,4), the 64. Score 1,976. Column 3 becomes new, 2, 8, 4, 16, 8, 32, 2.
- HM2: score 10,000, one 4096, next highest 1024. Hammer on the 4096 costs 4,096 (read before the effect). Score 5,904. H is now 1024, so the new tile comes from 2, 4, 8, 16 and all prices drop to the 1024 level. Best Tile stays 4096.

### 13.4 Swap (D-24)

Target: two tiles anywhere on the board. They do not need to touch.

- The first tap on a tile selects it. The player sees it is selected.
- Tapping the selected tile again deselects it. Targeting stays on.
- Tapping a tile with the same value as the selected tile is ignored. Swapping equal values would change nothing but still cost points.
- Tapping any other tile completes the swap:
  1. Charge B.
  2. The two tiles change places. No gravity, no spawn.
  3. Records, save and move check, as steps 7 to 9 of section 8.

Worked examples:

- SW1: score 10,000, H = 2048. Select (0,0) = 32, tap (4,7) = 8. Now (0,0) = 8 and (4,7) = 32. Score 7,952.
- SW2: select a 32, then tap another 32. Nothing happens. The first 32 stays selected and nothing is charged.
- SW3: select a 32, tap it again. It is deselected, Swap stays active, nothing is charged. Tap Swap: targeting ends.

### 13.5 Shuffle (D-25)

Effect, in order:

1. Charge B.
2. Rearrange all 40 tiles at random, every arrangement equally likely. Values do not change, only their places.
3. If the new board has no valid move, rearrange again. At most 100 arrangements in total.
4. If all 100 have no valid move, take the last one and apply the fallback below.
5. Records, save and move check, as steps 7 to 9 of section 8.

Fallback: read the cells in reading order (row 0 left to right, then row 1, and so on). Find the first cell P whose value appears again later in reading order and whose pair fits (D-15: below 2^65535, and its points keep the score after the Shuffle's charge below 2^65600), and let Q be the first later cell with that value. Swap the tile in Q with the tile in the cell to the right of P, or, if P is in column 4, the cell below P. P and its twin now touch. (That neighbor cell is never Q itself, because then the board would already have had a valid move. When P is in column 4, a cell below it always exists: P has a later twin, so P cannot be the last cell, (4,7).)

Reasoning: a paid rescue must not fail by bad luck. With only one equal pair on the board (the worst real case), a random arrangement puts it touching about 16 percent of the time (123 touching cell pairs out of 780), so 100 straight failures happen about 3 times in 100 million. The fallback makes the guarantee exact and testable.

If no two tiles of equal value fit as a pair, no arrangement can help. Shuffle still runs and is charged, then the move check follows. Real play almost never gets there. Every tile on a board real play reaches lies between the window floor and H (D-38 clears everything below the floor, and spawns never go below it), which is at most 10 different values, so 40 tiles always hold an equal pair. That pair fails to fit only at the ceiling: equal values only at 2^65535, or a score so close to 2^65600 that even the smallest pair's points would reach it. 40 different values needs a hand edited board. Shuffle is not blocked for any of this, as long as it can change the board: on a board where every tile is equal it is not usable (13.1).

Worked examples:

- SH1: score 20,000, H = 4096. Shuffle costs 4,096. Score 15,904. Same 40 values, new places, at least one valid move.
- SH2: a test forces every arrangement to come out as Board D. Fallback: P = (0,0) (value 2), Q = (2,0) (the next 2 in reading order). Swap Q with the cell right of P, (1,0), which holds 4. Now (1,0) = 2 and (2,0) = 4. Cells (0,0) and (1,0) are both 2 and touch.

### 13.6 Double (D-26)

Target: any one tile, including the highest, whose doubled value is at most the ceiling (below 2^65535, D-37). Tiles of 2^62 and up are ordinary targets since 2026-10-21. A 2^65535 tile is not a target: tapping it does nothing, nothing is charged, no free booster is used and Double stays active, as with Swap's equal value tap (D-24). A forced call to the rules model is refused. When no tile on the board is a target, Double is not usable (13.1).

Effect, in order:

1. Charge 2 x B.
2. The tile's value doubles in place. No points.
3. Small tile clearing (D-38): if the Double raised the window floor, empty every cell whose value is below the new floor. This can only happen when the doubled tile becomes the new H.
4. Only if step 3 emptied cells: gravity and spawn, as steps 5 and 6 of section 8. Otherwise nothing moves and nothing spawns.
5. Records (Best Tile and the run highest tile can rise), save and move check, as steps 7 to 9 of section 8.

Worked examples:

- DB1: score 30,000, H = 4096. Double a 16 that touches a 32. Cost 8,192. Score 21,808. The two 32s now touch.
- DB2: score 30,000, H = 4096. Double the 4096. Cost 8,192 (read before the effect). Score 21,808. H is now 8192, so every price doubles right after. Best Tile becomes 8192 if it was lower. The window floor rises from 8 to 16, so every 8 on the board clears and the board refills from 16, 32, 64, 128 (D-38). If 4096 was the run highest tile, this is the run's third star, so one free booster is now held for the next booster (D-45, D-46). The Double itself was paid.
- DB3: CL2 in section 9.4. A Double on the highest tile clears a 2, and the refill creates the only valid move.

### 13.7 Undo (D-27, D-28, D-29)

Snapshot: every committed chain stores the board from just before it, its points (the sum plus the chain bonus, D-48) and what it earned: a chain star and a chain free booster, each 0 or 1 (D-50). This is step 1 of section 8. There is only ever one snapshot.

Undo is usable when both hold:

- a snapshot exists, and
- score minus the snapshot's points is at least the Undo cost (B / 2, from the current board, or 0 while a free booster is held, D-46, that this Undo would not take back, 11.8).

Effect, in order:

1. The board becomes the snapshot board exactly.
2. The score becomes: score minus the snapshot's points minus the Undo cost.
3. The snapshot is cleared, so Undo is disabled until the next committed chain.
4. Version 2 (D-50): the chain star and chain free booster that the undone chain earned are taken back, and the free boosters used are lowered if they would pass the free boosters earned. Undo's own charge also depends on this: it is charged as normal, not free, when every free booster held would be taken back by this very Undo (11.8). That decision is made before step 2.
5. Records (they never go down), save and move check, as steps 7 to 9 of section 8. The move check always finds a move, because the chain that was undone was one.

Further rules:

- Undo goes back one step only.
- There is no snapshot at the start of a run or right after an Undo.
- Hammer, Swap, Shuffle and Double do not clear or replace the snapshot. If any of them was used after the last chain, Undo also undoes it (the board goes back to before the chain), and its cost stays spent.
- The random number generator is not rewound. Repeating the same chain after an Undo may bring different new tiles.
- Best Score, Best Tile and the run highest tile are not lowered.
- Undo never triggers small tile clearing. Tiles that the undone chain cleared come back, because they are part of the snapshot board (D-39, example CL5).

Reasoning:

- One step is enough to fix a mistake. More steps would turn Undo into a way to search for the best line, and would need far more saved data.
- Bart's rule restores the board and score from before the last chain and keeps the Undo cost spent. If a booster was used after that chain, restoring the old score in full would refund that booster, so any booster followed by an Undo would be free. Taking off only the chain's points keeps every paid cost paid. With no booster in between, the result is exactly Bart's rule: the old score minus the Undo cost.
- Checking affordability after the chain's points come off means the score can never go below zero.
- The cost comes from the current board like every other booster, so the price on the button is the price paid.

Worked examples:

| # | Situation | Undo usable? | Result |
|---|---|---|---|
| U1 | Score 1,000, H = 512. Chain 8, 8, 16 (+32). Score 1,032. Undo cost 256. | Yes: 1,032 minus 32 is 1,000 | Board from before the chain. Score 744 (1,000 minus 256). |
| U2 | As U1, then Hammer (512). Score 520. | Yes: 520 minus 32 is 488 | Board from before the chain, so the hammered tile is back too. Score 232 (1,000 minus 512 minus 256). |
| U3 | Right after U1. | No: no snapshot | Disabled until the next chain. |
| U4 | Start of a run. | No: no snapshot | Disabled. |
| U5 | Score 30. Chain 2, 2, 4, 8, 16, 32, 32 (7 tiles, sum 96, 5 different values, bonus 19) gives +115 and makes a 64. Score 145. H = 64, so B = 128 and the Undo cost is 64. | No: 145 minus 115 is 30, below 64 | Disabled, although the score shown (145) is above 64. Using it would have left minus 34. (Version 2: before the chain bonus this was +96 and a score of 126.) |
| U6 | Score 20,000, two 1024s, H = 1024. Chain 1024, 1024 (+2,048) makes 2048. Score 22,048. | Yes. Cost from the current board: B = 2048, Undo cost 1,024 | Board back with two 1024s. Score 18,976. Best Tile stays 2048. |
| U7 | Score 5,000, H = 1024. Chain (+40), then Shuffle (1,024). Score 4,016. | Yes: 4,016 minus 40 is 3,976, at least 512 | Board from before the chain, unshuffled. Score 3,464. The Shuffle cost stays spent. |

### 13.8 Score never goes below zero (D-30)

- The score is never below zero, at any moment.
- Chains only add points. A booster runs only when usable, and then the new score is the old score minus its charge (the cost, or 0 for a free booster), which is zero or more. For Undo, D-28 gives the same guarantee, free or not.
- The rules model itself must refuse a booster that is not usable: it returns a failure and changes nothing, even if the screen asks for it. It never clamps a negative score to zero, because clamping would hide a bug.

| # | Situation | Result |
|---|---|---|
| Z1 | Score 100, Hammer costs 128. | Hammer disabled. A forced call to the rules model is refused. Score stays 100, board unchanged. |
| Z2 | Score 128, Hammer costs 128. | Hammer usable. After use the score is 0, and every booster is disabled (the cheapest possible cost is 64). |
| Z3 | Score 0 and no moves. | Nothing usable. The run ends at once. |
| Z4 | Undo in U5. | Refused. It would have left minus 34. |

Z1 to Z4 assume no free booster is held. With one held, Z1 to Z3 change (D-46): Hammer is usable and free at any score, and in Z3 the offer opens with Shuffle marked. Z4 does not change: a free Undo is still refused when the score is below the chain's points (FB4).

### 13.9 Free boosters (D-46)

Bart's request (2026-10-13): every 3 stars give one free booster. The player's next booster costs nothing.

**D-46. Free boosters.**

**Earning and holding.**

- Free boosters earned = stars divided by 3, rounded down, plus the chain free boosters (D-50). Stars are the D-45 stars plus the chain stars (11.8). The 3 is STARS_PER_FREE_BOOSTER (section 18). With no chain stars, the first comes at 3 stars (run highest tile 8K), then 6 (64K), 9 (512K), and so on. A chain of 16 or more tiles adds one more, separate from the groups of 3. The rest of this section, its tables and its examples assume 0 chain stars and 0 chain free boosters, unless an example says otherwise.
- Free boosters held = earned minus used. "Used" counts the free boosters spent this run. It only ever goes up, and the run saves it.
- There is no cap. Any number can be held.
- A free booster is earned at step 7 of section 8, in the move that earns the third star (or sixth, and so on). The move check right after already counts it. So a chain that earns a free booster and leaves no valid move opens the offer with every booster free.

**How a free booster is used: automatically, on the next booster.**

- Whenever a booster's effect applies while at least one free booster is held, that use charges 0 instead of its cost, and exactly one free booster is used.
- This applies to every booster, Undo included, and whatever the score. A player who could pay still gets it free. There is no way to save it for later or to pay instead.
- A booster that earns a free booster is charged as normal. Example: a Double that makes the third star is paid, and the new free booster goes to the next booster (DB2, FB9).

Reasoning: Bart's own words are "the player's next booster costs nothing", and this is the plain reading. It is also the easiest to understand: while the bar says Free, the next booster is free. Letting the player choose would need an extra control on every booster and a new state to explain and save. The cost of the automatic rule is small: a player who wants the free booster for a Double just makes the Double their next booster.

**Affordability.**

- While a free booster is held, every booster counts as affordable.
- Every other condition still applies:
  - Undo needs a snapshot, and the score minus the snapshot's points must be at least the Undo cost, which is now 0 (D-28). So a free Undo is refused when boosters since the chain have taken the score below that chain's points. Otherwise the score would go below zero (FB4).
  - The booster must be able to act on this board (13.1), and Hammer, Swap and Double still need valid targets (D-24, 13.6).
  - Boosters still cannot be used during a drag or while a move is finishing on screen (D-08, D-35).
- A refused call uses nothing and changes nothing.

**Targeting and cancel.** Entering targeting uses nothing. The free booster is used only when the effect applies: the Hammer or Double tap, or Swap's second tile (D-21, D-43). Cancelling (tapping the booster again, Android back, pause, focus loss, closing the app) and switching to another booster keep it. So does selecting and deselecting Swap's first tile.

**Undo.**

- A free booster used on any booster stays used, Undo included. Undo never gives one back, just as "the Undo cost stays spent" (D-27).
- Undoing a chain that earned a free booster through a D-45 star does not take it back, because the D-45 stars stay (D-45). If that Undo is the next booster, it is the Undo that uses the free booster (FB6).
- Version 2 (D-50): undoing a chain that earned a chain star or a chain free booster does take those back, so they cannot be earned twice. The held count can only go down because of this, never up and never below zero, and an Undo that would take back every free booster held is charged as normal. The full rule and examples are in 11.8 (CS6 to CS13).
- The count of free boosters used is not part of the Undo snapshot.

**The out of moves offer (D-19, D-42).**

- While a free booster is held, every booster is affordable. Undo still needs its own checks, and each booster must be able to act on this board (13.1).
- Hammer can always act, so the run never ends at once. On a real board Shuffle can always act too, so it is the marked rescue.
- Every use spends a free booster and End run is always there, so the offer can never repeat forever (12.2). On an all 2^65535 board only Hammer is usable (AT-144).
- The buy button reads "Shuffle for free" in place of "Shuffle for 4K".

**What the player sees.**

- While at least one free booster is held, every booster's cost reads "Free" (4 characters, like the longest cost label). Disabled boosters read Free too and stay visibly disabled, for example Undo with no snapshot.
- The player can see how many free boosters are held whenever there is at least one. Where and how is a design system choice, as is the star display.
- When the last one is used, the costs come back at once.

**End of the run.** Unused free boosters end with the run, like the stars. Nothing carries over: a new run starts with 0 stars and 0 free boosters, and New game during a run (D-34) discards them too.

**Score and records.** A free booster charges 0, so the score does not change, and it adds no points (D-18). Best Score is never changed by it. Best Tile and the run highest tile follow the booster's own effect exactly as when paid: a free Double on the highest tile raises them (FB10).

**Saving.** The run file keeps one more number: the free boosters used this run, a whole number from 0 up to the free boosters earned. Version 2 also saves the chain stars and chain free boosters (D-57). Stars, free boosters earned and free boosters held are worked out from these and the run highest tile on load (section 15.1). Reopening a run therefore shows the same stars and the same free boosters.

**Balance.** A free booster is worth one booster's cost at the moment it is used. The costs and typical scores come from sections 13.2 and 17.

| Stage | H | Stars | Free boosters earned | Free Hammer, Swap or Shuffle worth | Free Double worth | Free Undo worth | Typical score |
|---|---|---|---|---|---|---|---|
| First minutes | 32 | 0 | 0 | none yet | none yet | none yet | about 200 |
| Early | 256 | 0 | 0 | none yet | none yet | none yet | about 3,500 |
| Mid | 4096 (4K) | 2 | 0 | none yet (the first comes at 8K) | none yet | none yet | about 75,000 |
| First free booster | 8192 (8K) | 3 | 1 | 8,192 (8K) | 16,384 (16K) | 4,096 (4K) | about 150,000 |
| Second | 65536 (64K) | 6 | 2 | 65,536 (64K) | 131,072 (128K) | 32,768 (32K) | about 1,200,000 |
| Late (Bart's run) | 131072 (128K) | 7 | 2 | 131,072 (128K) | 262,144 (256K) | 65,536 (64K) | about 2,400,000 |
| Third | 524288 (512K) | 9 | 3 | 524,288 (512K) | 1,048,576 (1M) | 262,144 (256K) | about 9,600,000 |

Typical scores from 8K on use section 17's late game rule, about 18.3 times H.

What that means:

- In moves of income (late game, about H / 10 per move, section 17), a free Hammer, Swap or Shuffle saves about 10 moves, a free Double about 20 and a free Undo about 5.
- Between two free boosters H grows eightfold, which takes about 570 moves (about 190 per doubling) and earns about 128 times H in points (18.3 x 8H minus 18.3 x H). A free booster used at the price it had when earned is then a small share of that income: about 0.4 percent as Undo, 0.8 percent as Hammer, Swap or Shuffle, and 1.6 percent as Double. It is a real reward but does not change the economy.
- Its biggest value is as a sure rescue: while one is held, the run cannot end at once, whatever the score.
- It cannot pay for itself. A free Double on the highest tile adds at most one star, and a free booster needs three.
- Chain stars (version 2) change how often a free booster comes. Section 17 works through it.
- With one per 2 stars, the first would come at 4K. H would grow fourfold between two of them, about 55 times H of income, so each would be about 0.9 to 3.6 percent of it. Either rate is safe for the economy. The difference is only how often the reward comes, so Bart's choice of 3 stands: it keeps a free booster a rarer event, and a player who reaches 8K gets the first one.

**Worked examples.** The default setup notes in section 19 apply: the run highest tile equals the board's highest tile unless stated.

| # | Situation | Result |
|---|---|---|
| FB1 | Board D with (0,7) = 4096 and (1,7) = 4096. Score 50,000. Run highest tile 4096, so 2 stars and nothing held. The player commits the pair. | 8192 on (1,7). Score 58,192. 3 stars, 1 free booster held. Every booster reads Free. |
| FB2 | Right after FB1, Hammer on (4,0). Then Hammer on (4,0) again. | The first Hammer is free: score 58,192, nothing held, and the costs show again (Hammer 8K). The second is charged 8,192: score 50,000. |
| FB3 | Board P, score 0, run highest tile 8192, no free booster used yet (1 held), no snapshot. | Hammer, Swap, Shuffle and Double are usable and read Free. Undo reads Free but is disabled (no snapshot). A Double on (0,0) makes it 4, score stays 0, nothing held, and all five are disabled. |
| FB4 | Board D with (2,0) = 4096, (1,7) = 8 and (2,7) = 16. Score 8,160. The player commits 8, 8, 16 (+32, score 8,192), then Doubles the 4096 (cost 8,192, score 0). | The Double makes the third star: 1 free booster held. Undo would be free, but 0 minus the chain's 32 points is below zero, so Undo is disabled and a call to it is refused. Hammer, Swap, Shuffle and Double are usable for free. |
| FB5 | Board P, score 5,000, run highest tile 8192, 1 free booster held. The player taps Hammer, taps it again; taps Swap, taps (0,0), taps Swap; taps Double, then Hammer, then presses back. | Nothing is used: still 1 held, score 5,000. A Shuffle then is free: score 5,000, nothing held, and Hammer costs 128 again. |
| FB6 | Right after FB1, the player uses Undo. | Undo is free: the board goes back to the FB1 setup and the score to 50,000. The run highest tile stays 8192, so 3 stars stay, and the free booster stays used: nothing held. Making the same chain again gives score 58,192, still 3 stars, no new free booster. |
| FB7 | Board D with (0,7) = 32768 and (1,7) = 32768. Score 1,000,000. Run highest tile 32768 (5 stars, 1 earned, none used, so 1 held). The player commits the pair, then uses Shuffle, then Double on a tile other than the 65536, then Hammer on a tile other than the 65536. | After the chain: score 1,065,536, 6 stars, 2 held. Shuffle and Double are free: score 1,065,536, nothing held. Hammer is charged 65,536: score 1,000,000. |
| FB8 | Board D1024 (no valid move), score 0, no snapshot, run highest tile 8192, 1 free booster held. | The offer opens instead of ending the run. Hammer, Swap, Shuffle and Double are usable, Undo is disabled, Shuffle is marked and the button reads "Shuffle for free". After the Shuffle: score 0, a valid move, nothing held. |
| FB9 | Board D with (2,0) = 4096. Score 30,000. Run highest tile 4096, nothing held. Double on (2,0), then Shuffle. | The Double is paid: score 21,808. It makes the third star, so 1 is held. The Shuffle is free: score 21,808, nothing held. |
| FB10 | Board D with (2,0) = 8192. Score 1,000, Best Score 1,000, Best Tile 8192. Run highest tile 8192, 1 held. Double on (2,0). | Free: score and Best Score stay 1,000. The tile becomes 16384, so Best Tile and the run highest tile become 16384 (4 stars). Nothing held. |
| FB11 | The offer is open with 1 free booster held. The player taps End run, then New game. | The free booster is lost with the run. The new run has 0 stars and 0 free boosters, and Hammer costs 128. |
| FB12 | Bart's phone run: run highest tile 131072, 7 stars. | Under D-46 that run earns 2 free boosters, at 8K and at 64K. Each goes to the first booster used after it is earned. One still held when the run ends is lost with it. |

## 14. Number display

### 14.1 Tile labels (D-31)

**D-31 (rewritten 2026-10-21, when tiles stopped ending at 2^62).** The 1024 steps and every label up to 512T stay exactly as before. What is new is Q and everything after it.

Write a value as 2 to the power k.

- k from 1 to 10 (2 to 1024): the full number, with no separators.
- k of 11 or more: u = k divided by 10, rounded down, and d = k minus 10u (0 to 9). The label is 2 to the power d (1, 2, 4, ... 512), followed by the suffix for u steps. No space.

**The suffix sequence.** One list serves tiles (a step is 1024) and scores (a step is 1000, D-32). The same number of steps always gets the same suffix.

| Steps | Suffix | Tile meaning | Score meaning |
|---|---|---|---|
| 1 | K | 1024 | 1,000 |
| 2 | M | 1024^2 = 2^20 | 1,000^2 |
| 3 | B | 2^30 | 1,000^3 |
| 4 | T | 2^40 | 1,000^4 |
| 5 | Q | 2^50 | 1,000^5 |
| 6 to 581 | Two letters: aa, ab, ... az, ba, ... zz (576 suffixes) | 2^60 to 2^5810 | 1,000^6 to 1,000^581 |
| 582 to 14,405 | Three letters: aaa, aab, ... zzz (13,824 suffixes) | 2^5820 and up | 1,000^582 and up |

The letters of the two and three letter suffixes are the 24 lowercase letters a to z without l and o, in alphabet order:

`a b c d e f g h i j k m n p q r s t u v w x y z` (positions 0 to 23)

Exact rule: let i = steps minus 6.

- i from 0 to 575: two letters, the letter at position (i divided by 24, rounded down), then the letter at position (i mod 24).
- i from 576 on: let j = i minus 576. Three letters: positions (j divided by 576, rounded down), then ((j divided by 24, rounded down) mod 24), then (j mod 24).

The largest step count the game ever needs is 6,553 for tiles and costs (2^65535 and 2^65536) and 6,580 for scores (D-32), both inside the three letter range.

**Examples.**

| Value | k | Label | Characters |
|---|---|---|---|
| 2 | 1 | 2 | 1 |
| 512 | 9 | 512 | 3 |
| 1024 | 10 | 1024 | 4 |
| 2048 | 11 | 2K | 2 |
| 4096 | 12 | 4K | 2 |
| 65536 | 16 | 64K | 3 |
| 131072 | 17 | 128K | 4 |
| 524288 | 19 | 512K | 4 |
| 1048576 | 20 | 1M | 2 |
| 2097152 | 21 | 2M | 2 |
| 1073741824 | 30 | 1B | 2 |
| 2^40 | 40 | 1T | 2 |
| 2^49 | 49 | 512T | 4 |
| 2^50 | 50 | 1Q | 2 |
| 2^56 (Bart's run, 2026-10-21) | 56 | 64Q | 3 |
| 2^59 | 59 | 512Q | 4 |
| 2^60 | 60 | 1aa | 3 |
| 2^62 | 62 | 4aa | 3 |
| 2^63 | 63 | 8aa | 3 |
| 2^64 | 64 | 16aa | 4 |
| 2^67 | 67 | 128aa | 5 (the first 5 character label) |
| 2^69 | 69 | 512aa | 5 |
| 2^70 | 70 | 1ab | 3 |
| 2^100 | 100 | 1ae | 3 |
| 2^290 | 290 | 1az | 3 |
| 2^300 | 300 | 1ba | 3 |
| 2^1000 | 1000 | 1dy | 3 |
| 2^5819 | 5819 | 512zz | 5 (the last two letter label) |
| 2^5820 | 5820 | 1aaa | 4 |
| 2^5827 | 5827 | 128aaa | 6 (the first 6 character label) |
| 2^65535 (the ceiling, D-37) | 65535 | 32kiv | 5 |
| 2^65536 (only as a cost: Double at the ceiling) | 65536 | 64kiv | 5 |

Worked check for 2^65535: u = 6553 and d = 5, so the number is 32. i = 6547, which is 576 or more, so j = 5971. 5971 divided by 576 is 10 (position 10 is k). 5971 divided by 24 is 248, and 248 mod 24 is 8 (i). 5971 mod 24 is 19 (v). Label 32kiv.

**Length.**

| Range | Label length |
|---|---|
| 2 to 2^59 (up to 512Q) | 1 to 4 characters, as before |
| 2^60 to 2^5819 (two letters) | 3 to 5 characters. 5 when the number is 128, 256 or 512 (for example 512aa) |
| 2^5820 to 2^65536 (three letters) | 4 to 6 characters. 5 for 16, 32 and 64; 6 for 128, 256 and 512 (for example 512aaa) |

Every label up to 512Q is at most 4 characters. After that, 4 characters is not possible for every value without dropping the 1024 steps, which the brief fixes. A 5 or 6 character label must still sit fully inside its tile with no clipping (readability rule below). How big it is drawn is the senior-graphic-designer's choice in DESIGN_SYSTEM.md. This is not far off: 128aa (2^67) is 11 doublings past Bart's 2^56, a few days of play at his pace.

**No suffix can be mistaken for another.**

- Named suffixes are exactly one uppercase letter (K, M, B, T, Q). Letter scheme suffixes are always two or three lowercase letters. A label never mixes the two. So K (one uppercase letter) and the k inside "ak" or "kiv" can never be confused, and there is no two letter named unit such as Qi that could be read as the letter pair "qi".
- l and o are left out because next to digits they read as 1 and 0 ("1l" against "11", "1o" against "10").
- Every exponent from 1 to 65536 gives a different label (AT-163), and every label reads back to one exponent: the number part gives d, the suffix gives u.
- Order is easy to read: one letter is smaller than two letters, two smaller than three, and among suffixes of the same length, alphabet order is size order (aa, ab, ... zz).
- Case is part of the label. No skin may change the case of a tile label, a cost, the preview, Best Tile, a clear notice value or a score suffix, even where the skin sets other text in capitals. "2aa" in capitals would read "2AA", which is no longer a label.

Reasoning:

- The brief fixes the threshold: 1024 stays, 2048 becomes 2K.
- Steps of 1024 keep every label a whole number (2K, never 2.05K).
- Q is the next common name after T (quadrillion), and it gives Bart's 2^56 the label 64Q he asked about.
- After Q there is no single letter players know. Names such as Qi, Sx and Sp are hard to tell apart, so the idle game letter scheme takes over: it never runs out and needs no learning beyond "more letters is bigger".
- Two letters cover every tile up to 2^5819. At Bart's pace that is about 3 years of play past 2^56. Three letters cover the rest, up to the ceiling.

Readability requirement (assumption A-1, changed on 2026-10-21 after the senior-graphic-designer measured the new labels, DESIGN_SYSTEM.md section 14):

- Every label, on every screen shape, sits fully inside its tile with no clipping.
- Labels with no letter or one capital suffix (every label up to 512Q, at most 4 characters): on 18:9 phones (360 x 720 dp) and taller, tiles are at least 56 dp and digits at least 12 dp tall.
- Labels with lowercase letters (1aa and every label after it, 3 to 6 characters): digits at least 15 percent of the tile side. The letters take the width; measured digit heights are 9.1 to 11.9 dp on full spec tiles, still fully inside the tile.
- On 16:9 phones, where tiles are smaller (about 45 to 53 dp), digits keep the same share of the tile side as on that skin's own full spec tile (DESIGN_SYSTEM.md 2.4), not a fixed 12 / 56. The 15 percent floor for lowercase labels applies there too.
- The design system picks the text sizes. It may use smaller text for longer labels than for shorter ones, but never below these minimums. QA checks both screen shapes.

### 14.2 Score, costs, preview and records (D-32)

**D-32 (rewritten 2026-10-21).** The score has no fixed size now, so it can no longer always show in full.

The score rule:

1. Write the exact score in decimal. Let n be its number of digits.
2. n of 10 or fewer: show it in full, with commas every three digits (9,999,999,999).
3. n of 11 or more: drop the last digits in whole groups of three, as few groups as needed until 10 or fewer digits remain (8 to 10 remain). Show what remains with commas, then the suffix for the number of groups dropped, from the sequence in 14.1: K for 1 group, M for 2, B for 3, T for 4, Q for 5, then aa, ab and on.
4. Dropped digits are cut off, never rounded. A shown score never exceeds the real one.

| What | Format | Examples |
|---|---|---|
| Score, Best Score, final score, and any score shown while it counts up | The score rule above | 0, 999, 1,000, 75,000, 1,234,567, 9,999,999,999, 12,345,678K, 9,221,253,119B |
| Booster costs | Tile label format (costs are always powers of two) | 64, 4K, 128K, 64Q |
| Merge preview | Tile label format | 32, 2K, 8aa |
| Best Tile, this run's highest tile, clear notice values | Tile label format | 16K, 64Q |

Score examples:

| Exact score | Digits | Groups dropped | Shown |
|---|---|---|---|
| 0 | 1 | 0 | 0 |
| 999 | 3 | 0 | 999 |
| 1,234,567 | 7 | 0 | 1,234,567 |
| 9,999,999,999 | 10 | 0 | 9,999,999,999 |
| 10,000,000,000 | 11 | 1 | 10,000,000K |
| 12,345,678,901 | 11 | 1 | 12,345,678K |
| 999,999,999,999 | 12 | 1 | 999,999,999K |
| 9,999,999,999,999 | 13 | 1 | 9,999,999,999K (cut, not rounded up to 10,000,000,000K) |
| 12,345,678,901,234 | 14 | 2 | 12,345,678M |
| 9,221,253,119,629,040,934 (Bart's score, 2026-10-21) | 19 | 3 | 9,221,253,119B |
| 9,223,372,036,854,775,808 (2^63) | 19 | 3 | 9,223,372,036B |
| 18,446,744,073,709,551,616 (2^64) | 20 | 4 | 18,446,744T |
| 1,000,000,000,000,000,000,000,000 (10^24) | 25 | 5 | 1,000,000,000Q |
| 10,000,000,000,000,000,000,000,000 (10^25) | 26 | 6 | 10,000,000aa |
| 1,267,650,600,228,229,401,496,703,205,376 (2^100) | 31 | 7 | 1,267,650,600ab |
| 2^65600 minus 1 (the largest score the ceiling allows) | 19,748 | 6,580 | 8 digits, then kjy |

Length: 13 characters at most while in full (9,999,999,999). With a suffix, at most 10 digits and 3 commas plus the suffix: 14 characters with one letter (from 11 digits), 15 with two (from 26 digits), 16 with three (from 1,754 digits). At Bart's ratio of score to highest tile (D-37), two letter scores start when the highest tile is about 2^76, about half a week of play past 2^56 at his pace. Every place that shows a score must fit 15 characters, and 16 without clipping (section 18, SCORE_MIN_CHARACTERS). How is the design system's choice.

Reasoning:

- The old rule never abbreviated the score, because an exact score is rarely a power of two, and a score "2K" (2,000) would clash with the tile meaning of 2K (2,048). Bart accepted the clash on 2026-10-21, for two reasons. Letters appear only past 10 digits, where the full number no longer fits and would be unreadable anyway. And the player never compares a score with a tile or a cost by eye: an unaffordable booster is visibly disabled.
- Same letters for the same step count keep one sequence to learn. A step means 1000 on a score and 1024 on a tile, so the same letter on a score and on a tile is about the same size only at first: 2.4 percent apart at K, about 13 percent at Q, about 15 percent at aa, and about 10 times apart by 2^1000 (1dy). That does not matter, because they are never compared.
- Keeping up to 10 digits keeps the real score exact to the first 10 digits, enough to see every chain add to it in a normal run. At Bart's score a 2^50 pair adds 2,251,799,813,685,248, which moves the shown 9,221,253,119B to 9,223,504,919B.
- Cutting instead of rounding means the shown score never says the player has more than they do.

## 15. Saving, resuming, move flow and the splash screen

### 15.1 What is saved (D-33)

| Data | Kept | Contents |
|---|---|---|
| Current run | Until the run ends or a new game replaces it | The 40 tile values, the score, the run highest tile (D-41), the free boosters used this run (D-46), the Best Score when this run began (for the New best badge, 12.3), and the Undo snapshot (40 values and the chain's points) or none. Version 2 adds: the chain stars, the chain free boosters (D-50), the peak score (11.9), and in the snapshot what its chain earned (a chain star and a chain free booster, each 0 or 1). Stars and free boosters held are not saved: they are worked out from the run highest tile, the chain stars, the chain free boosters and the free boosters used. |
| Settings | Always | Sound on or off (default on), selected skin (default: the approved direction) |
| Records | Always | Best Score, Best Tile |
| High score list (version 2) | Always | Up to 10 rows, each with a score, a highest tile exponent (0 for the seeded row) and an end date (empty for the seeded row), in rank order (D-51) |
| Challenges beaten (version 2) | Always | Which of the 30 challenges are beaten, as a list of numbers from 1 to 30 (D-55). Nothing else about challenges is saved: no attempt, no best score, no tries. |

Not saved: a drag in progress, targeting mode and a Swap selection, the no moves offer (worked out again on load), the random generator state (9.5), animations, and any challenge attempt (its board, moves left, queue positions and score: leaving or closing the app drops it, D-53).

When the run is saved:

- As soon as each move resolves in the rules model, before any of it shows on screen.
- When a new run's starting board is made.
- When the app is paused, loses focus or is closed.

The board starts showing a move only once its save has finished. That takes at most a few frames (25 ms at most in QA's measurements), too short to notice. Until then the board, score and booster bar look exactly as they did at the lift or tap. The chain line and the commit click may stay as they are, because neither shows the result. So the player never sees a result that was not saved, a spawn included. A kill or close at any moment reopens either the run before the move, with nothing of it ever shown, or the run after it. Closing the app during an animation therefore cannot undo or reroll a move. If a save fails, the move shows anyway, so the game never freezes.

On load: the saved run is read and checked at every launch, before the splash shows (D-47). If it is valid, the records are updated from it (step 7 of section 8), so the splash shows them up to date. When the player taps PLAY, show the saved board and score exactly, then run the move check. If there is no valid move, open the no moves offer (12.2). The stars and free boosters held come from the saved run highest tile and free boosters used. Loading earns no star and shows no clear notice (D-45).

What a valid saved run looks like, for the save code's validation: exactly 40 values, each a power of two from 2 to 2^65535 (exponents 1 to MAX_EXPONENT); a score of 0 or more and below 2^65600 (MAX_SCORE_BITS); a run highest tile that is a power of two and at least the highest value on the saved board and on the snapshot board; free boosters used, a whole number from 0 up to the free boosters earned from that run highest tile (D-46); a Best Score when the run began of 0 or more and below 2^65600 (not checked against the records, which live in another file); an Undo snapshot that is either none or 40 values of the same kind plus points of 4 or more and below 2^65600. A run saved before D-46 existed has no count of free boosters used: it loads as 0 used, so its stars and free boosters appear on load, with no notice. A run saved before the starting Best Score existed takes the Best Score loaded with it instead. Its New best badge then shows only if the run beats the record again after reopening, which is the old behaviour. Best Score is 0 or more and below 2^65600. Best Tile is 0 or a power of two up to 2^65535.

**Unlimited numbers (2026-10-21).** The save format does not change: it already stores tiles as exponents and scores and points as digit strings (docs/ARCHITECTURE.md sections 10 and 17). Only the accepted ranges widen, from 2^62 to 2^65535 for tiles and from 64 bit numbers to below 2^65600 (at most 19,748 digits) for the score, points and Best Score. Every save written by an earlier build lies inside the new ranges, so it loads unchanged and gives the same game. That includes Bart's phone save of 2026-10-21 (score 9,221,253,119,629,040,934, run highest tile 2^56): it loads exactly as saved, and its chains now commit (AT-159). A save with a tile above 2^65535, or a score, points or Best Score of 2^65600 or more, is refused like any other broken save (AT-169).

**D-57. Saving for version 2 (2026-12-05).** The new fields are written at the same moments as the rest of their file: the run fields with every move (D-33), the high score list when a run enters it (11.9), and the beaten challenges at once when a challenge is won, before the win screen shows. Every field has a check. A hand edited file must never give the player a list or progress that the rules could not produce, and must never crash.

Run file checks, added to the list above:

- Chain stars: a whole number from 0 to CHAIN_STARS_MAX (1,000,000).
- Chain free boosters: a whole number from 0 up to the chain stars. Every chain free booster came with a chain star.
- Free boosters used: a whole number from 0 up to the free boosters earned, which are now (D-45 stars + chain stars) divided by 3, rounded down, plus the chain free boosters (D-50). This replaces the D-46 limit.
- Peak score: an exact whole number, at least the score and below 2^65600.
- Snapshot, when there is one, also holds a chain star grant and a chain free booster grant, each 0 or 1. A free booster grant of 1 needs a star grant of 1. A star grant of 1 needs at most the chain stars saved and snapshot points of at least 19 (the smallest 8 tile chain: eight 2s, sum 16, bonus 3). A free booster grant of 1 needs at most the chain free boosters saved and points of at least 39 (sixteen 2s, sum 32, bonus 7). With no snapshot there are no grants.

Profile checks:

- High score list: at most 10 rows. Each row has a score that is a whole number from 1 up to Best Score and below 2^65600, a tile that is 0 or an exponent from 1 up to the Best Tile exponent (65535 at most), and a date that is empty or a real calendar date (year 2000 to 9999, a real month and day, leap years counted). A row has a tile if and only if it has a date. At most one row has neither (the seeded row). Rows are sorted by score, highest first. A list that fails any of this is dropped whole and rebuilt as for a version 1 profile, from Best Score. Settings and records are kept, and the player is not told.
- Challenges beaten: a list of whole numbers from 1 to 30 with no repeats, and every beaten stop has at most 3 unbeaten stops before it (the open rule of D-55, so no unreachable progress). A list that fails is dropped whole: nothing is beaten. Settings, records and the high score list are kept.

Saves from before version 2 (Bart's included) load unchanged:

- A run with none of the new fields loads with chain stars 0, chain free boosters 0, a peak score equal to its score, and no grants on its snapshot. Its old snapshot points are plain sums and Undo takes them off as before. Everything else is as saved. Bart's run on 2026-10-21 (score 9,221,253,119,629,040,934, run highest tile 2^56) loads with the same board, score, records and settings, 46 D-45 stars and the same free boosters held, and no chain stars.
- A profile with no list gets the seeded row from its Best Score (11.9), or an empty list when Best Score is 0. A profile with no beaten list has nothing beaten.
- The records step on load takes the larger of Best Score and the run's peak score (it was the score before). For a version 1 run the two are the same.
- The peak score and the other new fields of a hand edited run are trusted only as far as the checks above go, like the score itself.

Which copy loads (SEC-02, approved by Bart: "at worst you lose one move"). The save code keeps up to three copies of the run (docs/ARCHITECTURE.md section 10): the main file; a temp file, written just before it replaces the main file; and the last good copy (.bak), the save before the current one. At launch they are tried in this order, and the first that passes every check above is the run:

1. a valid temp file (it is always the newest save);
2. the main file;
3. the last good copy.

A copy that fails the checks is deleted. Only when none of the three passes is the run discarded: the splash shows as usual, and PLAY starts a new run. Valid settings and records are kept either way. A run loaded from the last good copy is one save behind, so at most one move is lost. Its records step (step 7 of section 8) never lowers the records, so a Best Score or Best Tile set by the lost move stays. The player is not told which copy loaded.

| # | Saved files at launch | What PLAY does |
|---|---|---|
| LG1 | The last chain took the score from 19,000 to 20,000 (and Best Score to 20,000). The main file is cut off part way; the last good copy holds the run at 19,000. | Continues the 19,000 run, one move behind. Best Score stays 20,000. The damaged main file is deleted. |
| LG2 | As LG1, but the last good copy is damaged too, and there is no temp file. | Starts a new run. Best Score stays 20,000. |
| LG3 | The main file is damaged, and a valid temp file holds the 20,000 run. | Continues the 20,000 run: the temp wins. |
| LG4 | Only the main file exists and it is damaged (for example the first save of a run). | Starts a new run. |

### 15.2 New game during a run (D-34)

Starting a new game while a run is in progress asks the player to confirm. On confirm, the saved run is discarded and a new run starts. The discarded run's score already counted toward Best Score (D-16). Version 2: the discarded run is also entered in the high score list if it qualifies (11.9, D-51): its saved file is deleted, then the list is written.

New game during a run is offered only in Pause. The splash has no New game: its PLAY always continues a saved run (D-47). New game on the end of run screen needs no confirmation, because the run has already ended.

### 15.3 One move at a time (D-35)

After a move resolves, a new chain or booster tap is accepted only when that move's animation has finished. The short wait for its save before the animation starts (15.1) is part of the move. Input in the meantime is ignored, not queued. The player always acts on the board they can see. This rule does not set how long animations are; the design system keeps them short.

### 15.4 Splash screen (D-47)

Bart's decision (2026-10-14): a splash screen replaces the main menu. It shows every time the app opens, on first launch and after a run ends. Three buttons: PLAY continues the saved run, or starts a new one when none is saved; INFO opens one full guide to the game; ABOUT opens the About screen. This replaces his 2026-10-11 rule that reopening the app with a saved run goes straight back into the run.

**D-47. The splash screen.**

**Version 2 (2026-12-05, D-56) changes the buttons.** Wherever this section says three buttons, read five, in this order: PLAY, CHALLENGES, HIGH SCORES, INFO, ABOUT (shown as "Play", "Challenges", "High scores", "Info" and "About", the casing in each skin following DESIGN_SYSTEM.md). CHALLENGES opens the map (22.4) and HIGH SCORES opens the list (11.9), each over the splash, and back returns to the splash. Neither changes the saved run, the records or the settings. The splash can now also be reached from Pause with Home (22.5). The rest of this section stands. Where the five buttons and the coffee button sit on the smallest phone is a design system choice (the splash must still fit without scrolling, AT-155).

When it shows:

- At every launch of the app: first launch, and every later launch, whether or not a run is saved. A launch is any time the app starts fresh: after the player closed it, swiped it away from recent apps, after the system ended it in the background, or after the phone restarted.
- When the player taps the end of run screen's button for it (12.3, suggested label "Home").
- When the player taps Home in Pause during a standard run (2026-12-05, D-56, section 22.5). The run stays saved and in progress, and PLAY continues it exactly as after a launch.
- Not when the player comes back to the app while it is still running in the background (for example the home button, then back to the app). The player returns to the screen they left, as now: a drag or targeting in progress was cancelled when the app lost focus (6.5, 13.1), and nothing else changes. If the system ended the app in the meantime, that is a launch, and the splash shows.
- It never shows on its own during play, and it has no timer. It stays until the player taps something.

What it holds:

- The Settings gear, as on the main menu. Settings opens over the splash and closes back to it. Its About row still opens About (About stays reachable from Settings too).
- Best Score and Best Tile, as on the main menu (records format, D-32). They are the records after the launch check of 15.1.
- Five buttons, in this order: PLAY, CHALLENGES, HIGH SCORES, INFO, ABOUT (Bart's names for PLAY, INFO and ABOUT; the casing in each skin follows DESIGN_SYSTEM.md). Version 2 added CHALLENGES and HIGH SCORES (D-56).
- Below them, at the bottom, a small "Buy me a coffee" button (Bart, 2026-10-17, section 15.5).
- Nothing else. No New game, no Continue, and nothing about the saved run. PLAY reads the same with or without a saved run.

What each button does:

| Button | With a valid saved run | With no saved run |
|---|---|---|
| PLAY | Opens the play screen with the saved run exactly as saved (15.1). The move check runs, so the no moves offer opens if the board has no move (GO7). No confirmation. | Starts a new run (D-14) and opens the play screen. No confirmation. |
| INFO | Opens the INFO guide (D-44, section 21) over the splash. Back or its close control returns to the splash. | Same. |
| ABOUT | Opens the About screen (DESIGN_SYSTEM.md 7.10 and 7.13) over the splash. Back or its close control returns to the splash. A license view inside About closes back to About first, as now. | Same. |
| CHALLENGES (2026-12-05) | Opens the challenges map (22.4) over the splash. The saved run is not touched and not loaded by this. Back returns to the splash. | Same. |
| HIGH SCORES (2026-12-05) | Opens the high score list (11.9) over the splash, with the saved run as the "Now playing" row. Back returns to the splash. | The list without a live row. |
| Buy me a coffee | Opens the Buy Me a Coffee page in the phone's browser (section 15.5). The splash stays as it was. | Same. |

Android back:

- On the splash itself, back quits the app, as on the main menu. A saved run stays saved, so the next launch's PLAY continues it.
- With Settings, INFO, About or a license view open over the splash, back closes that one, as above.
- From INFO or About opened anywhere else, back returns to where they were opened: INFO from Pause returns to Pause, About from Settings returns to Settings.

Further rules:

- The splash changes nothing. Showing it, opening INFO, About or Settings from it, tapping Buy me a coffee, and quitting from it leave the saved run, the records and the settings exactly as they were. Only PLAY starts or opens a run, and only the Settings controls change settings.
- A new game while a run is saved is started from Pause, as now (D-34, 15.2).
- After a run ends, no run is saved, so PLAY on the splash starts a new run.
- At launch the newest copy of the run that passes the checks is used: a valid temp file, then the main file, then the last good copy, which is one save behind (15.1). PLAY continues that run. Only when no copy passes is the run discarded, and then PLAY starts a new run. The player is not told; the records are kept either way.
- Like every menu, the splash follows the shared arrangement drawn in the current skin's style (Bart, 2026-10-10). Its layout is a design system choice.

Reasoning:

- A launch is the moment the player chooses to open the game, so it gets the splash every time, as Bart asked. Coming back from the background is not opening the app: the game is still on screen in the recent apps view, and a splash there would make every phone call or app switch cost an extra tap. If Bart meant every return from the background too, only this rule changes.
- One PLAY button with no Continue is what Bart asked for. A saved run always continues, so a misplaced tap can never throw a run away. Starting over needs Pause and a confirmation, as now.
- Reading the records at launch, before PLAY, lets the splash show the same Best Score and Best Tile the player will see in the run.

Worked examples:

| # | Situation | What the player sees |
|---|---|---|
| SP1 | First launch after install. | The splash, Best Score 0 and no Best Tile yet. PLAY starts a new run. |
| SP2 | A run is in progress. The player swipes the app away and opens it again. | The splash, not the board. PLAY opens the run exactly as it was, Undo included. |
| SP3 | A run is in progress. The player presses home, answers a message, comes back. | The play screen as they left it. No splash. |
| SP4 | Same as SP3, but the system ended the app while it was in the background. | The splash. PLAY opens the run as it was saved. |
| SP5 | The offer is open, the player taps End run, then Home. | The splash with the updated records. PLAY starts a new run. |
| SP6 | On the splash with a saved run, the player taps INFO, reads, presses back, then presses back again. | INFO closes to the splash, then the app quits. On the next launch PLAY continues the same run. |
| SP7 | A run is in progress, the player opens Pause, then INFO, then presses back. | INFO closes to Pause. The run stays paused until Resume. |
| SP8 | The saved run file is damaged, and its last good copy is valid. The player opens the app. | The splash, with the records kept. PLAY continues the run from the last good copy, at most one move behind (15.1, LG1). |
| SP9 | The saved run file and its last good copy are both damaged, and there is no valid temp file. The player opens the app. | The splash, with the records kept. PLAY starts a new run (LG2). |
| SP10 | On the splash with a saved run, the player taps Buy me a coffee, looks at the page, then switches back to the game. | The splash as they left it. PLAY opens the run unchanged (section 15.5). |

### 15.5 Buy me a coffee (Bart, 2026-10-17; play screen added 2026-10-21)

Bart's decision (2026-10-17): a small, quiet "Buy me a coffee" button at the bottom of the splash, below Play, Info and About, and a support block with the same button in About. Tapping opens the address in the phone's browser; nothing else in the app touches the network. The GitHub address stays plain text. It holds no game rules, so it has no D number of its own.

Bart's decision (2026-10-21): the same button on the play screen too, placed so it never gets in the way of play. This replaces the rule that it shows only on the splash and in About.

Where it is:

- On the splash, at the bottom, below its buttons (D-47, D-56).
- In About, as a support block: first this text, exactly as Bart chose it, then the same button:
  "SumUp is free, with no ads and no tracking, and it always will be. If you'd like to support more games like it, you can buy me a coffee. Never expected, always appreciated."
- The button reads "Buy me a coffee" in both places. The casing in each skin follows DESIGN_SYSTEM.md, like every other label.
- The support block never pushes the attribution "Copyright 2026 Play, Inc." out of About's first screenful.
- On the play screen (2026-10-21), by the rules below.
- In the Pause panel (2026-10-21), as one quiet row reading "Buy me a coffee". While Pause is open the play screen button stays hidden, so only one shows at a time.
- Nowhere else: not on the out of moves offer, on the end of run screen, in Settings itself or in INFO. Version 2 (2026-12-05): also not on the challenges map, the high score list, the challenge play screen or the challenge win and lose screens. The challenge play screen needs its room for the Next tiles, the target and the moves left (22.2). A player in a challenge still reaches the button through the Pause row.
- It is drawn in every skin, in that skin's style. Its layout and look are DESIGN_SYSTEM.md's (7.15 for the play screen).

On the play screen:

- It goes only where the screen has room that nothing else uses. It never covers, moves or shrinks the board, the HUD or the booster bar. On a phone with no such room it is not shown at all: no smaller version, no icon. Where that room is, per skin and screen shape, is DESIGN_SYSTEM.md 7.15's.
- It shows only on the plain play screen. It is hidden, not just covered, while any of these is open: the out of moves offer, Pause and anything opened from Pause, targeting (a booster is active), the new game confirmation, and the end of run screen. It comes back when they close. While hidden it reacts to nothing.
- It stays visible during a drag and while a move is finishing on screen, but neither can set it off (next rule).
- It reacts only to a tap on itself: a touch that went down on the button and came up on the button, without moving further than an ordinary tap allows. A touch that went down anywhere else never sets it off, even if it is lifted over the button. That covers a chain, a chain cancelled at 1 tile, a drag that left the board (D-06: lifting off the board commits the chain and does nothing else) and a targeting tap. A second finger is ignored while the first is on the board (D-08).
- A tap is not a move. It plays no click (D-36), and it changes nothing in the run: board, score, Undo snapshot and cost, stars, free boosters, records and settings stay exactly as they were.
- Going to the browser from the play screen is an ordinary switch away from the app, like the home button (6.5, 15.1, D-47). The saved run is the run as it was. Coming back, the player sees the play screen as they left it and the run goes on. If the system ended the app meanwhile, the return is a launch: the splash, and PLAY continues the saved run.

What a tap does:

- It hands one fixed https address, the Buy Me a Coffee page, to the phone's system, which opens it in the browser. Every button (splash, About, play screen, Pause row) uses the same address, written once in the code. Nothing is added to it: no run data, no device data, nothing from the player.
- The game itself still sends and receives nothing. It opens no connection, asks for no Android permission, and waits for no answer.
- The "github.com/bartbasi/sumup" line in About stays plain text. Tapping it does nothing.
- If the phone cannot open the address (for example no browser is installed), nothing happens: no message, and the screen stays as it was.

What it does not do:

- It does not start, end or change a run. The board, score, Undo snapshot, stars, free boosters held, Best Score, Best Tile and settings hold exactly the same values before and after.
- It does not touch the save. Going to the browser is an ordinary switch away from the app, like the home button. The existing rules for that apply and nothing more (6.5, 13.1, 15.1). If they write the run when the app is paused, the values written are the same ones.

Coming back:

- When the player returns to the app, they see the screen they left: the splash, About with whatever it was opened over (the splash, or Settings from the splash or from Pause), the play screen, or Pause.
- From the Pause row, going to the browser works like the home button. Coming back shows Pause as it was, still open over the paused run, and the run is untouched. Resume continues it exactly as it was. If the system ended the app meanwhile, the return is a launch: the splash, and PLAY continues the saved run.
- If the system ended the app while the browser was open, the return is a launch, so the splash shows (D-47) and PLAY continues the saved run.

Reasoning:

- Bart asked for the button and the wording, so the GDD only pins down what a developer would otherwise guess: that it is one fixed address, that it changes nothing in the game, and what the player sees on return.
- Treating the browser as an ordinary app switch reuses rules that are already tested (AT-153), so the button adds no new save path.
- Doing nothing when no browser exists keeps the screen simple. A message would be new UI text for a case almost no phone hits.

Worked examples:

| # | Situation | What happens |
|---|---|---|
| BC1 | First launch, on the splash, no run saved. The player taps Buy me a coffee. | The browser opens the Buy Me a Coffee page. Back in the game: the splash, Best Score 0. PLAY starts a new run. |
| BC2 | A run at score 12,400 with Undo enabled and 1 free booster held is saved. On the splash, the player taps Buy me a coffee, then returns. | The splash as left. PLAY opens the run at 12,400, Undo enabled with the same cost, every booster reading Free. |
| BC3 | During a run, the player opens Pause, Settings, About, scrolls to the support block, taps the button, then returns. | About, still over Settings over Pause. Back three times returns to the paused run, unchanged. |
| BC4 | Same as BC2, but the system ended the app while the browser was open. | The return is a launch: the splash. PLAY opens the run at 12,400 as saved. |
| BC5 | In About, the player taps the "github.com/bartbasi/sumup" line. | Nothing happens. No browser opens. |
| BC6 | A phone with no browser. The player taps Buy me a coffee on the splash. | Nothing happens, no message. The splash stays. |
| BC7 | During a run at score 12,400 with Undo enabled, on a phone with room for it, the player taps the play screen button, looks at the page, then returns. | The play screen as left: same board, score 12,400, Undo enabled at the same cost. Play goes on. |
| BC8 | The player drags a chain and lifts the finger over the button. | The chain commits (or cancels, at 1 tile) as usual. The button does nothing and no browser opens. |
| BC9 | The player taps Hammer to target a tile. | The button is hidden until targeting ends. |
| BC10 | The out of moves offer opens. | The button is hidden. It comes back once a booster gives a valid move and the offer closes. |
| BC11 | A 16:9 phone with no spare room on the play screen. | No button on the play screen. The splash, About and Pause still have theirs. |
| BC12 | During a run, the player opens Pause, taps its Buy me a coffee row, then returns. | Pause, still open, over the run as it was. Resume continues it unchanged. |

## 16. Click sound triggers (D-36)

- The click plays each time a tile joins a chain, including the first tile of a drag and a tile that joins again after a backtrack.
- It plays once when a chain commits.
- It does not play when a tile leaves by backtracking, when a drag cancels, or for boosters.
- It plays only when sound is on.

Worked example: drag 2, 2, 4, backtrack off the 4, move onto the 4 again, lift. Clicks: first 2, second 2, the 4, (none for the backtrack), the 4 again, the commit. Five clicks.

## 17. Score model (balance reasoning)

This model estimates typical scores so booster prices can be set. It is an estimate, not playtest data (assumption A-2).

- Let m be the average spawned value: 2.6 times the smallest window value (section 9.1).
- Every point of value on the board is counted in the score once for each merge it passes through. A tile of value V built from spawns averaging m passes through about log2(V / m) merges.
- When H first appears, the board also holds about another H in large tiles (H / 2, H / 4 and so on), so about 2H of built value. Rounding down loses roughly 20 percent on the way.

So, typical score when H first appears = 2.4 x H x log2(H / m).

Once H reaches 1024, the window keeps H / m at about 197 (512 / 2.6), and log2(197) is about 7.62. So from then on the typical score is about 18.3 x H.

Effect of small tile clearing (D-38): almost none on scores, so the table and the booster prices stand.

- Each time H doubles to a new value, the tiles of the old window floor clear. Their value is H / 1024 each.
- A board typically holds a handful of them, say up to 10, so at most about 10 x H / 1024, roughly H / 100, of value is removed.
- That value would have earned about H / 100 x 7.62, roughly 0.08 x H, in later merges.
- Going from H / 2 to H earns about 18.3 x H / 2, roughly 9.2 x H. So the loss is under 1 percent of income.

The real effect is on survival: stray small tiles no longer clog the board, so long runs last longer. If playtests show runs that practically never end, raise the costs in section 18.

| H | m | log2(H / m) | Typical score |
|---|---|---|---|
| 32 | 5.2 | 2.62 | 2.4 x 32 x 2.62 = 201, about 200 |
| 256 | 5.2 | 5.62 | 2.4 x 256 x 5.62 = 3,453, about 3,500 |
| 1024 | 5.2 | 7.62 | 2.4 x 1,024 x 7.62 = 18,727, about 19,000 |
| 4096 | 20.8 | 7.62 | 2.4 x 4,096 x 7.62 = 74,908, about 75,000 |
| 131072 | 665.6 | 7.62 | 2.4 x 131,072 x 7.62 = 2,397,045, about 2,400,000 |
| 1048576 | 5,324.8 | 7.62 | 2.4 x 1,048,576 x 7.62 = 19,176,358, about 19,000,000 |
| 2^56 (64Q) | 2.6 x 2^47 | 7.62 | 18.3 x 2^56, about 1.3 x 10^18 (shown about 1,318,653,970B) |

The model has no upper limit: every doubling of H takes about the same number of moves and doubles the typical score. That is why the 64 bit limit of the old D-37 was reached in real play (D-37).

**Real data point (Bart, 2026-10-21).** When Bart's run reached H = 2^56, his score was 9,221,253,119,629,040,934, about 128 x H, about 7 times the model's 18.3 x H. His highest tile went from 2^17 to 2^56 in about a week. One run is not enough to retune, but it suggests the model underestimates late scores, so late booster prices weigh less than section 13.2 says (a Hammer was 0.8 percent of his score, not 5.5). This is a suggestion for Bart to look at after more play, not a change.

Income per move in the late game: going from H to 2H adds about 18.3 x H to the score. It needs about 2.4 x H of new value from spawns (2H more on the board, plus the rounding loss), which is about 2.4 x 197 = 473 new tiles. If chains average about 3.5 tiles, each move spawns about 2.5 tiles, so that takes about 190 moves. Income is then about 18.3 x H / 190, roughly H / 10 per move. That gives the "average moves of income" column in section 13.2: Hammer, Swap and Shuffle (B = H) about 10 moves, Double about 20, Undo about 5.

Early in a run H is small, so each move earns more compared with H, and boosters cost only 2 to 3 moves of income at H = 256. That is deliberate: new players get to try boosters.

Playtest check for Phase 4: note the score and H at a few points in a few runs. If score divided by H is far from these numbers, retune the cost values in section 18.

### 17.1 Version 2: the chain bonus and chain stars (2026-12-05)

The same kind of estimate as above, not playtest data (assumption A-2). It uses the length mix of the model (average 3.5 tiles) with a plausible spread, so the numbers can be checked and changed.

**Income from the bonus (D-48).**

Two players, each with a mix of chain lengths. The mixes are guesses (the least certain numbers in this document). Average length: casual 3.35 tiles, planner 3.9 tiles (the model's 3.5 sits between).

| Chain length | Casual: share of moves | Casual: share of points | Planner: share of moves | Planner: share of points | Average bonus share of the class |
|---|---|---|---|---|---|
| 2 to 3 tiles | 69 percent | 51 percent | 55 percent | 35 percent | 0 |
| 4 to 7 tiles | 29 percent | 43 percent | 38 percent | 49 percent | 12.4 percent (10 length, plus about 6 variety on the 40 percent of these chains that hold 3 or more values) |
| 8 to 11 tiles | 1.6 percent | 4 percent | 5.5 percent | 13 percent | 21.6 percent (16 plus 8 variety on 70 percent) |
| 12 or more tiles | 0.4 percent | 2 percent | 1.2 percent | 4 percent | 29.5 percent (21 plus 10 on 85 percent) |

Casual: 0.43 x 12.4 + 0.04 x 21.6 + 0.02 x 29.5 = 5.3 + 0.9 + 0.6 = about 7, so the bonus adds **about 7 percent** to income. Planner: 0.49 x 12.4 + 0.13 x 21.6 + 0.04 x 29.5 = 6.1 + 2.8 + 1.2 = about 10, so **about 10 percent**. The most any chain can add is 50 percent, on a chain of 40 tiles holding 9 or more values, which no real board can build. A 20 tile chain holding 4 values adds 34 percent (CB8).

**Do the booster prices still hold?** Yes. The typical score rises by the same share, and the prices are tied to H (D-20):

| Player | Typical score vs section 17 | Hammer as a share of score (was 5.5 percent) | Hammer in moves of income (was about 10) |
|---|---|---|---|
| Casual | 107 percent | 5.1 percent | about 9.3 |
| Plans for long chains | 110 percent | 5.0 percent | about 9.1 |

Prices stay as they are. Bart's own real run was already about 7 times the model's score (section 17), so late prices were light before this change and are lighter now. Nothing is changed here; that is Bart's to look at after more play.

**Income from chain stars and free boosters (D-50).** A free booster is worth about 10 moves of income as a Hammer, Swap or Shuffle (section 13.9).

| Player | Chains of 8 or more tiles | Free boosters from chain stars (one per 3) | Chains of 16 or more | Value of both, as a share of income |
|---|---|---|---|---|
| Casual | 2 moves in 100 (1 in 50) | 1 per 150 moves: 10 / 150 = 7 percent | 1 move in 500 | about 9 percent in all (7 and 2) |
| Plans for long chains | 6.7 moves in 100 (1 in 15) | 1 per 45 moves: 10 / 45 = 22 percent | 1 move in 120 | about 30 percent in all (22 and 8) |

So for a casual player free boosters stay a small extra. For a player who builds long chains on purpose, free boosters become frequent: that is the reward Bart asked for ("when a player does well the system rewards him"), and it costs nothing for a player who does not play that way. Together with the bonus, the planner gains about 40 percent in income and booster value. It does not break the economy, because a free booster only saves a price (a few percent of a score), and it can only be earned by chains that take skill. But it is the first thing to check in playtest:

- Count chains of 8 or more per 100 moves. If a good player makes more than 7, free boosters from chain stars are worth more than a fifth of income.
- The three knobs, all in section 18, are STAR_CHAIN_LENGTH (8), STARS_PER_FREE_BOOSTER (3) and FREE_BOOSTER_CHAIN_LENGTH (16). Raising any of them makes free boosters rarer. They are Bart's choices (8 and 16), so I changed none.

**Undo and the new rewards.** Section 11.8 stops farming. With Undo costing half of B plus the chain's points, replaying a chain for a better spawn costs about 5 moves of income each time, as before.

**Challenges** have no boosters and no stars, so none of this applies there. Their points use the same bonus (D-53).

## 18. Tunable values

Developers read every constant from this table. Bart can rebalance by changing values here. Keep every cost a power of two times B, so every cost stays a power of two and uses the tile label format.

| Name | Value | Meaning | Section |
|---|---|---|---|
| BOARD_COLUMNS | 5 | Board width in cells | 5 |
| BOARD_ROWS | 8 | Board height in cells | 5 |
| MIN_CHAIN_LENGTH | 2 | Fewest tiles a committed chain can have | 6 |
| JOIN_RADIUS | 0.42 | Hit radius around a tile center, as a share of the tile pitch | 6.4 |
| SPAWN_WINDOW_SIZE | 4 | Number of values that can spawn at once | 9.1 |
| SPAWN_WEIGHTS | 40, 30, 20, 10 | Weights from the smallest window value to the largest (they total 100) | 9.1 |
| SPAWN_TOP_MIN | 16 | The window's top value is never below this | 9.1 |
| SPAWN_TOP_DIVISOR | 64 | The window's top value is H divided by this, when that is above SPAWN_TOP_MIN | 9.1 |
| START_BOARD_MAX_ATTEMPTS | 100 | Starting board draws before the fallback | 10 |
| SHUFFLE_MAX_ATTEMPTS | 100 | Shuffle arrangements before the fallback | 13.5 |
| COST_BASIS_MIN | 128 | B is the larger of H and this | 13.2 |
| COST_HAMMER | B | Hammer cost | 13.2 |
| COST_SWAP | B | Swap cost | 13.2 |
| COST_SHUFFLE | B | Shuffle cost | 13.2 |
| COST_DOUBLE | 2 x B | Double cost | 13.2 |
| COST_UNDO | B / 2 | Undo cost | 13.2 |
| UNDO_DEPTH | 1 | Chains Undo can go back | 13.7 |
| LABEL_FULL_MAX | 1024 (exponent 10) | Largest value shown as a full number | 14.1 |
| LABEL_STEP | 1024 | Size of each suffix step on tiles | 14.1 |
| LABEL_SUFFIXES | K, M, B, T, Q | Named suffixes for 1 to 5 steps, shared by tiles and scores | 14.1, 14.2 |
| LABEL_LETTERS | a b c d e f g h i j k m n p q r s t u v w x y z | The 24 letters of the two and three letter suffixes, in this order (no l, no o) | 14.1 |
| SCORE_FULL_MAX_DIGITS | 10 | Most digits a score shows; longer scores drop groups of three | 14.2 |
| MAX_EXPONENT | 65535 | No tile is ever above 2 to this power (the tile ceiling) | 5, D-37 |
| MAX_SCORE_BITS | 65600 | The score is always below 2 to this power (the score ceiling) | 5, D-37 |
| SMALLEST_TILE_DP | 56 | Smallest tile size on 18:9 phones (360 x 720 dp) and taller. 16:9 phones get smaller tiles (assumption A-1) | 2, 14.1 |
| MIN_LABEL_DIGIT_HEIGHT_DP | 12 | Smallest digit height on a tile label with no letter or one capital suffix (up to 512Q) at SMALLEST_TILE_DP. On smaller tiles, the same share of the tile side as on the skin's own full spec tile (DESIGN_SYSTEM.md 2.4) | 14.1 |
| MIN_LOWERCASE_LABEL_DIGIT_SHARE | 15 percent | Smallest digit height on a label with lowercase letters (1aa and after), as a share of the tile side, on every screen shape | 14.1 |
| SCORE_MIN_CHARACTERS | 16 | Characters a score display must fit without clipping: 10 digits, 3 commas and a suffix of up to 3 letters (was 13 before 2026-10-21) | 14.2 |
| SOUND_DEFAULT | On | Sound setting on first launch | 15.1, 16 |
| STARS_PER_FREE_BOOSTER | 3 | Stars needed for each free booster (D-45 stars and chain stars count alike) | 13.9 |
| CHAIN_BONUS_STEP_TILES | 4 | Tiles per step of the chain bonus: step = tiles divided by this, rounded down | 11.6 |
| LENGTH_BONUS_PERCENT | steps 0 to 10: 0, 10, 16, 20, 23, 26, 28, 30, 32, 33, 35 | Length share of the bonus, in percent of the sum. A step above 10 uses the last value | 11.6 |
| VARIETY_MIN_VALUES | 3 | Fewest different values that earn the variety share | 11.6 |
| VARIETY_BONUS_PERCENT | values 3 to 9: 5, 8, 10, 12, 13, 14, 15 (9 or more: 15; below 3: 0) | Variety share of the bonus, in percent of the sum | 11.6 |
| BONUS_ROUNDING | nearest, halves up | bonus = (sum x share + 50) divided by 100, whole number division | 11.6 |
| STAR_CHAIN_LENGTH | 8 | Tiles a chain needs to earn a chain star (Bart, 2026-12-05) | 11.8 |
| FREE_BOOSTER_CHAIN_LENGTH | 16 | Tiles a chain needs to also earn a chain free booster (Bart, 2026-12-05) | 11.8 |
| CHAIN_STARS_MAX | 1,000,000 | Most chain stars a run can hold. Bounds a tampered save only | 11.8, 15.1 |
| HIGH_SCORE_ROWS | 10 | Rows in the high score list | 11.9 |
| HIGH_SCORE_MIN_SCORE | 1 | Lowest peak score that can enter the list | 11.9 |
| CHALLENGE_COUNT | 30 | Challenges on the map (Bart): 10 of 3 moves, 10 of 5, 10 of 10 | 22 |
| CHALLENGE_MOVES | 3, 5, 10 | The move limits a challenge may have | 22.1 |
| CHALLENGE_COLUMNS | 5 | Columns of a challenge board (the same as BOARD_COLUMNS) | 22.1 |
| CHALLENGE_ROWS | 5 or 6 for the 30 stops (4 to 8 allowed by the rules model) | Rows of a challenge board | 22.1, 22.3 |
| NEXT_TILES_SHOWN | 3 | Next tiles shown above each column | 22.1 |
| QUEUE_MIN_LENGTH, QUEUE_MAX_LENGTH | 6, 30 | Length of each column's queue in the 30 challenges | 22.1 |
| MAP_OPEN_AHEAD | 3 | A stop is open when at most this many unbeaten stops come before it | 22.4 |
| DATE_MIN_YEAR, DATE_MAX_YEAR | 2000, 9999 | Years a saved high score date may have | 15.1 |

D-48 to D-57 add the constants from CHAIN_BONUS_STEP_TILES down. The tables LENGTH_BONUS_PERCENT and VARIETY_BONUS_PERCENT may be changed by Bart. Keep both non decreasing (a longer chain or more values never earns a smaller share), keep the length share at 0 below step 1, and keep the largest total share (length plus variety) at or below 50 percent. The ceiling reasoning of D-37 (no chain pays 2^65537 or more) relies on the bonus being at most half the sum. If the tables are raised past that, MAX_SCORE_BITS must be rechecked. The challenge criteria of section 22.3 (shares, thresholds) are tunable by the designer, not by developers.

D-38 to D-43 add no new constants. Small tile clearing uses the window floor, which comes from SPAWN_TOP_MIN, SPAWN_TOP_DIVISOR and SPAWN_WINDOW_SIZE. Changing those moves the clear too. D-45 adds none either: the star count is how many times the window floor of the run highest tile has doubled above the floor of an empty board (2 with these values), so it moves with the same three constants. D-46 adds STARS_PER_FREE_BOOSTER.

The rules already require every tile to be a power of two of 2 or more (section 5), so the spawn constants must keep every window value one. SPAWN_TOP_MIN and SPAWN_TOP_DIVISOR must stay powers of two, and SPAWN_TOP_MIN at least 2 to the power SPAWN_WINDOW_SIZE (16 with these values), so the smallest window value is at least 2. The star count (D-45) relies on this too.

MAX_EXPONENT and MAX_SCORE_BITS (2026-10-21) exist only to bound tampered saves (D-37). MAX_SCORE_BITS must stay at least MAX_EXPONENT + 2. Then, when the score blocks every pair, the score is at least 2^MAX_SCORE_BITS minus 2^(MAX_EXPONENT + 1), which covers the largest cost, 2^(MAX_EXPONENT + 1), so every booster is affordable (D-37). The real values leave 65 bits. Tests may lower both to reach the ceiling quickly (TH4, AT-168), as long as MAX_EXPONENT stays above the exponent of SPAWN_TOP_MIN.

## 19. Acceptance tests

Each test gives the setup, the action and the exact expected result. The Type says who runs it:

- **Unit**: the core logic or boosters developer builds the state directly in the rules model and turns the test into a unit test. QA checks the test exists and passes.
- **Play**: QA walks it in the running game (editor or phone).
- **Both**: a unit test for the rule, plus a QA check of what the player sees.

"Scripted spawn" means the test replaces the random draws with listed values, in fill order (9.3). A test that says "seeds 1 to N" repeats with each seed. Unless a test says otherwise, there is no Undo snapshot, Best Score is 0, Best Tile is 0, and the run highest tile equals the setup board's highest tile. The stars follow from the run highest tile (D-45), and every free booster those stars have earned counts as already used, so none is held at the start (D-46). A test that holds free boosters says so. Version 2 (2026-12-05): unless a test says otherwise, a run state also has 0 chain stars, 0 chain free boosters and a peak score equal to the score (D-50, 11.9), and a snapshot has no star or free booster grant. The points a chain scores are its sum plus the chain bonus (D-48). Tests written before version 2 were updated where a chain of 4 or more tiles changes their numbers (AT-17, AT-20, AT-25, AT-26, AT-79, AT-81, AT-100, AT-170).

Some setups hold tiles below the window floor (for example Board D with a 4096 in it). Real play cannot reach such boards after D-38, but they isolate one rule. Small tile clearing only runs when a move raises the floor (D-38), so those tiles stay unless the test's own move raises it. Where a move does raise it, the expected result includes the clear. The hooks these tests need from the rules model are listed in section 20.

### 19.0 Test boards

**Board D** (no valid move, H = 16). Rows 0 to 7, columns 0 to 4:

```
row 0:   2   4   2   4   2
row 1:   8  16   8  16   8
row 2:   2   4   2   4   2
row 3:   8  16   8  16   8
row 4:   2   4   2   4   2
row 5:   8  16   8  16   8
row 6:   2   4   2   4   2
row 7:   8  16   8  16   8
```

Cells with equal values are always an even number of columns and an even number of rows apart, so they never touch.

**Board D1024**: Board D with (2,0) = 1024. Still no valid move. H = 1024, so B = 1024 and the costs are Hammer 1,024, Swap 1,024, Shuffle 1,024, Double 2,048, Undo 512.

**Board P** (the example board of section 6.6, H = 32):

```
row 0:   2   4   2   4   2
row 1:   8  16   8  16   8
row 2:   2   4   2   4   2
row 3:   8  16   8  16   8
row 4:   2   4   2   4   2
row 5:   8   4   8  16   8
row 6:   2   2   2   4   2
row 7:   8   8  32   8   8
```

**Board E** (no valid move, H = 32, no 2s):

```
row 0:   4  16   4  16   4
row 1:   8  32   8  32   8
row 2:   4  16   4  16   4
row 3:   8  32   8  32   8
row 4:   4  16   4  16   4
row 5:   8  32   8  32   8
row 6:   4  16   4  16   4
row 7:   8  32   8  32   8
```

**Board A4**: every cell is 4. **Board A2**: every cell is 2.

"Board D with (c,r) = v" means Board D with only the listed cells changed. The same goes for Boards E and P.

### 19.1 Board and starting board

**AT-01. Board size and starting values.** Type: Unit. Setup: new run, seed 1. Action: none. Expected: 40 tiles in 5 columns and 8 rows, every cell filled, every value is 2, 4, 8 or 16, score 0, Undo not usable.

**AT-02. Starting board always has a move.** Type: Unit. Setup: new runs with seeds 1 to 1,000. Action: none. Expected: every starting board has two touching tiles of equal value.

**AT-03. Starting board fallback.** Type: Unit. Setup: the starting board generator is forced to produce Board D on every attempt. Action: start a new run. Expected: exactly 100 attempts are made. The final board is Board D with (1,7) = 8. It has a valid move ((0,7) and (1,7)).

**AT-04. Starting value mix.** Type: Unit. Setup: 2,500 starting boards, seeds 1 to 2,500 (100,000 tiles). Action: count values. Expected: the shares of 2, 4, 8 and 16 are each within 1 percentage point of 40, 30, 20 and 10 percent.

**AT-05. Best Tile from the starting board.** Type: Unit. Setup: Best Score 0 and Best Tile 0. Action: start a new run. Expected: Best Tile equals the starting board's highest tile. Best Score is 0.

### 19.2 Making a chain

**AT-06. The first two tiles must be equal.** Type: Both. Setup: Board P, score 0. Action: drag from (1,6) (2) to (1,5) (4), then lift. Expected: the 4 does not join, the chain stays at 1 tile, no preview shows, and lifting cancels. Board, score and Undo state are unchanged, and the random generator was not used.

**AT-07. An equal second tile joins.** Type: Both. Setup: Board P. Action: drag (1,6) to (2,6). Expected: chain 2, 2. Preview 4.

**AT-08. A double joins from the third tile on.** Type: Both. Setup: AT-07 in progress. Action: move onto (3,6). Expected: chain 2, 2, 4. Preview 8.

**AT-09. More than double does not join.** Type: Both. Setup: AT-08 in progress. Action: move onto (2,7) (32). Expected: chain still 2, 2, 4. Preview 8.

**AT-10. Half does not join, diagonal does.** Type: Both. Setup: AT-08 in progress. Action: move onto (2,5) (8, diagonal from (3,6)), then onto (1,5) (4). Expected: (2,5) joins, chain 2, 2, 4, 8, preview 16. (1,5) does not join. Chain and preview unchanged.

**AT-11. All eight directions.** Type: Both. Setup: Board A4. Action: eight separate drags, each from (2,3) to one of (1,2), (2,2), (3,2), (1,3), (3,3), (1,4), (2,4), (3,4). Expected: in each drag the second tile joins and the preview shows 8.

**AT-12. Tiles that do not touch are refused.** Type: Unit. Setup: Board A4. Action: ask the rules model to commit [(2,3), (4,3)], then [(2,3), (2,5)], then [(0,0), (1,1), (3,3)]. Expected: all three are refused. Board and score unchanged.

**AT-13. Invalid chain lists are refused.** Type: Unit. Setup: Board A4 for the first two, Board P for the rest. Action: ask the rules model to commit each list: [(0,0), (1,0), (0,0)] (tile used twice); [(0,0)] (one tile); [(1,6), (1,5)] (2 then 4); [(1,6), (2,6), (2,7)] (2, 2, 32); [(1,6), (2,6), (3,6), (2,5), (1,5)] (8 then 4). Expected: every list is refused and nothing changes.

**AT-14. Backtracking shrinks the chain step by step.** Type: Both. Setup: Board P. Action: drag (1,6), (2,6), (3,6), (2,5), (3,5). Then move back onto (2,5), then (3,6), then (2,6), then (1,6), then lift. Expected: previews 4, 8, 16, 32 while building. After each backtrack: 4 tiles and preview 16; 3 tiles and preview 8; 2 tiles and preview 4; 1 tile and no preview. Lifting cancels. Nothing changes.

**AT-15. A backtracked tile can join again.** Type: Both. Setup: Board P, chain (1,6), (2,6), (3,6), (2,5), (3,5), then back onto (2,5). Action: move onto (3,5) again. Expected: (3,5) joins. Chain 2, 2, 4, 8, 16. Preview 32.

**AT-16. Other chain tiles are ignored.** Type: Both. Setup: Board P, chain (1,6), (2,6), (3,6), (2,5). Action: move onto (2,6). Expected: no change. Chain 2, 2, 4, 8. Preview 16.

**AT-17. Lifting commits.** Type: Both. Setup: Board P, score 1,000. Action: drag (1,6), (2,6), (3,6), (2,5), lift. Expected:
- Score 1,018 (sum 16 and chain bonus 2, D-48). The result 16 lands on (2,5) and falls to (2,6).
- Column 2, rows 1 to 7: 2, 8, 2, 8, 2, 16, 32.
- Cells (1,0), (2,0) and (3,0) hold new tiles from 2, 4, 8, 16.
- The Undo snapshot is Board P with 18 points (and no chain star, no chain free booster).
- Undo is usable at cost 64, because 1,018 minus 18 is 1,000, which is at least 64 (D-28).

**AT-18. Lifting off the board commits.** Type: Play. Setup: any board with two touching equal tiles. Action: drag across the pair, slide the finger off the board, lift. Expected: the chain commits.

**AT-19. Leaving the board keeps the chain.** Type: Play. Setup: any board with three tiles x, x, 2x that touch in that order. Action: drag x, x; slide off the board; come back onto the 2x tile; lift. Expected: the chain stays at 2 tiles while off the board, the 2x tile joins on return, and the 3 tile chain commits.

**AT-20. The path may cross itself.** Type: Both. Setup: Board A4, score 0. Action: drag (1,1), (2,2), (2,1), (1,2), lift. Expected: all four join (the moves (1,1) to (2,2) and (2,1) to (1,2) cross). Preview 16. Score 18 (sum 16 and chain bonus 2). The 16 stays on (1,2), because the cell below it is still full.

**AT-21. Hit radius.** Type: Both. Setup: tile pitch 60 dp, so the radius is 25.2 dp. Action: place the finger 20 dp right of a center, then 27 dp left of it, then 18 dp right and 18 dp down of it, then on the corner shared by four cells. Expected: over the tile; not over; not over; over no tile. Play check: on Board A4, swipe diagonally from (1,1) to (2,2) at normal speed ten times. (2,1) and (1,2) never join.

**AT-22. Only the first finger counts.** Type: Play. Setup: any board. Action: start a chain with one finger, touch the board with a second finger and move it over tiles. Expected: the second finger has no effect.

**AT-23. Booster taps are ignored during a drag.** Type: Play. Setup: score high enough for every booster. Action: while dragging a chain, tap Shuffle with another finger. Expected: nothing happens and nothing is charged.

**AT-24. A drag is cancelled by pause or focus loss.** Type: Play. Setup: a chain of 3 tiles in progress. Action: press the home button (or open pause), return. Expected: no chain in progress, board and score unchanged.

**AT-25. A chain can use the whole board.** Type: Unit. Setup: Board A2, score 0. Action: commit the snake path row 0 left to right, row 1 right to left, and so on to row 7 right to left (40 tiles, ending at (0,7)). Expected: score 108 (sum 80 and chain bonus 28, CB10). (0,7) = 64. The other 39 cells hold new tiles from 2, 4, 8, 16. The move result reports 1 chain star and 1 chain free booster earned (D-50).

### 19.3 Merge math

**AT-26. Rounding examples.** Type: Unit. Setup: for each row M1 to M10 of section 7.2, a board where that chain can be dragged. Action: commit it. Expected: the result as in the table, and the points as in the second table of 7.2, which adds the chain bonus (for example M2: result 4, points 6; M6: result 64, sum 88, bonus 13, points 101; M9: result 2048, sum 3,072, bonus 307, points 3,379). Updated on 2026-12-05 for D-48: before it, the points were the sums. M7 and M8 (8 or more tiles) also report 1 chain star earned.

**AT-27. Result facts.** Type: Unit. Setup: 10,000 random valid chains (seeds 1 to 10,000). Action: compute each result. Expected: every result is a power of two, never more than the sum, more than half the sum, and at least double the chain's last tile.

**AT-28. Large values stay exact.** Type: Unit. Setup: Board D with (0,7) = 2^60 and (1,7) = 2^60, score 0. Action: commit (0,7), (1,7). Expected: (1,7) = 2^61 exactly, score 2^61 exactly. No floating point rounding anywhere.

### 19.4 Resolving a chain

**AT-29. Gravity example G1.** Type: Unit. Setup: column 2 holds 4, 16, 2, 8, 8, 8, 32, 64 (rows 0 to 7). Action: commit (2,3), (2,4), (2,5). Expected: column 2 is new, new, 4, 16, 2, 16, 32, 64. Points 24.

**AT-30. Gravity example G2.** Type: Unit. Setup: column 0 holds 2, 4, 8, 16, 32, 8, 4, 4. Action: commit (0,7), (0,6), (0,5). Expected: column 0 is new, new, 2, 4, 8, 16, 32, 16. Points 16.

**AT-31. Gravity example G3.** Type: Unit. Setup: Board P with (1,6) = 2, (2,7) = 2 and (3,6) = 4, scripted spawn 8 then 16. Action: commit (1,6), (2,7), (3,6). Expected: (3,6) = 8. Column 1 rows 0 to 5 moved down one row, column 2 rows 0 to 6 moved down one row. (1,0) = 8 and (2,0) = 16. Column 3 unchanged apart from (3,6).

**AT-32. Fill order.** Type: Unit. Setup: a board whose empty cells after gravity are (3,0), (1,0) and (1,1). Scripted spawn 8, 2, 4. Action: run the spawn step. Expected: (1,0) = 8, (1,1) = 2, (3,0) = 4.

**AT-33. Records update in the same move.** Type: Unit. Setup: Board D with (0,7) = 1024 and (1,7) = 1024, score 0, Best Score 0, Best Tile 1024. Action: commit (0,7), (1,7). Expected: right after the commit, before any other move, Best Score is 2,048 and Best Tile is 2048.

### 19.5 Spawning

**AT-34. Spawn window by highest tile.** Type: Unit. Setup: boards whose highest tile is 2, 16, 1024, 2048, 4096, 131072 and 1048576, and an empty board. Action: ask for the spawn window. Expected, in the same order: 2, 4, 8, 16; 2, 4, 8, 16; 2, 4, 8, 16; 4, 8, 16, 32; 8, 16, 32, 64; 256, 512, 1024, 2048; 2048, 4096, 8192, 16384; and 2, 4, 8, 16 for the empty board.

**AT-35. Spawn weights.** Type: Unit. Setup: H = 1024. Action: (a) map the draw numbers 0, 39, 40, 69, 70, 89, 90 and 99 to values; (b) make 100,000 seeded draws. Expected: (a) 2, 2, 4, 4, 8, 8, 16, 16. (b) The shares of 2, 4, 8 and 16 are each within 1 percentage point of 40, 30, 20 and 10 percent.

**AT-36. A merge that raises H raises the window at once.** Type: Unit. Setup: Board D with (0,7) = 1024 and (1,7) = 1024. Seeds 1 to 200. Action: commit (0,7), (1,7). Expected: the floor rises from 2 to 4, so all twelve 2s of Board D clear (D-38). Thirteen cells refill (the twelve cleared cells and (0,7)). Every new tile is 4, 8, 16 or 32 every time, and no 2 is left on the board. (Updated at Hard Stop 1: before D-38 only one new tile was expected.)

**AT-37. A Hammer that lowers H lowers the window at once.** Type: Unit. Setup: Board D with (0,7) = 4096 and (4,7) = 1024, score 10,000, Best Tile 4096. Seeds 1 to 200. Action: Hammer on (0,7). Expected: score 5,904. The new tile at (0,0) is 2, 4, 8 or 16. Hammer now costs 1,024. Best Tile stays 4096.

**AT-38. Hammer lowers the floor, then a chain raises it again (example CL4).** Type: Unit. Rewritten at Hard Stop 1: the old test checked D-13, which D-38 replaced. Setup: Board E with (2,7) = 2048, (4,6) = 1024 and (4,7) = 1024. Score 10,000. Scripted spawn 2, then 8, 8. Action: Hammer on (2,7); then commit (4,6), (4,7). Expected:
- After the Hammer: score 7,952, H = 1024, (2,0) = 2, and nothing was cleared.
- After the chain: score 10,000, (4,7) = 2048, and the 2 on (2,0) was cleared. (2,0) = 8, (4,0) = 8, and no 2 is left on the board.

### 19.6 Score and records

**AT-39. Points are the sum, not the result.** Type: Unit. Setup: Board D with (1,0) = 2, so row 0 starts 2, 2, 2. Score 0. Action: commit (0,0), (1,0), (2,0). Expected: score 6. (2,0) = 4.

**AT-40. Boosters add no points.** Type: Unit. Setup: Board D1024, score 10,000. Action, in order: Hammer on (4,7); Swap (0,0) with (1,0); Double on (0,2); Shuffle. Expected: score after each step: 8,976; 7,952; 5,904; 4,880.

**AT-41. Best Score updates live and never drops.** Type: Both. Setup: Board D with (0,0) = 8, score 9,990, Best Score 10,000. Action: commit (0,0), (0,1) (8, 8), then Hammer on any tile. Expected: right after the commit, score and Best Score are both 10,006. After the Hammer (cost 128), score 9,878 and Best Score still 10,006.

**AT-42. Undo does not lower Best Score.** Type: Unit. Setup: the state right after the commit in AT-41 (score 10,006, Best Score 10,006). Action: Undo (cost 64). Expected: score 9,926. Best Score stays 10,006.

**AT-43. Best Tile counts Double and is not lowered by Hammer.** Type: Unit. Setup: Board D with (0,7) = 4096 and (1,7) = 4096, score 50,000, Best Tile 4096. Action: commit (0,7), (1,7); then Double on the 8192; then Hammer on the 16384. Expected: after the commit Best Tile 8192 and score 58,192. The 8192 is this run's third star, so one free booster is held (D-46). After Double (free): score 58,192, Best Tile 16384, no free booster held. After Hammer (cost 16,384): score 41,808, H is below 16384, Best Tile still 16384. (The commit and the Double each raise the floor and clear small tiles, D-38. That does not change these numbers.) Updated on 2026-10-13 for D-46: before it, the Double cost 16,384.

**AT-44. Records persist.** Type: Play. Setup: finish a run that set a new Best Score and Best Tile. Action: close the app fully, reopen it, then tap PLAY on the splash. Expected: the splash shows Best Score and Best Tile with the values from the finished run. PLAY starts a new run (no run is saved), and its Best Score and Best Tile are the same values.

### 19.7 Game over

**AT-45. Move check.** Type: Unit. Setup and expected, from section 12.1: Board D has no valid move. Board D with (2,0) = 4 has one. Board D with (1,1) = 2 has one. Board D with (0,0) = 8 has one. Board D with (0,0) = 4096 and (2,0) = 4096 has none.

**AT-46. A move that leaves no valid move opens the offer.** Type: Both. Setup: Board D with (0,0) = 4 and (1,0) = 2, score 5,000. Action: Swap (0,0) and (1,0). Expected: the board is now Board D, score 4,872, the no moves offer opens and dragging builds no chain.

**AT-47. What the offer shows.** Type: Both. Setup: Board D1024, score 5,000, an Undo snapshot worth 40 points whose board has a valid move. Action: run the move check. Expected: the offer opens. All five boosters are enabled with costs Hammer 1,024 (shown 1024), Swap 1,024, Shuffle 1,024, Double 2,048 (shown 2K), Undo 512. Shuffle is marked as suggested. End run is present. The board stays visible. In Play, the offer is still open after 60 seconds without input.

**AT-48. Shuffle rescues.** Type: Both. Setup: AT-47. Action: tap Shuffle. Expected: score 3,976. The board has a valid move. The offer closes and chains can be dragged.

**AT-49. Only Undo is usable.** Type: Both. Setup: Board D1024, score 600, an Undo snapshot worth 40 points whose board has a valid move. Action: open the offer, tap Undo. Expected: only Undo is enabled, and it is marked as the suggested rescue (D-42). After the tap, the board equals the snapshot board, score 48, and the offer closes.

**AT-50. Nothing usable ends the run at once.** Type: Both. Setup: Board D1024, score 300, an Undo snapshot worth 40 points. Action: run the move check. Expected: no offer. The run ends at once. The end of run screen shows final score 300, Best Score, Best Tile, this run's highest tile (1024) and New game. The saved run is deleted.

**AT-51. Cancelling targeting returns to the offer.** Type: Both. Setup: Board D1024, score 1,500, no snapshot. Action: open the offer, tap Hammer, tap Hammer again. Expected: before the taps, Hammer, Swap and Shuffle are enabled and Double and Undo disabled. After the second tap the offer is back and the score is still 1,500.

**AT-52. Swap rescues.** Type: Both. Setup: Board D1024 with (0,0) = 32 and (4,7) = 32, score 1,500. Action: from the offer, Swap (4,7) with (1,0). Expected: (1,0) = 32 and (4,7) = 4. Score 476. The board has a valid move and play goes on.

**AT-53. The offer repeats, then the run ends.** Type: Unit. Setup: Board D1024, score 1,500, no snapshot, scripted spawn 8. Action: Hammer on (4,7). Expected: column 4 reads 8, 2, 8, 2, 8, 2, 8, 2. Score 476. Still no valid move. Every cost is at least 512, so nothing is usable and the run ends at once with final score 476.

**AT-54. End run.** Type: Play. Setup: the offer is open with something usable. Action: tap End run. Expected: the end of run screen shows the final score, Best Score, Best Tile, this run's highest tile, New game and the button to the splash. Closing and reopening the app shows the splash, and PLAY starts a new run instead of resuming that one.

**AT-55. The offer survives a restart.** Type: Both. Setup: the offer is open. Action: close the app fully, reopen it and tap PLAY on the splash. Expected: same board and score, and the offer opens again.

### 19.8 Boosters: general rules

**AT-56. Cost table.** Type: Unit. Setup: boards with H = 16, 128, 256, 4096, 131072, 2^56 and 2^65535. Action: read B and every cost. Expected (the last two rows added on 2026-10-21; their costs show as 64Q, 64Q, 64Q, 128Q, 32Q and 32kiv, 32kiv, 32kiv, 64kiv, 16kiv):

| H | B | Hammer | Swap | Shuffle | Double | Undo |
|---|---|---|---|---|---|---|
| 16 | 128 | 128 | 128 | 128 | 256 | 64 |
| 128 | 128 | 128 | 128 | 128 | 256 | 64 |
| 256 | 256 | 256 | 256 | 256 | 512 | 128 |
| 4096 | 4096 | 4096 | 4096 | 4096 | 8192 | 2048 |
| 131072 | 131072 | 131072 | 131072 | 131072 | 262144 | 65536 |
| 2^56 | 2^56 | 2^56 | 2^56 | 2^56 | 2^57 | 2^55 |
| 2^65535 | 2^65535 | 2^65535 | 2^65535 | 2^65535 | 2^65536 | 2^65534 |

**AT-57. Unaffordable boosters are visibly disabled.** Type: Both. Setup: Board P, no snapshot. Board P has a valid move, so no offer opens and the bar can be tapped at every score. (Changed from Board D on 2026-10-13, QA Q1: on Board D the run ends at once at 127. The costs are the same.) Action: set the score to 127, then 128, then 256. Expected: at 127 all five are disabled and tapping them does nothing. At 128 Hammer, Swap and Shuffle are enabled, Double and Undo disabled. At 256 Double is enabled too. Undo stays disabled (no snapshot).

**AT-58. Spending down to exactly zero.** Type: Unit. Setup: Board D, score 128. Action: Hammer on any tile. Expected: score 0. All five boosters are now disabled.

**AT-59. The rules model refuses what is not usable.** Type: Unit. Setup: Board D, score 100, no snapshot. Action: call Hammer, Swap, Shuffle, Double and Undo on the rules model directly. Expected: every call is refused. Board, score and snapshot are unchanged and the random generator was not used.

**AT-60. Costs follow H at once.** Type: Unit. Setup: Board D with (0,7) = 1024 and (1,7) = 1024. Action: read the costs, commit (0,7), (1,7), read them again. Expected: before, Hammer 1,024 and Double 2,048. After, Hammer 2,048, Swap 2,048, Shuffle 2,048, Double 4,096, Undo 1,024.

**AT-61. Entering and cancelling targeting charges nothing.** Type: Both. Setup: Board P, score 5,000. Action: tap Hammer, tap Hammer again, then drag (1,6) to (2,6). Expected: targeting turns on and off, the score stays 5,000, and the drag then builds the chain 2, 2 normally.

**AT-62. No chains while targeting.** Type: Both. Setup: Board P, score 5,000, Double active. Action: drag from (1,6) to (2,6) and lift. Expected: no chain, no preview, nothing doubled, nothing charged. Double is still active.

**AT-63. Switching boosters.** Type: Both. Setup: Board P, score 5,000. Action: tap Hammer, then Double, then Shuffle. Expected: after Double, Double is active, Hammer is not, score 5,000. After Shuffle, Double is no longer active, the board is shuffled and the score is 4,872.

**AT-64. Back cancels targeting.** Type: Play. Setup: Swap active with one tile selected. Action: press the Android back button once. Expected: targeting ends, nothing is charged, and the game stays on the board (no pause, no exit).

**AT-65. Targeting is not saved.** Type: Both. Setup: Swap active with (0,0) selected, score 5,000. Action: close the app fully, reopen it and tap PLAY on the splash. Expected: no booster active, no tile selected, score 5,000.

**AT-66. Taps elsewhere do nothing while targeting.** Type: Play. Setup: Hammer active. Action: tap the score area and other empty screen space. Expected: Hammer stays active and nothing is charged.

### 19.9 Each booster

**AT-67. Hammer.** Type: Unit. Setup: Board D with (2,0) = 1024 and column 3 set to 2, 8, 4, 16, 64, 8, 32, 2 (rows 0 to 7). Score 3,000. Scripted spawn 4. Action: Hammer on (3,4). Expected: column 3 reads 4, 2, 8, 4, 16, 8, 32, 2. Score 1,976. No other column changed. The Undo snapshot (none) is unchanged.

**AT-68. Swap.** Type: Both. Setup: Board D with (2,0) = 2048 and (0,0) = 32. Score 10,000. Action: tap Swap, tap (0,0), tap (4,7). Expected: (0,0) = 8 and (4,7) = 32. Every other cell unchanged, no new tiles. Score 7,952.

**AT-69. Swap ignores equal values and can deselect.** Type: Both. Setup: Board D with (0,0) = 32 and (4,7) = 32. Score 5,000. Action: tap Swap, tap (0,0), tap (4,7), tap (0,0), tap Swap. Expected: tapping (4,7) does nothing and (0,0) stays selected. Tapping (0,0) again deselects it. Tapping Swap ends targeting. Board unchanged, score 5,000 throughout.

**AT-70. Shuffle keeps the values and leaves a move.** Type: Unit. Setup: Board D1024, score 5,000. Seeds 1 to 1,000. Action: Shuffle. Expected: the sorted list of the 40 values is unchanged, the board has a valid move, and the score is 3,976.

**AT-71. Shuffle with only one equal pair.** Type: Unit. Setup: a board holding 2, 4, 8 and so on up to 2^39 (39 tiles) plus a second 2. Score 2^41. Seeds 1 to 1,000. Action: Shuffle. Expected: the two 2s touch every time. Score 2^41 minus 2^39.

**AT-72. Shuffle fallback.** Type: Unit. Setup: Board D, score 1,000. Every arrangement is forced to come out as Board D. Action: Shuffle. Expected: exactly 100 arrangements are tried. The final board is Board D with (1,0) = 2 and (2,0) = 4. It has a valid move. Score 872.

**AT-73. Shuffle with no equal pair.** Type: Unit. Setup: a board holding 2, 4, 8 and so on up to 2^40 (40 different values). Score 2^41. Action: Shuffle. Expected: score 2^40, the same 40 values in new places, no valid move, and the no moves offer opens.

**AT-74. Double makes a pair.** Type: Both. Setup: Board D with (2,0) = 4096 and (0,0) = 32. Score 30,000. Action: Double on (1,1) (16). Expected: (1,1) = 32. Score 21,808. The board has a valid move ((0,0) and (1,1)).

**AT-75. Double on the highest tile.** Type: Unit. Setup: as AT-74, Best Tile 4096. Action: Double on (2,0). Expected:
- The tile becomes 8192. Score 21,808 (the cost was read before the effect).
- The floor rises from 8 to 16, so all 30 tiles of value 2, 4 and 8 clear (D-38). Column 2 below the 8192 is now empty, so the 8192 falls to (2,7).
- The 30 cells refill from 16, 32, 64, 128.
- Hammer now costs 8,192. Best Tile 8192.
- The 8192 is this run's third star (D-45), so one free booster is now held and every booster reads Free (D-46). The Double itself was paid.

(Updated at Hard Stop 1: before D-38 the tile stayed on (2,0). Updated on 2026-10-13 with the star and free booster line.)

**AT-76. Undo after a chain.** Type: Both. Setup: Board D with (2,0) = 512, (1,7) = 8 and (2,7) = 16. Score 1,000. Action: commit (0,7), (1,7), (2,7) (8, 8, 16), then Undo. Expected: after the commit, score 1,032 and Undo enabled at cost 256. After Undo, the board equals the setup board exactly, score 744, and Undo is disabled.

**AT-77. Undo after a chain and a Hammer.** Type: Unit. Setup: as AT-76. Action: commit the same chain, Hammer on (4,0), Undo. Expected: after the Hammer, score 520 and Undo enabled. After Undo, the board equals the setup board (the hammered tile is back) and the score is 232.

**AT-78. Undo is one step and needs a chain.** Type: Unit. Setup: a new run with seed 1, then set the score to 1,000 (TH1), so the score is never what blocks Undo. Action: check Undo; commit any two tile chain; Undo; check Undo; commit another chain; check Undo. Expected:
- Undo is disabled at the start, because there is no snapshot.
- After the two tile chain, Undo is accepted at cost 64. A two tile chain on a starting board makes at most 32, so B is 128. The score becomes 936.
- Undo is disabled right after the Undo, because there is no snapshot.
- Undo is enabled again after the next chain.

**AT-79. Undo affordability uses the score without the chain's points.** Type: Unit. Setup: Board D with (0,7) = 2, (1,7) = 2, (2,7) = 4, (3,7) = 8, (4,7) = 16, (4,6) = 32, (3,6) = 32. Score 30. Action: commit that path in that order, then call Undo on the rules model. Expected: after the commit, score 145 (sum 96 and chain bonus 19, so 115 points), H = 64, Undo cost 64, Undo disabled (145 minus 115 is 30). The call is refused and the score stays 145. (Updated on 2026-12-05 for D-48: the score was 126.)

**AT-80. Undo cost comes from the current board, and records stay.** Type: Unit. Setup: Board D with (0,7) = 1024 and (1,7) = 1024. Score 20,000. Best Tile 1024. Action: commit (0,7), (1,7), then Undo. Expected: after the commit, score 22,048 and Undo cost 1,024. After Undo, the board equals the setup board (including the twelve 2s the chain cleared, D-39), score 18,976, Best Tile 2048 and Best Score 22,048.

**AT-81. Undo after a Shuffle.** Type: Unit. Setup: Board D with (2,0) = 1024 and (1,7) = 8, so row 7 reads 8, 8, 8, 16, 8. Score 5,000. Action: commit (0,7), (1,7), (2,7), (3,7) (8, 8, 8, 16, sum 40, bonus 4, worth 44), Shuffle, Undo. Expected: after the commit 5,044, after Shuffle 4,020, after Undo the board equals the setup board (unshuffled) and the score is 3,464. (Updated on 2026-12-05 for D-48: the chain was worth 40, giving 5,040 and 4,016, and the same final score.)

**AT-82. Undo does not rewind the random generator.** Type: Unit. Setup: AT-76 with seed 7, just before the Undo. Action: record the generator state, Undo, read the state again. Expected: the two states are equal.

**AT-83. The Undo snapshot survives a restart.** Type: Both. Setup: right after a chain, Undo enabled. Action: close the app fully, reopen, tap PLAY on the splash, Undo. Expected: Undo is enabled with the same cost as before closing, and Undo gives the board from before that chain and the expected score.

### 19.10 Score never below zero

**AT-84. Random play never goes below zero.** Type: Unit. Setup: seeds 1 to 20, a new run each. Action: 10,000 random actions per run: valid chain commits, and calls to all five boosters with random targets whether or not they are usable. Expected: the score is never below zero. Every refused call changed nothing, free boosters included. Every accepted booster lowered the score by exactly its charge: its cost, or 0 when it used a free booster (Undo: by the chain's points plus its charge). Free boosters held never go below zero. (Updated on 2026-10-13 for D-46.)

### 19.11 Number display

**AT-85. Tile labels.** Type: Unit. Action: format every value in the examples table of section 14.1 (by exponent, TH17). Expected: exactly the labels listed (for example 1024 gives "1024", 2048 gives "2K", 131072 gives "128K", 1048576 gives "1M", 2^40 gives "1T", 2^50 gives "1Q", 2^56 gives "64Q"). Updated on 2026-10-21: 2^50 gave "1024T" before.

**AT-86. Label lengths.** Type: Unit. Rewritten on 2026-10-21. Action: format every exponent from 1 to 65536. Expected:
- Exponents 1 to 59: 4 characters or fewer.
- 60 to 5819: 3 to 5 characters, ending in exactly two lowercase letters. 5 characters exactly when the exponent ends in 7, 8 or 9 (128, 256, 512).
- 5820 to 65536: 4 to 6 characters, ending in exactly three lowercase letters.
- No label contains "l" or "o".

**AT-87. Labels are readable on the smallest tile.** Type: Play. Setup: a test board holding 1024, 512K, 128K, 64Q, 512aa and 512aaa tiles (the last three added on 2026-10-21), shown on (a) a 360 x 720 dp portrait screen and (b) a 360 x 640 dp portrait screen with on-screen buttons (phone or emulator). Action: look at the board in every skin. Expected:
- Both screens: every label sits fully inside its tile with no clipping. 512aa and 512aaa show their letters in lowercase, as written here, and their digits are at least 15 percent of the tile side tall.
- (a) Tiles are at least 56 dp wide. The digits of 1024, 512K, 128K and 64Q are at least 12 dp tall.
- (b) The digits of 1024, 512K, 128K and 64Q are at least the same share of the tile side as on that skin's full spec tile (DESIGN_SYSTEM.md 2.4).

(Updated on 2026-10-21: the 15 percent floor for lowercase labels, and the 16:9 share read from the skin's own full spec tile instead of a fixed 12 / 56.)

**AT-88. Score format.** Type: Both. Rewritten on 2026-10-21. Action: format 0, 999, 1000, 75000, 1234567 and 9999999999; then show, on a 360 dp wide screen in every skin, a score of 9,999,999,999 (13 characters), then 9,999,999,999,999 (shown 9,999,999,999K, 14 characters), then a score of 28 nines (shown 9,999,999,999aa, 15 characters), then a score of 1,756 nines (shown 9,999,999,999aaa, 16 characters), as the HUD score, the Best Score on the splash and the end of run final score. Expected: "0", "999", "1,000", "75,000", "1,234,567", "9,999,999,999". Every long score shows exactly as given with no clipping.

**AT-89. Costs, preview and Best Tile use tile labels.** Type: Both. Action: drag the chain 512, 512, 1024, 1024; view the booster bar with H = 131072; view a Best Tile of 16384. Expected: preview "2K". Undo shows "64K", Double "256K", Hammer "128K". Best Tile shows "16K".

**AT-90. Preview life cycle.** Type: Both. Setup: a board where chain M8 (2, 2, 4, 4, 4, 8, 8, 16) can be dragged. Action: drag it one tile at a time, backtrack off the 16, lift. Expected previews: none, 4, 8, 8, 16, 16, 32, 32, then 32 after the backtrack. No preview after the lift.

### 19.12 Saving and flow

**AT-91. Resume after the app is killed.** Type: Play. Setup: a run in progress right after a chain, with Undo enabled (score minus that chain's points is at least the Undo cost, D-28). Note the board, score, Best Score, Best Tile, run highest tile and Undo cost. Action: swipe the app away from recent apps, reopen it, check the splash, tap PLAY. Expected: the splash shows first, with the same Best Score and Best Tile. After PLAY: the same board and score, the same records, the same run highest tile, Undo enabled at the same cost.

**AT-92. Killed during an animation.** Type: Play. Setup: a run in progress. Action: commit a long chain and kill the app before its animation ends. Reopen and tap PLAY on the splash. Expected: the chain's result and points are there.

**AT-93. Killed during a drag.** Type: Play. Setup: a 3 tile chain being dragged. Action: kill the app while the finger is still down. Reopen and tap PLAY on the splash. Expected: no chain was committed. Board and score are as before the drag.

**AT-94. Settings persist and sound starts on.** Type: Play. Setup: a fresh install. Action: check the sound setting; turn sound off and pick a different skin; close the app fully and reopen. Expected: sound is on at first launch. After reopening, sound is off and the chosen skin is shown.

**AT-95. A broken saved run is discarded.** Type: Unit (TH18, save format of docs/ARCHITECTURE.md section 10: tile values as exponents, scores and points as digit strings). Setup: a valid profile file with records `"best_score": "5000"` and `"best_tile": 9` (Best Score 5,000, Best Tile 512), plus a valid run file, with no temp file and no last good copy beside it (AT-154 covers those). First load that valid run file unchanged as a control. Then, in turn, replace the run file with a copy of it that has exactly one of these faults:
- (a) `"cells"` holds 39 exponents.
- (b) One cell exponent is 1.5.
- (c) One cell exponent is 0.
- (d) One cell exponent is 65536 (above MAX_EXPONENT). Changed on 2026-10-21: it was 63, which is now a valid tile (AT-169).
- (e) `"score": "-1"`.
- (f) `"score": "12a"`.
- (g) `"score": "007"`.
- (h) `"run_highest": 9` while the cells include exponent 10 (a 1024).
- (i) A snapshot with 40 valid exponents and `"points": "2"`.
- (j) `"columns": 6`.
- (k) The file is larger than 64 KB.
- (l) The file is malformed JSON, for example cut off part way through.

Action: load each file.

Expected:
- The control loads and equals the saved run exactly.
- Each faulty file is refused: the run loader returns no run, and nothing crashes or shows a raw error.
- The run is discarded, because no other copy exists. In the App the splash shows as usual and PLAY starts a new run (D-47, 15.1 LG4). With a valid last good copy beside the faulty file, PLAY continues that copy instead (AT-154).
- Every time, the profile is untouched: Best Score 5,000 and Best Tile 512 are kept.

**AT-96. New game asks first.** Type: Play. Setup: a run in progress. Action: choose New game, cancel; choose New game, confirm. Expected: after cancel the run is unchanged. After confirm a new run starts with score 0 and Undo disabled, and Best Score still holds the old run's highest score.

**AT-97. One move at a time.** Type: Play. Setup: a run in progress. Action: commit a chain and, while its animation plays, try to drag another chain and tap a booster. Expected: both are ignored. Once the animation ends, both work.

**AT-98. Click sound triggers.** Type: Both (unit test by counting calls to the audio service). Action: (a) drag 2, 2, 4, backtrack off the 4, move onto the 4 again, lift; (b) touch one tile and lift; (c) use Shuffle; (d) repeat (a) with sound off. Expected: (a) 5 clicks; (b) 1 click; (c) none; (d) none.

### 19.13 Added after Hard Stop 1

**AT-99. Clearing creates the only valid move (example CL1).** Type: Unit. Setup: Board E with (0,3) = 2, (4,6) = 1024 and (4,7) = 1024. Score 10,000. Scripted spawn 8, 8. Action: commit (4,6), (4,7). Expected:
- Score 12,048. The cleared 2 adds nothing.
- (4,7) = 2048. The rules model reports exactly one cleared tile: (0,3), value 2.
- Column 0 reads 8, 4, 8, 4, 4, 8, 4, 8. Column 4 reads 8, 4, 8, 4, 8, 4, 8, 2048.
- The only valid move is (0,3) with (0,4). No offer opens.
- Best Tile and the run highest tile are 2048.

**AT-100. Two values clear at once (example CL3).** Type: Unit. Setup: Board D with (0,7), (1,7), (2,7) and (3,7) all 1024. Score 0. Seeds 1 to 200. Action: commit (0,7), (1,7), (2,7), (3,7). Expected:
- Score 4,506 (sum 4,096 and chain bonus 410), and (3,7) = 4096. (Updated on 2026-12-05 for D-48: the score was 4,096.)
- The rules model reports 20 cleared tiles: twelve 2s and eight 4s.
- 23 new tiles, each 8, 16, 32 or 64. No tile below 8 is left on the board.

**AT-101. A Double clears small tiles and rescues (example CL2).** Type: Both. Setup: Board E with (0,3) = 2 and (2,0) = 1024. Score 5,000. Scripted spawn 8. The no moves offer is open. In the App the spawn is random, so the new tile on (0,0) may not be 8. Everything else below still holds. Action: Double on (2,0). Expected:
- Score 2,952. (2,0) = 2048, and the 2 on (0,3) was cleared.
- (0,0) = 8, and (0,3) and (0,4) are both 4.
- The board has a valid move and the offer closes.

**AT-102. Undo brings cleared tiles back (example CL5).** Type: Unit. Setup: the state right after AT-99. Action: Undo. Expected: Undo cost 1,024. The board equals the AT-99 setup, including the 2 on (0,3) and both 1024s. Score 8,976. Best Tile and the run highest tile stay 2048.

**AT-103. Only a raised floor clears.** Type: Unit. Setup: Board E with (0,3) = 2 and (2,0) = 2048. Real play cannot reach this board: the 2 is below the floor of 4. Score 20,000. Scripted spawn 4. Action, in order: Hammer on (4,7); Swap (0,0) with (1,0); Double on (0,0); Shuffle. Expected: score after each step: 17,952; 15,904; 11,808; 9,760. After every step exactly one 2 is still on the board, and the rules model reports no cleared tiles.

**AT-104. The player sees the clear.** Type: Play. Setup: a real run where H is 1024 and the board holds some 2s. Action: make the first 2048. Expected: the 2s clear as part of that move's animation. The player is shown that 2s were cleared and no longer appear. No 2 spawns afterwards while H stays 2048 or more.

**AT-105. Joinable highlight examples.** Type: Both. Setup: Board P. Action: build HL1 to HL6 of section 6.7 in order, then HL7 as a separate drag. Expected: at each step exactly the cells listed in the 6.7 table are highlighted, and no others.

**AT-106. The highlight always matches joining.** Type: Unit. Setup: seeds 1 to 100. Each seed gives a random board from the starting window and a random drag of up to 15 finger moves onto touching cells, including backtracks. Expected, at every step:
- The highlighted set equals the set of tiles the joining rule (6.1) would accept.
- A move onto a highlighted tile adds it.
- A move onto any other tile that is not the previous chain tile leaves the chain unchanged.
- The previous chain tile is never highlighted.

**AT-107. No highlight outside a drag.** Type: Play. Action: look at the board before touching it, after lifting a chain, with Hammer in targeting mode, and with the no moves offer open. Expected: no joinable highlight in any of these.

**AT-108. This run's highest tile.** Type: Unit. Setup: Board D with (0,7) = 1024 and (1,7) = 1024. Score 50,000. Best Tile 8192. Run highest tile 1024. Action, in order: commit (0,7), (1,7); Double on (1,7); Hammer on (1,7); Undo; then start a new run. Expected:

| After | Score | Run highest tile | Best Tile |
|---|---|---|---|
| The commit | 52,048 | 2048 | 8192 |
| Double (cost 4,096) | 47,952 | 4096 | 8192 |
| Hammer (cost 4,096) | 43,856 | 4096 | 8192 |
| Undo (cost 64: B is 128 because only tiles up to 64 remain) | 41,744 | 4096 | 8192 |
| New run | 0 | The new starting board's highest tile (16 at most) | 8192 |

**AT-109. The suggested rescue (D-42).** Type: Unit. Setup: Board D1024 in each case below. Action: open the offer. Expected:
- (a) Score 5,000, snapshot worth 40: Shuffle is marked.
- (b) Score 600, snapshot worth 40: Undo is marked.
- (c) Score 1,500, no snapshot: Shuffle is marked.
- (d) Constants overridden for the test to COST_SHUFFLE = 4 x B and COST_UNDO = 4 x B; score 1,500, snapshot worth 40: Hammer and Swap are usable, Shuffle, Double and Undo are not, and nothing is marked.

**AT-110. Hammer and Double act on one tap.** Type: Both. Setup: Board P, score 5,000. Action:
- (a) Tap Hammer, put a finger down on (2,7) and hold.
- (b) Lift on (2,7).
- (c) Tap Double, put a finger down on (0,0), slide to (1,0), lift.

Expected:
- (a) Nothing is charged and the board is unchanged. (2,7) may show press feedback.
- (b) Hammer applies at once, with no confirm step: (2,7) is removed, score 4,872, targeting ends.
- (c) Nothing is doubled or charged, and Double stays active.

**AT-111. Swap selects on its first tap and acts on its second.** Type: Both. Setup: Board P, score 5,000. Action: tap Swap, tap (0,0), then tap (2,7). Expected: after the first tile tap, (0,0) is selected and nothing is charged. On the second tap the swap applies at once: (0,0) = 32, (2,7) = 2, score 4,872, targeting ends.

### 19.14 Added on 2026-10-13

Play setups that need stars or free boosters can use a run file written by hand in the save format (docs/ARCHITECTURE.md section 10), or a run played that far.

**INFO guide (D-44, rewritten on 2026-10-14; it replaces How to play)**

**AT-112. INFO opens from the splash.** Type: Play. Setup: the splash, with a saved run (a run in progress, then the app closed fully and reopened). Note Best Score and Best Tile. Action: tap INFO; scroll to the end; press Android back. Open INFO again and close it with its own close control. Then tap PLAY. Expected:
- The screen opens titled "Info" with sections IN1 to IN23 of section 21.2 in order (IN17 added on 2026-10-21, IN18 to IN23 on 2026-12-05), every title and text exactly as written there.
- Both back and the close control return to the splash, not to the board. Best Score and Best Tile are unchanged.
- PLAY opens the saved run unchanged.

**AT-113. INFO opens from Pause and leaves the run untouched.** Type: Play. Setup: a run in progress right after a chain, with Undo enabled. Note the board, score, stars, free boosters held and Undo cost. Action: open Pause, tap Info, press back, then tap Resume. Expected:
- Pause has an Info button and no How to play button. No screen anywhere in the app has a How to play button.
- INFO opens from Pause. Back returns to Pause, not to the board.
- After Resume the board, score, stars, free boosters held and Undo cost are exactly as noted.

**AT-114. INFO never opens by itself.** Type: Play. Setup: a fresh install. Action: launch the app; tap PLAY; play until the run ends; tap New game; play a few moves; close the app fully, reopen it and tap PLAY. Expected: INFO never appears unless its button is tapped.

**AT-115. Real tiles in the current skin, and the screen fits.** Type: Play. Setup: 360 x 720 dp and 360 x 640 dp portrait screens. Action: for each skin (Gumdrop, Slate, Nova), select it in Settings, then open INFO from the splash and from Pause, and scroll from the top to the end. Expected:
- The rows IN1 (2, 2, 4 then 8), IN2 (2, 2, 2 then 4), IN6 (1024, 1024 then 2K), IN12 (8 then 16) and IN18 (4, 4, 4, 4 then 16) are drawn by that skin's own tile component, with its colors and font. The labels read "1024" and "2K".
- The result tile in each row is set apart from the tiles before it.
- Titles and text use that skin's fonts, colors and casing.
- The guide scrolls from IN1 to the end of IN23. Nothing is clipped on either screen.
- Tapping or dragging the example tiles does nothing.

**AT-116. The INFO content checks out.** Type: Unit. Setup: the content the screen shows (TH21). Action: read it, and check each example row on the rules model. Expected:
- The screen title is "Info". 23 sections (IN17 added on 2026-10-21, IN18 to IN23 on 2026-12-05), titles and texts exactly as in section 21.2. Each title is 1 to 4 words. Each text is 1 to 3 sentences and at most 40 words.
- Each chain row, laid out as touching cells on a test board, is a valid chain (D-04), and its result tile equals the merge result (TH15): 2, 2, 4 gives 8; 2, 2, 2 gives 4; 1024, 1024 gives 2048; 4, 4, 4, 4 gives 16.
- The IN12 row: Double on a test board tile of 8 (TH11) makes 16, its result tile.
- Each label equals NumberFormat's tile label (TH17): "1024" and "2K".

**Stars (D-45)**

**AT-117. Star count and free boosters earned.** Type: Unit. Setup: run states with the run highest tile 16, 1024, 2048, 4096, 8192, 65536, 131072, 1048576, 2^56, 2^62 and 2^65535. Action: read the stars and free boosters earned (TH3). Expected, in the same order: stars 0, 0, 1, 2, 3, 6, 7, 10, 46, 52, 65525; free boosters earned 0, 0, 0, 0, 1, 2, 2, 3, 15, 17, 21841. The 2^56 case is Bart's run of 2026-10-21. The 131072 case is Bart's phone run: 7 stars, 2 free boosters earned.

**AT-118. The first 2K earns a star (example SC2).** Type: Unit. Setup: as AT-99. Action: commit (4,6), (4,7). Expected: everything in AT-99, plus: stars 0 before and 1 after. The move result reports 1 star earned and 0 free boosters earned.

**AT-119. Two stars in one move (example SC3).** Type: Unit. Setup: as AT-100. Action: commit (0,7), (1,7), (2,7), (3,7). Expected: everything in AT-100, plus: stars 0 before and 2 after. The move result reports 2 stars earned. The notice values (TH12) are 2 and 4.

**AT-120. Hammer, then a chain back to the same level, earns no star (examples SC4 and SC5).** Type: Both. Setup: as AT-38 (run highest tile 2048, so 1 star). In the App the spawn is random, so the new tile on (2,0) after the Hammer may not be a 2. If it is not, place a 2 on the board after the Hammer, for example on (0,3), so the chain has a 2 to clear. Action: as AT-38. Expected: everything in AT-38, plus:
- After the Hammer: 1 star, 0 earned. No notice.
- After the chain: 1 star, 0 earned. The move result still reports the 2 on (2,0) as cleared, and the notice values are 2.
- Play: the clear notice shows "No more 2s" with no star. The HUD star count stays at 1.

**AT-121. Undo keeps the star, and the same chain again earns none (example SC6).** Type: Unit. Setup: as AT-80. Action: commit (0,7), (1,7); Undo; commit (0,7), (1,7) again. Expected:
- After the first commit: 1 star, 1 earned, score 22,048.
- After Undo: still 1 star, score 18,976. The run highest tile stays 2048.
- After the second commit: score 21,024, still 1 star, 0 earned. The twelve 2s are cleared again.

**AT-122. A Double that raises the floor earns a star (example SC8).** Type: Unit. Setup: as AT-101. Action: Double on (2,0). Expected: everything in AT-101, plus: stars 0 before and 1 after, and the move result reports 1 star earned.

**AT-123. A floor rise that removes no tile still earns its star (example SC7).** Type: Both. Setup: Board E with (4,6) = 1024 and (4,7) = 1024. Score 10,000. Scripted spawn 4. In the App the spawn is random, so the new tile on (4,0) may not be 4. Then the board may have no valid move and the no moves offer may open. The Play check is only the clear notice. Action: commit (4,6), (4,7). Expected:
- Score 12,048. (4,7) = 2048. (4,0) = 4, so (4,0) and (4,1) are both 4 and the board has a valid move.
- The window floor rose from 2 to 4. The move result reports no cleared tiles, 1 star earned and notice values 2.
- Stars 1.
- Play: the clear notice shows "No more 2s" with one star, although no tile cleared.

**AT-124. A new highest tile below 2K earns no star (example SC9).** Type: Unit. Setup: Board D with (0,7) = 512 and (1,7) = 512. Score 0. Action: commit (0,7), (1,7). Expected: score 1,024 and (1,7) = 1024. The run highest tile is 1024, the floor stays 2, nothing is cleared, and the move result reports 0 stars earned. Stars 0.

**AT-125. The starting board and a loaded run earn no star (examples SC1 and SC10).** Type: Unit. Setup and action: (a) start new runs with seeds 1 to 100. (b) Load a saved run (TH18) with a valid board, run highest tile 131072 and 1 free booster used. Expected: (a) every new run has 0 stars and 0 free boosters. (b) The loaded run has 7 stars and 1 free booster held. The load reports no star earned and nothing that would show a clear notice.

**AT-126. The player sees the star.** Type: Play. Setup: a real run where H is 1024, with the score high enough to Undo after the next chain. Action: make the first 2048; then use Undo; then make the same chain again. Expected:
- The first chain: the clear notice shows with one star, and the HUD star count reads 1 no later than when the board can be played again.
- After Undo the HUD still reads 1.
- The chain again: the notice shows with no star, and the count stays 1.
- In every skin the star count is visible on the play screen. Nothing about the stars holds input or plays a sound.

**Free boosters (D-46)**

**AT-127. The third star earns a free booster (example FB1).** Type: Both. Setup: Board D with (0,7) = 4096 and (1,7) = 4096. Score 50,000. Run highest tile 4096 (2 stars). Action: commit (0,7), (1,7). Expected:
- Score 58,192. 3 stars. The move result reports 1 free booster earned. 1 free booster held.
- Every booster status shows it as free (TH3), with its cost unchanged: Hammer 8,192, Double 16,384, Undo 4,096. All five are usable, Undo because a snapshot exists and 58,192 minus 8,192 is at least 0.
- Play: every booster on the bar reads Free, and the number of free boosters held is shown.

**AT-128. The next booster is free, automatically, one at a time (example FB2).** Type: Unit. Setup: the state right after AT-127. Action: Hammer on (4,0); then Hammer on (4,0) again. Expected: the first Hammer is accepted, charges 0 and is reported as using a free booster. Score 58,192, 0 free boosters held, every booster no longer free. The second Hammer charges 8,192: score 50,000.

**AT-129. A free booster makes an unaffordable booster usable (example FB3).** Type: Both. Setup: Board P. Score 0. Run highest tile 8192. Free boosters used 0, so 1 held. No snapshot. Action: read the booster statuses; then Double on (0,0). Expected:
- Before: Hammer, Swap, Shuffle and Double are usable and free. Undo is free but not usable (no snapshot).
- After: (0,0) = 4, score 0, 0 free boosters held. All five boosters are disabled (score 0, cheapest cost 64).
- Play: before the Double all five read Free and only Undo looks disabled. After it they all read their costs and look disabled.

**AT-130. A free Undo still follows D-28 (example FB4).** Type: Unit. Setup: Board D with (2,0) = 4096, (1,7) = 8 and (2,7) = 16. Score 8,160. Run highest tile 4096. Action: commit (0,7), (1,7), (2,7); Double on (2,0); then call Undo on the rules model. Expected:
- After the commit: score 8,192.
- After the Double (cost 8,192): score 0, 3 stars, 1 free booster held.
- Undo is not usable (cannot afford: 0 minus 32 is below 0) and the call is refused. Score 0, board unchanged, still 1 free booster held.
- Hammer, Swap, Shuffle and Double are usable.

**AT-131. Cancelling targeting keeps the free booster (example FB5).** Type: Both. Setup: Board P. Score 5,000. Run highest tile 8192. Free boosters used 0, so 1 held. Action: tap Hammer, tap Hammer; tap Swap, tap (0,0), tap (0,0), tap Swap; tap Double, tap Hammer, press back; tap Double, open Pause, resume; then tap Shuffle. Expected:
- Through every cancel, deselect, switch and the pause: still 1 free booster held, score 5,000, all five read Free.
- The Shuffle is free: score 5,000, 0 held. Hammer costs 128 again.

**AT-132. A free booster used on Undo stays used (example FB6).** Type: Unit. Setup: the state right after AT-127. Action: Undo; then commit (0,7), (1,7) again. Expected:
- Undo is accepted, charges 0 and uses the free booster. The board equals the AT-127 setup and the score is 50,000. Still 3 stars (the run highest tile stays 8192). 0 free boosters held.
- After the second commit: score 58,192, 3 stars, 0 stars and 0 free boosters earned, 0 held.

**AT-133. Two free boosters held (example FB7).** Type: Unit. Setup: Board D with (0,7) = 32768 and (1,7) = 32768. Score 1,000,000. Run highest tile 32768 (5 stars). Free boosters used 0, so 1 held. Action: commit (0,7), (1,7); Shuffle; Double on any tile that is not the 65536; Hammer on any tile that is not the 65536. Expected:

| After | Score | Stars | Free boosters held |
|---|---|---|---|
| The commit | 1,065,536 | 6 | 2 |
| Shuffle (free) | 1,065,536 | 6 | 1 |
| Double (free) | 1,065,536 | 6 | 0 |
| Hammer (cost 65,536) | 1,000,000 | 6 | 0 |

**AT-134. A Double that earns a free booster is itself paid (example FB9).** Type: Unit. Setup: as AT-75. Action: Double on (2,0); then Shuffle. Expected: after the Double, score 21,808, 3 stars and 1 free booster held. The Shuffle charges 0: score 21,808, 0 held.

**AT-135. The out of moves offer with a free booster (example FB8).** Type: Both. Setup: Board D1024. Score 0. No snapshot. Run highest tile 8192. (a) Free boosters used 0, so 1 held. (b) Free boosters used 1, so none held. Action: run the move check; in (a) then tap Shuffle. Expected:
- (a) The offer opens. Hammer, Swap, Shuffle and Double are usable and read Free. Undo is disabled. Shuffle is marked as the suggested rescue, and the buy button reads "Shuffle for free". After the tap: score 0, the board has a valid move, 0 free boosters held, and the offer closes.
- (b) Nothing is usable, so the run ends at once with final score 0, as in AT-50.

**AT-136. A free booster never touches score or Best Score (example FB10).** Type: Unit. Setup: Board D with (2,0) = 8192. Score 1,000. Best Score 1,000. Best Tile 8192. Run highest tile 8192. Free boosters used 0, so 1 held. Action: Double on (2,0). Expected: the Double charges 0. Score 1,000 and Best Score 1,000. The tile becomes 16384, so Best Tile and the run highest tile are 16384 and the stars 4. 0 free boosters held.

**AT-137. Unused free boosters end with the run (example FB11).** Type: Both. Setup: Board D1024. Score 5,000. Run highest tile 8192. Free boosters used 0, so 1 held. The offer is open. Action: tap End run, then New game. Expected: the end of run screen shows this run's highest tile 8K. The new run has 0 stars and 0 free boosters held, and its boosters show costs (Hammer 128), not Free.

**AT-138. Stars and free boosters survive a restart.** Type: Both. Setup: (Unit) a run state with a valid board, run highest tile 131072 and 1 free booster used. (Play) a run with at least 3 stars and 1 free booster held. Action: (Unit) save it and load it again (TH18). (Play) note the stars, close the app fully, reopen it and tap PLAY on the splash, then use any booster. Expected: (Unit) the loaded state equals the saved one: 7 stars, 1 free booster held. (Play) the run reopens with the same stars and every booster still reads Free. The booster used next charges nothing.

**AT-139. Checking the saved count of free boosters used.** Type: Unit (TH18, save format of docs/ARCHITECTURE.md section 10). Setup: a valid run file with run highest tile 131072 (exponent 17, so 2 free boosters earned) and a valid profile. Action: load copies with free boosters used set to (a) 0, (b) 2, (c) 3, (d) minus 1, (e) 1.5, (f) the text "1", and (g) a copy with no such entry at all. Expected:
- (a) and (b) load, with 2 and 0 free boosters held.
- (c) to (f) are refused as in AT-95: the run is discarded, nothing crashes, and the profile is untouched.
- (g) loads as 0 used, so 2 free boosters held (section 15.1).

**About screen (no D number)**

**AT-140. About opens from Settings and back closes it.** Type: Play. Setup: Settings open, once from the splash and once from Pause. (About also opens straight from the splash: AT-151.) Action: tap About, press Android back; tap About again, use its own close control. Then open About, open a license row, press back; open the row again and use the license view's close control. Expected: About opens from Settings. Back and the close control each return to Settings, which is still open. A second back closes Settings as before. From a license view, back and its close control each return to About. It works in every skin.

**AT-141. About shows what it is and who made it.** Type: Both. Setup: none. Action: open About in each skin, and compare it with the Settings version line. Expected (copy from DESIGN_SYSTEM.md 7.10 and 7.13):
- The brand block shows the wordmark "SumUp", "Version {version}", "Made by Bart Basi" and "Copyright 2026 Play, Inc.".
- The version is the same as on the Settings version line. When no version is set, both leave it out.
- "Copyright 2026 Play, Inc." reads exactly so in every skin, never cased (Slate included), and is visible in the first screenful without scrolling.
- The sections "What it is", "Offline, no data" and "Licenses" follow, with their copy. The second says the game works fully offline and collects no data. The Licenses section ends in three rows: SumUp, Godot Engine and Outfit font.
- About also holds the support block and its Buy me a coffee button (section 15.5, AT-155 and AT-156).
- Unit (TH22): the About text contains "Copyright 2026 Play, Inc." exactly, does not contain "Copyright 2026 Bart Basi", and its version equals the project's version setting.

**AT-142. Every license can be read in full.** Type: Both. Setup: none. Action: from About, open each license row in turn: "SumUp license", "Godot Engine" and "Outfit font". Scroll each from its first line to its last. Expected:
- Unit: each view's text equals its sources with whitespace normalized, in both the view and the source:
  - every run of spaces and line breaks inside a paragraph counts as one space;
  - blank lines mark the paragraph breaks;
  - spaces at the start and end of a paragraph do not count;
  - a rule line splits paragraphs too. A rule line is three or more of one character (`-`, `=` or `*`) and nothing else but spaces. The view draws it as the skin's divider (DESIGN_SYSTEM.md 10.5). It is not a paragraph, and the comparison leaves it out;
  - the headings and the "Copyright" and "License:" labels the view adds (DESIGN_SYSTEM.md 7.10) are left out of the comparison.
  Nothing else may differ, not one character.
- The sources, in order:
  - SumUp license: the NOTICE file, then the unchanged COPYING file (GNU GPL version 3), both as shipped in the package.
  - Godot Engine: the engine's license text; every entry of its copyright info, with each part's copyright lines and license name; and every entry of its license info, with its full text.
  - Outfit font: the shipped OFL.txt.
- Unit, completeness: each view has the same number of paragraphs as its sources, and its first and last paragraphs equal theirs. Both sides are split by the same rules above, blank lines and rule lines alike, and rule lines are not counted, so the counts still match.
- Play: on a 360 x 640 dp screen each view scrolls from its first line to its last, which is visible. No line is clipped or cut short.

**The ceiling (SEC-01, D-37; rewritten on 2026-10-21)**

Until 2026-10-21 these two tests used 2^62 tiles, the old 64 bit edge. Two touching 2^62 tiles are now an ordinary move (AT-161), so both tests moved to the new tile ceiling, 2^65535. The principle they test is unchanged.

**AT-143. Two touching ceiling tiles do not block the run.** Type: Unit. Setup: Board D with (0,7) = 2^65535 and (1,7) = 2^65535 (cells 35 and 36 at exponent 65535). Score 0. Run highest tile 2^65535, so 65,525 stars and 21,841 free boosters earned. No snapshot.

(a) All 21,841 free boosters used, so none held. Action: read the valid move check (TH13) and the joinable cells for the chain [(0,7)] (TH14); commit [(0,7), (1,7)]; run the move check. Expected:
- No valid move. (1,7) is not joinable.
- The commit is refused and changes nothing.
- Nothing is usable: Hammer, Swap and Shuffle cost 2^65535 and Double 2^65536, all above the score of 0, and Undo has no snapshot.
- The run ends at once with final score 0. It does not stay in play.

(b) 21,840 free boosters used, so 1 held. Action: run the move check; Double on (0,7); Double on (2,7). Expected:
- The offer opens. Hammer, Swap, Shuffle and Double are usable and free, Undo is not, and Shuffle is marked.
- Double on (0,7) is refused as a bad target (2^65535 cannot double). Nothing changes and 1 free booster is still held.
- Double on (2,7) is accepted and charges 0. (2,7) = 16, which touches (3,7) = 16, so the board has a valid move and play goes on. 0 held.

(c) Board D with (0,7) = 2^65534 and (1,7) = 2^65534 instead, score 0, run highest tile 2^65534, all free boosters earned used. Action: read the joinable cells for [(0,7)]; commit [(0,7), (1,7)]. Expected: (1,7) is joinable. The commit is accepted: (1,7) = 2^65535, labelled "32kiv", score exactly 2^65534 + 2^65534 = 2^65535. The floor rises and every tile below 2^65526 clears (D-38), which does not change these numbers. 1 star earned.

**AT-144. An all ceiling board cannot loop, and a huge score never blocks real play.** Type: Unit. Setup: all 40 cells 2^65535. Run highest tile 2^65535. No snapshot. Scripted spawn 2^65526 (the window floor at this H).

(a) Score 0. 21,840 free boosters used, so 1 held. Action: run the move check; call Swap on (0,0) and (1,0), Shuffle, and Double on (0,0) on the rules model; then Hammer on (0,0). Expected:
- No valid move. The offer opens with only Hammer usable, and free. Swap and Shuffle are not usable (every tile is equal), Double is not (no tile below 2^65535) and Undo is not (no snapshot). Nothing is marked. End run is offered.
- The Swap, Shuffle and Double calls are refused and change nothing. 1 free booster is still held.
- The Hammer is accepted and charges 0: (0,0) = 2^65526, score 0, 0 held.
- Still no valid move and nothing usable, so the run ends at once.

(b) Score 2^65600 minus 1, the largest score allowed. All free boosters used, none held. Action: run the move check; Hammer on (0,0); run the move check; Hammer on (1,0). Expected:
- The offer opens with only Hammer usable (cost 2^65535). Swap and Shuffle are not usable (every tile is equal), Double is not (no target), and Undo is not.
- After the first Hammer: score 2^65600 minus 1 minus 2^65535, (0,0) = 2^65526. Still no valid move. The offer opens again, now with Hammer, Swap, Shuffle and Double usable (two values on the board, and 2^65526 is a Double target), and Shuffle marked.
- After the second Hammer: score 2^65600 minus 1 minus 2^65536. (1,0) = 2^65526, touching (0,0) = 2^65526. That pair fits (its 2^65527 points keep the score below 2^65600), so the board has a valid move, the offer closes and play goes on.

**From QA's Phase 6 report (2026-10-13)**

**AT-145. New best survives a restart (QA6-03).** Type: Both. Setup: a profile with Best Score 5,000, and a saved run file: Board D1024, score 5,000, no snapshot, Best Score when the run began 4,000. So this run raised the record from 4,000 to 5,000 before the app closed. Action: open the app and tap PLAY on the splash (the run resumes and the offer opens, because Board D1024 has no valid move), then tap End run. Repeat with two changed copies of the run file: (b) Best Score when the run began 5,000; (c) no starting Best Score in the file at all, as saved before this rule. Expected:
- (a) The end of run screen shows the New best badge.
- (b) No badge: the run only equalled the record.
- (c) No badge, the old behaviour (section 15.1).
- Unit: the same three files through TH18 and the session give a run summary with New best true, false and false.
- Play, in a real run as well: set a new Best Score, use a booster so the score drops below it, close the app fully, reopen it and tap PLAY on the splash, then play to the out of moves offer without passing the Best Score again and tap End run. The badge shows.

**AT-146. A kill right after the lift never shows an unsaved move (QA6-06).** Type: Both. Setup: a run in progress. Action:
- Unit (TH23): hold back the save writer, commit a chain, check the view, then release the writer.
- Play: 20 times, commit a chain and hard kill the process in the first frame after the lift (as QA's r_f), and also inside the save request (as r_g). Capture the last frame shown before each kill, then reopen and tap PLAY on the splash.

Expected:
- Unit: while the save is held back, the board view has not started the move. The board, score and booster bar are as at the lift. Once the save finishes, the move's animation starts.
- Play: each reopen gives one of two results. Either the run from before the move, and the captured frame shows nothing of the move: no merged tile, no score change, no clear and no spawn. Or the run after the move, with its result and points. A result that was on screen is never missing after reopening.

### 19.15 Added on 2026-10-14: the splash screen (D-47)

AT-147 to AT-153 cover the App's flow, so they are Play tests. AT-154 (added after QA's SPL-01) is a Unit test of which saved copy loads. Unit tests for the rules underneath (loading, validation, a new run) already exist: AT-01, AT-95, AT-138, AT-139.

**AT-147. The splash shows at every launch.** Type: Play. Setup and action, in turn: (a) a fresh install, launch the app. (b) A run in progress: close the app fully and reopen it. (c) A run in progress: swipe the app away from recent apps and reopen it. (d) A run in progress with the no moves offer open: close the app fully and reopen it. Expected, every time:
- The splash shows, not the board.
- It holds the Settings gear, Best Score, Best Tile (once one exists) and five buttons in this order: PLAY, CHALLENGES, HIGH SCORES, INFO, ABOUT (three before version 2, D-56).
- It holds no New game and no Continue, and PLAY reads the same in (a) as in (b) to (d).
- In (a) Best Score is 0. In (b) to (d) Best Score and Best Tile equal the values before closing.
- It stays until a button is tapped. Leave it for 60 seconds: nothing changes.

**AT-148. PLAY with no saved run starts a new run.** Type: Play. Setup: (a) a fresh install, on the splash. (b) A run that has just ended, back on the splash through the end of run screen's button (AT-150). Action: tap PLAY. Expected: no confirmation. A new run opens: 40 tiles from 2, 4, 8 and 16, score 0, Undo disabled, 0 stars, no free boosters, every booster showing its cost. In (b) Best Score and Best Tile keep the old run's values.

**AT-149. PLAY continues the saved run exactly.** Type: Play. Setup: a run in progress right after a chain, with Undo enabled, at least 3 stars and 1 free booster held. Note the board, score, Best Score, Best Tile, run highest tile, stars, free boosters held and Undo cost. Action: close the app fully, reopen it, tap PLAY. Expected: no confirmation. The board, score, records, stars, free boosters held (every booster reads Free) and Undo cost are exactly as noted. Undo gives the board from before the last chain.

**AT-150. The end of run screen leads to the splash.** Type: Play. Setup: a run with the no moves offer open and something usable. Action: tap End run; on the end of run screen check the buttons; tap the button that goes to the splash (suggested label "Home"); then tap PLAY. Expected:
- The end of run screen shows New game and the splash button. It has no Main menu button.
- The splash shows, with Best Score and Best Tile including this run.
- PLAY starts a new run with no confirmation, as in AT-148.
- Repeat with New game on the end of run screen instead: a new run starts at once with no confirmation, without the splash.

**AT-151. INFO, ABOUT and Settings open over the splash and return to it.** Type: Play. Setup: the splash with a saved run. Note Best Score, Best Tile and the skin. Action, in order:
- (a) Tap INFO, press back.
- (b) Tap ABOUT, press back. Tap ABOUT, use its close control.
- (c) Tap ABOUT, open the "SumUp license" row, press back, press back.
- (d) Tap the Settings gear, tap About, press back, press back.
- (e) Tap PLAY.

Expected:
- (a) INFO opens and back returns to the splash.
- (b) About opens straight from the splash, with the same content as from Settings (AT-141). Back and the close control each return to the splash.
- (c) The license view closes to About, then About closes to the splash.
- (d) About opens from Settings and back returns to Settings. The second back closes Settings to the splash.
- (e) The saved run opens unchanged. Best Score, Best Tile and the skin are unchanged throughout.
- It works the same in every skin.

**AT-152. Back on the splash quits and keeps the run.** Type: Play. Setup: a run in progress; close the app fully and reopen it, so the splash shows. Action: press Android back. Reopen the app and tap PLAY. Expected: the first back closes the app (no dialog, no board). On reopening the splash shows again, and PLAY opens the same run unchanged. Also: with Settings open over the splash, the first back closes Settings and the app stays open.

**AT-153. Coming back from the background does not show the splash.** Type: Play. Setup and action, in turn: (a) a run in progress with no drag: press home, wait 10 seconds, return to the app from recent apps. (b) A run in progress with Swap active and one tile selected: the same. (c) INFO open over the splash: the same. Expected:
- (a) The play screen as it was. No splash.
- (b) The play screen. Targeting is cancelled and nothing was charged (13.1). No splash.
- (c) INFO is still open over the splash.
- If the system ended the app while it was in the background (for example under memory pressure), the return is a launch and the splash shows (D-47). QA notes which case happened.

**AT-154. A damaged run file with a valid last good copy continues that copy (SPL-01, examples LG1 to LG3).** Type: Unit (TH18, SaveService on a temp folder, save format of docs/ARCHITECTURE.md section 10). Setup: a valid profile with Best Score 20,000. Save run state A (score 19,000), then run state B (score 20,000, one chain later), so the main run file holds B and the last good copy holds A. Then cut the main run file off part way. No temp file. Action and expected:
- (a) Load the run. It returns state A, equal to it in every field. The damaged main file is deleted, nothing crashes, and the profile is untouched: Best Score 20,000. In the App, PLAY on the splash continues the run at score 19,000.
- (b) Same setup, but the last good copy is cut off part way too. Load the run. It returns no run, both damaged copies are deleted, and the profile is untouched. In the App, PLAY starts a new run.
- (c) Same setup as (a), plus a valid temp file holding state B. Load the run. It returns state B: the temp wins.

### 19.16 Added on 2026-10-17: Buy me a coffee and the copyright line (section 15.5)

The attribution itself is tested in AT-141 (now "Copyright 2026 Play, Inc.") and the NOTICE text in AT-142.

**AT-155. Where the button shows, in every skin.** Type: Both. Updated on 2026-10-21 for the play screen button. Setup: 360 x 640 dp and 360 x 720 dp portrait screens, plus the phone shapes DESIGN_SYSTEM.md 7.15 lists (Bart's Fold5 cover and inner screens included). Action: for each skin (Gumdrop, Slate, Nova), select it in Settings, go to the splash, then open About from the splash and from Settings, and scroll About to the end. Then start or continue a run and look at the play screen; then in turn open the out of moves offer, Pause, Settings and About from Pause, Hammer targeting, the new game confirmation and the end of run screen. Expected:
- The splash shows PLAY, CHALLENGES, HIGH SCORES, INFO and ABOUT in that order (version 2, D-56), then a "Buy me a coffee" button below them at the bottom. It is fully visible without scrolling and not clipped, on the 360 x 640 dp screen too.
- About shows the support block with its "Buy me a coffee" button, whether opened from the splash or from Settings.
- "Copyright 2026 Play, Inc." is still in About's first screenful without scrolling.
- On the plain play screen, the button is shown exactly where DESIGN_SYSTEM.md 7.15 says for that skin and screen shape, and is not shown where it says there is no room. Where shown, it does not cover, overlap, move or shrink the board, the HUD or the booster bar: they are in the same place and size as with the button left out.
- On the play screen it is hidden while the out of moves offer, Pause, anything opened from Pause, targeting, the new game confirmation or the end of run screen is open, and tapping where it was does nothing. It shows again when each closes back to the plain play screen.
- Pause shows one "Buy me a coffee" row, in every skin, on every screen shape, and the play screen button is hidden behind it.
- The button appears nowhere else: not on the out of moves offer, on the end of run screen, in Settings itself or in INFO. Version 2: also not on the challenges map, the high score list, the challenge play screen or the challenge win and lose screens (AT-215).
- The button is drawn in the current skin's style in every case.
- Unit (UI test of the play screen): for each of the hiding states above, the button is hidden and ignores a press and release on its rect; with none open, it is visible where shown at all.

**AT-156. The About support text is exact.** Type: Both. Setup: none. Action: open About in each skin and read the support block. Expected:
- The text reads exactly: "SumUp is free, with no ads and no tracking, and it always will be. If you'd like to support more games like it, you can buy me a coffee. Never expected, always appreciated."
- The button follows the text, in the same block.
- Unit (TH22): the About text contains that sentence group exactly, character for character as written above. The "github.com/bartbasi/sumup" line is plain text with no link.

**AT-157. Every button hands off one fixed https address and nothing else.** Type: Both. Updated on 2026-10-21 for the play screen button. Setup: (Unit) the splash, About, the play screen (on a screen shape where the button shows) and Pause built with the hand off captured (TH24), so no browser opens. (Play) a phone with a browser where the play screen button shows. Action: (Unit) tap the splash button, the About button, the play screen button and the Pause row, then each three times more. (Play) tap each button, then tap the GitHub line in About. Expected:
- Unit: every tap makes exactly one hand off. Every hand off carries the same address, it starts with "https://", and it equals the one address constant in the code. No other network call is made, and the app asks for no permission.
- Play: each button opens the Buy Me a Coffee page in the browser. The GitHub line opens nothing.
- With no browser able to open it (Unit: the capture reports failure), nothing changes on screen and no message shows.

**AT-158. Coming back from the browser leaves the run and the save untouched.** Type: Both. Setup: a run in progress right after a chain, with score 12,400, Undo enabled, at least 3 stars and 1 free booster held. Note the board, score, records, run highest tile, stars, free boosters held, Undo cost, skin and sound setting. Close the app fully and reopen it, so the splash shows. Copy the save files aside. Action, in turn: (a) on the splash, tap Buy me a coffee, wait on the page 10 seconds, return to the app from recent apps. (b) Tap ABOUT, tap its button, return the same way. (c) Tap PLAY, open Pause, Settings, About, tap its button, return. (d) As (a), but end the app from recent apps while the browser is open, then open it again. Expected:
- (a) The splash as it was left. (b) About, still over the splash. (c) About, still over Settings over Pause. Back three times returns to the paused run. (d) The splash, as at any launch (D-47).
- In every case, PLAY or Resume shows the run exactly as noted: same board, score, records, run highest tile, stars, free boosters held (every booster reads Free) and Undo cost. Undo gives the board from before the last chain. Skin and sound are unchanged.
- Unit (TH18): the run and profile read from the save after each case are equal, field by field, to the ones read from the copies set aside.

### 19.17 Added on 2026-10-21: unlimited numbers (D-31, D-32, D-37)

Scores in these tests are exact. "2^65600 minus 2,048" means that exact whole number, built in the test with the exact number type of docs/ARCHITECTURE.md section 17.

**AT-159. Bart's real save loads and plays a chain.** Type: Both. Setup: Bart's run file and profile from his phone as of 2026-10-21, kept unchanged as a test fixture (tests/save/fixtures/, added by the DM). Its score is 9,221,253,119,629,040,934, its run highest tile 2^56, and its smallest touching pair two 2^50 tiles. Action:
- Unit: load it (TH18) and read the state (TH2); run the move check (TH13); read the joinable cells for a one tile chain on each tile that has a touching equal neighbor (TH14); commit the first touching equal pair in reading order (TH10).
- Play: install the new build over the old one on Bart's phone without uninstalling, open the app, tap PLAY, drag a chain and lift.

Expected:
- The run loads exactly as saved: every cell, the score, the run highest tile, the free boosters used, the snapshot and the starting Best Score equal the file. 46 stars and 15 free boosters earned.
- The move check finds a valid move. Each such tile's equal neighbors are joinable.
- The commit is accepted. The new score is the old score plus the pair's sum, exactly. Every pair on this board is 2^50 or larger, so the new score is above 2^63 minus 1 (9,223,372,036,854,775,807). Best Score follows it live (D-16).
- Play: the score reads "9,221,253,119B" before the chain and the 2^56 tiles read "64Q". The chain commits, the score rises, and the run plays on.

**AT-160. A chain takes the score past 2^63.** Type: Unit. Setup: Board D with (2,0) = 2^56, (0,7) = 2^50 and (1,7) = 2^50. Score 9,221,253,119,629,040,934. Run highest tile 2^56. Scripted spawn 2^47. Action: read the joinable cells for [(0,7)]; commit [(0,7), (1,7)]. Expected:
- (1,7) is joinable (and is the only joinable cell).
- The commit is accepted. Score 9,223,504,919,442,726,182 exactly (9,221,253,119,629,040,934 + 2,251,799,813,685,248), which is above 2^63 minus 1.
- (1,7) = 2^51. Column 0 reads 2^47, 2, 8, 2, 8, 2, 8, 2. Nothing clears (H stays 2^56).
- The score formats as "9,223,504,919B" (TH17); before the chain it formatted as "9,221,253,119B".

**AT-161. Tiles past 2^62 merge and display.** Type: Both. Setup: (a) Board D with (0,7) = 2^62 and (1,7) = 2^62 (the old SEC-01 board), score 0, run highest tile 2^62, all free boosters earned used. Seeds 1 to 20. (b) Board D with (0,7) = 2^63 and (1,7) = 2^63, score 0, run highest tile 2^63. (c) is below. Action: in each, run the move check, then commit [(0,7), (1,7)]. Expected:
- (a) A valid move, and (1,7) is joinable from (0,7). The commit is accepted: (1,7) = 2^63, labelled "8aa", score 2^63 exactly (9,223,372,036,854,775,808), shown "9,223,372,036B". The floor rises from 2^53 to 2^54, so the 38 small tiles of Board D clear and 39 cells refill from 2^54, 2^55, 2^56 and 2^57. 1 star earned, and the notice value is 2^53 (label "8Q").
- (a) Play: the clear notice reads "No more 8Qs" (capital suffix, so the plural "s" stays).
- (b) The same with (1,7) = 2^64, labelled "16aa", and score 2^64 exactly (18,446,744,073,709,551,616), shown "18,446,744T". The notice value is 2^54 ("No more 16Qs").
- (c) Board D with (0,7) = 2^69 and (1,7) = 2^69, score 0, run highest tile 2^69: the commit makes 2^70 ("1ab"), the floor rises from 2^60 to 2^61, and the notice value is 2^60. Play: the notice reads "No more 1aa", with no plural "s" after the lowercase suffix. Unit: the notice text built for the value 2^220 (label "1as") is "No more 1as", never "1ass".
- Play: a run file holding board (a) (written by hand in the save format), loaded in the App, shows "4aa" tiles; after the chain the new tile reads "8aa" and the score "9,223,372,036B", in every skin, with no clipping.

**AT-162. Tile label examples.** Type: Unit. Action: format these exponents (TH17). Expected:

| Exponent | Label |
|---|---|
| 10 | 1024 |
| 11 | 2K |
| 49 | 512T |
| 50 | 1Q |
| 56 | 64Q |
| 59 | 512Q |
| 60 | 1aa |
| 62 | 4aa |
| 63 | 8aa |
| 69 | 512aa |
| 70 | 1ab |
| 100 | 1ae |
| 290 | 1az |
| 300 | 1ba |
| 1000 | 1dy |
| 5819 | 512zz |
| 5820 | 1aaa |
| 5827 | 128aaa |
| 65535 | 32kiv |
| 65536 | 64kiv |

**AT-163. Every label is different and reads back.** Type: Unit. Action: format every exponent from 1 to 65536. Expected: 65,536 different labels. For each label, reading it back (number part to d, suffix to its position in the sequence of 14.1) gives the exponent it came from. Every suffix is either one of K, M, B, T, Q or two or three lowercase letters from LABEL_LETTERS, never a mix.

**AT-164. Score display examples.** Type: Unit. Action: format each exact score in the score examples table of section 14.2, and these: 99,999,999,999 (11 digits); 1,000,000,000,000 (13 digits); 2^63 minus 1. Expected: exactly the shown values of the table, then "99,999,999K", "1,000,000,000K" and "9,223,372,036B". For 2^65600 minus 1: 8 digits and commas, then "kjy".

**AT-165. A shown score never exceeds the real one.** Type: Unit. Setup: seeds 1 to 1,000, each a random exact score of 1 to 19,748 digits below 2^65600, plus every score of the form 10^n minus 1 and 10^n for n from 1 to 60. Action: format each. Expected: the shown digits without commas are exactly the first digits of the score, with nothing rounded; there are 10 or fewer of them, and 8 or more when a suffix is present; the number of dropped digits is 3 times the suffix's step count; no suffix appears when the score has 10 digits or fewer.

**AT-166. Tiles and scores share one suffix sequence.** Type: Unit. Action: for every step count s from 1 to 6,553 (the most a tile or a cost needs), read the tile suffix (the label of exponent 10s + 1, minus its leading "2"; exponent 10s would not work for s = 1, because 2^10 shows in full as "1024", D-31) and the score suffix (the format of 10^(3s + 9), which is "1,000,000,000" followed by the suffix). Expected: the two suffixes are equal for every s. s = 1 to 5 give K, M, B, T, Q; s = 6 gives aa; s = 581 gives zz; s = 582 gives aaa. No suffix contains "l" or "o".

**AT-167. The score ceiling: move check, highlight and commit agree.** Type: Both. Setup: Board D with (0,7) = 1024 and (1,7) = 1024. Run highest tile 1024. No snapshot. Seeds 1 to 20.

(a) Score 2^65600 minus 2,048. Action: run the move check; read the joinable cells for [(0,7)]; commit [(0,7), (1,7)]; read the offer; Shuffle. Expected:
- No valid move: the pair's 2,048 points would take the score to 2^65600. (1,7) is not joinable.
- The commit is refused and changes nothing.
- The offer opens. Hammer, Swap and Shuffle (1,024) and Double (2,048) are usable, Undo is not (no snapshot), Shuffle is marked.
- After the Shuffle: score 2^65600 minus 3,072. The board has a valid move (the small pairs fit again) and the offer closes.

(b) Score 2^65600 minus 2,049. Action: run the move check; read the joinable cells for [(0,7)]; commit [(0,7), (1,7)]; run the move check; read the offer; Shuffle. Expected:
- A valid move, and (1,7) is joinable. The commit is accepted: score 2^65600 minus 1, (1,7) = 2048, and the twelve 2s clear (D-38).
- Now every pair would take the score to 2^65600, so there is no valid move, whatever the refill. Nothing on the board is highlighted for any one tile chain.
- The offer opens with all five boosters usable (Undo: 2^65600 minus 1 minus 2,048 covers its 1,024), and Shuffle marked.
- After the Shuffle (2,048): score 2^65600 minus 2,049. The board has a valid move and the offer closes.
- Play: the same states loaded from hand written run files. In (a) and in (b) after the chain, no tile is highlighted while dragging and the offer opens. The HUD score shows 8 digits and "kjy" (the scores are 19,748 digits long) with no clipping.

**AT-168. The highlight never shows a tile the commit would refuse.** Type: Unit. Setup: constants lowered for the test (TH4): MAX_EXPONENT = 8 and MAX_SCORE_BITS = 12, so tiles stop at 256 and the score stays below 4,096. Seeds 1 to 200. Each seed starts a run with a random score from 0 to 4,095 (TH1) and makes 500 random actions: drags of up to 15 finger moves onto touching cells, including backtracks, then a lift; and calls to all five boosters with random targets. Expected, at every step:
- For a chain in progress, every highlighted (joinable, TH14) tile, added to the chain, gives a chain the rules model accepts (TH10, tried on a copy). Every other touching tile that is not in the chain, added, gives a chain it refuses.
- Every lift of a chain of 2 or more built this way is accepted.
- The move check says yes exactly when at least one touching equal pair would be accepted as a chain.
- When the move check says no, the offer opens or the run ends. The run is never left in play with no chain the commit would accept.
- No tile is ever above 2^8, and the score is always below 2^12 and never below zero.

Test size (2026-10-21, QA21-02): the automated unit test may use fewer seeds, at least 10, so the suite stays fast. Every other part stays as written: 500 actions per seed; drags with backtracks and lifts mixed with all five boosters on random targets; every touching neighbor tried at every step, not a sample; and the highlight checked after boosters too, not only after drags. The full run of seeds 1 to 200 is QA's check at each review.

With purely random moves, 10 seeds rarely reach the ceiling, which is where this test matters. So the automated test may steer: about half its drag starts land on a tile that has a joinable neighbor, and about half its finger moves go onto a highlighted tile. Every move still goes onto a touching cell, and every touching neighbor is still checked at every step. QA's full run stays purely random.

**AT-169. Save ranges widen, and old saves load unchanged.** Type: Unit (TH18, save format of docs/ARCHITECTURE.md sections 10 and 17). Setup: the valid profile and run file of AT-95. Action: load copies that differ in one way each:
- (a) One cell exponent 65535, with run highest tile 65535.
- (b) One cell exponent 65536.
- (c) Score: the 19,748 digits of 2^65600 minus 1.
- (d) Score: the digits of 2^65600.
- (e) Score: 19,749 digits.
- (f) Snapshot points: the digits of 2^65600 minus 1.
- (g) Profile: Best Score the digits of 2^65600 minus 1 and Best Tile exponent 65535.
- (h) Profile: Best Score the digits of 2^65600.
- (i) Profile: Best Tile exponent 65536.
- (j) A run file and profile written by the 2026-10-20 build, with cells up to exponent 62 and a score of 9,223,372,036,854,775,807 (the old limit).

Expected:
- (a), (c), (f), (g) and (j) load and equal what was saved, field by field. (j) gives the same game as in the old build, and its chains whose points pass the old limit now commit.
- (b), (d) and (e) are refused as in AT-95: the run is discarded, nothing crashes, and the profile is untouched.
- (h) and (i) are refused as a broken profile is today (docs/ARCHITECTURE.md section 10), and nothing crashes.

### 19.18 Added on 2026-10-21: Buy me a coffee on the play screen and in Pause (section 15.5)

AT-155 and AT-157 were updated for the play screen button too.

**AT-170. The play screen button never fires from a drag that started elsewhere.** Type: Both. Setup: (Unit) the play screen on a screen shape where the button shows, with the hand off captured (TH24), on Board P, score 5,000. (Play) the same on a phone where the button shows. Action, in turn:
- (a) Drag the chain (1,6), (2,6), (3,6), then slide off the board onto the button and lift there.
- (b) Touch (2,7) alone (a 1 tile chain), slide onto the button and lift there.
- (c) Tap Hammer, put a finger down on (0,0), slide onto the button and lift there.
- (d) Start a chain with one finger and, while it is down, tap the button with a second finger; then lift the first finger on the board.
- (e) Put a finger down on the button, move it well beyond a tap's movement (for example onto the board), and lift.
- (f) Put a finger down on the HUD or the booster bar's empty space, slide onto the button and lift.
- (g) Tap the button cleanly.

Expected:
- (a) to (f): no hand off and no browser. (a) the chain as built commits as usual (D-06), with its score as the rules give it. The slide to the button may pass over tiles, and they join or backtrack by the usual rules (D-04, D-05), so the score depends on the path. For example, sliding down over (3,7) = 8 makes the chain 2, 2, 4, 8 and the score 5,018 (sum 16 and chain bonus 2); sliding back over (2,6) backtracks to 2, 2 and the score is 5,004; a path that crosses no tile gives 2, 2, 2 and 5,008. The point of (a) is only that no hand off happens. (b) the chain cancels and nothing changes. (c) nothing is hammered, nothing is charged, and Hammer stays active (D-43), and the button is hidden throughout. (d) the second finger does nothing, and the chain commits on the first finger's lift. (e) and (f) nothing happens.
- (g): exactly one hand off.

**AT-171. A tap on the play screen button or the Pause row during a run leaves the run and the save untouched.** Type: Both. Setup: a run in progress right after a chain, with Undo enabled, at least 3 stars and 1 free booster held, on a phone where the button shows. Note the board, score, records, run highest tile, stars, free boosters held, Undo cost, skin and sound. Copy the save files aside. Action, in turn: (a) tap the button, wait on the page 10 seconds, return to the app from recent apps; (b) as (a), but tap the button while a move is still finishing on screen (right after committing another chain; note the state after that chain instead); (c) as (a), but end the app from recent apps while the browser is open, then open it again and tap PLAY; (d) open Pause, tap its Buy me a coffee row, wait on the page 10 seconds, return to the app from recent apps, then tap Resume. Expected:
- (d): Pause as it was, still open over the paused run, with no splash. After Resume, everything is exactly as noted, as in (a).
- (a) and (b): the play screen as it was left, with no splash, and play goes on. The board, score, records, run highest tile, stars, free boosters held (every booster reads Free) and Undo cost are exactly as noted. Undo gives the board from before the last chain. Skin and sound are unchanged.
- (c): the splash (a launch, D-47); PLAY shows the run exactly as noted.
- The tap itself plays no click and changes nothing in the run.
- Unit (TH18, TH24): after the captured tap and a simulated pause and resume, the run and profile read from the save equal, field by field, the ones from the copies set aside.

### 19.19 Coverage

| Decision or rule | Tests |
|---|---|
| D-01 Board size | AT-01 |
| D-02 Rounding down | AT-26, AT-27, AT-28 |
| D-03 Preview | AT-07, AT-14, AT-89, AT-90 |
| D-04 Joining rule | AT-06, AT-08, AT-09, AT-10, AT-11, AT-12, AT-13, AT-143, AT-160, AT-167, AT-168 |
| D-05 Backtracking | AT-14, AT-15, AT-16 |
| D-06 Path, leaving, lifting | AT-18, AT-19, AT-20, AT-25 |
| D-07 Hit radius | AT-21 |
| D-08 One finger | AT-22, AT-23, AT-24 |
| D-09 Resolution order | AT-17, AT-29 to AT-33, AT-99 |
| D-10 Spawn window and weights | AT-04, AT-34, AT-35 |
| D-11 Window timing | AT-36, AT-37 |
| D-12 Fill order | AT-31, AT-32 |
| D-13 Tiles below the window | Replaced by D-38. AT-38 was rewritten for D-38 and D-39 |
| D-14 Starting board | AT-01 to AT-03 |
| D-15 Valid move | AT-45, AT-143, AT-144, AT-159, AT-161, AT-167, AT-168 |
| D-16 Best Score | AT-41, AT-42, AT-80, AT-136 |
| D-17 Best Tile | AT-05, AT-37, AT-43, AT-75, AT-80, AT-136 |
| D-18 Only chains add points | AT-39, AT-40 |
| D-19 No moves offer | AT-46 to AT-55, AT-73, AT-101, AT-109, AT-135, AT-143, AT-144 |
| D-20 Costs | AT-56, AT-60, AT-143 |
| D-21 Cost read at use, charged with effect | AT-37, AT-60, AT-61, AT-75 |
| D-22 Targeting | AT-61 to AT-66 |
| D-23 Hammer | AT-37, AT-53, AT-67 |
| D-24 Swap | AT-52, AT-68, AT-69 |
| D-25 Shuffle | AT-48, AT-70 to AT-73, AT-144, AT-167 |
| D-26 Double | AT-74, AT-75, AT-101, AT-143, AT-144 |
| D-27 Undo | AT-49, AT-76, AT-77, AT-78, AT-81 |
| D-28 Undo affordability | AT-79, AT-130 |
| D-29 Undo keeps records and generator | AT-42, AT-80, AT-82 |
| D-30 Never below zero | AT-57, AT-58, AT-59, AT-84, AT-130 |
| D-31 Tile labels | AT-85, AT-86, AT-87, AT-161, AT-162, AT-163, AT-166 |
| D-32 Score and cost formats | AT-56, AT-88, AT-89, AT-159, AT-160, AT-164, AT-165, AT-166 |
| D-33 Saving | AT-55, AT-65, AT-83, AT-91 to AT-93, AT-95, AT-138, AT-139, AT-145, AT-146, AT-149, AT-154, AT-159, AT-169 |
| D-34 New game | AT-96, AT-150 |
| D-35 One move at a time | AT-97, AT-146 |
| D-36 Click triggers | AT-98 |
| D-37 Exact values with no 64 bit limit, and the ceiling (SEC-01, 2026-10-21) | AT-28, AT-71, AT-73, AT-143, AT-144, AT-159 to AT-161, AT-167 to AT-169 |
| D-38 Small tile clearing | AT-36, AT-38, AT-75, AT-99, AT-100, AT-101, AT-104 |
| D-39 Clearing and other rules | AT-38, AT-80, AT-102, AT-103 |
| D-40 Joinable highlight | AT-105, AT-106, AT-107, AT-167, AT-168 |
| D-41 Run highest tile | AT-50, AT-54, AT-91, AT-95, AT-99, AT-108, AT-150 |
| D-42 Suggested rescue | AT-47, AT-49, AT-109 |
| D-43 Targeting acts on tap | AT-62, AT-110, AT-111 |
| D-44 INFO guide (replaced How to play on 2026-10-14) | AT-112 to AT-116, AT-151, AT-153 |
| D-45 Stars | AT-75, AT-117 to AT-126, AT-138 |
| D-46 Free boosters | AT-43, AT-75, AT-84, AT-127 to AT-139, AT-143, AT-144 |
| D-47 Splash screen | AT-44, AT-54, AT-95, AT-112, AT-147 to AT-155, AT-157, AT-158 |
| About screen (no D number) | AT-140 to AT-142, AT-151, AT-155 to AT-158 |
| Buy me a coffee (no D number, section 15.5), play screen button added 2026-10-21 | AT-155 to AT-158, AT-170, AT-171 |
| Confirmed: chain rules | AT-06 to AT-16 |
| Confirmed: merge and after merge | AT-17, AT-26, AT-29 to AT-31 |
| Confirmed: score, Best Score and Best Tile kept separately | AT-39 to AT-44 |
| Confirmed: game over | AT-45 to AT-55 |
| Confirmed: boosters, disabled when unaffordable, score never below zero | AT-56 to AT-84 |
| Confirmed: number display | AT-85 to AT-89, AT-162 to AT-166 |
| Confirmed: persistence | AT-44, AT-83, AT-91 to AT-95, AT-149 |
| Hard Stop 1 additions (Bart) | AT-99 to AT-108 |
| 2026-10-13 additions (Bart) | AT-112 to AT-142 |
| SEC-01 fix (Bart, 2026-10-13) | AT-143, AT-144 |
| End of run New best badge (12.3) | AT-145 |
| QA Phase 6 fixes (Bart, 2026-10-13) | AT-57, AT-145, AT-146 |
| 2026-10-14 splash and INFO (Bart) | AT-112 to AT-116, AT-147 to AT-153 |
| Last good copy of the run (SEC-02, QA SPL-01) | AT-95, AT-154 |
| 2026-10-17 copyright line and Buy me a coffee (Bart) | AT-141, AT-142, AT-155 to AT-158 |
| 2026-10-21 unlimited numbers (Bart) | AT-56, AT-85 to AT-88, AT-95, AT-117, AT-143, AT-144, AT-159 to AT-169 |
| D-48 Chain bonus (2026-12-05) | AT-172 to AT-176, AT-26, AT-17, AT-20, AT-25, AT-79, AT-81, AT-100, AT-170, AT-201 |
| D-49 What the player sees of the bonus | AT-177, AT-178, AT-201, AT-217 |
| D-50 Chain stars and the free booster from chains | AT-179 to AT-184, AT-191, AT-192 |
| D-51 High score list | AT-185 to AT-192, AT-216, AT-218 |
| D-52 A challenge, queues and Next tiles | AT-193, AT-194, AT-200, AT-202 |
| D-53 Rules inside a challenge | AT-195 to AT-201, AT-216 |
| D-54 Difficulty criteria and the 30 stops | AT-202 to AT-206 |
| D-55 The map | AT-207 to AT-210, AT-191 |
| D-56 Splash entries, Home and Pause | AT-211 to AT-215, AT-147, AT-155 |
| D-57 Saving for version 2 | AT-191, AT-192, AT-197 |
| Version 2 additions (Bart, 2026-12-05) | AT-172 to AT-218 |
| INFO guide, version 2 sections (IN4, IN7, IN18 to IN23) | AT-112, AT-115, AT-116, AT-217 |

The version 2 tests are in 19.20 (below, after this table).

### 19.20 Added on 2026-12-05: version 2 (D-48 to D-57)

Boards used: Board A2, Board A4 and Board D (19.0). "A path of N cells" means the first N cells of the snake path of AT-25 (row 0 left to right, row 1 right to left, and so on). Chains in Unit tests are committed by cell list (TH10) or built from values (TH25). Board X and the queues of CHX are in 22.1.

**Chain bonus (D-48, D-49)**

**AT-172. The bonus working.** Type: Unit (TH25). Setup: none. Action: for each chain of CB1 to CB10 (11.6) and M1 to M11 (second table of 7.2), give the values and read the tiles, step, different values, length share, variety share, bonus and points. Then call the bonus formula on a sum and a share. Expected: every figure exactly as in those tables (CB8 as exact whole numbers: bonus 220,496,237,756,059,484 and points 869,014,584,097,410,908). The formula gives: sum 10 and share 15 gives 2; sum 30 and share 15 gives 5; sum 10 and share 10 gives 1; sum 5 and share 10 gives 1; sum 4 and share 10 gives 0; sum 7 and share 10 gives 1. For a sum of 2^200 and share 10, the bonus equals (2^200 x 10 + 50) divided by 100 computed as whole numbers (compare with a big integer calculation, never a float).

**AT-173. Shares by length and by variety.** Type: Unit (TH25). Setup: Board A2 for equal tile chains, and chains 2, 2, 4, 8 and so on up to 2^v. Action: read the length share for every length from 2 to 40, and the variety share and total share for v from 1 to 10. Expected:
- Length share by tiles: 2 and 3 give 0; 4 and 7 give 10; 8 and 11 give 16; 12 and 15 give 20; 16 and 19 give 23; 20 and 23 give 26; 24 and 27 give 28; 28 and 31 give 30; 32 and 35 give 32; 36 and 39 give 33; 40 gives 35. Every length between two listed ones gives the same as the lower (for example 5 and 6 give 10).
- Chain 2, 2, 4 (v 2) gives variety 0. The chains 2, 2, 4, 8 up to 2^v for v from 3 to 10 have v + 1 tiles. Total share: v 3 (4 tiles) 15; v 4 (5 tiles) 18; v 5 20; v 6 22; v 7 (8 tiles) 29; v 8 30; v 9 31; v 10 (11 tiles) 31.
- A chain can never have variety 3 or more with fewer than 4 tiles (checked for every list of 2 and 3 tiles the joining rule allows).

**AT-174. A commit scores the points, and the result comes from the sum alone.** Type: Unit. Setup: Board D with (0,7) = 8, (1,7) = 8, (2,7) = 16, (3,7) = 32. Score 1,000. Action: commit (0,7), (1,7), (2,7), (3,7). Then on a fresh copy of Board D with (0,7) = 16, (1,7) = 16, (2,7) = 16, (3,7) = 32, (4,7) = 32, (4,6) = 64, (3,6) = 64 and score 0, commit (0,7), (1,7), (2,7), (3,7), (4,7), (4,6), (3,6). Expected: first commit: sum 64, bonus 10, points 74, score 1,074, result 64 on (3,7). The snapshot holds 74 points. Best Score is 1,074 at once (D-16). The move result reports step 1, variety 3, bonus 10, points 74. Second commit: sum 240, bonus 36, points 276, score 276. The result is 128, not 256: the points (276) are above 256, so a developer who used the points for the result would be wrong. (CB4 is the same chain with these values.)

**AT-175. Undo takes off the full points, and affordability uses them (D-28).** Type: Unit. Setup: Board D with (1,7) = 8, (2,7) = 16, (3,7) = 32, so row 7 reads 8, 8, 16, 32, 8. Score s is set to 64, 63 and 138 in three runs. Action: commit (0,7), (1,7), (2,7), (3,7) (points 74, result 64, so H = 64, B = 128 and the Undo cost is 64), then call Undo. Expected:
- s 64: score 138 after the chain. Undo is usable (138 minus 74 is 64, at least 64). After Undo the board equals the setup board and the score is 0.
- s 63: score 137. Undo is not usable (137 minus 74 is 63, below 64). The call is refused and the score stays 137. (Using the sum 64 instead of the points would wrongly allow it and leave minus 1.)
- s 138: score 212. Undo usable. After Undo the score is 74.

**AT-176. The ceiling test uses the points (D-37).** Type: Unit (TH14, TH10). Setup: Board D with (0,7), (1,7), (2,7) and (3,7) all 1024. Score set to 2^65600 minus 4,507, then 2^65600 minus 4,506, then 2^65600 minus 4,300. Action: for each score, read the joinable cells for the chain [(0,7), (1,7), (2,7)] and try to commit the four cell chain. Then commit the three cell chain. Expected:
- 2^65600 minus 4,507: (3,7) is joinable. The four cell chain (sum 4,096, bonus 410, points 4,506) is accepted. The score becomes 2^65600 minus 1.
- 2^65600 minus 4,506: (3,7) is not joinable, the four cell commit is refused and changes nothing. The three cell chain (3,072 points, no bonus) is accepted.
- 2^65600 minus 4,300: the same. The sum alone (4,096) would fit, the points (4,506) do not.
- The move check still finds a move in every case (the pairs fit).

**AT-177. The live bonus line while dragging.** Type: Both. Setup: a board where the chain 8, 8, 8, 16, 16, 32 can be dragged (M6), score 0. Action: drag one tile at a time, then move back onto the fifth tile (the second 16), then back onto the fourth tile (the first 16), then lift. Expected, per step. The preview is the merge result of the sum (D-03) and never includes the bonus:

| Tiles in the chain | Preview | The player also sees |
|---|---|---|
| 1 | none | nothing |
| 2 (8, 8) | 16 | nothing |
| 3 (8, 8, 8) | 16 | nothing |
| 4 (8, 8, 8, 16) | 32 | the step cue, "Nice +4". No Mix. |
| 5 (adds 16) | 32 | "Nice +6". No Mix. |
| 6 (adds 32) | 64 | "Nice +13", "Mix of 3" |
| back to 5 | 32 | "Nice +6", Mix gone |
| back to 4 | 32 | "Nice +4" |
| lift | none | the commit scores 44 points (sum 40, bonus 4), result 32, reward "Nice +4" |

Unit (TH26): the same figures from the chain in progress. In Play, for every skin: the line appears at 4 tiles and disappears below 4; nothing extra shows for 2 and 3 tiles.

**AT-178. Reward levels and words, and no new sound.** Type: Both. Setup: Board A4 (40 tiles of 4), a path of L cells for each L below. Action: read the reward (TH26) for each chain, and in Play drag and lift each one. Expected:

| Tiles | Step | Level | Word | Bonus | Star | Free booster |
|---|---|---|---|---|---|---|
| 2 and 3 | 0 | none | none | 0 | no | no |
| 4 | 1 | 1 | Nice | 2 | no | no |
| 7 | 1 | 1 | Nice | 3 | no | no |
| 8 | 2 | 2 | Great | 5 | yes | no |
| 11 | 2 | 2 | Great | 7 | yes | no |
| 12 | 3 | 3 | Superb | 10 | yes | no |
| 15 | 3 | 3 | Superb | 12 | yes | no |
| 16 | 4 | 4 | Amazing | 15 | yes | yes |
| 19 | 4 | 4 | Amazing | 17 | yes | yes |
| 20 | 5 | 5 | Incredible | 21 | yes | yes |
| 40 | 10 | 5 | Incredible | 56 | yes | yes |

- Play: the reward after the lift shows the word and "+bonus", the star moment from 8 tiles and the free booster moment from 16 tiles. Its strength never decreases from one step to the next and is strongest at 40 tiles. A 2 or 3 tile chain shows no reward. The reward holds input no longer than the move's own animation.
- The audio service receives only the click requests of D-36 (TH20): the same count as before version 2 for the same drags. No new sound.
- The same chains in a challenge show the word and bonus but no star and no free booster (AT-201).

**Chain stars and free boosters (D-50)**

**AT-179. Chain star thresholds.** Type: Unit. Setup: Board A2, score 0, run highest tile 2 (0 D-45 stars), no chain stars. Action: in turn, on a fresh state each time, commit a path of 7, 8, 12, 15, 16 and 40 cells. Expected:

| Tiles | Chain stars earned | Chain free boosters earned | Stars after | Free boosters held after |
|---|---|---|---|---|
| 7 | 0 | 0 | 0 | 0 |
| 8 | 1 | 0 | 1 | 0 |
| 12 | 1 | 0 | 1 | 0 |
| 15 | 1 | 0 | 1 | 0 |
| 16 | 1 | 1 | 1 | 1 |
| 40 | 1 | 1 | 1 | 1 |

The move result reports the earned counts (TH12). With a held free booster after the 16 and 40 tile chains, every booster reads Free.

**AT-180. The totals (D-50, examples CS5 to CS7).** Type: Unit (TH1, TH3). Setup and action, each from a fresh state on Board A2:
- (a) Run highest tile 4096 (2 D-45 stars), C 0, F 0, used 0. Commit a path of 8. Expected: C 1, stars 3, free boosters earned 1, held 1 (CS6).
- (b) The same start. Commit a path of 16. Expected: C 1, F 1, stars 3, earned 2, held 2 (CS7).
- (c) Run highest tile 1024, C 1, F 0, used 0. Commit a path of 40. Expected: C 2, F 1, stars 2, earned 1, held 1 (CS5).
- (d) Run highest tile 1024, C 2, F 0, used 0 (stars 2). Commit a path of 8. Expected: C 3, stars 3, earned 1, held 1.
- (e) The HUD (Play) shows the total stars in every case, and the free boosters held.

**AT-181. Undo takes back the chain star, so it cannot be farmed (CS8).** Type: Unit. Setup: Board A2, scripted spawn 2 always, score 10,000, run highest tile 4096 (2 D-45 stars), C 0, F 0, used 0. A path of 8 cells is the chain (sum 16, bonus 3, points 19, result 16). Action: commit the chain, then Undo, then the same chain again, then Undo, and so on for 20 cycles. Expected:
- After the first commit: C 1, stars 3, held 1, score 10,019.
- Undo is not free (held 1 minus r 1 is 0), so it is charged its cost, 64 (B is 128). It is usable (10,019 minus 19 is 10,000). After Undo: board equals the setup board, C 0, stars 2, held 0, used 0, score 9,936.
- After the second commit: C 1, held 1, score 9,955. And so on.
- After 20 cycles ending with an Undo: C 0, held 0, score 10,000 minus 20 x 64 = 8,720. At no time is C above 1 or held above 1.
- Run highest tile stays 4096 and the D-45 stars stay 2 throughout.

**AT-182. Undo and the free boosters held (CS9 to CS13).** Type: Unit. Setup and action, each from a fresh state on Board A2 with score 100,000 and scripted spawn 2:
- (a) CS9: run highest tile 4096, C 0, F 0, used 0. Commit a path of 16 (C 1, F 1, stars 3, earned 2, held 2). Hammer on a tile (free: used 1, held 1). Undo. Expected: Undo is charged (held 1 minus r 2 is below 1). After: board equals the setup board, C 0, F 0, stars 2, earned 0, used 0 (the smaller of 1 and 0), held 0.
- (b) CS10: run highest tile 8192 (3 D-45 stars, 1 free booster earned, held 1). Commit a path of 8. Expected: C 1, stars 4, earned 1, held 1. Undo is free (held 1 minus r 0 is 1): it charges 0. After: C 0, stars 3, earned 1, used 1, held 0.
- (c) CS11: run highest tile 4096, C 3, F 0, used 1 (stars 5, earned 1, held 0). Commit a path of 8. Expected: C 4, stars 6, earned 2, held 1. Undo. Expected: Undo is charged (held 1 minus r 1 is 0). After: C 3, stars 5, earned 1, used 1, held 0.
- (d) CS12: a 3 tile chain, then Undo. Expected: nothing is taken back (r is 0) and Undo behaves as in AT-76, free only when a free booster is held.
- (f) CS13 (SEC-09): run highest tile 4096, C 0, F 0, used 0. Commit a path of 16 (C 1, F 1, stars 3, earned 2, held 2). Use one free booster, a Double on a tile 2 (used 1, held 1, the board changes). Undo. Expected: Undo is charged (held 1 minus r 2 is below 1), the board is the one from before the chain, C 0, F 0, earned 0, used 0 (capped), held 0. Commit the same path again: C 1, F 1, earned 2, used 0, held 2. This is accepted: the second free booster is the cost of the paid Undo. Nothing but a raised run highest tile (D-41) can survive the Undo, and the run highest tile and the D-45 stars never go down.
- (e) Property, seeds 1 to 20, 2,000 random actions per run (chains including long paths on boards with many equal tiles, all five boosters, Undo): held is never below zero, used never above earned, Undo never raises held, and stars after "chain X, Undo, chain X, Undo, chain X" with the same cells equal the stars after chain X once (when X's cells are the same board each time).

**AT-183. Nothing else earns a chain star.** Type: Unit. Setup: Board A2 with score 100,000 and run highest tile 2, C 0, F 0. Action: Hammer, Swap, Shuffle and Double (a tile that does not become a new highest tile), start a new run, load a saved run, and a 7 tile chain (TH10). Expected: C and F stay 0 after each. The move result of each reports 0 chain stars. A challenge (AT-201) earns none either.

**AT-184. A D-45 star and a chain star in one move.** Type: Unit. Setup: Board D with a path of 8 cells holding 256 each (cells 0 to 7 of the snake path, so the other cells keep Board D values 2 to 16; the board's highest tile is 256). Score 0. Action: commit the 8 cells. Expected: sum 2,048, bonus 328 (16 percent), points 2,376, result 2048 on the last cell. The floor rises from 2 to 4 and the 2s clear. D-45 stars 0 to 1, C 0 to 1, stars 2, free boosters earned 0. The move result reports 1 star earned (D-45) and 1 chain star, notice values 2. Play: the clear notice reads "No more 2s" with one star, and the reward reads "Great +328" and "+1 star". Then Undo: C 0, D-45 stars still 1, stars 1.

**High score list (D-51)**

**AT-185. Entering the list.** Type: Unit (TH27). Setup: a list of 10 rows: 90,000, 80,000, 70,000, 60,000, 50,000, 40,000, 30,000, 20,000, 10,000, 5,000, each with the tile 2048 and a date, and Best Score 90,000. Action: end a run with the given peak score and a date, in separate runs from the same list. Expected:
- Peak 5,000: not entered (HS2). The list is unchanged.
- Peak 5,001: entered at place 10, the old 5,000 row is gone (HS3).
- Peak 25,000: entered at place 8, after 30,000 and before 20,000, and the old 5,000 row is gone (HS4).
- Peak 20,000, with a date later than the old 20,000 row's: entered at place 9, below the older 20,000 row (HS6). The 10,000 row moves to place 10 and the old 5,000 row is gone.
- Peak 0: not entered. Peak 1 with a list of fewer than 10 rows: entered.
- Peak 95,000: entered at place 1 and Best Score is 95,000 (set live earlier).
- Each stored row has the run's peak score, the run's highest tile and the date given.

**AT-186. The peak score is the best the run reached (HS5).** Type: Unit. Setup: Board D1024 with score 12,000, peak score 12,000, run highest tile 1024, Best Score 12,000. Action: Hammer three times on tiles that are not the 1024 (score 8,928), then New game and confirm. Also: a new run, three chains, an Undo and a Shuffle, reading the peak after each. Expected: after the three Hammers the peak is 12,000 and the score 8,928. The New game enters one row: score 12,000, tile 1024 (exponent 10) and the date. In the second part the peak equals the highest score after any move, never lowers, and is 0 at the start of a run. The peak is saved and restored with the run (TH18).

**AT-187. When a run enters the list.** Type: Both. Setup: a run with peak 5,000 and the list empty. Action, in separate runs: (a) the offer opens and the player chooses End run; (b) the offer opens with nothing usable, so the run ends at once; (c) Pause, New game, confirm; (d) Pause, New game, cancel; (e) Pause, Home; (f) a damaged saved run is discarded at launch (AT-95); (g) Unit: End run with the saved run deleted and the list write failing. Expected:
- (a), (b), (c): one row, 5,000. (c) shows no end of run screen.
- (d) and (e): no row. In (e) the run stays saved and in progress.
- (f): no row.
- (g): the run file is gone, the list holds no row for it, and the next PLAY starts a new run. No duplicate row can come from that run.
- A challenge win or loss never adds a row (AT-216).

**AT-188. The seeded row for a version 1 profile (HS7 to HS9).** Type: Unit (TH18, TH27). Setup: a version 1 profile with Best Score 9,221,253,119,629,040,934 and Best Tile exponent 56, no list, and Bart's saved run from AT-159. Action: load the profile; read the list; then end the run with peak (a) exactly 9,221,253,119,629,040,934, (b) 10^19, (c) 5,000,000. Expected: the list has one seeded row: score 9,221,253,119,629,040,934, no tile, no date. With the saved run as the live row it is shown as "Now playing" just below the seeded row (equal scores, the older row first). (a) the run's row replaces the seeded row: one row, with the run's highest tile and the date. (b) a row 10^19 above the seeded row: two rows. (c) a row below the seeded row: two rows. A profile with Best Score 0 and no list has an empty list.

**AT-189. The live row and Best Score agree.** Type: Both. Setup: the list of AT-185 and a saved run with peak 25,000. Action: read the rows the list screen shows (TH27), then raise the run's peak to 65,000 by a chain. Expected: first, 10 rows: 90,000, 80,000, 70,000, 60,000, 50,000, 40,000 and 30,000 (7 rows), the live row 25,000 at place 8 marked "Now playing", then 20,000 and 10,000. The stored 5,000 row is not shown. After the chain, the live row 65,000 is at place 4, after 90,000, 80,000 and 70,000, and 60,000 is at place 5. A run whose peak would rank 11th or lower shows no live row. A live row with a score equal to a stored row ranks below it. In Play, from the splash with the run saved: the list shows the same rows. Best Score is never below the top row, including the live row. With a live peak of 95,000, the live row is at place 1 and Best Score is 95,000. A saved run with peak 0 shows no live row. Play: a stored row dated 2026-12-05 shows "5 Dec 2026" on the list screen, in every skin and on every phone; the seeded row shows dashes.

**AT-190. The end of run screen says the run's place.** Type: Play. Setup: a list with 3 rows (50,000, 30,000, 10,000). Action: end a run with peak 40,000, then another with peak 5,000 (list of 4 rows, so it enters at 5th place), then (with a full list of 10 rows, lowest 5,000) another with peak 4,000. Expected: the first run's screen shows "High score #2". The second shows "High score #5". The third shows nothing about the list. A run that also sets a new Best Score shows the New best badge and "High score #1".

**AT-191. Saved fields are checked (D-57).** Type: Unit (TH18, the save format of docs/ARCHITECTURE.md). Setup: a valid profile (Best Score 5,000, Best Tile exponent 9) and a valid run, as in AT-95, in the new format with every new field. First load them unchanged as a control. Then load copies with exactly one of these faults:

Profile, list:
- (a) 11 rows. (b) Rows not sorted (a higher score below a lower one). (c) A row score above Best Score. (d) A row score 0. (e) A row tile exponent above Best Tile. (f) A row with a tile and no date. (g) A row with a date and no tile. (h) The date 2027-02-29. (i) The date 1999-12-31. (j) The date 2026-13-01. (k) Two rows with neither tile nor date. (l) A row score of 2^65600.
- Valid controls: the date 2028-02-29; two rows with equal scores; a list of 0 rows; 10 rows.

Profile, beaten:
- (m) The number 0. (n) The number 31. (o) A repeat, 3 and 3. (p) 1.5. (q) The text "3". (r) The set {5} (4 unbeaten stops before it). (s) The set {8}.
- Valid controls: {} ; {4}; {1, 2, 3, 5, 6, 7}; {2, 3}; 1 to 30.

Run:
- (t) Chain stars minus 1, or 1.5, or 1,000,001. (u) Chain free boosters above chain stars. (v) Free boosters used above the free boosters earned (chain stars and chain free boosters counted). (w) Peak score below the score. (x) Peak score 2^65600. (y) A snapshot with a free booster grant of 1 and a star grant of 0. (z) A star grant of 1 with chain stars 0. (aa) A star grant of 1 with snapshot points 18. (ab) A free booster grant of 1 with points 38. (ac) A grant of 2, or the text "1".
- Valid controls: a star grant of 1 with points 19 and chain stars 1; a free booster grant of 1 with points 39, chain stars 1 and chain free boosters 1.

Expected: the controls and valid controls load and equal what was saved. (a) to (l) drop the list: the profile loads with the list rebuilt as for a version 1 profile (one seeded row with Best Score 5,000), records and settings unchanged, nothing crashes. (m) to (s): beaten becomes empty, the list, records and settings are unchanged. (t) to (ac): the run is refused as in AT-95: no run, nothing crashes, the profile untouched.

**AT-192. Saves from before version 2 load unchanged (D-57).** Type: Unit (TH18). Setup: the profile and run file of AT-95 and the 2026-10-20 build files of AT-169 (j), none with the new fields, plus a copy of Bart's run (AT-159). Action: load them. Expected:
- The run: same board, score, run highest tile, free boosters used and snapshot. Chain stars 0, chain free boosters 0, peak score equal to the score, no grants. The stars and free boosters held are the D-45 values as before (Bart's run: 46 stars).
- The snapshot's old points are plain sums: Undo takes them off exactly as before.
- Best Score after the load is the larger of the saved Best Score and the run's peak score.
- The profile: records and settings unchanged. List: one seeded row from Best Score (or empty if Best Score is 0). Nothing beaten.
- Nothing is reported to the player, and nothing crashes.

**Challenges (D-52, D-53)**

**AT-193. The drops of CHX.** Type: Unit (TH28). Setup: CHX of 22.1 (Board X, its queues, 2 moves, target 85). Action: read the Next tiles; commit (0,3), (1,3), (2,3), (3,3); read everything; commit (0,0), (1,0), (1,1), (0,2), (1,2); read everything. Expected exactly as in 22.1: Next tiles at the start: column 0: 4, 2, 8; column 1: 4, 8, 2; column 2: 8, 2, 4; column 3: 2, 4, 8; column 4: 4, 2, 4. After chain 1: score 44, 1 move left, the board of 22.1, positions 1, 1, 1, 0, 0, Next tiles 2, 8, 4 / 8, 2, 4 / 2, 4, 8 / 2, 4, 8 / 4, 2, 4, status playing. After chain 2: score 85, 0 moves left, the board of 22.1, positions 3, 3, 1, 0, 0, Next tiles of column 0: 4, 2, 8, of column 1: 4, 8, 2. Status won (the score equals the target). The random number generator was never used (TH5), and no save was written except the beaten list (AT-197).

**AT-194. A queue repeats.** Type: Unit (TH28). Setup and action: (a) a queue 4, 2, 8 at position 2: read the Next tiles, then take 4 tiles. (b) A queue of 6 at position 5. (c) A queue of 1 tile, 4. (d) Column 0's queue of CHX with all drops taken until position 6, then drop 1 more. Expected: (a) Next tiles 8, 4, 2; the 4 tiles taken are 8, 4, 2, 8 in that order; the position then wraps to the start of the queue (it is stored modulo the queue length, so it reads 0, not 6), and the Next tiles are 4, 2, 8 again, as at the start. (b) Next tiles are the tile at position 5, then the first, then the second. (c) Next tiles 4, 4, 4, and every drop is 4. (d) the tile dropped is the first of the queue, 4.

**AT-195. Win and loss (CH1 to CH6).** Type: Unit (TH28). Setup: CHX. Action and expected, as the table CH1 to CH6 in 22.2: won at 85 with the beaten write; target 90 lost "Out of moves" after the same two chains; the variation with column 0's queue starting 8 lost "No moves left" after 1 move with 1 move left; Try again restores the start (board, positions 0, score 0, moves 2); target 44 won after the first chain with 1 move unused; a chain cancelled at 1 tile is not a move. When both loss reasons hold, the reason is "Out of moves".

**AT-196. A challenge has no boosters, clearing, stars or records.** Type: Unit (TH28, TH11, TH5). Setup: a challenge session on Board X with (0,3) = 1024, (1,3) = 1024 and the queues of CHX, 2 moves, target 5,000. The profile has Best Score 100, Best Tile exponent 8, a list of 2 rows, nothing beaten. Action: call Hammer, Swap, Shuffle, Double and Undo on it; then commit (0,3), (1,3). Expected: all five calls are refused and change nothing. The chain gives 2,048 points (no bonus for a pair), 2048 on (1,3). No tile is cleared: the six 2s of Board X are still there (one more may drop in). Stars 0, no free booster, no chain star. The profile is unchanged: Best Score 100, Best Tile exponent 8, the same list. The random number generator state is unchanged.

**AT-197. An attempt is never saved; only "beaten" is.** Type: Both. Setup: a saved run (score 12,400, Undo enabled) and the profile. Copy all save files aside. Action: (a) play stop 1 to a win; (b) play stop 2 to a loss; (c) start stop 3, make one move, close the app fully, reopen; (d) Unit (TH23): hold back the profile writer while a challenge is won. Expected:
- (a) Stop 1 is in the beaten list. The run file and the records are byte for byte as before; the list is unchanged.
- (b) Nothing in any file changes.
- (c) The splash shows. Opening stop 3 starts it from the beginning: the start board, score 0, all the moves. PLAY continues the saved run unchanged.
- (d) While the writer is held back, the win screen has not shown. When it finishes, the beaten list holds the stop and the win screen shows. Winning an already beaten stop changes no file.
- At no time does any file hold a challenge's board, moves left, queue positions or score.

**AT-198. Restart, Try again and Map.** Type: Both. Setup: stop 4 (any 3 move stop) after 2 moves. Action: Pause, Restart; make 1 move; Pause, Map; tap the stop and Play. Also let a loss happen and tap Try again. Expected: Restart gives the start board, score 0, all moves, queue positions 0, with no confirmation, and the same Next tiles as at first. Map drops the attempt without a question, and Play starts from the beginning. Try again does the same as Restart. Nothing is counted and the beaten list does not change.

**AT-199. The end of an attempt offers the right choices.** Type: Play. Setup: a win on stop 7 and a win on stop 30; a loss. Action: look at each end screen; press Android back. Expected: after the win on stop 7: "Challenge beaten", the score and the target, "Next challenge" (plays stop 8) and "Map". After the win on stop 30: "Map" only. After a loss: the reason ("Out of moves" or "No moves left"), the score and the target, "Try again" and "Map". Android back goes to the map. "Next challenge" works after winning a stop that was beaten before, and after beating a stop out of order (for example stop 6 with stops 4 and 5 unbeaten, which opens stop 7).

**AT-200. What the challenge play screen shows.** Type: Play. Setup: any challenge, every skin, 360 x 720 dp and 360 x 640 dp. Action: look at the screen at the start and after each move. Expected: the challenge number ("Challenge N of 30"), the score, the target, the moves left, the board (5 columns, 5 or 6 rows), 3 Next tiles above every column that equal TH28's Next tiles after every move, and a Pause button. There is no booster bar, no star count, no Best Score and no Buy me a coffee button (AT-215). Nothing is clipped. The Next tiles do nothing when tapped or dragged. The joinable highlight, the preview and the bonus line work as in the standard game.

**AT-201. The chain bonus applies in a challenge, and stars do not.** Type: Unit (TH28). Setup: a challenge session on a board with a path of eight 4s (CB5). Action: commit them. Expected: points 37 (sum 32, bonus 5), the score is 37, the reward is level 2 "Great +5". The move result reports no chain star, no free booster, no stars at all. TH26 shows the star flag false for 8 and 16 tile chains in a challenge. The score ceiling test uses the points as in the standard game.

**The 30 challenges (D-54)**

**AT-202. The shipped data is valid.** Type: Unit (TH29). Setup: the 30 shipped challenges. Action: read them. Expected, for every challenge: its stop number is 1 to 30 and unique; its moves, rows, tier and highest tile are those of the table in 22.3 for that stop; 5 columns; every cell filled with a power of two from 2 up to the tier's highest tile; the start board has a valid move; every queue has 6 to 30 tiles, each a power of two from 2 up to the highest tile; every power of two from 2 up to the highest tile appears at least once on the board or in the queues; the target is at least 1. Totals: 10 challenges of 3 moves, 10 of 5 and 10 of 10, at the stops listed in 22.3.

**AT-203. Every recorded line wins.** Type: Unit (TH29, TH28). Setup: the 30 shipped challenges. Action: replay each recorded line on the rules model, a chain at a time. Expected: every chain is valid when it is played, the line uses at most the challenge's moves, and the status after the last chain is won. The line is not shown to the player in any screen (Play: no screen shows it).

**AT-204. Every stop meets its criteria.** Type: Unit (TH29). Setup: the 30 shipped challenges and the solver. Action: for each stop, compute every measure of 22.3 for its tier and length. Expected, for every stop: all criteria of its column in the table of 22.3 hold, and the six criteria that hold for every stop. In particular: (3 and 5 moves) the solver's OPT is exact and the target equals the tier share of it, rounded up; (10 moves) the target equals the tier share of the best found, rounded up, and the report says "best found"; G1 and G2 fail with the stated margin; L2 fails from tier 3; R's win rate over seeds 1 to 10,000 is within the limit; the dead first move share, the drop count, the order shuffle count, drop blind and bonus off checks, and the chain length in the recorded line hold. The suite prints the measure for every stop so QA can read it. Every threshold may be the one written or one stepped down by the relaxation ladder of 22.3, within its floor and in the ladder's order, and the stop's report must record which (D-54). A criterion that is never relaxed must hold as written. A stop that fails any criterion at the threshold it used, uses a threshold past a floor, or has a ladder step missing from its report fails the test. Criterion 2 is checked in its weak form for every stop and in its strong form where 22.3 requires it. The target equals the rounded up share (22.3), and the recorded line scores at least the target. R is replayed with the exact draw order of 22.3 and must give the same win count when run twice.

**AT-205. The solver is right on a known board.** Type: Unit (TH29). Setup: CHX with 1 move, and with 2 moves. Action: run the solver. Expected: with 1 move, OPT is 44, and the distinct first moves are 8, with points 16, 16, 16, 16, 24, 24, 32 and 44 (the chains on (0,3) to (3,3) of 22.1). With 2 moves, OPT is at least 85, and the recorded line of CHX replays to 85. G1 and G2 on the 1 move version pick the 44 point chain. A 1 move challenge with target 45 is lost whatever the player does, and the solver says OPT 44 is below it.

**AT-206. The path ramps and mixes the lengths.** Type: Unit (TH29). Setup: the table of 22.3. Action: read the stops in order. Expected: the moves of stops 1 to 30 are 3, 3, 5, 3, 5, 3, 10, 5, 3, 10, 5, 3, 5, 10, 3, 5, 10, 3, 5, 10, 3, 10, 5, 3, 10, 5, 10, 5, 10, 10; no three stops in a row have the same length; within each length the tier never falls from one stop to the next of that length; the first 6 stops are tier 1 or 2; the last 5 are tier 4 or 5.

**The map (D-55)**

**AT-207. Stop states and the open rule.** Type: Unit (TH30). Setup: each beaten set below. Action: read the state of all 30 stops. Expected: MP1 to MP8 of 22.4, and also beaten {2, 3}: Next 1, open 4, 5 and 6, locked 7 to 30. A call to start a locked stop is refused. The open rule: a stop that is not beaten is open if and only if at most 3 unbeaten stops are before it (check for every set in AT-191 that is valid, and for 1,000 random reachable sets: beating stops only when open reaches exactly the valid sets).

**AT-208. Tapping a stop.** Type: Both. Setup: a profile with stops 1, 2 and 3 beaten (MP2). Action: tap stop 2 (beaten), stop 4 (next), stop 6 (open) and stop 9 (locked); on a card tap outside it, then Android back, then Play. Expected: stops 2, 4 and 6 open a card with "Challenge N", the moves ("3 moves", "5 moves" or "10 moves"), the target in the score format ("Reach 1,250" style), a "Beaten" mark for stop 2 only, and a Play button. Tapping outside or Android back closes the card and starts nothing. Play starts the attempt. Stop 9 opens no card and shows a short message ("Locked. Beat the stops before it first.") that goes away by itself. No sound plays. Nothing is saved by any of this.

**AT-209. Progress, all beaten, and saving.** Type: Both. Setup: no stops beaten. Action: beat stop 1, then stops 2 and 3; read the map; close and reopen the app; then (Unit) load a profile with all 30 beaten. Expected: "0 of 30", then "1 of 30", then "3 of 30"; stops beaten stay lit and the next one is marked. After reopening the same. With all 30: the progress text reads "All 30 beaten" ("30 of 30" is never shown), no Next marker is shown, and every stop is playable (a card opens for each).

**AT-210. Where the map is reached from.** Type: Play. Action: open it from the splash CHALLENGES button; from a win screen (Map); from a loss screen (Map); from a challenge's Pause (Map). Press Android back on it. Expected: the map opens each time with the Next stop in view, and the beaten stops lit. Back returns to the splash from every one. It is reached from nowhere else (not from a standard run's Pause, not from the end of run screen).

**Entry points, Home and Pause (D-56)**

**AT-211. The splash of version 2.** Type: Play. Setup: a saved run, and a fresh install. Action: look at the splash; tap CHALLENGES, back; HIGH SCORES, back; PLAY. Expected: five buttons in this order: PLAY, CHALLENGES, HIGH SCORES, INFO, ABOUT, then the coffee button below, all visible without scrolling on 360 x 640 dp and 360 x 720 dp in every skin. CHALLENGES opens the map and HIGH SCORES the list, each over the splash; back returns to the splash. The saved run and the records are unchanged afterwards (the files are byte for byte the same). With no saved run, PLAY still starts a new run and CHALLENGES creates none. The list shows the saved run as "Now playing" (AT-189).

**AT-212. Home in Pause keeps the run.** Type: Both. Setup: a run right after a chain, score 12,400, Undo enabled, at least 3 stars and 1 free booster held (NV1). Note the board, score, records, run highest tile, stars, free boosters held, peak score, Undo cost and the save files. Action: open Pause, tap Home; on the splash check the records; tap HIGH SCORES, back; tap CHALLENGES, win stop 1, Map, back; tap PLAY. Then repeat with the app swiped away while the splash shows (NV6). And repeat with a board that has no valid move (the offer would open). Expected:
- Home shows the splash with no confirmation.
- The run is saved and stays in progress. The high score list has no new row. The records are as noted.
- PLAY shows the play screen, not Pause, with everything exactly as noted (every booster reads Free, Undo gives the board from before the last chain). A drag and targeting were cancelled and are not restored.
- With no valid move, PLAY opens the no moves offer, as after a launch (GO7).
- Unit (TH18, TH31): the run and profile read from the save after Home are equal, field by field, to those read before, except the new beaten stop in the profile after stop 1 is won.

**AT-213. Pause in a challenge.** Type: Play. Setup: a challenge in progress after 1 move. Action: open Pause; check its entries; tap Resume; open Pause, tap Restart; make a move, open Pause, tap Map; open Pause again in a new attempt and tap Info, back, then Settings, back. Expected: Pause shows Resume, Restart, Map, Info, Settings and the Buy me a coffee row, in that order. It shows no New game and no Home. Resume continues the attempt exactly. Restart starts it again at once (no confirmation). Map shows the map and drops the attempt (no question). Info and Settings return to Pause with the attempt unchanged.

**AT-214. Pause in a standard run.** Type: Play. Setup: a run in progress. Action: open Pause and check its entries; tap New game, cancel; tap New game, confirm. Expected: Pause shows Resume, New game, Home, Info, Settings and the Buy me a coffee row, in that order. New game asks for confirmation as before (AT-96); Home does not (AT-212).

**AT-215. The coffee button on the new screens.** Type: Both. Setup: every skin. Action: look at the challenges map, the high score list, a challenge play screen, and the challenge win and loss screens, on a screen shape where the standard play screen shows the button. Then open a challenge's Pause and tap its Buy me a coffee row with the hand off captured (TH24). Expected: no button on any of those screens. The Pause row is there and makes exactly one hand off with the one address; coming back shows Pause as it was (AT-158), and the attempt continues.

**AT-216. Challenges leave the run, the records and the list alone.** Type: Unit (TH18, TH28). Setup: a saved run, a profile with Best Score 50,000, Best Tile exponent 12 and a list of 3 rows, nothing beaten. Action: win a challenge, lose a challenge, restart one, leave one with Map. Expected: after every step the run file and its copies are byte for byte as before; Best Score, Best Tile, the settings and the list are unchanged. Only the beaten list changes, and only on the first win of a stop.

**INFO guide (D-44)**

**AT-217. The version 2 INFO text.** Type: Both (the Unit part is AT-116). Setup: none. Action: open INFO in each skin and read IN4, IN7 and IN18 to IN23. Expected: the texts of section 21.2 exactly. IN18 shows a row of four 4s then 16 drawn by the skin's tile component, with the result tile set apart. No section is longer than 40 words or 3 sentences. The guide scrolls from IN1 to IN23. INFO is reachable from the splash, from a run's Pause and from a challenge's Pause, and back returns to where it was opened.

**AT-218. The date is always real (SEC-07, 11.9).** Type: Unit (TH27). Setup: a run with peak 5,000 and an empty list, in separate runs, with the phone date reading each value below when the run ends. Action: end the run (End run), then read the stored row, then save and load the profile. Expected: the row is entered with this date: "2026-12-05" gives "2026-12-05"; "1970-01-01" gives "2000-01-01"; "1999-12-31" gives "2000-01-01"; "" gives "2000-01-01"; "garbage" gives "2000-01-01"; "2026-13-45" gives "2000-01-01"; "-0001-01-01" gives "2000-01-01"; "10000-01-01" gives "9999-12-31"; "99999999-01-01" gives "9999-12-31". In every case one row is entered with its tile, the saved profile loads with that row (the list is not dropped, D-57), and the date is never empty beside a tile. With a 1970 clock and an older profile on disk, the newest profile still wins on the next launch, with the new row first and dated "2000-01-01".

## 20. Test hooks the acceptance tests need

For the contract in docs/ARCHITECTURE.md. The rules model (core and boosters) must offer these to tests. How they are shaped is the contract's choice.

**Setting up and reading state**

| # | Hook | Used by |
|---|---|---|
| TH1 | Build a run state directly: 40 values, score, Undo snapshot (40 values and points) or none, Best Score, Best Tile, run highest tile, free boosters used (D-46). | Most Unit tests |
| TH2 | Read the full state back: everything in TH1. | Most Unit tests |
| TH3 | Read derived values for the current board: H, B, the spawn window and floor, each booster's cost, whether each booster is free now, each booster's usability with the reason it is unusable (cannot afford, no snapshot, or nothing it could act on, 13.1), the stars, and the free boosters earned and held. | AT-34, AT-47, AT-49, AT-56, AT-57, AT-60, AT-109, AT-117, AT-125, AT-127 to AT-137, AT-143, AT-144 |
| TH4 | Override the section 18 constants for one test (for example the costs, or MAX_EXPONENT and MAX_SCORE_BITS). | AT-109 (d), AT-168 |

**Controlling randomness**

| # | Hook | Used by |
|---|---|---|
| TH5 | A seedable random number generator, one per run. Its state can be read, and restored. | AT-02, AT-04, AT-35, AT-36, AT-82, AT-84 |
| TH6 | Scripted spawns: a list of values used instead of random draws, in fill order (9.3). Every spawn path uses it: chain refill, Hammer refill, Double refill after a clear. | AT-31, AT-32, AT-38, AT-53, AT-67, AT-99, AT-101, AT-103, AT-144 |
| TH7 | Forced starting boards: the generator returns a given board on every attempt, and the attempt count can be read. | AT-03 |
| TH8 | Forced Shuffle arrangements: Shuffle returns a given arrangement on every attempt, and the attempt count can be read. | AT-72 |
| TH9 | The weighted draw on its own: draw number (0 to 99) plus window gives a value. | AT-35 |

**Acting and reading the result**

| # | Hook | Used by |
|---|---|---|
| TH10 | Commit any list of cells as a chain. The answer says accepted or refused, and a refusal changes nothing. | AT-12, AT-13, AT-25 to AT-30, AT-143, AT-159 to AT-161, AT-167, AT-168 |
| TH11 | Call any booster with its targets, whether or not it is usable. The answer says accepted or refused, and a refusal changes nothing. | AT-40, AT-59, AT-79, AT-84, AT-103, AT-143, AT-144 |
| TH12 | A move result that lists: points added; the charge, and whether a free booster was used (D-46); the result cell and value; the cleared chain cells; the small tiles cleared by D-38 (cells and values); the notice values, every value that left the spawn window in this move (D-45); the stars and free boosters this move earned; tile moves from gravity; spawned cells and values; whether the no moves offer opens; whether the run ended. The board view, the HUD and the clear notice (AT-104) need this too. | AT-17, AT-29 to AT-31, AT-36, AT-38, AT-99 to AT-103, AT-118 to AT-124, AT-127, AT-128, AT-132, AT-136 |

**Queries**

| # | Hook | Used by |
|---|---|---|
| TH13 | Has a valid move (D-15). | AT-02, AT-45, AT-70, AT-71, AT-143, AT-144, AT-159, AT-161, AT-167, AT-168 |
| TH14 | Joinable cells for a given chain (D-40), with the current score. | AT-105, AT-106, AT-143, AT-159, AT-160, AT-167, AT-168 |
| TH15 | Merge result (preview value) for a given list of values. | AT-26, AT-27, AT-90 |
| TH16 | The suggested rescue for the current state (D-42). | AT-47, AT-49, AT-109, AT-143, AT-144 |
| TH17 | Label format for an exponent, and score format for an exact score. | AT-85, AT-86, AT-88, AT-160 to AT-166 |

**Outside the rules model**

| # | Hook | Area | Used by |
|---|---|---|---|
| TH18 | Save a run and records to the save format, and load from given data, with the validation result. | save | AT-95, AT-125, AT-138, AT-139, AT-145, AT-159, AT-169 |
| TH19 | Hit test: finger position and tile pitch give a tile or none. | board | AT-21 |
| TH20 | A count of click requests made to the audio service. | audio | AT-98 |
| TH21 | Read the INFO content the screen shows: screen title, section titles, texts, example rows and result tiles. | ui | AT-116 |
| TH22 | Read the About screen's text and each license text it shows. | ui | AT-141, AT-142, AT-156 |
| TH23 | Hold back the save writer and release it, and read whether the board view has started showing the last move. | save, ui | AT-146 |
| TH24 | Capture the address each Buy me a coffee button hands to the system instead of opening a browser, count the hand offs, and make the hand off report failure. | ui | AT-157, AT-170, AT-171 |

**Version 2 (2026-12-05)**

Existing hooks grow:

- TH1 and TH2 also set and read: the chain stars, the chain free boosters, the peak score, and the star and free booster grants of the Undo snapshot (D-50, D-51).
- TH3 also reads: the D-45 stars, the chain stars, the total stars, the chain free boosters, and whether Undo would be free now (11.8, "held minus r").
- TH12 also reports for a committed chain: the length, the step, the variety, the length share, the variety share, the bonus, the points (sum plus bonus), the chain stars and chain free boosters earned, and the reward level and word (D-49). For a challenge move it reports the same without stars, plus the moves left, the queue positions and the drops (cell and value) in the order they landed.
- TH14 (joinable cells) uses the points, bonus included (D-37, AT-176).
- TH18 saves and loads the new run fields (chain stars, chain free boosters, peak score, snapshot grants) and the new profile fields (the high score list, the beaten challenges), with the validation result for each fault of AT-191.

New hooks:

| # | Hook | Area | Used by |
|---|---|---|---|
| TH25 | The chain bonus for a list of values or cells: tiles, step, different values, length share, variety share, bonus, points, merge result. Also the formula on its own: a sum and a share in, the bonus out, as whole numbers. | core | AT-172, AT-173, AT-174 |
| TH26 | The reward information of a chain, in progress or committed, in the standard game or a challenge: step, level, word, Mix of N or none, bonus, star flag, free booster flag. | core, ui | AT-177, AT-178, AT-201 |
| TH27 | The high score list: read the rows (score, tile exponent, date); end a run into it with a given peak score, tile and local date, by End run, by nothing usable, or by New game; make the list write fail; read the rows the list screen shows, with the saved run as the live row. | core, save, ui | AT-185 to AT-190, AT-216 |
| TH28 | A challenge session built from data (board, rows, queues, moves, target): commit a chain by cell list; call any booster (refused); read the score, moves left, board, queue positions, the Next tiles of every column, the status (playing, won, lost with its reason) and the move result; restart; hold back the beaten write (as TH23). | core | AT-193 to AT-198, AT-201, AT-203, AT-205, AT-216 |
| TH29 | The shipped challenge data (read the 30 stops with their tier, recorded line and all parts) and the solver and its measures for any challenge: OPT or best found, G1, G2, L2, R, the distinct moves with their points, the dead first move share, drop blind, order shuffles, bonus off, and replay of a recorded line. | core | AT-202 to AT-206 |
| TH30 | The map: the state of each of the 30 stops for a given beaten set, tapping a stop (card, message or start), the progress text. | ui | AT-207 to AT-210 |
| TH31 | Navigation: read the splash buttons and the entries of Pause in a standard run and in a challenge, and press Home, Restart and Map. | ui | AT-211 to AT-214 |

## 21. INFO guide (D-44)

Bart's decision (2026-10-14): INFO opens one full guide that gives the player everything they need to understand the game: chains, merging and rounding, scoring, falling and new tiles, the highlight, small tiles clearing, stars and free boosters, each booster, the out of moves offer and the run's end, the records, and where skins and sound are. It replaces How to play everywhere, Pause included. It keeps the 2026-10-13 rules: short sections, real tile examples in the current skin, and it opens only when tapped.

The How to play screen of 2026-10-13 (sections HP1 to HP7) is gone. Its content is inside the guide: HP1 is IN1, HP2 is IN2, HP5 is IN6 and IN7, and the rest is spread over the new sections.

**D-44. The INFO guide.**

### 21.1 Rules for the screen

- Only an INFO button opens it: one on the splash (D-47) and one in Pause, where it takes the place of How to play. No How to play button remains anywhere. It never opens by itself: not at launch, not at first launch, and not when a run starts or ends.
- The screen title is "Info". The buttons read INFO, as Bart wrote it; the casing in each skin follows DESIGN_SYSTEM.md.
- Android back and the screen's own close control both close it and return to where it was opened. From the splash it returns to the splash. From Pause it returns to Pause, so the run stays paused until the player taps Resume.
- It changes nothing. Board, score, stars, free boosters, Undo, records and settings stay exactly as they were. It is not a move.
- It follows the shared arrangement for menus and dialogs, drawn in the current skin's style: fonts, colors, panels and casing (Bart, 2026-10-10).
- It is one scrolling screen with the sections of 21.2 in order. Each section is a title of 1 to 4 words and 1 to 3 short sentences (at most 40 words), in the voice of How to play. There is no height limit: the guide is as long as its 23 sections, and it scrolls.
- Example rows are real tiles drawn by the current skin's tile component, with tile labels (D-31), never pictures. A chain row shows the chain tiles in drag order, then the result tile. The Double row shows the tile before the Double, then the tile after it. The result tile is set apart so the player can tell it is the result. The tiles are only an illustration: tapping or dragging them does nothing.
- The text is fixed. It holds no live numbers such as current prices or the score.
- The layout is a design system choice.

### 21.2 The text

Screen title: "Info". 23 sections, in this order. IN18 to IN23 were added on 2026-12-05 for version 2, and IN4 and IN7 were reworded. IN18 to IN23 follow IN17 so the numbers stay put for the contract, even though they are rules a player meets earlier. If Bart wants the chain bonus right after Points, only the order of this table changes.

| # | Title | Text | Example row | Result tile |
|---|---|---|---|---|
| IN1 | Make a chain | Slide across touching tiles, diagonals too, starting with two equal ones. Each next tile must match the last one or double it. A tile that does not fit simply does not join. | 2, 2, 4 | 8 |
| IN2 | Merge | Lift your finger to merge, or lift on one tile to cancel. The tiles add up and round down to a tile number, so 2, 2, 2 makes 4. The new tile lands where your chain ended. | 2, 2, 2 | 4 |
| IN3 | While you drag | While you drag, you see the tile your chain will make, and the tiles that can join next are highlighted. Slide back onto the previous tile to drop the last one. | none | none |
| IN4 | Points | A chain scores the sum of its tiles, so 2, 2, 2 scores 6 although it makes 4. Longer chains earn a bonus on top. Only chains score, and your score never drops below zero. | none | none |
| IN5 | New tiles | Tiles above fall into the gaps, and new tiles drop in from the top. New tiles are 2 to 16 at first and move up as your highest tile grows. | none | none |
| IN6 | Moving up | When your highest tile reaches 2K (2048), and each time it doubles after that, the smallest number stops dropping in and its tiles clear from the board. Cleared tiles score no points. | 1024, 1024 | 2K |
| IN7 | Stars | Each number that stops dropping in earns a star, and so does each chain of 8 or more tiles. Every 3 stars give a free booster: your next booster costs nothing. Stars and free boosters end with the run. | none | none |
| IN8 | Boosters | Boosters are paid from your score and never add points. Prices follow your highest tile, and a booster you can't afford is switched off. To cancel before you tap a tile, tap the booster again: nothing is charged. | none | none |
| IN9 | Hammer | Tap Hammer, then a tile to smash it. The tiles above fall and a new tile drops in. | none | none |
| IN10 | Swap | Tap Swap, then two tiles anywhere on the board, and they trade places. The two must be different numbers. | none | none |
| IN11 | Shuffle | Tap Shuffle to mix the same tiles into new places. You always get at least one move. | none | none |
| IN12 | Double | Tap Double, then a tile to double it, so 8 becomes 16. It costs twice as much as Hammer. | 8 | 16 |
| IN13 | Undo | Undo takes back your last chain and its points, and any booster used since. It goes back one step only, and what you paid stays paid. Your score without that chain's points must cover its price. | none | none |
| IN14 | Out of moves | When no two touching tiles match, play stops and you can pick any booster you can afford, with one marked as suggested. Or tap End run. If you can't afford any, the run ends. | none | none |
| IN15 | Records | Best score and Best tile are kept across runs, and spending never lowers them. When a run ends you see its score, its highest tile and New best if you beat your Best score. | none | none |
| IN16 | Saving and settings | Your run saves after every move, and Play takes you back to it. New game in Pause starts over. Pick a skin and turn sound on or off in Settings. | none | none |
| IN17 | Big numbers | Big tiles are shortened: 2048 shows as 2K, then come M, B, T and Q. After Q, labels go on with letters: aa, ab and so on. More letters means a bigger number. | none | none |
| IN18 | Chain bonus | Chains of 4 or more tiles earn bonus points on top of their sum, in steps at 4, 8, 12, 16 tiles and so on. A chain with 3 or more different numbers earns more. | 4, 4, 4, 4 | 16 |
| IN19 | Long chains | A chain of 8 or more tiles earns a star, and a chain of 16 or more also earns a free booster. Undo takes back the star and free booster that chain earned, so they cannot be earned twice. | none | none |
| IN20 | Challenges | Challenges are short puzzles. Reach the target score within the moves you are given, with no boosters. Try as often as you like. | none | none |
| IN21 | Next tiles | In a challenge, the tiles about to drop in are shown above each column, nearest first. Nothing is random, so you can plan around them. The nearest one lands lowest. | none | none |
| IN22 | The map | The map shows the 30 challenges as stops on a path. Beaten stops light up and the next one is marked. If you are stuck, three more stops stay open. | none | none |
| IN23 | High scores | High scores lists your 10 best runs on this phone, with the score, the highest tile and the date. A run is listed when it ends or when you start a new game. Challenges are not listed. | none | none |

Sizes: titles of 3, 1, 3, 1, 2, 2, 1, 1, 1, 1, 1, 1, 1, 3, 1, 3, 2, 2, 2, 1, 2, 2 and 2 words. Texts of 3, 3, 2, 3, 2, 2, 3, 3, 2, 2, 2, 2, 3, 3, 2, 3, 3, 2, 2, 3, 3, 3 and 3 sentences, and of 32, 37, 31, 35, 30, 32, 39, 38, 18, 19, 17, 19, 36, 34, 34, 30, 33, 35, 39, 23, 30, 30 and 37 words, 708 in all. IN17 was added on 2026-10-21 at the end, and IN18 to IN23 on 2026-12-05, so IN1 to IN16 keep their numbers and the contract's sections stay in place. IN4 (27 to 35 words) and IN7 (35 to 39 words) were reworded for version 2. Five example rows: four chains of 2 to 4 tiles plus the result (IN1, IN2, IN6 and IN18), and one Double (one tile plus the result). Booster names are those on the booster bar. "End run", "Out of moves", "Best score", "Best tile", "New best", "New game", "Pause", "Settings" and "Play" match the names on screen (DESIGN_SYSTEM.md 7.3 to 7.7 and the splash).

### 21.3 Checks against the rules

| Item | Check | Rules |
|---|---|---|
| IN1 row: 2, 2, 4 makes 8 | 2 equals 2, so the chain can start. 4 is double 2, so it joins. The sum, 8, is already a power of two, so the result is 8. | D-04, D-02 |
| IN1 "A tile that does not fit simply does not join" | A tile that breaks the joining rule never joins, and the chain stays as it was. | D-04 |
| IN2 row: 2, 2, 2 makes 4 | 2 equals 2, and the third 2 equals the last tile. The sum is 6, and the largest power of two not above 6 is 4. Same as M2. | D-04, D-02 |
| IN2 "lift on one tile to cancel" | A tile that breaks the rules never joins, so a chain of 1 tile is the only one that cancels. Lifting with 2 or more commits. | D-04, D-06 |
| IN2 "lands where your chain ended" | The result goes in the chain's last cell. | D-09 step 3 |
| IN3 | The preview shows the result from 2 tiles on. The highlight marks exactly the tiles that would join. Moving onto the tile just before the last removes the last one. | D-03, D-40, D-05 |
| IN4 | Points are the sum of the tiles, not the result: 2, 2, 2 scores 6 and makes 4 (M2). Chains of 4 or more tiles add the chain bonus on top (IN18). Only committed chains add points. The score never goes below zero. | D-18, D-02, D-30, D-48 |
| IN5 | Tiles above fall into the emptied cells and new tiles fill from the top. The spawn window is 2, 4, 8, 16 for the starting board and while the highest tile is 1024 or less, then moves up one step each time the highest tile doubles. | D-09, D-10, D-11, D-14 |
| IN6 row: 1024, 1024 makes 2K | An equal pair. The sum, 2048, is already a power of two. 1024 shows in full and 2048 as "2K". This merge is the first clear (SC2). | D-04, D-02, D-31, D-38 |
| IN6 "reaches 2K, and each time it doubles after that" | The window floor is 2 until H reaches 2048, then H / 512, so it rises at 2048 and at each doubling after. The value below the new floor stops spawning and every tile of it clears, scoring nothing. | D-10, D-38 |
| IN7 | A star for each value that leaves the spawn window for the first time in a run (Hammer and Undo never earn one twice), and one for each chain of 8 or more tiles. Every 3 stars earn a free booster, which goes to the next booster used, automatically. Unused ones and the stars end with the run. | D-45, D-46, D-50 |
| IN8 | Boosters are paid from the score and add no points. Costs come from the highest tile (B). A booster that is not affordable is visibly disabled. Cancelling targeting charges nothing. | D-18, D-20, D-21, D-22, 13.1 |
| IN9 | Hammer removes one tile, the tiles above fall one cell, and one new tile spawns at the top of that column. | D-23 |
| IN10 | Swap works on any two tiles anywhere. A tile with the same value as the selected one cannot be picked. | D-24 |
| IN11 | Shuffle keeps every value and rearranges them, and it always leaves a valid move on any board real play can reach. | D-25 |
| IN12 row: 8 makes 16 | Double doubles one tile in place. | D-26 |
| IN12 "twice as much as Hammer" | Double costs 2 x B, Hammer costs B. | D-20 |
| IN13 | Undo restores the board from before the last chain, which also takes back any booster used since, and takes off that chain's points. Every cost paid stays spent, Undo's own included. One step only. It is usable only when the score minus the chain's points is at least the Undo cost. | D-27, D-28 |
| IN14 | No valid move means no two touching tiles are equal. The offer shows every usable booster, marks the suggested rescue, and offers End run. The run ends at once when nothing is usable. | D-15, D-19, D-42 |
| IN15 | Best Score and Best Tile are saved outside the run and never go down. The end of run screen shows the final score, this run's highest tile and the New best badge when the run beat the Best Score it began with. | D-16, D-17, D-41, 12.3 |
| IN16 | The run saves as soon as each move resolves. PLAY continues the saved run. New game during a run is in Pause. Sound and skin are in Settings. | D-33, D-47, D-34, section 4 (Persistence) |
| IN17 | Labels from 2048 on are a number plus a suffix per step of 1024: K, M, B, T, Q, then two lowercase letters (aa, ab and on), then three. One letter is smaller than two, two smaller than three. | D-31 |
| IN18 row: 4, 4, 4, 4 makes 16 | An equal run of 4 tiles. The sum, 16, is already a power of two, so the result is 16. It is step 1, so it earns a bonus (CB2: 2 points). The bonus is on top of the sum and never changes the result. | D-04, D-02, D-48 |
| IN18 "steps at 4, 8, 12, 16 tiles" | The length share rises with the step, the tiles divided by 4 rounded down. "Earns more" for 3 or more different numbers is the variety share. | D-48 |
| IN19 | 8 or more tiles earn 1 chain star, 16 or more also earn 1 chain free booster. Undo takes them back so they cannot be earned twice. | D-50 |
| IN20 | A challenge has a score target and a move limit, no boosters, and free retries. | D-53 |
| IN21 | The Next tiles of each column are its queue's next 3. The first lands lowest. No random part. | D-52 |
| IN22 | 30 stops. Beaten ones are lit and the lowest unbeaten one is marked. A stop is open with at most 3 unbeaten stops before it, so "three more stops" are open after the next one. | D-55 |
| IN23 | The list holds 10 rows with the peak score, highest tile and date. A run enters when it ends or on New game, not for a challenge. | D-51 |

Simplified on purpose. Each of these lines is true but leaves out a rare case:

- IN2 does not say that the new tile can then fall (G2).
- IN3: the preview shows only from 2 tiles on.
- IN5 "move up as your highest tile grows": they start moving at 2K, and hammering the highest tile lowers them again.
- IN6 and IN7: a jump of two steps at once clears two numbers and earns two stars (CL3). After a Hammer lowers the highest tile, a smaller number can drop in again until the highest tile climbs back. The clear notice always shows exactly what happened.
- IN8 "Prices follow your highest tile": they never go below the 128 level (COST_BASIS_MIN). While a free booster is held every price reads Free.
- IN11 "always": on a hand edited board with no two equal tiles, no arrangement can help (13.5).
- IN13: Undo also brings back tiles the chain cleared, and keeps the stars and records.
- IN14 "you can afford" means usable (13.1). A held free booster makes every booster affordable. "One marked as suggested" is true whenever Shuffle or Undo is usable, which with the section 18 costs is every time the offer opens on a real board (D-42).
- IN11 and IN14: at the far ceiling (D-37), a matching pair whose merge or points would pass it does not count as a move, and Shuffle may find none. No player is expected to get there (about 32 years of play at Bart's pace).
- IN17 does not say that the score uses the same letters once it passes 10 digits (D-32), that two letters become three after zz, or which letters are left out (l and o). "More letters means a bigger number" holds between suffix lengths; within one length, alphabet order is size order.
- IN15 "if you beat your Best score": the Best Score from when the run began. A run that only equals it gets no badge.
- IN16 "starts over": New game asks to confirm first (D-34). IN16 does not mention Home in Pause, which keeps the run and shows the splash (D-56).
- IN18 does not give the shares or the rounding, or say that the merge result stays the same. The score and the reward on screen show the bonus.
- IN19 says "a star" for 8 or more tiles and does not say that a 16 tile chain also earns the star, or that the stars count toward the free boosters of IN7.
- IN22 "three more stops stay open": the first 4 unbeaten stops are open, so it is the next stop and three more.
- IN20 and IN21 do not say how the queues repeat. IN23 does not describe the seeded row of a version 1 player.

Reasoning:

- Bart asked for one guide with everything the player needs. 23 short sections, each about one thing, are easier to scan than a few long ones. Each stays close to How to play's two sentences: at most three.
- The sections follow the order the player meets the rules: chain, merge, drag help, score, new tiles, moving up, stars, boosters, out of moves, records, saving and settings.
- Each booster has its own section, because Bart asked for each one: what it does, that it is paid from the score, how prices behave, and Undo's limits.
- Real tiles in the current skin show the player the exact tiles they will play with, including a label like "2K".
- Each example is the simplest one that shows its rule: IN1 a sum that is already a power of two, IN2 the rounding case, IN6 the first clear and the first star, IN12 a Double.
- No live numbers, so the text is always right, whatever the state of the run.

## 22. Version 2: challenges, the map and the way in (D-52 to D-56)

Bart's request (2026-12-05): beside the standard puzzle, a set of challenges in which the player must figure out how to reach a score in 3, 5 or 10 moves. The numbers that drop in are not random. They are built to be difficult and to need thinking ahead. A map shows progress: a winding path with one stop per challenge, beaten stops lit, the next one marked, and tapping a stop plays that challenge. Bart chose: the map is a challenge path, the tiles that will drop are shown, and there are 30 challenges, 10 of each length.

The standard game keeps every rule it had (D-12 included: its spawns stay random and fill column by column). A challenge shares these rules with it: the chain rules (section 6), the merge result (section 7), the preview and the joinable highlight, and the chain bonus (D-48, D-49 without stars). Nothing else.

### 22.1 What a challenge is made of (D-52)

**D-52. The parts of a challenge.**

| Part | What it is |
|---|---|
| Stop | Its number from 1 to 30, which is its place on the map and the order the player meets it. |
| Moves | The move limit: 3, 5 or 10 (CHALLENGE_MOVES). The rules model accepts any whole number of 1 or more, so tests can use small ones. |
| Target | The score to reach: a whole number of 1 or more. It uses the chain bonus, so it counts points, not sums. |
| Rows | The board height. The columns are always 5 (tile sizes and every screen width depend on it). The rules model takes 4 to 8 rows. The 30 stops use 5 or 6 (section 22.3), so a person can hold the whole board in mind and the Next tiles have room above it. |
| Board | Every cell holds a tile: a power of two of 2 or more. The board has a valid move. |
| Queues | One fixed list of tiles per column, 5 in all. Each tile is a power of two of 2 or more. The 30 stops use queues of 6 to 30 tiles (QUEUE_MIN_LENGTH, QUEUE_MAX_LENGTH). The rules model accepts 1 or more. |
| Recorded line | One winning line found by the generator: a list of chains that, replayed on the rules model, reaches the target within the moves. It is data for tests. The player never sees it. |
| Tier | The difficulty class of section 22.3. |

A challenge has no random part at all. The same moves always give the same result, so the rules model needs no random number generator for it, and a seed is never involved.

**How the drops work.**

- Each column has its own queue and its own position in it. A position is how many tiles of the queue have already dropped. Every attempt starts at position 0.
- After a chain, gravity runs as in section 8 (tiles fall straight down in each column). Then each column that has empty cells refills from the top, one tile at a time, taking its queue's next tiles in order. A tile enters at the top and falls to the lowest empty cell, so the first tile taken lands lowest, the next one above it, and so on.
- The columns are independent. The order in which the columns refill does not matter.
- The queue repeats. After the last tile the position goes back to the first tile, so a queue never runs out. The standard game's fill order (D-12) does not apply.

**What the player sees: the Next tiles.** Above every column, the next 3 tiles of its queue (NEXT_TILES_SHOWN), the next one to drop nearest the board and the later ones above it. When the queue is about to repeat, the first tiles show again after the last one. A column with 2 empty cells after a chain gets exactly the first 2 tiles shown above it, the first one on the lower cell. They are only a display: tapping or dragging them does nothing. How they look is a design system choice.

**Worked example CHX.** A small board for tests. It is not one of the 30 stops, and its limit of 2 moves is not a shipped limit. Board X (4 rows, columns 0 to 4):

```
row 0:   2   4   2   4   2
row 1:   8  16   8  16   8
row 2:   2   4   2   4   2
row 3:   8   8   8  16   8
```

Queues (first tile first, each repeats after its last): column 0: 4, 2, 8, 4, 2, 8. Column 1: 4, 8, 2, 4, 8, 2. Column 2: 8, 2, 4, 8, 2, 4. Column 3: 2, 4, 8, 2, 4, 8. Column 4: 4, 2, 4, 2, 4, 2. Moves 2, target 85. The Next tiles at the start, nearest first: column 0: 4, 2, 8; column 1: 4, 8, 2; column 2: 8, 2, 4; column 3: 2, 4, 8; column 4: 4, 2, 4.

Move 1: the chain (0,3), (1,3), (2,3), (3,3), which is 8, 8, 8, 16. It is valid: 8 equals 8, 8 equals 8, and 16 is double 8. Sum 40. Result 32 (the largest power of two not above 40) on (3,3). Four tiles is step 1, 10 percent, and 2 different values give no variety share, so the bonus is (40 x 10 + 50) divided by 100 = 4, and the points are 44. Score 44, 1 move left. Cells (0,3), (1,3) and (2,3) are emptied. Columns 0, 1 and 2 each fall by one cell and take one tile from their queue at the top: 4 on (0,0), 4 on (1,0), 8 on (2,0). The board is now:

```
row 0:   4   4   8   4   2
row 1:   2   4   2  16   8
row 2:   8  16   8   4   2
row 3:   2   4   2  32   8
```

Queue positions: columns 0, 1 and 2 at 1, columns 3 and 4 at 0. The Next tiles: column 0: 2, 8, 4; column 1: 8, 2, 4; column 2: 2, 4, 8; column 3: 2, 4, 8; column 4: 4, 2, 4.

Move 2: the chain (0,0), (1,0), (1,1), (0,2), (1,2), which is 4, 4, 4, 8, 16. It is valid: (1,1) touches (0,2) diagonally, 8 is double 4 and 16 is double 8. Sum 36, result 32 on (1,2). Five tiles is step 1 (10 percent) and 3 different values add 5, so the share is 15 percent and the bonus is (36 x 15 + 50) divided by 100 = 5. Points 41. Score 85, which reaches the target of 85. The attempt is won. (The board still finishes the move: column 0 loses 2 tiles and takes 2, 8 lands on (0,0) and 2 on (0,1), the 2 first, lowest. Column 1 loses 2 tiles and takes 8 then 2, with 8 on (1,1) and 2 on (1,0).) The board after it:

```
row 0:   8   2   8   4   2
row 1:   2   8   2  16   8
row 2:   2  32   8   4   2
row 3:   2   4   2  32   8
```

Queue positions: columns 0 and 1 at 3, column 2 at 1, columns 3 and 4 at 0.

Variations: with target 90 the same two moves end at 85 with 0 moves left, which is a loss ("Out of moves"). With column 0's queue starting 8, 2, 8, 4, 2, 8, the one chain (0,3), (1,3) of 8, 8 (points 16, result 16 on (1,3)) leaves a board with no valid move and 1 move left, which is a loss ("No moves left"): column 0 reads 8, 2, 8, 2.

### 22.2 Rules inside a challenge (D-53)

**D-53. Playing a challenge.**

Same as the standard game:

- Chains: the joining rule, backtracking, the hit area, one finger, lifting (sections 6.1 to 6.5). The merge result and the live preview (section 7). The joinable highlight (6.7). The click (D-36).
- Points: the sum plus the chain bonus (D-48), shown with the rewards of D-49. The score starts at 0 and only goes up.
- The valid move test is the touching equal pair of D-15. Values in a challenge stay far below the ceiling of D-37, so the ceiling never applies.

Not in a challenge:

- No boosters and no Undo: the booster bar is not shown. There is no free booster.
- No stars and no chain stars, and no star or free booster marks (D-49, D-50).
- No spawn window, no random numbers, and no small tile clearing (D-38). Tiles drop from the queues only (D-52).
- No Best Score, Best Tile, run highest tile or high score list. A challenge never touches the records (11.9).
- No Undo snapshot and no save of the attempt.

**A move.** A move is a committed chain. A chain cancelled at 1 tile is not a move. It resolves in this order:

1. Add the points to the score.
2. Put the merge result in the chain's last cell and empty the other chain cells.
3. Gravity (section 8, step 5).
4. Drops from the queues (D-52).
5. Moves left goes down by 1.
6. Win and loss check.

**Win and loss.**

- Won: after a move resolves, the score is at least the target. This is checked first, so a chain that reaches the target on the last move is a win, and the drops still happen before the win shows.
- Lost, if not won: the moves left are 0 ("Out of moves"), or the board has no valid move ("No moves left"). The reason shows on the loss screen. When both are true, it shows "Out of moves".
- Nothing else ends an attempt. There is no timer.

**Tries.** Unlimited and free. Restart and Try again put the attempt back at its start: the board, the queue positions at 0, the score 0 and all the moves. Nothing is counted.

**Saving.**

- An attempt is never saved. Leaving it (Pause, then Map; the app closed or killed) drops it. Pressing the phone's home button keeps it while the app stays alive, like a run (SP3); a drag in progress is cancelled (6.5). If the system ends the app, the next launch shows the splash.
- The standard run's saved files are never read or written by a challenge. A run saved when the player left it is still there afterwards, unchanged, whatever happened in the challenges.
- What is kept: which challenges are beaten, and nothing more. No best score, no number of tries, no best moves. A win writes the stop into the beaten list at once, before the win screen shows. Winning an already beaten stop changes nothing. Keeping more would need new screens and new rules for no clear gain.

**What the play screen shows.** The challenge number (for example "Challenge 7 of 30"), the score, the target, the moves left, the board, the Next tiles above each column (D-52), and a Pause button. It shows no booster bar, no stars, no Best Score and no Buy me a coffee button (15.5). How it looks is a design system choice.

**The end of an attempt.**

| Result | What the player sees | The choices |
|---|---|---|
| Won | "Challenge beaten", the score and the target | "Next challenge", which plays the stop after this one (shown only when there is one: not after stop 30), and "Map". |
| Lost | "Out of moves" or "No moves left", the score and the target | "Try again" and "Map". |

Android back on either screen goes to the map. "Next challenge" is never locked. The stop being played was open or beaten, so at most 3 unbeaten stops came before it, and winning it leaves at most that many before the stop after it. By the rule of D-55 the next stop is therefore open or beaten, and it plays at once. It can also be a stop that was already beaten.

**Pause in a challenge** shows: Resume, Restart, Map, Info, Settings and the Buy me a coffee row (15.5). Restart puts the attempt back at its start with no confirmation. Map leaves the attempt, dropped, with no confirmation, because tries are free. Info and Settings open and close as in a run. Pause never shows New game or Home in a challenge.

Worked examples, on CHX of 22.1 with its target of 85 and 2 moves unless stated:

| # | Situation | Result |
|---|---|---|
| CH1 | The two chains of CHX. | After move 1: score 44, 1 move left, no result. After move 2: score 85, which equals the target. Won. Beaten written. |
| CH2 | Target 90, the same two chains. | After move 2: score 85, 0 moves left. Lost, "Out of moves". |
| CH3 | A first chain (0,3), (1,3) with column 0's queue starting 8. | Score 16, 1 move left, no valid move. Lost, "No moves left". |
| CH4 | After CH2, Try again. | Score 0, 2 moves left, queue positions 0, the start board. The same drops come in the same order. |
| CH5 | Target 44, the first chain of CHX. | After move 1: score 44, equal to the target. Won with 1 move unused. |
| CH6 | A 2 tile chain is dragged and lifted after one tile (cancel). | Not a move: moves left unchanged. |
| CH7 | A chain of eight 4s (CB5) in a challenge. | Points 37 (sum 32 and bonus 5). The reward "Great +5" shows (D-49). No star and no star mark. |

### 22.3 Difficulty criteria and the 30 stops (D-54)

The designer does not write the 30 boards. The core-logic-dev builds a solver and a generator that find boards meeting these criteria, with tests that prove it (AT-202 to AT-206). The result is fixed data shipped in the game, not generated while playing.

**Words used.**

- A **distinct move** is a chain counted once for its set of cells and its last cell. Two chains with the same cells and the same last cell make the same board and the same points. (The order inside the chain can differ.)
- **OPT** is the best score any line of M moves can reach on the start board. A line stops early when no valid move is left.
- **Dead first move:** a distinct first move after which no line of the remaining moves reaches the target.
- **Greedy by points (G1):** at every move takes the chain with the most points. A tie goes to the chain with more tiles, then to the chain whose cell list comes first in reading order (row 0 left to right, then row 1, and so on, comparing cell by cell).
- **Longest chain (G2):** takes the chain with the most tiles. A tie goes to more points, then reading order.
- **Lookahead (L2):** at every move takes the first chain of the best 2 move line (the most total points), with the same tie order. With 1 move left it plays like G1.
- **Random player (R):** one playout per seed s from 1 to 10,000, with one Godot RandomNumberGenerator whose seed is set to s and which is used for the whole playout, in this exact order. At every move: (1) list the start cells in reading order (row 0 left to right, then row 1, and so on): every cell that touches a tile of equal value. If there are none, the playout ends. (2) Draw `randi_range(0, n - 1)` with n the number of start cells and take that cell as the first tile. (3) Repeat: list the joinable cells for the chain so far in reading order (D-40). If there are none, stop. If the chain has 2 or more tiles, draw `randi_range(0, 1)` as the stop coin, and stop on 0. Then draw `randi_range(0, m - 1)` with m the number of joinable cells and add that cell. The coin is drawn only when the list is not empty and the chain has 2 or more tiles. The chain commits when it stops. The playout ends when the moves run out, the target is reached or no move is left.
- **Dropped tile:** a tile that entered from a queue. A merge result counts as a dropped tile when any tile of the chain that made it was a dropped tile (directly or through earlier merges). A chain "uses a dropped tile" when any of its cells holds a dropped tile.
- **Drop blind:** every tile that drops in is replaced by a blocker: a tile that matches nothing (never equal to a neighbor, never anyone's double, so it can never join a chain) and that falls with gravity like any tile. It is never removed. The board and the queue order are not changed otherwise.
- **The target from a share:** target = the share of OPT (or of BF for 10 moves) times OPT divided by 100, rounded up to a whole number: `(share x OPT + 99) / 100` in whole numbers. The recorded line must score at least the target (not exactly it). OPT is at least the target, so it is reachable.
- **Order shuffle:** every column's queue is shuffled with a seed (seeds 1 to 10 give 10 shuffles). The board is not changed.
- **Bonus off:** the chain bonus tables are zero (TH4).

**What the solver may claim, for each length.** A 10 move search cannot be exhaustive, so the claims differ and must never be overstated:

| Moves | The solver proves | Everything else |
|---|---|---|
| 3 | OPT exactly, by a full search of every distinct move at every step. Pruning is allowed only when it cannot lose a better line. Every count (dead first moves, drop blind, order shuffles, bonus off) is exact. | G1, G2, L2 and R are run, not proved. |
| 5 | OPT exactly, as for 3 moves, when the exact search finishes inside the time budget (about 20 minutes per stop). If it does not finish, the stop falls to step 1 of the ladder below: its OPT becomes "best found", its dead first move count, drop blind, order shuffles and bonus off checks become "budgeted, not proved", and the report says so. | The same. |
| 10 | Only that the target is beatable: the recorded line replays on the rules model and reaches the target within 10 moves. It also reports BF, the best score of its strongest search (for example a beam search), and says "best found", never "optimal". | The checks marked "budgeted" use the same search with the same width and call a result below the target "not found", which is evidence and not proof. |

**The criteria.** Every stop has a tier from 1 to 5 (the table below). The thresholds depend on the tier and on the length.

| Criterion | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Tier 5 |
|---|---|---|---|---|---|
| Target, as a share of OPT. 3 moves | 80 percent | 85 | 90 | 95 | 100 |
| 5 moves | 75 | 80 | 85 | 90 | 95 |
| 10 moves, a share of BF | 70 | 75 | 80 | 85 | 90 |
| G1 and G2 each score at most this share of the target | 90 | 85 | 80 | 75 | 70 |
| L2 scores below the target | no need | no need | yes | yes | yes |
| R reaches the target in at most this share of 10,000 playouts | 5 percent | 3 | 2 | 1 | 0.5 |
| Dead first moves, at least. 3 moves | 50 percent | 60 | 70 | 80 | 85 |
| 5 moves | 40 | 50 | 60 | 70 | 75 |
| 10 moves (budgeted) | 30 | 40 | 50 | 60 | 65 |
| Chains in the recorded line that use a tile that dropped in. 3 moves | 1 | 1 | 2 | 2 | 2 |
| 5 moves | 2 | 2 | 3 | 3 | 4 |
| 10 moves | 4 | 5 | 6 | 7 | 8 |
| Order shuffles below the target, at least (of 10) | 6 | 7 | 8 | 9 | 10 |
| Drop blind best score below the target | yes | yes | yes | yes | yes |
| Bonus off best score below the target | no need | yes | yes | yes | yes |
| A chain in the recorded line with 4 or more tiles and 3 or more different values | no need | no need | yes | yes | yes |
| A chain in the recorded line with at least this many tiles. 3 moves | none | none | none | 6 | 8 |
| 5 and 10 moves | none | none | none | 8 | 12 |

These hold for every stop, whatever its tier:

1. Beatable: the recorded line replays on the rules model and reaches the target within the moves.
2. The puzzle needs its moves. Two forms:
   - **Weak form, every stop:** the recorded line without its last chain scores below the target. So the last chain of the line is needed.
   - **Strong form:** OPT of one move fewer is below the target. It is required for 3 move stops of every tier, and for 5 move stops of tiers 3, 4 and 5. It is not required for 5 move stops of tiers 1 and 2, nor for any 10 move stop (the target shares there leave too little room: at tier 1 the last move would have to be worth more than 25 or 30 percent of the score, more than an even share). For 10 moves the report still records the budgeted best of 9 moves and whether it is below the target, but it fails nothing.
3. The start board has a valid move, 5 columns, and 5 or 6 rows.
4. Every tile on the board and in the queues is a power of two from 2 up to the tier's highest tile (table below), and every power of two in that range appears at least once on the board or in the queues. So at least 4 different values appear, enough for the variety bonus.
5. Every queue has 6 to 30 tiles.
6. Greedy fails: G1 and G2 score below the target (the tier share in the table is a stronger form of this).

Why these criteria, in plain words:

- "Think through what comes next" is measured by the drop criteria. If the winning line needs tiles that dropped in (the drop count), the Next tiles matter. If the target cannot be reached once the dropped tiles are blockers, the drops are not decoration. If shuffling the queues usually breaks the win, the order of the drops matters, so the player has to read the Next tiles and not just the board.
- "Difficult" is measured by the players that do not think ahead. G1, G2 and R must fail, and from tier 3 L2 must fail too, so a player who sees only two moves ahead is not enough.
- "Fair" is measured by beatability and by the shares. The target is a share of the best score the solver finds, so it is reachable. Tier 5 on 3 or 5 moves asks for the best (3 moves) or near the best (5 moves) line, which a person can find with care because the board is small.
- The chain bonus is the heart of it. From tier 2 the bonus must matter, from tier 3 the winning line holds a varied chain, and from tier 4 a long one, so the player learns to build chains of 6, 8 and 12 tiles.
- The first moves matter. Dead first moves make the player think before the first chain, not after.

**The 30 stops.** The player meets them in this order. The lengths are mixed so the path ramps, with no 10 of one length in a row. "Place" counts the stops of the same length: the first 3 move stop is place 1, and so on. The tier comes from the place: places 1 and 2 are tier 1, 3 and 4 tier 2, 5 and 6 tier 3, 7 and 8 tier 4, 9 and 10 tier 5. The highest tile is for the board and the queues: tier 1 and 2 use up to 16, tiers 3 and 4 up to 32, and tier 5 up to 64.

| Stop | Moves | Place | Tier | Rows | Highest tile |
|---|---|---|---|---|---|
| 1 | 3 | 1 | 1 | 5 | 16 |
| 2 | 3 | 2 | 1 | 5 | 16 |
| 3 | 5 | 1 | 1 | 5 | 16 |
| 4 | 3 | 3 | 2 | 5 | 16 |
| 5 | 5 | 2 | 1 | 5 | 16 |
| 6 | 3 | 4 | 2 | 5 | 16 |
| 7 | 10 | 1 | 1 | 6 | 16 |
| 8 | 5 | 3 | 2 | 5 | 16 |
| 9 | 3 | 5 | 3 | 5 | 32 |
| 10 | 10 | 2 | 1 | 6 | 16 |
| 11 | 5 | 4 | 2 | 5 | 16 |
| 12 | 3 | 6 | 3 | 5 | 32 |
| 13 | 5 | 5 | 3 | 6 | 32 |
| 14 | 10 | 3 | 2 | 6 | 16 |
| 15 | 3 | 7 | 4 | 5 | 32 |
| 16 | 5 | 6 | 3 | 6 | 32 |
| 17 | 10 | 4 | 2 | 6 | 16 |
| 18 | 3 | 8 | 4 | 5 | 32 |
| 19 | 5 | 7 | 4 | 6 | 32 |
| 20 | 10 | 5 | 3 | 6 | 32 |
| 21 | 3 | 9 | 5 | 5 | 64 |
| 22 | 10 | 6 | 3 | 6 | 32 |
| 23 | 5 | 8 | 4 | 6 | 32 |
| 24 | 3 | 10 | 5 | 5 | 64 |
| 25 | 10 | 7 | 4 | 6 | 32 |
| 26 | 5 | 9 | 5 | 6 | 64 |
| 27 | 10 | 8 | 4 | 6 | 32 |
| 28 | 5 | 10 | 5 | 6 | 64 |
| 29 | 10 | 9 | 5 | 6 | 64 |
| 30 | 10 | 10 | 5 | 6 | 64 |

Counts: 10 stops of 3 moves (1, 2, 4, 6, 9, 12, 15, 18, 21, 24), 10 of 5 moves (3, 5, 8, 11, 13, 16, 19, 23, 26, 28) and 10 of 10 moves (7, 10, 14, 17, 20, 22, 25, 27, 29, 30). The 3 and 5 move stops use 5 rows, except that the 5 move stops from place 5 on use 6. All 10 move stops use 6.

**How the difficulty rises.** Inside each length it rises every two places, by the tier. Across lengths a stop can sit up to 2 tiers below an earlier stop of another length (stop 10 is tier 1 after stop 9 at tier 3), because a 10 move puzzle is a different kind of work, longer rather than stricter. Nothing more is claimed across lengths. The first 6 stops are all tier 1 or 2, the last 5 are tiers 4 and 5.

**Working definitions of the Java tool (2026-12-06).** The solver and generator are plain Java (tools/challenges/, approved by Bart on 2026-12-06). Java cannot reproduce Godot's RandomNumberGenerator, so these choices are fixed, and tools/challenges/README.md lists them too:

- Tie order: a distinct move has no single drag order, so its cell list is its cells in reading order, and ties compare those lists cell by cell, then the last cell. L2 ties go to the best 2 move total, then the first chain's points, tiles, reading order.
- R: SplitMix64 seeded with the playout number s (1 to 10,000) replaces Godot's generator. `randi_range(a, b)` is `a + (next value as unsigned) mod (b - a + 1)`. The draw order is the one above. A stop checks that R gives the same win count when run twice.
- Order shuffles: `java.util.Random` with seeds 1 to 10, each column shuffled in turn by Fisher-Yates from the end (`j = nextInt(i + 1)`).
- Budgeted checks (10 moves, and 5 moves under ladder step 1): a beam search of width 40, ranked by score plus half the relaxed bound of the next chain. Every budgeted check of that stop uses the same width. For 10 moves a dead first move is a first move followed by the same beam over the other 9 moves.
- Ladder floors are the table's. For the "at most" thresholds (G1, G2, R) the only cap is the table's (95 percent, 10 percent), because "the as written value of the tier under it" has a clear meaning only for the "at least" thresholds.
- Step 2 is used for 5 move stops only. A 3 move stop always keeps the strong form (stricter than the ladder allows, and fine).

**When a criterion cannot be met: the relaxation ladder.** The solver is slow, so the generator gets a time budget of about 20 minutes of search per stop. If it finds no board that meets every criterion as written inside that budget, the core-logic-dev may apply the steps below, in this order, without asking the designer. After each step it searches again with a fresh budget. Each step is used once per stop unless it says otherwise, and no step may take a value past its floor.

| Step | What is relaxed | By how much | Floor |
|---|---|---|---|
| 1 | 5 move stops only: the exact search is replaced by a budgeted one (OPT becomes "best found"). All checks of that stop are labelled "budgeted, not proved". | n/a | n/a |
| 2 | The strong form of criterion 2 (OPT of one move fewer below the target) is dropped. | The weak form stays. | n/a |
| 3 | Order shuffles below the target, at least (of 10). | 1 fewer | 5 |
| 4 | Dead first moves, at least. May be used twice. | 5 points less each time | 3 moves: 40 percent. 5 moves: 30. 10 moves: 20. |
| 5 | Chains in the recorded line that use a dropped tile. | 1 fewer | 3 moves: 1. 5 moves: 2. 10 moves: 3. |
| 6 | The long chain in the recorded line (tiers 4 and 5 only). | 2 tiles fewer | 3 moves: 5 at tier 4, 6 at tier 5. 5 and 10 moves: 6 at tier 4, 10 at tier 5. |
| 7 | R's limit on playouts that reach the target. | Doubled | 10 percent |
| 8 | The share G1 and G2 may reach of the target. | 5 points more | 95 percent (they must still be below the target) |
| 9 | The target share of OPT (or BF). May be used twice. | 5 points less each time | 70 percent for 3 and 5 moves, 60 percent for 10 moves |
| 10 | The bonus off check, tiers 2 and 3 only, becomes "no need". | n/a | n/a |

Two limits on the whole ladder. A relaxed value never goes below the as written value of the tier under it for the same length (the ramp must stay in order). And if every step is used and there is still no board, the core-logic-dev stops and reports to the designer with the numbers reached. Nothing else is relaxed without the designer.

**Never relaxed:**
- Beatable: the recorded line replays and reaches at least the target within the moves.
- The structural rules: criteria 3, 4 and 5 (valid start board, 5 columns, 5 or 6 rows, values and coverage, queue lengths), and the stop table of this section (moves, rows, tier, highest tile).
- G1 and G2 score below the target.
- Drop blind: the best score is below the target.
- The weak form of criterion 2.
- The variety chain in the recorded line (tiers 3 to 5), the bonus off check at tiers 4 and 5, and L2 below the target from tier 3 (for 10 moves, "budgeted" is all that is claimed).
- The target formula: share of OPT or BF, rounded up.
- The data is fixed and deterministic.

**What the report must record, for every stop.** One entry per stop with: the claim kind (exact or best found, per length, and whether the 5 move exact search finished), the search time and the number of boards tried, and, for every criterion above, the value reached, the threshold as written in the tier table, and the threshold used. Each criterion is marked "met as written" or "met by ladder step N (written X, used Y)". The entry lists every ladder step applied and how often. A criterion that is missing from the report is a failure. A stop that used a ladder step without recording it is a failure. The designer reads this report before sign-off, and the used thresholds are what AT-204 checks.

### 22.4 The map (D-55)

Bart's request: a winding path with one stop per challenge. Beaten stops light up, the next one is marked, and tapping a stop plays that challenge.

**D-55. Stops and the open rule.**

| State | Meaning | Can it be played? |
|---|---|---|
| Beaten | It is in the saved beaten list. It is lit. | Yes, again, any time. |
| Next | The lowest numbered stop that is not beaten. It is marked. | Yes. |
| Open | Not beaten, not the Next one, and at most 3 unbeaten stops come before it. | Yes. |
| Locked | Not beaten, with 4 or more unbeaten stops before it. | No. |

The rule in one line: **a stop that is not beaten is open when at most 3 unbeaten stops come before it** (MAP_OPEN_AHEAD, section 18). The Next stop has none before it. So the first 4 unbeaten stops are always playable.

Reasoning: a player stuck on one hard stop must still be able to move on. With the 3 open stops after it they can play on, and every stop they beat opens the next locked one. A player can leave up to 3 stops unbeaten and still go forward. A player who wants to finish the path must beat them, and the Next marker keeps pointing at the first one left. Locking later stops stops the whole map being a pile of 30 choices on the first day, and it keeps "the next one" meaningful.

Worked examples (stops 1 to 30, B is the beaten set):

| # | Beaten | Next | Open | Locked |
|---|---|---|---|---|
| MP1 | none (a new player) | 1 | 2, 3, 4 | 5 to 30 |
| MP2 | 1, 2, 3 | 4 | 5, 6, 7 | 8 to 30 |
| MP3 | 1, 2, 3, 5 | 4 | 6, 7, 8 | 9 to 30 (stop 5 was beaten out of order, so 8 opens) |
| MP4 | 1, 2, 3, 5, 6, 7 | 4 | 8, 9, 10 | 11 to 30 |
| MP5 | 1 to 3, 5 to 8 | 4 | 9, 10, 11 | 12 to 30 (stuck on 4: the player still goes on) |
| MP6 | 1 to 10 | 11 | 12, 13, 14 | 15 to 30 |
| MP7 | 1 to 29 | 30 | none | none |
| MP8 | 1 to 30 | none | none | none (all beaten) |

**Tapping a stop.**

- A Next, open or beaten stop opens a card with: its number ("Challenge 7"), its moves ("5 moves"), its target ("Reach 1,250" in the score format, D-32), whether it is beaten, and a Play button. Play starts the attempt (22.2). Tapping outside the card or Android back closes it. The card changes nothing.
- A locked stop opens no card. A short message shows instead ("Locked. Beat the stops before it first.") and disappears by itself. No sound.

**Progress.** The progress text shows "N of 30", N being how many stops are beaten ("12 of 30"). It starts "0 of 30".

**All 30 beaten.** The progress text itself reads "All 30 beaten". It replaces "30 of 30", which is never shown. There is no Next marker, because no stop is unbeaten. Every stop stays playable. Nothing else is given; no reward is added (an idea for Bart's list, not a rule).

**Reached from.** The splash button CHALLENGES, and the Map choice on the challenge win and loss screens and in a challenge's Pause. Back on the map returns to the splash. The map opens with the Next stop in view. It changes nothing by itself, it is not part of any run, and it never touches the standard run.

### 22.5 Entry points, Home and Pause (D-56)

Bart's brief says the splash screen has Play, Info and About and the coffee button. The DM asked for two more entries and a way back to the splash from a run, because a player in a run could otherwise never reach the map or the list without ending the run or closing the app.

**D-56. The splash.** Five buttons in this order, then the coffee button (15.4):

| Order | Button | Does |
|---|---|---|
| 1 | PLAY | Continues the saved run, or starts a new one (D-47). |
| 2 | CHALLENGES | Opens the map (D-55). |
| 3 | HIGH SCORES | Opens the high score list (D-51). |
| 4 | INFO | Opens the INFO guide (D-44). |
| 5 | ABOUT | Opens About. |

**Pause in a standard run** shows, in this order: Resume, New game, Home, Info, Settings, and the Buy me a coffee row. It keeps every rule it had (D-34, 13.1, 15.5) and gains Home.

**Home, in a standard run's Pause.**

- It shows the splash. It needs no confirmation, because nothing is lost.
- The run is saved at that moment, as when the app is paused (15.1), and it stays in progress. It is not ended, so it does not enter the high score list (11.9), and nothing in the run changes: board, score, Undo snapshot, stars, free boosters, peak score and records stay exactly as they were.
- On the splash, Best Score and Best Tile show their current values (the run's live Best Score update has already happened, D-16).
- PLAY continues that run exactly as it does after a launch: the saved board, score and Undo snapshot, the stars and free boosters, and then the move check, which opens the no moves offer if the board has none. The play screen shows the run itself, not Pause. A drag and targeting were cancelled when Pause opened (6.5, 13.1) and are not restored.
- From the splash the player can open CHALLENGES, HIGH SCORES, INFO, About and Settings, play challenges, and come back with PLAY. A challenge never reads or changes the saved run (22.2).
- Android back on the splash quits the app as it does today (D-47). The run stays saved, and the next launch's splash and PLAY work as above.
- Home is not shown on the end of run screen (it has its own button for the splash, 12.3), and it is not in a challenge's Pause.

**Pause in a challenge** shows, in this order: Resume, Restart, Map, Info, Settings, and the Buy me a coffee row (22.2). Android back on the challenge play screen does what it does on the standard play screen.

Worked examples:

| # | Situation | Result |
|---|---|---|
| NV1 | A run at score 12,400, Undo enabled, 1 free booster held. Pause, then Home. | The splash, with Best Score and Best Tile as they are. PLAY opens the play screen with the same board, score 12,400, Undo enabled at the same cost and every booster reading Free. |
| NV2 | After NV1 the player taps HIGH SCORES. | The list, with the run as a "Now playing" row (11.9). Back returns to the splash. |
| NV3 | After NV1 the player taps CHALLENGES, plays stop 1 and wins, then taps Map and back. | The splash. The saved run is unchanged: PLAY gives the NV1 state. Stop 1 is beaten. |
| NV4 | In a challenge at move 2 of 5, the player opens Pause and taps Restart. | The attempt starts again: the start board, score 0, 5 moves left, queue positions 0. The map still shows the stop as it was. |
| NV5 | The same, the player taps Map instead. | The attempt is dropped. The map shows. Tapping the stop again starts it from the beginning. |
| NV6 | NV1, then the app is swiped away from recent apps while the splash shows. | The next launch shows the splash. PLAY opens the run as in NV1. |
| NV7 | The player has no saved run and taps CHALLENGES. | The map shows. No run is created. Back returns to the splash, where PLAY starts a new run as before. |


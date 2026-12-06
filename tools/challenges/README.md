# Challenge tools (core-logic-dev)

Offline tools that search, measure and write the 30 shipped challenges (GDD 22.3). They never ship: the export
excludes tools/. The game itself stays GDScript only. The tools are plain Java 17 (the JDK on PATH, no libraries,
no build system). Class files go to `build/challenges/`, which git ignores.

## Commands (from the repo root)

| Command | What it does | Time |
|---|---|---|
| `tools/challenges/run.sh check` | The solver on CHX of GDD 22.1 (AT-205): 8 first moves, OPT 44, G1 and G2 pick 44, target 45 is out of reach. | 1 s |
| `tools/challenges/run.sh fixture [SEED COUNT]` | Writes `tests/core/fixtures/challenge_cross_check.json`: random definitions and random lines played by the Java simulation. `tests/core/test_challenge_cross_check.gd` replays every step on `ChallengeRules`. If they disagree, the Java is wrong. Defaults: seed 7, 1000 cases. | 2 s |
| `tools/challenges/run.sh gen STOPS MINUTES SEED` (the Java `Gen` also takes `--dir=PATH` for another results folder and `--fresh` to ignore a saved state) | Searches the stops in the comma list (at most 4 threads, one stop per thread). Saves `results/stop_NN.state` (ladder state, boards tried, the best board and queues) as it goes, so a rerun resumes. A stop that is already done is skipped. | up to MINUTES per stop |
| `tools/challenges/run.sh refresh` | Re-measures every saved stop in full (R on 10,000 seeds, every first move for the dead share, exact searches for 3 and 5 moves) and rewrites its report files. | a few minutes |
| `tools/challenges/run.sh report` | Merges the stop files into `report.json`, `report.md` and `src/core/challenge_data.gd` (generated, never hand edited). | 1 s |

The 30 shipped stops were made with `run.sh gen <all 30 stops> 20 11` (seed 11, 20 minutes per stop), then `refresh`, then `report`.
The same seed and stops give the same search path, so a stop can be regenerated (timing decides how far a
search gets inside its minutes, so a rerun may stop at a different, equally valid board).

## What is in tools/challenges/java

| File | Role |
|---|---|
| `Sim.java` | The fast simulation of `ChallengeRules`: moves (distinct by cell set and last cell), the chain bonus, gravity and drops, drop blind (blockers), bonus off, "dropped tile" flags. |
| `Search.java` | Exact search (branch and bound with a transposition table and a relaxed bound), beam search, G1, G2, L2 and R. |
| `Thr.java` | The thresholds of GDD 22.3 as written and as used under the relaxation ladder, with the floors. |
| `Measures.java` | Every measure of GDD 22.3 for a board, in two modes: climb (cheaper) and final (full). |
| `Gen.java` | The generator: hill climbing on boards and queues, the ladder, resume files. |
| `Report.java` | The per stop report entries and the merge into `report.json`, `report.md` and `challenge_data.gd`. |
| `Fixture.java`, `Check.java` | The cross check fixture and the CHX check. |
| `sim.gd`, `greedy.gd` | The GDScript simulation and the greedy players. The stop tests use them to check G1 and G2 in GDScript. |

## Working definitions (where GDD 22.3 leaves a choice)

- **Tie order.** A distinct move has no single drag order, so a chain's cell list is its cells sorted in reading order. Ties are
  broken by comparing those lists cell by cell, then by the last cell. G1: points, tiles, then reading order. G2: tiles, points, then reading order.
  L2: the best 2 move total, then the first chain's points, tiles, reading order. With 1 move left L2 plays like G1.
- **R.** Java cannot reproduce Godot's `RandomNumberGenerator`, so R uses SplitMix64 seeded with the playout number s (1 to 10,000),
  and `randi_range(a, b)` is `a + (next value as unsigned) mod (b - a + 1)`. The draw order is the one of GDD 22.3. The report says so, and a
  stop checks that R gives the same win count when run twice.
- **Order shuffles.** `java.util.Random` with seed 1 to 10, one shuffle per seed: column by column, Fisher-Yates from the end (`j = nextInt(i + 1)`).
- **Budgeted checks (10 moves, and 5 moves under ladder step 1).** BF is a beam search of width 40, ranked by score plus half the relaxed bound of the next chain. Every other
  check of that stop uses the same width and calls a result below the target "not found".
- **10 move stops and "dead first moves".** Each first move is followed by the same beam over the other 9 moves.
- **Ladder floors.** The floors of the table are used. For the "at most" thresholds (G1, G2, R) the only cap is the table's (95 percent and 10 percent), because
  the sentence about the tier below only has a clear meaning for the "at least" thresholds.
- **Step 2 (the strong form)** is used for 5 move stops only. A 3 move stop always keeps the strong form (`Thr.java` and `Gen.applicable`).
- **Never relaxed** (GDD 22.3) is checked as a hard failure: the line replays and reaches the target, G1 and G2 and L2 (from tier 3) below the target, drop blind below the
  target, a variety chain from tier 3, bonus off below the target at tiers 4 and 5, the strong form for 3 move stops.

## Results files

`results/` holds one `stop_NN.state` per stop (the saved search state, a few lines), `stop_NN.json`, `stop_NN.md` and `stop_NN.gdpart` (the pieces the merge
uses). They are small text files (about 400 KB for all 30 stops), they are the resume state, and they are committed. Nothing bulky is written.
`report.json` and `report.md` (here, one level up) are the report AT-204 reads.

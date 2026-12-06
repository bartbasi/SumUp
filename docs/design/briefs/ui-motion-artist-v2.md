# Brief: ui-motion-artist, version 2 (2026-12-05)

## Task
Build the version 2 components, icons, Theme variations and copy in all three skins, as docs/DESIGN_SYSTEM.md section 15 says.

## Files you may touch
src/design/, scenes/design/, tests/design/. Nothing else.

## Read first
CLAUDE.md, docs/ARCHITECTURE.md 18.3, 18.4 and 18.7, docs/GDD.md 11.7, 12.3, 15.4, 15.5 and 21 (IN18 to IN23), DESIGN_SYSTEM.md 15.1, 15.4, 15.6 to 15.12.

## Build
- `SkinReward`: `setup`, `set_areas(board_rect, hud_rect)`, `show_progress(reward)`, `play(reward) -> float`, `shown_text()`, static `word(level)`. Lane placement, word sizes, fit and beats per 15.4. It reads the tokens in the skin (numbers `reward_*`, motion `reward_pop`, `reward_out`, `reward_beat`, `reward_cut`, level rows' `lane_*` extras).
- `SkinChallengeHud`: `pause_pressed`, `set_challenge(stop, count, moves, target)`, `set_progress(score, moves_left)`, `score_label()`, `preferred_height()`. Per 15.6, with the reward lane band of 15.4.
- `SkinWinStamp` per 15.7.
- `SkinNextTiles`: `setup(skin, columns, shown)`, `set_columns(first_center_x, pitch_x)`, `set_tiles`, `play_advance(tiles, taken) -> float`, `shown_tiles`, `preferred_height(width)`. Per 15.6.
- `SkinMapView`: `stop_pressed` signal, `setup(skin, moves)`, `set_states`, `stop_center`, `preferred_height(width)`. Per 15.8.
- Icons: lock, tick, map, trophy, retry, next (15.12). Theme variations (15.12). Copy and case (15.11), including the new Info rows' tile rows.

## Rules
Everything in code. Obey limits L1 to L7 (15.2). Pay attention to the content column and safe areas (2.7, 2.8). If a method or argument is missing, do not invent one: list it as a contract change request (15.14's two are accepted: SkinChallengeHud `set_context(text: String, highlight: bool)` and `preview_slot() -> Control`, and `SkinWinStamp extends Control` with `setup(skin: SkinData)` and `play() -> float`, made by `UiKit.make_win_stamp(skin)`; build both).

## Proof
1. Tests in tests/design/: each component builds in all three skins; `shown_text()` for "Incredible +220,496,237B" fits the room at 360 px logical width with no clipping; `play` returns at most 2.8 s at level 5, step 10, star and free booster; `word(level)` gives the five words; map stop centers fit the 1080 canvas for 30 stops; next tiles show three scaled tiles.
2. Commands: `godot --headless --path . --script res://tools/label_check.gd` and `contrast_check.gd` must still pass.
3. A capture of each component in each skin, reported by path.

Report: files, command results, open questions, contract change requests. Do not commit.

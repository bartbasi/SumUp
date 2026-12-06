# Challenge report (generated, never hand edited)

R's playouts use SplitMix64 seeded with the playout number (Java cannot reproduce Godot's generator); order shuffles use java.util.Random with seeds 1 to 10 (Fisher-Yates from the end, column by column); a chain's cell list for the G1, G2 and L2 tie order is its cells sorted in reading order, then its last cell; L2 ties: best 2 move total, then the first chain's points, tiles, reading order.

### Stop 1 (tier 1, 3 moves, 5 rows)

Target 468, OPT 584, claim: exact, proved. Search time 757 s, 83 boards tried, seed 1. Ladder steps used: step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 80% | 80% | 80% | met as written |
| opt_or_bf | 584 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 75.6% | at most 90% | at most 90% | met as written |
| g2_share_of_target | 75.6% | at most 90% | at most 90% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 5.0% | at most 5.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 98.2% of 222 | at least 50% | at least 50% | met as written |
| chains_using_dropped_tile | 2 | at least 1 | at least 1 | met as written |
| order_shuffles_below_target | 5 of 10 | at least 6 | at least 5 | met by ladder step 3 (written at least 6, used at least 5) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | no need | no need | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 17 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 166 of 468 | yes | yes | met as written |
| beatable_line_replays | 501 of 468 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 2 (tier 1, 3 moves, 5 rows)

Target 358, OPT 447, claim: exact, proved. Search time 93 s, 138 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 80% | 80% | 80% | met as written |
| opt_or_bf | 447 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 77.7% | at most 90% | at most 90% | met as written |
| g2_share_of_target | 76.5% | at most 90% | at most 90% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 5.0% | at most 5.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 77.9% of 68 | at least 50% | at least 50% | met as written |
| chains_using_dropped_tile | 2 | at least 1 | at least 1 | met as written |
| order_shuffles_below_target | 6 of 10 | at least 6 | at least 6 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | no need | no need | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 10 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 168 of 358 | yes | yes | met as written |
| beatable_line_replays | 380 of 358 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 3 (tier 1, 5 moves, 5 rows)

Target 698, BF 930, claim: best found (budgeted, not proved). Search time 687 s, 13918 boards tried, seed 1. Ladder steps used: step 1 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 75% | 75% | 75% | met as written |
| opt_or_bf | 930 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 77.1% | at most 90% | at most 90% | met as written |
| g2_share_of_target | 78.7% | at most 90% | at most 90% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 5.0% | at most 5.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 89.1% of 92 (budgeted) | at least 40% | at least 40% | met as written |
| chains_using_dropped_tile | 4 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 9 of 10 (budgeted) | at least 6 | at least 6 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | no need | no need | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 16 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 410 of 698 | yes | yes | met as written |
| beatable_line_replays | 930 of 698 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 4 (tier 2, 3 moves, 5 rows)

Target 391, OPT 460, claim: exact, proved. Search time 156 s, 62 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 85% | 85% | 85% | met as written |
| opt_or_bf | 460 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 75.4% | at most 85% | at most 85% | met as written |
| g2_share_of_target | 75.4% | at most 85% | at most 85% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 3.0% | at most 3.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 88.3% of 77 | at least 60% | at least 60% | met as written |
| chains_using_dropped_tile | 2 | at least 1 | at least 1 | met as written |
| order_shuffles_below_target | 7 of 10 | at least 7 | at least 7 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 12 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 198 of 391 | yes | yes | met as written |
| beatable_line_replays | 436 of 391 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 5 (tier 1, 5 moves, 5 rows)

Target 621, BF 828, claim: best found (budgeted, not proved). Search time 674 s, 15741 boards tried, seed 1. Ladder steps used: step 1 x1, step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 75% | 75% | 75% | met as written |
| opt_or_bf | 828 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 87.4% | at most 90% | at most 90% | met as written |
| g2_share_of_target | 87.4% | at most 90% | at most 90% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 5.0% | at most 5.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 58.9% of 107 (budgeted) | at least 40% | at least 40% | met as written |
| chains_using_dropped_tile | 3 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 5 of 10 (budgeted) | at least 6 | at least 5 | met by ladder step 3 (written at least 6, used at least 5) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | no need | no need | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 14 | none | none | met as written |
| strong_form_fewer_moves_below_target | reaches | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 304 of 621 | yes | yes | met as written |
| beatable_line_replays | 634 of 621 in 4 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 6 (tier 2, 3 moves, 5 rows)

Target 446, OPT 524, claim: exact, proved. Search time 670 s, 670 boards tried, seed 1. Ladder steps used: step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 85% | 85% | 85% | met as written |
| opt_or_bf | 524 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 73.8% | at most 85% | at most 85% | met as written |
| g2_share_of_target | 73.8% | at most 85% | at most 85% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 3.0% | at most 3.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 78.8% of 198 | at least 60% | at least 60% | met as written |
| chains_using_dropped_tile | 2 | at least 1 | at least 1 | met as written |
| order_shuffles_below_target | 6 of 10 | at least 7 | at least 6 | met by ladder step 3 (written at least 7, used at least 6) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 16 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 167 of 446 | yes | yes | met as written |
| beatable_line_replays | 475 of 446 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 7 (tier 1, 10 moves, 6 rows)

Target 1181, BF 1687, claim: best found (budgeted, not proved). Search time 786 s, 136 boards tried, seed 1. Ladder steps used: step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 70% | 70% | 70% | met as written |
| opt_or_bf | 1687 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 73.0% | at most 90% | at most 90% | met as written |
| g2_share_of_target | 68.4% | at most 90% | at most 90% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 5.0% | at most 5.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 72.4% of 76 (budgeted) | at least 30% | at least 30% | met as written |
| chains_using_dropped_tile | 9 | at least 4 | at least 4 | met as written |
| order_shuffles_below_target | 5 of 10 (budgeted) | at least 6 | at least 5 | met by ladder step 3 (written at least 6, used at least 5) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | no need | no need | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 17 | none | none | met as written |
| strong_form_fewer_moves_below_target | reaches recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 1023 of 1181 | yes | yes | met as written |
| beatable_line_replays | 1687 of 1181 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 8 (tier 2, 5 moves, 5 rows)

Target 848, BF 1060, claim: best found (budgeted, not proved). Search time 741 s, 6789 boards tried, seed 1. Ladder steps used: step 1 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 80% | 80% | 80% | met as written |
| opt_or_bf | 1060 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 69.8% | at most 85% | at most 85% | met as written |
| g2_share_of_target | 62.3% | at most 85% | at most 85% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 3.0% | at most 3.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 69.9% of 103 (budgeted) | at least 50% | at least 50% | met as written |
| chains_using_dropped_tile | 4 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 7 of 10 (budgeted) | at least 7 | at least 7 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 16 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 517 of 848 | yes | yes | met as written |
| beatable_line_replays | 1060 of 848 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 9 (tier 3, 3 moves, 5 rows)

Target 785, OPT 872, claim: exact, proved. Search time 17 s, 16 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 90% | 90% | 90% | met as written |
| opt_or_bf | 872 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 75.0% | at most 80% | at most 80% | met as written |
| g2_share_of_target | 54.3% | at most 80% | at most 80% | met as written |
| l2_below_target | 722 | below 785 | below 785 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 2.0% | at most 2.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 95.9% of 122 | at least 70% | at least 70% | met as written |
| chains_using_dropped_tile | 2 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 8 of 10 | at least 8 | at least 8 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 11 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 292 of 785 | yes | yes | met as written |
| beatable_line_replays | 808 of 785 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 10 (tier 1, 10 moves, 6 rows)

Target 1907, BF 2723, claim: best found (budgeted, not proved). Search time 658 s, 3791 boards tried, seed 1. Ladder steps used: step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 70% | 70% | 70% | met as written |
| opt_or_bf | 2723 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 78.1% | at most 90% | at most 90% | met as written |
| g2_share_of_target | 71.1% | at most 90% | at most 90% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 5.0% | at most 5.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 55.8% of 52 (budgeted) | at least 30% | at least 30% | met as written |
| chains_using_dropped_tile | 9 | at least 4 | at least 4 | met as written |
| order_shuffles_below_target | 5 of 10 (budgeted) | at least 6 | at least 5 | met by ladder step 3 (written at least 6, used at least 5) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | no need | no need | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 20 | none | none | met as written |
| strong_form_fewer_moves_below_target | reaches recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 1822 of 1907 | yes | yes | met as written |
| beatable_line_replays | 2723 of 1907 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 11 (tier 2, 5 moves, 5 rows)

Target 608, BF 760, claim: best found (budgeted, not proved). Search time 660 s, 4338 boards tried, seed 1. Ladder steps used: step 1 x1, step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 80% | 80% | 80% | met as written |
| opt_or_bf | 760 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 65.0% | at most 85% | at most 85% | met as written |
| g2_share_of_target | 65.0% | at most 85% | at most 85% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 3.0% | at most 3.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 81.0% of 100 (budgeted) | at least 50% | at least 50% | met as written |
| chains_using_dropped_tile | 4 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 6 of 10 (budgeted) | at least 7 | at least 6 | met by ladder step 3 (written at least 7, used at least 6) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 16 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 350 of 608 | yes | yes | met as written |
| beatable_line_replays | 760 of 608 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 12 (tier 3, 3 moves, 5 rows)

Target 831, OPT 923, claim: exact, proved. Search time 35 s, 41 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 90% | 90% | 90% | met as written |
| opt_or_bf | 923 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 78.1% | at most 80% | at most 80% | met as written |
| g2_share_of_target | 50.9% | at most 80% | at most 80% | met as written |
| l2_below_target | 654 | below 831 | below 831 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 2.0% | at most 2.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 96.1% of 128 | at least 70% | at least 70% | met as written |
| chains_using_dropped_tile | 2 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 8 of 10 | at least 8 | at least 8 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 20 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 309 of 831 | yes | yes | met as written |
| beatable_line_replays | 923 of 831 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 13 (tier 3, 5 moves, 6 rows)

Target 995, OPT 1170, claim: exact, proved. Search time 233 s, 25 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 85% | 85% | 85% | met as written |
| opt_or_bf | 1170 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 30.8% | at most 80% | at most 80% | met as written |
| g2_share_of_target | 25.5% | at most 80% | at most 80% | met as written |
| l2_below_target | 806 | below 995 | below 995 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 2.0% | at most 2.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 90.9% of 11 | at least 60% | at least 60% | met as written |
| chains_using_dropped_tile | 4 | at least 3 | at least 3 | met as written |
| order_shuffles_below_target | 10 of 10 | at least 8 | at least 8 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 12 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 541 of 995 | yes | yes | met as written |
| beatable_line_replays | 1040 of 995 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 14 (tier 2, 10 moves, 6 rows)

Target 1755, BF 2339, claim: best found (budgeted, not proved). Search time 650 s, 780 boards tried, seed 1. Ladder steps used: step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 75% | 75% | 75% | met as written |
| opt_or_bf | 2339 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 76.3% | at most 85% | at most 85% | met as written |
| g2_share_of_target | 66.8% | at most 85% | at most 85% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 3.0% | at most 3.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 63.7% of 91 (budgeted) | at least 40% | at least 40% | met as written |
| chains_using_dropped_tile | 7 | at least 5 | at least 5 | met as written |
| order_shuffles_below_target | 6 of 10 (budgeted) | at least 7 | at least 6 | met by ladder step 3 (written at least 7, used at least 6) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 20 | none | none | met as written |
| strong_form_fewer_moves_below_target | reaches recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 1207 of 1755 | yes | yes | met as written |
| beatable_line_replays | 2027 of 1755 in 8 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 15 (tier 4, 3 moves, 5 rows)

Target 683, OPT 718, claim: exact, proved. Search time 4 s, 84 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 95% | 95% | 95% | met as written |
| opt_or_bf | 718 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 74.7% | at most 75% | at most 75% | met as written |
| g2_share_of_target | 74.7% | at most 75% | at most 75% | met as written |
| l2_below_target | 674 | below 683 | below 683 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 1.0% | at most 1.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 98.6% of 72 | at least 80% | at least 80% | met as written |
| chains_using_dropped_tile | 2 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 10 of 10 | at least 9 | at least 9 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 11 | at least 6 | at least 6 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 295 of 683 | yes | yes | met as written |
| beatable_line_replays | 718 of 683 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 16 (tier 3, 5 moves, 6 rows)

Target 1531, BF 1801, claim: best found (budgeted, not proved). Search time 778 s, 3681 boards tried, seed 1. Ladder steps used: step 1 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 85% | 85% | 85% | met as written |
| opt_or_bf | 1801 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 63.5% | at most 80% | at most 80% | met as written |
| g2_share_of_target | 61.3% | at most 80% | at most 80% | met as written |
| l2_below_target | 1380 | below 1531 | below 1531 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 2.0% | at most 2.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 94.2% of 104 (budgeted) | at least 60% | at least 60% | met as written |
| chains_using_dropped_tile | 4 | at least 3 | at least 3 | met as written |
| order_shuffles_below_target | 10 of 10 (budgeted) | at least 8 | at least 8 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 17 | none | none | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 872 of 1531 | yes | yes | met as written |
| beatable_line_replays | 1801 of 1531 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 17 (tier 2, 10 moves, 6 rows)

Target 1197, BF 1596, claim: best found (budgeted, not proved). Search time 569 s, 923 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 75% | 75% | 75% | met as written |
| opt_or_bf | 1596 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 58.6% | at most 85% | at most 85% | met as written |
| g2_share_of_target | 56.9% | at most 85% | at most 85% | met as written |
| l2_below_target | not measured | no need | no need | met as written |
| r_reaches_target | 0.0% of 10000 | at most 3.0% | at most 3.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 68.3% of 104 (budgeted) | at least 40% | at least 40% | met as written |
| chains_using_dropped_tile | 9 | at least 5 | at least 5 | met as written |
| order_shuffles_below_target | 7 of 10 (budgeted) | at least 7 | at least 7 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | no need | no need | met as written |
| long_chain_in_line | 16 | none | none | met as written |
| strong_form_fewer_moves_below_target | reaches recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 1072 of 1197 | yes | yes | met as written |
| beatable_line_replays | 1596 of 1197 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 18 (tier 4, 3 moves, 5 rows)

Target 546, OPT 574, claim: exact, proved. Search time 11 s, 26 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 95% | 95% | 95% | met as written |
| opt_or_bf | 574 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 58.6% | at most 75% | at most 75% | met as written |
| g2_share_of_target | 70.9% | at most 75% | at most 75% | met as written |
| l2_below_target | 467 | below 546 | below 546 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 1.0% | at most 1.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 98.2% of 56 | at least 80% | at least 80% | met as written |
| chains_using_dropped_tile | 2 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 9 of 10 | at least 9 | at least 9 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 18 | at least 6 | at least 6 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 106 of 546 | yes | yes | met as written |
| beatable_line_replays | 574 of 546 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 19 (tier 4, 5 moves, 6 rows)

Target 1622, BF 1802, claim: best found (budgeted, not proved). Search time 740 s, 1346 boards tried, seed 1. Ladder steps used: step 1 x1, step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 90% | 90% | 90% | met as written |
| opt_or_bf | 1802 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 60.4% | at most 75% | at most 75% | met as written |
| g2_share_of_target | 52.8% | at most 75% | at most 75% | met as written |
| l2_below_target | 1305 | below 1622 | below 1622 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 1.0% | at most 1.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 96.3% of 109 (budgeted) | at least 70% | at least 70% | met as written |
| chains_using_dropped_tile | 4 | at least 3 | at least 3 | met as written |
| order_shuffles_below_target | 8 of 10 (budgeted) | at least 9 | at least 8 | met by ladder step 3 (written at least 9, used at least 8) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 21 | at least 8 | at least 8 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 676 of 1622 | yes | yes | met as written |
| beatable_line_replays | 1802 of 1622 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 20 (tier 3, 10 moves, 6 rows)

Target 2521, BF 3151, claim: best found (budgeted, not proved). Search time 329 s, 116 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 80% | 80% | 80% | met as written |
| opt_or_bf | 3151 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 67.4% | at most 80% | at most 80% | met as written |
| g2_share_of_target | 60.7% | at most 80% | at most 80% | met as written |
| l2_below_target | 2328 | below 2521 | below 2521 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 2.0% | at most 2.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 62.5% of 48 (budgeted) | at least 50% | at least 50% | met as written |
| chains_using_dropped_tile | 9 | at least 6 | at least 6 | met as written |
| order_shuffles_below_target | 8 of 10 (budgeted) | at least 8 | at least 8 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 19 | none | none | met as written |
| strong_form_fewer_moves_below_target | below recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 2189 of 2521 | yes | yes | met as written |
| beatable_line_replays | 3151 of 2521 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 21 (tier 5, 3 moves, 5 rows)

Target 1187, OPT 1187, claim: exact, proved. Search time 5 s, 13 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 100% | 100% | 100% | met as written |
| opt_or_bf | 1187 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 54.8% | at most 70% | at most 70% | met as written |
| g2_share_of_target | 62.8% | at most 70% | at most 70% | met as written |
| l2_below_target | 934 | below 1187 | below 1187 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 0.5% | at most 0.5% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 99.3% of 149 | at least 85% | at least 85% | met as written |
| chains_using_dropped_tile | 2 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 10 of 10 | at least 10 | at least 10 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 8 | at least 8 | at least 8 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 583 of 1187 | yes | yes | met as written |
| beatable_line_replays | 1187 of 1187 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 22 (tier 3, 10 moves, 6 rows)

Target 2386, BF 2982, claim: best found (budgeted, not proved). Search time 670 s, 116 boards tried, seed 1. Ladder steps used: step 3 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 80% | 80% | 80% | met as written |
| opt_or_bf | 2982 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 64.0% | at most 80% | at most 80% | met as written |
| g2_share_of_target | 74.8% | at most 80% | at most 80% | met as written |
| l2_below_target | 2213 | below 2386 | below 2386 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 2.0% | at most 2.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 64.6% of 48 (budgeted) | at least 50% | at least 50% | met as written |
| chains_using_dropped_tile | 9 | at least 6 | at least 6 | met as written |
| order_shuffles_below_target | 7 of 10 (budgeted) | at least 8 | at least 7 | met by ladder step 3 (written at least 8, used at least 7) |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 15 | none | none | met as written |
| strong_form_fewer_moves_below_target | below recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 1937 of 2386 | yes | yes | met as written |
| beatable_line_replays | 2982 of 2386 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 23 (tier 4, 5 moves, 6 rows)

Target 1296, BF 1440, claim: best found (budgeted, not proved). Search time 699 s, 4390 boards tried, seed 1. Ladder steps used: step 1 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 90% | 90% | 90% | met as written |
| opt_or_bf | 1440 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 54.2% | at most 75% | at most 75% | met as written |
| g2_share_of_target | 74.3% | at most 75% | at most 75% | met as written |
| l2_below_target | 1215 | below 1296 | below 1296 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 1.0% | at most 1.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 95.7% of 46 (budgeted) | at least 70% | at least 70% | met as written |
| chains_using_dropped_tile | 4 | at least 3 | at least 3 | met as written |
| order_shuffles_below_target | 9 of 10 (budgeted) | at least 9 | at least 9 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 16 | at least 8 | at least 8 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 706 of 1296 | yes | yes | met as written |
| beatable_line_replays | 1440 of 1296 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 24 (tier 5, 3 moves, 5 rows)

Target 1581, OPT 1581, claim: exact, proved. Search time 1 s, 6 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 100% | 100% | 100% | met as written |
| opt_or_bf | 1581 (proved) | exact, proved | exact, proved | met as written |
| g1_share_of_target | 59.1% | at most 70% | at most 70% | met as written |
| g2_share_of_target | 59.1% | at most 70% | at most 70% | met as written |
| l2_below_target | 1156 | below 1581 | below 1581 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 0.5% | at most 0.5% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 97.6% of 42 | at least 85% | at least 85% | met as written |
| chains_using_dropped_tile | 2 | at least 2 | at least 2 | met as written |
| order_shuffles_below_target | 10 of 10 | at least 10 | at least 10 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 14 | at least 8 | at least 8 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 659 of 1581 | yes | yes | met as written |
| beatable_line_replays | 1581 of 1581 in 3 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 25 (tier 4, 10 moves, 6 rows)

Target 2896, BF 3407, claim: best found (budgeted, not proved). Search time 473 s, 625 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 85% | 85% | 85% | met as written |
| opt_or_bf | 3407 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 61.2% | at most 75% | at most 75% | met as written |
| g2_share_of_target | 52.8% | at most 75% | at most 75% | met as written |
| l2_below_target | 2762 | below 2896 | below 2896 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 1.0% | at most 1.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 86.3% of 102 (budgeted) | at least 60% | at least 60% | met as written |
| chains_using_dropped_tile | 9 | at least 7 | at least 7 | met as written |
| order_shuffles_below_target | 10 of 10 (budgeted) | at least 9 | at least 9 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 20 | at least 8 | at least 8 | met as written |
| strong_form_fewer_moves_below_target | below recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 2569 of 2896 | yes | yes | met as written |
| beatable_line_replays | 3407 of 2896 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 26 (tier 5, 5 moves, 6 rows)

Target 1757, BF 1849, claim: best found (budgeted, not proved). Search time 616 s, 61 boards tried, seed 1. Ladder steps used: step 1 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 95% | 95% | 95% | met as written |
| opt_or_bf | 1849 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 33.0% | at most 70% | at most 70% | met as written |
| g2_share_of_target | 36.4% | at most 70% | at most 70% | met as written |
| l2_below_target | 1356 | below 1757 | below 1757 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 0.5% | at most 0.5% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 93.9% of 33 (budgeted) | at least 75% | at least 75% | met as written |
| chains_using_dropped_tile | 4 | at least 4 | at least 4 | met as written |
| order_shuffles_below_target | 10 of 10 (budgeted) | at least 10 | at least 10 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 18 | at least 12 | at least 12 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 924 of 1757 | yes | yes | met as written |
| beatable_line_replays | 1849 of 1757 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 27 (tier 4, 10 moves, 6 rows)

Target 2739, BF 3222, claim: best found (budgeted, not proved). Search time 386 s, 193 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 85% | 85% | 85% | met as written |
| opt_or_bf | 3222 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 67.8% | at most 75% | at most 75% | met as written |
| g2_share_of_target | 74.0% | at most 75% | at most 75% | met as written |
| l2_below_target | 2314 | below 2739 | below 2739 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 1.0% | at most 1.0% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 74.0% of 77 (budgeted) | at least 60% | at least 60% | met as written |
| chains_using_dropped_tile | 9 | at least 7 | at least 7 | met as written |
| order_shuffles_below_target | 10 of 10 (budgeted) | at least 9 | at least 9 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 16 | at least 8 | at least 8 | met as written |
| strong_form_fewer_moves_below_target | below recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 2531 of 2739 | yes | yes | met as written |
| beatable_line_replays | 3222 of 2739 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 28 (tier 5, 5 moves, 6 rows)

Target 1583, BF 1666, claim: best found (budgeted, not proved). Search time 628 s, 203 boards tried, seed 1. Ladder steps used: step 1 x1.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 95% | 95% | 95% | met as written |
| opt_or_bf | 1666 (best found) | exact, proved | budgeted, best found | met by ladder step 1 (written exact, proved, used budgeted, best found) |
| g1_share_of_target | 42.7% | at most 70% | at most 70% | met as written |
| g2_share_of_target | 50.5% | at most 70% | at most 70% | met as written |
| l2_below_target | 950 | below 1583 | below 1583 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 0.5% | at most 0.5% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 95.8% of 24 (budgeted) | at least 75% | at least 75% | met as written |
| chains_using_dropped_tile | 4 | at least 4 | at least 4 | met as written |
| order_shuffles_below_target | 10 of 10 (budgeted) | at least 10 | at least 10 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 13 | at least 12 | at least 12 | met as written |
| strong_form_fewer_moves_below_target | below | yes | yes | met as written |
| weak_form_line_without_last_chain_below_target | 937 of 1583 | yes | yes | met as written |
| beatable_line_replays | 1666 of 1583 in 5 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 29 (tier 5, 10 moves, 6 rows)

Target 3339, BF 3710, claim: best found (budgeted, not proved). Search time 125 s, 297 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 90% | 90% | 90% | met as written |
| opt_or_bf | 3710 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 43.5% | at most 70% | at most 70% | met as written |
| g2_share_of_target | 56.4% | at most 70% | at most 70% | met as written |
| l2_below_target | 2625 | below 3339 | below 3339 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 0.5% | at most 0.5% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 90.7% of 43 (budgeted) | at least 65% | at least 65% | met as written |
| chains_using_dropped_tile | 9 | at least 8 | at least 8 | met as written |
| order_shuffles_below_target | 10 of 10 (budgeted) | at least 10 | at least 10 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 12 | at least 12 | at least 12 | met as written |
| strong_form_fewer_moves_below_target | below recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 2686 of 3339 | yes | yes | met as written |
| beatable_line_replays | 3710 of 3339 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |

### Stop 30 (tier 5, 10 moves, 6 rows)

Target 4838, BF 5375, claim: best found (budgeted, not proved). Search time 44 s, 54 boards tried, seed 1. Ladder steps used: none.

| Criterion | Value | Written | Used | Status |
|---|---|---|---|---|
| target_share_of_opt | 90% | 90% | 90% | met as written |
| opt_or_bf | 5375 (best found) | best found (10 moves) | best found (10 moves) | met as written |
| g1_share_of_target | 51.1% | at most 70% | at most 70% | met as written |
| g2_share_of_target | 49.3% | at most 70% | at most 70% | met as written |
| l2_below_target | 4456 | below 4838 | below 4838 | met as written |
| r_reaches_target | 0.0% of 10000 | at most 0.5% | at most 0.5% | met as written |
| r_same_win_count_twice | yes | yes | yes | met as written |
| dead_first_moves | 82.5% of 63 (budgeted) | at least 65% | at least 65% | met as written |
| chains_using_dropped_tile | 9 | at least 8 | at least 8 | met as written |
| order_shuffles_below_target | 10 of 10 (budgeted) | at least 10 | at least 10 | met as written |
| drop_blind_below_target | below | yes | yes | met as written |
| bonus_off_below_target | below | yes | yes | met as written |
| variety_chain_4_tiles_3_values | yes | yes | yes | met as written |
| long_chain_in_line | 18 | at least 12 | at least 12 | met as written |
| strong_form_fewer_moves_below_target | below recorded only (10 moves, budgeted) | no need | no need | met as written |
| weak_form_line_without_last_chain_below_target | 4720 of 4838 | yes | yes | met as written |
| beatable_line_replays | 5375 of 4838 in 10 moves | yes | yes | met as written |
| structure_and_stop_table | valid | yes | yes | met as written |


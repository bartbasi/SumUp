/** The thresholds of GDD 22.3 for one tier and length, as written and as used under the relaxation ladder. */
final class Thr {
    static final int[][] SHARE = {{80, 85, 90, 95, 100}, {75, 80, 85, 90, 95}, {70, 75, 80, 85, 90}};
    static final int[] G = {90, 85, 80, 75, 70};
    static final int[] RP = {50, 30, 20, 10, 5};   // permille
    static final int[][] DEAD = {{50, 60, 70, 80, 85}, {40, 50, 60, 70, 75}, {30, 40, 50, 60, 65}};
    static final int[][] DROPS = {{1, 1, 2, 2, 2}, {2, 2, 3, 3, 4}, {4, 5, 6, 7, 8}};
    static final int[] SHUF = {6, 7, 8, 9, 10};
    static final int[][] LONG = {{0, 0, 0, 6, 8}, {0, 0, 0, 8, 12}, {0, 0, 0, 8, 12}};
    static final int[] SHARE_FLOOR = {70, 70, 60};
    static final int[] DEAD_FLOOR = {40, 30, 20};
    static final int[] DROP_FLOOR = {1, 2, 3};
    static final int[][] LONG_FLOOR = {{5, 6}, {6, 10}, {6, 10}};

    final int tier, moves, li;
    int shareW, shareU, gW, gU, rW, rU, deadW, deadU, dropsW, dropsU, shufW, shufU, longW, longU;
    boolean strongW, strongU, bonusOffW, bonusOffU, l2, variety, budgetedU;

    /** used[1..10] counts how often each ladder step was applied. */
    Thr(int tier, int moves, int[] used) {
        this.tier = tier;
        this.moves = moves;
        this.li = moves == 3 ? 0 : moves == 5 ? 1 : 2;
        int t = tier - 1;
        shareW = SHARE[li][t];
        shareU = Math.max(shareW - 5 * used[9], t == 0 ? SHARE_FLOOR[li] : Math.max(SHARE_FLOOR[li], SHARE[li][t - 1]));
        if (used[9] == 0) shareU = shareW;
        gW = G[t];
        gU = used[8] == 0 ? gW : Math.min(95, gW + 5 * used[8]);
        rW = RP[t];
        rU = used[7] == 0 ? rW : Math.min(100, rW * 2);
        deadW = DEAD[li][t];
        deadU = used[4] == 0 ? deadW : Math.max(deadW - 5 * used[4], Math.max(DEAD_FLOOR[li], t == 0 ? 0 : DEAD[li][t - 1]));
        dropsW = DROPS[li][t];
        dropsU = used[5] == 0 ? dropsW : Math.max(dropsW - used[5], Math.max(DROP_FLOOR[li], t == 0 ? 0 : DROPS[li][t - 1]));
        shufW = SHUF[t];
        shufU = used[3] == 0 ? shufW : Math.max(shufW - used[3], Math.max(5, t == 0 ? 0 : SHUF[t - 1]));
        longW = LONG[li][t];
        longU = longW;
        if (longW > 0 && used[6] > 0) longU = Math.max(longW - 2 * used[6], Math.max(LONG_FLOOR[li][t - 3], t == 0 ? 0 : LONG[li][t - 1]));
        strongW = moves == 3 || (moves == 5 && tier >= 3);
        strongU = strongW && (moves == 3 || used[2] == 0);
        bonusOffW = tier >= 2;
        bonusOffU = bonusOffW && !(used[10] > 0 && tier <= 3);
        l2 = tier >= 3;
        variety = tier >= 3;
        budgetedU = moves == 5 && used[1] > 0;
    }

    /** Whether the search is exact for this stop. */
    boolean exact() { return moves == 3 || (moves == 5 && !budgetedU); }
}

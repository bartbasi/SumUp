import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * Measures one candidate against GDD 22.3. Two modes: climb (cheaper: R on 1,000 seeds, a sample of first
 * moves, early exit once the violation passes a cutoff) and final (every measure in full, R on 10,000 seeds).
 * The violation is 0 when every criterion holds under the thresholds used, and hardFail is true when a
 * "never relaxed" criterion fails.
 */
final class Measures {
    static final int BEAM_WIDTH = 40;     // 10 move searches, and 5 move searches under ladder step 1
    static final int FIRST_MOVE_CAP = 700;
    static final int[] LEN_INDEX = {0, 0, 0, 0, 0, 1};

    static final class Result {
        boolean ok = true;
        String why = "";
        boolean exact;
        String claim = "best found";
        int opt, target, shareUsed;
        List<long[]> line = new ArrayList<>();
        List<int[]> order = new ArrayList<>();
        int g1, g2, l2 = -1;
        int rWins, rSamples;
        boolean rRepeats = true;
        int deadCount, deadChecked, firstMoves;
        int drops, longest;
        boolean variety;
        int fewerBest;
        boolean blindReaches, bonusOffReaches;
        int shufBelow;
        double seconds;
        double violation;
        boolean hardFail;
        boolean partial;
    }

    final Thr thr;
    final int moves;
    final boolean climb;
    final Search search;
    final int searchSeconds;
    long featureNodes;

    Measures(Thr thr, boolean climb, Search search) {
        this.thr = thr;
        this.moves = thr.moves;
        this.climb = climb;
        this.search = search;
        this.searchSeconds = climb ? 12 : 600;
    }

    private boolean timedOutAny;

    /** True when the sim reaches target in r moves from the start (exact or by the beam, as the stop's claim says). */
    private boolean reaches(Sim sim, int[] cells, int[] pos, int r, int target) {
        if (r <= 0) return target <= 0;
        if (thr.exact()) {
            search.useSim(sim);
            search.reset(searchSeconds);
            int v = search.reach(cells, pos, r, target);
            if (search.timedOut) timedOutAny = true;
            return v >= 0;
        }
        search.useSim(sim);
        search.reset(1.0e9);
        return search.beam(cells, pos, r, BEAM_WIDTH).score >= target;
    }

    static int[][] shuffled(int[][] queues, long seed) {
        Random rnd = new Random(seed);
        int[][] out = new int[queues.length][];
        for (int c = 0; c < queues.length; c++) {
            int[] q = queues[c].clone();
            for (int i = q.length - 1; i >= 1; i--) {
                int j = rnd.nextInt(i + 1);
                int t = q[i]; q[i] = q[j]; q[j] = t;
            }
            out[c] = q;
        }
        return out;
    }

    Result evaluate(Spec spec, double cutoff, long sampleSeed) {
        long t0 = System.nanoTime();
        Result res = new Result();
        res.exact = thr.exact();
        timedOutAny = false;
        int tier = thr.tier;
        Sim sim = new Sim(spec.rows, spec.queues, true, false);
        int[] cells = spec.cells;
        int[] start = sim.startPos();
        if (!sim.hasMove(cells)) return fail(res, "no valid move");
        Sim.Moves first = sim.enumerate(cells);
        if (sim.overflow || first.size > (moves == 3 ? 260 : moves == 5 ? 110 : 110)) return fail(res, "too many first moves");
        res.firstMoves = first.size;
        // OPT or BF
        search.useSim(sim);
        search.reset(1.0e9);
        Search.Node beamed = search.beam(cells, start, moves, thr.exact() ? 24 : BEAM_WIDTH);
        int opt = beamed.score;
        List<long[]> beamLine = Search.lineOf(beamed);
        if (thr.exact()) {
            search.useSim(sim);
            search.reset(searchSeconds);
            opt = search.best(cells, start, moves, opt);
            if (search.timedOut) return fail(res, "exact search timed out");
            res.claim = "proved";
        }
        res.opt = opt;
        res.shareUsed = thr.shareU;
        int target = (thr.shareU * opt + 99) / 100;
        res.target = target;
        if (target < 1) return fail(res, "empty target");
        double v = 0;
        // G1, G2, L2
        search.useSim(sim);
        res.g1 = search.greedy(cells, start, moves, false);
        res.g2 = search.greedy(cells, start, moves, true);
        v += gViolation(res.g1, target) + gViolation(res.g2, target);
        if (res.g1 >= target || res.g2 >= target) res.hardFail = true;
        if (thr.l2) {
            res.l2 = search.lookahead(cells, start, moves);
            if (res.l2 >= target) { res.hardFail = true; v += 0.5 + (res.l2 - target) / (double) target; }
        }
        if (v > cutoff) return partial(res, v, t0);
        // R
        res.rSamples = climb ? 1000 : 10000;
        int wins = 0;
        for (int s = 1; s <= res.rSamples; s++) if (search.randomPlayout(cells, start, moves, target, s)) wins++;
        res.rWins = wins;
        if (!climb) {
            int again = 0;
            for (int s = 1; s <= res.rSamples; s++) if (search.randomPlayout(cells, start, moves, target, s)) again++;
            res.rRepeats = again == wins;
        }
        if (wins * 1000L > (long) thr.rU * res.rSamples) v += (wins * 1000.0 / res.rSamples - thr.rU) / 100.0;
        if (v > cutoff) return partial(res, v, t0);
        // the recorded line and its features
        List<long[]> line = null;
        int needDrops = thr.dropsU, needLong = thr.longU;
        if (thr.exact()) {
            search.useSim(sim);
            line = featureLine(sim, cells, start, target, needDrops, needLong, thr.variety);
            if (line == null) {
                search.reset(searchSeconds);
                line = search.lineFor(cells, start, moves, target);
            }
        }
        if (line == null) line = beamLine;
        // shortest prefix reaching the target
        List<long[]> prefix = new ArrayList<>();
        int total = 0;
        for (long[] m : line) { prefix.add(m); total += (int) m[3]; if (total >= target) break; }
        if (total < target) return fail(res, "no line reaches the target");
        res.line = prefix;
        replay(sim, cells, start, prefix, res);
        if (res.drops < needDrops) v += (needDrops - res.drops) / 3.0;
        if (needLong > 0 && res.longest < needLong) v += (needLong - res.longest) / 4.0;
        if (thr.variety && !res.variety) { res.hardFail = true; v += 0.5; }
        if (v > cutoff) return partial(res, v, t0);
        // fewer moves: the strong form, recorded always
        int fewerNeed = target;
        boolean fewerReaches = reaches(sim, cells, start, moves - 1, fewerNeed);
        res.fewerBest = fewerReaches ? target : -1;
        if (thr.strongU && fewerReaches) { v += 0.3; if (moves == 3) res.hardFail = true; }
        // drop blind
        Sim blind = sim.variant(true, true);
        res.blindReaches = reaches(blind, cells, blind.startPos(), moves, target);
        if (res.blindReaches) { v += 0.5; res.hardFail = true; }
        // bonus off
        Sim off = sim.variant(false, false);
        res.bonusOffReaches = reaches(off, cells, off.startPos(), moves, target);
        if (thr.bonusOffU && res.bonusOffReaches) { v += 0.3; if (tier >= 4) res.hardFail = true; }
        if (v > cutoff) return partial(res, v, t0);
        // order shuffles
        int below = 0;
        for (int s = 1; s <= 10; s++) {
            if (below + (11 - s) < thr.shufU && v + (thr.shufU - below - (11 - s)) / 10.0 > cutoff) { below += 0; res.shufBelow = below; return partial(res, v + (thr.shufU - below - (11 - s)) / 10.0, t0); }
            Sim sh = sim.withQueues(shuffled(spec.queues, s));
            if (!reaches(sh, cells, sh.startPos(), moves, target)) below++;
        }
        res.shufBelow = below;
        if (below < thr.shufU) v += (thr.shufU - below) / 10.0;
        if (v > cutoff) return partial(res, v, t0);
        // dead first moves
        int[] idx = new int[first.size];
        for (int i = 0; i < idx.length; i++) idx[i] = i;
        int checkCount = idx.length;
        if (climb && idx.length > 40) {
            Random rnd = new Random(sampleSeed);
            for (int i = idx.length - 1; i > 0; i--) { int j = rnd.nextInt(i + 1); int t = idx[i]; idx[i] = idx[j]; idx[j] = t; }
            checkCount = 40;
        }
        int dead = 0;
        search.useSim(sim);
        for (int k = 0; k < checkCount; k++) {
            int i = idx[k];
            if (first.pts[i] >= target) continue;
            int[][] child = sim.apply(cells, start, first.mask[i], first.last[i], first.res[i]);
            if (!reaches(sim, child[0], child[1], moves - 1, target - first.pts[i])) dead++;
        }
        res.deadCount = dead;
        res.deadChecked = checkCount;
        if (dead * 100L < (long) thr.deadU * checkCount) v += (thr.deadU - dead * 100.0 / checkCount) / 60.0;
        if (timedOutAny) return fail(res, "a check timed out");
        res.violation = v + (res.hardFail ? 1000 : 0);
        res.seconds = (System.nanoTime() - t0) / 1.0e9;
        return res;
    }

    /** True when a finished result passes every criterion at the thresholds of t (the values themselves do not change with t, except the target). */
    static boolean passes(Result r, Thr t) {
        if (!r.ok || r.hardFail) return false;
        int target = r.target;
        if (r.g1 >= target || r.g2 >= target) return false;
        if (r.g1 * 100L > (long) t.gU * target || r.g2 * 100L > (long) t.gU * target) return false;
        if (t.l2 && r.l2 >= target) return false;
        if (r.rWins * 1000L > (long) t.rU * r.rSamples) return false;
        if (r.drops < t.dropsU) return false;
        if (t.longU > 0 && r.longest < t.longU) return false;
        if (t.variety && !r.variety) return false;
        if (t.strongU && r.fewerBest >= 0) return false;
        if (r.blindReaches) return false;
        if (t.bonusOffU && r.bonusOffReaches) return false;
        if (r.shufBelow < t.shufU) return false;
        if (r.deadCount * 100L < (long) t.deadU * r.deadChecked) return false;
        return true;
    }

    private double gViolation(int g, int target) {
        double v = 0;
        if (g >= target) v += 0.5 + (g - target) / (double) target;
        if (g * 100L > (long) thr.gU * target) v += (g * 100.0 / target - thr.gU) / 100.0;
        return v;
    }

    private Result fail(Result res, String why) {
        res.ok = false;
        res.why = why;
        res.hardFail = true;
        res.violation = 10000;
        return res;
    }

    private Result partial(Result res, double v, long t0) {
        res.partial = true;
        res.violation = v + (res.hardFail ? 1000 : 0);
        res.seconds = (System.nanoTime() - t0) / 1.0e9;
        return res;
    }

    /** Replays a line with dropped tile flags: drops (chains using a dropped tile), longest chain, a variety chain. */
    void replay(Sim sim, int[] cells, int[] start, List<long[]> line, Result res) {
        int[] c = cells, p = start;
        int[] flags = new int[cells.length];
        int drops = 0, longest = 0;
        boolean variety = false;
        res.order = new ArrayList<>();
        for (long[] m : line) {
            long mask = m[0];
            int used = 0;
            for (int i = 0; i < sim.n; i++) if (((mask >> i) & 1L) == 1L) used |= flags[i];
            drops += used;
            int count = (int) m[4];
            longest = Math.max(longest, count);
            int lo = Integer.MAX_VALUE;
            for (int i = 0; i < sim.n; i++) if (((mask >> i) & 1L) == 1L) lo = Math.min(lo, c[i]);
            int hiV = c[(int) m[1]];
            if (count >= 4 && hiV - lo + 1 >= 3) variety = true;
            res.order.add(sim.order(c, mask, (int) m[1]));
            int[][] n = sim.applyFlags(c, p, flags, mask, (int) m[1], (int) m[2]);
            c = n[0]; p = n[1]; flags = n[2];
        }
        res.drops = drops;
        res.longest = longest;
        res.variety = variety;
    }

    // ---- a recorded line that meets the line criteria ----

    private long nodeCap;
    private long nodesUsed;

    /** A line (entries: mask, last, res, pts, count) reaching target, with its last chain needed and the features. */
    List<long[]> featureLine(Sim sim, int[] cells, int[] start, int target, int needDrops, int needLong, boolean needVar) {
        nodeCap = climb ? 300000 : 20000000;
        nodesUsed = 0;
        ArrayList<long[]> path = new ArrayList<>();
        boolean ok = dfs(sim, cells, start, new int[cells.length], moves, 0, 0, 0, false, target, needDrops, needLong, needVar, path);
        featureNodes = nodesUsed;
        return ok ? path : null;
    }

    private boolean dfs(Sim sim, int[] cells, int[] pos, int[] flags, int r, int score, int drops, int longest, boolean var,
                        int target, int needDrops, int needLong, boolean needVar, ArrayList<long[]> path) {
        if (++nodesUsed > nodeCap) return false;
        Sim.Moves mv = sim.enumerate(cells);
        long[] order = new long[mv.size];
        for (int i = 0; i < mv.size; i++) order[i] = ((long) mv.pts[i] << 32) | i;
        java.util.Arrays.sort(order);
        for (int j = mv.size - 1; j >= 0; j--) {
            int i = (int) (order[j] & 0xffffffffL);
            int ns = score + mv.pts[i];
            long mask = mv.mask[i];
            int used = 0, lo = Integer.MAX_VALUE;
            for (int k = 0; k < sim.n; k++) if (((mask >> k) & 1L) == 1L) { used |= flags[k]; lo = Math.min(lo, cells[k]); }
            int nd = drops + used;
            int nl = Math.max(longest, mv.count[i]);
            boolean nv = var || (mv.count[i] >= 4 && cells[mv.last[i]] - lo + 1 >= 3);
            path.add(new long[] {mask, mv.last[i], mv.res[i], mv.pts[i], mv.count[i]});
            if (ns >= target) {
                if (nd >= needDrops && nl >= needLong && (!needVar || nv)) return true;
            } else if (r > 1 && nd + (r - 1) >= needDrops) {
                int[][] child = sim.applyFlags(cells, pos, flags, mask, mv.last[i], mv.res[i]);
                if (ns + search.upper(child[0], child[1], r - 1) >= target
                    && dfs(sim, child[0], child[1], child[2], r - 1, ns, nd, nl, nv, target, needDrops, needLong, needVar, path)) return true;
                if (nodesUsed > nodeCap) return false;
            }
            path.remove(path.size() - 1);
        }
        return false;
    }
}

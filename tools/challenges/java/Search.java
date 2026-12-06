import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;

/**
 * The solver for one Sim: exact search (branch and bound with a lossy transposition table), beam search,
 * the greedy players G1 and G2, the lookahead L2 and the random player R (GDD 22.3).
 *
 * Tie orders (GDD 22.3 words "cell list in reading order"; a distinct move has no unique drag order, so a
 * chain's cell list is its cells sorted in reading order): compare the sorted lists cell by cell, then the
 * last cell. R uses SplitMix64, not Godot's generator (Java cannot reproduce it).
 */
final class Search {
    Sim sim;
    long salt;
    long deadlineNs = Long.MAX_VALUE;
    boolean timedOut;
    long nodes;

    // transposition table: key, lo (a score known reachable), hi (nothing at or above hi is reachable)
    private final long[] tKey;
    private final int[] tLo;
    private final int[] tHi;
    private final int tMask;

    Search(Sim sim, int tableBits) {
        this.sim = sim;
        int size = 1 << tableBits;
        tKey = new long[size];
        tLo = new int[size];
        tHi = new int[size];
        tMask = size - 1;
    }

    /** Searches another simulation (other queues, no bonus, blockers) with the same table: old entries are ignored. */
    void useSim(Sim other) { sim = other; salt = salt * 6364136223846793005L + 1442695040888963407L; }

    void reset(double seconds) {
        deadlineNs = seconds >= 1.0e8 ? Long.MAX_VALUE : System.nanoTime() + (long) (seconds * 1.0e9);
        timedOut = false;
        nodes = 0;
    }

    void clearTable() { Arrays.fill(tKey, 0L); }

    private boolean expired() {
        if ((nodes & 1023) == 0 && System.nanoTime() > deadlineNs) timedOut = true;
        return timedOut;
    }

    /** A bound: the most points moves r can still score from this board, never below the truth. */
    long upper(int[] cells, int[] pos, int r) {
        if (r <= 0) return 0;
        long b1 = sim.relaxedOne(cells);
        if (r == 1) return b1;
        long m = sim.mass(cells);
        long total = b1;
        for (int k = 1; k < r; k++) {
            m += sim.dropMass(pos, sim.rows);
            total += Sim.loosePoints(m);
        }
        return total;
    }

    static int[] countsOf(int[] cells) {
        int[] counts = new int[72];
        for (int v : cells) if (v > 0 && v < 70) counts[v]++;
        return counts;
    }

    /** The bound of Sim.relaxedOne, from tile counts. */
    long relaxedCounts(int[] counts) {
        long best = 0;
        for (int v0 = 1; v0 < 70; v0++) {
            if (counts[v0] < 2) continue;
            long sum = 0;
            int cnt = 0, v = v0;
            while (v < 70 && counts[v] > 0) { sum += (long) counts[v] << v; cnt += counts[v]; v++; }
            best = Math.max(best, sim.points(sum, cnt, v - v0));
        }
        return best;
    }

    /** upper() for the board after a move, worked out from counts without applying the move. */
    long upperAfter(int[] counts, int[] cells, Sim.Moves mv, int i, int[] pos, int r, int[] work, int[] childPos) {
        System.arraycopy(counts, 0, work, 0, 72);
        long mask = mv.mask[i];
        int[] k = new int[Sim.COLS];
        for (int c = 0; c < sim.n; c++) {
            if (((mask >> c) & 1L) == 1L) { int v = cells[c]; if (v < 70) work[v]--; k[c % Sim.COLS]++; }
        }
        work[mv.res[i]]++;
        for (int col = 0; col < Sim.COLS; col++) {
            int[] q = sim.queues[col];
            childPos[col] = (pos[col] + k[col]) % q.length;
            if (!sim.blind) for (int j = 0; j < k[col]; j++) work[q[(pos[col] + j) % q.length]]++;
        }
        childPos[Sim.COLS] = pos[Sim.COLS];
        long total = relaxedCounts(work);
        if (r <= 1) return total;
        long m = 0;
        for (int v = 1; v < 70; v++) if (work[v] > 0) m += (long) work[v] << v;
        for (int step = 1; step < r; step++) {
            m += sim.dropMass(childPos, sim.rows);
            total += Sim.loosePoints(m);
        }
        return total;
    }

    /**
     * Returns a score of at least need that a line of r moves reaches from this state, or -1 when none does.
     * (-1 is a proof unless timedOut.) A line stops early when no move is left.
     */
    int reach(int[] cells, int[] pos, int r, int need) {
        if (need <= 0) return 0;
        if (r <= 0) return -1;
        if (expired()) return -1;
        nodes++;
        long k = Sim.key(cells, pos, r) ^ salt;
        int slot = (int) (k >>> 20) & tMask;
        int lo = 0, hi = Integer.MAX_VALUE;
        if (tKey[slot] == k) {
            lo = tLo[slot];
            hi = tHi[slot];
            if (lo >= need) return lo;
            if (hi <= need) return -1;
        }
        Sim.Moves mv = sim.enumerate(cells);
        int result = -1;
        if (mv.size == 0) {
            lo = 0; hi = 1;
        } else if (r == 1) {
            int best = 0;
            for (int i = 0; i < mv.size; i++) best = Math.max(best, mv.pts[i]);
            lo = best; hi = best + 1;
            result = best >= need ? best : -1;
        } else {
            long[] order = new long[mv.size];
            for (int i = 0; i < mv.size; i++) order[i] = ((long) mv.pts[i] << 32) | (long) i;
            Arrays.sort(order);
            boolean found = false;
            int[] counts = countsOf(cells);
            int[] work = new int[72];
            int[] childPos = new int[Sim.COLS + 1];
            for (int j = mv.size - 1; j >= 0 && !found; j--) {
                int i = (int) (order[j] & 0xffffffffL);
                int p = mv.pts[i];
                int needChild = need - p;
                if (needChild <= 0) { result = p; lo = Math.max(lo, p); found = true; break; }
                if (upperAfter(counts, cells, mv, i, pos, r - 1, work, childPos) < needChild) continue;
                int[][] child = sim.apply(cells, pos, mv.mask[i], mv.last[i], mv.res[i]);
                int sub = reach(child[0], child[1], r - 1, needChild);
                if (timedOut) return -1;
                if (sub >= 0) { result = p + sub; lo = Math.max(lo, result); found = true; }
            }
            if (!found) hi = Math.min(hi, need);
        }
        if (!timedOut) {
            if (tKey[slot] != k) { tKey[slot] = k; tLo[slot] = lo; tHi[slot] = hi; }
            else { tLo[slot] = Math.max(tLo[slot], lo); tHi[slot] = Math.min(tHi[slot], hi); }
        }
        return result;
    }

    /** The exact best score of r moves, given a known reachable lower bound lb. Check timedOut afterwards. */
    int best(int[] cells, int[] pos, int r, int lb) {
        int cur = lb;
        while (true) {
            int got = reach(cells, pos, r, cur + 1);
            if (timedOut) return cur;
            if (got < 0) return cur;
            cur = got;
        }
    }

    /** One line of r moves that scores at least need (after reach has said yes). Entries: mask, last, res, pts, count. */
    List<long[]> lineFor(int[] cells, int[] pos, int r, int need) {
        List<long[]> line = new ArrayList<>();
        int[] c = cells, p = pos;
        int left = need;
        for (int step = r; step >= 1 && left > 0; step--) {
            Sim.Moves mv = sim.enumerate(c);
            boolean moved = false;
            Integer[] idx = new Integer[mv.size];
            for (int i = 0; i < mv.size; i++) idx[i] = i;
            final Sim.Moves fm = mv;
            Arrays.sort(idx, (a, b) -> Integer.compare(fm.pts[b], fm.pts[a]));
            for (int i : idx) {
                int pt = mv.pts[i];
                int nc = left - pt;
                int[][] child = sim.apply(c, p, mv.mask[i], mv.last[i], mv.res[i]);
                if (nc <= 0 || (step > 1 && reach(child[0], child[1], step - 1, nc) >= 0)) {
                    line.add(new long[] {mv.mask[i], mv.last[i], mv.res[i], pt, mv.count[i]});
                    c = child[0]; p = child[1]; left = nc; moved = true;
                    break;
                }
            }
            if (!moved) return null;
        }
        return left <= 0 ? line : null;
    }

    // ---- beam search ----

    static final class Node {
        int[] cells, pos;
        int score;
        Node parent;
        long mask; int last, res, pts, count;
        double rank;
    }

    /**
     * Returns the best final node of a beam search. Children are ranked from tile counts
     * (score plus half the relaxed bound of the next chain) without applying the moves; only the
     * best distinct ones are applied.
     */
    Node beam(int[] cells, int[] pos, int r, int width) {
        Node root = new Node();
        root.cells = cells; root.pos = pos;
        Node best = root;
        List<Node> level = new ArrayList<>();
        level.add(root);
        int[] work = new int[72];
        int[] childPos = new int[Sim.COLS + 1];
        for (int step = 0; step < r; step++) {
            boolean lastStep = step == r - 1;
            // candidates: parent index, move index, rank
            int cap = 256;
            int[] cp = new int[cap], ci = new int[cap];
            double[] cr = new double[cap];
            double[] cs = new double[cap];
            int nc = 0;
            List<Sim.Moves> all = new ArrayList<>();
            Node bestChildParent = null;
            int bestChildMove = -1, bestChildScore = best.score;
            for (int pi = 0; pi < level.size(); pi++) {
                Node s = level.get(pi);
                Sim.Moves mv = sim.enumerate(s.cells);
                all.add(mv);
                int[] counts = lastStep ? null : countsOf(s.cells);
                for (int i = 0; i < mv.size; i++) {
                    int sc = s.score + mv.pts[i];
                    if (sc > bestChildScore) { bestChildScore = sc; bestChildParent = s; bestChildMove = i; }
                    if (lastStep) continue;
                    if (nc == cp.length) {
                        cap *= 2;
                        cp = java.util.Arrays.copyOf(cp, cap); ci = java.util.Arrays.copyOf(ci, cap);
                        cr = java.util.Arrays.copyOf(cr, cap); cs = java.util.Arrays.copyOf(cs, cap);
                    }
                    double rank = sc + 0.5 * upperAfter(counts, s.cells, mv, i, s.pos, 1, work, childPos);
                    cp[nc] = pi; ci[nc] = i; cr[nc] = rank; cs[nc] = sc;
                    nc++;
                }
            }
            if (bestChildParent != null) {
                Sim.Moves mv = all.get(level.indexOf(bestChildParent));
                int[][] child = sim.apply(bestChildParent.cells, bestChildParent.pos, mv.mask[bestChildMove], mv.last[bestChildMove], mv.res[bestChildMove]);
                Node nd = new Node();
                nd.cells = child[0]; nd.pos = child[1]; nd.score = bestChildScore; nd.parent = bestChildParent;
                nd.mask = mv.mask[bestChildMove]; nd.last = mv.last[bestChildMove]; nd.res = mv.res[bestChildMove];
                nd.pts = mv.pts[bestChildMove]; nd.count = mv.count[bestChildMove];
                best = nd;
            }
            if (lastStep || nc == 0) break;
            Integer[] idx = new Integer[nc];
            for (int i = 0; i < nc; i++) idx[i] = i;
            final double[] rr = cr;
            java.util.Arrays.sort(idx, (x, y) -> Double.compare(rr[y], rr[x]));
            List<Node> next = new ArrayList<>();
            HashSet<Long> seen = new HashSet<>();
            for (int k = 0; k < nc && next.size() < width; k++) {
                int i = idx[k];
                Node s = level.get(cp[i]);
                Sim.Moves mv = all.get(cp[i]);
                int m = ci[i];
                int[][] child = sim.apply(s.cells, s.pos, mv.mask[m], mv.last[m], mv.res[m]);
                if (!seen.add(Sim.key(child[0], child[1], 0))) continue;
                Node nd = new Node();
                nd.cells = child[0]; nd.pos = child[1]; nd.score = (int) cs[i]; nd.parent = s;
                nd.mask = mv.mask[m]; nd.last = mv.last[m]; nd.res = mv.res[m]; nd.pts = mv.pts[m]; nd.count = mv.count[m];
                next.add(nd);
            }
            level = next;
        }
        return best;
    }

    static List<long[]> lineOf(Node node) {
        List<long[]> line = new ArrayList<>();
        for (Node x = node; x.parent != null; x = x.parent) line.add(0, new long[] {x.mask, x.last, x.res, x.pts, x.count});
        return line;
    }

    // ---- the players ----

    /** True when chain a beats chain b in the tie order that comes after points and tiles (reading order, then last cell). */
    static boolean earlier(long maskA, int lastA, long maskB, int lastB) {
        long diff = maskA ^ maskB;
        if (diff != 0) return ((maskA & diff & -diff) != 0);
        return lastA < lastB;
    }

    /** G1 (byLength false) or G2 (true). Returns the score after r moves. */
    int greedy(int[] cells, int[] pos, int r, boolean byLength) {
        int[] c = cells, p = pos;
        int score = 0;
        for (int step = 0; step < r; step++) {
            Sim.Moves mv = sim.enumerate(c);
            if (mv.size == 0) break;
            int pick = 0;
            for (int i = 1; i < mv.size; i++) if (greedyBetter(mv, i, pick, byLength)) pick = i;
            score += mv.pts[pick];
            int[][] child = sim.apply(c, p, mv.mask[pick], mv.last[pick], mv.res[pick]);
            c = child[0]; p = child[1];
        }
        return score;
    }

    private boolean greedyBetter(Sim.Moves mv, int a, int b, boolean byLength) {
        int ka = byLength ? mv.count[a] : mv.pts[a], kb = byLength ? mv.count[b] : mv.pts[b];
        if (ka != kb) return ka > kb;
        int sa = byLength ? mv.pts[a] : mv.count[a], sb = byLength ? mv.pts[b] : mv.count[b];
        if (sa != sb) return sa > sb;
        return earlier(mv.mask[a], mv.last[a], mv.mask[b], mv.last[b]);
    }

    /** The best single chain's points on a board. */
    int bestOne(int[] cells) {
        Sim.Moves mv = sim.enumerate(cells);
        int best = 0;
        for (int i = 0; i < mv.size; i++) best = Math.max(best, mv.pts[i]);
        return best;
    }

    /** L2: each move is the first chain of the best 2 move line (ties: first chain's points, tiles, reading order). */
    int lookahead(int[] cells, int[] pos, int r) {
        int[] c = cells, p = pos;
        int score = 0;
        for (int step = 0; step < r; step++) {
            Sim.Moves mv = sim.enumerate(c);
            if (mv.size == 0) break;
            int pick = -1;
            long pickTotal = -1;
            for (int i = 0; i < mv.size; i++) {
                long total = mv.pts[i];
                if (r - step >= 2) {
                    int[][] child = sim.apply(c, p, mv.mask[i], mv.last[i], mv.res[i]);
                    total += bestOne(child[0]);
                }
                boolean better;
                if (pick < 0 || total != pickTotal) better = pick < 0 || total > pickTotal;
                else if (mv.pts[i] != mv.pts[pick]) better = mv.pts[i] > mv.pts[pick];
                else if (mv.count[i] != mv.count[pick]) better = mv.count[i] > mv.count[pick];
                else better = earlier(mv.mask[i], mv.last[i], mv.mask[pick], mv.last[pick]);
                if (better) { pick = i; pickTotal = total; }
            }
            score += mv.pts[pick];
            int[][] child = sim.apply(c, p, mv.mask[pick], mv.last[pick], mv.res[pick]);
            c = child[0]; p = child[1];
        }
        return score;
    }

    /** SplitMix64: R's documented generator. range(a, b) = a + (next unsigned mod (b - a + 1)). */
    static final class Rng {
        long state;
        Rng(long seed) { state = seed; }
        long next() {
            long z = (state += 0x9E3779B97F4A7C15L);
            z = (z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9L;
            z = (z ^ (z >>> 27)) * 0x94D049BB133111EBL;
            return z ^ (z >>> 31);
        }
        int range(int a, int b) { return a + (int) Long.remainderUnsigned(next(), b - a + 1); }
    }

    /** R: one playout (draw order of GDD 22.3). True when the score reaches target within r moves. */
    boolean randomPlayout(int[] cells, int[] pos, int r, int target, long seed) {
        Rng rng = new Rng(seed);
        int[] c = cells, p = pos;
        int score = 0;
        int[] starts = new int[sim.n];
        int[] chain = new int[sim.n];
        int[] joinable = new int[8];
        for (int step = 0; step < r && score < target; step++) {
            int ns = 0;
            for (int i = 0; i < sim.n; i++) {
                if (c[i] <= 0) continue;
                for (int nb : sim.neighbors[i]) if (c[nb] == c[i]) { starts[ns++] = i; break; }
            }
            if (ns == 0) break;
            int len = 1;
            chain[0] = starts[rng.range(0, ns - 1)];
            long mask = 1L << chain[0];
            while (true) {
                int tip = chain[len - 1];
                int tv = c[tip];
                int m = 0;
                for (int nb : sim.neighbors[tip]) {
                    if (((mask >> nb) & 1L) != 0) continue;
                    int v = c[nb];
                    if (v == tv || (len >= 2 && v == tv + 1)) joinable[m++] = nb;
                }
                if (m == 0) break;
                if (len >= 2 && rng.range(0, 1) == 0) break;
                // the list must be in reading order (neighbors are already ascending)
                int pick = joinable[rng.range(0, m - 1)];
                chain[len++] = pick;
                mask |= 1L << pick;
            }
            long sum = 0;
            for (int k = 0; k < len; k++) sum += 1L << c[chain[k]];
            int variety = c[chain[len - 1]] - c[chain[0]] + 1;
            score += (int) sim.points(sum, len, variety);
            int[][] child = sim.apply(c, p, mask, chain[len - 1], Sim.floorLog2(sum));
            c = child[0]; p = child[1];
        }
        return score >= target;
    }
}

import java.util.Arrays;

/**
 * Fast simulation of a challenge (GDD 22.1 and 22.2). Tiles are exponents (tile = 2^k), 0 is empty,
 * 5 columns. A state is a board (int[]) plus positions (int[6]: five queue positions and a counter
 * of blockers dropped, used only in drop blind mode). The game's rules are the GDScript ChallengeRules;
 * tests/core replays a fixture written by Fixture.java on ChallengeRules, so any difference is a bug here.
 */
final class Sim {
    static final int COLS = 5;
    static final int BLOCKER = 1000;
    static final int[] LENGTH_PCT = {0, 10, 16, 20, 23, 26, 28, 30, 32, 33, 35};
    static final int[] VARIETY_PCT = {5, 8, 10, 12, 13, 14, 15};

    final int rows;
    final int n;
    final int[][] queues;
    final boolean bonusOn;
    final boolean blind;
    final int[][] neighbors;

    Sim(int rows, int[][] queues, boolean bonusOn, boolean blind) {
        this.rows = rows;
        this.n = rows * COLS;
        this.queues = queues;
        this.bonusOn = bonusOn;
        this.blind = blind;
        this.neighbors = new int[n][];
        for (int i = 0; i < n; i++) {
            int x = i % COLS, y = i / COLS;
            int[] tmp = new int[8];
            int c = 0;
            for (int dy = -1; dy <= 1; dy++) {
                for (int dx = -1; dx <= 1; dx++) {
                    if (dx == 0 && dy == 0) continue;
                    int nx = x + dx, ny = y + dy;
                    if (nx >= 0 && nx < COLS && ny >= 0 && ny < rows) tmp[c++] = ny * COLS + nx;
                }
            }
            neighbors[i] = Arrays.copyOf(tmp, c);
        }
    }

    Sim variant(boolean bonus, boolean blindMode) { return new Sim(rows, queues, bonus, blindMode); }
    Sim withQueues(int[][] q) { return new Sim(rows, q, bonusOn, blind); }

    int[] startPos() { return new int[COLS + 1]; }

    /** Points of a chain: sum plus the chain bonus (GDD 11.6, D-48). */
    long points(long sum, int count, int variety) {
        if (!bonusOn) return sum;
        int step = Math.min(count / 4, LENGTH_PCT.length - 1);
        int share = LENGTH_PCT[step];
        if (variety >= 3) share += VARIETY_PCT[Math.min(variety - 3, VARIETY_PCT.length - 1)];
        return sum + (sum * share + 50) / 100;
    }

    static int floorLog2(long v) { return 63 - Long.numberOfLeadingZeros(v); }

    /** The moves of one board: distinct (cell set, last cell). */
    static final class Moves {
        long[] mask = new long[64];
        int[] last = new int[64];
        int[] pts = new int[64];
        int[] count = new int[64];
        int[] res = new int[64];
        int size;

        void add(long m, int l, int p, int c, int r) {
            if (size == mask.length) {
                int cap = size * 2;
                mask = Arrays.copyOf(mask, cap);
                last = Arrays.copyOf(last, cap);
                pts = Arrays.copyOf(pts, cap);
                count = Arrays.copyOf(count, cap);
                res = Arrays.copyOf(res, cap);
            }
            mask[size] = m; last[size] = l; pts[size] = p; count[size] = c; res[size] = r;
            size++;
        }
    }

    /** Open addressing set of longs, for the distinct move test. */
    static final class LongSet {
        long[] keys = new long[256];
        int size;
        void clear() { Arrays.fill(keys, -1L); size = 0; }
        LongSet() { Arrays.fill(keys, -1L); }
        boolean add(long k) {
            if (size * 2 >= keys.length) grow();
            int mask = keys.length - 1;
            int i = (int) (k * 0x9E3779B97F4A7C15L >>> 40) & mask;
            while (keys[i] != -1L) {
                if (keys[i] == k) return false;
                i = (i + 1) & mask;
            }
            keys[i] = k;
            size++;
            return true;
        }
        void grow() {
            long[] old = keys;
            keys = new long[old.length * 2];
            Arrays.fill(keys, -1L);
            size = 0;
            for (long k : old) if (k != -1L) add(k);
        }
    }

    private final LongSet seen = new LongSet();
    static final int MOVE_LIMIT = 400000;
    boolean overflow;

    Moves enumerate(int[] cells) {
        Moves out = new Moves();
        seen.clear();
        overflow = false;
        for (int a = 0; a < n; a++) {
            int v = cells[a];
            if (v <= 0) continue;
            for (int b : neighbors[a]) {
                if (cells[b] == v) {
                    long mask = (1L << a) | (1L << b);
                    if (seen.add((mask << 5) | b)) extend(cells, mask, b, v, v, 2, 2L << v, out);
                }
            }
            if (overflow) break;
        }
        return out;
    }

    private void extend(int[] cells, long mask, int last, int firstV, int lastV, int count, long sum, Moves out) {
        if (out.size > MOVE_LIMIT) { overflow = true; return; }
        out.add(mask, last, (int) points(sum, count, lastV - firstV + 1), count, floorLog2(sum));
        for (int nb : neighbors[last]) {
            if (((mask >> nb) & 1L) == 1L) continue;
            int nv = cells[nb];
            if (nv == lastV || nv == lastV + 1) {
                long nm = mask | (1L << nb);
                if (seen.add((nm << 5) | nb)) extend(cells, nm, nb, firstV, nv, count + 1, sum + (1L << nv), out);
            }
        }
    }

    boolean hasMove(int[] cells) {
        for (int a = 0; a < n; a++) {
            int v = cells[a];
            if (v <= 0) continue;
            for (int b : neighbors[a]) if (cells[b] == v) return true;
        }
        return false;
    }

    /** Result of a move: the new board in out, positions in pos2 (copies of the inputs are made). */
    int[][] apply(int[] cells, int[] pos, long mask, int last, int res) {
        int[] board = cells.clone();
        int[] np = pos.clone();
        for (int i = 0; i < n; i++) if (((mask >> i) & 1L) == 1L) board[i] = 0;
        board[last] = res;
        for (int col = 0; col < COLS; col++) {
            int landing = rows - 1;
            for (int row = rows - 1; row >= 0; row--) {
                int v = board[row * COLS + col];
                if (v != 0) {
                    if (row != landing) { board[landing * COLS + col] = v; board[row * COLS + col] = 0; }
                    landing--;
                }
            }
            if (landing >= 0) {
                int[] q = queues[col];
                int p = np[col];
                while (landing >= 0) {
                    if (blind) { board[landing * COLS + col] = BLOCKER + 4 * np[COLS]; np[COLS]++; }
                    else board[landing * COLS + col] = q[p];
                    p = (p + 1) % q.length;
                    landing--;
                }
                np[col] = p;
            }
        }
        return new int[][] {board, np};
    }

    /** As apply, with a parallel array of "dropped tile" flags (1 = the tile or a tile that made it dropped in). */
    int[][] applyFlags(int[] cells, int[] pos, int[] flags, long mask, int last, int res) {
        int any = 0;
        for (int i = 0; i < n; i++) if (((mask >> i) & 1L) == 1L) any = Math.max(any, flags[i]);
        int[] fl = flags.clone();
        for (int i = 0; i < n; i++) if (((mask >> i) & 1L) == 1L) fl[i] = 0;
        fl[last] = any;
        int[] board = cells.clone();
        int[] np = pos.clone();
        for (int i = 0; i < n; i++) if (((mask >> i) & 1L) == 1L) board[i] = 0;
        board[last] = res;
        for (int col = 0; col < COLS; col++) {
            int landing = rows - 1;
            for (int row = rows - 1; row >= 0; row--) {
                int v = board[row * COLS + col];
                if (v != 0) {
                    if (row != landing) {
                        board[landing * COLS + col] = v; board[row * COLS + col] = 0;
                        fl[landing * COLS + col] = fl[row * COLS + col]; fl[row * COLS + col] = 0;
                    }
                    landing--;
                }
            }
            int[] q = queues[col];
            int p = np[col];
            while (landing >= 0) {
                board[landing * COLS + col] = q[p];
                fl[landing * COLS + col] = 1;
                p = (p + 1) % q.length;
                landing--;
            }
            np[col] = p;
        }
        return new int[][] {board, np, fl};
    }

    static long key(int[] cells, int[] pos, int r) {
        long h = 0xcbf29ce484222325L + r;
        for (int v : cells) { h ^= v; h *= 0x100000001b3L; h ^= h >>> 29; }
        for (int v : pos) { h ^= (v + 77); h *= 0x100000001b3L; h ^= h >>> 29; }
        return h * 0x9E3779B97F4A7C15L;
    }

    /** An upper bound on the points of one chain made of tiles on this board (geometry ignored). */
    int relaxedOne(int[] cells) {
        int[] counts = new int[72];
        for (int v : cells) if (v > 0 && v < 70) counts[v]++;
        int best = 0;
        for (int v0 = 1; v0 < 70; v0++) {
            if (counts[v0] < 2) continue;
            long sum = 0;
            int cnt = 0, v = v0;
            while (v < 70 && counts[v] > 0) { sum += (long) counts[v] << v; cnt += counts[v]; v++; }
            best = Math.max(best, (int) points(sum, cnt, v - v0));
        }
        return best;
    }

    long mass(int[] cells) {
        long total = 0;
        for (int v : cells) if (v > 0 && v < 70) total += 1L << v;
        return total;
    }

    /** The mass of the next `perColumn` tiles of every queue from pos. */
    long dropMass(int[] pos, int perColumn) {
        long total = 0;
        for (int c = 0; c < COLS; c++) {
            int[] q = queues[c];
            for (int k = 0; k < Math.min(perColumn, q.length * 2); k++) total += 1L << q[(pos[c] + k) % q.length];
        }
        return total;
    }

    /** The most points one chain can score when its tiles have this total mass (a loose bound, bonus at most 50 percent). */
    static long loosePoints(long mass) { return mass + (mass * 50 + 50) / 100; }

    /** The cells of a chain (mask, last) in a valid drag order, or null. */
    int[] order(int[] cells, long mask, int last) {
        for (int first = 0; first < n; first++) {
            if (((mask >> first) & 1L) == 0) continue;
            for (int second : neighbors[first]) {
                if (((mask >> second) & 1L) == 1L && cells[second] == cells[first]) {
                    int[] path = new int[Long.bitCount(mask)];
                    path[0] = first; path[1] = second;
                    if (walk(cells, mask, last, path, 2, (1L << first) | (1L << second))) return path;
                }
            }
        }
        return null;
    }

    private boolean walk(int[] cells, long mask, int last, int[] path, int len, long used) {
        if (used == mask) return path[len - 1] == last;
        int tip = path[len - 1];
        for (int nb : neighbors[tip]) {
            if (((mask >> nb) & 1L) == 0 || ((used >> nb) & 1L) == 1L) continue;
            int v = cells[nb], tv = cells[tip];
            if (v == tv || v == tv + 1) {
                path[len] = nb;
                if (walk(cells, mask, last, path, len + 1, used | (1L << nb))) return true;
            }
        }
        return false;
    }
}

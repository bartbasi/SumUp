import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * Writes tests/core/fixtures/challenge_cross_check.json: random challenge definitions and random lines,
 * played by this Java simulation. tests/core/test_challenge_cross_check.gd replays every line on the game's
 * ChallengeRules and compares every field. If they disagree, the Java is wrong.
 *
 * Usage: java -cp build/challenges Fixture SEED COUNT OUTPUT
 */
public final class Fixture {
    public static void main(String[] args) throws IOException {
        long seed = Long.parseLong(args[0]);
        int count = Integer.parseInt(args[1]);
        Path out = Paths.get(args[2]);
        System.out.println("Fixture seed " + seed + " cases " + count);
        Random rnd = new Random(seed);
        StringBuilder sb = new StringBuilder();
        sb.append("{\"generated_by\":\"tools/challenges/java/Fixture.java, never hand edited\",\"seed\":").append(seed).append(",\"cases\":[\n");
        int[] stats = new int[8];
        for (int c = 0; c < count; c++) {
            if (c > 0) sb.append(",\n");
            makeCase(rnd, c, sb, stats);
        }
        sb.append("\n]}\n");
        Files.createDirectories(out.getParent());
        Files.write(out, sb.toString().getBytes(StandardCharsets.UTF_8));
        System.out.println("steps " + stats[0] + " refused " + stats[1] + " won " + stats[2] + " out_of_moves " + stats[3]
            + " no_moves " + stats[4] + " longest " + stats[5] + " variety3 " + stats[6] + " wrapped " + stats[7]);
    }

    static void makeCase(Random rnd, int index, StringBuilder sb, int[] stats) {
        int rows = 4 + rnd.nextInt(5);
        int n = rows * 5;
        int kind = index % 7;           // 0 to 2 plain, 3 planted long chain, 4 sparse values, 5 short queues, 6 dead end
        int top = kind == 4 ? 7 : 2 + rnd.nextInt(5);
        int[] cells = new int[n];
        for (int i = 0; i < n; i++) cells[i] = kind == 4 ? 1 + 2 * rnd.nextInt(4) : 1 + rnd.nextInt(top);
        int[] planted = null;
        if (kind == 3) planted = plant(rnd, cells, rows, new int[] {4, 8, 12, 16}[(index / 7) % 4], (index / 28) % 2 == 0);
        int[][] queues = new int[5][];
        for (int c = 0; c < 5; c++) {
            int len = kind == 5 ? 1 + rnd.nextInt(4) : 1 + rnd.nextInt(14);
            queues[c] = new int[len];
            for (int k = 0; k < len; k++) queues[c][k] = kind == 4 ? 1 + 2 * rnd.nextInt(4) : 1 + rnd.nextInt(top);
        }
        if (kind == 6) {
            for (int i = 0; i < n; i++) cells[i] = 1 + (i % 5 & 1) + 2 * (i / 5 & 1);
            int a = rnd.nextInt(n - 1);
            if (a % 5 == 4) a--;
            cells[a] = 9; cells[a + 1] = 9;
            for (int c = 0; c < 5; c++) queues[c] = new int[] {20 + 3 * c, 21 + 3 * c};
        }
        int moves = kind == 6 ? 3 : 1 + rnd.nextInt(6);
        Sim sim = new Sim(rows, queues, true, false);
        if (!sim.hasMove(cells)) { cells[0] = cells[1]; }
        int target = kind == 6 ? 1000000 : 1 + rnd.nextInt(kind == 3 ? 3000 : 400);
        sb.append("{\"rows\":").append(rows).append(",\"moves\":").append(moves).append(",\"target\":").append(target)
          .append(",\"cells\":").append(arr(cells)).append(",\"queues\":[");
        for (int c = 0; c < 5; c++) { if (c > 0) sb.append(','); sb.append(arr(queues[c])); }
        sb.append("],\"steps\":[");
        int[] board = cells.clone();
        int[] pos = sim.startPos();
        int score = 0, left = moves;
        int status = 0;
        boolean first = true;
        int safety = 0;
        int emitted = 0;
        while (status == 0 && safety++ < 12) {
            int[] chain;
            boolean refused = false;
            if (first && planted != null) chain = planted;
            else if (rnd.nextInt(12) == 0) { chain = badChain(rnd, board, rows); refused = !validChain(sim, board, chain); }
            else chain = randomChain(rnd, sim, board, kind == 3 ? 95 : 55 + rnd.nextInt(40));
            first = false;
            if (chain == null) break;
            if (emitted++ > 0) sb.append(',');
            if (refused) {
                sb.append("{\"chain\":").append(arr(chain)).append(",\"valid\":false}");
                stats[1]++;
                continue;
            }
            long mask = 0; long sum = 0;
            int firstV = board[chain[0]], lastV = board[chain[chain.length - 1]];
            for (int cell : chain) { mask |= 1L << cell; sum += 1L << board[cell]; }
            int pts = (int) sim.points(sum, chain.length, lastV - firstV + 1);
            int[][] next = sim.apply(board, pos, mask, chain[chain.length - 1], Sim.floorLog2(sum));
            board = next[0];
            for (int c = 0; c < 5; c++) if (next[1][c] < pos[c]) stats[7]++;
            pos = next[1];
            score += pts;
            left--;
            if (score >= target) status = 1;
            else if (left < 1) status = 2;
            else if (!sim.hasMove(board)) status = 3;
            stats[0]++;
            stats[1 + status] += status == 0 ? 0 : 1;
            stats[5] = Math.max(stats[5], chain.length);
            if (chain.length >= 4 && lastV - firstV + 1 >= 3) stats[6]++;
            sb.append("{\"chain\":").append(arr(chain)).append(",\"valid\":true,\"points\":").append(pts).append(",\"score\":").append(score)
              .append(",\"moves_left\":").append(left).append(",\"status\":").append(status)
              .append(",\"cells\":").append(arr(board)).append(",\"positions\":").append(arr(java.util.Arrays.copyOf(pos, 5))).append('}');
        }
        sb.append("]}");
    }

    static String arr(int[] a) {
        StringBuilder s = new StringBuilder("[");
        for (int i = 0; i < a.length; i++) { if (i > 0) s.append(','); s.append(a[i]); }
        return s.append(']').toString();
    }

    static boolean validChain(Sim sim, int[] cells, int[] chain) {
        if (chain.length < 2) return false;
        long used = 0;
        for (int i = 0; i < chain.length; i++) {
            int cell = chain[i];
            if (cell < 0 || cell >= sim.n || ((used >> cell) & 1L) == 1L || cells[cell] <= 0) return false;
            used |= 1L << cell;
            if (i >= 1) {
                int prev = chain[i - 1];
                if (Math.abs(prev % 5 - cell % 5) > 1 || Math.abs(prev / 5 - cell / 5) > 1) return false;
                int pv = cells[prev], v = cells[cell];
                if (i == 1 ? v != pv : (v != pv && v != pv + 1)) return false;
            }
        }
        return true;
    }

    /** A chain that is wrong in one way: a revisit, a gap, a wrong value, a single tile. */
    static int[] badChain(Random rnd, int[] cells, int rows) {
        int n = rows * 5;
        int a = rnd.nextInt(n);
        switch (rnd.nextInt(4)) {
            case 0: return new int[] {a};
            case 1: return new int[] {a, a};
            case 2: return new int[] {a, (a + 2 + rnd.nextInt(n - 3)) % n};
            default: return new int[] {a, (a + 1) % n, (a + 2) % n};
        }
    }

    /** A random legal chain, or null when the board has no move. keep is the percent chance to extend. */
    static int[] randomChain(Random rnd, Sim sim, int[] cells, int keep) {
        List<Integer> starts = new ArrayList<>();
        for (int i = 0; i < sim.n; i++) {
            if (cells[i] <= 0) continue;
            for (int nb : sim.neighbors[i]) if (cells[nb] == cells[i]) { starts.add(i); break; }
        }
        if (starts.isEmpty()) return null;
        int[] chain = new int[sim.n];
        int len = 1;
        chain[0] = starts.get(rnd.nextInt(starts.size()));
        long mask = 1L << chain[0];
        while (true) {
            int tip = chain[len - 1];
            List<Integer> opts = new ArrayList<>();
            for (int nb : sim.neighbors[tip]) {
                if (((mask >> nb) & 1L) != 0) continue;
                int v = cells[nb], tv = cells[tip];
                if (v == tv || (len >= 2 && v == tv + 1)) opts.add(nb);
            }
            if (opts.isEmpty()) break;
            if (len >= 2 && rnd.nextInt(100) >= keep) break;
            int pick = opts.get(rnd.nextInt(opts.size()));
            chain[len++] = pick;
            mask |= 1L << pick;
        }
        return java.util.Arrays.copyOf(chain, len);
    }

    /** Writes a self avoiding path of `len` cells into the board with values 0 or +1 apart (first two equal). */
    static int[] plant(Random rnd, int[] cells, int rows, int len, boolean varied) {
        for (int attempt = 0; attempt < 500; attempt++) {
            int n = rows * 5;
            int[] path = new int[len];
            long used = 0;
            path[0] = rnd.nextInt(n);
            used |= 1L << path[0];
            int count = 1;
            Sim probe = new Sim(rows, new int[][] {{1}, {1}, {1}, {1}, {1}}, true, false);
            while (count < len) {
                List<Integer> options = new ArrayList<>();
                for (int nb : probe.neighbors[path[count - 1]]) if (((used >> nb) & 1L) == 0) options.add(nb);
                if (options.isEmpty()) break;
                path[count] = options.get(rnd.nextInt(options.size()));
                used |= 1L << path[count];
                count++;
            }
            if (count < len) continue;
            int v = 1 + rnd.nextInt(2);
            for (int k = 0; k < len; k++) {
                if (k >= 2 && (varied ? rnd.nextInt(3) == 0 : rnd.nextInt(8) == 0) && v < 8) v++;
                cells[path[k]] = v;
            }
            return path;
        }
        return null;
    }
}

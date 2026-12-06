import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Random;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

/**
 * The challenge generator (GDD 22.3). For each stop, in map order, it hill climbs boards and queues with the
 * climb measures, verifies promising candidates with the full measures, and applies the relaxation ladder when
 * the written thresholds are out of reach in the budget. State is saved under tools/challenges/results/ so a
 * run resumes.
 *
 * Usage: java -cp build/challenges Gen --stops=1,2,3 --minutes=20 --seed=1 --threads=4
 */
public final class Gen {
    /** Stop to {moves, tier, rows, highest exponent}, GDD 22.3. */
    static final int[][] TABLE = {
        null,
        {3, 1, 5, 4}, {3, 1, 5, 4}, {5, 1, 5, 4}, {3, 2, 5, 4}, {5, 1, 5, 4}, {3, 2, 5, 4},
        {10, 1, 6, 4}, {5, 2, 5, 4}, {3, 3, 5, 5}, {10, 1, 6, 4}, {5, 2, 5, 4}, {3, 3, 5, 5},
        {5, 3, 6, 5}, {10, 2, 6, 4}, {3, 4, 5, 5}, {5, 3, 6, 5}, {10, 2, 6, 4}, {3, 4, 5, 5},
        {5, 4, 6, 5}, {10, 3, 6, 5}, {3, 5, 5, 6}, {10, 3, 6, 5}, {5, 4, 6, 5}, {3, 5, 5, 6},
        {10, 4, 6, 5}, {5, 5, 6, 6}, {10, 4, 6, 5}, {5, 5, 6, 6}, {10, 5, 6, 6}, {10, 5, 6, 6},
    };
    static final int[] LADDER_ORDER = {1, 2, 3, 4, 4, 5, 6, 7, 8, 9, 9, 10};
    static Path DIR = Paths.get("tools/challenges/results");
    static boolean fresh = false;

    public static void main(String[] args) throws Exception {
        List<Integer> stops = new ArrayList<>();
        double minutes = 20;
        long seed = 1;
        int threads = 4;
        boolean refresh = false;
        for (String a : args) {
            if (a.equals("--refresh")) refresh = true;
            else if (a.equals("--fresh")) fresh = true;
            else if (a.startsWith("--dir=")) DIR = Paths.get(a.substring(6));
            if (a.startsWith("--stops=")) for (String p : a.substring(8).split(",")) stops.add(Integer.parseInt(p));
            else if (a.startsWith("--minutes=")) minutes = Double.parseDouble(a.substring(10));
            else if (a.startsWith("--seed=")) seed = Long.parseLong(a.substring(7));
            else if (a.startsWith("--threads=")) threads = Math.min(4, Integer.parseInt(a.substring(10)));
        }
        Files.createDirectories(DIR);
        System.out.println("Gen stops " + stops + " minutes " + minutes + " seed " + seed + " threads " + threads);
        ExecutorService pool = Executors.newFixedThreadPool(threads);
        final double mins = minutes;
        final long sd = seed;
        final boolean doRefresh = refresh;
        for (int stop : stops) pool.submit(() -> {
            try {
                Gen gen = new Gen(stop, mins, sd);
                if (doRefresh) gen.refresh(); else gen.run();
            } catch (Throwable t) { t.printStackTrace(); }
        });
        pool.shutdown();
        pool.awaitTermination(24, TimeUnit.HOURS);
    }

    final int stop, moves, tier, rows, top;
    final double minutes;
    final long seed;
    final Random rnd;
    final int[] used = new int[11];
    final Search search = new Search(new Sim(5, new int[][] {{1}, {1}, {1}, {1}, {1}}, true, false), 21);
    long tried;
    double elapsedBefore;   // seconds spent in earlier runs of this stop
    long startedMs;

    Gen(int stop, double minutes, long seed) {
        this.stop = stop;
        this.minutes = minutes;
        this.seed = seed;
        int[] row = TABLE[stop];
        moves = row[0]; tier = row[1]; rows = row[2]; top = row[3];
        rnd = new Random(seed * 1000L + stop);
    }

    void say(String s) { System.out.println("[stop " + stop + "] " + s); System.out.flush(); }

    Path file(String ext) { return DIR.resolve(String.format("stop_%02d.%s", stop, ext)); }

    // ---- candidates ----

    Spec fresh() {
        int[] cells = new int[rows * 5];
        List<Integer> vals = new ArrayList<>();
        for (int v = 1; v <= top; v++) vals.add(v);
        java.util.Collections.shuffle(vals, rnd);
        for (int i = 0; i < cells.length; i++) cells[i] = vals.get(((i % 5) & 1) | (((i / 5) & 1) << 1) % vals.size());
        int flips = 4 + rnd.nextInt(10);
        for (int k = 0; k < flips; k++) cells[rnd.nextInt(cells.length)] = 1 + rnd.nextInt(top);
        int[][] q = new int[5][];
        for (int c = 0; c < 5; c++) {
            q[c] = new int[6 + rnd.nextInt(15)];
            for (int k = 0; k < q[c].length; k++) q[c][k] = 1 + rnd.nextInt(top);
        }
        return cover(new Spec(rows, cells, q));
    }

    boolean covers(Spec s) {
        for (int v = 1; v <= top; v++) {
            boolean found = false;
            for (int x : s.cells) if (x == v) { found = true; break; }
            for (int[] q : s.queues) for (int x : q) if (x == v) found = true;
            if (!found) return false;
        }
        return true;
    }

    Spec cover(Spec s) {
        for (int v = 1; v <= top; v++) {
            boolean found = false;
            for (int x : s.cells) if (x == v) found = true;
            for (int[] q : s.queues) for (int x : q) if (x == v) found = true;
            if (!found) s.queues[rnd.nextInt(5)][rnd.nextInt(6)] = v;
        }
        return s;
    }

    Spec mutate(Spec base) {
        Spec s = base.copy();
        int kind = rnd.nextInt(11);
        int n = s.cells.length;
        switch (kind) {
            case 0: case 1: s.cells[rnd.nextInt(n)] = 1 + rnd.nextInt(top); break;
            case 2: { int a = rnd.nextInt(n), b = rnd.nextInt(n); int t = s.cells[a]; s.cells[a] = s.cells[b]; s.cells[b] = t; break; }
            case 3: {
                int a = rnd.nextInt(n);
                int x = a % 5 + rnd.nextInt(3) - 1, y = a / 5 + rnd.nextInt(3) - 1;
                if (x >= 0 && x < 5 && y >= 0 && y < rows) s.cells[a] = Math.max(1, Math.min(top, s.cells[y * 5 + x] + rnd.nextInt(2)));
                break;
            }
            case 4: case 5: { int c = rnd.nextInt(5); s.queues[c][rnd.nextInt(s.queues[c].length)] = 1 + rnd.nextInt(top); break; }
            case 6: {
                int c1 = rnd.nextInt(5), c2 = rnd.nextInt(5);
                int i1 = rnd.nextInt(s.queues[c1].length), i2 = rnd.nextInt(s.queues[c2].length);
                int t = s.queues[c1][i1]; s.queues[c1][i1] = s.queues[c2][i2]; s.queues[c2][i2] = t;
                break;
            }
            case 7: {
                int c = rnd.nextInt(5);
                int[] q = s.queues[c];
                if (q.length < 30 && rnd.nextInt(3) > 0) {
                    int[] nq = new int[q.length + 1];
                    int at = rnd.nextInt(q.length + 1);
                    for (int i = 0, j = 0; i < nq.length; i++) nq[i] = i == at ? 1 + rnd.nextInt(top) : q[j++];
                    s.queues[c] = nq;
                } else if (q.length > 6) {
                    int at = rnd.nextInt(q.length);
                    int[] nq = new int[q.length - 1];
                    for (int i = 0, j = 0; i < q.length; i++) if (i != at) nq[j++] = q[i];
                    s.queues[c] = nq;
                }
                break;
            }
            case 9: case 10: { // a queue slot among the first drops takes the rarest value of that queue
                int c = rnd.nextInt(5);
                int[] q = s.queues[c];
                int[] freq = new int[top + 1];
                for (int x : q) freq[x]++;
                int rare = 1;
                for (int v = 1; v <= top; v++) if (freq[v] < freq[rare] || (freq[v] == freq[rare] && rnd.nextBoolean())) rare = v;
                q[rnd.nextInt(Math.min(q.length, 6))] = rare;
                break;
            }
            default: { // a small shift of a queue
                int c = rnd.nextInt(5);
                int[] q = s.queues[c];
                int[] nq = new int[q.length];
                for (int i = 0; i < q.length; i++) nq[i] = q[(i + 1) % q.length];
                s.queues[c] = nq;
            }
        }
        return s;
    }

    // ---- the run ----

    Thr thr() { return new Thr(tier, moves, used); }

    static String sig(Thr t) {
        return t.shareU + "," + t.gU + "," + t.rU + "," + t.deadU + "," + t.dropsU + "," + t.shufU + "," + t.longU + "," + t.strongU + "," + t.bonusOffU + "," + t.budgetedU;
    }

    void run() throws IOException {
        Spec cur = null;
        double curV = 1.0e9;
        List<String> saved = new ArrayList<>();
        if (!fresh && Files.exists(file("state"))) {
            saved = Files.readAllLines(file("state"), StandardCharsets.UTF_8);
            for (String l : saved) {
                if (l.startsWith("done solved")) { say("already done: " + l); return; }
                if (l.startsWith("ladder ")) { String[] p = l.substring(7).split(" "); for (int i = 1; i <= 10; i++) used[i] = Integer.parseInt(p[i - 1]); }
                if (l.startsWith("elapsed ")) elapsedBefore = Double.parseDouble(l.substring(8));
                if (l.startsWith("tried ")) tried = Long.parseLong(l.substring(6));
            }
            boolean unsolvedBefore = saved.contains("done unsolved");
            if (unsolvedBefore) {
                // a stop that ended unsolved starts again from its best board with a fresh ladder and a fresh budget
                java.util.Arrays.fill(used, 0);
                elapsedBefore = 0;
                say("restarting an unsolved stop from its best board");
            }
            cur = Spec.fromLines(saved);
            if (cur.cells == null || cur.queues.length != 5) cur = null;
        }
        if (cur == null) cur = fresh();
        say("start: moves " + moves + " tier " + tier + " rows " + rows + " seed " + seed + " (" + minutes + " minutes)");
        startedMs = System.currentTimeMillis();
        double budget = minutes * 60.0 - elapsedBefore;
        double asWritten = budget * 0.5;
        int ladderIndex = 0;
        double stepEnd = asWritten;
        Thr thr = thr();
        Measures m = new Measures(thr, true, search);
        curV = m.evaluate(cur, 1.0e9, 1).violation;
        HashSet<Long> verified = new HashSet<>();
        Spec bestSpec = cur;
        double bestV = curV;
        long lastImprove = tried;
        long lastSave = System.currentTimeMillis();
        boolean solved = false;
        Spec solvedSpec = null;
        while (elapsed() < budget) {
            if (elapsed() > stepEnd) {
                // apply the next useful ladder step
                Thr before = thr();
                while (ladderIndex < LADDER_ORDER.length) {
                    int step = LADDER_ORDER[ladderIndex++];
                    if (!applicable(step)) continue;
                    used[step]++;
                    if (!sig(thr()).equals(sig(before))) { say("ladder step " + step + " applied"); break; }
                    used[step]--;
                }
                int left = Math.max(1, LADDER_ORDER.length - ladderIndex + 1);
                stepEnd = elapsed() + Math.max(20.0, (budget - elapsed()) / left);
                if (sig(thr()).equals(sig(before)) && ladderIndex >= LADDER_ORDER.length) stepEnd = budget;
                thr = thr();
                m = new Measures(thr, true, search);
                curV = m.evaluate(cur, 1.0e9, 1).violation;
                bestV = curV; bestSpec = cur;
                verified.clear();
            }
            Spec cand = mutate(cur);
            if (!covers(cand)) continue;
            tried++;
            Measures.Result r = m.evaluate(cand, curV, tried);
            if (r.violation <= curV) {
                boolean better = r.violation < curV;
                cur = cand; curV = r.violation;
                if (better) lastImprove = tried;
                if (curV < bestV) { bestV = curV; bestSpec = cur; say(String.format("tried %d climb violation %.3f (%d first moves, opt %d, target %d)", tried, curV, r.firstMoves, r.opt, r.target)); }
                if (!r.hardFail && r.violation <= 1.0e-9) {
                    long key = java.util.Arrays.hashCode(cand.cells) * 31L + java.util.Arrays.deepHashCode(cand.queues);
                    if (verified.add(key)) {
                        Measures.Result f = new Measures(thr, false, search).evaluate(cand, 1.0e9, 1);
                        say(String.format("verify: violation %.3f hard %s ok %s %s", f.violation, f.hardFail, f.ok, f.why));
                        if (f.ok && !f.hardFail && f.violation <= 1.0e-9) { solved = true; solvedSpec = cand; break; }
                    }
                }
            }
            if (tried - lastImprove > 600) { cur = fresh(); curV = m.evaluate(cur, 1.0e9, 1).violation; lastImprove = tried; }
            if (System.currentTimeMillis() - lastSave > 30000) { save(bestSpec, false); lastSave = System.currentTimeMillis(); }
        }
        if (!solved) {
            // out of budget: take the best candidate whose final measures have no never relaxed failure
            Measures fm = new Measures(thr(), false, search);
            Measures.Result f = fm.evaluate(bestSpec, 1.0e9, 1);
            say("out of time. best final violation " + f.violation + " hard " + f.hardFail + " " + f.why);
            solvedSpec = bestSpec;
        }
        save(solvedSpec, true);
        say((solved ? "SOLVED" : "UNSOLVED") + " after " + tried + " boards, ladder " + java.util.Arrays.toString(used));
    }

    /**
     * Drops ladder steps the finished board does not need: a step stays only when the board fails
     * the criteria without it, so the report never records a step that no criterion used.
     */
    void minimize(Spec spec) {
        int[] cheap = {10, 8, 7, 6, 5, 4, 3, 2};
        boolean again = true;
        while (again) {
            again = false;
            Measures.Result base = new Measures(thr(), false, search).evaluate(spec, 1.0e9, 1);
            for (int s : cheap) {
                while (used[s] > 0) {
                    used[s]--;
                    if (Measures.passes(base, thr())) continue;
                    used[s]++;
                    break;
                }
            }
            // step 9 changes the target: measure again after taking one off. Step 1 stays: its exact search did not finish in the budget.
            for (int s : new int[] {9}) {
                if (used[s] == 0) continue;
                used[s]--;
                Measures.Result f = new Measures(thr(), false, search).evaluate(spec, 1.0e9, 1);
                if (f.ok && !f.hardFail && f.violation <= 1.0e-9) again = true;
                else used[s]++;
            }
        }
    }

    /** Re-measures the saved best candidate of this stop with the full measures and rewrites its report files. */
    void refresh() throws IOException {
        List<String> saved = Files.readAllLines(file("state"), StandardCharsets.UTF_8);
        for (String l : saved) {
            if (l.startsWith("ladder ")) { String[] p = l.substring(7).split(" "); for (int i = 1; i <= 10; i++) used[i] = Integer.parseInt(p[i - 1]); }
            if (l.startsWith("elapsed ")) elapsedBefore = Double.parseDouble(l.substring(8));
            if (l.startsWith("tried ")) tried = Long.parseLong(l.substring(6));
        }
        Spec spec = Spec.fromLines(saved);
        Measures.Result f = new Measures(thr(), false, search).evaluate(spec, 1.0e9, 1);
        if (f.ok && !f.hardFail && f.violation <= 1.0e-9) {
            minimize(spec);
            f = new Measures(thr(), false, search).evaluate(spec, 1.0e9, 1);
            // keep the state file in step with the ladder that is reported
            StringBuilder sb = new StringBuilder("ladder");
            for (int i = 1; i <= 10; i++) sb.append(' ').append(used[i]);
            List<String> kept = new ArrayList<>();
            kept.add(sb.toString());
            for (String l : saved) if (!l.startsWith("ladder ")) kept.add(l);
            Files.write(file("state"), (String.join("\n", kept) + "\n").getBytes(StandardCharsets.UTF_8));
        }
        Report.writeStop(stop, thr(), spec, f, used, elapsedBefore, tried, seed);
        say("refreshed: violation " + f.violation + " hard " + f.hardFail + " ok " + f.ok + " " + f.why);
    }

    boolean applicable(int step) {
        switch (step) {
            case 1: return moves == 5;
            case 2: return moves == 5;
            case 6: return tier >= 4;
            case 10: return tier == 2 || tier == 3;
            default: return true;
        }
    }

    double elapsed() { return elapsedBefore + (System.currentTimeMillis() - startedMs) / 1000.0; }

    void save(Spec spec, boolean finalSave) throws IOException {
        StringBuilder sb = new StringBuilder();
        sb.append("ladder");
        for (int i = 1; i <= 10; i++) sb.append(' ').append(used[i]);
        sb.append('\n').append("elapsed ").append(elapsed()).append('\n').append("tried ").append(tried).append('\n');
        sb.append("seed ").append(seed).append('\n');
        if (finalSave) {
            Measures.Result f0 = new Measures(thr(), false, search).evaluate(spec, 1.0e9, 1);
            if (f0.ok && !f0.hardFail && f0.violation <= 1.0e-9) minimize(spec);
            Measures.Result f = new Measures(thr(), false, search).evaluate(spec, 1.0e9, 1);
            sb.append("done ").append(f.ok && !f.hardFail && f.violation <= 1.0e-9 ? "solved" : "unsolved").append('\n');
            Report.writeStop(stop, thr(), spec, f, used, elapsed(), tried, seed);
        }
        sb.append(spec.text());
        Files.write(file("state"), sb.toString().getBytes(StandardCharsets.UTF_8));
    }
}

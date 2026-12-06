import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

/**
 * Writes the per stop report entries (GDD 22.3, AT-204) and, once every stop is done, merges them into
 * tools/challenges/report.json, tools/challenges/report.md and src/core/challenge_data.gd (generated).
 *
 * Usage: java -cp build/challenges Report      (merge what is in tools/challenges/results/)
 */
public final class Report {
    static final String NOTE = "R's playouts use SplitMix64 seeded with the playout number (Java cannot reproduce Godot's generator); "
        + "order shuffles use java.util.Random with seeds 1 to 10 (Fisher-Yates from the end, column by column); "
        + "a chain's cell list for the G1, G2 and L2 tie order is its cells sorted in reading order, then its last cell; "
        + "L2 ties: best 2 move total, then the first chain's points, tiles, reading order.";

    static String esc(String s) { return s.replace("\\", "\\\\").replace("\"", "\\\""); }

    static String pct(long a, long b) { return b == 0 ? "0" : String.format("%.1f", a * 100.0 / b); }

    static String[] entry(String name, String value, String written, String usedT, boolean metUsed, boolean metWritten, int step) {
        String status;
        if (!metUsed) status = "NOT MET";
        else if (metWritten) status = "met as written";
        else status = "met by ladder step " + step + " (written " + written + ", used " + usedT + ")";
        return new String[] {name, value, written, usedT, status};
    }

    static List<String[]> entries(Thr t, Measures.Result r, Spec spec, long[] lineTotals) {
        List<String[]> e = new ArrayList<>();
        int target = r.target;
        e.add(entry("target_share_of_opt", r.shareUsed + "%", t.shareW + "%", t.shareU + "%", true, t.shareU == t.shareW, 9));
        e.add(entry("opt_or_bf", r.opt + " (" + r.claim + ")", t.moves == 10 ? "best found (10 moves)" : "exact, proved",
            t.moves == 10 ? "best found (10 moves)" : (t.exact() ? "exact, proved" : "budgeted, best found"), true, !t.budgetedU, 1));
        e.add(entry("g1_share_of_target", pct(r.g1, target) + "%", "at most " + t.gW + "%", "at most " + t.gU + "%",
            r.g1 * 100L <= (long) t.gU * target && r.g1 < target, r.g1 * 100L <= (long) t.gW * target && r.g1 < target, 8));
        e.add(entry("g2_share_of_target", pct(r.g2, target) + "%", "at most " + t.gW + "%", "at most " + t.gU + "%",
            r.g2 * 100L <= (long) t.gU * target && r.g2 < target, r.g2 * 100L <= (long) t.gW * target && r.g2 < target, 8));
        if (t.l2) e.add(entry("l2_below_target", String.valueOf(r.l2), "below " + target, "below " + target, r.l2 < target, r.l2 < target, 0));
        else e.add(entry("l2_below_target", r.l2 < 0 ? "not measured" : String.valueOf(r.l2), "no need", "no need", true, true, 0));
        long permille = r.rWins * 1000L;
        e.add(entry("r_reaches_target", (r.rWins * 1000.0 / r.rSamples / 10.0) + "% of " + r.rSamples, "at most " + (t.rW / 10.0) + "%", "at most " + (t.rU / 10.0) + "%",
            permille <= (long) t.rU * r.rSamples, permille <= (long) t.rW * r.rSamples, 7));
        e.add(entry("r_same_win_count_twice", r.rRepeats ? "yes" : "no", "yes", "yes", r.rRepeats, r.rRepeats, 0));
        e.add(entry("dead_first_moves", pct(r.deadCount, r.deadChecked) + "% of " + r.deadChecked + (t.exact() ? "" : " (budgeted)"), "at least " + t.deadW + "%", "at least " + t.deadU + "%",
            r.deadCount * 100L >= (long) t.deadU * r.deadChecked, r.deadCount * 100L >= (long) t.deadW * r.deadChecked, 4));
        e.add(entry("chains_using_dropped_tile", String.valueOf(r.drops), "at least " + t.dropsW, "at least " + t.dropsU, r.drops >= t.dropsU, r.drops >= t.dropsW, 5));
        e.add(entry("order_shuffles_below_target", r.shufBelow + " of 10" + (t.exact() ? "" : " (budgeted)"), "at least " + t.shufW, "at least " + t.shufU, r.shufBelow >= t.shufU, r.shufBelow >= t.shufW, 3));
        e.add(entry("drop_blind_below_target", r.blindReaches ? "reaches" : "below", "yes", "yes", !r.blindReaches, !r.blindReaches, 0));
        boolean offNeedW = t.bonusOffW, offNeedU = t.bonusOffU;
        e.add(entry("bonus_off_below_target", r.bonusOffReaches ? "reaches" : "below", offNeedW ? "yes" : "no need", offNeedU ? "yes" : "no need",
            !offNeedU || !r.bonusOffReaches, !offNeedW || !r.bonusOffReaches, 10));
        e.add(entry("variety_chain_4_tiles_3_values", r.variety ? "yes" : "no", t.variety ? "yes" : "no need", t.variety ? "yes" : "no need", !t.variety || r.variety, !t.variety || r.variety, 0));
        e.add(entry("long_chain_in_line", String.valueOf(r.longest), t.longW > 0 ? "at least " + t.longW : "none", t.longU > 0 ? "at least " + t.longU : "none",
            t.longU == 0 || r.longest >= t.longU, t.longW == 0 || r.longest >= t.longW, 6));
        boolean fewerReaches = r.fewerBest >= 0;
        String strongNote = t.moves == 10 ? "recorded only (10 moves, budgeted)" : "";
        e.add(entry("strong_form_fewer_moves_below_target", (fewerReaches ? "reaches" : "below") + (strongNote.isEmpty() ? "" : " " + strongNote),
            t.strongW ? "yes" : "no need", t.strongU ? "yes" : "no need", !t.strongU || !fewerReaches, !t.strongW || !fewerReaches, 2));
        long beforeLast = lineTotals[0] - lineTotals[1];
        e.add(entry("weak_form_line_without_last_chain_below_target", beforeLast + " of " + target, "yes", "yes", beforeLast < target, beforeLast < target, 0));
        e.add(entry("beatable_line_replays", lineTotals[0] + " of " + target + " in " + r.line.size() + " moves", "yes", "yes", lineTotals[0] >= target && r.line.size() <= t.moves, true, 0));
        e.add(entry("structure_and_stop_table", "valid", "yes", "yes", true, true, 0));
        return e;
    }

    static void writeStop(int stop, Thr t, Spec spec, Measures.Result r, int[] used, double seconds, long tried, long seed) throws IOException {
        Path dir = Gen.DIR;
        long total = 0, last = 0;
        for (long[] m : r.line) { total += m[3]; last = m[3]; }
        List<String[]> es = r.ok ? entries(t, r, spec, new long[] {total, last}) : new ArrayList<>();
        StringBuilder j = new StringBuilder();
        int[] row = Gen.TABLE[stop];
        j.append("{\"stop\":").append(stop).append(",\"tier\":").append(t.tier).append(",\"moves\":").append(t.moves)
         .append(",\"rows\":").append(spec.rows).append(",\"highest_tile\":").append(1 << row[3])
         .append(",\"target\":").append(r.target).append(",\"opt_or_bf\":").append(r.opt)
         .append(",\"g1\":").append(r.g1).append(",\"g2\":").append(r.g2).append(",\"l2\":").append(r.l2).append(",\"r_wins\":").append(r.rWins).append(",\"r_samples\":").append(r.rSamples)
         .append(",\"claim\":\"").append(t.exact() ? "exact, proved" : "best found, budgeted, not proved").append("\"")
         .append(",\"exact_search_finished\":").append(t.exact() && r.ok)
         .append(",\"search_seconds\":").append(String.format("%.1f", seconds)).append(",\"boards_tried\":").append(tried)
         .append(",\"seed\":").append(seed).append(",\"solved\":").append(r.ok && !r.hardFail && r.violation <= 1.0e-9)
         .append(",\"ladder\":{");
        boolean firstL = true;
        for (int i = 1; i <= 10; i++) if (used[i] > 0) { if (!firstL) j.append(','); firstL = false; j.append("\"step_").append(i).append("\":").append(used[i]); }
        j.append("},\"criteria\":[");
        for (int i = 0; i < es.size(); i++) {
            String[] x = es.get(i);
            if (i > 0) j.append(',');
            j.append("{\"name\":\"").append(esc(x[0])).append("\",\"value\":\"").append(esc(x[1])).append("\",\"written\":\"").append(esc(x[2]))
             .append("\",\"used\":\"").append(esc(x[3])).append("\",\"status\":\"").append(esc(x[4])).append("\"}");
        }
        j.append("]}");
        Files.write(dir.resolve(String.format("stop_%02d.json", stop)), j.toString().getBytes(StandardCharsets.UTF_8));
        StringBuilder md = new StringBuilder();
        md.append(String.format("### Stop %d (tier %d, %d moves, %d rows)\n\n", stop, t.tier, t.moves, spec.rows));
        md.append(String.format("Target %d, %s %d, claim: %s. Search time %.0f s, %d boards tried, seed %d. Ladder steps used: %s.\n\n",
            r.target, t.exact() ? "OPT" : "BF", r.opt, t.exact() ? "exact, proved" : "best found (budgeted, not proved)", seconds, tried, seed, ladderText(used)));
        md.append("| Criterion | Value | Written | Used | Status |\n|---|---|---|---|---|\n");
        for (String[] x : es) md.append("| ").append(x[0]).append(" | ").append(x[1]).append(" | ").append(x[2]).append(" | ").append(x[3]).append(" | ").append(x[4]).append(" |\n");
        md.append('\n');
        Files.write(dir.resolve(String.format("stop_%02d.md", stop)), md.toString().getBytes(StandardCharsets.UTF_8));
        StringBuilder g = new StringBuilder();
        g.append("\t{\"stop\": ").append(stop).append(", \"tier\": ").append(t.tier).append(", \"moves\": ").append(t.moves)
         .append(", \"rows\": ").append(spec.rows).append(", \"target\": ").append(r.target).append(",\n\t\t\"cells\": ").append(gdArr(spec.cells)).append(",\n\t\t\"queues\": [");
        for (int c = 0; c < spec.queues.length; c++) { if (c > 0) g.append(", "); g.append(gdArr(spec.queues[c])); }
        g.append("],\n\t\t\"line\": [");
        for (int i = 0; i < r.order.size(); i++) { if (i > 0) g.append(", "); g.append(gdArr(r.order.get(i))); }
        g.append("]},\n");
        Files.write(dir.resolve(String.format("stop_%02d.gdpart", stop)), g.toString().getBytes(StandardCharsets.UTF_8));
    }

    static String ladderText(int[] used) {
        StringBuilder s = new StringBuilder();
        for (int i = 1; i <= 10; i++) if (used[i] > 0) s.append(s.length() > 0 ? ", " : "").append("step ").append(i).append(" x").append(used[i]);
        return s.length() == 0 ? "none" : s.toString();
    }

    static String gdArr(int[] a) {
        StringBuilder s = new StringBuilder("[");
        for (int i = 0; i < a.length; i++) { if (i > 0) s.append(", "); s.append(a[i]); }
        return s.append(']').toString();
    }

    public static void main(String[] args) throws IOException {
        Path dir = Gen.DIR;
        StringBuilder json = new StringBuilder("{\"generated_by\":\"tools/challenges/java/Report.java, never hand edited\",\"notes\":\"" + esc(NOTE) + "\",\"stops\":[");
        StringBuilder md = new StringBuilder("# Challenge report (generated, never hand edited)\n\n" + NOTE + "\n\n");
        StringBuilder gd = new StringBuilder();
        gd.append("extends RefCounted\n");
        gd.append("## GENERATED by tools/challenges/java (Report.java), never hand edited. The 30 shipped challenges (GDD 22.3):\n");
        gd.append("## cells and queues are exponents (the tile is 2^k), row by row, and every chain of the recorded line is a\n");
        gd.append("## list of cell indexes in drag order. ChallengeCatalog reads it.\n\n");
        gd.append("const STOPS: Array = [\n");
        int count = 0;
        for (int stop = 1; stop <= 30; stop++) {
            Path p = dir.resolve(String.format("stop_%02d.json", stop));
            if (!Files.exists(p)) continue;
            if (count > 0) json.append(',');
            json.append(new String(Files.readAllBytes(p), StandardCharsets.UTF_8));
            md.append(new String(Files.readAllBytes(dir.resolve(String.format("stop_%02d.md", stop))), StandardCharsets.UTF_8));
            gd.append(new String(Files.readAllBytes(dir.resolve(String.format("stop_%02d.gdpart", stop))), StandardCharsets.UTF_8));
            count++;
        }
        json.append("]}\n");
        gd.append("]\n");
        Files.write(Paths.get("tools/challenges/report.json"), json.toString().getBytes(StandardCharsets.UTF_8));
        Files.write(Paths.get("tools/challenges/report.md"), md.toString().getBytes(StandardCharsets.UTF_8));
        Files.write(Paths.get("src/core/challenge_data.gd"), gd.toString().getBytes(StandardCharsets.UTF_8));
        System.out.println("Report merged " + count + " stops");
    }
}

import java.util.Arrays;

/** AT-205 in Java: the solver on CHX of GDD 22.1. Exits with 1 on any failure. */
public final class Check {
    static int failures;

    static void expect(boolean ok, String what) {
        System.out.println((ok ? "ok   " : "FAIL ") + what);
        if (!ok) failures++;
    }

    public static void main(String[] args) {
        int[] cells = {
            1, 2, 1, 2, 1,
            3, 4, 3, 4, 3,
            1, 2, 1, 2, 1,
            3, 3, 3, 4, 3,
        };
        int[][] queues = {{2, 1, 3, 2, 1, 3}, {2, 3, 1, 2, 3, 1}, {3, 1, 2, 3, 1, 2}, {1, 2, 3, 1, 2, 3}, {2, 1, 2, 1, 2, 1}};
        Sim sim = new Sim(4, queues, true, false);
        Search search = new Search(sim, 16);
        Sim.Moves mv = sim.enumerate(cells);
        int[] pts = Arrays.copyOf(mv.pts, mv.size);
        Arrays.sort(pts);
        expect(Arrays.equals(pts, new int[] {16, 16, 16, 16, 24, 24, 32, 44}), "8 distinct first moves with points " + Arrays.toString(pts));
        int[] start = sim.startPos();
        search.reset(1.0e9);
        expect(search.best(cells, start, 1, 0) == 44, "OPT with 1 move is 44");
        search.reset(1.0e9);
        expect(search.reach(cells, start, 1, 45) < 0, "a 1 move challenge with target 45 cannot be won");
        expect(search.greedy(cells, start, 1, false) == 44, "G1 picks the 44 point chain");
        expect(search.greedy(cells, start, 1, true) == 44, "G2 picks the 44 point chain");
        search.reset(1.0e9);
        int opt2 = search.best(cells, start, 2, 0);
        expect(opt2 >= 85, "OPT with 2 moves is at least 85 (" + opt2 + ")");
        // the recorded line of CHX: 8 8 8 16, then the chain of 4s, 8 and 16
        long m1 = (1L << 15) | (1L << 16) | (1L << 17) | (1L << 18);
        int[][] after1 = sim.apply(cells, start, m1, 18, 5);
        long sum2 = 3 * 4 + 8 + 16;
        long m2 = (1L << 0) | (1L << 1) | (1L << 6) | (1L << 10) | (1L << 11);
        int p1 = (int) sim.points(40, 4, 2);
        int p2 = (int) sim.points(sum2, 5, 3);
        expect(p1 == 44 && p2 == 41, "the points of the two chains of CHX are 44 and 41");
        expect(Arrays.equals(after1[1], new int[] {1, 1, 1, 0, 0, 0}), "queue positions after move 1");
        if (failures > 0) System.exit(1);
        System.out.println("Check passed");
    }
}

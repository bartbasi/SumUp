/** A challenge candidate: the start board and the queues (exponents). */
final class Spec {
    final int rows;
    final int[] cells;
    final int[][] queues;

    Spec(int rows, int[] cells, int[][] queues) {
        this.rows = rows;
        this.cells = cells;
        this.queues = queues;
    }

    Spec copy() {
        int[][] q = new int[queues.length][];
        for (int i = 0; i < q.length; i++) q[i] = queues[i].clone();
        return new Spec(rows, cells.clone(), q);
    }

    /** Text form: rows, then the cells, then each queue, one line each. */
    String text() {
        StringBuilder sb = new StringBuilder();
        sb.append("rows ").append(rows).append('\n');
        sb.append("cells ").append(join(cells)).append('\n');
        for (int[] q : queues) sb.append("queue ").append(join(q)).append('\n');
        return sb.toString();
    }

    static String join(int[] a) {
        StringBuilder s = new StringBuilder();
        for (int i = 0; i < a.length; i++) { if (i > 0) s.append(' '); s.append(a[i]); }
        return s.toString();
    }

    static int[] parse(String text) {
        String t = text.trim();
        if (t.isEmpty()) return new int[0];
        String[] parts = t.split(" ");
        int[] out = new int[parts.length];
        for (int i = 0; i < parts.length; i++) out[i] = Integer.parseInt(parts[i]);
        return out;
    }

    static Spec fromLines(java.util.List<String> lines) {
        int rows = 0;
        int[] cells = null;
        java.util.List<int[]> q = new java.util.ArrayList<>();
        for (String line : lines) {
            if (line.startsWith("rows ")) rows = Integer.parseInt(line.substring(5).trim());
            else if (line.startsWith("cells ")) cells = parse(line.substring(6));
            else if (line.startsWith("queue ")) q.add(parse(line.substring(6)));
        }
        return new Spec(rows, cells, q.toArray(new int[0][]));
    }
}

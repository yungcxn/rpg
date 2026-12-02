// the lean models' test vectors (proofs/, playbooks/verify.txt tier 2) replayed against the
// zig code at runtime: a proof covers the model, these tie the model to the code.
const std = @import("std");
const sim = @import("sim");

const wrap_cases = @embedFile("vectors/wrap.txt");

test "dialogue.layout matches the proven lean model on every vector" {
    const dialogue = sim.dialogue;
    var buf: [4096]u8 = undefined;
    var lines = std.mem.splitScalar(u8, wrap_cases, '\n');
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const sep = std.mem.indexOf(u8, line, " => ").?;
        const got = try dialogue.layout(line[0..sep], &buf);
        // pages joined by '|', rows by '/', as Vectors.lean writes them
        for (got) |*c| c.* = switch (c.*) {
            '\n' => '/',
            dialogue.page_break => '|',
            else => c.*,
        };
        try std.testing.expectEqualStrings(line[sep + 4 ..], got);
        n += 1;
    }
    try std.testing.expect(n >= 300);
}

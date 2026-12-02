// the lean models' test vectors (proofs/, playbooks/verify.txt tier 2) replayed against the
// zig code: a proof covers the model, these tie the model to the code.
const std = @import("std");
const sim = @import("sim");

const wrap_cases = @embedFile("vectors/wrap.txt");

// pages joined by '|', rows by '/', as Vectors.lean writes them
fn render(comptime pages: []const []const u8) []const u8 {
    var out: []const u8 = "";
    for (pages, 0..) |page, i| {
        if (i > 0) out = out ++ "|";
        for (page) |c| out = out ++ [_]u8{if (c == '\n') '/' else c};
    }
    return out;
}

test "dialogue.wrap matches the proven lean model on every vector" {
    comptime {
        @setEvalBranchQuota(50_000_000);
        var lines = std.mem.splitScalar(u8, wrap_cases, '\n');
        var n = 0;
        while (lines.next()) |line| {
            if (line.len == 0) continue;
            const sep = std.mem.indexOf(u8, line, " => ").?;
            const got = render(sim.dialogue.wrap(line[0..sep]));
            const want = line[sep + 4 ..];
            if (!std.mem.eql(u8, got, want))
                @compileError("wrap differs from the model on: " ++ line ++ "\ngot: " ++ got);
            n += 1;
        }
        if (n < 300) @compileError("too few wrap vectors");
    }
}

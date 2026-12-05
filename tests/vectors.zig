// the lean models' test vectors (proofs/, playbooks/verify.txt tier 2) replayed against the
// zig code at runtime: a proof covers the model, these tie the model to the code.
const std = @import("std");
const sim = @import("sim");

const wrap_files = [_][]const u8{
    @embedFile("vectors/wrap.txt"),
    @embedFile("vectors/wrap_about.txt"),
    @embedFile("vectors/wrap_name.txt"),
};

test "text.Pen and dialogue.Rows match the proven lean model on every vector" {
    var total: usize = 0;
    for (wrap_files) |cases| total += try replay(cases);
    try std.testing.expect(total >= 600);
}

fn replay(cases: []const u8) !usize {
    const text = sim.text;
    const dialogue = sim.dialogue;
    var lines = std.mem.splitScalar(u8, cases, '\n');
    const header = lines.next().?;
    var limit: u16 = 0;
    var max_rows: u8 = 0;
    var fields = std.mem.tokenizeScalar(u8, header[2..], ' ');
    while (fields.next()) |field| {
        const eq = std.mem.find(u8, field, "=").?;
        const value = field[eq + 1 ..];
        if (std.mem.eql(u8, field[0..eq], "cols")) limit = try std.fmt.parseInt(u16, value, 10);
        if (std.mem.eql(u8, field[0..eq], "rows")) max_rows = try std.fmt.parseInt(u8, value, 10);
    }
    var header_buf: [96]u8 = undefined;
    const want = try std.fmt.bufPrint(
        &header_buf,
        "# cols={d} space={d} gap={d} slant={d} kern={d} rows={d}",
        .{ limit, text.space, text.gap, text.slant, text.kern, max_rows },
    );
    try std.testing.expectEqualStrings(want, header);
    var buf: [4096]u8 = undefined;
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const sep = std.mem.find(u8, line, " => ").?;
        var len: usize = 0;
        var rows: dialogue.Rows = .{ .limit = limit, .max_rows = max_rows };
        var words = std.mem.tokenizeScalar(u8, line[0..sep], ' ');
        while (words.next()) |word| {
            var pen: text.Pen = .{};
            var tokens = std.mem.splitScalar(u8, word, ',');
            while (tokens.next()) |token| {
                const style: text.Style = switch (token[token.len - 1]) {
                    'b' => .bold,
                    'c' => .cursive,
                    else => .plain,
                };
                const digits = if (style == .plain) token else token[0 .. token.len - 1];
                _ = pen.put(try std.fmt.parseInt(u8, digits, 10), style);
            }
            const mark: ?u8 = switch (rows.place(pen.right)) {
                .first => null,
                .space => ' ',
                .row => '/',
                .page => '|',
            };
            if (mark) |c| {
                buf[len] = c;
                len += 1;
            }
            @memcpy(buf[len..][0..word.len], word);
            len += word.len;
        }
        try std.testing.expectEqualStrings(line[sep + 4 ..], buf[0..len]);
        n += 1;
    }
    return n;
}

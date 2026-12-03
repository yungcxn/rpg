// the lean models' test vectors (proofs/, playbooks/verify.txt tier 2) replayed against the
// zig code at runtime: a proof covers the model, these tie the model to the code.
const std = @import("std");
const sim = @import("sim");

const wrap_cases = @embedFile("vectors/wrap.txt");

test "text.Pen and dialogue.Rows match the proven lean model on every vector" {
    const text = sim.text;
    const dialogue = sim.dialogue;
    var lines = std.mem.splitScalar(u8, wrap_cases, '\n');
    var header_buf: [96]u8 = undefined;
    const header = try std.fmt.bufPrint(
        &header_buf,
        "# cols={d} space={d} gap={d} slant={d} kern={d} rows={d}",
        .{ dialogue.width, text.space, text.gap, text.slant, text.kern, dialogue.rows },
    );
    try std.testing.expectEqualStrings(header, lines.next().?);
    var buf: [4096]u8 = undefined;
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const sep = std.mem.find(u8, line, " => ").?;
        var len: usize = 0;
        var rows: dialogue.Rows = .{};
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
            // words joined by ' ', rows by '/', pages by '|', as Vectors.lean writes them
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
    try std.testing.expect(n >= 300);
}

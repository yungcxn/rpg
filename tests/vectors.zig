// the lean models' test vectors (proofs/, playbooks/verify.txt tier 2) replayed against the
// zig code at runtime: a proof covers the model, these tie the model to the code.
const std = @import("std");
const sim = @import("sim");

const wrap_files = [_][]const u8{
    @embedFile("vectors/wrap.txt"),
    @embedFile("vectors/wrap_about.txt"),
    @embedFile("vectors/wrap_name.txt"),
};
const tree_cases = @embedFile("vectors/tree.txt");
const pieces_cases = @embedFile("vectors/pieces.txt");
const health_cases = @embedFile("vectors/health.txt");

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

fn table_header(buf: []u8) ![]const u8 {
    const Tree = sim.tree;
    var len = (try std.fmt.bufPrint(buf, "# table", .{})).len;
    for (std.enums.values(Tree.Node)) |node| {
        const i = Tree.info(node);
        const parent: i32 = if (i.parent) |p| @intCast(@backingInt(p)) else -1;
        const alt: i32 = if (i.alt) |a| @intCast(@backingInt(a)) else -1;
        len += (try std.fmt.bufPrint(buf[len..], " {d},{d},{d}", .{ parent, alt, i.cost })).len;
    }
    return buf[0..len];
}

fn buy_code(result: sim.tree.Buy) u8 {
    return switch (result) {
        .bought => 'b',
        .owned => 'o',
        .locked => 'l',
        .too_dear => 'd',
    };
}

test "tree.buy matches the proven lean model: codes, enhancers and owned set per step" {
    const Tree = sim.tree;
    var lines = std.mem.splitScalar(u8, tree_cases, '\n');
    var header_buf: [2048]u8 = undefined;
    try std.testing.expectEqualStrings(try table_header(&header_buf), lines.next().?);
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const arrow = std.mem.find(u8, line, " => ").?;
        const slash = std.mem.find(u8, line, " / ").?;
        var head = std.mem.tokenizeScalar(u8, line[0..arrow], ' ');
        var tree: Tree = .{ .enhancers = try std.fmt.parseInt(u16, head.next().?, 10) };
        const buys = head.next().?;
        var steps = std.mem.tokenizeScalar(u8, line[arrow + 4 .. slash], ',');
        if (buys[0] != '-') {
            var nodes = std.mem.splitScalar(u8, buys, ',');
            while (nodes.next()) |token| {
                const index = try std.fmt.parseInt(u8, token, 10);
                const node: Tree.Node = @fromBackingInt(@intCast(index));
                const result = tree.buy(node);
                const step = steps.next().?;
                try std.testing.expectEqual(step[0], buy_code(result));
                const left = try std.fmt.parseInt(u16, step[1..], 10);
                try std.testing.expectEqual(left, tree.enhancers);
            }
            try std.testing.expect(steps.next() == null);
        }
        var want: Tree.Owned = .empty;
        const owned = line[slash + 3 ..];
        if (owned[0] != '-') {
            var tokens = std.mem.splitScalar(u8, owned, ',');
            while (tokens.next()) |token| {
                want.insert(@fromBackingInt(@intCast(try std.fmt.parseInt(u8, token, 10))));
            }
        }
        try std.testing.expect(want.eql(tree.owned));
        n += 1;
    }
    try std.testing.expect(n >= 200);
}

test "heart and stamina pieces match the proven lean model after every piece" {
    const Tree = sim.tree;
    var lines = std.mem.splitScalar(u8, pieces_cases, '\n');
    var header_buf: [128]u8 = undefined;
    const header = try std.fmt.bufPrint(
        &header_buf,
        "# per={d} heart cap={d} step=2 start=6 stamina cap={d} step={d} start=100",
        .{ Tree.pieces_per, Tree.heart_cap, Tree.vessel_cap, Tree.vessel_step },
    );
    try std.testing.expectEqualStrings(header, lines.next().?);
    var tree: Tree = .{};
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        var fields = std.mem.tokenizeAny(u8, line, " =>");
        try std.testing.expectEqual(n, try std.fmt.parseInt(usize, fields.next().?, 10));
        try std.testing.expectEqual(try std.fmt.parseInt(u8, fields.next().?, 10), tree.max_health);
        const heart_pieces = try std.fmt.parseInt(u8, fields.next().?, 10);
        try std.testing.expectEqual(heart_pieces, tree.heart_pieces);
        const stamina_max = try std.fmt.parseInt(u16, fields.next().?, 10);
        try std.testing.expectEqual(stamina_max, tree.stamina_max);
        try std.testing.expectEqual(
            try std.fmt.parseInt(u8, fields.next().?, 10),
            tree.stamina_pieces,
        );
        tree.add_heart_piece();
        tree.add_stamina_piece();
        n += 1;
    }
    try std.testing.expect(n >= 60);
}

test "health.hit and health.heal match the proven lean model" {
    const health = sim.health;
    var lines = std.mem.splitScalar(u8, health_cases, '\n');
    _ = lines.next().?;
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        var fields = std.mem.tokenizeAny(u8, line, " =>");
        const kind = fields.next().?;
        var args: [3]u8 = undefined;
        const is_hit = std.mem.eql(u8, kind, "hit");
        const count: usize = if (is_hit) 2 else 3;
        for (0..count) |i| args[i] = try std.fmt.parseInt(u8, fields.next().?, 10);
        if (is_hit) {
            const got = health.hit(args[0], args[1]);
            try std.testing.expectEqual(try std.fmt.parseInt(u8, fields.next().?, 10), got.left);
            try std.testing.expectEqual(fields.next().?[0] == '1', got.died);
        } else {
            const want = try std.fmt.parseInt(u8, fields.next().?, 10);
            try std.testing.expectEqual(want, health.heal(args[0], args[1], args[2]));
        }
        n += 1;
    }
    try std.testing.expect(n >= 500);
}

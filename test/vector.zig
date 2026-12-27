//! the lean models' test vectors replayed against the zig code

const std = @import("std");
const sim = @import("sim");

const wrap_files = [_][]const u8{
    @embedFile("vector/wrap.txt"),
    @embedFile("vector/wrap_about.txt"),
    @embedFile("vector/wrap_name.txt"),
};
const skilltree_cases = @embedFile("vector/skilltree.txt");
const pieces_cases = @embedFile("vector/pieces.txt");
const health_cases = @embedFile("vector/health.txt");
const fit_cases = @embedFile("vector/fit.txt");
const flat_cases = @embedFile("vector/flat.txt");
const roll_cases = @embedFile("vector/roll.txt");
const view_cases = @embedFile("vector/view.txt");
const slide_cases = @embedFile("vector/slide.txt");

test "the text layout's Pen and Rows match the proven lean model on every vector" {
    var total: usize = 0;
    for (wrap_files) |cases| total += try replay(cases);
    try std.testing.expect(total >= 600);
}

fn replay(cases: []const u8) !usize {
    const text = sim.ui_text;
    var lines = std.mem.splitScalar(u8, cases, '\n');
    const header = lines.next().?;
    var limit: u16 = 0;
    var max_rows: u8 = 0;
    var fields = std.mem.tokenizeScalar(u8, header[2..], ' ');
    while (fields.next()) |field| {
        const equals_at = std.mem.find(u8, field, "=").?;
        const value = field[equals_at + 1 ..];
        if (std.mem.eql(u8, field[0..equals_at], "cols")) {
            limit = try std.fmt.parseInt(u16, value, 10);
        }
        if (std.mem.eql(u8, field[0..equals_at], "rows")) {
            max_rows = try std.fmt.parseInt(u8, value, 10);
        }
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
        var rows: text.layout.Rows = .{ .limit = limit, .max_rows = max_rows };
        var words = std.mem.tokenizeScalar(u8, line[0..sep], ' ');
        while (words.next()) |word| {
            var pen: text.layout.Pen = .{};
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
            if (mark) |marked| {
                buf[len] = marked;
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
    var len = (try std.fmt.bufPrint(buf, "# table", .{})).len;
    for (std.enums.values(sim.node.Id)) |node| {
        const i = sim.node.info(node);
        const parent: i32 = if (i.parent) |parent_id| @intCast(@backingInt(parent_id)) else -1;
        const alt: i32 = if (i.alt) |alt_id| @intCast(@backingInt(alt_id)) else -1;
        const body: i32 = if (sim.node.body_node(node)) |id| @intCast(@backingInt(id)) else -1;
        const row = .{ parent, alt, body, i.cost };
        len += (try std.fmt.bufPrint(buf[len..], " {d},{d},{d},{d}", row)).len;
    }
    return buf[0..len];
}

fn buy_code(result: sim.Skilltree.Buy) u8 {
    return switch (result) {
        .bought => 'b',
        .owned => 'o',
        .locked => 'l',
        .small_body => 's',
        .too_dear => 'd',
    };
}

test "skilltree.buy matches the proven lean model: codes, enhancers and owned set per step" {
    const Skilltree = sim.Skilltree;
    var lines = std.mem.splitScalar(u8, skilltree_cases, '\n');
    var header_buf: [2048]u8 = undefined;
    try std.testing.expectEqualStrings(try table_header(&header_buf), lines.next().?);
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const arrow = std.mem.find(u8, line, " => ").?;
        const slash = std.mem.find(u8, line, " / ").?;
        var head = std.mem.tokenizeScalar(u8, line[0..arrow], ' ');
        var skilltree: Skilltree = .{ .enhancers = try std.fmt.parseInt(u16, head.next().?, 10) };
        const buys = head.next().?;
        var steps = std.mem.tokenizeScalar(u8, line[arrow + 4 .. slash], ',');
        if (buys[0] != '-') {
            var nodes = std.mem.splitScalar(u8, buys, ',');
            while (nodes.next()) |token| {
                const index = try std.fmt.parseInt(u8, token, 10);
                const node: sim.node.Id = @fromBackingInt(@intCast(index));
                const result = skilltree.buy(node);
                const step = steps.next().?;
                try std.testing.expectEqual(step[0], buy_code(result));
                const left = try std.fmt.parseInt(u16, step[1..], 10);
                try std.testing.expectEqual(left, skilltree.enhancers);
            }
            try std.testing.expect(steps.next() == null);
        }
        var want: Skilltree.Owned = .empty;
        const owned = line[slash + 3 ..];
        if (owned[0] != '-') {
            var tokens = std.mem.splitScalar(u8, owned, ',');
            while (tokens.next()) |token| {
                want.insert(@fromBackingInt(@intCast(try std.fmt.parseInt(u8, token, 10))));
            }
        }
        try std.testing.expect(want.eql(skilltree.owned));
        n += 1;
    }
    try std.testing.expect(n >= 200);
}

test "heart and vessel pieces match the proven lean model after every piece" {
    const Skilltree = sim.Skilltree;
    var lines = std.mem.splitScalar(u8, pieces_cases, '\n');
    var header_buf: [128]u8 = undefined;
    const header = try std.fmt.bufPrint(
        &header_buf,
        "# per={d} heart cap={d} step={d} start={d} vessel cap={d} step={d} start={d}",
        .{
            Skilltree.pieces_per,       Skilltree.heart_cap,
            sim.hp.heart,               sim.Skilltree.start_health,
            Skilltree.vessel_cap,       Skilltree.vessel_step,
            sim.Skilltree.start_vessel,
        },
    );
    try std.testing.expectEqualStrings(header, lines.next().?);
    var skilltree: Skilltree = .{};
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        var fields = std.mem.tokenizeAny(u8, line, " =>");
        try std.testing.expectEqual(n, try std.fmt.parseInt(usize, fields.next().?, 10));
        try std.testing.expectEqual(
            try std.fmt.parseInt(u16, fields.next().?, 10),
            skilltree.max_health,
        );
        const heart_pieces = try std.fmt.parseInt(u8, fields.next().?, 10);
        try std.testing.expectEqual(heart_pieces, skilltree.heart_pieces);
        const vessel = try std.fmt.parseInt(u16, fields.next().?, 10);
        try std.testing.expectEqual(vessel, skilltree.vessel);
        try std.testing.expectEqual(
            try std.fmt.parseInt(u8, fields.next().?, 10),
            skilltree.vessel_pieces,
        );
        skilltree.add_heart_piece();
        skilltree.add_vessel_piece();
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
        if (std.mem.eql(u8, kind, "game")) {
            try replay_game(fields.next().?, &fields);
            n += 1;
            continue;
        }
        if (std.mem.eql(u8, kind, "bar")) {
            const vessel = try std.fmt.parseInt(u16, fields.next().?, 10);
            const want = try std.fmt.parseInt(u8, fields.next().?, 10);
            try std.testing.expectEqual(want, health.bar_middles(vessel));
            n += 1;
            continue;
        }
        var args: [3]u16 = undefined;
        const is_hit = std.mem.eql(u8, kind, "hit");
        const count: usize = if (is_hit) 2 else 3;
        for (0..count) |i| args[i] = try std.fmt.parseInt(u16, fields.next().?, 10);
        if (is_hit) {
            const got = health.hit(args[0], args[1]);
            try std.testing.expectEqual(try std.fmt.parseInt(u16, fields.next().?, 10), got.left);
            try std.testing.expectEqual(fields.next().?[0] == '1', got.died);
        } else {
            const want = try std.fmt.parseInt(u16, fields.next().?, 10);
            try std.testing.expectEqual(want, health.heal(args[0], args[1], args[2]));
        }
        n += 1;
    }
    try std.testing.expect(n >= 500);
}

fn replay_game(events: []const u8, want: *std.mem.TokenIterator(u8, .any)) !void {
    var game = sim.Game.init_plain();
    var list = std.mem.tokenizeScalar(u8, events, ',');
    while (list.next()) |event| {
        const amount = if (event.len > 1) try std.fmt.parseInt(u16, event[1..], 10) else 0;
        switch (event[0]) {
            'h' => game.hurt_player(amount, .{ 0, 0 }),
            'a' => game.vitals.health = sim.health.heal(
                game.vitals.health,
                amount,
                game.skilltree.max_health,
            ),
            'p' => sim.heart_piece.add_heart(&game.skilltree, &game.vitals),
            else => return error.UnknownEvent,
        }
    }
    const t = std.testing;
    try t.expectEqual(try std.fmt.parseInt(u16, want.next().?, 10), game.skilltree.max_health);
    try t.expectEqual(try std.fmt.parseInt(u16, want.next().?, 10), game.vitals.health);
    try t.expectEqual(try std.fmt.parseInt(u8, want.next().?, 10), game.skilltree.heart_pieces);
}

fn parse_ints(comptime count: usize, text: []const u8) ![count]i32 {
    var out: [count]i32 = undefined;
    var fields = std.mem.tokenizeAny(u8, text, " ,");
    for (&out) |*value| value.* = try std.fmt.parseInt(i32, fields.next().?, 10);
    return out;
}

test "fit placement: x_at, y_at, across and the row stack match the proven lean model" {
    const layout = sim.ui_text.layout;
    var lines = std.mem.splitScalar(u8, fit_cases, '\n');
    _ = lines.next().?;
    var counts: [4]usize = @splat(0);
    var accepted: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const arrow = std.mem.find(u8, line, " => ").?;
        const space = std.mem.find(u8, line, " ").?;
        const kind = line[0..space];
        const head = line[space + 1 .. arrow];
        const answer = line[arrow + 4 ..];
        if (std.mem.eql(u8, kind, "x")) {
            const values = try parse_ints(5, head);
            const want = try parse_ints(2, answer);
            const how: @import("engine:text.zig").Align = @fromBackingInt(@intCast(values[2]));
            const box: layout.Space = .{ .w = @intCast(values[0]), .edge = @intCast(values[1]) };
            const e: layout.Extent = .{
                .left = values[3],
                .right = values[4],
                .top = 0,
                .bottom = 0,
            };
            const x = box.x_at(e, how);
            try std.testing.expectEqual(want[0], x);
            try std.testing.expectEqual(want[1] == 1, box.across(x, e));
            counts[0] += 1;
        } else if (std.mem.eql(u8, kind, "y")) {
            const values = try parse_ints(4, head);
            const want = try parse_ints(2, answer);
            const box: layout.Space = .{
                .w = 0,
                .h = @intCast(values[0]),
                .edge = @intCast(values[1]),
            };
            const e: layout.Extent = .{
                .left = 0,
                .right = 0,
                .top = values[2],
                .bottom = values[3],
            };
            const y = box.y_at(e);
            try std.testing.expectEqual(want[0], y);
            const inside = y + e.top >= values[1] and y + e.bottom <= values[0] - values[1];
            try std.testing.expectEqual(want[1] == 1, inside);
            counts[1] += 1;
        } else if (std.mem.eql(u8, kind, "across")) {
            const values = try parse_ints(5, head);
            const box: layout.Space = .{ .w = @intCast(values[0]), .edge = @intCast(values[1]) };
            const e: layout.Extent = .{
                .left = values[3],
                .right = values[4],
                .top = 0,
                .bottom = 0,
            };
            try std.testing.expectEqual(answer[0] == '1', box.across(values[2], e));
            counts[2] += 1;
        } else {
            var fields = std.mem.tokenizeScalar(u8, head, ' ');
            var numbers: [5]i32 = undefined;
            for (&numbers) |*value| {
                value.* = try std.fmt.parseInt(i32, fields.next().?, 10);
            }
            const box: layout.Space = .{
                .w = @intCast(numbers[0]),
                .h = @intCast(numbers[1]),
                .edge = @intCast(numbers[2]),
            };
            const how: @import("engine:text.zig").Align = @fromBackingInt(@intCast(numbers[4]));
            var stack: layout.Space.Stack = .{};
            var ok = true;
            var rows = std.mem.splitScalar(u8, fields.next().?, ';');
            while (rows.next()) |token| {
                const e: layout.Extent = if (std.mem.eql(u8, token, "-")) .{} else blk: {
                    const values = try parse_ints(4, token);
                    break :blk .{
                        .left = values[0],
                        .right = values[1],
                        .top = values[2],
                        .bottom = values[3],
                    };
                };
                ok = stack.push(box, e, how, numbers[3]) and ok;
            }
            ok = ok and stack.done(box);
            try std.testing.expectEqual(answer[0] == '1', ok);
            accepted += @intFromBool(ok);
            counts[3] += 1;
        }
    }
    try std.testing.expect(counts[0] >= 1000 and counts[1] >= 1000 and counts[2] >= 1000);
    try std.testing.expect(counts[3] >= 600 and accepted >= 100 and accepted + 100 <= counts[3]);
}

const Grid = struct {
    cols: usize,
    rows: usize,
    cells: []const u8,

    pub fn at(self: Grid, x: usize, y: usize) u8 {
        if (x >= self.cols or y >= self.rows) return 255;
        return self.cells[y * self.cols + x];
    }
};

test "measure.runs_around matches the proven lean walks on every grid" {
    var lines = std.mem.splitScalar(u8, flat_cases, '\n');
    _ = lines.next().?;
    var n: usize = 0;
    var cells: [128]u8 = undefined;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const arrow = std.mem.find(u8, line, " => ").?;
        var head = std.mem.tokenizeScalar(u8, line[0..arrow], ' ');
        const cols = try std.fmt.parseInt(usize, head.next().?, 10);
        const rows = try std.fmt.parseInt(usize, head.next().?, 10);
        var len: usize = 0;
        for (head.next().?) |char| {
            if (char == '/') continue;
            cells[len] = char - '0';
            len += 1;
        }
        try std.testing.expectEqual(cols * rows, len);
        const seed_x = try std.fmt.parseInt(usize, head.next().?, 10);
        const seed_y = try std.fmt.parseInt(usize, head.next().?, 10);
        const grid: Grid = .{ .cols = cols, .rows = rows, .cells = cells[0..len] };
        const got = sim.measure.runs_around(grid, seed_x, seed_y);
        const want = try parse_ints(4, line[arrow + 4 ..]);
        try std.testing.expectEqual(want[0], got.x);
        try std.testing.expectEqual(want[1], got.y);
        try std.testing.expectEqual(want[2], got.w);
        try std.testing.expectEqual(want[3], got.h);
        n += 1;
    }
    try std.testing.expect(n >= 800);
}

test "Roll.step, travelled and slam_tick match the proven lean model of the roll" {
    var lines = std.mem.splitScalar(u8, roll_cases, '\n');
    _ = lines.next().?;
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        var fields = std.mem.tokenizeAny(u8, line, " =>");
        var args: [6]i32 = undefined;
        for (&args) |*arg| arg.* = try std.fmt.parseInt(i32, fields.next().?, 10);
        const speed, const gap, const ticks, const total, const left, const slam = args;
        try std.testing.expectEqual(total, sim.Roll.travelled(speed, gap, ticks));
        try std.testing.expectEqual(gap - total, left);
        try std.testing.expectEqual(slam, sim.Roll.slam_tick(speed, gap));
        var rest = gap;
        var k: i32 = 0;
        while (k < slam + 3) : (k += 1) {
            const stepped = sim.Roll.step(speed, rest);
            try std.testing.expectEqual(k >= slam, stepped.stopped);
            if (k > slam) try std.testing.expectEqual(@as(i32, 0), stepped.moved);
            rest -= stepped.moved;
        }
        n += 1;
    }
    try std.testing.expect(n >= 500);
}

test "frame.fit matches the proven lean model of the view fit" {
    const fit = @import("engine:draw.zig").fit;
    var lines = std.mem.splitScalar(u8, view_cases, '\n');
    _ = lines.next().?;
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        var fields = std.mem.tokenizeAny(u8, line, " =>");
        var args: [7]i32 = undefined;
        for (&args) |*arg| arg.* = try std.fmt.parseInt(i32, fields.next().?, 10);
        const w, const h, const scale, const view_w, const view_h, const bar_x, const bar_y =
            args;
        const got = fit(.{ @intCast(w), @intCast(h) });
        try std.testing.expectEqual(@as(f32, @floatFromInt(scale)), got.scale);
        const view = [2]f32{ @floatFromInt(view_w), @floatFromInt(view_h) };
        try std.testing.expectEqual(view, got.view);
        try std.testing.expectEqual(@as(f32, @floatFromInt(bar_x)), got.viewport[0]);
        try std.testing.expectEqual(@as(f32, @floatFromInt(bar_y)), got.viewport[1]);
        try std.testing.expectEqual(@as(f32, @floatFromInt(view_w * scale)), got.viewport[2]);
        n += 1;
    }
    try std.testing.expect(n >= 400);
}

test "Grid.slide matches the proven lean model of the stepped mover" {
    const Small = @import("engine:tile/grid.zig").Of(6, 6);
    var lines = std.mem.splitScalar(u8, slide_cases, '\n');
    _ = lines.next().?;
    var n: usize = 0;
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        var fields = std.mem.tokenizeAny(u8, line, " =>");
        const mask = try std.fmt.parseInt(u64, fields.next().?, 10);
        var args: [12]i32 = undefined;
        for (&args) |*arg| arg.* = try std.fmt.parseInt(i32, fields.next().?, 10);
        const x, const y, const step_x, const step_y, const box_x, const box_y = args[0..6].*;
        const box_w, const box_h, const end_x, const end_y = args[6..10].*;
        const stop_x, const stop_y = args[10..].*;
        var solid: Small.Solid = .empty;
        for (0..Small.w * Small.h) |i| solid.setValue(i, mask >> @intCast(i) & 1 == 1);
        const box = [4]i32{ box_x, box_y, box_w, box_h };
        const slid = Small.slide(&solid, .{ x, y }, .{ step_x, step_y }, box);
        try std.testing.expectEqual(@Vector(2, i32){ end_x, end_y }, slid.pos);
        try std.testing.expectEqual([2]bool{ stop_x == 1, stop_y == 1 }, slid.blocked);
        n += 1;
    }
    try std.testing.expect(n >= 800);
}

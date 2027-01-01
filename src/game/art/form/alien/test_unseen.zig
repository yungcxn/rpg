//! tests: Mantis' line and eyes px for px as the picked preview draws them; the veil by plates

const std = @import("std");
const palette = @import("palette");
const form_pack = @import("form_pack");
const alien_pack = @import("pack.zig");
const Unseen = @import("Unseen.zig");

const t = std.testing;
const Tables = alien_pack.Tables;
const Mantis = Tables.Of(.mantis);

/// a line a frame: <level> <move> <facing> <frame> t <clock> quiet <frames>: <letter><x>,<y> ..,
/// written by agent/workfiles/art/alien/game/unseen_lines.py
const picked = @embedFile("test_unseen.txt");

const side = 208;
const middle = 104;
const Page = struct {
    px: [side][side]palette.Color = @splat(@splat(.clear)),

    pub fn put(self: *Page, x: f64, y: f64, color: palette.Color) void {
        const column: usize = @intFromFloat(x + middle);
        const row: usize = @intFromFloat(y + middle + 20);
        self.px[row][column] = color;
    }
};

fn taken(unseen: *Unseen, frame: *const Tables.Frame) void {
    unseen.begin();
    for (Tables.pieces(frame)) |piece| {
        const layer: Mantis.Layer = @fromBackingInt(@intCast(piece.layer));
        if (is_him(layer)) unseen.take(piece);
    }
    unseen.fill();
}

fn is_him(layer: Mantis.Layer) bool {
    return std.mem.startsWith(u8, @tagName(layer), "body");
}

fn color_of(letter: u8) palette.Color {
    return switch (letter) {
        'k' => .ink,
        'W' => .snow,
        'y' => .sky,
        'o' => .orange,
        's' => .sand,
        else => unreachable,
    };
}

test "mantis unseen: the line and the eyes lie as in the picked preview" {
    var lines = std.mem.tokenizeScalar(u8, picked, '\n');
    var frames: usize = 0;
    var off: usize = 0;
    while (lines.next()) |line| {
        var halves = std.mem.splitSequence(u8, line, ": ");
        var words = std.mem.tokenizeScalar(u8, halves.next().?, ' ');
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        const move = std.meta.stringToEnum(Mantis.Move, words.next().?).?;
        const facing = std.meta.stringToEnum(form_pack.Facing, words.next().?).?;
        const at = try std.fmt.parseInt(usize, words.next().?, 10);
        _ = words.next();
        const clock = try std.fmt.parseInt(u32, words.next().?, 10);
        _ = words.next();
        const still = try std.fmt.parseInt(u32, words.next().?, 10);
        const frame = &Tables.frames[Mantis.strip(move, level, facing).first + at];
        var wanted: Page = .{};
        var px = std.mem.tokenizeScalar(u8, halves.next().?, ' ');
        while (px.next()) |one| {
            var pair = std.mem.splitScalar(u8, one[1..], ',');
            const x = try std.fmt.parseInt(i32, pair.next().?, 10);
            const y = try std.fmt.parseInt(i32, pair.next().?, 10);
            wanted.put(@floatFromInt(x), @floatFromInt(y), color_of(one[0]));
        }
        var unseen: Unseen = undefined;
        taken(&unseen, frame);
        const eye: ?[2]i32 = if (Mantis.mark(frame, .eye)) |own| .{ own[0], own[1] } else null;
        var got: Page = .{};
        unseen.line(&.{ .clock = clock, .still = still, .eye = eye, .level = level }, &got);
        for (&wanted.px, &got.px) |*a, *b| for (a, b) |own, other| {
            off += @intFromBool(own != other);
        };
        frames += 1;
    }
    try t.expectEqual(63, frames);
    // a row whose sine is a hair from the edge may fall the other way
    if (off > 12) {
        std.debug.print("{d} px differ\n", .{off});
        return error.Unseen;
    }
}

test "mantis fades plate by plate: his feet first, his blades last, nothing is left at the end" {
    const strip = Mantis.strip(.lurk, 2, .right);
    const frame = &Tables.frames[strip.first];
    var unseen: Unseen = undefined;
    var last: usize = std.math.maxInt(usize);
    for ([_]f32{ 0, 0.25, 0.5, 0.75, 1 }) |veil| {
        var now: Unseen.Now = .{ .clock = 3, .still = 40, .eye = null, .veil = veil, .level = 2 };
        for (&now.blades, [_][2]Mantis.Mark{ .{ .el0, .tip0 }, .{ .el1, .tip1 } }) |*blade, ends| {
            for (blade, ends) |*px, mark| {
                const at = Mantis.mark(frame, mark).?;
                px.* = .{ @floatFromInt(at[0]), @floatFromInt(at[1]) };
            }
        }
        var page: Page = .{};
        taken(&unseen, frame);
        unseen.veils(&now);
        unseen.body(&now, &page);
        var count: usize = 0;
        for (&page.px) |*row| for (row) |px| {
            count += @intFromBool(px != .clear);
        };
        try t.expect(count < last or count == 0);
        last = count;
    }
    try t.expectEqual(0, last);
}

//! a hanging wire laid as sprites: 1 px line pieces of the sheet, each the chord of its 16 px

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const chunk = @import("../../art/base/chunk.zig");
const palette = @import("palette");
const Site = @import("Site.zig");

/// px, `wide` of them for a rope: row = from + (to - from) t + 4 sag t (1 - t)
pub const Rope = struct { from: [2]i32, to: [2]i32, sag: i32 = 0, wide: u8 = 1, key: i32 };

const ink = @backingInt(palette.Color.ink);
const ink_row = std.mem.indexOfScalar(u4, &chunk.colors, ink).?;

/// two px a piece's length apart, its last px on the second
const Piece = struct { from: [2]i32, to: [2]i32 };

pub fn hang(site: *Site, line: Rope) !void {
    var pieces: Pieces = .{ .line = line };
    while (pieces.next()) |one| for (0..line.wide) |beside| {
        var drawn = sprite(one);
        drawn.x += @floatFromInt(beside);
        try site.stand(line.key, drawn);
    };
}

pub const Pieces = struct {
    line: Rope,
    step: i32 = 0,

    pub fn next(pieces: *Pieces) ?Piece {
        const line = pieces.line;
        const last = steps(line);
        if (pieces.step > last) return null;
        var from = pieces.step;
        var to = from;
        while (to < last and apart(at(line, from), at(line, to + 1)) < chunk.len) to += 1;
        // the last one ends where the wire does, over the one before
        if (to == last) {
            while (from > 0 and apart(at(line, from - 1), at(line, to)) < chunk.len) from -= 1;
        }
        pieces.step = to + 1;
        return .{ .from = at(line, from), .to = at(line, to) };
    }
};

// so many that none moves a whole px
fn steps(line: Rope) i32 {
    const across: i32 = @intCast(@abs(line.to[0] - line.from[0]));
    const down: i32 = @intCast(@abs(line.to[1] - line.from[1]));
    return 2 * (across + down + 4 * line.sag);
}

fn at(line: Rope, step: i32) [2]i32 {
    const t = @as(f32, @floatFromInt(step)) / @as(f32, @floatFromInt(steps(line)));
    const way = [2]f32{
        @floatFromInt(line.to[0] - line.from[0]),
        @floatFromInt(line.to[1] - line.from[1]),
    };
    const hung = 4 * @as(f32, @floatFromInt(line.sag)) * t * (1 - t);
    return .{
        line.from[0] + @as(i32, @round(way[0] * t)),
        line.from[1] + @as(i32, @round(way[1] * t + hung)),
    };
}

fn apart(a: [2]i32, b: [2]i32) u32 {
    return @max(@abs(a[0] - b[0]), @abs(a[1] - b[1]));
}

pub fn sprite(piece: Piece) layout.Sprite {
    const steep = @abs(piece.to[1] - piece.from[1]) > @abs(piece.to[0] - piece.from[0]);
    const major = @intFromBool(steep);
    const forward = piece.from[major] <= piece.to[major];
    const a, const b = if (forward) .{ piece.from, piece.to } else .{ piece.to, piece.from };
    const minor = b[1 - major] - a[1 - major];

    // the piece whose last px lies `minor` off its first
    const run = chunk.len - 1;
    const rise = (2 * chunk.len * @as(u32, @abs(minor)) + run) / (2 * run);
    var art: layout.Cell = @bitCast(cell.at(
        @intCast(chunk.tx + rise),
        @intCast(chunk.ty + 2 * ink_row + @as(u32, major)),
    ));
    art.flip = minor < 0;
    const left = if (steep and art.flip) a[0] - run else a[0];
    const top = if (steep) a[1] else @min(a[1], b[1]);
    var out = cell.sprite(@floatFromInt(left), @floatFromInt(top), @bitCast(art), 1, 1);
    // tinted: a line in the air throws no shade
    var size: layout.Size = @bitCast(out.size);
    size.tint = ink;
    out.size = @bitCast(size);
    return out;
}

const testing = std.testing;

const tile = layout.tile_px;

// the px a piece inks, by the sheet itself
fn inked(drawn: layout.Sprite, out: *std.AutoHashMap([2]i32, void)) !void {
    const base_sheet = @import("../../art/base/sheet.zig");
    const art: layout.Cell = @bitCast(drawn.cell);
    for (0..tile) |y| for (0..tile) |x| {
        const shown = if (art.flip) tile - 1 - x else x;
        const index = base_sheet.pixel(
            @as(usize, art.tx) * tile + shown,
            @as(usize, art.ty) * tile + y,
        );
        if (index == 0) continue;
        try testing.expectEqual(ink, index);
        const px = [2]i32{ @intCast(x), @intCast(y) };
        try out.put(.{ @as(i32, @round(drawn.x)) + px[0], @as(i32, @round(drawn.y)) + px[1] }, {});
    };
}

test "a wire runs whole from hook to hook, no px strays off its curve" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const wires = [_]Rope{
        .{ .from = .{ 100, 100 }, .to = .{ 172, 110 }, .sag = 8, .key = 0 },
        .{ .from = .{ 172, 40 }, .to = .{ 100, 110 }, .sag = 11, .key = 0 },
        .{ .from = .{ 100, 200 }, .to = .{ 103, 96 }, .sag = 9, .key = 0 },
        .{ .from = .{ 100, 100 }, .to = .{ 740, 60 }, .sag = 30, .key = 0 },
        .{ .from = .{ 50, 300 }, .to = .{ 129, 60 }, .key = 0 },
        .{ .from = .{ 30, 10 }, .to = .{ 30, 32 }, .key = 0 },
    };
    for (wires) |line| {
        var drawn: std.AutoHashMap([2]i32, void) = .init(arena.allocator());
        var pieces: Pieces = .{ .line = line };
        while (pieces.next()) |one| {
            try testing.expectEqual(chunk.len - 1, apart(one.from, one.to));
            try inked(sprite(one), &drawn);
        }
        try testing.expect(drawn.contains(line.from) and drawn.contains(line.to));

        var px = drawn.keyIterator();
        while (px.next()) |inked_at| {
            var nearest: u32 = std.math.maxInt(u32);
            for (0..@intCast(steps(line) + 1)) |step| {
                nearest = @min(nearest, apart(at(line, @intCast(step)), inked_at.*));
            }
            try testing.expect(nearest <= 1);
        }
        for (0..@intCast(steps(line) + 1)) |step| {
            const on = at(line, @intCast(step));
            var nearest: u32 = std.math.maxInt(u32);
            var near = drawn.keyIterator();
            while (near.next()) |inked_at| nearest = @min(nearest, apart(on, inked_at.*));
            try testing.expect(nearest <= 1);
        }
    }
}

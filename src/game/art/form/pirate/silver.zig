//! dead men's silver out of his coat: a piece rolls or spins; the grass takes it, or bony fingers

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const number = @import("../../base/number.zig");
const stamp = @import("pistol/stamp.zig");
const Color = palette.Color;

/// one piece's way; frames are the picked strip's
pub const Piece = struct {
    /// the side it goes to: 1 right, -1 left
    side: f64 = 1,
    /// px a frame it rolls at first
    speed: f64 = 0.9,
    runs: bool = false,
    /// bone fetches it, else the grass closes over it
    fetched: bool = false,
    spins: bool = false,

    /// frames till it lies
    fn lies_at(piece: Piece) u32 {
        return if (piece.spins) 19 else rolls + 2;
    }

    /// frames till nothing of it is seen
    pub fn gone_at(piece: Piece) u32 {
        return piece.lies_at() + @as(u32, if (piece.is_fetched()) sinks.len else 10);
    }

    fn is_fetched(piece: Piece) bool {
        return piece.fetched or piece.spins;
    }

    /// the frame the fingers shut on it
    pub fn fetch_at(piece: Piece) ?u32 {
        return if (piece.is_fetched()) piece.lies_at() + 5 else null;
    }
};

/// frames it rolls before it tips over
pub const rolls = 14;

const Look = enum { face, half, edge, tip, flat };

// a pale rim, a worn head on it, its dark thickness to the lower right
fn cells_of(comptime look: Look) []const []const u8 {
    return switch (look) {
        .face => &.{ ".WWW..", "WyyyW.", "WynyWb", "WynnWb", "WyyyWb", ".WWyb." },
        .half => &.{ ".WW.", "WyW.", "WynW", "WynW", "WyWb", ".Wyb" },
        .edge => &.{ "W.", "Wb", "Wb", "Wb", "Wb", ".b" },
        .tip => &.{ "..WWW.", ".WyyyW", "WynnWb", "WyyWb.", ".WWb.." },
        .flat => &.{ ".WWWW.", "WynyyW", "bWWWyb", ".bbb.." },
    };
}

const Fingers = enum { tips, open, shut };

// a finger and a thumb, bone alone, out of the grass; their lowest row is one under it
fn bones_of(comptime fingers: Fingers) struct { left: i8, rows: []const []const u8 } {
    return switch (fingers) {
        .tips => .{ .left = -4, .rows = &.{ "W........", "W.......W" } },
        .open => .{ .left = -5, .rows = &.{
            ".W..........", "W...........", "W...........", "W..........W",
            "yW........W.", ".W........y.", ".W.......W..", ".W.......W..",
        } },
        .shut => .{ .left = -6, .rows = &.{
            "...Wy.......", "..W..W......", ".W...W..WW..", "Wy........W.",
            ".W.........y", ".W.........W", "..W........W",
        } },
    };
}

/// px under the grass by the frame the fingers have it
const sinks = [_]u8{ 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 3, 5, 7, 8 };
const turns = [_]Look{ .half, .face, .half, .edge };
const spins = [_]Look{ .face, .half, .edge, .half };

/// `down`: px it has sunk; the grass hides what is lower than a row under it
fn put_coin(pen: anytype, at: [2]f64, look: Look, down: f64) void {
    switch (look) {
        inline else => |own| {
            const cells = comptime stamp.inked(cells_of(own));
            const left = -@as(f64, @floatFromInt(cells_of(own)[0].len / 2)) - 1;
            const top = -@as(f64, @floatFromInt(cells_of(own).len));
            put_cells(pen, .{ at[0] + left, at[1] }, &cells, top + down);
        },
    }
}

fn put_bones(pen: anytype, at: [2]f64, fingers: Fingers, down: f64) void {
    switch (fingers) {
        inline else => |own| {
            const bones = comptime bones_of(own);
            const cells = comptime stamp.inked(bones.rows);
            const top = 1 - @as(f64, @floatFromInt(bones.rows.len));
            put_cells(pen, .{ at[0] + float(bones.left) - 1, at[1] }, &cells, top + down);
        },
    }
}

fn put_cells(pen: anytype, at: [2]f64, cells: anytype, top: f64) void {
    for (cells, 0..) |row, j| {
        const y = top + float(j);
        if (y > 1) return;
        for (row, 0..) |color, i| {
            if (color != .clear) pen.put(at[0] + float(i), at[1] + y, color);
        }
    }
}

// where it is `frame` frames on, px from where it left his coat
fn along(piece: Piece, frame: u32) f64 {
    if (piece.spins) {
        const left = 1 - @min(1, float(frame) / 5);
        return number.half_even(piece.side * 9 * (1 - left * left * left));
    }
    const rolled = float(@min(frame, rolls));
    const slows = rolled * rolled / (2 * rolls + 4);
    return number.half_even(piece.side * piece.speed * (rolled - slows));
}

// px over the grass
fn height(piece: Piece, frame: u32) f64 {
    const now = float(frame);
    if (frame < 4) return number.half_even(7 - now * now * 0.6);
    if (piece.spins or frame >= 8) return 0;
    const hop: f64 = if (piece.runs) 3.4 else 2;
    return number.half_even(hop * trig.sin((now - 3) / 5 * std.math.pi));
}

/// what of it lies in the grass: its shade, the coin as it is taken; `shade` in the ground's shade
pub fn ground(piece: Piece, pen: anytype, shade: anytype, from: [2]f64, frame: u32) void {
    const at = [2]f64{ from[0] + along(piece, frame), from[1] };
    const lies_at = piece.lies_at();
    if (frame < lies_at) {
        const wide = if (piece.spins) [2]i32{ -3, 5 } else .{ -2, 4 };
        for (0..@intCast(wide[1] - wide[0])) |i| for ([_]f64{ 1, 2 }) |y| {
            shade.put(at[0] + float(wide[0]) + float(i), at[1] + y, .green);
        };
        return;
    }
    const taken = frame - lies_at;
    if (piece.is_fetched()) {
        if (taken >= sinks.len) return;
        put_coin(pen, at, .flat, float(sinks[taken]));
        if (taken >= 11) for (0..12) |i| {
            const x = float(i) - 5;
            shade.put(at[0] + x, at[1] + 1 + @as(f64, if (i % 3 == 2) 1 else 0), .green);
        };
        return;
    }
    if (frame >= piece.gone_at()) return;
    const down = float(taken -| 4);
    put_coin(pen, at, .flat, down);
    if (taken > 4) for (0..9) |i| if (i % 3 != 1) {
        shade.put(at[0] + float(i) - 4, at[1] + 2 + float(i % 2), .green);
    };
}

fn look_of(piece: Piece, frame: u32) Look {
    if (piece.spins) return switch (frame) {
        0...11 => spins[frame % 4],
        12...15 => spins[frame / 2 % 4],
        17 => .flat,
        else => .tip,
    };
    return switch (frame) {
        0, 1 => .edge,
        2...rolls - 1 => turns[frame / 2 % 4],
        else => .tip,
    };
}

/// what of it stands: the coin on its way, the fingers that fetch it
pub fn stands(piece: Piece, pen: anytype, from: [2]f64, frame: u32) void {
    const at = [2]f64{ from[0] + along(piece, frame), from[1] };
    const lies_at = piece.lies_at();
    if (frame >= lies_at) {
        const taken = frame - lies_at;
        if (!piece.is_fetched() or taken < 2 or taken >= sinks.len) return;
        const fingers: Fingers = switch (taken) {
            0...2 => .tips,
            3...5 => .open,
            else => .shut,
        };
        put_bones(pen, at, fingers, float(sinks[taken]));
        return;
    }
    const look = look_of(piece, frame);
    put_coin(pen, .{ at[0], at[1] - height(piece, frame) }, look, 0);
    // one glint before it falls over
    if (piece.spins and frame == 15) for (0..7) |i| {
        const off = float(i) - 3;
        pen.put(at[0] + off, at[1] - 5, .snow);
        pen.put(at[0], at[1] - 5 + off, .snow);
    };
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}

test "silver: it falls, comes to lie, is taken; nothing of it is seen after its last frame" {
    const t = std.testing;
    const Seen = struct {
        px: *usize,
        top: *f64,

        pub fn put(seen: @This(), _: f64, y: f64, _: Color) void {
            seen.px.* += 1;
            seen.top.* = @min(seen.top.*, y);
        }
    };
    for ([_]Piece{
        .{},
        .{ .side = -1, .speed = 2.6, .runs = true, .fetched = true },
        .{ .spins = true },
    }) |piece| {
        try t.expectEqual(0, along(piece, 0));
        try t.expect(along(piece, rolls) * piece.side > 5);
        for (0..piece.gone_at() + 3) |frame| {
            var px: usize = 0;
            var top: f64 = 99;
            const seen: Seen = .{ .px = &px, .top = &top };
            const now: u32 = @intCast(frame);
            ground(piece, seen, seen, .{ 0, 0 }, now);
            stands(piece, seen, .{ 0, 0 }, now);
            try t.expect(top > -16);
            if (now >= piece.gone_at()) try t.expectEqual(0, px) else try t.expect(px > 4);
        }
    }
}

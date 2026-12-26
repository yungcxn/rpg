//! the ground the anchor has torn open and what stands in it, oldest first

const Furrows = @This();

const std = @import("std");
const Sea = @import("../../../art/form/pirate/anchor/Sea.zig");

// a rip and a pool a strip frame for as long as they last, and the holes
const most = 128;
const frame_ticks = 2;
const rip_life = 44;

pub const Kind = enum { rip, pool };

pub const Piece = struct {
    live: bool = false,
    kind: Kind = .rip,
    tick: u32 = 0,
    /// a pool's middle is `to`
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    /// px to each side
    wide: f32 = 1,
    /// strip frames it lasts, a pool closes after that
    life: u16 = rip_life,
    /// rips laid before this one on the same way
    run: u32 = 0,
    /// px those rips tore, as Turf.Rip.run takes it
    gone: u32 = 0,
    stage: u2 = 1,
    seed: u32 = 0,

    /// strip frames it is old, null: no more
    pub fn age(piece: *const Piece, tick: u32) ?u32 {
        if (!piece.live) return null;
        const passed = (tick - piece.tick) / frame_ticks;
        const lasts = switch (piece.kind) {
            .rip => piece.life,
            .pool => piece.life + Sea.closes,
        };
        return if (passed < lasts) passed else null;
    }
};

list: [most]Piece = @splat(.{}),
// the slot after the newest: from there on round the list they are oldest first
next: u8 = 0,
count: u32 = 0,

pub fn lay(track: *Furrows, now: u32, piece: Piece) void {
    const slot = &track.list[track.next];
    slot.* = piece;
    slot.live = true;
    slot.tick = now;
    slot.seed = track.count;
    track.count +%= 1;
    track.next = @intCast((@as(u32, track.next) + 1) % most);
}

/// piece i from the oldest on
pub fn at(track: *const Furrows, i: usize) *const Piece {
    return &track.list[(track.next + i) % most];
}

/// the water runs off into the hole it sprang out of: no pool lasts longer than `frames` more
pub fn drains(track: *Furrows, now: u32, frames: u16) void {
    for (&track.list) |*piece| {
        if (piece.kind != .pool) continue;
        const old = piece.age(now) orelse continue;
        piece.life = @min(piece.life, @as(u16, @intCast(old)) + frames);
    }
}

pub fn any(track: *const Furrows, now: u32) bool {
    for (&track.list) |*piece| if (piece.age(now) != null) return true;
    return false;
}

pub fn clear(track: *Furrows) void {
    for (&track.list) |*piece| piece.live = false;
}

test "track: walked oldest first, gone after its life" {
    const t = std.testing;
    var track: Furrows = .{};
    for (0..most + 3) |k| track.lay(@intCast(k), .{ .run = @intCast(k) });
    for (0..most) |i| try t.expectEqual(i + 3, track.at(i).run);
    const newest = track.at(most - 1);
    const laid = most + 2;
    try t.expectEqual(rip_life - 1, newest.age(laid + rip_life * frame_ticks - 1));
    try t.expectEqual(null, newest.age(laid + rip_life * frame_ticks));
}

//! the numbers of Plumb's frames out of the build's blob, by the move shown

const std = @import("std");
const blob = @import("blob");
const form_pack = @import("form_pack");
const alien_pack = @import("pack.zig");
const alien_plumb_places = @import("plumb_places.zig");

const Move = alien_pack.Tables.Of(.plumb).Move;
const moves = std.enums.values(Move).len;

const places: alien_plumb_places.Blob = blk: {
    @setEvalBranchQuota(4_000_000);
    const file = @embedFile("alien_plumb_places");
    break :blk blob.read(alien_plumb_places.Blob, file, null) catch |err|
        @compileError("plumb places: " ++ @errorName(err) ++ ", rebuild tool/plumb_places.zig");
};

const Firsts = [moves][alien_plumb_places.levels][alien_plumb_places.facings]?u16;

const firsts: Firsts = blk: {
    @setEvalBranchQuota(4_000_000);
    var out: Firsts = @splat(@splat(@splat(null)));
    for (places.clips) |clip| {
        const name = std.mem.sliceTo(&clip.move, 0);
        if (!@hasField(Move, name)) @compileError("plumb places: no such move " ++ name);
        out[@backingInt(@field(Move, name))][clip.level - 1][clip.facing] = clip.first;
    }
    break :blk out;
};

pub const Frame = struct {
    nth: u16,

    pub fn stone(self: Frame) *const alien_plumb_places.Stone {
        return &places.stones[self.nth];
    }

    pub fn needles(self: Frame) []const alien_plumb_places.Needle {
        const lists = places.lists[self.nth..][0..2];
        return places.needles[lists[0].needles..lists[1].needles];
    }

    pub fn glows(self: Frame) []const alien_plumb_places.Glow {
        const lists = places.lists[self.nth..][0..2];
        return places.glows[lists[0].glows..lists[1].glows];
    }

    pub fn ties(self: Frame) []const alien_plumb_places.Tie {
        const lists = places.lists[self.nth..][0..2];
        return places.ties[lists[0].ties..lists[1].ties];
    }
};

pub fn frame(move: Move, level: u2, facing: form_pack.Facing, at: usize) Frame {
    const first = firsts[@backingInt(move)][level - 1][@backingInt(facing)].?;
    return .{ .nth = first + @as(u16, @intCast(at)) };
}

test "plumb: his sheet and its numbers have the same frames" {
    const t = std.testing;
    var all: usize = 0;
    for (places.clips) |clip| {
        const move = std.meta.stringToEnum(Move, std.mem.sliceTo(&clip.move, 0)).?;
        const facing: form_pack.Facing = @fromBackingInt(@intCast(clip.facing));
        const strip = alien_pack.Tables.Of(.plumb).strip(move, @intCast(clip.level), facing);
        try t.expectEqual(strip.count, clip.count);
        all += clip.count;
    }
    try t.expectEqual(all, places.stones.len);
}

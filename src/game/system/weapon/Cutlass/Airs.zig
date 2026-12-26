//! small things that come off by themselves: off him as he stands or runs, embers off who burns

const Blaze = @import("../../../art/form/pirate/pistol/Blaze.zig");
const living = @import("../../../art/form/pirate/pistol/living.zig");

const Airs = @This();

const most = 64;
const frame_ticks = 2;

pub const Kind = union(enum) {
    /// off him
    his: living.Kind,
    /// off a burning foe, one every `Blaze.every` strip frames
    ember,

    fn life(kind: Kind) u32 {
        return switch (kind) {
            .his => |own| own.life(),
            .ember => Blaze.ember_life,
        };
    }
};

/// where it came off: the ground under it, field px as `feet_middle` is, px over that
pub const Air = struct { kind: Kind, left: bool = false, at: [2]f32, up: f32, seed: u32 = 0 };

// the ticks each begins and is over: a walk over the list reads these alone
begins: [most]u32 = @splat(0),
ends: [most]u32 = @splat(0),
list: [most]Air = @splat(.{ .kind = .ember, .at = .{ 0, 0 }, .up = 0 }),
// full: the one after the newest, so the oldest, goes; many burning foes shed fewer each
next: u8 = 0,
count: u32 = 0,

pub fn leave(airs: *Airs, now: u32, air: Air) void {
    const slot = airs.next;
    airs.list[slot] = air;
    airs.list[slot].seed = airs.count;
    airs.begins[slot] = now;
    airs.ends[slot] = now + air.kind.life() * frame_ticks;
    airs.count +%= 1;
    airs.next = (slot + 1) % most;
}

/// strip frames air i is old, null: no more
pub fn age(airs: *const Airs, i: usize, tick: u32) ?u32 {
    return if (tick < airs.ends[i]) (tick - airs.begins[i]) / frame_ticks else null;
}

/// all of them are over now
pub fn end(airs: *Airs, now: u32) void {
    for (&airs.ends) |*ends| ends.* = @min(ends.*, now);
}

pub fn any(airs: *const Airs, tick: u32) bool {
    for (&airs.ends) |*ends| if (tick < ends.*) return true;
    return false;
}

test "airs: each lives as long as its drawing, a full list gives up the oldest" {
    const t = @import("std").testing;
    var airs: Airs = .{};
    try t.expect(!airs.any(0));
    airs.leave(10, .{ .kind = .ember, .at = .{ 0, 0 }, .up = 9 });
    const over = 10 + Blaze.ember_life * frame_ticks;
    try t.expectEqual(Blaze.ember_life - 1, airs.age(0, over - 1));
    try t.expectEqual(null, airs.age(0, over));
    try t.expect(airs.any(over - 1) and !airs.any(over));
    for (0..most) |_| airs.leave(20, .{ .kind = .{ .his = .coin }, .at = .{ 0, 0 }, .up = 9 });
    try t.expectEqual(most, airs.list[0].seed);
}

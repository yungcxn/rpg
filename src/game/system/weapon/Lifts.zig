//! foes a blow threw up: how high each is, its shadow stays on the ground

all: [most]Toss = @splat(.{}),
next: u8 = 0,

const Lifts = @This();
const most = 12;

const Toss = struct { mob: ?u8 = null, tick: u32 = 0, px: f32 = 0, ticks: u16 = 1 };

/// mob i thrown `px` up, down again after `ticks`
pub fn up(self: *Lifts, i: usize, tick: u32, px: f32, ticks: u16) void {
    for (&self.all) |*toss| if (toss.mob == @as(u8, @intCast(i))) {
        toss.mob = null;
    };
    self.all[self.next] = .{ .mob = @intCast(i), .tick = tick, .px = px, .ticks = ticks };
    self.next = (self.next + 1) % most;
}

/// px mob i is off the ground
pub fn height(self: *const Lifts, i: usize, tick: u32) f32 {
    for (&self.all) |*toss| {
        if (toss.mob != @as(u8, @intCast(i))) continue;
        const age: f32 = @floatFromInt(tick -| toss.tick);
        const share = age / @as(f32, @floatFromInt(toss.ticks));
        return if (share < 1) toss.px * 4 * share * (1 - share) else 0;
    }
    return 0;
}

test "a thrown foe is highest half way and down at the end" {
    const t = @import("std").testing;
    var lifts: Lifts = .{};
    lifts.up(3, 100, 12, 20);
    try t.expectEqual(12, lifts.height(3, 110));
    try t.expectEqual(0, lifts.height(3, 120));
    try t.expectEqual(0, lifts.height(2, 110));
}

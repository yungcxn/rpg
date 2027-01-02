//! Lift: weight taken off the carrier, a stack higher each it hangs over its shadow and bobs

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const carrier = @import("carrier.zig");
const Status = @import("../Status.zig");

const Lift = @This();

pub const most = 3;
/// small it hangs in the air and does nothing of its own; big it keeps its feet, but they slip
pub const Size = enum { small, big };

// px over the ground by stacks
const heights = std.EnumArray(Size, [most + 1]f32).init(.{
    .small = .{ 0, 9, 17, 25 },
    .big = .{ 0, 1, 2, 3 },
});
/// ticks until the first stack is gone, and from then on each
pub const lasts = 240;
pub const apart = 45;
// nothing of it runs out while something carries it
const kept_for = 40;
const carried_ticks = 3;

// a soft spring to its height, a tick
const pull = 0.01;
const keep = 0.894;
const bob_px = 1.7;
const bob_turn = 0.05;
const falls = 0.16;
// 255ths of a slide left after a tick
const slides = std.EnumArray(Size, i32).init(.{ .small = 246, .big = 250 });
const slide_least = fixed.sub(0.06);

const Set = std.StaticBitSet(carrier.count);

clock: u32 = 0,
/// who hangs or still comes down: all else is stale
live: Set = .empty,
size: [carrier.count]Size = @splat(.small),
stacks: [carrier.count]u8 = @splat(0),
left: [carrier.count]u16 = @splat(0),
carried: [carrier.count]u8 = @splat(0),
up: [carrier.count]f32 = @splat(0),
climbs: [carrier.count]f32 = @splat(0),
slide: [carrier.count]@Vector(2, i32) = @splat(.{ 0, 0 }),

/// `n` stacks more, all of them last anew
pub fn take(self: *Lift, holder: Status.Carrier, size: Size, n: u8) void {
    const slot = @backingInt(holder);
    if (!self.live.isSet(slot)) self.clear(holder);
    self.live.set(slot);
    self.size[slot] = size;
    self.stacks[slot] = @min(most, self.stacks[slot] + n);
    self.left[slot] = lasts;
}

/// its weight is back: it comes down by itself
pub fn drop(self: *Lift, holder: Status.Carrier) void {
    const slot = @backingInt(holder);
    self.stacks[slot] = 0;
    self.carried[slot] = 0;
}

pub fn clear(self: *Lift, holder: Status.Carrier) void {
    const slot = @backingInt(holder);
    self.live.unset(slot);
    self.stacks[slot] = 0;
    self.left[slot] = 0;
    self.carried[slot] = 0;
    self.up[slot] = 0;
    self.climbs[slot] = 0;
    self.slide[slot] = .{ 0, 0 };
}

pub fn count(self: *const Lift, holder: Status.Carrier) u8 {
    return self.stacks[@backingInt(holder)];
}

/// it hangs in the air or still comes down: it strikes nobody
pub fn afloat(self: *const Lift, holder: Status.Carrier) bool {
    const slot = @backingInt(holder);
    return self.live.isSet(slot) and self.size[slot] == .small;
}

/// big, its feet find no hold
pub fn slips(self: *const Lift, holder: Status.Carrier) bool {
    const slot = @backingInt(holder);
    return self.stacks[slot] > 0 and self.size[slot] == .big;
}

/// px it is off the ground
pub fn height(self: *const Lift, holder: Status.Carrier) f32 {
    const slot = @backingInt(holder);
    return if (self.live.isSet(slot)) self.up[slot] else 0;
}

/// something else has it `up` px high this tick, asked again each tick
pub fn carry(self: *Lift, holder: Status.Carrier, up: f32) void {
    const slot = @backingInt(holder);
    if (self.stacks[slot] == 0) return;
    self.climbs[slot] = up - self.up[slot];
    self.up[slot] = up;
    self.carried[slot] = carried_ticks;
    self.left[slot] = @max(self.left[slot], kept_for);
}

/// pushed, subpixels a tick: nothing stops it but air and walls
pub fn push(self: *Lift, holder: Status.Carrier, by: @Vector(2, i32)) void {
    const slot = @backingInt(holder);
    if (self.stacks[slot] > 0) self.slide[slot] += by;
}

pub fn tick(self: *Lift) void {
    self.clock +%= 1;
    var each = self.live.iterator(.{});
    while (each.next()) |slot| {
        self.runs_out(slot);
        self.slows(slot);
        if (self.carried[slot] > 0) {
            self.carried[slot] -= 1;
            continue;
        }
        self.bobs(slot);
        if (self.stacks[slot] == 0 and self.up[slot] == 0) self.live.unset(slot);
    }
}

fn runs_out(self: *Lift, slot: usize) void {
    if (self.stacks[slot] == 0) return;
    self.left[slot] -|= 1;
    if (self.left[slot] > 0) return;
    self.stacks[slot] -= 1;
    self.left[slot] = apart;
}

fn slows(self: *Lift, slot: usize) void {
    const share: @Vector(2, i32) = @splat(slides.get(self.size[slot]));
    const now = @divTrunc(self.slide[slot] * share, @as(@Vector(2, i32), @splat(255)));
    const stands = self.stacks[slot] == 0 or
        @reduce(.And, @abs(now) < @as(@Vector(2, u32), @splat(slide_least)));
    self.slide[slot] = if (stands) .{ 0, 0 } else now;
}

fn bobs(self: *Lift, slot: usize) void {
    if (self.stacks[slot] == 0) {
        self.climbs[slot] = @min(0, self.climbs[slot]) - falls;
        self.up[slot] = @max(0, self.up[slot] + self.climbs[slot]);
        return;
    }
    const size = self.size[slot];
    const turned: f32 = @floatFromInt((self.clock +% 37 * @as(u32, @intCast(slot))) % round);
    const bob: f32 = if (size == .small) @floatCast(bob_px * trig.sin(bob_turn * turned)) else 0;
    const goal = heights.get(size)[self.stacks[slot]] + bob;
    self.climbs[slot] = (self.climbs[slot] + (goal - self.up[slot]) * pull) * keep;
    self.up[slot] = @max(0, self.up[slot] + self.climbs[slot]);
}
// ticks a bob takes
const round: u32 = @round(2 * std.math.pi / bob_turn);

test "lift: a stack higher each, a big one 1 2 3 px, each runs out and it comes down" {
    const t = std.testing;
    inline for (.{ Size.small, Size.big }) |size| {
        var lift: Lift = .{};
        const foe = Status.Carrier.mob(2);
        for (1..most + 2) |n| {
            lift.take(foe, size, 1);
            const stacks = @min(n, most);
            try t.expectEqual(stacks, lift.count(foe));
            for (0..120) |_| lift.tick();
            const off = lift.height(foe) - heights.get(size)[stacks];
            try t.expect(@abs(off) < if (size == .small) 2.2 else 0.1);
        }
        try t.expectEqual(size == .small, lift.afloat(foe));
        try t.expectEqual(size == .big, lift.slips(foe));
        for (0..lasts + most * apart + 60) |_| lift.tick();
        try t.expect(lift.live.count() == 0 and lift.height(foe) == 0);
    }
}

test "lift: carried it is as high as it is told and keeps its stacks, let go they run out" {
    const t = std.testing;
    var lift: Lift = .{};
    lift.carry(.player, 12);
    try t.expectEqual(0, lift.height(.player));
    lift.take(.player, .small, 1);
    for (0..3 * lasts) |_| {
        lift.carry(.player, 12);
        lift.tick();
        try t.expectEqual(12, lift.height(.player));
    }
    lift.push(.player, .{ fixed.one, 0 });
    for (0..lasts) |_| lift.tick();
    try t.expect(lift.count(.player) == 0 and lift.height(.player) == 0);
    try t.expectEqual(@Vector(2, i32){ 0, 0 }, lift.slide[0]);
}

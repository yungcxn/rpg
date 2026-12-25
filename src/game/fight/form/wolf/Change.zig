//! the werewolf's change of weapon as it runs: the old one leaves him, then the next one comes

const std = @import("std");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const fight_form_wolf = @import("../wolf.zig");

/// in it the old one leaves him or the new one comes
half: Half = .off,
/// the one that leaves him, and the one that comes
from: Set = .claws,
to: Set = .claws,

const Change = @This();
const Set = fight_form_wolf.Set;
const Levels = fight_form_wolf.Levels;
pub const Half = enum { off, on };
const Strips = wolf_pack.Of(.swap);

const strips = std.EnumArray(Half, std.EnumArray(Set, Strips.Move)).init(.{
    .off = named("off_"),
    .on = named("on_"),
});

fn named(comptime prefix: []const u8) std.EnumArray(Set, Strips.Move) {
    var out: std.EnumArray(Set, Strips.Move) = undefined;
    for (std.enums.values(Set)) |of| out.set(of, @field(Strips.Move, prefix ++ @tagName(of)));
    return out;
}

/// his wolves come by themselves: he calls, their eyes are there, then they are
pub const ring_eyes = 10;
pub const ring_there = 30;
/// they rise one after the other, so many ticks apart
const ring_apart = 2;

/// how many of them, were there enough, have risen at tick `ticks` of the ring's coming: the
/// seventh on its last tick
pub fn ring_risen(ticks: u32) usize {
    return if (ticks < ring_there) 0 else 1 + (ticks + 1 - ring_there) / ring_apart;
}

pub fn begin(held: fight_form_wolf.Held) Change {
    return .{ .from = held.set, .to = held.next() };
}

/// the weapon the half that runs is about: all that is seen and heard of it is at that one's level
pub fn set(self: Change) Set {
    return if (self.half == .off) self.from else self.to;
}

pub fn strip(self: Change) Strips.Move {
    return strip_of(self.half, self.set());
}

fn strip_of(half: Half, which: Set) Strips.Move {
    return strips.get(half).get(which);
}

/// ticks of the half that runs, its strips run alike to every side
pub fn ticks_of(self: Change, levels: Levels) u16 {
    return Strips.ticks(self.strip(), self.level(levels), .right);
}

/// the level of the weapon the half that runs is about
pub fn level(self: Change, levels: Levels) u2 {
    return fight_form_wolf.level_of(levels, self.set());
}

/// the tick of a half the weapon drops off him or is his
pub fn lands_at(half: Half, which: Set, levels: Levels) u16 {
    if (which == .ring) return if (half == .off) 0 else ring_there;
    const own = fight_form_wolf.level_of(levels, which);
    return Strips.lands(strip_of(half, which), own, .right).?;
}

/// from here on the old one is gone: whatever cuts the change now leaves him the new one
pub fn is_off(self: Change, ticks: u32, levels: Levels) bool {
    return self.half == .on or ticks >= lands_at(.off, self.from, levels);
}

/// a tick more: the tick its half is at then, null: it is over
pub fn next_tick(self: *Change, ticks: u32, levels: Levels) ?u32 {
    const now = ticks + 1;
    if (now < self.ticks_of(levels)) return now;
    if (self.half == .on) return null;
    self.half = .on;
    return 0;
}

/// the key once more, `after` comes instead: what had not come yet stays away, what he has on him
/// already falls off him again; the tick its half is at then
pub fn again(self: *Change, ticks: u32, levels: Levels, after: Set) u32 {
    const coming = self.to;
    self.to = after;
    if (self.half == .off) return ticks;
    if (ticks < seen_at(coming, levels)) return 0;
    self.half = .off;
    self.from = coming;
    return lands_at(.off, coming, levels);
}

/// the tick a weapon that comes is first seen on him
pub fn seen_at(which: Set, levels: Levels) u32 {
    return switch (which) {
        .claws, .night, .howl, .ring => lands_at(.on, which, levels),
        .jaw => jaw_worn_at,
        .tree => 8,
        .bone => 24,
    };
}
/// until then the jaw lies open before him
pub const jaw_worn_at = 10;

/// each claw that comes out, the jaw as it shuts, the howl that breaks out of him show him white
/// for two ticks: the strip and the tick in it
pub const Flash = struct { strip: Fx.Move, tick: u32 };
pub fn flash(self: Change, ticks: u32) ?Flash {
    if (self.half == .off) return null;
    const strip_at: struct { Fx.Move, []const u32 } = switch (self.to) {
        .claws => .{ .flash_claws, &claws_at },
        .jaw => .{ .flash_jaw, &.{jaw_shuts_at} },
        .howl => .{ .flash_howl, &.{howl_calls_at} },
        .night, .tree, .bone, .ring => return null,
    };
    for (strip_at[1], 0..) |from, nth| {
        const tick = std.math.sub(u32, ticks, from) catch return null;
        if (tick < flash_ticks) return .{ .strip = strip_at[0], .tick = @intCast(2 * nth + tick) };
    }
    return null;
}
const Fx = wolf_pack.Of(.swapfx);
const flash_ticks = 2;
/// the three claws a paw, one after the other
pub const claws_at = [3]u32{ 8, 14, 20 };
pub const claws_tried_at = 26;
/// it shuts on him, he tears it out; three pulls at the tree; four strokes, then the bone is out
pub const jaw_shuts_at = 18;
pub const jaw_torn_at = 28;
pub const tree_pulls_at = [3]u32{ 8, 18, 28 };
pub const bone_digs_at = [4]u32{ 2, 8, 14, 20 };
pub const bone_out_at = 28;
pub const howl_calls_at = 26;

const testing = std.testing;

test "a change goes off, then on, each half as long as its own weapon's strip at its level" {
    for (1..wolf_pack.levels + 1) |old| for (1..wolf_pack.levels + 1) |new| {
        for (std.enums.values(Set)) |from| for (std.enums.values(Set)) |to| {
            if (from == to) continue;
            var levels: Levels = .initFill(2);
            levels.set(from, @intCast(old));
            levels.set(to, @intCast(new));
            var change: Change = .{ .from = from, .to = to };
            const off = Strips.ticks(strips.get(.off).get(from), @intCast(old), .right);
            const on = Strips.ticks(strips.get(.on).get(to), @intCast(new), .right);
            const off_hit = lands_at(.off, from, .initFill(@intCast(old)));
            var tick: u32 = 0;
            var passed: u32 = 0;
            while (change.next_tick(tick, levels)) |now| : (passed += 1) {
                tick = now;
                try testing.expectEqual(passed + 1 >= off_hit, change.is_off(tick, levels));
                try testing.expectEqual(passed + 1 >= off, change.half == .on);
            }
            try testing.expectEqual(off + on, passed + 1);
        };
    };
}

test "the key once more: before it is seen another comes from the start, then it falls off him" {
    for (std.enums.values(Set)) |coming| {
        const after: Set = if (coming == .ring) .claws else .ring;
        var levels: Levels = .initFill(1);
        levels.set(coming, 2);
        var change: Change = .{ .half = .on, .from = .night, .to = coming };
        const seen = seen_at(coming, .initFill(2));
        try testing.expectEqual(0, change.again(seen - 1, levels, after));
        try testing.expectEqual(Change{ .half = .on, .from = .night, .to = after }, change);
        change = .{ .half = .on, .from = .night, .to = coming };
        const falls_at = lands_at(.off, coming, .initFill(2));
        try testing.expectEqual(falls_at, change.again(seen, levels, after));
        try testing.expectEqual(Change{ .half = .off, .from = coming, .to = after }, change);
        try testing.expectEqual(5, change.again(5, levels, coming));
        try testing.expectEqual(coming, change.to);
    }
}

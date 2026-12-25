//! what the gun gives off while he only carries it: each breath stays where it left the barrel

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const barrel = @import("../../../art/form/pirate/gun/barrel.zig");
const carried = @import("../../../art/form/pirate/gun/carried.zig");
const InHands = @import("InHands.zig");

const Breaths = @This();

/// four of steam and two drips at once are the most
const most = 8;

// `beyond`: it left the barrel as he looked up the field, his body lies over it
const Slot = struct { live: bool = false, beyond: bool = false, given: carried.Given = undefined };

list: [most]Slot = @splat(.{}),
next: u8 = 0,

/// `held`: null while he fights, dashes or has none
pub fn step(breaths: *Breaths, held: ?InHands, tick: u32) void {
    if (tick % 2 != 0) return;
    const t = tick / 2;
    for (&breaths.list) |*slot| if (slot.live) {
        slot.given.age = t - slot.given.began;
        slot.live = slot.given.age < slot.given.breath.life();
    };
    const from = held orelse return;
    for (std.enums.values(carried.Breath)) |breath| {
        if (!breath.begins(from.gun.level, t)) continue;
        const seed = Rng.hash(t, @backingInt(breath));
        const spot = breath.from(seed);
        const at = barrel.point(from.gun, spot[0], spot[1]);
        breaths.list[breaths.next] = .{ .live = true, .beyond = from.one.dir == .up, .given = .{
            .breath = breath,
            .at = .{ at[0], from.feet[1] },
            .up = from.feet[1] - at[1],
            .left = from.gun.left,
            .began = t,
            .age = 0,
            .seed = seed,
        } };
        breaths.next = (breaths.next + 1) % most;
    }
}

pub fn clear(breaths: *Breaths) void {
    for (&breaths.list) |*slot| slot.live = false;
}

test "breaths: each level gives off its own, all of it gone once he fights" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    for (1..4) |level| {
        var game = test_gun.gunner(@intCast(level));
        var seen: std.EnumSet(carried.Breath) = .empty;
        for (0..140) |_| {
            test_gun.ticks(&game, .empty, 1);
            for (&game.runs.gun.breaths.list) |*slot| {
                if (slot.live) seen.insert(slot.given.breath);
            }
        }
        try t.expectEqual(@as(usize, if (level == 3) 2 else 1), seen.count());
        test_gun.ticks(&game, test_gun.heavy, 60);
        for (&game.runs.gun.breaths.list) |*slot| try t.expect(!slot.live);
    }
}

//! the blow out of hiding: a line through all in his way, or a ring round him; it opens, it claps

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const form_pack = @import("form_pack");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const fight_form_alien_mantis = @import("../../../fight/form/alien/mantis.zig");
const Holes = @import("Holes.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Player = @import("../../../Player.zig");

const Cut = @This();
const Fx = Holes.Fx;

live: bool = false,
/// the ground it starts from
at: @Vector(2, i32) = .{ 0, 0 },
facing: form_pack.Facing = .right,
flip: bool = false,
level: u2 = 1,
age: u16 = 0,
/// whom it has: they hang in it till it claps
held: Mobs.Set = .empty,
dummy: bool = false,

/// the ticks of his move it grows in
pub const from = [alien_pack.levels]u16{ 14, 14, 18 };
/// px it reaches: along his way, round him at the last level
pub const far = [alien_pack.levels]i32{ 78, 84, 54 };
const side = 14;
/// ticks after its start at which it opens under those it has
pub const opens_at = 28;

pub fn is_ring(self: *const Cut) bool {
    return self.level == alien_pack.levels;
}

pub fn claps_at(level: u2) u16 {
    return Fx.lands(.cut, level, .right).?;
}

/// a tick older; true: it claps now
pub fn step(self: *Cut) bool {
    if (!self.live) return false;
    self.age += 1;
    if (self.age >= Fx.ticks(.cut, self.level, self.facing)) self.live = false;
    return self.age == claps_at(self.level);
}

pub fn frame(self: *const Cut) ?*const alien_pack.Tables.Frame {
    if (!self.live) return null;
    const strip = Fx.strip(.cut, self.level, self.facing);
    return &alien_pack.Tables.frames[strip.first + alien_pack.Tables.frame_at(strip, self.age)];
}

/// it has mob i now: he went through it, or the ring went round it
pub fn meets(self: *const Cut, player: *const Player, feet: @Vector(2, i32), wide: i32) bool {
    if (self.is_ring()) return self.rings(feet, wide);
    const off = fixed.px(feet - self.at);
    const way = player.dir.way();
    const along = off[0] * way[0] + off[1] * way[1];
    const across = off[0] * way[1] - off[1] * way[0];
    const gone = fixed.px(player.feet_middle() - self.at);
    const his = gone[0] * way[0] + gone[1] * way[1];
    const beside = side + if (way[0] == 0) @divTrunc(wide, 2) else 0;
    return along > 0 and along <= his + 6 and @abs(across) <= beside;
}

/// a thing a tile wide on `ground`, px, stands in it once it is whole
pub fn reaches(self: *const Cut, ground: [2]f32) bool {
    const feet = fixed.from_floats(ground);
    if (self.is_ring()) return self.rings(feet, 16);
    const off = fixed.px(feet - self.at);
    const along, const across = switch (self.facing) {
        .right => .{ if (self.flip) -off[0] else off[0], off[1] },
        .down => .{ off[1], off[0] },
        .up => .{ -off[1], off[0] },
    };
    const beside: i32 = if (self.facing == .right) side else side + 8;
    return along > 0 and along <= far[self.level - 1] + 6 and @abs(across) <= beside;
}

fn rings(self: *const Cut, feet: @Vector(2, i32), wide: i32) bool {
    const off = fixed.px(feet - self.at);
    const deep = 2 * off[1];
    const reach = far[self.level - 1] + @divTrunc(wide, 2);
    return off[0] * off[0] + deep * deep <= reach * reach;
}

/// px along it from its start to its middle
pub fn middle(self: *const Cut) @Vector(2, i32) {
    if (self.is_ring()) return self.at;
    const half = @divTrunc(far[self.level - 1], 2);
    const way: @Vector(2, i32) = switch (self.facing) {
        .right => .{ if (self.flip) -half else half, 0 },
        .down => .{ 0, half },
        .up => .{ 0, -half },
    };
    return self.at + fixed.from_px(way);
}

test "the cut lasts to its clap; he is seen again before it opens" {
    const t = std.testing;
    for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        try t.expect(from[level - 1] < fight_form_alien_mantis.struck_at);
        for (std.enums.values(form_pack.Facing)) |facing| {
            var cut: Cut = .{ .live = true, .level = level, .facing = facing };
            var claps: usize = 0;
            while (cut.live) {
                try t.expect(cut.frame() != null);
                claps += @intFromBool(cut.step());
            }
            try t.expectEqual(1, claps);
        }
    }
}

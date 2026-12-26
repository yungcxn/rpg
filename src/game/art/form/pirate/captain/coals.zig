//! a hot ball in the ground burns on

const std = @import("std");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const tongue = @import("../gun/piece/tongue.zig");
const PoleFires = @import("PoleFires.zig");
const flakes = @import("flakes.zig");
pub const Bed = struct {
    at: [2]f64,
    /// strip frames they burn, px their middle flame is high less a third
    burns: u32,
    high: f64,

    /// with the embers that still fly after them
    pub fn life(coals: Bed) u32 {
        return coals.burns + flake_most;
    }
};

/// under a ball of the sky, level 2 and 3
pub fn of_ball(spot: [2]f64) Bed {
    return .{ .at = .{ spot[0], spot[1] + 1 }, .burns = 24, .high = 9 };
}

/// under a salvo with gold lit, `half` the width its guns share
pub fn of_salvo(patch: [2]f64, half: f64) [2]Bed {
    return .{
        .{ .at = .{ patch[0] - half * 0.5, patch[1] + 2 }, .burns = 22, .high = 7 },
        .{ .at = .{ patch[0] + half * 0.5, patch[1] - 2 }, .burns = 26, .high = 8 },
    };
}

const flake_every = 5;
const flake_most = 19;

pub fn draw(pen: anytype, coals: Bed, age: u32, seed: u32) void {
    if (age <= coals.burns) flames(pen, coals, age);
    var born = age -| flake_most;
    born += (flake_every - born % flake_every) % flake_every;
    while (born <= @min(age, coals.burns)) : (born += flake_every)
        fly(pen, coals.at, age - born, crumbs.part_seed(seed, born));
}

fn flames(pen: anytype, coals: Bed, age: u32) void {
    const time = cyborg_ink.float(age);
    const dying = @min(1, (cyborg_ink.float(coals.burns) - time) * (1.0 / 14.0));
    const share = dying * @min(1, (time + 2) * 0.2);
    const places = [3][2]f64{ .{ -5, 0 }, .{ 4, 1 }, .{ 0, -1 } };
    for (places, [3]f64{ 1, 0.7, 1.3 }, 0..) |place, high, i| {
        const beat = 0.75 + 0.4 * number.soft_noise(@intCast(i * 9), @intCast(age), 3);
        tongue.draw(pen, .{ coals.at[0] + place[0], coals.at[1] + place[1] }, .{
            .high = coals.high * high * share * beat,
            .wide = 2.3 * share + 0.3,
            .seed = @intCast(i * 7),
            .colors = &PoleFires.plain,
        }, @intCast(age));
    }
}

fn fly(pen: anytype, at: [2]f64, age: u32, seed: u32) void {
    var rolls: number.Rolls = .init(seed);
    const x = at[0] + rolls.between(-6, 6);
    const y = at[1] + rolls.between(-1, 1);
    const up = 6 + rolls.between(-3, 3);
    const drift = rolls.between(-0.2, 0.2) - 0.1;
    const rise = 0.9 * rolls.between(0.6, 1.3);
    const life: u32 = @intCast(number.count_of(16 * rolls.between(0.6, 1.2)));
    flakes.draw(pen, .{
        .at = .{ x, y },
        .up = up,
        .drift = drift,
        .rise = rise,
        .phase = rolls.unit() * 6,
        .sway = 0.35,
        .life = life,
        .colors = &flakes.ember,
    }, 0.985, age);
}

test "coals: they keep the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    const burning = of_ball(.{ 40, 60 });
    for (0..burning.life()) |age| draw(pen, burning, @intCast(age), 3);
    try t.expectEqual(@as(u64, 15162805466953457059), sum);
}

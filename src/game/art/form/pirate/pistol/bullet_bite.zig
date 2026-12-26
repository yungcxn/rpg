//! lead goes in: a white core where it enters, three torn tongues out of the far side, then sparks

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Ray = @import("../gun/piece/Ray.zig");
const sliver = @import("sliver.zig");

pub const Lead = struct {
    /// the foe, his middle over it
    at: [2]f64,
    up: f64,
    /// the way of the ball, one of the four
    look: [2]f64,
    /// of the pirate; null: a shot at one who wears no whole x
    level: ?u2,

    fn size(bite: *const Lead) f64 {
        return if (bite.level) |level| ([3]f64{ 1.12, 1.24, 1.36 })[level - 1] else 0.8;
    }
};

pub const flash_life = 3;
pub const sparks_life = 18;

// degrees from the ball's way, share of the length
const Tongue = struct { i32, f64 };
const tongues = [2][3]Tongue{
    .{ .{ -34, 0.75 }, .{ 4, 1.25 }, .{ 38, 0.7 } },
    .{ .{ -46, 0.7 }, .{ -8, 1.2 }, .{ 24, 0.95 } },
};

/// over the foe; it shines by itself
pub fn flash(pen: anytype, bite: *const Lead, age: u32, seed: u32) void {
    if (age >= flash_life) return;
    var rolls: number.Rolls = .init(seed);
    const grain: i32 = rolls.below(90);
    const mirror: f64 = if (bite.look[0] < 0) -1 else 1;
    const ahead: [2]f64 = .{ @abs(bite.look[0]), bite.look[1] };
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(bite.at[0] + 2 * bite.look[0]),
        number.half_even(bite.at[1] + 2 + 2 * bite.look[1]) - number.half_even(bite.up),
    } };
    var apart: Apart = undefined;
    const shape = apart.begin(spot.at, 32);
    for (tongues[@intCast(@mod(grain, 2))]) |tongue| {
        const degrees, const share = tongue;
        const aim = std.math.degreesToRadians(cyborg_ink.float(degrees));
        sliver.draw(shape, .{
            .way = Ray.turned(ahead, .{ trig.cos(aim), trig.sin(aim) }),
            .long = ([flash_life]f64{ 11, 16, 13 })[age] * share * bite.size(),
            .half = ([flash_life]f64{ 2.8, 2.6, 1.5 })[age] * bite.size(),
            .tones = if (age < 2) .{ .snow, .sand, .orange } else .{ .sand, .orange, .red },
            .torn = ([flash_life]f64{ 0, 0.12, 0.5 })[age],
            .seed = grain + degrees,
        }, mirror);
    }
    if (age < 2) core(shape, 4 - @as(i32, @intCast(age)));
    apart.lay(spot.pen);
}

fn core(pen: anytype, far: i32) void {
    var y: i32 = -3;
    while (y <= 3) : (y += 1) {
        var x: i32 = -3;
        while (x <= 3) : (x += 1) {
            if (@abs(x) + @abs(y) > far) continue;
            pen.put(cyborg_ink.float(x), cyborg_ink.float(y), .snow);
        }
    }
}

pub fn sparks(pen: anytype, bite: *const Lead, which: crumbs.Which, age: u32, seed: u32) void {
    if (age >= sparks_life) return;
    crumbs.draw(pen, .{ bite.at[0], bite.at[1] + 1 }, .{
        .kind = .ember,
        .count = @intCast(number.count_of(7 * bite.size())),
        .power = 3.4,
        .look = bite.look,
        .fan = 80,
        .up = bite.up,
        .lift = 1.6,
        .life = 15,
    }, which, age + 1, crumbs.part_seed(seed, 1));
}

test "bite: flash and sparks keep the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        for ([_]?u2{ null, 1, 2, 3 }) |level| for (0..sparks_life) |n| for (0..2) |seed| {
            const bite: Lead = .{ .at = .{ 60.4, 70.6 }, .up = 9, .look = look, .level = level };
            flash(pen, &bite, @intCast(n), @intCast(seed));
            sparks(pen, &bite, .flying, @intCast(n), @intCast(seed));
        };
    }
    try std.testing.expectEqual(@as(u64, 4873683448274124404), sum);
}

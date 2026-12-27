//! what his way leaves in the grass: the scuffs of his heels, the furrow under his leap

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const gun_crown = @import("crown.zig");
const crumbs = @import("piece/crumbs.zig");
const Mark = @import("piece/Mark.zig");
const PxSum = @import("piece/PxSum.zig");
const soft = @import("piece/soft.zig");
const Scar = @import("Scar.zig");
const Color = palette.Color;

// the ground opens behind him, the last blot so many frames after he sets out
const opens = 7;
/// frames after he sets out all of it is open
pub const opened = opens + 1;
pub const torn_life = opened + Mark.life;
pub const sparks_life = 21;
pub const plough_life = Mark.life;

const counts = [3]usize{ 4, 7, 9 };
const most_blots = 9;

// one torn place of the way: how far along it, across it, half its length and its width, px
const Blot = struct {
    at: [2]f64,
    far: f64,
    long: f64,
    wide: f64,

    fn opens_at(blot: Blot) u32 {
        return @as(u32, @intCast(number.count_of(blot.far * opens))) + 1;
    }
};

/// a leap: `long` px along `look` from `at`; stopped sooner it opened no further than `frames`
pub const Leap = struct {
    at: [2]f64,
    look: [2]f64,
    long: f64,
    level: u2,
    frames: u32 = opened,
};

fn blots_of(blots: *[most_blots]Blot, leap: Leap, seed: u32) struct { []const Blot, u32 } {
    const level = leap.level;
    const look = leap.look;
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, 0));
    const grain = rolls.below(99);
    const count = counts[level - 1];
    const per_blot = 1 / cyborg_ink.float(count);
    for (blots[0..count], 0..) |*blot, n| {
        const i = cyborg_ink.float(n);
        // level 1: only where his heels come down
        const far = if (level == 1)
            0.72 + 0.26 * i * per_blot
        else
            @min(1, (i + 0.5 + rolls.between(-0.3, 0.3)) * per_blot);
        const side: f64 = if (n % 2 == 1) 1 else -1;
        const off = (3.5 + cyborg_ink.float(level) * 0.5) * side + rolls.between(-1, 1);
        blot.* = .{
            .at = .{
                leap.at[0] + look[0] * leap.long * far - look[1] * off,
                leap.at[1] + look[1] * leap.long * far + look[0] * off * 0.7,
            },
            .far = far,
            .long = rolls.between(3.4, 5.6) + cyborg_ink.float(level) * 0.6,
            .wide = rolls.between(1.3, 1.9) + 0.25 * cyborg_ink.float(level),
        };
    }
    return .{ blots[0..count], grain };
}

/// flat on the ground along the leap: 1 two scuffs of his heels, 2 a torn furrow, 3 burnt black
pub fn torn(on: anytype, leap: Leap, age: u32, seed: u32) void {
    if (age >= torn_life) return;
    var buffer: [most_blots]Blot = undefined;
    const blots, const grain = blots_of(&buffer, leap, seed);
    const look = leap.look;
    const level = leap.level;
    for (blots, 0..) |blot, i| {
        const from = blot.opens_at();
        if (from > leap.frames or age < from or age - from >= Mark.life) continue;
        const own = crumbs.part_seed(seed, @intCast(1 + i));
        const mark: Mark = .init(own, age - from);
        const pen = scraps_shape.spot(on, .{ blot.at[0], blot.at[1] + 1 }).in_light(&.{});
        const shift = cyborg_ink.float(grain) + cyborg_ink.float(i) * 7;
        const per_long = 1 / blot.long;
        const per_wide = 1 / blot.wide;
        var y: f64 = -11;
        while (y <= 11) : (y += 1) {
            var noise: soft.Row = .init(y * 1.3, grain);
            var row = mark.row(y);
            var x: f64 = -11;
            while (x <= 11) : (x += 1) {
                const along = (x * look[0] + y * look[1]) * per_long;
                const across = (y * look[0] - x * look[1]) * per_wide;
                const square = along * along + across * across;
                // the noise pulls it in by .6 at most
                if (square > 1.6 * 1.6) continue;
                const far = @sqrt(square) + (noise.at(x + shift) - 0.5) * 1.2;
                if (far >= 1 or !row.keeps(x)) continue;
                const deep: Color = if (level == 3 or far < 0.28) .ink else .wine;
                const rim: Color = if (y < 0 or level < 3) .green else .wine;
                pen.put(x, y, if (far < 0.6) deep else rim);
            }
        }
    }
}

/// level 2: sparks out of the furrow as it opens
pub fn sparks(pen: anytype, leap: Leap, age: u32, seed: u32) void {
    if (leap.level != 2 or age >= sparks_life) return;
    var buffer: [most_blots]Blot = undefined;
    const blots, _ = blots_of(&buffer, leap, seed);
    for (blots, 0..) |blot, i| {
        const from = blot.opens_at() + 1;
        if (i % 2 == 0 or age < from or from > leap.frames + 1) continue;
        crumbs.draw(pen, blot.at, .{
            .kind = .spark,
            .count = 3,
            .power = 1.4,
            .lift = 1.7,
            .life = 12,
        }, .flying, age - from + 1, crumbs.part_seed(seed, @intCast(16 + i)));
    }
}

/// level 3: the six fires that burn in it
pub fn fires(leap: Leap, seed: u32) [6]gun_crown.Fire {
    std.debug.assert(leap.level == 3);
    var buffer: [most_blots]Blot = undefined;
    const blots, _ = blots_of(&buffer, leap, seed);
    var out: [6]gun_crown.Fire = undefined;
    var count: usize = 0;
    for (blots, 0..) |blot, i| {
        if (i % 3 == 1) continue;
        out[count] = .{
            .at = .{ blot.at[0], blot.at[1] + 1 },
            .high = cyborg_ink.float(6 + 2 * (i % 2)),
            .life = @intCast(26 + i * 2),
            .wait = blot.opens_at() + 1,
        };
        count += 1;
    }
    return out;
}

/// how he slid back `long` px to `at`, his face to `look`: dug in behind the gun, or thrown by the
/// ball
const Slide = struct {
    at: [2]f64,
    look: [2]f64,
    long: f64,
    how: enum { braced, thrown },
};

/// two scuffs of his heels, flat on the ground; thrown back only at levels 2 and 3
pub fn plough(pen: anytype, slide: Slide, age: u32, seed: u32) void {
    if (age >= plough_life) return;
    const at = slide.at;
    const look = slide.look;
    const heels: [2]Heel = switch (slide.how) {
        .braced => .{ .{ .off = -9, .down = -1 }, .{ .off = 10, .down = 0 } },
        .thrown => .{ .{ .off = -6, .down = 0 }, .{ .off = 9, .down = 1 } },
    };
    const more: f64 = switch (slide.how) {
        .braced => 5,
        .thrown => 4,
    };
    for (heels, 0..) |heel, i| (Scar{
        .at = .{
            at[0] + look[0] * heel.off + @abs(look[1]) * heel.down,
            at[1] + look[1] * heel.off + @abs(look[0]) * heel.down,
        },
        .look = look,
        .long = slide.long + more,
        .level = 2,
    }).draw(pen, age, crumbs.part_seed(seed, @intCast(i)));
}

// px ahead of him and across his way
const Heel = struct { off: f64, down: f64 };

const here: [2]f64 = .{ 150.3, 120.4 };
const slant = @sqrt(0.5);
const looks = [_][2]f64{
    .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 }, .{ slant, slant }, .{ -slant, slant },
};

test "furrow: leap and scuffs keep the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..torn_life) |n| for (looks) |look| {
        const age: u32 = @intCast(n);
        for ([3]u2{ 1, 2, 3 }, [3]f64{ 32, 44, 70 }) |level, long| {
            const leap: Leap = .{ .at = here, .look = look, .long = long, .level = level };
            torn(pen, leap, age, 3);
            sparks(pen, leap, age, 3);
        }
        if (look[0] != 0 and look[1] != 0) continue;
        plough(pen, .{ .at = here, .look = look, .long = 16, .how = .braced }, age, 3);
        plough(pen, .{ .at = here, .look = look, .long = 16, .how = .thrown }, age, 3);
    };
    try t.expectEqual(@as(u64, 11770112100181281653), sum);
}

test "furrow: over at its time and not a frame sooner, its fires in the way of the leap" {
    const t = std.testing;
    var last: [2]usize = .{ 0, 0 };
    for (0..300) |n| for ([2]u2{ 2, 3 }) |level| {
        const seed: u32 = @intCast(n);
        const leap: Leap = .{ .at = here, .look = .{ 1, 0 }, .long = 70, .level = level };
        for (sparks_life - 1..torn_life + 5) |age| {
            var sums: [2]u64 = .{ 0, 0 };
            torn(PxSum{ .sum = &sums[0] }, leap, @intCast(age), seed);
            sparks(PxSum{ .sum = &sums[1] }, leap, @intCast(age), seed);
            for (sums, &last) |sum, *own| if (sum != 0) {
                own.* = @max(own.*, age);
            };
        }
        if (level == 3) for (fires(leap, seed)) |fire| {
            try t.expect(fire.at[0] > here[0] and fire.at[0] <= here[0] + 70);
            try t.expect(fire.wait <= opens + 2);
        };
    };
    try t.expectEqual([2]usize{ torn_life - 1, sparks_life - 1 }, last);
}

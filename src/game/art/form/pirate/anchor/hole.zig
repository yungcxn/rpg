//! what a blow throws out of its hole: sods on edge round it, clods, dust, weed, water, foam

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const clods = @import("clods.zig");
const own_green = @import("own_green.zig");
const fleck = @import("fleck.zig");
const splash = @import("splash.zig");
const Turf = @import("Turf.zig");
const Color = palette.Color;

/// strip frames
pub const life = 57;

// what of it stands: how far down the field of its place it is drawn
const splash_nearer = 1.5;
const dust_nearer = -0.3;

// each part its own rolls
const Part = enum(u32) { ring, dirt, turf, left, right, shock, thrown, water, drops, foam, slabs };

/// with `Turf.crater`, the hole itself. lying: the grass laid down with it
pub fn draw(
    pen: anytype,
    at: [2]f64,
    how: Turf.Crater,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age >= life) return;
    if (which == .lying) {
        const far = ([3]f64{ 28, 36, 46 })[how.level - 1] * how.size;
        const tone = ([3]Color{ .sand, .snow, .snow })[how.level - 1];
        clods.shock(pen, at, far, tone, age, seed_of(seed, .shock));
    }
    slabs(pen, at, how, which, age, seed);
    if (how.level == 2 and stands(which, at[1])) for ([_]u32{ 1, 3, 5 }) |i| {
        const aim = (cyborg_ink.float(i) + 0.5) * (std.math.tau / 7.0);
        _ = clods.weed(own_green.on(pen), .{ at[0], at[1] + 2 }, i, .{
            .up = 4,
            .speed = .{ trig.cos(aim) * 2.6, trig.sin(aim) * 0.8 },
            .rise = 2.4 + 0.3 * cyborg_ink.float(i % 3),
        }, age + 1);
    };
    if (stands(which, at[1] + dust_nearer)) {
        const wide = number.half_even(5 + 2 * 1.1 * how.size);
        clods.dust(pen, .{ at[0] - 5, at[1] }, wide, -1, age, seed_of(seed, .left));
        clods.dust(pen, .{ at[0] + 5, at[1] }, wide, 1, age, seed_of(seed, .right));
    }
    const water: ?splash.Tongues = switch (how.level) {
        1 => null,
        2 => .{ .size = how.size * 0.7, .wide = 1.35 },
        else => .{ .size = how.size, .wide = 1.35 },
    };
    if (water) |thrown| if (stands(which, at[1] + splash_nearer))
        splash.draw(pen, at, thrown, age, seed_of(seed, .water));
    clumps(pen, at, how.size, which, age, seed);
    if (water) |thrown| splash.drops(pen, at, thrown, which, age, seed_of(seed, .drops));
    if (how.level == 3) fleck.foam(pen, .{ at[0], at[1] + 1 }, .{
        .count = 9,
        .up = 6,
        .spread = 16,
        .rise = 0.8,
        .life = 40,
        .sway = 0.6,
    }, which, age + 1, seed_of(seed, .foam));
}

fn seed_of(seed: u32, part: Part) u32 {
    return crumbs.part_seed(seed, @backingInt(part));
}

fn stands(which: crumbs.Which, line: f64) bool {
    return switch (which) {
        .lying => false,
        .flying => true,
        .behind => |own| line < own,
        .before => |own| line >= own,
    };
}

fn slabs(
    pen: anytype,
    at: [2]f64,
    how: Turf.Crater,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    const level = cyborg_ink.float(how.level);
    var rolls: number.Rolls = .init(seed_of(seed, .ring));
    const count = (how.slabs + 1) / 2 + 1;
    const part = std.math.tau / cyborg_ink.float(count);
    for (0..count) |index| {
        const i: u32 = @intCast(index);
        const aim = (cyborg_ink.float(i) + 0.2 + 0.6 * rolls.unit()) * part;
        const high = 3 + 4 * how.size * rolls.unit();
        const place: [2]f64 = .{
            at[0] + trig.cos(aim) * (11 + 2 * level) * how.size,
            at[1] + trig.sin(aim) * (5.5 + level) * how.size,
        };
        const waits = i % 2;
        if (age < waits or !stands(which, place[1])) continue;
        clods.slab(pen, place, .{
            .way = if (trig.cos(aim) > 0) 1 else -1,
            .high = high,
            .life = 22,
        }, age - waits, crumbs.part_seed(seed, @backingInt(Part.slabs) + i));
    }
}

// a weight presses earth and grass out, the blow throws more after them
fn clumps(pen: anytype, at: [2]f64, blow: f64, which: crumbs.Which, age: u32, seed: u32) void {
    const size = blow * 1.1;
    crumbs.draw(pen, at, .{
        .kind = .dirt,
        .count = @intCast(number.count_of(7 * size)),
        .power = 1.7 * size,
        .lift = 1.9 * size,
        .life = 22,
        .rest = 30,
    }, which, age + 1, seed_of(seed, .dirt));
    crumbs.draw(pen, at, .{
        .kind = .turf,
        .count = @intCast(number.count_of(6 * size)),
        .power = 1.9 * size,
        .lift = 1.5 * size,
        .life = 22,
        .rest = 24,
    }, which, age + 1, seed_of(seed, .turf));
    crumbs.draw(pen, at, .{
        .kind = .dirt,
        .count = @intCast(number.count_of(4 * blow)),
        .power = 2.6,
        .up = 3,
        .lift = 3 * @sqrt(blow),
        .life = 26,
        .rest = 8,
    }, which, age + 1, seed_of(seed, .thrown));
}

test "hole: it keeps the px compared with the picked strips' own, halves of it are whole" {
    const t = std.testing;
    const Count = struct {
        n: *usize,
        pub fn put(count: @This(), _: f64, _: f64, _: Color) void {
            count.n.* += 1;
        }
    };
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    const at: [2]f64 = .{ 40, 60 };
    for (1..4) |level| {
        const how: Turf.Crater = .{ .level = @intCast(level), .size = 1.1 };
        for (0..life) |i| {
            const age: u32 = @intCast(i);
            var px: [2]usize = @splat(0);
            for ([_]crumbs.Which{ .lying, .flying }) |which| draw(pen, at, how, which, age, 5);
            draw(Count{ .n = &px[0] }, at, how, .flying, age, 5);
            draw(Count{ .n = &px[1] }, at, how, .{ .behind = 60 }, age, 5);
            draw(Count{ .n = &px[1] }, at, how, .{ .before = 60 }, age, 5);
            try t.expectEqual(px[0], px[1]);
        }
        const so_far = sum;
        for ([_]crumbs.Which{ .lying, .flying }) |which| draw(pen, at, how, which, life, 5);
        try t.expectEqual(so_far, sum);
    }
    try t.expectEqual(@as(u64, 6863083527786099193), sum);
}

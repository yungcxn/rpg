//! what the charge does at the gun's foot while he stands on it: spit, a whirling chain, cracks

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const outburst = @import("outburst.zig");
const billow = @import("crown/billow.zig");
const crumbs = @import("piece/crumbs.zig");
const PxSum = @import("piece/PxSum.zig");
const iron_px = @import("piece/iron_px.zig");
const soft = @import("piece/soft.zig");
const torn_chain = @import("outburst/torn_chain.zig");
const Color = palette.Color;

/// how he stands on it: `at` is where the gun's mouth bit into the turf
pub const Held = struct {
    level: u2,
    // the loads that are in: 0 to 3
    stage: u2,
    // frames since the mouth bit into the turf, it goes on after the burst
    age: u32,
    // frames since it went off
    burst: ?u32 = null,

    /// how long he stood on it so far
    fn stood(held: Held) u32 {
        return if (held.burst) |gone| held.age - gone else held.age;
    }

    /// frames since the load of `stage` came in, null: it is not in
    fn since(held: Held, stage: u2) ?u32 {
        const opened = opens[stage - 1];
        if (held.stage < stage or held.age < opened) return null;
        return held.age - opened;
    }
};

/// the frame each load is in
pub const opens = [3]u32{ 5, 13, 21 };
/// after the burst its cracks cool so long, frames
pub const cools = 34;

// all of it lies a px nearer to us than his feet
fn foot_of(at: [2]f64) [2]f64 {
    return .{ at[0], at[1] + 1 };
}

/// flat on the ground, under him: the torn turf, the cracks, the shadows of the iron
pub fn lies(pen: anytype, at: [2]f64, held: Held, seed: u32) void {
    const middle = foot_of(at);
    if (held.burst == null) torn_foot(pen, middle, held.level);
    if (held.since(3)) |open| cracks(pen, middle, open, held.burst, seed);
    if (Whirl.of(held)) |whirl| for (0..2) |i| {
        torn_chain.ball_shadow(pen, whirl.ball(middle, i), &iron_ball);
    };
    leaves(pen, at, held, .lying, seed);
}

const foot_wide = 13;
const foot_high = 6;
const foot_rows = 2 * foot_high + 3;
const foot_columns = 2 * foot_wide + 3;

// the turf under the mouth, by level, ink round it
const feet: [3][foot_rows][foot_columns]Color = made: {
    @setEvalBranchQuota(400_000);
    var out: [3][foot_rows][foot_columns]Color = undefined;
    for (&out, 1..) |*foot, level| {
        for (foot, 0..) |*line, row| for (line, 0..) |*color, column| {
            const x = @as(i32, column) - foot_wide - 1;
            const y = @as(i32, row) - foot_high - 1;
            const beside = turf_at(x + 1, y, level) != null or turf_at(x - 1, y, level) != null or
                turf_at(x, y + 1, level) != null or turf_at(x, y - 1, level) != null;
            color.* = turf_at(x, y, level) orelse if (beside) .ink else .clear;
        };
    }
    break :made out;
};

fn turf_at(x: i32, y: i32, level: usize) ?Color {
    if (@abs(x) > foot_wide or @abs(y) > foot_high) return null;
    const across = cyborg_ink.float(x);
    const down = cyborg_ink.float(y) * 2.2;
    const far = @sqrt(across * across + down * down) / cyborg_ink.float(8 + level) +
        (number.soft_noise(x, y, 7) - 0.5) * 0.5;
    if (far >= 1) return null;
    if (y < 0 and far > 0.6) return .rust;
    return if (far > 0.55) .wine else .ink;
}

fn torn_foot(on: anytype, at: [2]f64, level: u2) void {
    const pen = scraps_shape.spot(on, at).in_light(&.{});
    for (&feet[level - 1], 0..) |*line, row| for (line, 0..) |color, column| {
        if (color == .clear) continue;
        const x = cyborg_ink.float(column) - foot_wide - 1;
        pen.put(x, cyborg_ink.float(row) - foot_high - 1, color);
    };
}

const crack_count = 9;
const crack_long = 58;
const crack_runs = 8;
// `near` the foot its upper edge glows too
const Seam = struct { at: [2]f64, heat: usize, near: bool };
const heats = [_]Color{ .snow, .sand, .orange, .red, .wine, .green, .green };

// where each crack sets out, a share of a turn
const crack_turns = turns: {
    var out: [crack_count]f64 = undefined;
    for (&out, 0..) |*turn, i| {
        const even = @as(f64, i) / crack_count * std.math.tau;
        turn.* = even + 0.3 * number.soft_noise(i * 5, 1, 2);
    }
    break :turns out;
};

/// the ground cracks open round the foot, light in it, white where it is hot; after the burst the
/// cracks cool and close from their ends
fn cracks(on: anytype, at: [2]f64, open: u32, gone: ?u32, seed: u32) void {
    const cold: u32 = if (gone) |frames| frames + 1 else 0;
    if (cold > cools) return;
    const pen = scraps_shape.spot(on, at).in_light(&.{ .snow, .sand, .orange, .red });
    const shown = number.count_of(@min(1, cyborg_ink.float(open) / crack_runs) * crack_long);
    const closed = (cyborg_ink.float(cold) - 6) * (1.0 / 26.0);
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, 0));
    var seams: [crack_count * crack_long]Seam = undefined;
    var count: usize = 0;
    for (crack_turns) |turn| {
        const grain: u32 = rolls.below(99);
        var bends: soft.Row = .init(@floatFromInt(grain), 4);
        var closes: soft.Row = .init(@floatFromInt(grain + 5), 9);
        for (0..shown) |i| {
            const far = cyborg_ink.float(i);
            if (cold > 0 and closes.at(far * 0.4) < closed + far * (1.0 / 130.0)) continue;
            const aim = turn + (bends.at(far * 0.5) - 0.5) * 0.7;
            const pulses = (open + i) % 9 < 3 and i < 44;
            const cooler: usize = switch (i) {
                0...33 => 1,
                34...45 => 2,
                else => 3,
            };
            seams[count] = .{
                .at = .{
                    number.half_even(trig.cos(aim) * (6 + far)),
                    number.half_even(trig.sin(aim) * (6 + far) * 0.45),
                },
                .heat = (if (pulses) 0 else cooler) + cold / 7,
                .near = i < 26,
            };
            count += 1;
        }
    }
    // the edges, the first drawn over the later ones, then the light in them over them all
    const dark: [2]Color = if (cold < 22) .{ .ink, .wine } else .{ .green, .green };
    for (0..count) |back| {
        const seam = seams[count - 1 - back];
        if (seam.near) pen.put(seam.at[0], seam.at[1] - 1, if (cold < 8) .orange else .wine);
        pen.put(seam.at[0] + 1, seam.at[1], dark[1]);
        pen.put(seam.at[0], seam.at[1] + 1, dark[0]);
    }
    for (seams[0..count]) |seam| {
        pen.put(seam.at[0], seam.at[1], heats[@min(seam.heat, heats.len - 1)]);
    }
}

const iron_ball = iron_px.of(3);
const whirl_up = 4;
const whirl_flat = 0.45;
// it flies apart as the cracks open
const whirl_ends = 7;

/// two balls and the arcs behind them, flat round the foot, faster and wider the longer he holds it
const Whirl = struct {
    aim: f64,
    reach: f64,
    // links in an arc
    long: u32,

    fn of(held: Held) ?Whirl {
        if (held.burst != null) return null;
        const age = held.since(2) orelse return null;
        const cracked = held.since(3) orelse 0;
        if (cracked >= whirl_ends) return null;
        return .{ .aim = aim_at(age), .reach = reach_at(age), .long = 24 - 3 * cracked };
    }

    fn aim_at(age: u32) f64 {
        const fast = cyborg_ink.float(@min(age, 40));
        return 0.5 * cyborg_ink.float(age) + fast * fast * 0.006;
    }

    fn reach_at(age: u32) f64 {
        const time = cyborg_ink.float(age);
        return @min(1, (time + 2) * (1.0 / 6.0)) * (18 + @min(7, time * 0.3));
    }

    fn ball(whirl: Whirl, middle: [2]f64, index: usize) [2]f64 {
        const aim = whirl.aim + cyborg_ink.float(index) * std.math.pi;
        const down = trig.sin(aim) * whirl.reach * whirl_flat;
        return .{ middle[0] + trig.cos(aim) * whirl.reach, middle[1] + down };
    }

    // the half of an arc behind the foot, or the half before it
    fn arc(whirl: Whirl, pen: anytype, middle: [2]f64, index: usize, held: Held, side: Side) void {
        var scratch: Scratch = undefined;
        const own = scraps_shape.spot(pen, .{ middle[0], number.half_even(middle[1]) - whirl_up });
        const apart = own.apart(&scratch, 28);
        const colors = &arc_tones[held.level - 1];
        const from = whirl.aim + cyborg_ink.float(index) * std.math.pi;
        for (0..whirl.long) |i| {
            const aim = from - cyborg_ink.float(i) * 0.1;
            const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
            const own_side: Side = if (along[1] < 0) .behind else .before;
            if (own_side != side) continue;
            // divided, not by a multiply: at a half px of width the last bit decides
            const left = 1 - cyborg_ink.float(i) / cyborg_ink.float(whirl.long);
            const color = colors[@min(4, @as(usize, @intFromFloat((1 - left) * 5)))];
            for (0..number.count_of(3 * left) + 1) |j| {
                const far = whirl.reach - cyborg_ink.float(j);
                apart.put(along[0] * far, along[1] * far * whirl_flat, color);
            }
        }
        own.edged(&scratch, .ink);
    }
};

const arc_tones = [3][5]Color{
    .{ .snow, .snow, .sky, .sky, .blue },
    .{ .snow, .snow, .sand, .sand, .orange },
    .{ .snow, .snow, .sky, .sky, .blue },
};

pub const Side = outburst.Side;

/// what stands or flies on one side of him: the chain, the grass it mows; before him sparks spit
/// out as a load slides in, the dust when it is home
pub fn stands(pen: anytype, at: [2]f64, held: Held, side: Side, seed: u32) void {
    switch (side) {
        .behind => {
            chain(pen, at, held, side);
            leaves(pen, at, held, .{ .behind = at[1] }, seed);
        },
        .before => {
            dust(pen, at, held);
            chain(pen, at, held, side);
            spits(pen, at, held, seed);
            leaves(pen, at, held, .{ .before = at[1] }, seed);
        },
    }
}

fn chain(pen: anytype, at: [2]f64, held: Held, side: Side) void {
    const whirl = Whirl.of(held) orelse return;
    const middle = foot_of(at);
    // how much nearer to us than the foot its half of the arcs is laid
    const arcs_at: f64 = switch (side) {
        .behind => -3,
        .before => 3,
    };
    for ([2]bool{ true, false }) |under| {
        for (0..2) |i| {
            const place = whirl.ball(middle, i);
            const nearer = place[1] - middle[1] + 1;
            const own: Side = if (nearer < -1) .behind else .before;
            if (own != side or (nearer < arcs_at) != under) continue;
            iron_px.ball(pen, .{ place[0], number.half_even(place[1]) - whirl_up }, &iron_ball);
        }
        if (under) for (0..2) |i| whirl.arc(pen, middle, i, held, side);
    }
}

fn dust(pen: anytype, at: [2]f64, held: Held) void {
    for ([3]u2{ 1, 2, 3 }) |stage| {
        const age = held.since(stage) orelse continue;
        const size = cyborg_ink.float(4 + @as(u32, stage));
        for ([2]f64{ -1, 1 }) |side| {
            // it shoots out to both sides
            billow.draw(pen, .{ at[0] + 9 * side, at[1] + 2 }, size, 9 * side, age);
        }
    }
}

fn spits(pen: anytype, at: [2]f64, held: Held, seed: u32) void {
    const stood = held.stood();
    const loaded = opens[held.level - 1];
    var then = held.age -| spark_life;
    while (then <= @min(stood, loaded - 1)) : (then += 1) {
        if (held.burst != null and then == stood) break;
        sparks(pen, at, held, then, seed);
    }
}

const spark_life = 11;
const leaf_life = 32;

// a load on its way in spits at its start and at its end, to one side
fn sparks(pen: anytype, at: [2]f64, held: Held, then: u32, seed: u32) void {
    var loads: usize = 0;
    while (then >= opens[loads]) loads += 1;
    const from = if (loads > 0) opens[loads - 1] else 0;
    const frames = opens[loads] - from;
    const into = then - from;
    if (into > 0 and into + 3 < frames) return;
    if (loads == 0 and then % 3 != 0) return;
    if (loads > 0 and then % 2 != 0) return;
    const own = crumbs.part_seed(seed, 64 + then);
    var rolls: number.Rolls = .init(own);
    const right = rolls.unit() < 0.5;
    const charge = cyborg_ink.float(loads) + cyborg_ink.float(into) / cyborg_ink.float(frames);
    crumbs.draw(pen, .{ at[0] + @as(f64, if (right) 6 else -6), at[1] + 2 }, .{
        .kind = if (held.level > 1) .ember else .spark,
        .count = @intCast(1 + loads),
        .power = 1.8 + 0.4 * charge,
        .look = .{ if (right) 1 else -1, 0 },
        .fan = 40,
        .lift = 1.1,
        .life = 9,
    }, .flying, held.age - then + 1, crumbs.part_seed(own, 1));
}

// the grass the chain mows, a leaf or two every third frame
fn leaves(pen: anytype, at: [2]f64, held: Held, which: crumbs.Which, seed: u32) void {
    if (held.stage < 2) return;
    const from = opens[1];
    const whirls = if (held.stage > 2) opens[2] + whirl_ends else std.math.maxInt(u32);
    const until = @min(whirls, held.stood() + @intFromBool(held.burst == null));
    var then = @max(from, held.age -| leaf_life);
    while (then < until) : (then += 1) {
        if ((then - from) % 3 != 0) continue;
        const own = crumbs.part_seed(seed, 64 + then);
        var rolls: number.Rolls = .init(crumbs.part_seed(own, 2));
        const aim = rolls.unit() * 6.3;
        const reach = Whirl.reach_at(then - from);
        crumbs.draw(pen, .{
            at[0] + trig.cos(aim) * reach,
            at[1] + trig.sin(aim) * reach * whirl_flat,
        }, .{
            .kind = .turf,
            .count = 2,
            .power = 1.8,
            .lift = 1.8,
            .life = 16,
            .rest = 10,
        }, which, held.age - then, crumbs.part_seed(own, 3));
    }
}

const here: [2]f64 = .{ 150.3, 120.4 };

test "ride: each stage and the cooling cracks keep the px compared with the picked strips' own" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    const lets_go = 37;
    for (0..lets_go + cools) |n| for ([3]u2{ 1, 2, 3 }) |level| {
        const age: u32 = @intCast(n);
        const held: Held = .{
            .level = level,
            .stage = level,
            .age = age,
            .burst = if (age < lets_go) null else age - lets_go,
        };
        lies(pen, here, held, 3);
        stands(pen, here, held, .behind, 3);
        stands(pen, here, held, .before, 3);
    };
    try t.expectEqual(@as(u64, 9782254669413826390), sum);
}

test "ride: however long he held it, after the burst it is over once the cracks are cold" {
    const t = std.testing;
    for (0..60) |seed| for ([3]u2{ 1, 2, 3 }) |stage| for ([3]u32{ 6, 29, 400 }) |lets_go| {
        const since: u32 = @intCast(seed % 5);
        var sum: u64 = 0;
        var held: Held = .{ .level = 3, .stage = stage, .age = lets_go + cools + since };
        held.burst = cools + since;
        for ([2]Side{ .behind, .before }) |side|
            stands(PxSum{ .sum = &sum }, here, held, side, @intCast(seed));
        lies(PxSum{ .sum = &sum }, here, held, @intCast(seed));
        try t.expectEqual(0, sum);
        held.burst = null;
        lies(PxSum{ .sum = &sum }, here, held, @intCast(seed));
        try t.expect(sum != 0);
    };
}

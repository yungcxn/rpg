//! a felled man of the crew: his bones, cloth and weapon in lumps, each on its own way down

const std = @import("std");
const palette = @import("palette");
const Scratch = @import("../cyborg/Scratch.zig");
const cyborg_ink = @import("../cyborg/ink.zig");
const number = @import("../../base/number.zig");
const crew_weapon = @import("flag/crew_weapon.zig");
const Tumble = @import("pistol/Tumble.zig");
const underfoot = @import("pistol/underfoot.zig");
const Color = palette.Color;

const lumps_most = 8;
// fewer px are no lump of him
const least = 3;
const rest = 14;
/// strip frames until the last of them is gone
pub const life = 60;

// his picture round his feet, the longest pike in it
const columns = 128;
const rows = 80;
const feet = [2]i32{ columns / 2, 68 };

const Lump = struct {
    count: u16,
    middle: [2]i32,
    // px to each side of its middle, the farthest
    half: i32,
    way: Tumble,
};

const FelledMan = @This();

// all he is drawn with, the first of a px stays where the list is full
list: [px_most]Px,
count: usize,
// the px of the list at each place, and the lump it is of
at_px: [rows][columns]u16,
lumps: [lumps_most]Lump,
at: [2]f64,

const px_most = 2048;
const no_px = px_most;
const Px = struct { x: u8, y: u8, color: Color, lump: u8 = 0 };

const Picture = struct {
    felled: *FelledMan,

    pub fn put(picture: Picture, x: f64, y: f64, color: Color) void {
        const column = @as(i32, @intFromFloat(number.half_even(x))) + feet[0];
        const row = @as(i32, @intFromFloat(number.half_even(y))) + feet[1];
        if (color == .clear) return;
        if (column < 0 or column >= columns or row < 0 or row >= rows) return;
        const felled = picture.felled;
        const index = &felled.at_px[@intCast(row)][@intCast(column)];
        if (index.* == no_px) {
            if (felled.count == px_most) return;
            index.* = @intCast(felled.count);
            felled.count += 1;
        }
        felled.list[index.*] = .{ .x = @intCast(column), .y = @intCast(row), .color = color };
    }
};

/// `man` as he stood when he fell, set in place: 30 KB
pub fn break_up(felled: *FelledMan, scratch: *Scratch, man: crew_weapon.Man) void {
    felled.count = 0;
    felled.at = man.feet;
    for (&felled.at_px) |*row| for (row) |*index| {
        index.* = no_px;
    };
    for (&felled.lumps) |*lump| {
        lump.count = 0;
        lump.middle = .{ 0, 0 };
        lump.half = 0;
    }
    var stood = man;
    stood.feet = .{ 0, 0 };
    crew_weapon.draw(Picture{ .felled = felled }, scratch, stood);

    const all = felled.list[0..felled.count];
    var rolls: number.Rolls = .init(man.seed);
    var seeds: [lumps_most][2]i32 = undefined;
    for (&seeds) |*seed| {
        const px = all[@intFromFloat(rolls.unit() * @as(f64, @floatFromInt(all.len)))];
        seed.* = .{ px.x, px.y };
    }
    var sums: [lumps_most][2]i32 = @splat(@splat(0));
    for (all) |*px| {
        px.lump = nearest(&seeds, .{ px.x, px.y });
        felled.lumps[px.lump].count += 1;
        sums[px.lump][0] += px.x;
        sums[px.lump][1] += px.y;
    }
    for (&felled.lumps, sums) |*lump, sum| if (lump.count > 0) {
        const count: f64 = @floatFromInt(lump.count);
        for (&lump.middle, sum) |*middle, own|
            middle.* = @intFromFloat(@floor(@as(f64, @floatFromInt(own)) / count));
    };
    for (all) |px| {
        const lump = &felled.lumps[px.lump];
        lump.half = @max(lump.half, @as(i32, @intCast(@abs(px.x - lump.middle[0]))));
    }
    for (&felled.lumps) |*lump| lump.way = felled.thrown(lump, &rolls);
}

fn nearest(seeds: *const [lumps_most][2]i32, px: [2]i32) u8 {
    var least_far: i32 = std.math.maxInt(i32);
    var out: u8 = 0;
    for (seeds, 0..) |seed, i| {
        const across = px[0] - seed[0];
        const down = px[1] - seed[1];
        const far = across * across + down * down;
        if (far >= least_far) continue;
        least_far = far;
        out = @intCast(i);
    }
    return out;
}

// no blow throws him far: he comes down where he stood
fn thrown(felled: *const FelledMan, lump: *const Lump, rolls: *number.Rolls) Tumble {
    const beside: f64 = @floatFromInt(lump.middle[0] - feet[0]);
    const over: f64 = @floatFromInt(feet[1] - lump.middle[1]);
    return .{
        .flight = .{
            .at = .{ felled.at[0] + beside, felled.at[1] + 1 },
            .up = @max(0, over),
            .drift = .{ beside * 0.05 + rolls.between(-0.3, 0.3), rolls.between(-0.2, 0.4) },
            .rise = rolls.between(0.2, 1.2),
            .falls = 0.32,
            .bounce = Tumble.bounce,
        },
        .spin = if (rolls.unit() < 0.5) -0.1 else 0.1,
        .rest = rest,
    };
}

/// under them as they fall, flat
pub fn shade(felled: *const FelledMan, pen: anytype, age: u32) void {
    for (&felled.lumps) |*lump| {
        if (lump.count < least) continue;
        const place = lump.way.flight.after(age + 1);
        if (place.lain != null or place.up >= underfoot.highest) continue;
        underfoot.oval(pen, place.at, @floatFromInt(@min(lump.half, 31)));
    }
}

/// lit by the hour, a line of ink round each; those that lie first
pub fn draw(felled: *const FelledMan, on: anytype, age: u32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    for ([_]bool{ true, false }) |lying| for (&felled.lumps, 0..) |*lump, i| {
        if (lump.count < least) continue;
        const place = lump.way.after(if (lying) .lying else .flying, age + 1) orelse continue;
        const under = if (lying) felled.low(lump, @intCast(i), place.quarter) else 0;
        const at = [2]i32{ place.at[0], place.at[1] - under };
        for ([_]bool{ true, false }) |edge|
            felled.lay(pen, lump, @intCast(i), place.quarter, at, edge);
    };
}

fn lay(
    felled: *const FelledMan,
    pen: anytype,
    lump: *const Lump,
    which: u8,
    quarter: u2,
    at: [2]i32,
    edge: bool,
) void {
    for (felled.list[0..felled.count]) |px| {
        if (px.lump != which) continue;
        if (!edge) {
            put(pen, at, turned(lump, .{ px.x, px.y }, quarter), px.color);
            continue;
        }
        for ([4][2]i32{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } }) |step| {
            const beside = [2]i32{ px.x + step[0], px.y + step[1] };
            if (!felled.has(which, beside)) put(pen, at, turned(lump, beside, quarter), .ink);
        }
    }
}

fn has(felled: *const FelledMan, which: u8, px: [2]i32) bool {
    if (px[0] < 0 or px[1] < 0 or px[0] >= columns or px[1] >= rows) return false;
    const index = felled.at_px[@intCast(px[1])][@intCast(px[0])];
    return index != no_px and felled.list[index].lump == which;
}

fn put(pen: anytype, at: [2]i32, off: [2]i32, color: Color) void {
    pen.put(@floatFromInt(at[0] + off[0]), @floatFromInt(at[1] + off[1]), color);
}

// a px of it round its middle, so many quarters on
fn turned(lump: *const Lump, px: [2]i32, quarter: u2) [2]i32 {
    const x = px[0] - lump.middle[0];
    const y = px[1] - lump.middle[1];
    return switch (quarter) {
        0 => .{ x, y },
        1 => .{ -y, x },
        2 => .{ -x, -y },
        3 => .{ y, -x },
    };
}

// how far under its middle its lowest px is
fn low(felled: *const FelledMan, lump: *const Lump, which: u8, quarter: u2) i32 {
    var lowest: i32 = std.math.minInt(i32);
    for (felled.list[0..felled.count]) |px| {
        if (px.lump == which) lowest = @max(lowest, turned(lump, .{ px.x, px.y }, quarter)[1]);
    }
    return lowest;
}

test "felled man: all of him is in them, they come down round his feet, none is left at the end" {
    const t = std.testing;
    const Ends = struct {
        far: *f64,
        n: *usize,
        pub fn put(on: @This(), x: f64, y: f64, _: Color) void {
            on.far.* = @max(on.far.*, @abs(x - 300), @abs(y - 200));
            on.n.* += 1;
        }
    };
    var scratch: Scratch = undefined;
    for ([_]@FieldType(crew_weapon.Man, "who"){ .sabre, .pike, .axe }) |who| for (0..9) |seed| {
        errdefer std.debug.print("{t} {}\n", .{ who, seed });
        var felled: FelledMan = undefined;
        felled.break_up(&scratch, .{
            .who = who,
            .level = 3,
            .move = .hands,
            .feet = .{ 300, 200 },
            .seed = @intCast(seed),
            .tone = 4,
        });
        var count: u32 = 0;
        for (&felled.lumps) |*lump| count += lump.count;
        try t.expectEqual(felled.count, count);
        try t.expect(count < px_most);
        try t.expect(count > 300);
        for (0..life + 1) |age| {
            var far: f64 = 0;
            var n: usize = 0;
            felled.draw(Ends{ .far = &far, .n = &n }, @intCast(age));
            try t.expect(far < 90);
            // the first of them blinks as soon as it lies
            if (age < 8) try t.expect(n > 300);
            if (age < 26) try t.expect(n > 0);
            if (age == life) try t.expectEqual(0, n);
        }
    };
}

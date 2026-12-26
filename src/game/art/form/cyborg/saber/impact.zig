//! what a bite throws out: a star of straight spikes, a glint on the blade, a slot in the earth

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");

const float = cyborg_ink.float;
const Color = palette.Color;

pub const ramps = [3][4]Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .pink, .red, .wine },
    .{ .snow, .lime, .navy, .ink },
};

pub const Spikes = struct {
    n: usize = 8,
    long: f64,
    // the longest two lie along this
    aim: f64,
    wide: f64 = 3,
    // hollow up to here, a share of each spike
    from: f64 = 0,
    seed: usize = 0,
    // on the grass: 0.5
    flat: f64 = 1,
    short: f64 = 0.42,
    // the last row it may reach: what stands up ends on the grass, edge and all
    floor: f64,
};

const spikes_most = 16;

// `per`: 1 over each part of the unit
const Spike = struct { unit: [2]f64, per: [2]f64, long: f64, hollow: f64 };

fn spike(s: Spikes, k: usize) Spike {
    const main = k == 0 or k == s.n / 2;
    const strays = (cyborg_ink.noise(k * 5 + s.seed, 3) - 0.5) * 130 / float(s.n);
    const wander = if (main) 0 else strays;
    const longer: f64 = if (k == 0) 1 else 0.8;
    const share = if (main) longer else s.short + 0.34 * cyborg_ink.noise(k * 3 + s.seed, 8);
    const long = s.long * share;
    const unit = cyborg_ink.polar(.{ 0, 0 }, s.aim + float(k) * 360 / float(s.n) + wander, 1);
    return .{
        .unit = unit,
        .per = .{ 1 / unit[0], 1 / unit[1] },
        .long = long,
        .hollow = long * s.from,
    };
}

pub fn spikes(pen: anytype, at: [2]f64, s: Spikes, color: Color) void {
    // the same for every px
    var room: [spikes_most]Spike = undefined;
    const own = room[0..s.n];
    for (own, 0..) |*one, k| one.* = spike(s, k);
    const reach = s.long + 2;
    std.debug.assert(2 * reach + 2 < row_most);
    const left = @floor(at[0] - reach);
    var y = @floor(at[1] - reach * s.flat);
    while (y <= @min(s.floor, at[1] + reach * s.flat)) : (y += 1) {
        const high = (y - at[1]) / s.flat;
        const first = left - at[0];
        var lit: u128 = 0;
        if (s.from == 0) {
            const core = s.wide * 1.3;
            var each: Run = .of(first, -core, core);
            while (each.next()) |k| {
                const x = first + float(k);
                if (x * x + high * high < core * core) lit |= @as(u128, 1) << k;
            }
        }
        for (own) |*one| {
            var each = across_of(one, s, first, high, reach);
            while (each.next()) |k| {
                if (inside(.{ first + float(k), high }, s, one)) lit |= @as(u128, 1) << k;
            }
        }
        while (lit != 0) : (lit &= lit - 1) pen.put(left + float(@ctz(lit)), y, color);
    }
}

// px in a row, a bit each
const row_most = @bitSizeOf(u128);

// the px of a row between two places
const Run = struct {
    k: u7,
    to: u7,
    over: bool,

    fn of(first: f64, from: f64, to: f64) Run {
        const low = @max(0, @floor(from - first));
        const high = @min(row_most - 1, @ceil(to - first));
        if (!(low <= high)) return .{ .k = 0, .to = 0, .over = true };
        return .{ .k = @intFromFloat(low), .to = @intFromFloat(high), .over = false };
    }

    fn next(run: *Run) ?u7 {
        if (run.over) return null;
        const own = run.k;
        run.over = own == run.to;
        run.k = own +% 1;
        return own;
    }
};

// where a spike can lie in this row at all, a px more on each side
fn across_of(one: *const Spike, s: Spikes, first: f64, high: f64, reach: f64) Run {
    var from = -reach;
    var to = reach;
    const wide = s.wide + 0.25;
    const lies = @abs(one.unit[1]) < 1e-6;
    const stands = @abs(one.unit[0]) < 1e-6;
    if (!lies) {
        const middle = high * one.unit[0] * one.per[1];
        const side = wide * @abs(one.per[1]);
        from = @max(from, middle - side);
        to = @min(to, middle + side);
    }
    if (!stands) {
        const near = (one.hollow - high * one.unit[1]) * one.per[0];
        const far = (one.long - high * one.unit[1]) * one.per[0];
        from = @max(from, @min(near, far));
        to = @min(to, @max(near, far));
    }
    return .of(first, from - 1, to + 1);
}

fn inside(p: [2]f64, s: Spikes, one: *const Spike) bool {
    const along = p[0] * one.unit[0] + p[1] * one.unit[1];
    const across = @abs(p[1] * one.unit[0] - p[0] * one.unit[1]);
    if (across > s.wide + 0.25 or along < one.hollow or along > one.long) return false;
    const rest = 1 - along / one.long;
    const lead = @min(1, (along - one.hollow) / 3 + 0.35);
    return across <= s.wide * rest * (if (s.from > 0) lead else 1) + 0.25;
}

/// ink round the spikes, then the spikes
pub fn stamp(pen: anytype, at: [2]f64, s: Spikes, color: Color, edge: Color) void {
    var wide = s;
    wide.wide += 1.3;
    wide.long += 2;
    wide.floor += 1;
    spikes(pen, at, wide, edge);
    spikes(pen, at, s, color);
}

/// a bite as its star needs it
pub const Blow = struct {
    level: usize,
    // frames since it fell
    age: usize,
    // which of its cut, the one that lets go
    nth: usize = 0,
    last: bool = false,
    // a thrust and a held one let go harder
    thrust: bool = false,
    heavy: bool = false,
    // among all the rest of a frame: fewer spikes, bare of their edge once it fades
    spare: bool = false,
    aim: f64,
    seed: usize,
    floor: f64,
};

pub const last_life = 7;
pub const small_life = 3;

fn sized(bite: Blow) f64 {
    const grown = float(bite.level);
    const wide_foe: f64 = if (bite.heavy) 5 else 0;
    if (!bite.last) return 11 + wide_foe + grown * 1.5 + float(bite.nth) * 1.4;
    return 19 + wide_foe + grown * 4 + @as(f64, if (bite.thrust) 3 else 0);
}

pub fn star(pen: anytype, at: [2]f64, bite: Blow) void {
    const ramp = ramps[bite.level];
    const more: usize = if (bite.last and !bite.spare) bite.level else 0;
    const points = bite.level + more + @as(usize, if (bite.last) 8 else 6);
    var s: Spikes = .{
        .n = points,
        .long = sized(bite),
        .aim = bite.aim,
        .wide = if (bite.last) 4.4 + float(bite.level) * 0.5 else 3,
        .seed = bite.seed,
        .short = if (bite.last) 0.62 else 0.42,
        .floor = bite.floor,
    };
    if (bite.last) switch (bite.age) {
        0 => stamp(pen, at, s, .snow, .ink),
        1 => {
            stamp(pen, at, s, .ink, ramp[1]);
        },
        2 => {
            s.from = 0.16;
            stamp(pen, at, s, ramp[1], ramp[3]);
            s.wide *= 0.45;
            spikes(pen, at, s, .snow);
        },
        3...6 => {
            s.from = 0.3 + 0.15 * float(bite.age - 2);
            s.long += float(bite.age - 2) * 1.5;
            s.wide *= 1 - 0.17 * float(bite.age - 2);
            const tone = ramp[if (bite.age < 5) 1 else 2];
            if (bite.spare) spikes(pen, at, s, tone) else stamp(pen, at, s, tone, ramp[3]);
        },
        else => {},
    } else switch (bite.age) {
        0 => stamp(pen, at, s, .snow, .ink),
        1 => {
            s.from = 0.45;
            stamp(pen, at, s, ramp[1], ramp[3]);
        },
        2 => {
            s.from = 0.72;
            s.long += 1;
            spikes(pen, at, s, ramp[2]);
        },
        else => {},
    }
}

/// a glint runs up the blade while he draws the last bite: `load` 0 to 1 of the way to its point
pub fn glint(pen: anytype, hand: [2]f64, deg: f64, reach: f64, load: f64, level: usize) void {
    const at = cyborg_ink.polar(hand, deg, 5 + (reach - 5) * load);
    const long = 1 + 2 * load + 0.5 * float(level);
    cyborg_ink.disc(pen, at[0], at[1], 1.6 + load, ramps[level][1], 1);
    for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
        const end = [2]f64{ at[0] + way[0] * long, at[1] + way[1] * long };
        cyborg_ink.line(pen, at[0], at[1], end[0], end[1], &.{.snow});
    }
}

pub const slot_life = 40;

/// where the blade went into the earth: a torn slot, clods along its lips, light in it that cools;
/// `tip` its far end on the ground
pub fn slot(pen: anytype, glow: anytype, tip: [2]f64, level: usize, age: usize, seed: usize) void {
    if (age >= slot_life) return;
    const ramp = ramps[level];
    const long = 12 + 3 * float(level);
    const shut = @max(0, float(age) / slot_life - 0.5) * long;
    for (0..@intFromFloat(long)) |cell| {
        const along = float(cell);
        if (along < shut or along > long - shut) continue;
        const x = tip[0] - long + along;
        const y = tip[1] + 1 + @as(f64, if (along > long * 0.45) 1 else 0);
        const inner = along > shut + 2 and along < long - shut - 2;
        if (inner and age < 9) {
            glow.put(x, y, ramp[if (age < 4) 1 else 2]);
        } else pen.put(x, y, .ink);
        if (inner and age >= 4) pen.put(x, y + 1, .wine);
        const lump = cyborg_ink.noise(cell + seed, 7);
        if (lump > 0.62) pen.put(x, y - 1, .rust);
        if (lump < 0.3) pen.put(x, y + @as(f64, if (inner) 2 else 1), .rust);
    }
}

pub const plates = [_]Color{ .orange, .rust, .blue, .navy };

pub fn plate(pen: anytype, x: f64, y: f64, turn: usize, big: bool, tone: Color) void {
    const shapes = [4][]const [2]f64{
        &.{ .{ -1, 0 }, .{ 0, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 1, -1 } },
        &.{ .{ 0, -1 }, .{ 0, 0 }, .{ 0, 1 }, .{ 1, 0 } },
        &.{ .{ -1, 0 }, .{ 0, 0 }, .{ 1, 0 }, .{ -1, -1 } },
        &.{ .{ 0, -1 }, .{ 0, 0 }, .{ 1, 0 }, .{ 1, 1 } },
    };
    const cells = shapes[turn % 4];
    const shown = if (big) cells else cells[0..2];
    if (big) for (shown) |cell| for ([4][2]f64{
        .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 },
    }) |side| pen.put(x + cell[0] + side[0], y + cell[1] + side[1], .ink);
    for (shown) |cell| pen.put(x + cell[0], y + cell[1], tone);
    if (big) pen.put(x, y - @as(f64, if (turn % 2 == 0) 1 else 0), .peach);
}

pub const Scatter = struct {
    n: usize,
    aim: f64,
    fan: f64 = 50,
    speed: f64 = 3,
    rest: f64 = 14,
    // the line they lie down on
    ground: f64,
};

/// bits of the shell off a blow: they fly, hop once, lie and shrink
pub fn scatter(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Scatter) void {
    const fall = 0.8;
    for (0..how.n) |k| {
        const side = float(k) / float(@max(1, how.n - 1)) * 2 - 1;
        const aim = how.aim + how.fan * side + 20 * (cyborg_ink.noise(k + seed, 2) - 0.5);
        const fast = how.speed * (0.6 + 0.7 * cyborg_ink.noise(k, seed));
        const push = cyborg_ink.polar(.{ 0, 0 }, aim, fast);
        const up = 1.4 - push[1];
        const land = (up + @sqrt(@max(0, up * up + 2 * fall * (how.ground - at[1])))) / fall;
        const now = float(age);
        const lain = now - land;
        if (lain > how.rest) continue;
        const x = at[0] + push[0] * (@min(now, land) + @min(4, @max(0, lain)) * 0.4);
        const air = if (lain < 0)
            at[1] - up * now + fall * now * now / 2
        else
            how.ground - @max(0, 1.4 * lain - 0.35 * lain * lain);
        const turn = if (lain < 4) age / 2 + k else k;
        const big = k % 3 != 2 and lain < how.rest * 0.6;
        plate(pen, x, @min(air, how.ground), turn, big, plates[(k + seed) % plates.len]);
    }
}
